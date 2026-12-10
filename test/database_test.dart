import 'package:bookworm/core/db/database.dart';
import 'package:bookworm/core/settings/app_settings.dart';
import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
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

  test('son okunan kitap en üstte', () async {
    final db = AppDatabase(NativeDatabase.memory());
    final a = await db.addBook(BooksCompanion.insert(title: 'A'));
    await db.addBook(BooksCompanion.insert(title: 'B'));
    await db.updateBook(a, BooksCompanion(lastReadAt: Value(DateTime.now())));
    final books = await db.watchBooks().first;
    expect(books.first.title, 'A');
    await db.close();
  });
}
