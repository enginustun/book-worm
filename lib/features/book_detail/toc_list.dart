import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/providers.dart';
import '../../l10n/app_localizations.dart';
import '../../widgets/empty_state.dart';

/// Kitap detayındaki İçindekiler sekmesi: içindekiler sayfasından ya da
/// bölüm açılışlarından çıkarılan bölümler. Dokununca okuma ekranı o
/// bölümden açılır.
class TocList extends ConsumerWidget {
  const TocList({super.key, required this.bookId});

  final int bookId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final chapters = ref.watch(chaptersProvider(bookId));
    if (chapters.isEmpty) {
      return EmptyState(
        icon: Icons.list_alt,
        title: l10n.contentsEmptyTitle,
        message: l10n.contentsEmptyMessage,
      );
    }
    final pages = ref.watch(pagesProvider(bookId)).value ?? const [];
    return ListView.builder(
      padding: const EdgeInsets.only(bottom: 32),
      itemCount: chapters.length,
      itemBuilder: (context, i) {
        final c = chapters[i];
        final index = c.pageIndex;
        return ListTile(
          enabled: index != null,
          title: Text(c.title),
          subtitle: index == null ? Text(l10n.notScanned) : null,
          trailing: c.pageNo == null
              ? null
              : Text(
                  '${c.pageNo}',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
          onTap: index == null
              ? null
              : () => context.push('/read/$bookId?page=${pages[index].id}'),
        );
      },
    );
  }
}
