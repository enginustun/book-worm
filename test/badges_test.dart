import 'package:bookworm/app/app.dart';
import 'package:bookworm/core/badges/badges.dart';
import 'package:bookworm/core/db/database.dart';
import 'package:bookworm/core/files/app_files.dart';
import 'package:bookworm/core/providers.dart';
import 'package:bookworm/core/settings/app_settings.dart';
import 'package:drift/drift.dart' show DatabaseConnection;
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  String key(int daysAgo) {
    final n = DateTime.now();
    return AppDatabase.dayKey(DateTime(n.year, n.month, n.day - daysAgo));
  }

  group('computeBadgeStats', () {
    test('seri, hedef günleri ve okuma süresi', () {
      final days = {
        for (var i = 0; i < 8; i++)
          key(i): ActivityDay(
            day: key(i),
            readSeconds: 1800,
            cardsReviewed: i.isEven ? 25 : 5,
          ),
      };
      final s = computeBadgeStats(
        days: days,
        cards: const [],
        progress: const {1: 0.99, 2: 0.4},
        settings: const AppSettings(bestCombo: 21, shelfScanned: true),
      );
      expect(s.bestStreak, 8);
      expect(s.goalDays, 4);
      expect(s.readingMinutes, 240);
      expect(s.finishedBooks, 1);
      expect(s.earnedSet, {
        BadgeId.streak7,
        BadgeId.bookFinished,
        BadgeId.combo20,
        BadgeId.shelfScan,
      });
      expect(s.progress(BadgeId.goal7), closeTo(4 / 7, 1e-9));
      expect(s.progress(BadgeId.read10h), closeTo(0.4, 1e-9));
    });
  });

  group('ekranlar', () {
    late AppDatabase db;
    setUp(
      () => db = AppDatabase(
        DatabaseConnection(
          NativeDatabase.memory(),
          closeStreamsSynchronously: true,
        ),
      ),
    );

    Future<void> settle(WidgetTester tester) async {
      for (var i = 0; i < 5; i++) {
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 20)),
        );
        await tester.pump(const Duration(milliseconds: 100));
      }
    }

    Widget app(AppSettings settings) => ProviderScope(
      overrides: [
        databaseProvider.overrideWithValue(db),
        appFilesProvider.overrideWithValue(AppFiles.at('/tmp')),
        initialSettingsProvider.overrideWithValue(settings),
      ],
      child: const BookWormApp(),
    );

    testWidgets('yeni rozet kutlanır, bir kez; rozet ekranı açılır', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(1179, 2556);
      tester.view.devicePixelRatio = 3;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        app(const AppSettings(uiLanguage: 'tr', shelfScanned: true)),
      );
      await settle(tester);
      expect(find.byKey(const ValueKey('new_badges')), findsOneWidget);
      expect(find.text('Raf kaşifi'), findsOneWidget);
      await tester.tap(find.text('Rozetlere bak'));
      await settle(tester);
      await tester.pump(const Duration(seconds: 3));
      expect(find.text('Rozetler · 1 / 10'), findsOneWidget);
      expect(find.byKey(const ValueKey('badge_shelfScan')), findsOneWidget);
      // Kazanılan saklandı: bir daha kutlanmaz.
      await tester.tap(find.byType(BackButton));
      await settle(tester);
      expect(find.byKey(const ValueKey('new_badges')), findsNothing);
      // Özetteki satırdan da açılır.
      await tester.tap(find.byKey(const ValueKey('streak_button')));
      await settle(tester);
      await tester.tap(find.byKey(const ValueKey('badges_row')));
      await settle(tester);
      expect(find.byKey(const ValueKey('badge_streak7')), findsOneWidget);
      await tester.pumpWidget(const SizedBox());
      await db.close();
    });
  });
}
