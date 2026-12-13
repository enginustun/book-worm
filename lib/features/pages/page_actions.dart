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

/// Sayfaya uzun basınca açılan işlemler.
Future<void> showPageActions(
  BuildContext context,
  WidgetRef ref,
  BookPage page,
) {
  final l10n = AppLocalizations.of(context);
  return showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    builder: (c) => SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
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
        ],
      ),
    ),
  );
}
