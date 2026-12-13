import 'package:drift/drift.dart' show Value;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/db/database.dart';
import '../../core/providers.dart';
import '../../l10n/app_localizations.dart';
import '../scanner/page_camera.dart';
import 'page_tidy_tile.dart';

/// Sayfayı kitabın 1. sayfası yapar; numarası okunamayan sonraki sayfalar
/// buradan devam eder.
Future<void> markFirstPage(WidgetRef ref, BookPage page) => ref
    .read(databaseProvider)
    .updatePage(
      page.id,
      const PagesCompanion(printedPageNo: Value(1), pageNoManual: Value(true)),
    );

Future<void> toggleToc(WidgetRef ref, BookPage page) => ref
    .read(databaseProvider)
    .updatePage(page.id, PagesCompanion(isToc: Value(!page.isToc)));

/// Yanlış çekilen sayfanın fotoğrafını yeniden çeker. Sıradaki yeri ve
/// elle girilen numarası korunur; metin yeni fotoğraftan yeniden okunur.
Future<void> retakePage(
  BuildContext context,
  WidgetRef ref,
  BookPage page,
) async {
  final l10n = AppLocalizations.of(context);
  final path = await Navigator.of(context, rootNavigator: true).push<String>(
    MaterialPageRoute(
      fullscreenDialog: true,
      builder: (_) => CaptureImageScreen(title: l10n.retakePage),
    ),
  );
  if (path == null) return;
  final files = ref.read(appFilesProvider);
  final saved = await files.savePageImage(path, bookId: page.bookId);
  await ref
      .read(databaseProvider)
      .updatePage(
        page.id,
        PagesCompanion(
          imagePath: Value(saved),
          ocrText: const Value(''),
          ocrLines: const Value(null),
          editedText: const Value(null),
          printedPageNo: page.pageNoManual
              ? const Value.absent()
              : const Value(null),
          ocrStatus: const Value(OcrStatus.pending),
        ),
      );
  await files.deleteIfExists(page.imagePath);
  await ref.read(ocrQueueProvider).kick();
}

/// Sorup siler; taranan sayfa geri gelmez.
Future<void> confirmDeletePage(
  BuildContext context,
  WidgetRef ref,
  BookPage page,
) async {
  final l10n = AppLocalizations.of(context);
  final db = ref.read(databaseProvider);
  final files = ref.read(appFilesProvider);
  final ok = await showDialog<bool>(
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
  );
  if (ok != true) return;
  await db.deletePage(page.id);
  await files.deleteIfExists(page.imagePath);
}

/// Sayfaya uzun basınca açılan işlemler. [onMove]: "Yerini değiştir".
Future<void> showPageActions(
  BuildContext context,
  WidgetRef ref,
  BookPage page, {
  required VoidCallback onMove,
}) {
  final l10n = AppLocalizations.of(context);
  return showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    isScrollControlled: true,
    builder: (c) => SafeArea(
      child: ListView(
        shrinkWrap: true,
        children: [
          ListTile(
            leading: const Icon(Icons.photo_camera_outlined),
            title: Text(l10n.retakePage),
            subtitle: Text(l10n.retakePageHelp),
            onTap: () {
              Navigator.pop(c);
              retakePage(context, ref, page);
            },
          ),
          PageTidyTile(page: page),
          ListTile(
            leading: const Icon(Icons.looks_one_outlined),
            title: Text(l10n.markFirstPage),
            subtitle: Text(l10n.markFirstPageHelp),
            onTap: () {
              Navigator.pop(c);
              markFirstPage(ref, page);
            },
          ),
          if (ref
                  .read(readPagesProvider(page.bookId))
                  .value
                  ?.contains(page.id) ??
              false)
            ListTile(
              key: const ValueKey('mark_page_unread'),
              leading: const Icon(Icons.remove_done),
              title: Text(l10n.markPageUnread),
              subtitle: Text(l10n.markPageUnreadHelp),
              onTap: () {
                Navigator.pop(c);
                ref.read(databaseProvider).markPageUnread(page.id);
              },
            ),
          CheckboxListTile(
            secondary: const Icon(Icons.list_alt),
            title: Text(l10n.markToc),
            subtitle: Text(l10n.markTocHelp),
            value: page.isToc,
            onChanged: (_) {
              Navigator.pop(c);
              toggleToc(ref, page);
            },
          ),
          ListTile(
            key: const ValueKey('move_page'),
            leading: const Icon(Icons.swap_horiz),
            title: Text(l10n.movePage),
            subtitle: Text(l10n.movePageHelp),
            onTap: () {
              Navigator.pop(c);
              onMove();
            },
          ),
          ListTile(
            key: const ValueKey('delete_page'),
            leading: Icon(
              Icons.delete_outline,
              color: Theme.of(c).colorScheme.error,
            ),
            title: Text(l10n.delete),
            onTap: () {
              Navigator.pop(c);
              confirmDeletePage(context, ref, page);
            },
          ),
        ],
      ),
    ),
  );
}
