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
import '../bookshelf/shelf_layout.dart';
import '../bookshelf/shelf_search.dart';
import '../bookshelf/shelf_theme.dart';
import '../room/room_view.dart';
import '../stats/weekly_summary.dart';

class LibraryScreen extends ConsumerWidget {
  const LibraryScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final books = ref.watch(booksProvider);
    final view = ref.watch(settingsProvider.select((s) => s.libraryView));
    final hasBooks = books.value?.isNotEmpty ?? false;

    // Raf görünümünde üst çubuk, düğmeler ve menüler rafın ahşabına uyar.
    final shelfTheme = ref.watch(settingsProvider.select((s) => s.shelfTheme));
    // Odada kitaplığa girilince raf ekranı açılır: raf düğmeleri de gelir.
    final roomShelf =
        view == LibraryView.room && ref.watch(roomShelfOpenProvider);
    final onShelf = view == LibraryView.shelf || roomShelf;
    final woody = onShelf || view == LibraryView.room;
    // Rafta arama: açıkken üst çubukta arama kutusu durur.
    final query = onShelf && hasBooks ? ref.watch(shelfQueryProvider) : null;
    final base = Theme.of(context);
    return AnimatedTheme(
      data: woody ? shelfUiTheme(base, shelfTheme) : base,
      // İçerideki menüler ve pencereler raf temasını alsın diye yeni bağlam.
      child: Builder(
        builder: (context) => Scaffold(
          // Raf boyu ekrandan hesaplanır: arama klavyesi rafları küçültmesin.
          resizeToAvoidBottomInset: !woody,
          appBar: AppBar(
            title: query == null
                ? Text(l10n.navLibrary)
                : TextField(
                    key: const ValueKey('shelf_search_field'),
                    autofocus: true,
                    textInputAction: TextInputAction.search,
                    decoration: InputDecoration(
                      hintText: l10n.shelfSearchHint,
                      border: InputBorder.none,
                      prefixIcon: const Icon(Icons.search),
                    ),
                    onChanged: ref.read(shelfQueryProvider.notifier).set,
                  ),
            actions: [
              if (query != null)
                IconButton(
                  key: const ValueKey('shelf_search_close'),
                  tooltip: MaterialLocalizations.of(context).closeButtonTooltip,
                  icon: const Icon(Icons.close),
                  onPressed: ref.read(shelfQueryProvider.notifier).close,
                ),
              if (query == null) const StreakButton(),
              if (hasBooks && onShelf && query == null)
                IconButton(
                  key: const ValueKey('shelf_search'),
                  tooltip: l10n.shelfSearch,
                  icon: const Icon(Icons.search),
                  onPressed: ref.read(shelfQueryProvider.notifier).open,
                ),
              if (hasBooks && query == null)
                // Görünüm: ızgara, liste ya da raf.
                PopupMenuButton<LibraryView>(
                  key: const ValueKey('library_view_menu'),
                  tooltip: l10n.libraryViewMode,
                  icon: Icon(viewIcon(view)),
                  initialValue: view,
                  onSelected: (v) {
                    ref.read(shelfQueryProvider.notifier).close();
                    ref.read(settingsProvider.notifier).setLibraryView(v);
                  },
                  itemBuilder: (_) => [
                    for (final v in LibraryView.values)
                      PopupMenuItem(
                        value: v,
                        // ListTile menünün dar genişliğinde yazıyı sıkıştırıyordu.
                        child: Row(
                          children: [
                            Icon(viewIcon(v)),
                            const SizedBox(width: 16),
                            Text(viewLabel(l10n, v)),
                            const SizedBox(width: 24),
                            Icon(
                              Icons.check,
                              color: v == view ? null : Colors.transparent,
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
              if (hasBooks && onShelf && query == null)
                IconButton(
                  key: const ValueKey('shelf_scan'),
                  tooltip: l10n.shelfScan,
                  icon: const Icon(Icons.document_scanner_outlined),
                  onPressed: () => context.push('/shelf-scan'),
                ),
              if (hasBooks && onShelf && query == null)
                PopupMenuButton<String>(
                  key: const ValueKey('shelf_menu'),
                  onSelected: (v) => switch (v) {
                    'add' =>
                      ref
                          .read(settingsProvider.notifier)
                          .setShelfCount(
                            ref.read(settingsProvider).shelfCount + 1,
                          ),
                    'sort' => _sortShelves(
                      context,
                      ref,
                      books.value ?? const [],
                    ),
                    _ => _pickTheme(context, ref),
                  },
                  itemBuilder: (_) => [
                    if (!roomShelf)
                      PopupMenuItem(
                        value: 'add',
                        child: ListTile(
                          contentPadding: EdgeInsets.zero,
                          leading: const Icon(Icons.add_box_outlined),
                          title: Text(l10n.addShelf),
                        ),
                      ),
                    PopupMenuItem(
                      value: 'sort',
                      child: ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: const Icon(Icons.sort),
                        title: Text(l10n.sortShelves),
                      ),
                    ),
                    if (!roomShelf)
                      PopupMenuItem(
                        value: 'theme',
                        child: ListTile(
                          contentPadding: EdgeInsets.zero,
                          leading: const Icon(Icons.palette_outlined),
                          title: Text(l10n.shelfTheme),
                        ),
                      ),
                  ],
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
              if (view == LibraryView.room) return RoomView(books: list);
              return view == LibraryView.grid
                  ? GridView.builder(
                      padding: EdgeInsets.fromLTRB(
                        16,
                        8,
                        16,
                        96 + MediaQuery.paddingOf(context).bottom,
                      ),
                      gridDelegate:
                          const SliverGridDelegateWithMaxCrossAxisExtent(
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
        ),
      ),
    );
  }
}

IconData viewIcon(LibraryView v) => switch (v) {
  LibraryView.grid => Icons.grid_view,
  LibraryView.list => Icons.view_list,
  LibraryView.shelf => Icons.shelves,
  LibraryView.room => Icons.weekend_outlined,
};

String viewLabel(AppLocalizations l10n, LibraryView v) => switch (v) {
  LibraryView.grid => l10n.viewGrid,
  LibraryView.list => l10n.viewList,
  LibraryView.shelf => l10n.viewShelf,
  LibraryView.room => l10n.viewRoom,
};

Future<void> _pickTheme(BuildContext context, WidgetRef ref) async {
  final theme = await pickShelfTheme(
    context,
    ref.read(settingsProvider).shelfTheme,
  );
  if (theme != null) {
    await ref.read(settingsProvider.notifier).setShelfTheme(theme);
  }
}

Future<void> _sortShelves(
  BuildContext context,
  WidgetRef ref,
  List<Book> books,
) async {
  final l10n = AppLocalizations.of(context);
  final sort = await showModalBottomSheet<ShelfSort>(
    context: context,
    builder: (context) => SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ListTile(title: Text(l10n.sortShelves)),
          for (final (s, icon, label) in [
            (ShelfSort.title, Icons.sort_by_alpha, l10n.sortByTitle),
            (ShelfSort.author, Icons.person_outline, l10n.sortByAuthor),
            (ShelfSort.added, Icons.schedule, l10n.sortByAdded),
          ])
            ListTile(
              key: ValueKey('sort_${s.name}'),
              leading: Icon(icon),
              title: Text(label),
              onTap: () => Navigator.pop(context, s),
            ),
        ],
      ),
    ),
  );
  if (sort == null || !context.mounted) return;
  final messenger = ScaffoldMessenger.of(context);
  final (before, piles, positions, count) = await sortBookshelf(
    ref,
    books,
    sort,
  );
  messenger.showSnackBar(
    SnackBar(
      content: Text(l10n.shelvesSorted),
      action: SnackBarAction(
        label: l10n.undo,
        onPressed: () async {
          await ref
              .read(databaseProvider)
              .saveShelfLayout(before, piles, positions);
          await ref.read(settingsProvider.notifier).setShelfCount(count);
        },
      ),
    ),
  );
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
          // Kapaklar hep aynı boyda ve satırda aynı hizada; bilgiler altında,
          // uzunluğu ne olursa olsun kapağı kaydırmaz.
          AspectRatio(
            aspectRatio: 2 / 3,
            child: Material(
              elevation: 2,
              borderRadius: BorderRadius.circular(8),
              child: BookCover(path: book.coverPath, title: book.title),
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
          // Sığmayan bilgi kesilir, taşmaz.
          Expanded(
            child: ClipRect(
              child: OverflowBox(
                alignment: Alignment.topLeft,
                maxHeight: double.infinity,
                child: BookMeta(book: book),
              ),
            ),
          ),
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
