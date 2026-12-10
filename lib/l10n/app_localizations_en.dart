// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appTitle => 'BookWorm';

  @override
  String cameraError(String details) {
    return 'Could not open the camera: $details';
  }

  @override
  String captureFailed(String details) {
    return 'Capture failed: $details';
  }

  @override
  String ocrStats(int last, int avg) {
    return 'OCR: $last ms (avg $avg ms)';
  }

  @override
  String analysisRate(String fps) {
    return 'Analysis: $fps fps';
  }

  @override
  String framesAnalyzed(int count) {
    return 'Frames: $count';
  }

  @override
  String lastCapture(int ms) {
    return 'Last capture: $ms ms';
  }

  @override
  String get pointCameraHint => 'Fit the page inside the white frame…';

  @override
  String get pause => 'Freeze';

  @override
  String get resume => 'Resume';

  @override
  String get takePhoto => 'Take photo';

  @override
  String get copyText => 'Copy text';

  @override
  String get noTextFound => '(No text found)';

  @override
  String pageDetection(String state, int ms) {
    return 'Page: $state ($ms ms)';
  }

  @override
  String get pageFound => 'found';

  @override
  String get pageNotFound => 'none';

  @override
  String frameSize(String size) {
    return 'Frame size: $size';
  }

  @override
  String get pageTab => 'Page';

  @override
  String pageCorrected(int ms) {
    return 'Page found and flattened ($ms ms).';
  }

  @override
  String get pageNotCorrected =>
      'Page edges not found, read the original photo.';
}
