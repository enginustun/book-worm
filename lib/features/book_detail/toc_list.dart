import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/providers.dart';
import '../../l10n/app_localizations.dart';
import '../../widgets/empty_state.dart';

/// Kitap detayındaki İçindekiler sekmesi: işaretli içindekiler
/// sayfalarından çıkarılan bölümler. Dokununca o numaralı sayfa açılır.
class TocList extends ConsumerWidget {
  const TocList({super.key, required this.bookId});

  final int bookId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final entries = ref.watch(tocProvider(bookId));
    if (entries.isEmpty) {
      return EmptyState(
        icon: Icons.list_alt,
        title: l10n.contentsEmptyTitle,
        message: l10n.contentsEmptyMessage,
      );
    }
    final numbers = ref.watch(pageNumbersProvider(bookId));
    final pageByNumber = {
      for (final e in numbers.entries) e.value.number: e.key,
    };
    return ListView.builder(
      padding: const EdgeInsets.only(bottom: 32),
      itemCount: entries.length,
      itemBuilder: (context, i) {
        final e = entries[i];
        final pageId = pageByNumber[e.page];
        return ListTile(
          enabled: pageId != null,
          title: Text(e.title),
          subtitle: pageId == null ? Text(l10n.notScanned) : null,
          trailing: Text(
            '${e.page}',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          onTap: pageId == null ? null : () => context.push('/page/$pageId'),
        );
      },
    );
  }
}
