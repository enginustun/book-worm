import 'dart:convert';

import 'package:drift/drift.dart' show Value;
import 'package:flutter/foundation.dart';

import '../db/database.dart';
import '../files/app_files.dart';
import '../languages/languages.dart';
import 'page_image_compressor.dart';
import 'page_text.dart';
import 'vision_ocr.dart';

/// Bekleyen sayfaları sırayla Apple Vision ile okur. Tarama ekranı
/// beklemez; uygulama kapanıp açılınca kalan sayfalar kaldığı yerden okunur.
class PageOcrQueue {
  PageOcrQueue(this._db, this._files, this._compressor, {this.onFilesChanged});

  /// Metin çıkarma kuralları (paragraf, üst bilgi, sayfa numarası) her
  /// değiştiğinde artırılır; okunmuş sayfalar saklı OCR satırlarından
  /// görüntüyü yeniden okumadan yeniden çıkarılır.
  static const textVersion = 2;

  final AppDatabase _db;
  final AppFiles _files;
  final PageImageCompressor _compressor;

  /// Sayfa okunup fotoğrafı küçülünce ya da silinince çağrılır.
  final VoidCallback? onFilesChanged;
  bool _running = false;

  /// Kuyruğu çalıştırır; zaten çalışıyorsa bir şey yapmaz.
  Future<void> kick() async {
    if (_running) return;
    _running = true;
    try {
      await _reanalyzeIfOutdated();
      while (true) {
        final pending = await _db.pendingOcrPages();
        if (pending.isEmpty) break;
        for (final page in pending) {
          await _process(page);
        }
      }
    } finally {
      _running = false;
    }
  }

  Future<void> _process(BookPage page) async {
    try {
      final book = await _db.getBook(page.bookId);
      if (book == null || page.imagePath == null) return;
      final result = await VisionOcr.recognizeFile(
        // Sıkıştırılmış sayfa yeniden okunurken orijinali kullanılır.
        _files.resolve(await _files.bestPageImage(page.imagePath!)),
        languages: [languageByCode(book.language).visionCode],
      );
      final lines = [for (final l in result.lines) OcrLine(l.text, l.box)];
      await _save(page, book, lines);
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

  Future<void> _save(BookPage page, Book book, List<OcrLine> lines) async {
    final analyzed = analyzePage(
      lines,
      runningHeaders: [book.title, book.author],
    );
    await _db.updatePage(
      page.id,
      PagesCompanion(
        ocrText: Value(analyzed.text),
        ocrLines: Value(
          jsonEncode([
            for (final l in lines)
              [l.text, l.box.left, l.box.top, l.box.right, l.box.bottom],
          ]),
        ),
        printedPageNo: page.pageNoManual
            ? const Value.absent()
            : Value(analyzed.printedPageNo),
        ocrStatus: const Value(OcrStatus.done),
      ),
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
