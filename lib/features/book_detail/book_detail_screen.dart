import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/db/database.dart';
import '../../core/languages/languages.dart';
import '../../core/levels/cefr.dart';
import '../../core/providers.dart';
import '../../core/settings/app_settings.dart';
import '../../core/theme/app_mood.dart';
import '../../l10n/app_localizations.dart';
import '../../widgets/book_meta.dart';
import '../../widgets/file_size.dart';
import '../book3d/book3d.dart';
import '../book3d/book_open_route.dart';
import 'toc_list.dart';
import '../cards/card_list.dart';
import '../cards/cards_screen.dart';
import '../highlights/highlights_ui.dart';
import '../pages/pages_grid.dart';
import 'book_actions.dart';
import 'book_photos.dart';

/// Detaydaki dönen kitabın boyu ve alanı (raftan gelen kitap buraya iner).
const detailBookHeight = 220.0;
const _detailStage = 270.0;

/// Detaydaki kitabın ekrandaki merkezi: uygulama çubuğunun hemen altında.
Offset detailBookCenter(BuildContext context) {
  final media = MediaQuery.of(context);
  return Offset(
    media.size.width / 2,
    media.padding.top + kToolbarHeight + _detailStage / 2,
  );
}

/// `go` ile verilince detay sayfası kaymadan, belirerek açılır.
class FromShelfPreview {
  const FromShelfPreview();
}

Page<void> detailPage(GoRouterState state, Widget child) =>
    state.extra is FromShelfPreview
    ? _FadeInPage(key: state.pageKey, child: child)
    : MaterialPage<void>(key: state.pageKey, child: child);

class _FadeInPage extends Page<void> {
  const _FadeInPage({super.key, required this.child});

  final Widget child;

  @override
  Route<void> createRoute(BuildContext context) => _FadeInRoute(this);
}

/// Girişte belirir; sonrası olağan sayfa (geri giderken kayar, soldan
/// kaydırarak geri dönülür).
class _FadeInRoute extends MaterialPageRoute<void> {
  _FadeInRoute(_FadeInPage page)
    : super(settings: page, builder: (_) => page.child);

  bool _entered = false;

  @override
  Duration get transitionDuration => const Duration(milliseconds: 350);

  @override
  Widget buildTransitions(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    if (animation.status == AnimationStatus.completed ||
        animation.status == AnimationStatus.reverse ||
        (navigator?.userGestureInProgress ?? false)) {
      _entered = true;
    }
    final fading = !_entered;
    return super.buildTransitions(
      context,
      fading ? kAlwaysCompleteAnimation : animation,
      secondaryAnimation,
      FadeTransition(
        opacity: fading ? animation : kAlwaysCompleteAnimation,
        child: child,
      ),
    );
  }
}

class BookDetailScreen extends ConsumerStatefulWidget {
  const BookDetailScreen({super.key, required this.bookId});

  final int bookId;

  @override
  ConsumerState<BookDetailScreen> createState() => _BookDetailScreenState();
}

class _BookDetailScreenState extends ConsumerState<BookDetailScreen> {
  /// Üstteki 3B kitap: okumaya geçerken önce ön yüzüne döner, sonra oradan
  /// açılır.
  final _spin = SpinController();
  final _bookKey = GlobalKey();
  static const _bookHeight = detailBookHeight;

  @override
  void dispose() {
    _spin.dispose();
    super.dispose();
  }

  Future<void> _read(Book book) => openBookForReading(
    context,
    ref,
    book: book,
    spin: _spin,
    bookKey: _bookKey,
    height: _bookHeight,
  );

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final book = ref.watch(bookProvider(widget.bookId));
    final online = ref.watch(
      settingsProvider.select((s) => s.internetFeatures),
    );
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
                    switch (v) {
                      case 'front':
                        retakeBookPhoto(context, ref, book, BookPhoto.front);
                      case 'front_online':
                        _fetchCover(book);
                      case 'back':
                        retakeBookPhoto(context, ref, book, BookPhoto.back);
                      case 'spine':
                        retakeBookPhoto(context, ref, book, BookPhoto.spine);
                    }
                  },
                  itemBuilder: (_) => [
                    PopupMenuItem(
                      value: 'front',
                      child: Text(
                        book.coverPath == null
                            ? l10n.addFrontCover
                            : l10n.retakeFrontCover,
                      ),
                    ),
                    if (online)
                      PopupMenuItem(
                        value: 'front_online',
                        child: Text(l10n.fetchCoverOnline),
                      ),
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
                SliverToBoxAdapter(
                  child: _Header(
                    book: book,
                    spin: _spin,
                    bookKey: _bookKey,
                    bookHeight: _bookHeight,
                    // Kitaba dokununca "Okumaya başla" ile aynı: içi açılır.
                    onRead: book.scanStatus == ScanStatus.none
                        ? null
                        : () => _read(book),
                  ),
                ),
                SliverPersistentHeader(
                  pinned: true,
                  delegate: _TabBarDelegate(
                    _ActionButtons(book: book, onRead: () => _read(book)),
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
                  PagesGrid(bookId: book.id),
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

  /// Kapağı internetten getirir; bulunamazsa ya da indirilemezse not.
  Future<void> _fetchCover(Book book) async {
    final messenger = ScaffoldMessenger.of(context);
    final result = await fetchCoverOnline(context, ref, book);
    if (result.note case final note?) {
      messenger.showSnackBar(SnackBar(content: Text(note)));
    }
  }
}

class _Header extends StatefulWidget {
  const _Header({
    required this.book,
    required this.spin,
    required this.bookKey,
    required this.bookHeight,
    required this.onRead,
  });

  final Book book;
  final SpinController spin;
  final GlobalKey bookKey;
  final double bookHeight;
  final VoidCallback? onRead;

  @override
  State<_Header> createState() => _HeaderState();
}

class _HeaderState extends State<_Header> {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final book = widget.book;
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 0, 24, 8),
      child: Column(
        children: [
          // Kendiliğinden dönen 3B kitap: tutup çevrilir, bırakınca biraz
          // sonra yine döner; dokununca okuma açılır.
          Stack(
            children: [
              GestureDetector(
                key: const ValueKey('detail_book3d'),
                onTap: widget.onRead,
                child: SizedBox(
                  key: widget.bookKey,
                  height: _detailStage,
                  child: SpinningBook(
                    book: book,
                    height: widget.bookHeight,
                    controller: widget.spin,
                    autoSpin: true,
                  ),
                ),
              ),
              // Kitabın seviyesi sağ üstte; dokununca dağılım.
              Positioned(
                top: 0,
                right: 0,
                child: _LevelButton(bookId: book.id),
              ),
            ],
          ),
          const SizedBox(height: 4),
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
          const SizedBox(height: 4),
          _Facts(book: book),
        ],
      ),
    );
  }
}

/// "Okumaya başla / devam et" ve "Sayfa tara"; sekmelerle birlikte üstte
/// sabit kalır, uzun sayfa listesinde de hep erişilebilir.
class _ActionButtons extends StatelessWidget {
  const _ActionButtons({required this.book, required this.onRead});

  final Book book;
  final VoidCallback onRead;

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
              onPressed: book.scanStatus == ScanStatus.none ? null : onRead,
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

/// Başlığın altında tek satır: kitabın dili ve tarama durumu.
class _Facts extends ConsumerWidget {
  const _Facts({required this.book});

  final Book book;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final muted = theme.colorScheme.onSurfaceVariant;
    final counts = ref.watch(pageCountsProvider).value;
    final scanned = counts?[book.id] ?? 0;
    final complete = scanComplete(scanned, book.totalPages);
    final size = ref.watch(bookSizeProvider(book.id)).value ?? 0;
    // Hiç taranmamış kitapta da girilen sayfa sayısı görünsün.
    final total = scanned == 0 ? book.totalPages : null;
    final parts = [
      languageByCode(book.language).nativeName,
      if (total != null) l10n.totalPagesValue(total),
      if (counts != null) scanLabel(l10n, scanned, book.totalPages),
    ];
    return Text.rich(
      key: const ValueKey('book_facts'),
      TextSpan(
        children: [
          TextSpan(text: parts.join(' · ')),
          if (complete)
            WidgetSpan(
              alignment: PlaceholderAlignment.middle,
              child: Padding(
                padding: const EdgeInsets.only(left: 4),
                child: Icon(
                  Icons.check_circle,
                  key: const ValueKey('scan_complete'),
                  size: 15,
                  color: successColor(context),
                ),
              ),
            ),
          if (size > 0)
            TextSpan(text: ' · ${fileSizeLabel(size, l10n.localeName)}'),
        ],
      ),
      style: theme.textTheme.bodyMedium?.copyWith(color: muted),
      textAlign: TextAlign.center,
    );
  }
}

class _LevelButton extends ConsumerWidget {
  const _LevelButton({required this.bookId});

  final int bookId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final level = ref.watch(bookLevelProvider(bookId)).value;
    if (level == null) return const SizedBox.shrink();
    final l10n = AppLocalizations.of(context);
    return IconButton(
      key: const ValueKey('book_level'),
      tooltip: '${l10n.bookLevel}: ${cefrName(l10n, level.level)}',
      icon: CefrBadge(level: level.level, size: 14),
      onPressed: () => showModalBottomSheet<void>(
        context: context,
        showDragHandle: true,
        builder: (context) => _LevelSheet(level: level),
      ),
    );
  }
}

/// Kitaptaki kelimelerin seviyelere dağılımı.
class _LevelSheet extends StatelessWidget {
  const _LevelSheet({required this.level});

  final BookLevel level;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                CefrBadge(level: level.level, size: 18),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    '${l10n.bookLevel}: ${cefrName(l10n, level.level)}',
                    style: theme.textTheme.titleMedium,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(l10n.bookLevelHint, style: theme.textTheme.bodySmall),
            const SizedBox(height: 16),
            for (var v = 1; v <= 6; v++)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Row(
                  children: [
                    SizedBox(width: 32, child: Text(cefrCode(v))),
                    Expanded(
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(4),
                        child: LinearProgressIndicator(
                          value: level.shares[v - 1],
                          minHeight: 10,
                          color: cefrColor(
                            v,
                            dark: theme.brightness == Brightness.dark,
                          ),
                          backgroundColor: theme.colorScheme.onSurface
                              .withValues(alpha: 0.06),
                        ),
                      ),
                    ),
                    SizedBox(
                      width: 48,
                      child: Text(
                        '%${(level.shares[v - 1] * 100).round()}',
                        textAlign: TextAlign.end,
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}
