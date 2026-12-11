import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/db/database.dart';
import '../../core/providers.dart';
import '../../core/settings/app_settings.dart';
import '../../l10n/app_localizations.dart';
import '../../widgets/book_cover.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/relative_time.dart';
import '../book_detail/book_actions.dart';
import '../stats/weekly_summary.dart';

class LibraryScreen extends ConsumerWidget {
  const LibraryScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final books = ref.watch(booksProvider);
    final view = ref.watch(settingsProvider.select((s) => s.libraryView));
    final hasBooks = books.value?.isNotEmpty ?? false;

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.navLibrary),
        actions: [
          const StreakButton(),
          if (hasBooks)
            IconButton(
              tooltip: view == LibraryView.grid
                  ? l10n.showAsList
                  : l10n.showAsGrid,
              icon: Icon(
                view == LibraryView.grid ? Icons.view_list : Icons.grid_view,
              ),
              onPressed: () => ref
                  .read(settingsProvider.notifier)
                  .setLibraryView(
                    view == LibraryView.grid
                        ? LibraryView.list
                        : LibraryView.grid,
                  ),
            ),
        ],
      ),
      floatingActionButton: hasBooks
          ? FloatingActionButton(
              tooltip: l10n.addBook,
              onPressed: () => context.push('/add-book'),
              child: const Icon(Icons.add),
            )
          : null,
      body: books.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('$e')),
        data: (list) {
          if (list.isEmpty) {
            return EmptyState(
              icon: Icons.auto_stories_outlined,
              title: l10n.libraryEmptyTitle,
              message: l10n.libraryEmptyMessage,
              action: FilledButton.icon(
                onPressed: () => context.push('/add-book'),
                icon: const Icon(Icons.add),
                label: Text(l10n.addBook),
              ),
            );
          }
          return view == LibraryView.grid
              ? GridView.builder(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
                  gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                    maxCrossAxisExtent: 180,
                    mainAxisSpacing: 16,
                    crossAxisSpacing: 16,
                    childAspectRatio: 0.45,
                  ),
                  itemCount: list.length,
                  itemBuilder: (context, i) => _BookGridTile(book: list[i]),
                )
              : ListView.separated(
                  padding: const EdgeInsets.fromLTRB(0, 8, 0, 96),
                  itemCount: list.length,
                  separatorBuilder: (_, _) => const Divider(height: 1),
                  itemBuilder: (context, i) => _BookListTile(book: list[i]),
                );
        },
      ),
    );
  }
}

/// Kartta gösterilen ilerleme ve durum satırları.
class _BookMeta extends ConsumerWidget {
  const _BookMeta({required this.book});

  final Book book;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final scanned = ref.watch(pageCountsProvider).value?[book.id] ?? 0;
    final words = ref.watch(cardCountsProvider).value?[book.id] ?? 0;
    final marks = ref.watch(highlightCountsProvider).value?[book.id] ?? 0;
    final read = ref.watch(readingProgressProvider).value?[book.id];
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final small = theme.textTheme.bodySmall?.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
    );
    final total = book.totalPages;
    final status = scanned == 0
        ? l10n.scanStatusNone
        : total != null
        ? l10n.scannedOfTotal(scanned, total)
        : l10n.scannedCount(scanned);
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
    Widget line(IconData icon, Color? iconColor, List<InlineSpan> spans) =>
        Padding(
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
        line(Icons.menu_book_outlined, green, [
          TextSpan(
            text: l10n.percentShort(percent),
            style: TextStyle(color: green, fontWeight: FontWeight.w700),
          ),
          TextSpan(
            text:
                ' · ${book.lastReadAt == null ? l10n.neverRead : relativeTime(l10n, book.lastReadAt!)}',
          ),
        ]),
        const SizedBox(height: 8),
        // Tarama ayrı: basılı sayfa sayısı biliniyorsa çubukla.
        if (total != null && total > 0)
          bar((scanned / total).clamp(0, 1).toDouble(), scanColor),
        line(Icons.document_scanner_outlined, null, [TextSpan(text: status)]),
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

void _openBook(BuildContext context, Book book) =>
    context.go('/library/book/${book.id}');

class _BookGridTile extends StatelessWidget {
  const _BookGridTile({required this.book});

  final Book book;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return InkWell(
      borderRadius: BorderRadius.circular(8),
      onTap: () => _openBook(context, book),
      onLongPress: () => showBookActions(context, book),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Kapak kalan alanı doldurur; metinler altta sabit kalır.
          Expanded(
            child: Align(
              alignment: Alignment.bottomCenter,
              child: AspectRatio(
                aspectRatio: 2 / 3,
                child: Material(
                  elevation: 2,
                  borderRadius: BorderRadius.circular(8),
                  child: BookCover(path: book.coverPath, title: book.title),
                ),
              ),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            book.title,
            style: theme.textTheme.titleSmall,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
          if (book.author.isNotEmpty)
            Text(
              book.author,
              style: theme.textTheme.bodySmall,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          const SizedBox(height: 4),
          _BookMeta(book: book),
        ],
      ),
    );
  }
}

class _BookListTile extends StatelessWidget {
  const _BookListTile({required this.book});

  final Book book;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return InkWell(
      onTap: () => _openBook(context, book),
      onLongPress: () => showBookActions(context, book),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              width: 84,
              height: 126,
              child: BookCover(
                path: book.coverPath,
                title: book.title,
                borderRadius: 6,
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    book.title,
                    style: theme.textTheme.titleMedium,
                    maxLines: 2,
                  ),
                  if (book.author.isNotEmpty)
                    Text(
                      book.author,
                      style: theme.textTheme.bodyMedium,
                      maxLines: 1,
                    ),
                  const SizedBox(height: 8),
                  _BookMeta(book: book),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
