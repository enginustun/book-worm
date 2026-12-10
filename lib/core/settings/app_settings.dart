import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../providers.dart';

enum LibraryView { grid, list }

/// Okuma modu: sayfa sayfa (yatay) ya da bütün kitap tek akışta (dikey).
enum ReaderMode { paged, scroll }

enum ReaderTheme { light, sepia, dark }

/// Okuma ekranı yazı tipleri; iOS'ta kurulu gelir.
enum ReaderFont {
  serif('Georgia'),
  palatino('Palatino'),
  system(null);

  const ReaderFont(this.family);

  final String? family;
}

class AppSettings {
  const AppSettings({
    this.uiLanguage = 'system',
    this.defaultBookLanguage = 'en',
    this.targetLanguage = 'tr',
    this.libraryView = LibraryView.grid,
    this.spreadScan = false,
    this.autoScan = true,
    this.readerMode = ReaderMode.scroll,
    this.readerTheme = ReaderTheme.light,
    this.readerFont = ReaderFont.serif,
    this.readerFontSize = 19,
    this.readerLineHeight = 1.5,
  });

  /// 'system' (cihaz dili), 'tr' ya da 'en'.
  final String uiLanguage;
  final String defaultBookLanguage;
  final String targetLanguage;
  final LibraryView libraryView;

  /// Taramada açık kitabın iki sayfasını tek çekimde al.
  final bool spreadScan;

  /// Taramada sayfa sabit kalınca kendiliğinden çekilsin mi.
  final bool autoScan;

  final ReaderMode readerMode;
  final ReaderTheme readerTheme;
  final ReaderFont readerFont;
  final double readerFontSize;
  final double readerLineHeight;

  factory AppSettings.fromMap(Map<String, String> m) => AppSettings(
    uiLanguage: m['ui_language'] ?? 'system',
    defaultBookLanguage: m['default_book_language'] ?? 'en',
    targetLanguage: m['target_language'] ?? 'tr',
    libraryView: m['library_view'] == 'list'
        ? LibraryView.list
        : LibraryView.grid,
    spreadScan: m['spread_scan'] == 'true',
    autoScan: m['auto_scan'] != 'false',
    readerMode: _enum(ReaderMode.values, m['reader_mode'], ReaderMode.scroll),
    readerTheme: _enum(
      ReaderTheme.values,
      m['reader_theme'],
      ReaderTheme.light,
    ),
    readerFont: _enum(ReaderFont.values, m['reader_font'], ReaderFont.serif),
    readerFontSize: double.tryParse(m['reader_font_size'] ?? '') ?? 19,
    readerLineHeight: double.tryParse(m['reader_line_height'] ?? '') ?? 1.5,
  );

  static T _enum<T extends Enum>(List<T> values, String? name, T fallback) =>
      values.firstWhere((v) => v.name == name, orElse: () => fallback);

  AppSettings copyWith({
    String? uiLanguage,
    String? defaultBookLanguage,
    String? targetLanguage,
    LibraryView? libraryView,
    bool? spreadScan,
    bool? autoScan,
    ReaderMode? readerMode,
    ReaderTheme? readerTheme,
    ReaderFont? readerFont,
    double? readerFontSize,
    double? readerLineHeight,
  }) => AppSettings(
    uiLanguage: uiLanguage ?? this.uiLanguage,
    defaultBookLanguage: defaultBookLanguage ?? this.defaultBookLanguage,
    targetLanguage: targetLanguage ?? this.targetLanguage,
    libraryView: libraryView ?? this.libraryView,
    spreadScan: spreadScan ?? this.spreadScan,
    autoScan: autoScan ?? this.autoScan,
    readerMode: readerMode ?? this.readerMode,
    readerTheme: readerTheme ?? this.readerTheme,
    readerFont: readerFont ?? this.readerFont,
    readerFontSize: readerFontSize ?? this.readerFontSize,
    readerLineHeight: readerLineHeight ?? this.readerLineHeight,
  );
}

/// Açılışta veritabanından okunan ayarlar; main() içinde verilir.
final initialSettingsProvider = Provider<AppSettings>(
  (ref) => const AppSettings(),
);

class SettingsController extends Notifier<AppSettings> {
  @override
  AppSettings build() => ref.read(initialSettingsProvider);

  Future<void> _save(String key, String value) =>
      ref.read(databaseProvider).writeSetting(key, value);

  Future<void> setUiLanguage(String v) async {
    state = state.copyWith(uiLanguage: v);
    await _save('ui_language', v);
  }

  Future<void> setDefaultBookLanguage(String v) async {
    state = state.copyWith(defaultBookLanguage: v);
    await _save('default_book_language', v);
  }

  Future<void> setTargetLanguage(String v) async {
    state = state.copyWith(targetLanguage: v);
    await _save('target_language', v);
  }

  Future<void> setSpreadScan(bool v) async {
    state = state.copyWith(spreadScan: v);
    await _save('spread_scan', '$v');
  }

  Future<void> setAutoScan(bool v) async {
    state = state.copyWith(autoScan: v);
    await _save('auto_scan', '$v');
  }

  Future<void> setReaderMode(ReaderMode v) async {
    state = state.copyWith(readerMode: v);
    await _save('reader_mode', v.name);
  }

  Future<void> setReaderTheme(ReaderTheme v) async {
    state = state.copyWith(readerTheme: v);
    await _save('reader_theme', v.name);
  }

  Future<void> setReaderFont(ReaderFont v) async {
    state = state.copyWith(readerFont: v);
    await _save('reader_font', v.name);
  }

  Future<void> setReaderFontSize(double v) async {
    state = state.copyWith(readerFontSize: v);
    await _save('reader_font_size', '$v');
  }

  Future<void> setReaderLineHeight(double v) async {
    state = state.copyWith(readerLineHeight: v);
    await _save('reader_line_height', '$v');
  }

  Future<void> setLibraryView(LibraryView v) async {
    state = state.copyWith(libraryView: v);
    await _save('library_view', v.name);
  }
}

final settingsProvider = NotifierProvider<SettingsController, AppSettings>(
  SettingsController.new,
);
