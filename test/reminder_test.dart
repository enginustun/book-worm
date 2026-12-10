import 'package:bookworm/core/db/database.dart';
import 'package:bookworm/core/reminder/reminder.dart';
import 'package:bookworm/core/settings/app_settings.dart';
import 'package:bookworm/l10n/app_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

VocabCard card(int id, {DateTime? dueAt, DateTime? reviewed}) => VocabCard(
  id: id,
  surfaceForm: 'w$id',
  lemma: 'w$id',
  sourceLanguage: 'en',
  targetLanguage: 'tr',
  meaning: 'm',
  status: 'new',
  createdAt: DateTime(2026),
  ease: 2.5,
  interval: 0,
  repetitions: 0,
  lapses: 0,
  dueAt: dueAt,
  lastReviewedAt: reviewed,
);

void main() {
  final l10n = lookupAppLocalizations(const Locale('tr'));
  final now = DateTime(2026, 12, 10, 9);

  test('her gün o güne kadar gelen kart sayısıyla bildirim', () {
    final items = planReminders(
      cards: [
        card(1),
        card(2, dueAt: DateTime(2026, 12, 12)),
        card(3, dueAt: DateTime(2026, 12, 12)),
      ],
      settings: const AppSettings(reminderEnabled: true),
      l10n: l10n,
      now: now,
    );
    expect(items.first.at, DateTime(2026, 12, 10, 20));
    expect(items.first.body, 'Bugün 1 kartın var.');
    expect(items[2].body, 'Bugün 3 kartın var.');
    expect(items.length, 7);
  });

  test('saat geçtiyse ya da hedef tamamsa bugün bildirim yok', () {
    final late = planReminders(
      cards: [card(1)],
      settings: const AppSettings(reminderMinutes: 8 * 60),
      l10n: l10n,
      now: now,
    );
    expect(late.first.at.day, 11);
    final goalDone = planReminders(
      cards: [
        card(1),
        card(2, dueAt: now, reviewed: now),
      ],
      settings: const AppSettings(dailyGoal: 1),
      l10n: l10n,
      now: now,
    );
    expect(goalDone.first.at.day, 11);
  });

  test('kart yoksa bildirim yok', () {
    expect(
      planReminders(
        cards: const [],
        settings: const AppSettings(),
        l10n: l10n,
        now: now,
      ),
      isEmpty,
    );
  });
}
