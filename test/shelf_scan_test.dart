import 'package:bookworm/app/app.dart';
import 'package:bookworm/app/router.dart';
import 'package:bookworm/core/db/database.dart';
import 'package:bookworm/core/dictionary/dictionary.dart';
import 'package:bookworm/core/files/app_files.dart';
import 'package:bookworm/core/lookup/book_lookup.dart';
import 'package:bookworm/core/providers.dart';
import 'package:bookworm/core/settings/app_settings.dart';
import 'package:bookworm/features/add_book/add_book_screen.dart';
import 'package:bookworm/features/shelf_scan/shelf_scan_screen.dart';
import 'package:bookworm/l10n/app_localizations.dart';
import 'package:drift/drift.dart' show DatabaseConnection, Value;
import 'package:drift/native.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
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
    for (var i = 0; i < 6; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 20)),
      );
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  testWidgets('raf fotoğrafından kitaplar seçilip rafa eklenir', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1179, 2556);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    await tester.runAsync(
      () => db.addBook(BooksCompanion.insert(title: 'The Martian')),
    );
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      const MethodChannel('bookworm/vision_ocr'),
      (call) async => switch (call.method) {
        'detectShelfSpines' => [
          {
            'left': 0.1,
            'top': 0.2,
            'width': 0.05,
            'height': 0.6,
            'lines': [
              {'text': 'FAHRENHEIT 451 RAY BRADBURY', 'size': 34.0},
            ],
          },
          {
            'left': 0.2,
            'top': 0.2,
            'width': 0.05,
            'height': 0.6,
            'lines': [
              {'text': 'THE MARTIAN ANDY WEIR', 'size': 30.0},
            ],
          },
        ],
        'cropQuad' => '/tmp/yok_${call.arguments['corners'][0]}.jpg',
        _ => null,
      },
    );
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          databaseProvider.overrideWithValue(db),
          appFilesProvider.overrideWithValue(_FakeFiles()),
          dictionaryProvider.overrideWith(
            (ref) async => Dictionary.file('assets/dict/en_tr.sqlite'),
          ),
          initialSettingsProvider.overrideWithValue(
            const AppSettings(uiLanguage: 'tr'),
          ),
        ],
        child: MaterialApp(
          locale: const Locale('tr'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Builder(
            builder: (context) => Scaffold(
              body: TextButton(
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) =>
                        const ShelfScanScreen(photo: '/tmp/raf.jpg'),
                  ),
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
    expect(find.text('Fahrenheit 451'), findsOneWidget);
    expect(find.text('Ray Bradbury'), findsOneWidget);
    // Kitaplıkta olan işaretli gelir ve seçili değildir.
    expect(find.text('Kitaplıkta var: The Martian'), findsOneWidget);
    expect(find.text('Rafa ekle (1)'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('shelf_scan_add')));
    await settle(tester);
    expect(find.text('1 kitap rafa eklendi'), findsOneWidget);
    final books = await tester.runAsync(db.getBooks);
    final added = books!.firstWhere((b) => b.title == 'Fahrenheit 451');
    expect(added.author, 'Ray Bradbury');
    expect(added.spinePath, 'books/spine.jpg');
    // Kitaplıktaki tek kitabın yeri yok: yeni raf açılır (varsayılan 3).
    expect(added.shelf, 3);
    expect(added.shelfOrder, 0);
  });

  testWidgets('eksikleri tamamlama var olan kitabı günceller', (tester) async {
    tester.view.physicalSize = const Size(1179, 2556);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    final id = await tester.runAsync(
      () => db.addBook(
        BooksCompanion.insert(
          title: 'Neuromancer',
          coverPath: const Value('books/c.jpg'),
          backCoverPath: const Value('books/b.jpg'),
          spinePath: const Value('books/s.jpg'),
        ),
      ),
    );
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          databaseProvider.overrideWithValue(db),
          appFilesProvider.overrideWithValue(_FakeFiles()),
          initialSettingsProvider.overrideWithValue(
            const AppSettings(uiLanguage: 'tr'),
          ),
        ],
        child: MaterialApp.router(
          locale: const Locale('tr'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          routerConfig: GoRouter(
            initialLocation: '/',
            routes: [
              GoRoute(
                path: '/',
                builder: (_, _) => const Text('kitaplık'),
                routes: [
                  GoRoute(
                    path: 'tamamla',
                    builder: (_, _) => AddBookScreen(bookId: id),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
    final router = GoRouter.of(tester.element(find.text('kitaplık')));
    router.push('/tamamla');
    await settle(tester);
    // Fotoğrafların hepsi var: yalnız bilgiler, kitabınkilerle dolu.
    expect(find.text('Neuromancer'), findsOneWidget);
    await tester.enterText(find.byType(TextFormField).at(1), 'William Gibson');
    await tester.tap(find.text('Kaydet'));
    await settle(tester);
    final book = await tester.runAsync(() => db.getBook(id!));
    expect(book!.author, 'William Gibson');
    expect(book.coverPath, 'books/c.jpg');
    expect((await tester.runAsync(db.getBooks))!.length, 1);
    expect(find.text('kitaplık'), findsOneWidget);
  });

  testWidgets('ilk eklemede rozet açılsa da tarama ekranı kapanır', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1179, 2556);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      const MethodChannel('bookworm/vision_ocr'),
      (call) async => switch (call.method) {
        'detectShelfSpines' => [
          {
            'left': 0.1,
            'top': 0.2,
            'width': 0.05,
            'height': 0.6,
            'lines': [
              {'text': 'FAHRENHEIT 451 RAY BRADBURY', 'size': 34.0},
            ],
          },
        ],
        'cropQuad' => '/tmp/yok.jpg',
        _ => null,
      },
    );
    // Telefondaki gibi ayar yazımı birkaç kare sürer; rozet penceresi
    // kaydetme bitmeden açılabilir.
    final slow = _SlowSettingsDatabase();
    // Rozetleri izleyen gerçek uygulama: "Raf kaşifi" ilk eklemede kazanılır.
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          databaseProvider.overrideWithValue(slow),
          appFilesProvider.overrideWithValue(_FakeFiles()),
          dictionaryProvider.overrideWith(
            (ref) async => Dictionary.file('assets/dict/en_tr.sqlite'),
          ),
          initialSettingsProvider.overrideWithValue(
            const AppSettings(uiLanguage: 'tr', onlineCoverLookup: false),
          ),
        ],
        child: const BookWormApp(),
      ),
    );
    await settle(tester);
    final container = ProviderScope.containerOf(
      tester.element(find.byType(BookWormApp)),
    );
    final navigator = container
        .read(routerProvider)
        .routerDelegate
        .navigatorKey
        .currentState!;
    navigator.push(
      MaterialPageRoute<void>(
        builder: (_) => const ShelfScanScreen(photo: '/tmp/raf.jpg'),
      ),
    );
    await settle(tester);
    await tester.tap(find.byKey(const ValueKey('shelf_scan_add')));
    await settle(tester);
    await settle(tester);
    expect(find.byType(ShelfScanScreen), findsNothing);
    expect(find.byKey(const ValueKey('new_badges')), findsOneWidget);
    expect((await tester.runAsync(slow.getBooks))!.length, 1);
    // Konfeti bitsin, ekran sökülsün.
    await tester.pump(const Duration(seconds: 3));
    await tester.pumpWidget(const SizedBox());
    await slow.close();
  });

  testWidgets('internette bulunan kapak onaylanınca kitaba eklenir', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1179, 2556);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      const MethodChannel('bookworm/vision_ocr'),
      (call) async => switch (call.method) {
        'detectShelfSpines' => [
          {
            'left': 0.1,
            'top': 0.2,
            'width': 0.05,
            'height': 0.6,
            'lines': [
              {'text': 'FAHRENHEIT 451 RAY BRADBURY', 'size': 34.0},
            ],
          },
          {
            'left': 0.2,
            'top': 0.2,
            'width': 0.05,
            'height': 0.6,
            'lines': [
              {'text': 'NEUROMANCER', 'size': 30.0},
            ],
          },
        ],
        'cropQuad' => '/tmp/yok_${call.arguments['corners'][0]}.jpg',
        _ => null,
      },
    );
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          databaseProvider.overrideWithValue(db),
          appFilesProvider.overrideWithValue(_FakeFiles()),
          dictionaryProvider.overrideWith(
            (ref) async => Dictionary.file('assets/dict/en_tr.sqlite'),
          ),
          bookLookupProvider.overrideWithValue(_FakeLookup()),
          initialSettingsProvider.overrideWithValue(
            const AppSettings(uiLanguage: 'tr'),
          ),
        ],
        child: MaterialApp(
          locale: const Locale('tr'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Builder(
            builder: (context) => Scaffold(
              body: TextButton(
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) =>
                        const ShelfScanScreen(photo: '/tmp/raf.jpg'),
                  ),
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
    // İkisi de bulundu: güvenli olan seçili, yazarı okunamayan seçili değil.
    expect(find.text('Bu kitap mı?'), findsNWidgets(2));
    expect(find.text('Open Library'), findsNWidgets(2));
    Checkbox box(int i) =>
        tester.widget<Checkbox>(find.byKey(ValueKey('use_cover_$i')));
    expect(box(0).value, isTrue);
    expect(box(1).value, isFalse);
    // Bulunan adı ve yazarı uygula.
    final apply = find.byKey(const ValueKey('apply_match_1'));
    await tester.ensureVisible(apply);
    await tester.pump();
    await tester.tap(apply);
    await tester.pump();
    expect(find.text('William Gibson'), findsNWidgets(2));
    await tester.tap(find.byKey(const ValueKey('shelf_scan_add')));
    await settle(tester);
    final books = (await tester.runAsync(db.getBooks))!;
    final f = books.firstWhere((b) => b.title == 'Fahrenheit 451');
    expect(f.coverPath, 'books/cover.jpg');
    final n = books.firstWhere((b) => b.title == 'Neuromancer');
    expect(n.author, 'William Gibson');
    expect(n.coverPath, isNull);
  });

  testWidgets('diğer kapaklardan seçilen indirilip kitaba kaydedilir', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1179, 2556);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      const MethodChannel('bookworm/vision_ocr'),
      (call) async => switch (call.method) {
        'detectShelfSpines' => [
          {
            'left': 0.1,
            'top': 0.2,
            'width': 0.05,
            'height': 0.6,
            'lines': [
              {'text': 'NEUROMANCER', 'size': 30.0},
            ],
          },
        ],
        'cropQuad' => '/tmp/yok.jpg',
        _ => null,
      },
    );
    final lookup = _FakeLookup();
    final files = _FakeFiles();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          databaseProvider.overrideWithValue(db),
          appFilesProvider.overrideWithValue(files),
          dictionaryProvider.overrideWith(
            (ref) async => Dictionary.file('assets/dict/en_tr.sqlite'),
          ),
          bookLookupProvider.overrideWithValue(lookup),
          initialSettingsProvider.overrideWithValue(
            const AppSettings(uiLanguage: 'tr'),
          ),
        ],
        child: MaterialApp(
          locale: const Locale('tr'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Builder(
            builder: (context) => Scaffold(
              body: TextButton(
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) =>
                        const ShelfScanScreen(photo: '/tmp/raf.jpg'),
                  ),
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
    final useCover = find.byKey(const ValueKey('use_cover_0'));
    expect(tester.widget<Checkbox>(useCover).value, isFalse);
    // Pencere açılmadan baskılar sorulmaz.
    expect(lookup.optionCalls, 0);
    final other = find.byKey(const ValueKey('other_covers_0'));
    await tester.ensureVisible(other);
    await tester.pump();
    await tester.tap(other);
    await settle(tester);
    expect(find.textContaining('Kapaklar alınamadı'), findsOneWidget);
    await tester.tap(find.text('Yeniden dene'));
    await settle(tester);
    expect(find.text('2012 · Open Library'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('cover_option_1')));
    await settle(tester);
    expect(lookup.downloaded, ['https://x/n.jpg', 'https://x/yeni.jpg']);
    expect(tester.widget<Checkbox>(useCover).value, isTrue);
    // Yeniden açınca saklanan liste gelir, yine sorulmaz.
    await tester.ensureVisible(other);
    await tester.pump();
    await tester.tap(other);
    await settle(tester);
    expect(find.byKey(const ValueKey('cover_option_1')), findsOneWidget);
    expect(lookup.optionCalls, 2);
    Navigator.of(tester.element(find.byKey(const ValueKey('cover_option_1'))))
        .pop();
    await settle(tester);
    await tester.tap(find.byKey(const ValueKey('shelf_scan_add')));
    await settle(tester);
    expect(files.saved['cover'], '/tmp/yok_yeni.jpg');
    final book = (await tester.runAsync(db.getBooks))!.single;
    expect(book.coverPath, 'books/cover.jpg');
  });

  testWidgets('ayar kapalıysa internette aranmaz', (tester) async {
    tester.view.physicalSize = const Size(1179, 2556);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      const MethodChannel('bookworm/vision_ocr'),
      (call) async => switch (call.method) {
        'detectShelfSpines' => [
          {
            'left': 0.1,
            'top': 0.2,
            'width': 0.05,
            'height': 0.6,
            'lines': [
              {'text': 'FAHRENHEIT 451 RAY BRADBURY', 'size': 34.0},
            ],
          },
        ],
        'cropQuad' => '/tmp/yok.jpg',
        _ => null,
      },
    );
    final lookup = _FakeLookup();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          databaseProvider.overrideWithValue(db),
          appFilesProvider.overrideWithValue(_FakeFiles()),
          dictionaryProvider.overrideWith(
            (ref) async => Dictionary.file('assets/dict/en_tr.sqlite'),
          ),
          bookLookupProvider.overrideWithValue(lookup),
          initialSettingsProvider.overrideWithValue(
            const AppSettings(uiLanguage: 'tr', onlineCoverLookup: false),
          ),
        ],
        child: MaterialApp(
          locale: const Locale('tr'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: const ShelfScanScreen(photo: '/tmp/raf.jpg'),
        ),
      ),
    );
    await settle(tester);
    expect(find.text('Fahrenheit 451'), findsOneWidget);
    expect(find.text('Bu kitap mı?'), findsNothing);
    expect(lookup.calls, 0);
  });
}

class _SlowSettingsDatabase extends AppDatabase {
  _SlowSettingsDatabase()
    : super(
        DatabaseConnection(
          NativeDatabase.memory(),
          closeStreamsSynchronously: true,
        ),
      );

  @override
  Future<void> writeSetting(String key, String value) async {
    await Future<void>.delayed(const Duration(milliseconds: 150));
    await super.writeSetting(key, value);
  }
}

class _FakeLookup extends BookLookup {
  int calls = 0;
  int optionCalls = 0;
  final downloaded = <String>[];

  @override
  Future<BookMatch?> find(String title, String author) async {
    calls++;
    final m = switch (title) {
      'Fahrenheit 451' => const BookMatch(
        title: 'Fahrenheit 451',
        author: 'Ray Bradbury',
        coverUrl: 'https://x/f.jpg',
        source: LookupSource.openLibrary,
        year: 1953,
      ),
      'Neuromancer' => const BookMatch(
        title: 'Neuromancer',
        author: 'William Gibson',
        coverUrl: 'https://x/n.jpg',
        source: LookupSource.openLibrary,
      ),
      _ => null,
    };
    if (m == null) return null;
    return m.copyWith(score: scoreMatch(title, author, m));
  }

  @override
  Future<String> downloadCover(String url) async {
    downloaded.add(url);
    return '/tmp/yok_${url.split('/').last}';
  }

  @override
  Future<List<CoverOption>> coverOptions(
    BookMatch match,
    String title,
    String author,
  ) async {
    optionCalls++;
    if (optionCalls == 1) throw Exception('internet yok');
    return [
      match.cover,
      const CoverOption(
        url: 'https://x/yeni.jpg',
        source: LookupSource.openLibrary,
        year: 2012,
      ),
    ];
  }
}

class _FakeFiles extends AppFiles {
  _FakeFiles() : super.at('/tmp');

  /// Kaydedilen görüntüler: ad → geçici dosya.
  final saved = <String, String>{};

  @override
  Future<String> saveBookImage(String tempPath, {required String name}) async {
    saved[name] = tempPath;
    return 'books/$name.jpg';
  }
}
