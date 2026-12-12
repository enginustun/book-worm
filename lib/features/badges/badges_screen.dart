import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/badges/badges.dart';
import '../../core/settings/app_settings.dart';
import '../../l10n/app_localizations.dart';
import 'badge_ui.dart';

/// Rozet ekranı: kazanılanlar renkli ve tarihli, kazanılmayanlar soluk ve
/// ilerleme çubuklu.
class BadgesScreen extends ConsumerWidget {
  const BadgesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final stats = ref.watch(badgeStatsProvider) ?? const BadgeStats();
    final dates =
        ref.watch(settingsProvider.select((s) => s.badgesEarned)) ?? const {};
    final earned = stats.earnedSet;
    final locale = Localizations.localeOf(context).toLanguageTag();
    // Kazanılanlar önce.
    final ids = [
      ...BadgeId.values.where(earned.contains),
      ...BadgeId.values.where((b) => !earned.contains(b)),
    ];
    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.badgesSummary(earned.length, BadgeId.values.length)),
      ),
      body: GridView.builder(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 2,
          mainAxisSpacing: 12,
          crossAxisSpacing: 12,
          childAspectRatio: 0.78,
        ),
        itemCount: ids.length,
        itemBuilder: (context, i) {
          final id = ids[i];
          final got = earned.contains(id);
          final date = DateTime.tryParse(dates[id.name] ?? '');
          return _BadgeTile(
            key: ValueKey('badge_${id.name}'),
            id: id,
            earned: got,
            progress: stats.progress(id),
            progressText: badgeProgressText(stats, id),
            date: date == null
                ? null
                : MaterialLocalizations.of(context).formatMediumDate(date),
            locale: locale,
          );
        },
      ),
    );
  }
}

class _BadgeTile extends StatelessWidget {
  const _BadgeTile({
    super.key,
    required this.id,
    required this.earned,
    required this.progress,
    required this.progressText,
    required this.date,
    required this.locale,
  });

  final BadgeId id;
  final bool earned;
  final double progress;
  final String progressText;
  final String? date;
  final String locale;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Card(
      elevation: 0,
      color: earned ? scheme.surfaceContainer : scheme.surfaceContainerLow,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: scheme.outlineVariant.withValues(alpha: 0.6)),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 16, 12, 12),
        child: Column(
          children: [
            BadgeMedal(id: id, earned: earned),
            const SizedBox(height: 10),
            Text(
              badgeName(l10n, id),
              textAlign: TextAlign.center,
              style: theme.textTheme.titleSmall?.copyWith(
                color: earned ? null : scheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 4),
            Expanded(
              child: Text(
                badgeDescription(l10n, id),
                textAlign: TextAlign.center,
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: scheme.onSurfaceVariant,
                ),
              ),
            ),
            if (earned)
              Text(
                date == null ? '✓' : l10n.badgeEarnedOn(date!),
                style: theme.textTheme.labelSmall?.copyWith(
                  color: scheme.primary,
                ),
              )
            else ...[
              ClipRRect(
                borderRadius: BorderRadius.circular(3),
                child: LinearProgressIndicator(
                  value: progress,
                  minHeight: 5,
                  backgroundColor: scheme.surfaceContainerHighest,
                  color: badgeColor(id),
                ),
              ),
              const SizedBox(height: 4),
              Text(progressText, style: theme.textTheme.labelSmall),
            ],
          ],
        ),
      ),
    );
  }
}
