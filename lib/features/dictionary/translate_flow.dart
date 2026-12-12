import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/dictionary/offline_translate.dart';
import '../../core/dictionary/meanings.dart';
import '../../core/dictionary/speech.dart';
import '../../l10n/app_localizations.dart';

/// Cihazda çeviri: önce Apple Çeviri (dil paketi yoksa sistemin indirme
/// penceresi), olmazsa ML Kit yedeği (modeli yoksa onayla indirilir).
/// Sonuç sözlükteki anlamlar gibi küçük harfle başlar.
/// Çeviri bulunamazsa kullanıcıya söylenir ve null döner.
Future<String?> translateOnDevice(
  BuildContext context,
  String text, {
  required String source,
  required String target,
}) async {
  final l10n = AppLocalizations.of(context);
  final messenger = ScaffoldMessenger.of(context);
  String? result;
  var appleNeedsDownload = false;
  try {
    result = await Speech.translate(text, source: source, target: target);
  } on PlatformException catch (e) {
    if (e.code == 'notInstalled') {
      appleNeedsDownload = true;
      if (await Speech.prepareTranslation(source: source, target: target)) {
        try {
          result = await Speech.translate(text, source: source, target: target);
        } on PlatformException {
          result = null;
        }
      }
    }
  } on MissingPluginException {
    result = null;
  }
  if (result != null && result.trim().isNotEmpty) {
    return lowercaseFirst(result.trim(), language: target);
  }
  if (!context.mounted) return null;

  // Yedek: ML Kit.
  if (!OfflineTranslator.supports(source, target)) {
    messenger.showSnackBar(
      SnackBar(
        content: Text(
          appleNeedsDownload
              ? l10n.translationNeedsDownload
              : l10n.translationUnavailable,
        ),
      ),
    );
    return null;
  }
  try {
    if (!await OfflineTranslator.hasModels(source, target)) {
      if (!context.mounted) return null;
      final ok = await showDialog<bool>(
        context: context,
        builder: (dialog) => AlertDialog(
          title: Text(l10n.offlineModelTitle),
          content: Text(l10n.offlineModelBody),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialog, false),
              child: Text(l10n.cancel),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(dialog, true),
              child: Text(l10n.download),
            ),
          ],
        ),
      );
      if (ok != true) return null;
      messenger.showSnackBar(
        SnackBar(
          content: Text(l10n.offlineModelDownloading),
          duration: const Duration(minutes: 5),
        ),
      );
      final done = await OfflineTranslator.downloadModels(source, target);
      messenger.hideCurrentSnackBar();
      if (!done) {
        messenger.showSnackBar(SnackBar(content: Text(l10n.onlineFailed)));
        return null;
      }
    }
    final text2 = await OfflineTranslator.translate(
      text,
      source: source,
      target: target,
    );
    return text2.isEmpty ? null : lowercaseFirst(text2, language: target);
  } catch (_) {
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(l10n.translationUnavailable)));
    return null;
  }
}

/// Kelimenin sözlük sitesindeki sayfası (en-tr için Tureng).
Uri webDictionaryUri(
  String word, {
  required String source,
  required String target,
}) => source == 'en' && target == 'tr'
    ? Uri.https('tureng.com', '/tr/turkce-ingilizce/$word')
    : Uri.https('translate.google.com', '/', {
        'sl': source,
        'tl': target,
        'text': word,
      });
