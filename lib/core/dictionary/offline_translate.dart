import 'package:google_mlkit_translation/google_mlkit_translation.dart';

/// İnternetsiz yedek çeviri (Google ML Kit, cihazda). Apple Çeviri
/// kullanılamazsa (iOS 26 öncesi ya da dil desteklenmiyor) devreye girer.
/// Dil modelleri (dil başına yaklaşık 30 MB) yalnızca kullanıcı onaylayınca
/// bir kez indirilir; sonra çeviri tamamen çevrimdışıdır.
class OfflineTranslator {
  static final _models = OnDeviceTranslatorModelManager();

  static TranslateLanguage? _language(String code) {
    for (final l in TranslateLanguage.values) {
      if (l.bcpCode == code) return l;
    }
    return null;
  }

  static bool supports(String source, String target) =>
      _language(source) != null && _language(target) != null;

  static Future<bool> hasModels(String source, String target) async =>
      await _models.isModelDownloaded(source) &&
      await _models.isModelDownloaded(target);

  /// Eksik modelleri indirir (Wi-Fi şartı yok).
  static Future<bool> downloadModels(String source, String target) async {
    for (final code in [source, target]) {
      if (await _models.isModelDownloaded(code)) continue;
      if (!await _models.downloadModel(code, isWifiRequired: false)) {
        return false;
      }
    }
    return true;
  }

  static Future<String> translate(
    String text, {
    required String source,
    required String target,
  }) async {
    final translator = OnDeviceTranslator(
      sourceLanguage: _language(source)!,
      targetLanguage: _language(target)!,
    );
    try {
      return (await translator.translateText(text)).trim();
    } finally {
      await translator.close();
    }
  }
}
