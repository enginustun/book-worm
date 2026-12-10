import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/db/database.dart';
import '../../core/providers.dart';
import '../../l10n/app_localizations.dart';
import 'page_actions.dart';
import 'page_title.dart';
import '../../widgets/empty_state.dart';

/// Kitap detayındaki Sayfalar sekmesi: sürükleyerek sıralama, kaydırarak
/// silme, dokununca sayfa ve metin görünümü.
class PagesList extends ConsumerWidget {
  const PagesList({super.key, required this.bookId});

  final int bookId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final pages = ref.watch(pagesProvider(bookId));
    return pages.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => Center(child: Text('$e')),
      data: (list) {
        if (list.isEmpty) {
          return EmptyState(
            icon: Icons.document_scanner_outlined,
            title: l10n.pagesEmptyTitle,
            message: l10n.pagesEmptyMessage,
            action: FilledButton.icon(
              onPressed: () => context.push('/scan/$bookId'),
              icon: const Icon(Icons.document_scanner_outlined),
              label: Text(l10n.scanPages),
            ),
          );
        }
        return ReorderableListView.builder(
          padding: const EdgeInsets.only(bottom: 32),
          header: Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
            child: Text(
              l10n.pagesHint,
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ),
          itemCount: list.length,
          onReorderItem: (oldIndex, newIndex) {
            final ids = list.map((p) => p.id).toList();
            ids.insert(newIndex, ids.removeAt(oldIndex));
            ref.read(databaseProvider).reorderPages(ids);
          },
          itemBuilder: (context, i) =>
              _PageTile(key: ValueKey(list[i].id), page: list[i], index: i),
        );
      },
    );
  }
}

class _PageTile extends ConsumerWidget {
  const _PageTile({super.key, required this.page, required this.index});

  final BookPage page;
  final int index;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final number = ref.watch(pageNumbersProvider(page.bookId))[page.id];
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final files = ref.read(appFilesProvider);
    final text = page.editedText ?? page.ocrText;
    final firstLine = text
        .split('\n')
        .firstWhere((l) => l.trim().isNotEmpty, orElse: () => '');
    final subtitle = switch (page.ocrStatus) {
      OcrStatus.pending => l10n.ocrPending,
      OcrStatus.failed => l10n.ocrFailed,
      OcrStatus.done => firstLine.isEmpty ? l10n.noTextFound : firstLine,
    };
    return Dismissible(
      key: ValueKey('dismiss_${page.id}'),
      direction: DismissDirection.endToStart,
      background: Container(
        color: theme.colorScheme.error,
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 24),
        child: Icon(Icons.delete, color: theme.colorScheme.onError),
      ),
      confirmDismiss: (_) => showDialog<bool>(
        context: context,
        builder: (c) => AlertDialog(
          title: Text(l10n.deletePageTitle),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(c, false),
              child: Text(l10n.cancel),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(c, true),
              child: Text(l10n.delete),
            ),
          ],
        ),
      ),
      onDismissed: (_) async {
        await ref.read(databaseProvider).deletePage(page.id);
        await files.deleteIfExists(page.imagePath);
      },
      child: ListTile(
        onTap: () => context.push('/page/${page.id}'),
        onLongPress: () => showPageActions(context, ref, page),
        leading: SizedBox(
          width: 44,
          height: 60,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: page.imagePath == null
                ? const ColoredBox(color: Colors.black12)
                : Image.file(
                    File(files.resolve(page.imagePath!)),
                    fit: BoxFit.cover,
                    cacheWidth: 132,
                  ),
          ),
        ),
        title: Text(pageTitle(l10n, number, index)),
        subtitle: Row(
          children: [
            if (page.ocrStatus == OcrStatus.pending)
              const Padding(
                padding: EdgeInsets.only(right: 6),
                child: SizedBox.square(
                  dimension: 12,
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
              ),
            if (page.ocrStatus == OcrStatus.failed)
              Padding(
                padding: const EdgeInsets.only(right: 6),
                child: Icon(
                  Icons.error_outline,
                  size: 16,
                  color: theme.colorScheme.error,
                ),
              ),
            if (page.isToc)
              Padding(
                padding: const EdgeInsets.only(right: 6),
                child: Text(
                  l10n.tocBadge,
                  style: TextStyle(
                    color: theme.colorScheme.primary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            Expanded(
              child: Text(
                subtitle,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
        trailing: ReorderableDragStartListener(
          index: index,
          child: const Icon(Icons.drag_handle),
        ),
      ),
    );
  }
}
