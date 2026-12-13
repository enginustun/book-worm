import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/db/database.dart';
import '../../core/providers.dart';
import '../../l10n/app_localizations.dart';
import '../../widgets/file_size.dart';
import 'tidy_existing.dart';

/// Var olan sayfaları sıkıştırma işinin durumu.
typedef CompressProgress = ({
  bool running,
  int done,
  int total,
  int compressed,
  int failed,
});

final compressPagesProvider =
    NotifierProvider<CompressPages, CompressProgress?>(CompressPages.new);

/// Okunmuş bütün sayfaların fotoğraflarını sırayla sıkıştırır. Ayarlar
/// ekranından çıkılsa da sürer; yarıda kalırsa yeniden başlatınca
/// sıkıştırılmış sayfalar atlanır.
class CompressPages extends Notifier<CompressProgress?> {
  @override
  CompressProgress? build() => null;

  Future<void> start() async {
    if (state?.running ?? false) return;
    state = (running: true, done: 0, total: 0, compressed: 0, failed: 0);
    var done = 0;
    var compressed = 0;
    var failed = 0;
    var total = 0;
    try {
      final db = ref.read(databaseProvider);
      final compressor = ref.read(pageImageCompressorProvider);
      final paths = [
        for (final book in await db.watchBooks().first)
          for (final page in await db.getPages(book.id))
            if (page.ocrStatus == OcrStatus.done) ?page.imagePath,
      ];
      total = paths.length;
      for (final path in paths) {
        try {
          if (await compressor.compress(path)) compressed++;
        } catch (e) {
          debugPrint('$path sıkıştırılamadı: $e');
          failed++;
        }
        done++;
        state = (
          running: true,
          done: done,
          total: total,
          compressed: compressed,
          failed: failed,
        );
      }
    } finally {
      state = (
        running: false,
        done: done,
        total: total,
        compressed: compressed,
        failed: failed,
      );
      ref.read(storageChangesProvider.notifier).bump();
    }
  }
}

/// Ayarlar > Depolama: kapladığı alan, sıkıştırma ve orijinalleri silme.
class StorageSection extends ConsumerWidget {
  const StorageSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final usage = ref.watch(storageUsageProvider).value;
    final progress = ref.watch(compressPagesProvider);
    final running = progress?.running ?? false;
    final tidying = ref.watch(tidyExistingProvider)?.running ?? false;
    String size(int bytes) => fileSizeLabel(bytes, l10n.localeName);
    final originals = usage?.originals ?? 0;
    return Column(
      children: [
        ListTile(
          key: const ValueKey('storage_books'),
          leading: const Icon(Icons.sd_storage_outlined),
          title: Text(l10n.storageBooks),
          subtitle: usage == null
              ? null
              : Text(
                  [
                    size(usage.total),
                    if (originals > 0) l10n.storageOriginals(size(originals)),
                  ].join(' · '),
                ),
        ),
        TidyExistingTile(enabled: !running),
        ListTile(
          key: const ValueKey('compress_pages'),
          enabled: !running && !tidying,
          leading: const Icon(Icons.compress),
          title: Text(l10n.compressPages),
          subtitle: progress == null
              ? Text(l10n.compressPagesHelp)
              : running
              ? Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      l10n.compressPagesProgress(progress.done, progress.total),
                    ),
                    const SizedBox(height: 4),
                    LinearProgressIndicator(
                      value: progress.total == 0
                          ? null
                          : progress.done / progress.total,
                    ),
                  ],
                )
              : Text(
                  [
                    l10n.compressPagesDone(progress.compressed),
                    if (progress.failed > 0)
                      l10n.compressPagesFailed(progress.failed),
                  ].join('\n'),
                ),
          onTap: ref.read(compressPagesProvider.notifier).start,
        ),
        if (originals > 0)
          ListTile(
            key: const ValueKey('delete_originals'),
            enabled: !running && !tidying,
            leading: const Icon(Icons.delete_outline),
            title: Text(l10n.deleteOriginals),
            subtitle: Text(l10n.deleteOriginalsHelp(size(originals))),
            onTap: () => _deleteOriginals(context, ref, size(originals)),
          ),
      ],
    );
  }

  Future<void> _deleteOriginals(
    BuildContext context,
    WidgetRef ref,
    String size,
  ) async {
    final l10n = AppLocalizations.of(context);
    final ok = await showDialog<bool>(
      context: context,
      builder: (dialog) => AlertDialog(
        title: Text(l10n.deleteOriginalsTitle),
        content: Text(l10n.deleteOriginalsWarning(size)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialog, false),
            child: Text(l10n.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialog, true),
            child: Text(l10n.delete),
          ),
        ],
      ),
    );
    if (ok != true || !context.mounted) return;
    await ref.read(appFilesProvider).deleteOriginals();
    ref.read(storageChangesProvider.notifier).bump();
  }
}
