import 'package:bookworm/core/db/database.dart';
import 'package:bookworm/core/dictionary/dictionary.dart';
import 'package:bookworm/core/providers.dart';
import 'package:bookworm/features/dictionary/meaning_sheet.dart';
import 'package:bookworm/l10n/app_localizations.dart';
import 'package:drift/drift.dart' show DatabaseConnection;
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
    for (var i = 0; i < 5; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 20)),
      );
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  Future<void> open(WidgetTester tester, String word) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          databaseProvider.overrideWithValue(db),
          dictionaryProvider.overrideWith(
            (ref) async => Dictionary.file('assets/dict/en_tr.sqlite'),
          ),
        ],
        child: MaterialApp(
          locale: const Locale('tr'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: MeaningSheet(
              word: word,
              contextSentence: 'The zorblat was here.',
              sourceLanguage: 'en',
              targetLanguage: 'tr',
            ),
          ),
        ),
      ),
    );
    await settle(tester);
  }

  testWidgets('sözlükte olmayan kelimeye kendi anlamını ekleyip kaydedersin', (
    tester,
  ) async {
    await open(tester, 'zorblat');
    expect(find.text('Bu kelime sözlükte bulunamadı.'), findsOneWidget);
    await tester.tap(find.text('Anlamı kendin ekle'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'uydurma, deneme');
    await tester.tap(find.text('Sözlüğe ekle'));
    await settle(tester);
    // Artık anlam penceresinde "senin eklediğin" olarak görünür.
    expect(find.text('senin eklediğin'), findsOneWidget);
    expect(find.text('uydurma'), findsOneWidget);
    expect(find.text('deneme'), findsOneWidget);
    await tester.tap(find.text('uydurma'));
    await tester.pump();
    await tester.tap(find.text('Kelimeye kaydet'));
    await settle(tester);
    final cards = await tester.runAsync(() => db.watchCards().first);
    expect(cards!.single.lemma, 'zorblat');
    expect(cards.single.meaning, 'uydurma');
  });

  testWidgets('sözlükteki kelimeye eklenen anlam en önde görünür', (
    tester,
  ) async {
    await tester.runAsync(() => db.saveUserWord('run', 'koşturmaca'));
    await open(tester, 'running');
    expect(find.text('senin eklediğin'), findsOneWidget);
    expect(find.text('koşturmaca'), findsOneWidget);
    expect(find.text('Eklediğin anlamı düzenle'), findsOneWidget);
  });
}
