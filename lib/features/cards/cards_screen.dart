import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/providers.dart';
import '../../core/stats/streak.dart';
import '../../core/settings/app_settings.dart';
import '../../l10n/app_localizations.dart';
import 'card_list.dart';

/// Öğrenme kartları: bugünkü tekrar sayısı, Çalış düğmesi ve bütün
/// kitapların kaydedilen kelimeleri.
class CardsScreen extends ConsumerWidget {
  const CardsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final hasCards = (ref.watch(cardsProvider).value ?? const []).isNotEmpty;
    return Scaffold(
      appBar: AppBar(title: Text(l10n.navCards)),
      body: CardList(header: hasCards ? const StudyHeader() : null),
    );
  }
}

/// "Bugün N kart" ve Çalış. [bookId] verilirse yalnızca o kitap.
class StudyHeader extends ConsumerWidget {
  const StudyHeader({super.key, this.bookId});

  final int? bookId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final now = DateTime.now();
    final endOfDay = DateTime(now.year, now.month, now.day + 1);
    final cards = ref.watch(cardsProvider).value ?? const [];
    final goal = ref.watch(settingsProvider.select((s) => s.dailyGoal));
    // Halka ve seri düğmesiyle aynı sayı: bugünkü tekrarlar.
    final done = cardsOn(ref.watch(activityProvider).value ?? const {}, now);
    final due = cards
        .where(
          (c) =>
              (bookId == null || c.bookId == bookId) &&
              (c.dueAt == null || c.dueAt!.isBefore(endOfDay)),
        )
        .length;
    return Card(
      margin: const EdgeInsets.fromLTRB(16, 8, 16, 4),
      color: theme.colorScheme.primaryContainer,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 12, 12),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    due == 0 ? l10n.nothingDue : l10n.dueToday(due),
                    style: theme.textTheme.titleMedium,
                  ),
                  if (bookId == null) ...[
                    const SizedBox(height: 6),
                    Text(
                      l10n.goalProgress(done, goal),
                      style: theme.textTheme.bodySmall,
                    ),
                    const SizedBox(height: 4),
                    LinearProgressIndicator(
                      value: (done / goal).clamp(0, 1).toDouble(),
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(width: 12),
            // Hızlı tur: 60 saniyede tekrarı gelen kartlar.
            IconButton.filledTonal(
              key: const ValueKey('quick_round'),
              tooltip: l10n.quickRound,
              icon: const Icon(Icons.bolt),
              onPressed: due == 0
                  ? null
                  : () => context.push(
                      bookId == null
                          ? '/quick-round'
                          : '/quick-round?book=$bookId',
                    ),
            ),
            const SizedBox(width: 4),
            FilledButton.icon(
              icon: const Icon(Icons.school_outlined),
              label: Text(l10n.study),
              onPressed: due == 0
                  ? null
                  : () => context.push(
                      bookId == null ? '/study' : '/study?book=$bookId',
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
