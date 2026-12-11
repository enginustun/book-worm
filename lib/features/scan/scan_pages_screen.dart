import 'dart:async';
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/db/database.dart';
import '../../core/providers.dart';
import '../../core/settings/app_settings.dart';
import '../../l10n/app_localizations.dart';
import '../scanner/page_camera.dart';

/// Toplu sayfa tarama. Her sayfa çekildiği anda kaydedilir, metni arka
/// planda okunur. "Tamamlandı" yalnızca oturumu kapatır.
class ScanPagesScreen extends ConsumerStatefulWidget {
  const ScanPagesScreen({super.key, required this.bookId});

  final int bookId;

  @override
  ConsumerState<ScanPagesScreen> createState() => _ScanPagesScreenState();
}

class _ScanPagesScreenState extends ConsumerState<ScanPagesScreen>
    with SingleTickerProviderStateMixin {
  /// Bu oturumdaki çekimler; her çekim bir (tek) ya da iki (açık kitap)
  /// sayfadır. Geri al son çekimi siler.
  final _captures = <List<BookPage>>[];

  List<BookPage> get _sessionPages => [for (final c in _captures) ...c];
  late final _flash = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 250),
  );

  @override
  void dispose() {
    _flash.dispose();
    super.dispose();
  }

  Future<void> _onCaptured(List<String> tempPaths) async {
    _flash.forward(from: 0);
    final db = ref.read(databaseProvider);
    final files = ref.read(appFilesProvider);
    final added = <BookPage>[];
    for (final temp in tempPaths) {
      final relative = await files.savePageImage(temp, bookId: widget.bookId);
      final page = await db.getPage(await db.addPage(widget.bookId, relative));
      if (page != null) added.add(page);
    }
    unawaited(ref.read(ocrQueueProvider).kick());
    if (!mounted || added.isEmpty) return;
    setState(() => _captures.add(added));
  }

  Future<void> _undoLast() async {
    if (_captures.isEmpty) return;
    final l10n = AppLocalizations.of(context);
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text(l10n.undoLastPageTitle),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c, false),
            child: Text(l10n.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(c, true),
            child: Text(l10n.undo),
          ),
        ],
      ),
    );
    if (ok != true) return;
    final pages = _captures.removeLast();
    setState(() {});
    for (final page in pages) {
      await ref.read(databaseProvider).deletePage(page.id);
      await ref.read(appFilesProvider).deleteIfExists(page.imagePath);
    }
  }

  Future<void> _finish() async {
    final l10n = AppLocalizations.of(context);
    if (_sessionPages.isNotEmpty) {
      final ids = _sessionPages.map((p) => p.id).toSet();
      final pages = (await ref.read(databaseProvider).getPages(widget.bookId))
          .where((p) => ids.contains(p.id));
      final failed = pages.where((p) => p.ocrStatus == OcrStatus.failed).length;
      final pending = pages
          .where((p) => p.ocrStatus == OcrStatus.pending)
          .length;
      if (!mounted) return;
      await showDialog<void>(
        context: context,
        builder: (c) => AlertDialog(
          title: Text(l10n.scanSummaryTitle(_sessionPages.length)),
          content: Text(
            [
              if (pending > 0) l10n.scanSummaryPending(pending),
              if (failed > 0) l10n.scanSummaryFailed(failed),
              if (pending == 0 && failed == 0) l10n.scanSummaryAllRead,
            ].join('\n'),
          ),
          actions: [
            FilledButton(
              onPressed: () => Navigator.pop(c),
              child: Text(l10n.ok),
            ),
          ],
        ),
      );
    }
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final total = ref.watch(pageCountsProvider).value?[widget.bookId] ?? 0;
    final last = _captures.isEmpty ? null : _captures.last.first;
    final spread = ref.watch(settingsProvider.select((s) => s.spreadScan));
    final autoScan = ref.watch(settingsProvider.select((s) => s.autoScan));
    final files = ref.read(appFilesProvider);

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _finish();
      },
      child: Scaffold(
        backgroundColor: Colors.black,
        appBar: AppBar(
          backgroundColor: Colors.black,
          foregroundColor: Colors.white,
          automaticallyImplyLeading: false,
          title: Text(l10n.scanCounter(_sessionPages.length, total)),
          actions: [
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: FilledButton(onPressed: _finish, child: Text(l10n.done)),
            ),
          ],
          bottom: PreferredSize(
            preferredSize: const Size.fromHeight(48),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(12, 0, 4, 8),
              child: Row(
                children: [
                  Expanded(
                    child: SegmentedButton<bool>(
                      showSelectedIcon: false,
                      style: SegmentedButton.styleFrom(
                        foregroundColor: Colors.white,
                        selectedForegroundColor: Colors.black,
                        selectedBackgroundColor: Colors.white,
                      ),
                      segments: [
                        ButtonSegment(
                          value: false,
                          icon: const Icon(Icons.description_outlined),
                          label: Text(l10n.singlePage),
                        ),
                        ButtonSegment(
                          value: true,
                          icon: const Icon(Icons.menu_book_outlined),
                          label: Text(l10n.twoPages),
                        ),
                      ],
                      selected: {spread},
                      onSelectionChanged: (v) => ref
                          .read(settingsProvider.notifier)
                          .setSpreadScan(v.first),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    l10n.autoCapture,
                    style: const TextStyle(color: Colors.white),
                  ),
                  Switch(
                    value: autoScan,
                    onChanged: (v) =>
                        ref.read(settingsProvider.notifier).setAutoScan(v),
                  ),
                ],
              ),
            ),
          ),
        ),
        body: Stack(
          fit: StackFit.expand,
          children: [
            PageCamera(
              // Mod değişince kamera yeni çözünürlükle baştan açılır.
              key: ValueKey(spread),
              splitSpread: spread,
              autoCapture: autoScan,
              steadiness: ref.watch(
                settingsProvider.select((s) => s.scanSteadiness),
              ),
              hint: l10n.pointAtPage,
              onCaptured: _onCaptured,
            ),
            // Çekim anında kısa beyaz parlama.
            IgnorePointer(
              child: AnimatedBuilder(
                animation: _flash,
                builder: (_, _) => Opacity(
                  opacity: _flash.isAnimating ? 0.6 * (1 - _flash.value) : 0,
                  child: const ColoredBox(color: Colors.white),
                ),
              ),
            ),
            if (last?.imagePath != null)
              Positioned(
                left: 16,
                bottom: 24,
                child: Semantics(
                  button: true,
                  label: l10n.undoLastPageTitle,
                  child: GestureDetector(
                    onTap: _undoLast,
                    child: Stack(
                      clipBehavior: Clip.none,
                      children: [
                        Container(
                          width: 56,
                          height: 80,
                          decoration: BoxDecoration(
                            border: Border.all(color: Colors.white, width: 2),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          clipBehavior: Clip.antiAlias,
                          // Fotoğraf saklanmıyorsa okunduktan sonra silinir.
                          child: last!.imagePath == null
                              ? const ColoredBox(color: Colors.black26)
                              : Image.file(
                                  File(files.resolve(last.imagePath!)),
                                  fit: BoxFit.cover,
                                  cacheWidth: 168,
                                  errorBuilder: (_, _, _) =>
                                      const ColoredBox(color: Colors.black26),
                                ),
                        ),
                        const Positioned(
                          right: -8,
                          top: -8,
                          child: CircleAvatar(
                            radius: 12,
                            backgroundColor: Colors.white,
                            child: Icon(
                              Icons.undo,
                              size: 16,
                              color: Colors.black,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
