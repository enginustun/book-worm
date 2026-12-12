import 'package:bookworm/app/app.dart';
import 'package:bookworm/core/db/database.dart';
import 'package:bookworm/core/files/app_files.dart';
import 'package:bookworm/core/providers.dart';
import 'package:bookworm/core/settings/app_settings.dart';
import 'package:bookworm/features/cards/quick_round.dart';
import 'package:bookworm/features/cards/study_session.dart';
import 'package:bookworm/core/srs/sm2.dart';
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

  /// Drift gerçek zamanlı çalışır: kısa gerçek bekleme, sonra kareler.
  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 5; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 20)),
      );
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  void phoneSize(WidgetTester tester) {
    tester.view.physicalSize = const Size(1179, 2556);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
  }

  Widget app() => ProviderScope(
    overrides: [
      databaseProvider.overrideWithValue(db),
      appFilesProvider.overrideWithValue(AppFiles.at('/tmp')),
      initialSettingsProvider.overrideWithValue(
        const AppSettings(uiLanguage: 'tr'),
      ),
    ],
    child: const BookWormApp(),
  );

  Future<void> addCards(WidgetTester tester, List<String> words) =>
      tester.runAsync(() async {
        for (final w in words) {
          await db.addCard(
            CardsCompanion.insert(surfaceForm: w, lemma: w, meaning: 'm_$w'),
          );
        }
      });

  Future<void> openQuickRound(WidgetTester tester) async {
    phoneSize(tester);
    await tester.pumpWidget(app());
    await settle(tester);
    await tester.tap(find.byKey(const ValueKey('nav_1')));
    await settle(tester);
    await tester.tap(find.byKey(const ValueKey('quick_round')));
    await settle(tester);
  }

  test('isabet: bildim ve zorlandım doğru sayılır', () {
    final s = StudySession();
    expect(quickRoundAccuracy(s), 0);
    s
      ..record(ReviewGrade.good)
      ..record(ReviewGrade.hard)
      ..record(ReviewGrade.again);
    expect(quickRoundAccuracy(s), 67);
  });

  testWidgets('kartlar bitince skor; cevaplar SM-2 ile kaydedilir', (
    tester,
  ) async {
    await addCards(tester, ['alpha', 'beta']);
    await openQuickRound(tester);
    expect(find.byKey(const ValueKey('quick_timer')), findsOneWidget);
    expect(find.text('60'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('quick_good')));
    await settle(tester);
    await tester.tap(find.byKey(const ValueKey('quick_again')));
    await settle(tester);
    // Bilinemeyen kart sıranın sonunda yeniden sorulur.
    expect(find.byKey(const ValueKey('quick_score')), findsNothing);
    await tester.tap(find.byKey(const ValueKey('quick_good')));
    await settle(tester);

    expect(find.byKey(const ValueKey('quick_score')), findsOneWidget);
    expect(find.text('Süre doldu!'), findsOneWidget);
    expect(find.text('3'), findsOneWidget); // cevaplanan kart
    expect(find.text('%67'), findsOneWidget);

    final cards = await tester.runAsync(() => db.select(db.cards).get());
    for (final c in cards!) {
      expect(c.lastReviewedAt, isNotNull);
      expect(c.dueAt!.isAfter(DateTime.now()), isTrue);
    }
    final due = await tester.runAsync(() => db.dueCards());
    expect(due, isEmpty);
  });

  testWidgets('60 saniye dolunca tur biter, Tekrar yeniden başlatır', (
    tester,
  ) async {
    await addCards(tester, ['alpha', 'beta', 'gamma']);
    await openQuickRound(tester);
    await tester.tap(find.byKey(const ValueKey('quick_good')));
    await settle(tester);

    await tester.pump(const Duration(seconds: 50));
    expect(find.byKey(const ValueKey('quick_score')), findsNothing);
    await tester.pump(const Duration(seconds: 11));
    await settle(tester);
    expect(find.byKey(const ValueKey('quick_score')), findsOneWidget);
    expect(find.text('%100'), findsOneWidget);

    // İki kart hâlâ tekrarı bekliyor: yeni tur onlarla başlar.
    await tester.tap(find.byKey(const ValueKey('quick_restart')));
    await settle(tester);
    expect(find.byKey(const ValueKey('quick_score')), findsNothing);
    expect(find.text('60'), findsOneWidget);
    expect(find.text('0 kart'), findsOneWidget);
  });
}
