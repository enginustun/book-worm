import 'package:drift/drift.dart' show Value;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/db/database.dart';
import '../../core/providers.dart';
import '../../l10n/app_localizations.dart';
import 'book_info_form.dart';

/// Kitaba uzun basınca açılan menü.
Future<void> showBookActions(BuildContext context, Book book) {
  final l10n = AppLocalizations.of(context);
  return showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    builder: (sheetContext) => SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (book.scanStatus != ScanStatus.none)
            ListTile(
              leading: const Icon(Icons.menu_book_outlined),
              title: Text(
                book.lastReadAt == null
                    ? l10n.startReading
                    : l10n.continueReading,
              ),
              onTap: () {
                Navigator.pop(sheetContext);
                context.push('/read/${book.id}');
              },
            ),
          ListTile(
            leading: const Icon(Icons.edit_outlined),
            title: Text(l10n.editBook),
            onTap: () {
              Navigator.pop(sheetContext);
              showEditBookSheet(context, book);
            },
          ),
          ListTile(
            leading: const Icon(Icons.document_scanner_outlined),
            title: Text(l10n.scanPages),
            onTap: () {
              Navigator.pop(sheetContext);
              context.push('/scan/${book.id}');
            },
          ),
          ListTile(
            leading: Icon(
              Icons.delete_outline,
              color: Theme.of(context).colorScheme.error,
            ),
            title: Text(l10n.deleteBook),
            onTap: () {
              Navigator.pop(sheetContext);
              confirmDeleteBook(context, book);
            },
          ),
        ],
      ),
    ),
  );
}

void showComingSoon(BuildContext context) {
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(content: Text(AppLocalizations.of(context).comingSoon)),
  );
}

Future<void> showEditBookSheet(BuildContext context, Book book) {
  final l10n = AppLocalizations.of(context);
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (sheetContext) => Consumer(
      builder: (context, ref, _) => Padding(
        padding: EdgeInsets.fromLTRB(
          24,
          0,
          24,
          24 + MediaQuery.viewInsetsOf(sheetContext).bottom,
        ),
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                l10n.editBook,
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 16),
              BookInfoForm(
                initial: BookInfo(
                  title: book.title,
                  author: book.author,
                  language: book.language,
                  totalPages: book.totalPages,
                ),
                submitLabel: l10n.save,
                onSubmit: (info) async {
                  await ref
                      .read(databaseProvider)
                      .updateBook(
                        book.id,
                        BooksCompanion(
                          title: Value(info.title),
                          author: Value(info.author),
                          language: Value(info.language),
                          totalPages: Value(info.totalPages),
                        ),
                      );
                  if (sheetContext.mounted) Navigator.pop(sheetContext);
                },
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

Future<void> confirmDeleteBook(BuildContext context, Book book) async {
  final l10n = AppLocalizations.of(context);
  final ok = await showDialog<bool>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      title: Text(l10n.deleteBookTitle),
      content: Text(l10n.deleteBookMessage(book.title)),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(dialogContext, false),
          child: Text(l10n.cancel),
        ),
        FilledButton(
          style: FilledButton.styleFrom(
            backgroundColor: Theme.of(dialogContext).colorScheme.error,
          ),
          onPressed: () => Navigator.pop(dialogContext, true),
          child: Text(l10n.delete),
        ),
      ],
    ),
  );
  if (ok != true || !context.mounted) return;
  final container = ProviderScope.containerOf(context);
  final files = container.read(appFilesProvider);
  await container.read(databaseProvider).deleteBook(book.id);
  await files.deleteIfExists(book.coverPath);
  await files.deleteIfExists(book.backCoverPath);
  await files.deleteIfExists(book.spinePath);
  await files.deleteBookFolder(book.id);
  if (context.mounted && GoRouterState.of(context).uri.path != '/library') {
    context.go('/library');
  }
}
