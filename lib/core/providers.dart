import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'db/database.dart';
import 'dictionary/dictionary.dart';
import 'files/app_files.dart';
import 'levels/cefr.dart';
import 'ocr/chapters.dart';
import 'ocr/page_numbering.dart';
import 'ocr/page_image_compressor.dart';
import 'ocr/page_lines_cache.dart';
import 'ocr/page_ocr_queue.dart';
import 'ocr/toc_parser.dart';

/// main() içinde gerçek örneklerle değiştirilir.
final databaseProvider = Provider<AppDatabase>(
  (ref) => throw UnimplementedError('databaseProvider main() içinde verilir'),
);

final appFilesProvider = Provider<AppFiles>(
  (ref) => throw UnimplementedError('appFilesProvider main() içinde verilir'),
);

final booksProvider = StreamProvider<List<Book>>(
  (ref) => ref.watch(databaseProvider).watchBooks(),
);

final bookProvider = StreamProvider.family<Book?, int>(
  (ref, id) => ref.watch(databaseProvider).watchBook(id),
);

final pagesProvider = StreamProvider.family<List<BookPage>, int>(
  (ref, bookId) => ref.watch(databaseProvider).watchPages(bookId),
);

/// Kitabın gerçekten okunan sayfaları (bkz. `PageReads`).
final readPagesProvider = StreamProvider.family<Set<int>, int>(
  (ref, bookId) => ref.watch(databaseProvider).watchReadPageIds(bookId),
);

final pageProvider = StreamProvider.family<BookPage?, int>(
  (ref, id) => ref.watch(databaseProvider).watchPage(id),
);

/// Bir kitabın sayfa kimliği → gösterilecek numara (okunan, elle girilen ya
/// da sıradan çıkarılan). Numarası bulunamayan sayfa haritada yoktur.
final pageNumbersProvider = Provider.family<Map<int, PageNo>, int>((
  ref,
  bookId,
) {
  final pages = ref.watch(pagesProvider(bookId)).value ?? const [];
  final numbers = inferPageNumbers([
    for (final p in pages) (number: p.printedPageNo, manual: p.pageNoManual),
  ]);
  return {
    for (var i = 0; i < pages.length; i++)
      if (numbers[i] != null) pages[i].id: numbers[i]!,
  };
});

/// İçindekiler sayfası olarak işaretlenen sayfalardan çıkarılan bölümler.
final tocProvider = Provider.family<List<TocEntry>, int>((ref, bookId) {
  final pages = ref.watch(pagesProvider(bookId)).value ?? const [];
  return [for (final p in pages) ...tocOfPage(p)];
});

final bookmarksProvider = StreamProvider.family<List<Bookmark>, int>(
  (ref, bookId) => ref.watch(databaseProvider).watchBookmarks(bookId),
);

final highlightsProvider = StreamProvider.family<List<Highlight>, int>(
  (ref, bookId) => ref.watch(databaseProvider).watchHighlights(bookId),
);

final highlightByIdProvider = StreamProvider.family<Highlight?, int>(
  (ref, id) => ref.watch(databaseProvider).watchHighlight(id),
);

/// Gömülü sözlük; ilk kullanımda açılır.
final dictionaryProvider = FutureProvider<Dictionary>((ref) async {
  final dict = await Dictionary.open();
  ref.onDispose(dict.close);
  return dict;
});

final cardsProvider = StreamProvider<List<VocabCard>>(
  (ref) => ref.watch(databaseProvider).watchCards(),
);

/// Kaydedilen kelimelerin metinde aranacak biçimleri: küçük harfli biçim →
/// kart. Kökün bütün çekimleri sözlükten gelir (run → runs, ran, running).
final savedWordsProvider = Provider.family<Map<String, VocabCard>, String>((
  ref,
  sourceLanguage,
) {
  final cards = ref.watch(cardsProvider).value ?? const [];
  final dict = ref.watch(dictionaryProvider).value;
  final map = <String, VocabCard>{};
  for (final c in cards.where((c) => c.sourceLanguage == sourceLanguage)) {
    final forms = {
      c.lemma.toLowerCase(),
      c.surfaceForm.toLowerCase(),
      if (dict != null && sourceLanguage == 'en')
        for (final f in dict.formsOf(c.lemma)) f.toLowerCase(),
    };
    for (final f in forms) {
      map.putIfAbsent(f, () => c);
    }
  }
  return map;
});

/// Kullanıcının eklediği anlamlar: "kaynak>hedef:kelime" → kayıt.
final userWordsProvider = StreamProvider<Map<String, UserWord>>(
  (ref) => ref
      .watch(databaseProvider)
      .watchUserWords()
      .map(
        (list) => {
          for (final u in list)
            '${u.sourceLanguage}>${u.targetLanguage}:${u.word}': u,
        },
      ),
);

/// Bugün tekrarı gelen kart sayısı.
final dueCountProvider = StreamProvider<int>(
  (ref) => ref.watch(databaseProvider).watchDueCount(),
);

/// Aynı köke sahip kart (varsa).
final cardForProvider =
    StreamProvider.family<
      VocabCard?,
      ({String lemma, String source, String target})
    >(
      (ref, k) =>
          ref.watch(databaseProvider).watchCardFor(k.lemma, k.source, k.target),
    );

/// Kitabın bölümleri. İçindekiler sayfası işaretliyse oradan (sayfa
/// numarasıyla taranan sayfaya bağlanır), yoksa bölüm açılış sayfalarından
/// otomatik bulunur.
final chaptersProvider = Provider.family<List<Chapter>, int>((ref, bookId) {
  final pages = ref.watch(pagesProvider(bookId)).value ?? const [];
  final numbers = ref.watch(pageNumbersProvider(bookId));
  final toc = ref.watch(tocProvider(bookId));
  if (toc.isNotEmpty) {
    final indexByNumber = <int, int>{};
    for (var i = 0; i < pages.length; i++) {
      final n = numbers[pages[i].id]?.number;
      if (n != null) indexByNumber.putIfAbsent(n, () => i);
    }
    return [
      for (final e in toc)
        Chapter(e.title, pageNo: e.page, pageIndex: indexByNumber[e.page]),
    ];
  }
  return [
    for (var i = 0; i < pages.length; i++)
      if (chapterHeadingOfPage(pages[i]) case final title?)
        Chapter(title, pageNo: numbers[pages[i].id]?.number, pageIndex: i),
  ];
});

/// Kitap kimliği → taranan sayfa sayısı.
final pageCountsProvider = StreamProvider<Map<int, int>>(
  (ref) => ref.watch(databaseProvider).watchPageCounts(),
);

final cardCountsProvider = StreamProvider<Map<int, int>>(
  (ref) => ref.watch(databaseProvider).watchCardCounts(),
);

final highlightCountsProvider = StreamProvider<Map<int, int>>(
  (ref) => ref.watch(databaseProvider).watchHighlightCounts(),
);

final readingProgressProvider = StreamProvider<Map<int, double>>(
  (ref) => ref.watch(databaseProvider).watchReadingProgress(),
);

final activityProvider = StreamProvider<Map<String, ActivityDay>>(
  (ref) => ref.watch(databaseProvider).watchActivity(),
);

final pageImageCompressorProvider = Provider<PageImageCompressor>(
  (ref) => PageImageCompressor(ref.watch(appFilesProvider)),
);

final ocrQueueProvider = Provider<PageOcrQueue>(
  (ref) => PageOcrQueue(
    ref.watch(databaseProvider),
    ref.watch(appFilesProvider),
    ref.watch(pageImageCompressorProvider),
    onFilesChanged: () => ref.read(storageChangesProvider.notifier).bump(),
  ),
);

/// Kitap dosyaları değişince artar; kapladığı yer yeniden hesaplanır.
final storageChangesProvider = NotifierProvider<StorageChanges, int>(
  StorageChanges.new,
);

class StorageChanges extends Notifier<int> {
  @override
  int build() => 0;

  void bump() => state++;
}

/// Kitabın telefonda kapladığı yer (bayt).
final bookSizeProvider = FutureProvider.family<int, int>((ref, bookId) {
  ref.watch(storageChangesProvider);
  // Sayfa eklenince ve silinince de yenilenir.
  ref.watch(pageCountsProvider.select((counts) => counts.value?[bookId]));
  final covers = ref.watch(
    bookProvider(bookId).select(
      (b) => (b.value?.coverPath, b.value?.backCoverPath, b.value?.spinePath),
    ),
  );
  return ref
      .watch(appFilesProvider)
      .bookSize(bookId, covers: [covers.$1, covers.$2, covers.$3]);
});

/// Bütün kitapların kapladığı yer ve bunun orijinal fotoğraflara düşeni.
final storageUsageProvider = FutureProvider<({int total, int originals})>((
  ref,
) async {
  ref.watch(storageChangesProvider);
  ref.watch(pageCountsProvider);
  final files = ref.watch(appFilesProvider);
  return (
    total: await files.booksSize(),
    originals: await files.originalsSize(),
  );
});

/// Kitabın seviyesi (CEFR), taranmış bütün sayfalarının metninden. Yalnız
/// İngilizce kitaplarda; metin azsa null. Sayfalar değişince yeniden sayılır.
final bookLevelProvider = FutureProvider.family<BookLevel?, int>((
  ref,
  bookId,
) async {
  final book = ref.watch(bookProvider(bookId)).value;
  if (book == null || book.language != 'en') return null;
  final dict = ref.watch(dictionaryProvider).value;
  // Yalnız metinler değişince yeniden sayılır (sayfa listesi tarama
  // sürerken numara, durum gibi başka alanlar için de sık değişir).
  final texts = ref.watch(
    pagesProvider(bookId).select((a) => _PageTexts.of(a.value)),
  );
  if (dict == null || texts == null || texts.list.isEmpty) return null;
  return bookLevelOfAsync(texts.list, dict);
});

/// Sayfa metinleri; içerikleri aynıysa eşit sayılır.
class _PageTexts {
  const _PageTexts(this.list);

  static _PageTexts? of(List<BookPage>? pages) =>
      pages == null ? null : _PageTexts([for (final p in pages) p.ocrText]);

  final List<String> list;

  @override
  bool operator ==(Object other) {
    if (other is! _PageTexts || other.list.length != list.length) return false;
    for (var i = 0; i < list.length; i++) {
      if (other.list[i] != list[i]) return false;
    }
    return true;
  }

  @override
  int get hashCode => Object.hashAll(list);
}
