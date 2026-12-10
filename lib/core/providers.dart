import 'dart:convert';
import 'dart:ui';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'db/database.dart';
import 'files/app_files.dart';
import 'ocr/page_numbering.dart';
import 'ocr/page_ocr_queue.dart';
import 'ocr/page_text.dart';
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
  return [
    for (final p in pages)
      if (p.isToc && p.ocrLines != null)
        ...parseToc([
          for (final l in jsonDecode(p.ocrLines!) as List)
            OcrLine(
              l[0] as String,
              Rect.fromLTRB(
                (l[1] as num).toDouble(),
                (l[2] as num).toDouble(),
                (l[3] as num).toDouble(),
                (l[4] as num).toDouble(),
              ),
            ),
        ]),
  ];
});

/// Kitap kimliği → taranan sayfa sayısı.
final pageCountsProvider = StreamProvider<Map<int, int>>(
  (ref) => ref.watch(databaseProvider).watchPageCounts(),
);

final ocrQueueProvider = Provider<PageOcrQueue>(
  (ref) =>
      PageOcrQueue(ref.watch(databaseProvider), ref.watch(appFilesProvider)),
);
