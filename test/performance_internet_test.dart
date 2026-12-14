import 'package:bookworm/core/db/database.dart';
import 'package:bookworm/core/ocr/page_lines_cache.dart';
import 'package:bookworm/core/ocr/page_text.dart';
import 'package:bookworm/core/providers.dart';
import 'package:bookworm/core/settings/app_settings.dart';
import 'package:bookworm/widgets/sized_file_image.dart';
import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  group('decodeSide', () {
    test('dikey kutuda boy, 128 px basamakla', () {
      // 100×150 kutu, 3x ekran: 450 px → 512.
      expect(decodeSide(const Size(100, 150), 3), 512);
    });

    test('geniş kutuda kapağın doldurabilmesi için en hesaba katılır', () {
      // 150×150: 150 / 0.6 = 250 → 750 → 768.
      expect(decodeSide(const Size(150, 150), 3), 768);
    });

    test('boyut belli değilse tam boy', () {
      expect(decodeSide(Size.infinite, 3), isNull);
      expect(decodeSide(Size.zero, 3), isNull);
    });
  });

  group('watchPages', () {
    late AppDatabase db;
    setUp(() => db = AppDatabase(NativeDatabase.memory()));
    tearDown(() => db.close());

    test('untidiedLines okunmaz, diğer alanlar gelir', () async {
      final book = await db.addBook(BooksCompanion.insert(title: 'A'));
      final page = await db.addPage(book, 'books/1/p1.jpg');
      await db.updatePage(
        page,
        const PagesCompanion(
          ocrText: Value('Merhaba'),
          ocrLines: Value('[]'),
          untidiedLines: Value('[["x",0,0,1,1]]'),
          tidy: Value(TidyState.done),
          ocrStatus: Value(OcrStatus.done),
        ),
      );
      final pages = await db.watchPages(book).first;
      expect(pages.single.ocrText, 'Merhaba');
      expect(pages.single.ocrLines, '[]');
      expect(pages.single.tidy, TidyState.done);
      expect(pages.single.ocrStatus, OcrStatus.done);
      expect(pages.single.untidiedLines, isNull);
      expect((await db.getPage(page))!.untidiedLines, isNotNull);
    });

    test('başka kitabın sayfası değişince yeniden yayılmaz', () async {
      final a = await db.addBook(BooksCompanion.insert(title: 'A'));
      final b = await db.addBook(BooksCompanion.insert(title: 'B'));
      await db.addPage(a, 'books/1/p1.jpg');
      final other = await db.addPage(b, 'books/2/p1.jpg');
      final events = <List<BookPage>>[];
      final sub = db.watchPages(a).listen(events.add);
      await pumpEventQueue();
      expect(events, hasLength(1));
      await db.updatePage(other, const PagesCompanion(ocrText: Value('x')));
      await pumpEventQueue();
      expect(events, hasLength(1));
      await sub.cancel();
    });
  });

  test('içindekiler ve bölüm başlığı satırlar değişince yeniden çıkarılır', () {
    BookPage page(String lines, {bool toc = false}) => BookPage(
      id: 99,
      bookId: 1,
      sortIndex: 0,
      isToc: toc,
      pageNoManual: false,
      ocrText: '',
      ocrLines: lines,
      ocrStatus: OcrStatus.done,
      createdAt: DateTime(2026),
    );
    const heading = OcrLine('Chapter 1', Rect.fromLTRB(0.4, 0.30, 0.6, 0.33));
    const body = OcrLine(
      'It was a cold day.',
      Rect.fromLTRB(0.1, 0.6, 0.9, 0.63),
    );
    final first = encodeOcrLines([heading, body]);
    expect(tocOfPage(page(first)), isEmpty);
    expect(chapterHeadingOfPage(page(first)), 'Chapter 1');
    expect(chapterHeadingOfPage(page(first)), 'Chapter 1');
    // Aynı sayfa yeniden okunup başlık gidince önbellek eskiyi vermez.
    expect(chapterHeadingOfPage(page(encodeOcrLines([body]))), isNull);
  });

  group('internet özellikleri', () {
    test(
      'varsayılan açık; kapatılınca kalıcı ve kapak araması kapanır',
      () async {
        final db = AppDatabase(NativeDatabase.memory());
        final container = ProviderContainer(
          overrides: [databaseProvider.overrideWithValue(db)],
        );
        addTearDown(container.dispose);
        expect(container.read(settingsProvider).internetFeatures, isTrue);
        expect(container.read(settingsProvider).coverLookupAllowed, isTrue);
        await container
            .read(settingsProvider.notifier)
            .setInternetFeatures(false);
        expect(container.read(settingsProvider).coverLookupAllowed, isFalse);
        final saved = AppSettings.fromMap(await db.readSettings());
        expect(saved.internetFeatures, isFalse);
        expect(saved.onlineCoverLookup, isTrue);
        await db.close();
      },
    );
  });
}
