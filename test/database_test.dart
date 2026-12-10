import 'package:bookworm/core/db/database.dart';
import 'package:bookworm/core/providers.dart';
import 'package:bookworm/core/settings/app_settings.dart';
import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('ayarlar varsayılanları: kitap dili en, hedef dil tr', () async {
    final db = AppDatabase(NativeDatabase.memory());
    final s = AppSettings.fromMap(await db.readSettings());
    expect(s.defaultBookLanguage, 'en');
    expect(s.targetLanguage, 'tr');
    await db.writeSetting('target_language', 'de');
    expect(AppSettings.fromMap(await db.readSettings()).targetLanguage, 'de');
    await db.close();
  });

  test('çift sayfa ayarı değişir ve kalıcıdır', () async {
    final db = AppDatabase(NativeDatabase.memory());
    final container = ProviderContainer(
      overrides: [databaseProvider.overrideWithValue(db)],
    );
    addTearDown(container.dispose);
    expect(container.read(settingsProvider).spreadScan, isFalse);
    await container.read(settingsProvider.notifier).setSpreadScan(true);
    expect(container.read(settingsProvider).spreadScan, isTrue);
    expect(
      container
          .read(settingsProvider)
          .copyWith(targetLanguage: 'de')
          .spreadScan,
      isTrue,
    );
    expect(AppSettings.fromMap(await db.readSettings()).spreadScan, isTrue);
    await db.close();
  });

  test('son okunan kitap en üstte', () async {
    final db = AppDatabase(NativeDatabase.memory());
    final a = await db.addBook(BooksCompanion.insert(title: 'A'));
    await db.addBook(BooksCompanion.insert(title: 'B'));
    await db.updateBook(a, BooksCompanion(lastReadAt: Value(DateTime.now())));
    final books = await db.watchBooks().first;
    expect(books.first.title, 'A');
    await db.close();
  });

  test(
    'sayfalar sırayla eklenir, kitap taranıyor olur, kitapla silinir',
    () async {
      final db = AppDatabase(NativeDatabase.memory());
      final book = await db.addBook(BooksCompanion.insert(title: 'A'));
      final p1 = await db.addPage(book, 'a.jpg');
      final p2 = await db.addPage(book, 'b.jpg');
      var pages = await db.getPages(book);
      expect(pages.map((p) => p.sortIndex), [0, 1]);
      expect((await db.getBook(book))!.scanStatus, ScanStatus.scanning);
      expect(pages.first.ocrStatus, OcrStatus.pending);

      await db.reorderPages([p2, p1]);
      pages = await db.getPages(book);
      expect(pages.map((p) => p.id), [p2, p1]);

      await db.deleteBook(book);
      expect(await db.getPages(book), isEmpty);
      await db.close();
    },
  );
}
