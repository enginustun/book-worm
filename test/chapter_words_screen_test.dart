import 'package:bookworm/core/db/database.dart';
import 'package:bookworm/core/dictionary/dictionary.dart';
import 'package:bookworm/core/ocr/chapters.dart';
import 'package:bookworm/core/providers.dart';
import 'package:bookworm/core/settings/app_settings.dart';
import 'package:bookworm/features/chapter_words/chapter_words_screen.dart';
import 'package:bookworm/l10n/app_localizations.dart';
import 'package:drift/drift.dart' show DatabaseConnection, Value;
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  late AppDatabase db;
  late int bookId;

  setUp(() {
    db = AppDatabase(
      DatabaseConnection(
        NativeDatabase.memory(),
        closeStreamsSynchronously: true,
      ),
    );
  });
  tearDown(() => db.close());

  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 6; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 20)),
      );
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  testWidgets('bölüm kelimeleri seçilip kartlara eklenir', (tester) async {
    tester.view.physicalSize = const Size(1179, 2556);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    await tester.runAsync(() async {
      bookId = await db.addBook(BooksCompanion.insert(title: 'I, Robot'));
      for (final text in [
        'Chapter one. She glanced at the robot.',
        'It murmured. He glanced back at the robot.',
        'Chapter two. Something else entirely.',
      ]) {
        final id = await db.addPage(bookId, 'p.jpg');
        await db.updatePage(
          id,
          PagesCompanion(
            ocrText: Value(text),
            ocrStatus: const Value(OcrStatus.done),
          ),
        );
      }
    });
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          databaseProvider.overrideWithValue(db),
          dictionaryProvider.overrideWith(
            (ref) async => Dictionary.file('assets/dict/en_tr.sqlite'),
          ),
          initialSettingsProvider.overrideWithValue(
            const AppSettings(uiLanguage: 'tr'),
          ),
          chaptersProvider.overrideWith(
            (ref, id) => const [
              Chapter('Bir', pageIndex: 0),
              Chapter('İki', pageIndex: 2),
            ],
          ),
        ],
        child: MaterialApp(
          locale: const Locale('tr'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: ChapterWordsScreen(bookId: bookId, chapterIndex: 0),
        ),
      ),
    );
    await settle(tester);
    expect(find.byKey(const ValueKey('chapter_word_glance')), findsOneWidget);
    expect(find.byKey(const ValueKey('chapter_word_murmur')), findsOneWidget);
    // İkinci bölümün kelimeleri yok.
    expect(find.byKey(const ValueKey('chapter_word_entirely')), findsNothing);
    await tester.tap(find.byKey(const ValueKey('chapter_word_glance')));
    await tester.pump();
    expect(find.text('Kartlara ekle (1)'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('chapter_words_add')));
    await settle(tester);
    expect(find.text('1 kelime kartlara eklendi'), findsOneWidget);
    expect(find.byKey(const ValueKey('chapter_word_glance')), findsNothing);
    final cards = await tester.runAsync(() => db.watchCards().first);
    final card = cards!.single;
    expect(card.lemma, 'glance');
    expect(card.surfaceForm, 'glanced');
    expect(card.contextSentence, 'She glanced at the robot.');
    expect(card.bookId, bookId);
  });
}
