import 'package:drift/drift.dart' show Value;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/db/database.dart';
import '../../core/languages/languages.dart';
import '../../core/providers.dart';
import '../../l10n/app_localizations.dart';
import '../../widgets/book_spine.dart';
import '../book3d/book3d.dart';
import '../spine/spine_capture.dart';
import '../../widgets/book_cover.dart';
import 'toc_list.dart';
import '../cards/card_list.dart';
import '../cards/cards_screen.dart';
import '../highlights/highlights_ui.dart';
import '../pages/pages_list.dart';
import '../scanner/page_camera.dart';
import 'book_actions.dart';

class BookDetailScreen extends ConsumerWidget {
  const BookDetailScreen({super.key, required this.bookId});

  final int bookId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final book = ref.watch(bookProvider(bookId));
    return book.when(
      loading: () =>
          const Scaffold(body: Center(child: CircularProgressIndicator())),
      error: (e, _) => Scaffold(body: Center(child: Text('$e'))),
      data: (book) {
        if (book == null) {
          return Scaffold(
            appBar: AppBar(),
            body: Center(child: Text(l10n.bookNotFound)),
          );
        }
        return DefaultTabController(
          length: 4,
          child: Scaffold(
            appBar: AppBar(
              actions: [
                IconButton(
                  tooltip: l10n.editBook,
                  icon: const Icon(Icons.edit_outlined),
                  onPressed: () => showEditBookSheet(context, book),
                ),
                PopupMenuButton<String>(
                  onSelected: (v) {
                    if (v == 'delete') confirmDeleteBook(context, book);
                    if (v == 'back') _addBackCover(context, ref, book);
                    if (v == 'spine') _addSpine(context, ref, book);
                  },
                  itemBuilder: (_) => [
                    PopupMenuItem(
                      value: 'back',
                      child: Text(
                        book.backCoverPath == null
                            ? l10n.addBackCover
                            : l10n.retakeBackCover,
                      ),
                    ),
                    PopupMenuItem(
                      value: 'spine',
                      child: Text(
                        book.spinePath == null
                            ? l10n.addSpine
                            : l10n.retakeSpine,
                      ),
                    ),
                    PopupMenuItem(
                      value: 'delete',
                      child: Text(l10n.deleteBook),
                    ),
                  ],
                ),
              ],
            ),
            body: NestedScrollView(
              headerSliverBuilder: (context, _) => [
                SliverToBoxAdapter(child: _Header(book: book)),
                SliverPersistentHeader(
                  pinned: true,
                  delegate: _TabBarDelegate(
                    _ActionButtons(book: book),
                    TabBar(
                      tabs: [
                        Tab(text: l10n.tabPages),
                        Tab(text: l10n.tabContents),
                        Tab(text: l10n.tabHighlights),
                        Tab(text: l10n.tabWords),
                      ],
                    ),
                    Theme.of(context).colorScheme.surface,
                  ),
                ),
              ],
              body: TabBarView(
                children: [
                  PagesList(bookId: book.id),
                  TocList(bookId: book.id),
                  HighlightsList(
                    bookId: book.id,
                    onOpen: (pageId) =>
                        context.push('/read/${book.id}?page=$pageId'),
                  ),
                  CardList(
                    bookId: book.id,
                    header: StudyHeader(bookId: book.id),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Future<void> _addBackCover(
    BuildContext context,
    WidgetRef ref,
    Book book,
  ) async {
    final l10n = AppLocalizations.of(context);
    final path = await Navigator.of(context, rootNavigator: true).push<String>(
      MaterialPageRoute(
        fullscreenDialog: true,
        builder: (_) => CaptureImageScreen(title: l10n.stepBackCover),
      ),
    );
    if (path == null) return;
    final files = ref.read(appFilesProvider);
    final saved = await files.saveBookImage(path, name: 'back');
    await ref
        .read(databaseProvider)
        .updateBook(book.id, BooksCompanion(backCoverPath: Value(saved)));
    await files.deleteIfExists(book.backCoverPath);
  }
}

Future<void> _addSpine(BuildContext context, WidgetRef ref, Book book) async {
  final path = await captureSpine(context);
  if (path == null) return;
  final files = ref.read(appFilesProvider);
  final saved = await files.saveBookImage(path, name: 'spine');
  await ref
      .read(databaseProvider)
      .updateBook(book.id, BooksCompanion(spinePath: Value(saved)));
  await files.deleteIfExists(book.spinePath);
}

class _Header extends StatefulWidget {
  const _Header({required this.book});

  final Book book;

  @override
  State<_Header> createState() => _HeaderState();
}

class _HeaderState extends State<_Header> {
  int _coverIndex = 0;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final book = widget.book;
    Widget cover(String? path) => Center(
      child: AspectRatio(
        aspectRatio: 2 / 3,
        child: Material(
          elevation: 3,
          borderRadius: BorderRadius.circular(8),
          child: BookCover(path: path, title: book.title),
        ),
      ),
    );
    // Ön kapak, arka kapak ve sırt (yoksa kapak renginden üretilen).
    final covers = <Widget>[
      cover(book.coverPath),
      if (book.backCoverPath != null) cover(book.backCoverPath),
      Center(
        child: SizedBox(
          key: const ValueKey('detail_spine'),
          height: 260,
          width: 260 * spineWidthRatio(book.totalPages),
          child: Material(
            elevation: 3,
            borderRadius: BorderRadius.circular(3),
            clipBehavior: Clip.antiAlias,
            child: BookSpine(book: book),
          ),
        ),
      ),
    ];
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 0, 24, 8),
      child: Column(
        children: [
          SizedBox(
            height: 260,
            child: PageView.builder(
              itemCount: covers.length,
              onPageChanged: (i) => setState(() => _coverIndex = i),
              // Kapağa dokununca kitap 3B açılır.
              itemBuilder: (_, i) => GestureDetector(
                key: ValueKey('cover_$i'),
                onTap: () => showBook3D(context, book),
                child: covers[i],
              ),
            ),
          ),
          if (covers.length > 1) ...[
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                for (var i = 0; i < covers.length; i++)
                  Container(
                    width: 8,
                    height: 8,
                    margin: const EdgeInsets.symmetric(horizontal: 3),
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: i == _coverIndex
                          ? theme.colorScheme.primary
                          : theme.colorScheme.outlineVariant,
                    ),
                  ),
              ],
            ),
          ],
          const SizedBox(height: 16),
          Text(
            book.title,
            style: theme.textTheme.headlineSmall,
            textAlign: TextAlign.center,
          ),
          if (book.author.isNotEmpty)
            Text(
              book.author,
              style: theme.textTheme.titleMedium,
              textAlign: TextAlign.center,
            ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            alignment: WrapAlignment.center,
            children: [
              Chip(
                avatar: const Icon(Icons.translate, size: 18),
                label: Text(languageByCode(book.language).nativeName),
              ),
              if (book.totalPages != null)
                Chip(label: Text(l10n.totalPagesValue(book.totalPages!))),
              Chip(
                label: Text(switch (book.scanStatus) {
                  ScanStatus.none => l10n.scanStatusNone,
                  ScanStatus.scanning => l10n.scanStatusScanning,
                  ScanStatus.done => l10n.scanStatusDone,
                }),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// "Okumaya başla / devam et" ve "Sayfa tara"; sekmelerle birlikte üstte
/// sabit kalır, uzun sayfa listesinde de hep erişilebilir.
class _ActionButtons extends StatelessWidget {
  const _ActionButtons({required this.book});

  final Book book;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 8, 24, 4),
      child: Row(
        children: [
          Expanded(
            child: FilledButton.icon(
              // Önce sayfa taranmalı.
              onPressed: book.scanStatus == ScanStatus.none
                  ? null
                  : () => context.push('/read/${book.id}'),
              icon: const Icon(Icons.menu_book),
              label: Text(
                book.lastReadAt == null
                    ? l10n.startReading
                    : l10n.continueReading,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: OutlinedButton.icon(
              onPressed: () => context.push('/scan/${book.id}'),
              icon: const Icon(Icons.document_scanner_outlined),
              label: Text(l10n.scanPages),
            ),
          ),
        ],
      ),
    );
  }
}

class _TabBarDelegate extends SliverPersistentHeaderDelegate {
  _TabBarDelegate(this.actions, this.tabBar, this.color);

  static const _actionsHeight = 60.0;

  final Widget actions;
  final TabBar tabBar;
  final Color color;

  @override
  double get minExtent => _actionsHeight + tabBar.preferredSize.height;
  @override
  double get maxExtent => minExtent;

  @override
  Widget build(
    BuildContext context,
    double shrinkOffset,
    bool overlapsContent,
  ) => ColoredBox(
    color: color,
    child: Column(
      children: [
        SizedBox(height: _actionsHeight, child: actions),
        tabBar,
      ],
    ),
  );

  @override
  bool shouldRebuild(_TabBarDelegate old) =>
      old.actions != actions || old.tabBar != tabBar || old.color != color;
}
