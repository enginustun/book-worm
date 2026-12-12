import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/providers.dart';
import '../../core/badges/badges.dart';
import '../../core/settings/app_settings.dart';
import '../../core/stats/streak.dart';
import '../../core/theme/app_mood.dart';
import '../../l10n/app_localizations.dart';
import '../badges/badge_ui.dart';
import '../../widgets/goal_ring.dart';

/// Seri düğmesi: alev ve aralıksız gün sayısı; alevin çevresinde günlük
/// kart hedefi halkası. Dokununca haftalık özet.
class StreakButton extends ConsumerWidget {
  const StreakButton({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final days = ref.watch(activityProvider).value ?? const {};
    final streak = currentStreak(days, DateTime.now());
    final todayDone = isActiveDay(days[todayKey()]);
    final goal = ref.watch(settingsProvider.select((s) => s.dailyGoal));
    final cards = cardsOn(days, DateTime.now());
    final color = todayDone
        ? Colors.deepOrange
        : Theme.of(context).disabledColor;
    return TextButton.icon(
      key: const ValueKey('streak_button'),
      style: TextButton.styleFrom(foregroundColor: color),
      icon: goal > 0
          ? GoalRing(
              key: const ValueKey('streak_goal_ring'),
              progress: cards / goal,
              size: 30,
              stroke: 2.5,
              color: Colors.deepOrange,
              child: Icon(Icons.local_fire_department, color: color, size: 18),
            )
          : Icon(Icons.local_fire_department, color: color),
      label: Text('$streak'),
      onPressed: () => showWeeklySummary(context),
    ).withTooltip(l10n.streakDays(streak));
  }
}

extension on Widget {
  Widget withTooltip(String message) => Tooltip(message: message, child: this);
}

Future<void> showWeeklySummary(BuildContext context) =>
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (_) => const SafeArea(child: _WeeklySummary()),
    );

class _WeeklySummary extends ConsumerWidget {
  const _WeeklySummary();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final days = ref.watch(activityProvider).value ?? const {};
    final now = DateTime.now();
    final week = lastWeek(days, now);
    final streak = currentStreak(days, now);
    final best = bestStreak(days);
    final minutes = week.fold(0, (s, d) => s + d.$2) ~/ 60;
    final cards = week.fold(0, (s, d) => s + d.$3);
    final activeDays = week.where((d) => d.$2 >= 60 || d.$3 > 0).length;
    final maxMinutes = week.fold(1, (m, d) => d.$2 ~/ 60 > m ? d.$2 ~/ 60 : m);
    final goal = ref.watch(settingsProvider.select((s) => s.dailyGoal));
    final maxCards = week.fold(goal, (m, d) => d.$3 > m ? d.$3 : m);
    final today = cardsOn(days, now);
    final goalDays = goal > 0 ? week.where((d) => d.$3 >= goal).length : 0;
    final weekday = MaterialLocalizations.of(context);

    Widget stat(String value, String label) => Expanded(
      child: Column(
        children: [
          Text(value, style: theme.textTheme.headlineMedium),
          Text(
            label,
            textAlign: TextAlign.center,
            style: theme.textTheme.bodySmall,
          ),
        ],
      ),
    );

    Widget bars(
      String title,
      Color color,
      int Function((DateTime, int, int)) v,
      int max, {
      int goal = 0,
    }) => Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: theme.textTheme.titleSmall),
        const SizedBox(height: 8),
        SizedBox(
          height: 112,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              for (final d in week)
                Expanded(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      // Hedefin tuttuğu gün işaretli.
                      if (goal > 0 && v(d) >= goal)
                        Icon(
                          Icons.check_circle,
                          size: 14,
                          color: successColor(context),
                        ),
                      if (v(d) > 0)
                        Text('${v(d)}', style: theme.textTheme.labelSmall),
                      Container(
                        margin: const EdgeInsets.symmetric(horizontal: 6),
                        height: v(d) == 0 ? 2 : 4 + 56 * v(d) / max,
                        decoration: BoxDecoration(
                          color: v(d) == 0
                              ? theme.colorScheme.outlineVariant
                              : color,
                          borderRadius: BorderRadius.circular(3),
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        weekday.narrowWeekdays[d.$1.weekday % 7],
                        style: theme.textTheme.labelSmall,
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ],
    );

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const Icon(
                Icons.local_fire_department,
                color: Colors.deepOrange,
                size: 32,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  l10n.streakDays(streak),
                  style: theme.textTheme.headlineSmall,
                ),
              ),
            ],
          ),
          Text(
            streak == 0 ? l10n.streakStartHint : l10n.bestStreak(best),
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.outline,
            ),
          ),
          if (goal > 0) ...[
            const SizedBox(height: 20),
            // Bugünkü kart hedefi.
            Row(
              children: [
                GoalRing(
                  key: const ValueKey('summary_goal_ring'),
                  progress: today / goal,
                  size: 64,
                  stroke: 6,
                  child: Text(
                    '$today',
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        today >= goal
                            ? l10n.goalDoneToday
                            : l10n.goalCardsLeft(goal - today),
                        style: theme.textTheme.titleSmall,
                      ),
                      Text(
                        l10n.goalProgress(today, goal),
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.outline,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ],
          const SizedBox(height: 16),
          const _BadgesRow(),
          const SizedBox(height: 20),
          Text(l10n.thisWeek, style: theme.textTheme.titleMedium),
          const SizedBox(height: 8),
          Row(
            children: [
              stat('$minutes', l10n.minutesRead),
              stat('$cards', l10n.cardsStudied),
              stat('$activeDays / 7', l10n.activeDays),
              if (goal > 0) stat('$goalDays / 7', l10n.goalDays),
            ],
          ),
          const SizedBox(height: 20),
          bars(
            l10n.minutesRead,
            theme.colorScheme.primary,
            (d) => d.$2 ~/ 60,
            maxMinutes,
          ),
          const SizedBox(height: 16),
          bars(
            l10n.cardsStudied,
            Colors.teal,
            (d) => d.$3,
            maxCards,
            goal: goal,
          ),
        ],
      ),
    );
  }
}

/// Özetteki rozet satırı: kazanılanlar küçük madalyalarla, dokununca rozet
/// ekranı açılır.
class _BadgesRow extends ConsumerWidget {
  const _BadgesRow();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final stats = ref.watch(badgeStatsProvider) ?? const BadgeStats();
    final earned = [
      for (final id in BadgeId.values)
        if (stats.earned(id)) id,
    ];
    return Material(
      color: theme.colorScheme.surfaceContainer,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        key: const ValueKey('badges_row'),
        borderRadius: BorderRadius.circular(14),
        onTap: () {
          Navigator.pop(context);
          context.push('/badges');
        },
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 10, 8, 10),
          child: Row(
            children: [
              Icon(Icons.military_tech, color: theme.colorScheme.primary),
              const SizedBox(width: 10),
              Text(
                l10n.badgesSummary(earned.length, BadgeId.values.length),
                style: theme.textTheme.titleSmall,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: SizedBox(
                  height: 26,
                  child: ListView(
                    scrollDirection: Axis.horizontal,
                    reverse: true,
                    children: [
                      for (final id in earned.reversed)
                        Padding(
                          padding: const EdgeInsets.only(left: 4),
                          child: BadgeMedal(id: id, earned: true, size: 26),
                        ),
                    ],
                  ),
                ),
              ),
              const Icon(Icons.chevron_right),
            ],
          ),
        ),
      ),
    );
  }
}
