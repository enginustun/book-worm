import 'package:bookworm/core/db/database.dart';
import 'package:bookworm/core/files/app_files.dart';
import 'package:bookworm/core/lookup/book_lookup.dart';
import 'package:bookworm/core/providers.dart';
import 'package:bookworm/core/settings/app_settings.dart';
import 'package:bookworm/features/bookshelf/shelf_book_preview.dart';
import 'package:bookworm/l10n/app_localizations.dart';
import 'package:drift/drift.dart' show DatabaseConnection, Value;
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  late AppDatabase db;

  setUp(
    () => db = AppDatabase(
      DatabaseConnection(
        NativeDatabase.memory(),
        closeStreamsSynchronously: true,
      ),
    ),
  );
  tearDown(() => db.close());

  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 8; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 20)),
      );
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  Future<Book> open(
    WidgetTester tester,
    _FakeLookup lookup, {
    bool internet = true,
  }) async {
    tester.view.physicalSize = const Size(1179, 2556);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    final book = (await tester.runAsync(() async {
      final id = await db.addBook(
        BooksCompanion.insert(title: lookup.title, author: Value('Andy Weir')),
      );
      return db.getBook(id);
    }))!;
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          databaseProvider.overrideWithValue(db),
          appFilesProvider.overrideWithValue(_FakeFiles()),
          bookLookupProvider.overrideWithValue(lookup),
          initialSettingsProvider.overrideWithValue(
            AppSettings(uiLanguage: 'tr', internetFeatures: internet),
          ),
        ],
        child: MaterialApp(
          locale: const Locale('tr'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Builder(
            builder: (context) => Scaffold(
              body: TextButton(
                onPressed: () => showShelfBook(
                  context,
                  book,
                  const Rect.fromLTWH(100, 300, 30, 200),
                ),
                child: const Text('aç'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('aç'));
    await settle(tester);
    return book;
  }

  testWidgets('bulunan kapaklar listelenir, seçilen takılır', (tester) async {
    final lookup = _FakeLookup('The Martian');
    final book = await open(tester, lookup);
    expect(find.text('Eksikleri tamamla'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('preview_fetch_cover')));
    await settle(tester);
    // Kesin eşleşmede de hemen takılmaz: liste gelir.
    expect(lookup.downloaded, isEmpty);
    expect(find.byKey(const ValueKey('cover_option_1')), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('cover_option_1')));
    await settle(tester);
    expect(lookup.downloaded, ['https://x/m2.jpg']);
    final saved = await tester.runAsync(() => db.getBook(book.id));
    expect(saved!.coverPath, 'books/cover.jpg');
    // Kapak takıldı: arka kapak istenir, internetten yeniden getirilebilir.
    expect(find.text('Eksikleri tamamla'), findsNothing);
    expect(find.text('Arka kapağı ekle'), findsOneWidget);
    expect(find.byKey(const ValueKey('preview_fetch_cover')), findsOneWidget);
  });

  testWidgets('baskının arka kapağı da seçilir; sonra yeniden çek görünür', (
    tester,
  ) async {
    final lookup = _FakeLookup('The Martian');
    final book = await open(tester, lookup);
    expect(find.byKey(const ValueKey('preview_retake_cover')), findsNothing);
    await tester.tap(find.byKey(const ValueKey('preview_fetch_cover')));
    await settle(tester);
    await tester.tap(find.byKey(const ValueKey('cover_option_2')));
    await settle(tester);
    // Ön kapak takıldı, arka kapak seçeneği geldi.
    expect(find.text('Arka kapak da bulundu: istersen seç'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('cover_option_0')));
    await settle(tester);
    expect(lookup.downloaded, ['https://x/m3.jpg', 'https://x/m3b.jpg']);
    final saved = await tester.runAsync(() => db.getBook(book.id));
    expect(saved!.coverPath, 'books/cover.jpg');
    expect(saved.backCoverPath, 'books/back.jpg');
    // İkisi de var: eksik tamamlama yerine kapağı yeniden çekme; internetten
    // yeniden getirme de duruyor.
    expect(find.byKey(const ValueKey('preview_complete')), findsNothing);
    expect(find.byKey(const ValueKey('preview_retake_cover')), findsOneWidget);
    expect(find.byKey(const ValueKey('preview_fetch_cover')), findsOneWidget);
  });

  testWidgets('bulunamazsa not gösterilir, kapak değişmez', (tester) async {
    final lookup = _FakeLookup('Bilinmeyen Kitap');
    final book = await open(tester, lookup);
    await tester.tap(find.byKey(const ValueKey('preview_fetch_cover')));
    await settle(tester);
    expect(
      find.text('İnternette bu kitabın kapağı bulunamadı'),
      findsOneWidget,
    );
    final saved = await tester.runAsync(() => db.getBook(book.id));
    expect(saved!.coverPath, isNull);
  });

  testWidgets('fotoğraflar penceresinden kapak internetten değiştirilir', (
    tester,
  ) async {
    final lookup = _FakeLookup('The Martian');
    final book = await open(tester, lookup);
    await tester.tap(find.byKey(const ValueKey('preview_photos')));
    await settle(tester);
    expect(find.text('Ön kapak ekle'), findsOneWidget);
    expect(find.text('Arka kapak ekle'), findsOneWidget);
    expect(find.text('Sırt fotoğrafı ekle'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('photo_front_online')));
    await settle(tester);
    await tester.tap(find.byKey(const ValueKey('cover_option_0')));
    await settle(tester);
    final saved = await tester.runAsync(() => db.getBook(book.id));
    expect(saved!.coverPath, 'books/cover.jpg');
    expect(lookup.downloaded, ['https://x/m.jpg']);
  });

  testWidgets('internet özellikleri kapalıyken düğme yok', (tester) async {
    await open(tester, _FakeLookup('The Martian'), internet: false);
    expect(find.text('Eksikleri tamamla'), findsOneWidget);
    expect(find.byKey(const ValueKey('preview_fetch_cover')), findsNothing);
    await tester.tap(find.byKey(const ValueKey('preview_photos')));
    await settle(tester);
    expect(find.text('Ön kapak ekle'), findsOneWidget);
    expect(find.byKey(const ValueKey('photo_front_online')), findsNothing);
  });
}

class _FakeLookup extends BookLookup {
  _FakeLookup(this.title);

  final String title;
  final downloaded = <String>[];

  @override
  Future<BookMatch?> find(String title, String author) async {
    if (title != 'The Martian') return null;
    const m = BookMatch(
      title: 'The Martian',
      author: 'Andy Weir',
      coverUrl: 'https://x/m.jpg',
      source: LookupSource.openLibrary,
    );
    return m.copyWith(score: scoreMatch(title, author, m));
  }

  @override
  Future<List<CoverOption>> coverOptions(
    BookMatch match,
    String title,
    String author,
  ) async => [
    match.cover,
    const CoverOption(
      url: 'https://x/m2.jpg',
      source: LookupSource.openLibrary,
    ),
    const CoverOption(
      url: 'https://x/m3.jpg',
      source: LookupSource.openLibrary,
      extraImages: ['https://x/m3b.jpg'],
    ),
  ];

  @override
  Future<String> downloadCover(String url) async {
    downloaded.add(url);
    return '/tmp/yok_m.jpg';
  }
}

class _FakeFiles extends AppFiles {
  _FakeFiles() : super.at('/tmp');

  @override
  Future<String> saveBookImage(String tempPath, {required String name}) async =>
      'books/$name.jpg';
}
