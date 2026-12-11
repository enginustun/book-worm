import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/db/database.dart';
import '../../core/providers.dart';
import '../../core/settings/app_settings.dart';
import '../../l10n/app_localizations.dart';
import '../../widgets/book_cover.dart';
import '../../widgets/book_meta.dart';
import '../../widgets/empty_state.dart';
import '../book_detail/book_actions.dart';
import '../bookshelf/bookshelf_view.dart';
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
            // Görünüm: ızgara, liste ya da raf.
            PopupMenuButton<LibraryView>(
              key: const ValueKey('library_view_menu'),
              tooltip: l10n.libraryViewMode,
              icon: Icon(viewIcon(view)),
              initialValue: view,
              onSelected: ref.read(settingsProvider.notifier).setLibraryView,
              itemBuilder: (_) => [
                for (final v in LibraryView.values)
                  PopupMenuItem(
                    value: v,
                    child: ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: Icon(viewIcon(v)),
                      title: Text(viewLabel(l10n, v)),
                      trailing: v == view ? const Icon(Icons.check) : null,
                    ),
                  ),
              ],
            ),
          if (hasBooks && view == LibraryView.shelf)
            IconButton(
              key: const ValueKey('shelf_scan'),
              tooltip: l10n.shelfScan,
              icon: const Icon(Icons.document_scanner_outlined),
              onPressed: () => context.push('/shelf-scan'),
            ),
          if (hasBooks && view == LibraryView.shelf)
            IconButton(
              key: const ValueKey('add_shelf'),
              tooltip: l10n.addShelf,
              icon: const Icon(Icons.add_box_outlined),
              onPressed: () => ref
                  .read(settingsProvider.notifier)
                  .setShelfCount(ref.read(settingsProvider).shelfCount + 1),
            ),
        ],
      ),
      // Alt menünün üstünde dursun (gövde menünün arkasına uzanıyor).
      floatingActionButton: hasBooks
          ? Padding(
              padding: EdgeInsets.only(
                bottom: MediaQuery.paddingOf(context).bottom,
              ),
              child: FloatingActionButton(
                tooltip: l10n.addBook,
                onPressed: () => context.push('/add-book'),
                child: const Icon(Icons.add),
              ),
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
          if (view == LibraryView.shelf) return BookshelfView(books: list);
          return view == LibraryView.grid
              ? GridView.builder(
                  padding: EdgeInsets.fromLTRB(
                    16,
                    8,
                    16,
                    96 + MediaQuery.paddingOf(context).bottom,
                  ),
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
                  padding: EdgeInsets.fromLTRB(
                    0,
                    8,
                    0,
                    96 + MediaQuery.paddingOf(context).bottom,
                  ),
                  itemCount: list.length,
                  separatorBuilder: (_, _) => const Divider(height: 1),
                  itemBuilder: (context, i) => _BookListTile(book: list[i]),
                );
        },
      ),
    );
  }
}

IconData viewIcon(LibraryView v) => switch (v) {
  LibraryView.grid => Icons.grid_view,
  LibraryView.list => Icons.view_list,
  LibraryView.shelf => Icons.shelves,
};

String viewLabel(AppLocalizations l10n, LibraryView v) => switch (v) {
  LibraryView.grid => l10n.viewGrid,
  LibraryView.list => l10n.viewList,
  LibraryView.shelf => l10n.viewShelf,
};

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
          BookMeta(book: book),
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
                  BookMeta(book: book),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
