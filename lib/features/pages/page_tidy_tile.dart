import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/db/database.dart';
import '../../core/providers.dart';
import '../../l10n/app_localizations.dart';

/// Sayfa menüsündeki satır: düzenlenmiş sayfayı çekildiği hâline döndürür,
/// düzenlenmemiş sayfayı kırpıp düzleştirir. Metin ikisinde de değişmez.
/// Fotoğrafı olmayan ya da henüz okunmamış sayfada görünmez.
class PageTidyTile extends ConsumerWidget {
  const PageTidyTile({super.key, required this.page});

  final BookPage page;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (page.imagePath == null || page.ocrStatus != OcrStatus.done) {
      return const SizedBox.shrink();
    }
    final l10n = AppLocalizations.of(context);
    final tidied = page.tidy == TidyState.done;
    return ListTile(
      key: const ValueKey('tidy_page'),
      leading: Icon(tidied ? Icons.undo : Icons.auto_fix_high),
      title: Text(tidied ? l10n.undoTidy : l10n.tidyPage),
      subtitle: Text(tidied ? l10n.undoTidyHelp : l10n.tidyPageHelp),
      onTap: () async {
        final messenger = ScaffoldMessenger.of(context);
        // Menü kapanınca ref kullanılamaz.
        final queue = ref.read(ocrQueueProvider);
        final changes = ref.read(storageChangesProvider.notifier);
        Navigator.pop(context);
        var ok = false;
        try {
          ok = tidied
              ? await queue.untidy(page.id)
              : await queue.tidyExisting(page.id) == TidyState.done;
        } catch (e) {
          debugPrint('Sayfa ${page.id} düzenlenemedi: $e');
        }
        changes.bump();
        if (!ok) {
          messenger.showSnackBar(
            SnackBar(
              content: Text(tidied ? l10n.undoTidyFailed : l10n.tidyPageFailed),
            ),
          );
        }
      },
    );
  }
}
