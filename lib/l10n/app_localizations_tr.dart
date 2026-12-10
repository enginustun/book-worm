// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Turkish (`tr`).
class AppLocalizationsTr extends AppLocalizations {
  AppLocalizationsTr([String locale = 'tr']) : super(locale);

  @override
  String get appTitle => 'BookWorm';

  @override
  String cameraError(String details) {
    return 'Kamera açılamadı: $details';
  }

  @override
  String captureFailed(String details) {
    return 'Çekim başarısız: $details';
  }

  @override
  String ocrStats(int last, int avg) {
    return 'OCR: $last ms (ort. $avg ms)';
  }

  @override
  String analysisRate(String fps) {
    return 'Analiz: $fps kare/sn';
  }

  @override
  String framesAnalyzed(int count) {
    return 'Kare: $count';
  }

  @override
  String lastCapture(int ms) {
    return 'Son çekim: $ms ms';
  }

  @override
  String get pointCameraHint => 'Sayfayı beyaz çerçevenin içine al…';

  @override
  String get pause => 'Dondur';

  @override
  String get resume => 'Devam';

  @override
  String get takePhoto => 'Fotoğraf çek';

  @override
  String get copyText => 'Metni kopyala';

  @override
  String get noTextFound => '(Metin bulunamadı)';

  @override
  String pageDetection(String state, int ms) {
    return 'Sayfa: $state ($ms ms)';
  }

  @override
  String get pageFound => 'bulundu';

  @override
  String get pageNotFound => 'yok';

  @override
  String frameSize(String size) {
    return 'Kare boyutu: $size';
  }

  @override
  String get pageTab => 'Sayfa';

  @override
  String pageCorrected(int ms) {
    return 'Sayfa bulundu ve düzleştirildi ($ms ms).';
  }

  @override
  String get pageNotCorrected =>
      'Sayfa kenarları bulunamadı, orijinal fotoğraf okundu.';
}
