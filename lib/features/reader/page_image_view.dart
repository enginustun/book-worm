import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/db/database.dart';
import '../../core/providers.dart';
import '../../l10n/app_localizations.dart';
import '../pages/page_actions.dart';
import '../pages/share_page_image.dart';

/// Okurken metinden şüphe edilince sayfanın çekilen görüntüsüne bakmak
/// için: tam ekran, iki parmakla yakınlaştırılır. Görüntü bozuksa buradan
/// yeniden çekilir; düzleştirme ve metin okuma sayfalar listesindeki gibi
/// yeniden yapılır, okuma ekranı yeni metinle güncellenir.
Future<void> showPageImage(
  BuildContext context, {
  required int pageId,
  required String title,
}) => Navigator.of(context).push(
  PageRouteBuilder<void>(
    opaque: false,
    barrierColor: Colors.black,
    pageBuilder: (context, _, _) => _PageImage(pageId: pageId, title: title),
    transitionsBuilder: (context, animation, _, child) =>
        FadeTransition(opacity: animation, child: child),
  ),
);

class _PageImage extends ConsumerWidget {
  const _PageImage({required this.pageId, required this.title});

  final int pageId;
  final String title;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final page = ref.watch(pageProvider(pageId)).value;
    final path = page?.imagePath == null
        ? null
        : ref.read(appFilesProvider).resolve(page!.imagePath!);
    // Yeni görüntünün metni okunurken üstte ince çubuk.
    final reading = page?.ocrStatus == OcrStatus.pending;
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
        title: Text(title),
        leading: IconButton(
          tooltip: l10n.close,
          icon: const Icon(Icons.close),
          onPressed: () => Navigator.of(context).pop(),
        ),
        actions: [
          if (path != null)
            IconButton(
              tooltip: MaterialLocalizations.of(context).shareButtonLabel,
              icon: const Icon(Icons.ios_share),
              onPressed: () => sharePageImage(ref, page!),
            ),
          if (page != null)
            TextButton.icon(
              style: TextButton.styleFrom(foregroundColor: Colors.white),
              icon: const Icon(Icons.camera_alt_outlined),
              label: Text(l10n.retakePage),
              onPressed: reading ? null : () => retakePage(context, ref, page),
            ),
        ],
        bottom: reading
            ? const PreferredSize(
                preferredSize: Size.fromHeight(2),
                child: LinearProgressIndicator(minHeight: 2),
              )
            : null,
      ),
      body: InteractiveViewer(
        maxScale: 6,
        child: Center(
          child: path == null
              ? Text(
                  l10n.imageMissing,
                  style: const TextStyle(color: Colors.white70),
                )
              : Image.file(
                  File(path),
                  // Yeniden çekilince yeni dosya hemen görünsün.
                  key: ValueKey(path),
                  errorBuilder: (context, _, _) => Text(
                    l10n.imageMissing,
                    style: const TextStyle(color: Colors.white70),
                  ),
                ),
        ),
      ),
    );
  }
}
