import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/db/database.dart';
import '../../core/providers.dart';
import '../../core/settings/app_settings.dart';
import '../../l10n/app_localizations.dart';
import '../pages/page_title.dart';

/// Yer imini ekler ya da kaldırır. Eklerken not eklemek için kısa bir
/// bildirim gösterir.
Future<void> toggleBookmark(
  BuildContext context,
  WidgetRef ref,
  int bookId,
  int pageId,
  Bookmark? existing,
) async {
  final l10n = AppLocalizations.of(context);
  final db = ref.read(databaseProvider);
  final messenger = ScaffoldMessenger.of(context);
  messenger.hideCurrentSnackBar();
  if (existing != null) {
    await db.deleteBookmark(existing.id);
    messenger.showSnackBar(SnackBar(content: Text(l10n.bookmarkRemoved)));
    return;
  }
  final id = await db.addBookmark(bookId, pageId);
  if (!context.mounted) return;
  messenger.showSnackBar(
    SnackBar(
      content: Text(l10n.bookmarkAdded),
      action: SnackBarAction(
        label: l10n.addNote,
        onPressed: () => editBookmarkNote(context, db, id, null),
      ),
    ),
  );
}

Future<void> editBookmarkNote(
  BuildContext context,
  AppDatabase db,
  int id,
  String? current,
) async {
  final note = await showDialog<String>(
    context: context,
    builder: (_) => _NoteDialog(initial: current),
  );
  if (note != null) await db.setBookmarkNote(id, note);
}

class _NoteDialog extends StatefulWidget {
  const _NoteDialog({this.initial});

  final String? initial;

  @override
  State<_NoteDialog> createState() => _NoteDialogState();
}

class _NoteDialogState extends State<_NoteDialog> {
  late final _controller = TextEditingController(text: widget.initial ?? '');

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return AlertDialog(
      title: Text(l10n.bookmarkNote),
      content: TextField(
        controller: _controller,
        autofocus: true,
        maxLines: 3,
        minLines: 1,
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(l10n.cancel),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(context, _controller.text),
          child: Text(l10n.save),
        ),
      ],
    );
  }
}

/// İçindekiler: işaretli içindekiler sayfasından çıkarılan bölümler.
Future<void> showContentsSheet(
  BuildContext context,
  int bookId,
  ValueChanged<int> goTo,
) => showModalBottomSheet<void>(
  context: context,
  isScrollControlled: true,
  showDragHandle: true,
  builder: (context) => Consumer(
    builder: (context, ref, _) {
      final l10n = AppLocalizations.of(context);
      final entries = ref.watch(tocProvider(bookId));
      final pages = ref.watch(pagesProvider(bookId)).value ?? const [];
      final numbers = ref.watch(pageNumbersProvider(bookId));
      final indexByNumber = {
        for (var i = 0; i < pages.length; i++)
          if (numbers[pages[i].id] != null) numbers[pages[i].id]!.number: i,
      };
      return _SheetFrame(
        title: l10n.tabContents,
        child: entries.isEmpty
            ? Padding(
                padding: const EdgeInsets.all(24),
                child: Text(l10n.contentsEmptyMessage),
              )
            : ListView(
                shrinkWrap: true,
                children: [
                  for (final e in entries)
                    ListTile(
                      enabled: indexByNumber[e.page] != null,
                      title: Text(e.title),
                      subtitle: indexByNumber[e.page] == null
                          ? Text(l10n.notScanned)
                          : null,
                      trailing: Text('${e.page}'),
                      onTap: () {
                        Navigator.pop(context);
                        goTo(indexByNumber[e.page]!);
                      },
                    ),
                ],
              ),
      );
    },
  ),
);

Future<void> showBookmarksSheet(
  BuildContext context,
  int bookId,
  ValueChanged<int> goTo,
) => showModalBottomSheet<void>(
  context: context,
  isScrollControlled: true,
  showDragHandle: true,
  builder: (context) => Consumer(
    builder: (context, ref, _) {
      final l10n = AppLocalizations.of(context);
      final db = ref.read(databaseProvider);
      final marks = ref.watch(bookmarksProvider(bookId)).value ?? const [];
      final pages = ref.watch(pagesProvider(bookId)).value ?? const [];
      final numbers = ref.watch(pageNumbersProvider(bookId));
      final indexById = {for (var i = 0; i < pages.length; i++) pages[i].id: i};
      final sorted = [...marks]
        ..sort(
          (a, b) =>
              (indexById[a.pageId] ?? 0).compareTo(indexById[b.pageId] ?? 0),
        );
      return _SheetFrame(
        title: l10n.bookmarks,
        child: sorted.isEmpty
            ? Padding(
                padding: const EdgeInsets.all(24),
                child: Text(l10n.bookmarksEmpty),
              )
            : ListView(
                shrinkWrap: true,
                children: [
                  for (final m in sorted)
                    Dismissible(
                      key: ValueKey(m.id),
                      direction: DismissDirection.endToStart,
                      onDismissed: (_) => db.deleteBookmark(m.id),
                      background: Container(
                        color: Theme.of(context).colorScheme.error,
                        alignment: Alignment.centerRight,
                        padding: const EdgeInsets.only(right: 24),
                        child: const Icon(Icons.delete, color: Colors.white),
                      ),
                      child: ListTile(
                        leading: const Icon(Icons.bookmark),
                        title: Text(
                          pageTitle(
                            l10n,
                            numbers[m.pageId],
                            indexById[m.pageId] ?? 0,
                          ),
                        ),
                        subtitle: m.note == null ? null : Text(m.note!),
                        trailing: IconButton(
                          tooltip: m.note == null
                              ? l10n.addNote
                              : l10n.editNote,
                          icon: const Icon(Icons.edit_note),
                          onPressed: () =>
                              editBookmarkNote(context, db, m.id, m.note),
                        ),
                        onTap: () {
                          final i = indexById[m.pageId];
                          if (i == null) return;
                          Navigator.pop(context);
                          goTo(i);
                        },
                      ),
                    ),
                ],
              ),
      );
    },
  ),
);

/// Görünüm: okuma modu, tema, yazı tipi, boyut ve satır aralığı.
Future<void> showAppearanceSheet(BuildContext context) =>
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (context) => Consumer(
        builder: (context, ref, _) {
          final l10n = AppLocalizations.of(context);
          final s = ref.watch(settingsProvider);
          final c = ref.read(settingsProvider.notifier);
          Widget label(String text) => Padding(
            padding: const EdgeInsets.only(top: 12, bottom: 6),
            child: Text(text, style: Theme.of(context).textTheme.labelLarge),
          );
          return SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  label(l10n.readingMode),
                  SegmentedButton<ReaderMode>(
                    segments: [
                      ButtonSegment(
                        value: ReaderMode.scroll,
                        icon: const Icon(Icons.swap_vert),
                        label: Text(l10n.readerModeScroll),
                      ),
                      ButtonSegment(
                        value: ReaderMode.paged,
                        icon: const Icon(Icons.swap_horiz),
                        label: Text(l10n.readerModePaged),
                      ),
                    ],
                    selected: {s.readerMode},
                    onSelectionChanged: (v) => c.setReaderMode(v.first),
                  ),
                  label(l10n.appearance),
                  SegmentedButton<ReaderTheme>(
                    segments: [
                      ButtonSegment(
                        value: ReaderTheme.light,
                        label: Text(l10n.themeLight),
                      ),
                      ButtonSegment(
                        value: ReaderTheme.sepia,
                        label: Text(l10n.themeSepia),
                      ),
                      ButtonSegment(
                        value: ReaderTheme.dark,
                        label: Text(l10n.themeDark),
                      ),
                    ],
                    selected: {s.readerTheme},
                    onSelectionChanged: (v) => c.setReaderTheme(v.first),
                  ),
                  label(l10n.font),
                  Wrap(
                    spacing: 8,
                    children: [
                      for (final f in ReaderFont.values)
                        ChoiceChip(
                          label: Text(
                            f == ReaderFont.system
                                ? l10n.fontSystem
                                : f.family!,
                            style: TextStyle(fontFamily: f.family),
                          ),
                          selected: s.readerFont == f,
                          onSelected: (_) => c.setReaderFont(f),
                        ),
                    ],
                  ),
                  label(l10n.fontSize),
                  Row(
                    children: [
                      const Icon(Icons.text_decrease, size: 18),
                      Expanded(
                        child: Slider(
                          value: s.readerFontSize,
                          min: 14,
                          max: 30,
                          divisions: 16,
                          label: s.readerFontSize.round().toString(),
                          onChanged: c.setReaderFontSize,
                        ),
                      ),
                      const Icon(Icons.text_increase, size: 22),
                    ],
                  ),
                  label(l10n.lineSpacing),
                  Slider(
                    value: s.readerLineHeight,
                    min: 1.2,
                    max: 2.0,
                    divisions: 8,
                    label: s.readerLineHeight.toStringAsFixed(1),
                    onChanged: c.setReaderLineHeight,
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );

class _SheetFrame extends StatelessWidget {
  const _SheetFrame({required this.title, required this.child});

  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) => ConstrainedBox(
    constraints: BoxConstraints(
      maxHeight: MediaQuery.sizeOf(context).height * 0.75,
    ),
    child: SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
            child: Text(title, style: Theme.of(context).textTheme.titleLarge),
          ),
          Flexible(child: child),
        ],
      ),
    ),
  );
}
