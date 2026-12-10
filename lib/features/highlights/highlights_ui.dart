import 'package:drift/drift.dart' show Value;
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/db/database.dart';
import '../../core/providers.dart';
import '../../l10n/app_localizations.dart';
import '../../widgets/empty_state.dart';
import '../pages/page_title.dart';
import '../reader/reader_sheets.dart';

/// Vurgu renkleri: sarı, yeşil, mavi, pembe.
const highlightColors = [
  Color(0xFFFFD54F),
  Color(0xFF81C784),
  Color(0xFF64B5F6),
  Color(0xFFF06292),
];

Color highlightColor(int index) =>
    highlightColors[index.clamp(0, highlightColors.length - 1)];

/// Metin üzerindeki vurgu arka planı; koyu temada daha saydam.
Color highlightBackground(int index, {required bool dark}) =>
    highlightColor(index).withAlpha(dark ? 110 : 150);

/// Renk seçimi için yuvarlak düğme.
class ColorDot extends StatelessWidget {
  const ColorDot({
    super.key,
    required this.color,
    required this.onTap,
    this.selected = false,
    this.size = 26,
  });

  final Color color;
  final VoidCallback onTap;
  final bool selected;
  final double size;

  @override
  Widget build(BuildContext context) => InkResponse(
    onTap: onTap,
    radius: size * 0.8,
    child: Padding(
      padding: const EdgeInsets.all(6),
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          color: color,
          shape: BoxShape.circle,
          border: Border.all(
            color: selected
                ? Theme.of(context).colorScheme.onSurface
                : Colors.black26,
            width: selected ? 2.5 : 1,
          ),
        ),
        child: selected ? const Icon(Icons.check, size: 16) : null,
      ),
    ),
  );
}

/// Vurguya dokununca açılan işlemler: renk, not, kopyala, sil.
Future<void> showHighlightActions(
  BuildContext context,
  int highlightId, {
  String? lookUpWord,
  VoidCallback? onLookUp,
}) => showModalBottomSheet<void>(
  context: context,
  showDragHandle: true,
  isScrollControlled: true,
  builder: (context) => Consumer(
    builder: (context, ref, _) {
      final l10n = AppLocalizations.of(context);
      final db = ref.read(databaseProvider);
      final h = ref.watch(highlightByIdProvider(highlightId)).value;
      if (h == null) return const SizedBox(height: 120);
      return SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Container(
                padding: const EdgeInsets.only(left: 12),
                decoration: BoxDecoration(
                  border: Border(
                    left: BorderSide(color: highlightColor(h.color), width: 4),
                  ),
                ),
                child: Text(
                  h.content,
                  maxLines: 6,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.bodyLarge,
                ),
              ),
              const SizedBox(height: 12),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  for (var i = 0; i < highlightColors.length; i++)
                    ColorDot(
                      color: highlightColors[i],
                      selected: h.color == i,
                      onTap: () => db.updateHighlight(
                        h.id,
                        HighlightsCompanion(color: Value(i)),
                      ),
                    ),
                ],
              ),
              if (lookUpWord != null && onLookUp != null)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.translate),
                  title: Text(l10n.lookUpWord(lookUpWord)),
                  onTap: () {
                    Navigator.pop(context);
                    onLookUp();
                  },
                ),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.edit_note),
                title: Text(h.note == null ? l10n.addNote : l10n.editNote),
                subtitle: h.note == null ? null : Text(h.note!),
                onTap: () async {
                  final note = await askNote(context, h.note);
                  if (note == null) return;
                  await db.updateHighlight(
                    h.id,
                    HighlightsCompanion(
                      note: Value(note.trim().isEmpty ? null : note.trim()),
                    ),
                  );
                },
              ),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.copy),
                title: Text(l10n.copyText),
                onTap: () {
                  Clipboard.setData(ClipboardData(text: h.content));
                  Navigator.pop(context);
                  ScaffoldMessenger.of(context)
                      .showSnackBar(SnackBar(content: Text(l10n.copied)));
                },
              ),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: Icon(
                  Icons.delete_outline,
                  color: Theme.of(context).colorScheme.error,
                ),
                title: Text(l10n.removeHighlight),
                onTap: () {
                  Navigator.pop(context);
                  db.deleteHighlight(h.id);
                },
              ),
            ],
          ),
        ),
      );
    },
  ),
);

/// Kitabın vurguları, kitaptaki sıraya göre. Dokununca
/// [onOpen] ile ilgili sayfaya gidilir.
class HighlightsList extends ConsumerStatefulWidget {
  const HighlightsList({
    super.key,
    required this.bookId,
    required this.onOpen,
    this.shrinkWrap = false,
  });

  final int bookId;
  final ValueChanged<int> onOpen;
  final bool shrinkWrap;

  @override
  ConsumerState<HighlightsList> createState() => _HighlightsListState();
}

class _HighlightsListState extends ConsumerState<HighlightsList> {
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final db = ref.read(databaseProvider);
    final all = ref.watch(highlightsProvider(widget.bookId)).value ?? const [];
    final pages = ref.watch(pagesProvider(widget.bookId)).value ?? const [];
    final numbers = ref.watch(pageNumbersProvider(widget.bookId));
    final indexById = {for (var i = 0; i < pages.length; i++) pages[i].id: i};
    if (all.isEmpty) {
      return EmptyState(
        icon: Icons.border_color_outlined,
        title: l10n.highlightsEmptyTitle,
        message: l10n.highlightsEmptyMessage,
      );
    }
    final items = all.toList()
      ..sort((a, b) {
        final byPage = (indexById[a.pageId] ?? 0).compareTo(
          indexById[b.pageId] ?? 0,
        );
        return byPage != 0 ? byPage : a.start.compareTo(b.start);
      });
    final theme = Theme.of(context);
    return ListView(
      shrinkWrap: widget.shrinkWrap,
      padding: const EdgeInsets.only(bottom: 24),
      children: [
        for (final h in items)
          Dismissible(
            key: ValueKey(h.id),
            direction: DismissDirection.endToStart,
            onDismissed: (_) => db.deleteHighlight(h.id),
            background: Container(
              color: theme.colorScheme.error,
              alignment: Alignment.centerRight,
              padding: const EdgeInsets.only(right: 24),
              child: const Icon(Icons.delete, color: Colors.white),
            ),
            child: InkWell(
              onTap: () => widget.onOpen(h.pageId),
              onLongPress: () => showHighlightActions(context, h.id),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
                child: IntrinsicHeight(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Container(
                        width: 4,
                        decoration: BoxDecoration(
                          color: highlightColor(h.color),
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              h.content,
                              maxLines: 5,
                              overflow: TextOverflow.ellipsis,
                              style: theme.textTheme.bodyLarge,
                            ),
                            if (h.note != null) ...[
                              const SizedBox(height: 4),
                              Row(
                                children: [
                                  Icon(
                                    Icons.sticky_note_2_outlined,
                                    size: 16,
                                    color: theme.colorScheme.primary,
                                  ),
                                  const SizedBox(width: 4),
                                  Expanded(
                                    child: Text(
                                      h.note!,
                                      style: theme.textTheme.bodyMedium,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                            const SizedBox(height: 4),
                            Row(
                              children: [
                                Text(
                                  pageTitle(
                                    l10n,
                                    numbers[h.pageId],
                                    indexById[h.pageId] ?? 0,
                                  ),
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    color: theme.colorScheme.outline,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        tooltip: l10n.highlightOptions,
                        icon: const Icon(Icons.more_vert),
                        onPressed: () => showHighlightActions(context, h.id),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

/// Okuma ekranındaki "Vurgular" sayfası.
Future<void> showHighlightsSheet(
  BuildContext context,
  int bookId,
  ValueChanged<int> onOpenPage,
) => showModalBottomSheet<void>(
  context: context,
  isScrollControlled: true,
  showDragHandle: true,
  builder: (context) => SizedBox(
    height: MediaQuery.sizeOf(context).height * 0.7,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Text(
            AppLocalizations.of(context).tabHighlights,
            style: Theme.of(context).textTheme.titleLarge,
          ),
        ),
        Expanded(
          child: HighlightsList(
            bookId: bookId,
            onOpen: (pageId) {
              Navigator.pop(context);
              onOpenPage(pageId);
            },
          ),
        ),
      ],
    ),
  ),
);
