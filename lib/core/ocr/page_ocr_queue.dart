import 'package:drift/drift.dart' show Value;

import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/painting.dart' show Rect, Size;

import '../db/database.dart';
import '../files/app_files.dart';
import '../languages/languages.dart';
import 'page_image_compressor.dart';
import 'page_text.dart';
import 'page_tidy.dart';
import 'text_migration.dart';
import 'vision_ocr.dart';

typedef RecognizePage = Future<VisionOcrResult> Function(
  String path, {
  List<String> languages,
});
typedef RenderTidy = Future<bool> Function(
  String path,
  String output,
  TidyPlan plan,
);

/// Bekleyen sayfaları sırayla Apple Vision ile okur. Tarama ekranı
/// beklemez; uygulama kapanıp açılınca kalan sayfalar kaldığı yerden okunur.
class PageOcrQueue {
  PageOcrQueue(
    this._db,
    this._files,
    this._compressor, {
    this.onFilesChanged,
    RecognizePage? recognize,
    RenderTidy? render,
  }) : _recognize = recognize ?? VisionOcr.recognizeFile,
       _render = render ?? PageTidier.render;

  /// Metin çıkarma kuralları (paragraf, üst bilgi, sayfa numarası) her
  /// değiştiğinde artırılır; okunmuş sayfalar saklı OCR satırlarından
  /// görüntüyü yeniden okumadan yeniden çıkarılır.
  static const textVersion = 3;

  final AppDatabase _db;
  final AppFiles _files;
  final PageImageCompressor _compressor;
  final RecognizePage _recognize;
  final RenderTidy _render;

  /// Sayfa okunup fotoğrafı küçülünce ya da silinince çağrılır.
  final VoidCallback? onFilesChanged;
  bool _running = false;

  /// Sayfanın fotoğrafını ve satırlarını değiştiren işler (okuma, düzenleme,
  /// geri alma) üst üste binmesin diye sırayla yapılır.
  Future<void> _last = Future.value();

  Future<T> _exclusive<T>(Future<T> Function() job) {
    final result = _last.then((_) => job());
    _last = result.then((_) {}, onError: (_) {});
    return result;
  }

  /// Kuyruğu çalıştırır; zaten çalışıyorsa bir şey yapmaz.
  Future<void> kick() async {
    if (_running) return;
    _running = true;
    try {
      await _exclusive(_reanalyzeIfOutdated);
      while (true) {
        final pending = await _db.pendingOcrPages();
        if (pending.isEmpty) break;
        for (final page in pending) {
          await _exclusive(() => _process(page.id));
        }
      }
    } finally {
      _running = false;
    }
  }

  Future<void> _process(int pageId) async {
    // Sırada beklerken değişmiş olabilir.
    final page = await _db.getPage(pageId);
    if (page == null || page.ocrStatus != OcrStatus.pending) return;
    try {
      final book = await _db.getBook(page.bookId);
      if (book == null || page.imagePath == null) return;
      final languages = [languageByCode(book.language).visionCode];
      // Yalnız ilk kez okunan (ya da tuval beklemiş) sayfa düzenlenir;
      // düzenlenmiş sayfa yeniden okunurken kendi fotoğrafı kullanılır ki
      // satır konumları görünen sayfaya uysun.
      final fresh = page.ocrLines == null || page.tidy == TidyState.waiting;
      final tidied = page.tidy == TidyState.done && !fresh;
      final path = _files.resolve(
        tidied ? page.imagePath! : await _files.bestPageImage(page.imagePath!),
      );
      var result = await _recognize(path, languages: languages);
      if (fresh) {
        final settings = await _db.readSettings();
        if (settings['tidy_pages'] != 'false') {
          final tidied = await _tidy(page, book, path, result, languages);
          result = tidied.after ?? result;
        } else if (page.tidy != null) {
          // Yeniden çekilen sayfa; eski fotoğrafın durumu geçersiz.
          await _db.updatePage(
            page.id,
            const PagesCompanion(tidy: Value(null), untidiedLines: Value(null)),
          );
        }
      }
      await _save(page, book, [
        for (final l in result.lines) OcrLine(l.text, l.box),
      ]);
    } catch (e) {
      debugPrint('Sayfa ${page.id} okunamadı: $e');
      await _db.updatePage(
        page.id,
        const PagesCompanion(ocrStatus: Value(OcrStatus.failed)),
      );
      return;
    }
    // Metin tam çözünürlükten okundu; saklanan fotoğraf artık küçülebilir.
    // Küçülemezse sayfa okunmuş kalır, fotoğraf olduğu gibi durur.
    try {
      final saved = await _db.getPage(page.id);
      if (saved?.imagePath case final path?) await _compressor.compress(path);
    } catch (e) {
      debugPrint('Sayfa ${page.id} sıkıştırılamadı: $e');
    }
    onFilesChanged?.call();
  }

  /// Okunmuş bir sayfayı sonradan düzenler. Metin yeniden okunmaz: saklı
  /// satırlar yeni yerlerine taşınır; vurgular, düzeltmeler, kartlar ve
  /// sayfa numarası olduğu gibi kalır. Kitabın tuvali henüz yoksa ve bu
  /// sayfadan da çıkmıyorsa [TidyState.waiting] döner, sayfa değişmez.
  /// Düzenlenecek durumda değilse null.
  Future<TidyState?> tidyExisting(int pageId) => _exclusive(() async {
    final page = await _db.getPage(pageId);
    if (page == null ||
        page.imagePath == null ||
        page.ocrStatus != OcrStatus.done ||
        page.tidy == TidyState.done) {
      return null;
    }
    final book = await _db.getBook(page.bookId);
    if (book == null) return null;
    final languages = [languageByCode(book.language).visionCode];
    final path = _files.resolve(await _files.bestPageImage(page.imagePath!));
    final read = await _recognize(path, languages: languages);
    final result = await _tidy(
      page,
      book,
      path,
      read,
      languages,
      existing: true,
    );
    return result.state;
  });

  /// Düzenlemeyi geri alır: çekildiği fotoğraf ve satır konumları döner,
  /// metin değişmez. [state] sayfanın yeni durumu. Orijinal fotoğraf
  /// silindiyse false.
  Future<bool> untidy(
    int pageId, {
    TidyState? state = TidyState.reverted,
  }) async {
    final restored = await _exclusive(() async {
      final page = await _db.getPage(pageId);
      if (page?.imagePath == null || page!.tidy != TidyState.done) return null;
      // Satırların saklanmadığı ilk sürümde düzenlenmiş sayfa yeniden okunur.
      final reread = page.untidiedLines == null;
      final ok = await _compressor.restore(
        page.imagePath!,
        commit: (path) => _db.updatePageIfImage(
          page.id,
          page.imagePath!,
          PagesCompanion(
            imagePath: Value(path),
            tidy: Value(state),
            untidiedLines: const Value(null),
            ocrLines: reread ? const Value.absent() : Value(page.untidiedLines),
            ocrStatus: reread
                ? const Value(OcrStatus.pending)
                : const Value.absent(),
          ),
        ),
      );
      return (ok: ok, reread: ok && reread);
    });
    if (restored == null) return false;
    if (restored.reread) await kick();
    return restored.ok;
  }

  /// Sayfayı düzenler; düzenlenmiş fotoğraftan okunan satırları döndürür.
  /// Düzenlenemediyse `after` null: fotoğraf ve [read] olduğu gibi kullanılır.
  /// [existing]: metni okunmuş sayfa (bkz. [tidyExisting]).
  Future<({TidyState state, VisionOcrResult? after})> _tidy(
    BookPage page,
    Book book,
    String path,
    VisionOcrResult read,
    List<String> languages, {
    bool existing = false,
  }) async {
    final size = read.imageSize;
    final known = book.canvasAspect != null && book.canvasLine != null;
    final lines = [
      for (final l in read.lines)
        TidyLine([
          for (final c in l.quad) Pt(c.dx * size.width, c.dy * size.height),
        ], confidence: l.confidence),
    ];
    final result = planTidy(
      lines,
      width: size.width,
      height: size.height,
      canvas: known
          ? BookCanvas(aspect: book.canvasAspect!, lineHeight: book.canvasLine!)
          : null,
    );
    Future<({TidyState state, VisionOcrResult? after})> leave(
      TidyState state,
    ) async {
      // Okunmuş sayfa "waiting" yazılırsa tuval belli olunca metni yeniden
      // okunurdu.
      if (!existing || state == TidyState.skipped) {
        await _db.updatePageIfImage(
          page.id,
          page.imagePath!,
          PagesCompanion(tidy: Value(state), untidiedLines: const Value(null)),
        );
      }
      return (state: state, after: null);
    }

    final plan = result.plan;
    if (plan == null) {
      return leave(
        result.outcome == TidyOutcome.waiting
            ? TidyState.waiting
            : TidyState.skipped,
      );
    }
    final output = '${_files.resolve(page.imagePath!)}.tidy';
    try {
      if (await _render(path, output, plan)) {
        final after = await _recognize(output, languages: languages);
        // Yazı kaybolduysa kırpma yanlıştır; sayfa olduğu gibi kalır.
        final before = _letters([for (final i in plan.kept) read.lines[i]]);
        if (_letters(after.lines) >= before * 0.95 &&
            await _compressor.replace(
              page.imagePath!,
              output,
              commit: (path) => _db.updatePageIfImage(
                page.id,
                page.imagePath!,
                PagesCompanion(
                  imagePath: Value(path),
                  tidy: const Value(TidyState.done),
                  untidiedLines: Value(
                    existing
                        ? page.ocrLines
                        : encodeOcrLines([
                            for (final l in read.lines) OcrLine(l.text, l.box),
                          ]),
                  ),
                  ocrLines: existing && page.ocrLines != null
                      ? Value(
                          encodeOcrLines(
                            _moved(
                              decodeOcrLines(page.ocrLines!),
                              size,
                              lines,
                              plan,
                            ),
                          ),
                        )
                      : const Value.absent(),
                ),
              ),
            )) {
          if (!known) {
            await _db.updateBook(
              book.id,
              BooksCompanion(
                canvasAspect: Value(plan.canvas.aspect),
                canvasLine: Value(plan.canvas.lineHeight),
              ),
            );
            await _db.requeueWaitingTidy(book.id);
          }
          return (state: TidyState.done, after: after);
        }
      }
    } catch (e) {
      // Var olan sayfa sonra yeniden denenebilsin.
      if (existing) rethrow;
      debugPrint('Sayfa ${page.id} düzenlenemedi: $e');
    } finally {
      final left = File(output);
      if (await left.exists()) await left.delete();
    }
    return leave(TidyState.skipped);
  }

  /// Saklı satırların düzenlenmiş fotoğraftaki yerleri. Kesilen yerde kalan
  /// satır (karşı sayfadan taşan yazı) 0-1 dışına düşer; metin ondan
  /// çıkarıldığı için atılmaz.
  static List<OcrLine> _moved(
    List<OcrLine> stored,
    Size size,
    List<TidyLine> read,
    TidyPlan plan,
  ) {
    final boxes = plan.mapBoxes([
      for (final l in stored)
        TidyRect(
          l.box.left * size.width,
          l.box.top * size.height,
          l.box.right * size.width,
          l.box.bottom * size.height,
        ),
    ], read);
    final w = plan.canvas.width;
    final h = plan.canvas.height;
    return [
      for (final (i, b) in boxes.indexed)
        OcrLine(
          stored[i].text,
          Rect.fromLTRB(b.left / w, b.top / h, b.right / w, b.bottom / h),
        ),
    ];
  }

  static int _letters(List<VisionLine> lines) =>
      lines.fold(0, (sum, l) => sum + l.text.replaceAll(' ', '').length);

  Future<void> _save(BookPage page, Book book, List<OcrLine> lines) async {
    final analyzed = analyzePage(
      lines,
      runningHeaders: [book.title, book.author],
      language: book.language,
    );
    await _db.updatePage(
      page.id,
      PagesCompanion(
        ocrText: Value(analyzed.text),
        ocrLines: Value(encodeOcrLines(lines)),
        printedPageNo: page.pageNoManual
            ? const Value.absent()
            : Value(analyzed.printedPageNo),
        ocrStatus: const Value(OcrStatus.done),
      ),
    );
    await migratePageAnchors(
      _db,
      page: page,
      oldText: page.ocrText,
      newText: analyzed.text,
      language: book.language,
    );
    // Ayarlarda "fotoğrafları sakla" kapalıysa metin okununca silinir.
    final settings = await _db.readSettings();
    if (settings['keep_page_images'] == 'false' && page.imagePath != null) {
      await _db.updatePage(
        page.id,
        const PagesCompanion(imagePath: Value(null)),
      );
      await _files.deleteIfExists(page.imagePath);
    }
  }

  Future<void> _reanalyzeIfOutdated() async {
    final settings = await _db.readSettings();
    if (int.tryParse(settings['text_version'] ?? '') == textVersion) return;
    for (final book in await _db.watchBooks().first) {
      for (final page in await _db.getPages(book.id)) {
        if (page.ocrStatus != OcrStatus.done || page.ocrLines == null) continue;
        await _save(page, book, decodeOcrLines(page.ocrLines!));
      }
    }
    await _db.writeSetting('text_version', '$textVersion');
  }

  /// Sayfayı yeniden okunmak üzere kuyruğa koyar.
  Future<void> retry(int pageId) async {
    await _db.updatePage(
      pageId,
      const PagesCompanion(ocrStatus: Value(OcrStatus.pending)),
    );
    await kick();
  }
}
