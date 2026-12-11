import 'package:bookworm/core/db/database.dart';
import 'package:bookworm/core/dictionary/dictionary.dart';
import 'package:bookworm/core/files/app_files.dart';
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
}

class _FakeFiles extends AppFiles {
  _FakeFiles() : super.at('/tmp');

  @override
  Future<String> saveBookImage(String tempPath, {required String name}) async =>
      'books/$name.jpg';
}
