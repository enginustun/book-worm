import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../providers.dart';

enum LibraryView { grid, list }

class AppSettings {
  const AppSettings({
    this.uiLanguage = 'system',
    this.defaultBookLanguage = 'en',
    this.targetLanguage = 'tr',
    this.libraryView = LibraryView.grid,
    this.spreadScan = false,
  });

  /// 'system' (cihaz dili), 'tr' ya da 'en'.
  final String uiLanguage;
  final String defaultBookLanguage;
  final String targetLanguage;
  final LibraryView libraryView;

  /// Taramada açık kitabın iki sayfasını tek çekimde al.
  final bool spreadScan;

  factory AppSettings.fromMap(Map<String, String> m) => AppSettings(
    uiLanguage: m['ui_language'] ?? 'system',
    defaultBookLanguage: m['default_book_language'] ?? 'en',
    targetLanguage: m['target_language'] ?? 'tr',
    libraryView: m['library_view'] == 'list'
        ? LibraryView.list
        : LibraryView.grid,
    spreadScan: m['spread_scan'] == 'true',
  );

  AppSettings copyWith({
    String? uiLanguage,
    String? defaultBookLanguage,
    String? targetLanguage,
    LibraryView? libraryView,
    bool? spreadScan,
  }) => AppSettings(
    uiLanguage: uiLanguage ?? this.uiLanguage,
    defaultBookLanguage: defaultBookLanguage ?? this.defaultBookLanguage,
    targetLanguage: targetLanguage ?? this.targetLanguage,
    libraryView: libraryView ?? this.libraryView,
    spreadScan: spreadScan ?? this.spreadScan,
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

  Future<void> setLibraryView(LibraryView v) async {
    state = state.copyWith(libraryView: v);
    await _save('library_view', v.name);
  }
}

final settingsProvider = NotifierProvider<SettingsController, AppSettings>(
  SettingsController.new,
);
