import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/router.dart';
import '../../core/badges/badges.dart';
import '../../core/db/database.dart';
import '../../core/settings/app_settings.dart';
import '../../l10n/app_localizations.dart';
import '../../widgets/confetti.dart';
import 'badge_ui.dart';

/// Yeni kazanılan rozeti fark edip kutlar ve kazanıldığı günü saklar.
/// Uygulamanın en üstünde durur (bkz. app.dart).
class BadgeWatcher extends ConsumerStatefulWidget {
  const BadgeWatcher({super.key, required this.child});

  final Widget child;

  @override
  ConsumerState<BadgeWatcher> createState() => _BadgeWatcherState();
}

class _BadgeWatcherState extends ConsumerState<BadgeWatcher> {
  bool _showing = false;

  void _check(BadgeStats? stats) {
    if (stats == null || _showing) return;
    final known = ref.read(settingsProvider).badgesEarned ?? const {};
    final fresh = [
      for (final id in BadgeId.values)
        if (stats.earned(id) && !known.containsKey(id.name)) id,
    ];
    if (fresh.isEmpty) return;
    final today = AppDatabase.dayKey(DateTime.now());
    ref.read(settingsProvider.notifier).addEarnedBadges({
      for (final id in fresh) id.name: today,
    });
    _celebrate(fresh);
  }

  Future<void> _celebrate(List<BadgeId> fresh) async {
    final router = ref.read(routerProvider);
    final context = router.routerDelegate.navigatorKey.currentContext;
    if (context == null) return;
    _showing = true;
    HapticFeedback.heavyImpact();
    await showDialog<void>(
      context: context,
      builder: (context) => NewBadgesDialog(badges: fresh),
    );
    _showing = false;
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(badgeStatsProvider, (_, next) {
      // Kutlama çizim bittikten sonra (gezinme sırasında açılmasın).
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _check(next);
      });
    });
    return widget.child;
  }
}

/// Yeni rozet penceresi: madalyalar, adları ve konfeti.
class NewBadgesDialog extends StatelessWidget {
  const NewBadgesDialog({super.key, required this.badges});

  final List<BadgeId> badges;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return Stack(
      children: [
        AlertDialog(
          key: const ValueKey('new_badges'),
          title: Text(
            badges.length == 1 ? l10n.newBadge : l10n.newBadges(badges.length),
            textAlign: TextAlign.center,
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                for (final id in badges)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    child: Row(
                      children: [
                        BadgeMedal(id: id, earned: true, size: 52),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                badgeName(l10n, id),
                                style: theme.textTheme.titleMedium,
                              ),
                              Text(
                                badgeDescription(l10n, id),
                                style: theme.textTheme.bodySmall,
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(context);
                context.push('/badges');
              },
              child: Text(l10n.seeBadges),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context),
              child: Text(MaterialLocalizations.of(context).okButtonLabel),
            ),
          ],
        ),
        const Positioned.fill(child: IgnorePointer(child: ConfettiBurst())),
      ],
    );
  }
}
