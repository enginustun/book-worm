import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/db/database.dart';
import '../../core/files/app_files.dart';
import '../../core/providers.dart';
import '../../l10n/app_localizations.dart';

/// Var olan sayfaları düzenleme (ya da geri alma) işinin durumu.
/// [changed]: düzenlenen ya da geri dönen, [left]: olduğu gibi bırakılan
/// (az yazı, resim; geri alırken orijinali silinmiş), [failed]: hata çıkan.
typedef TidyProgress = ({
  bool running,
  bool undo,
  int done,
  int total,
  int changed,
  int left,
  int failed,
});

final tidyExistingProvider = NotifierProvider<TidyExisting, TidyProgress?>(
  TidyExisting.new,
);

/// Sayfa düzenleme özelliğinden önce taranmış sayfaları kırpıp düzleştirir.
/// Ayarlar ekranından çıkılsa da sürer; yarıda kalırsa yeniden başlatınca
/// biten sayfalar atlanır.
class TidyExisting extends Notifier<TidyProgress?> {
  bool _stop = false;

  @override
  TidyProgress? build() => null;

  /// Düzenlenebilecek sayfa mı. Uygun olmadığı anlaşılan ve tek tek geri
  /// alınan sayfalara yeniden girilmez. Eski sürümle düzenlenmiş sayfa
  /// yenilenir.
  static bool isCandidate(BookPage page) =>
      page.imagePath != null &&
      page.ocrStatus == OcrStatus.done &&
      (page.tidy == null || page.tidy == TidyState.waiting || isOutdated(page));

  static bool isOutdated(BookPage page) =>
      isTidied(page) && AppFiles.isOutdatedTidy(page.imagePath!);

  static bool isTidied(BookPage page) =>
      page.imagePath != null && page.tidy == TidyState.done;

  Future<void> start(List<int> bookIds) => _run(
    bookIds,
    undo: false,
    where: isCandidate,
    work: (id) => ref.read(ocrQueueProvider).tidyExisting(id),
  );

  /// Kitabın bütün sayfalarını çekildikleri hâle döndürür.
  Future<void> undo(int bookId) => _run(
    [bookId],
    undo: true,
    where: isTidied,
    // Kitap istenirse sonra yeniden düzenlenebilsin diye durum boşalır.
    work: (id) async => await ref.read(ocrQueueProvider).untidy(id, state: null)
        ? TidyState.done
        : TidyState.skipped,
  );

  void stop() => _stop = true;

  Future<void> _run(
    List<int> bookIds, {
    required bool undo,
    required bool Function(BookPage) where,
    required Future<TidyState?> Function(int pageId) work,
  }) async {
    if (state?.running ?? false) return;
    _stop = false;
    var done = 0, total = 0, changed = 0, left = 0, failed = 0;
    void report({bool running = true}) => state = (
      running: running,
      undo: undo,
      done: done,
      total: total,
      changed: changed,
      left: left,
      failed: failed,
    );
    report();
    try {
      final db = ref.read(databaseProvider);
      final books = [
        for (final id in bookIds)
          [
            for (final p in await db.getPages(id))
              if (where(p)) p.id,
          ],
      ];
      total = books.fold(0, (sum, pages) => sum + pages.length);
      report();
      for (final pages in books) {
        // Baştaki az yazılı sayfalar kitabın tuvalini bekler; tuval sonraki
        // dolu sayfadan çıkınca ikinci turda düzenlenir.
        var queue = pages;
        var first = true;
        while (queue.isNotEmpty && !_stop) {
          final waiting = <int>[];
          var progressed = false;
          for (final id in queue) {
            if (_stop) break;
            try {
              switch (await work(id)) {
                case TidyState.done:
                  changed++;
                  progressed = true;
                case TidyState.waiting:
                  waiting.add(id);
                  continue;
                case _:
                  left++;
              }
            } catch (e) {
              debugPrint('Sayfa $id düzenlenemedi: $e');
              failed++;
            }
            done++;
            report();
          }
          if (!first || !progressed) {
            left += waiting.length;
            done += waiting.length;
            break;
          }
          first = false;
          queue = waiting;
        }
        if (_stop) break;
      }
    } finally {
      report(running: false);
      ref.read(storageChangesProvider.notifier).bump();
    }
  }
}

/// Ayarlar > Depolama'daki satır: kitap seçtirir, ilerlemeyi gösterir.
class TidyExistingTile extends ConsumerWidget {
  const TidyExistingTile({super.key, required this.enabled});

  /// Başka bir depolama işi sürerken kapalı.
  final bool enabled;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final progress = ref.watch(tidyExistingProvider);
    final running = progress?.running ?? false;
    return ListTile(
      key: const ValueKey('tidy_existing'),
      enabled: enabled || running,
      leading: const Icon(Icons.auto_fix_high),
      title: Text(
        running && progress!.undo ? l10n.undoTidy : l10n.tidyExisting,
      ),
      subtitle: progress == null
          ? Text(l10n.tidyExistingHelp)
          : running
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(l10n.compressPagesProgress(progress.done, progress.total)),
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
                progress.undo
                    ? l10n.undoTidyDone(progress.changed)
                    : l10n.tidyExistingDone(progress.changed),
                if (progress.left > 0)
                  progress.undo
                      ? l10n.undoTidyLeft(progress.left)
                      : l10n.tidyExistingLeft(progress.left),
                if (progress.failed > 0)
                  l10n.tidyExistingFailed(progress.failed),
              ].join('\n'),
            ),
      trailing: running
          ? IconButton(
              key: const ValueKey('tidy_stop'),
              tooltip: l10n.tidyStop,
              icon: const Icon(Icons.stop_circle_outlined),
              onPressed: ref.read(tidyExistingProvider.notifier).stop,
            )
          : null,
      onTap: running
          ? null
          : () => showModalBottomSheet<void>(
              context: context,
              showDragHandle: true,
              isScrollControlled: true,
              builder: (_) => const _BookPicker(),
            ),
    );
  }
}

class _BookPicker extends ConsumerWidget {
  const _BookPicker();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final work = ref.read(tidyExistingProvider.notifier);
    final rows = [
      for (final book in ref.watch(booksProvider).value ?? const <Book>[])
        if (ref.watch(pagesProvider(book.id)).value case final pages?
            when pages.any((p) => p.imagePath != null))
          (
            book: book,
            total: pages.where((p) => p.imagePath != null).length,
            tidied: pages
                .where(
                  (p) =>
                      TidyExisting.isTidied(p) && !TidyExisting.isOutdated(p),
                )
                .length,
            undoable: pages.any(TidyExisting.isTidied),
            waiting: pages.where(TidyExisting.isCandidate).length,
          ),
    ];
    final open = [
      for (final r in rows)
        if (r.waiting > 0) r.book.id,
    ];
    void start(List<int> ids) {
      Navigator.pop(context);
      work.start(ids);
    }

    return SafeArea(
      child: ListView(
        shrinkWrap: true,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
            child: Text(
              l10n.tidyExistingIntro,
              style: Theme.of(context).textTheme.bodyMedium,
            ),
          ),
          if (open.length > 1)
            ListTile(
              key: const ValueKey('tidy_all_books'),
              leading: const Icon(Icons.library_books_outlined),
              title: Text(l10n.tidyAllBooks),
              onTap: () => start(open),
            ),
          for (final r in rows)
            ListTile(
              key: ValueKey('tidy_book_${r.book.id}'),
              leading: const Icon(Icons.auto_fix_high),
              title: Text(r.book.title),
              subtitle: Text(l10n.tidyBookStatus(r.tidied, r.total)),
              onTap: r.waiting == 0 ? null : () => start([r.book.id]),
              trailing: !r.undoable
                  ? null
                  : IconButton(
                      key: ValueKey('untidy_book_${r.book.id}'),
                      tooltip: l10n.undoTidy,
                      icon: const Icon(Icons.undo),
                      onPressed: () {
                        Navigator.pop(context);
                        work.undo(r.book.id);
                      },
                    ),
            ),
        ],
      ),
    );
  }
}
