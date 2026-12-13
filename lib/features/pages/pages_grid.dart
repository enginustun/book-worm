import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/db/database.dart';
import '../../core/providers.dart';
import '../../l10n/app_localizations.dart';
import '../../widgets/empty_state.dart';
import 'page_actions.dart';
import 'page_title.dart';

/// Kitap detayındaki Sayfalar sekmesi: sayfalar galeri gibi yan yana.
/// Dokununca sayfa ve metin görünümü, uzun basınca işlemler. "Yerini
/// değiştir" seçilince dokunulan sayfanın yerine taşınır.
class PagesGrid extends ConsumerStatefulWidget {
  const PagesGrid({super.key, required this.bookId});

  final int bookId;

  @override
  ConsumerState<PagesGrid> createState() => _PagesGridState();
}

class _PagesGridState extends ConsumerState<PagesGrid> {
  /// Yeni yeri beklenen sayfa.
  int? _movingId;

  Future<void> _moveTo(List<BookPage> pages, int index) async {
    final ids = [for (final p in pages) p.id];
    final from = ids.indexOf(_movingId!);
    setState(() => _movingId = null);
    if (from < 0 || from == index) return;
    ids.insert(index, ids.removeAt(from));
    await ref.read(databaseProvider).reorderPages(ids);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final numbers = ref.watch(pageNumbersProvider(widget.bookId));
    final readPages =
        ref.watch(readPagesProvider(widget.bookId)).value ?? const <int>{};
    return ref
        .watch(pagesProvider(widget.bookId))
        .when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (e, _) => Center(child: Text('$e')),
          data: (pages) {
            if (pages.isEmpty) {
              return EmptyState(
                icon: Icons.document_scanner_outlined,
                title: l10n.pagesEmptyTitle,
                message: l10n.pagesEmptyMessage,
                action: FilledButton.icon(
                  onPressed: () => context.push('/scan/${widget.bookId}'),
                  icon: const Icon(Icons.document_scanner_outlined),
                  label: Text(l10n.scanPages),
                ),
              );
            }
            final moving = pages.indexWhere((p) => p.id == _movingId);
            final first = pages.indexWhere((p) => numbers[p.id]?.number == 1);
            return Column(
              children: [
                // Taşırken ne yapılacağı, kaydırılsa da üstte kalır.
                if (moving >= 0)
                  Material(
                    color: theme.colorScheme.secondaryContainer,
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(16, 4, 8, 4),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(
                              l10n.movePageTarget(
                                pageTitle(
                                  l10n,
                                  numbers[pages[moving].id],
                                  moving,
                                ),
                              ),
                              style: TextStyle(
                                color: theme.colorScheme.onSecondaryContainer,
                              ),
                            ),
                          ),
                          TextButton(
                            onPressed: () => setState(() => _movingId = null),
                            child: Text(l10n.cancel),
                          ),
                        ],
                      ),
                    ),
                  ),
                Expanded(
                  child: CustomScrollView(
                    key: PageStorageKey('pages_${widget.bookId}'),
                    slivers: [
                      if (moving < 0)
                        SliverToBoxAdapter(
                          child: Padding(
                            padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                            child: Text(
                              l10n.pagesHint,
                              style: theme.textTheme.bodySmall,
                            ),
                          ),
                        ),
                      SliverPadding(
                        // Son sıra alt menünün altında kalmasın.
                        padding: EdgeInsets.fromLTRB(
                          16,
                          8,
                          16,
                          32 + MediaQuery.paddingOf(context).bottom,
                        ),
                        sliver: SliverGrid.builder(
                          gridDelegate:
                              const SliverGridDelegateWithMaxCrossAxisExtent(
                                maxCrossAxisExtent: 104,
                                mainAxisSpacing: 8,
                                crossAxisSpacing: 8,
                                childAspectRatio: 0.7,
                              ),
                          itemCount: pages.length,
                          itemBuilder: (context, i) {
                            final page = pages[i];
                            return _PageTile(
                              key: ValueKey('page_tile_${page.id}'),
                              page: page,
                              title: pageTitle(l10n, numbers[page.id], i),
                              number: numbers[page.id]?.number,
                              isFirst: i == first,
                              read: readPages.contains(page.id),
                              moving: i == moving,
                              onTap: moving >= 0
                                  ? () => _moveTo(pages, i)
                                  : () => context.push('/page/${page.id}'),
                              onLongPress: moving >= 0
                                  ? null
                                  : () => showPageActions(
                                      context,
                                      ref,
                                      page,
                                      onMove: () =>
                                          setState(() => _movingId = page.id),
                                    ),
                            );
                          },
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            );
          },
        );
  }
}

class _PageTile extends ConsumerWidget {
  const _PageTile({
    super.key,
    required this.page,
    required this.title,
    required this.number,
    required this.isFirst,
    this.read = false,
    required this.moving,
    required this.onTap,
    required this.onLongPress,
  });

  final BookPage page;
  final String title;
  final int? number;
  final bool isFirst;

  /// Gerçekten okundu: numaranın yanında yeşil tik.
  final bool read;
  final bool moving;
  final VoidCallback onTap;
  final VoidCallback? onLongPress;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final text = (page.editedText ?? page.ocrText).trim();
    // Fotoğrafı saklanmayan sayfa: metninin başı küçük bir sayfa gibi.
    final excerpt = Padding(
      padding: const EdgeInsets.fromLTRB(6, 8, 6, 22),
      child: Text(
        text,
        overflow: TextOverflow.fade,
        style: TextStyle(
          fontSize: 6,
          height: 1.3,
          color: scheme.onSurfaceVariant,
        ),
      ),
    );
    Widget corner(Widget child) => Container(
      width: 24,
      height: 24,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: scheme.primary,
        borderRadius: BorderRadius.circular(6),
      ),
      child: child,
    );
    final radius = BorderRadius.circular(6);
    return Semantics(
      button: true,
      label: [
        title,
        if (isFirst) l10n.firstPageBadge,
        if (read) l10n.pageReadBadge,
        if (page.isToc) l10n.tocBadge,
        if (page.ocrStatus == OcrStatus.pending) l10n.ocrPending,
        if (page.ocrStatus == OcrStatus.failed) l10n.ocrFailed,
      ].join(', '),
      excludeSemantics: true,
      onTap: onTap,
      onLongPress: onLongPress,
      child: Container(
        foregroundDecoration: BoxDecoration(
          borderRadius: radius,
          border: Border.all(
            color: moving ? scheme.primary : scheme.outlineVariant,
            width: moving ? 3 : 1,
          ),
        ),
        child: Material(
          color: scheme.surfaceContainerHighest,
          borderRadius: radius,
          clipBehavior: Clip.antiAlias,
          child: Stack(
            fit: StackFit.expand,
            children: [
              if (page.imagePath == null)
                excerpt
              else
                Image.file(
                  File(ref.read(appFilesProvider).resolve(page.imagePath!)),
                  fit: BoxFit.cover,
                  cacheWidth: 320,
                  errorBuilder: (_, _, _) => excerpt,
                ),
              // Fotoğrafın üstünde her temada okunan koyu şerit.
              Align(
                alignment: Alignment.bottomCenter,
                child: Container(
                  width: double.infinity,
                  color: Colors.black54,
                  padding: const EdgeInsets.symmetric(vertical: 1),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      if (read) ...[
                        Icon(
                          Icons.check_circle,
                          key: ValueKey('read_badge_${page.id}'),
                          size: 12,
                          color: const Color(0xFF81C784),
                        ),
                        const SizedBox(width: 3),
                      ],
                      Flexible(
                        child: Text(
                          number == null ? '–' : '$number',
                          textAlign: TextAlign.center,
                          maxLines: 1,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              Positioned(
                top: 4,
                left: 4,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  spacing: 4,
                  children: [
                    if (isFirst)
                      corner(
                        Icon(
                          Icons.looks_one_outlined,
                          key: ValueKey('first_badge_${page.id}'),
                          size: 18,
                          color: scheme.onPrimary,
                        ),
                      ),
                    if (page.isToc)
                      corner(
                        Icon(
                          Icons.list_alt,
                          key: ValueKey('toc_badge_${page.id}'),
                          size: 18,
                          color: scheme.onPrimary,
                        ),
                      ),
                  ],
                ),
              ),
              if (page.ocrStatus == OcrStatus.pending)
                Positioned(
                  top: 4,
                  right: 4,
                  child: corner(
                    SizedBox.square(
                      dimension: 14,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: scheme.onPrimary,
                      ),
                    ),
                  ),
                ),
              if (page.ocrStatus == OcrStatus.failed)
                Positioned(
                  top: 4,
                  right: 4,
                  child: Icon(Icons.error, size: 22, color: scheme.error),
                ),
              Material(
                type: MaterialType.transparency,
                child: InkWell(onTap: onTap, onLongPress: onLongPress),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
