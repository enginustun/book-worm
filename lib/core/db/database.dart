import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';

part 'database.g.dart';

/// Tarama durumu: henüz sayfa yok, taranıyor (sayfa var), tamamlandı.
enum ScanStatus { none, scanning, done }

/// Kitap. Dosya yolları uygulama belgeler klasörüne göredir (iOS'ta
/// uygulama klasörünün yolu güncellemelerde değişebildiği için).
class Books extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get title => text()();
  TextColumn get author => text().withDefault(const Constant(''))();
  TextColumn get coverPath => text().nullable()();
  TextColumn get backCoverPath => text().nullable()();

  /// Kitap dili, ISO 639-1 (en, tr, ...).
  TextColumn get language => text().withDefault(const Constant('en'))();
  IntColumn get totalPages => integer().nullable()();
  TextColumn get scanStatus =>
      textEnum<ScanStatus>().withDefault(Constant(ScanStatus.none.name))();
  IntColumn get lastReadPageId => integer().nullable()();
  IntColumn get lastReadOffset => integer().nullable()();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
  DateTimeColumn get lastReadAt => dateTime().nullable()();
}

/// Anahtar-değer ayarlar.
class Settings extends Table {
  TextColumn get key => text()();
  TextColumn get value => text()();

  @override
  Set<Column> get primaryKey => {key};
}

@DriftDatabase(tables: [Books, Settings])
class AppDatabase extends _$AppDatabase {
  AppDatabase([QueryExecutor? executor])
    : super(executor ?? driftDatabase(name: 'bookworm'));

  @override
  int get schemaVersion => 1;

  // --- Kitaplar ---

  /// Son okunan en üstte, hiç okunmamışlar eklenme tarihine göre.
  Stream<List<Book>> watchBooks() =>
      (select(books)..orderBy([
            (b) => OrderingTerm(
              expression: b.lastReadAt,
              mode: OrderingMode.desc,
              nulls: NullsOrder.last,
            ),
            (b) => OrderingTerm.desc(b.createdAt),
          ]))
          .watch();

  Stream<Book?> watchBook(int id) =>
      (select(books)..where((b) => b.id.equals(id))).watchSingleOrNull();

  Future<Book?> getBook(int id) =>
      (select(books)..where((b) => b.id.equals(id))).getSingleOrNull();

  Future<int> addBook(BooksCompanion book) => into(books).insert(book);

  Future<void> updateBook(int id, BooksCompanion changes) =>
      (update(books)..where((b) => b.id.equals(id))).write(changes);

  Future<void> deleteBook(int id) =>
      (delete(books)..where((b) => b.id.equals(id))).go();

  // --- Ayarlar ---

  Future<Map<String, String>> readSettings() async {
    final rows = await select(settings).get();
    return {for (final r in rows) r.key: r.value};
  }

  Future<void> writeSetting(String key, String value) => into(settings)
      .insertOnConflictUpdate(SettingsCompanion.insert(key: key, value: value));
}
