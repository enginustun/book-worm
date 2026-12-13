import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../core/db/database.dart';
import '../core/levels/cefr.dart';
import '../core/providers.dart';
import '../l10n/app_localizations.dart';
import 'file_size.dart';
import 'relative_time.dart';

/// Taranan sayfalar girilen sayfa sayısına ulaştı mı. Önsöz ve içindekiler
/// de sayıldığından taranan sayfa daha çok olabilir.
bool scanComplete(int scanned, int? total) =>
    total != null && total > 0 && scanned >= total;

/// Tarama durumu: "120 / 245 tarandı", bitince "249 sayfa tarandı".
String scanLabel(AppLocalizations l10n, int scanned, int? total) => scanned == 0
    ? l10n.scanStatusNone
    : total == null || scanComplete(scanned, total)
    ? l10n.scannedCount(scanned)
    : l10n.scannedOfTotal(scanned, total);

/// Kartta gösterilen ilerleme ve durum satırları.
class BookMeta extends ConsumerWidget {
  const BookMeta({super.key, required this.book});

  final Book book;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final scanned = ref.watch(pageCountsProvider).value?[book.id] ?? 0;
    final words = ref.watch(cardCountsProvider).value?[book.id] ?? 0;
    final marks = ref.watch(highlightCountsProvider).value?[book.id] ?? 0;
    final read = ref.watch(readingProgressProvider).value?[book.id];
    final level = ref.watch(bookLevelProvider(book.id)).value;
    final size = ref.watch(bookSizeProvider(book.id)).value ?? 0;
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final small = theme.textTheme.bodySmall?.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
    );
    final total = book.totalPages;
    final status = scanLabel(l10n, scanned, total);
    final complete = scanComplete(scanned, total);
    final green = theme.brightness == Brightness.dark
        ? Colors.green.shade300
        : Colors.green.shade700;
    final percent = ((read ?? 0) * 100).round();
    Widget bar(double value, Color color) => ClipRRect(
      borderRadius: BorderRadius.circular(2),
      child: LinearProgressIndicator(
        value: value,
        minHeight: 4,
        color: color,
        backgroundColor: color.withAlpha(40),
      ),
    );
    // Simgeli bilgi satırı (çubuğun altında).
    Widget line(
      IconData icon,
      Color? iconColor,
      List<InlineSpan> spans, {
      Widget? trailing,
    }) => Padding(
      padding: const EdgeInsets.only(top: 3),
      child: Row(
        children: [
          Icon(icon, size: 14, color: iconColor ?? small?.color),
          const SizedBox(width: 4),
          Expanded(
            child: Text.rich(
              TextSpan(children: spans),
              style: small,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          ?trailing,
        ],
      ),
    );
    final scanColor = theme.colorScheme.outline;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        // Okuma ilerlemesi (yeşil, tam genişlik); altında yüzde ve zaman.
        bar(read ?? 0, green),
        line(
          Icons.menu_book_outlined,
          green,
          [
            TextSpan(
              text: l10n.percentShort(percent),
              style: TextStyle(color: green, fontWeight: FontWeight.w700),
            ),
            TextSpan(
              text:
                  ' · ${book.lastReadAt == null ? l10n.neverRead : relativeTime(l10n, book.lastReadAt!)}',
            ),
          ],
          trailing: level == null
              ? null
              : CefrBadge(level: level.level, size: 10),
        ),
        const SizedBox(height: 8),
        // Tarama ayrı: basılı sayfa sayısı biliniyorsa çubukla.
        if (total != null && total > 0)
          bar((scanned / total).clamp(0, 1).toDouble(), scanColor),
        line(
          complete ? Icons.check_circle : Icons.document_scanner_outlined,
          complete ? green : null,
          [TextSpan(text: status)],
          trailing: size == 0
              ? null
              : Text(fileSizeLabel(size, l10n.localeName), style: small),
        ),
        if (words > 0 || marks > 0)
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Text(
              [
                if (words > 0) l10n.wordCount(words),
                if (marks > 0) l10n.highlightCount(marks),
              ].join(' · '),
              style: small,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
      ],
    );
  }
}
