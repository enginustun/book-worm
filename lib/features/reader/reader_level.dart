import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/levels/cefr.dart';
import '../../core/settings/app_settings.dart';
import '../../l10n/app_localizations.dart';

/// Okuma ekranının üst çubuğunda kelime seviyesi seçimi: A1 … C2 ya da
/// kapalı. Seçilen ve üstündeki seviyelerin kelimeleri metinde renklenir.
class ReaderLevelButton extends ConsumerWidget {
  const ReaderLevelButton({super.key, required this.color, required this.page});

  final Color color;

  /// Sayfanın zemini: rozetler metindeki işaretle aynı görünsün.
  final Color page;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final level = ref.watch(settingsProvider.select((s) => s.readerLevel));
    return PopupMenuButton<int>(
      key: const ValueKey('reader_level'),
      tooltip: l10n.wordLevels,
      initialValue: level,
      onSelected: ref.read(settingsProvider.notifier).setReaderLevel,
      icon: level == 0
          ? Icon(Icons.school_outlined, color: color)
          : CefrBadge(level: level, size: 13, page: page, text: color),
      itemBuilder: (context) => [
        PopupMenuItem<int>(
          enabled: false,
          height: 36,
          child: Text(
            l10n.wordLevelsHint,
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ),
        PopupMenuItem(
          value: 0,
          child: Row(
            children: [
              const Icon(Icons.block, size: 20),
              const SizedBox(width: 12),
              Flexible(child: Text(l10n.levelOff)),
            ],
          ),
        ),
        for (var v = 1; v <= 6; v++)
          PopupMenuItem(
            key: ValueKey('reader_level_$v'),
            value: v,
            child: Row(
              children: [
                CefrBadge(level: v, page: page, text: color),
                const SizedBox(width: 12),
                Flexible(child: Text(cefrName(l10n, v))),
                const SizedBox(width: 16),
                // Seçili seviye ve üstü işaretlenir.
                Icon(
                  Icons.check,
                  size: 18,
                  color: level != 0 && v >= level
                      ? Theme.of(context).colorScheme.primary
                      : Colors.transparent,
                ),
              ],
            ),
          ),
      ],
    );
  }
}
