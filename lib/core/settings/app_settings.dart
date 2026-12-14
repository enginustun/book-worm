import 'dart:ui' show Brightness, PlatformDispatcher;

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../srs/card_type.dart';

import '../dictionary/speech.dart';
import '../providers.dart';

enum LibraryView { grid, list, shelf, room }

/// Raf görünümünün teması.
enum ShelfTheme { walnut, oak, white, dark }

/// Okuma modu: sayfa sayfa (yatay) ya da bütün kitap tek akışta (dikey).
enum ReaderMode { paged, scroll }

/// Okuma sayfasının rengi; [auto] raf temasına uyar.
enum ReaderTheme { auto, light, sepia, dark }

/// Otomatik çekimin ne kadar beklediği: hızlı daha çabuk çeker, dikkatli
/// sayfanın tam durmasını bekler (bulanık çekimleri azaltır).
enum ScanSteadiness {
  fast(stableFrames: 2, stillDiff: 9),
  normal(stableFrames: 3, stillDiff: 7),
  careful(stableFrames: 5, stillDiff: 5);

  const ScanSteadiness({required this.stableFrames, required this.stillDiff});

  final int stableFrames;
  final double stillDiff;
}

/// Okuma ekranı yazı tipleri; iOS'ta kurulu gelir.
enum ReaderFont {
  serif('Georgia'),
  palatino('Palatino'),
  system(null);

  const ReaderFont(this.family);

  final String? family;
}

/// Google Books anahtarının ayarlardaki adı; yedek bu satırı dışarıda bırakır.
const googleBooksKeySetting = 'google_books_key';

class AppSettings {
  const AppSettings({
    this.uiLanguage = 'system',
    this.defaultBookLanguage = 'en',
    this.targetLanguage = 'tr',
    this.libraryView = LibraryView.grid,
    this.shelfCount = 3,
    this.readerLevel = 0,
    this.shelfTheme = ShelfTheme.walnut,
    this.spreadScan = false,
    this.autoScan = true,
    this.standScan = false,
    this.standIntroSeen = false,
    this.readerMode = ReaderMode.scroll,
    this.readerTheme = ReaderTheme.auto,
    this.readerFont = ReaderFont.serif,
    this.readerFontSize = 19,
    this.readerLineHeight = 1.5,
    this.dailyGoal = 20,
    this.reminderEnabled = false,
    this.reminderMinutes = 20 * 60,
    this.scanSteadiness = ScanSteadiness.normal,
    this.keepPageImages = true,
    this.tidyPages = true,
    this.studyCardTypes = defaultStudyCardTypes,
    this.voiceId,
    this.readingRate = 0.9,
    this.bestCombo = 0,
    this.shelfScanned = false,
    this.onlineCoverLookup = true,
    this.internetFeatures = true,
    this.internetPin,
    this.googleBooksKey,
    this.badgesEarned,
    this.room = '',
  });

  /// 'system' (cihaz dili), 'tr' ya da 'en'.
  final String uiLanguage;
  final String defaultBookLanguage;
  final String targetLanguage;
  final LibraryView libraryView;

  /// Raf görünümündeki raf sayısı.
  final int shelfCount;

  /// Okurken işaretlenecek en düşük kelime seviyesi (1 A1 … 6 C2; 0
  /// kapalı). Seçilen ve üstündeki seviyeler renklenir.
  final int readerLevel;

  final ShelfTheme shelfTheme;

  /// Taramada açık kitabın iki sayfasını tek çekimde al.
  final bool spreadScan;

  /// Taramada sayfa sabit kalınca kendiliğinden çekilsin mi.
  final bool autoScan;

  /// Stand modu: telefon kitabın üstüne sabitlenir, sayfa çevrilip el
  /// çekilince kendiliğinden çekilir (bkz. `StandDetector`).
  final bool standScan;

  /// Stand modunun nasıl kullanılacağını anlatan pencere görüldü mü.
  final bool standIntroSeen;

  final ReaderMode readerMode;
  final ReaderTheme readerTheme;
  final ReaderFont readerFont;
  final double readerFontSize;
  final double readerLineHeight;

  /// Günde çalışılacak kart hedefi.
  final int dailyGoal;

  /// Günlük tekrar hatırlatması ve saati (gece yarısından dakika).
  final bool reminderEnabled;
  final int reminderMinutes;

  final ScanSteadiness scanSteadiness;

  /// Okunan sayfanın fotoğrafı saklansın mı; kapalıysa metin okunduktan
  /// sonra fotoğraf silinir (yer açar, görüntüyle karşılaştırma olmaz).
  final bool keepPageImages;

  /// Yeni taranan sayfa yazı bloğuna göre kırpılıp düzleştirilsin mi.
  final bool tidyPages;

  /// Çalışırken kullanılacak kart türleri (en az biri).
  final Set<StudyCardType> studyCardTypes;

  /// Telaffuz ve sesli okuma sesi; null ise yüklü en kaliteli ses.
  final String? voiceId;

  /// Sesli okuma hızı (iOS varsayılanına göre çarpan).
  final double readingRate;

  /// Bir oturumdaki en uzun kombo (bütün zamanlar; rozet için).
  final int bestCombo;

  /// Raftan ekle ile en az bir kez kitap eklendi mi (rozet için).
  final bool shelfScanned;

  /// Raf taramasında sırttan okunan ad ve yazarla internette (Open Library,
  /// Google Books) kapak aransın mı.
  final bool onlineCoverLookup;

  /// İnternete çıkan özellikler (web'de bakma, internetten anlam ve çeviri,
  /// kapak arama) açık mı. Çocuklar kullanırken kapatılabilir; kapalıyken
  /// bu düğmeler hiç görünmez.
  final bool internetFeatures;

  /// İnternet özelliklerini yeniden açmak için sorulan PIN; null: henüz
  /// belirlenmedi (kapatılırken belirlenir).
  final String? internetPin;

  /// Raf taramasında internette kapak aranabilir mi.
  bool get coverLookupAllowed => internetFeatures && onlineCoverLookup;

  /// Kullanıcının kendi Google Books API anahtarı; null: Google'da aranmaz.
  /// Yalnız telefonda durur, yedeğe girmez (bkz. `createBackup`).
  final String? googleBooksKey;

  /// Kazanılıp kutlanan rozetler ve kazanıldıkları gün (yyyy-mm-dd);
  /// null: rozetlere henüz hiç bakılmadı.
  final Map<String, String>? badgesEarned;

  /// Oda görünümünün eşyaları ve harcanan jetonlar (`RoomState.encode`).
  final String room;

  factory AppSettings.fromMap(Map<String, String> m) => AppSettings(
    uiLanguage: m['ui_language'] ?? 'system',
    defaultBookLanguage: m['default_book_language'] ?? 'en',
    targetLanguage: m['target_language'] ?? 'tr',
    libraryView: LibraryView.values.firstWhere(
      (v) => v.name == m['library_view'],
      orElse: () => LibraryView.grid,
    ),
    shelfCount: int.tryParse(m['shelf_count'] ?? '') ?? 3,
    readerLevel: int.tryParse(m['reader_level'] ?? '') ?? 0,
    shelfTheme: ShelfTheme.values.firstWhere(
      (t) => t.name == m['shelf_theme'],
      // İlk açılışta telefon karanlık moddaysa koyu raf (ceviz), değilse
      // açık raf (açık meşe); sonra kullanıcının seçimi geçerli.
      orElse: () =>
          PlatformDispatcher.instance.platformBrightness == Brightness.dark
          ? ShelfTheme.walnut
          : ShelfTheme.oak,
    ),
    spreadScan: m['spread_scan'] == 'true',
    autoScan: m['auto_scan'] != 'false',
    standScan: m['stand_scan'] == 'true',
    standIntroSeen: m['stand_intro_seen'] == 'true',
    readerMode: _enum(ReaderMode.values, m['reader_mode'], ReaderMode.scroll),
    readerTheme: _enum(ReaderTheme.values, m['reader_theme'], ReaderTheme.auto),
    readerFont: _enum(ReaderFont.values, m['reader_font'], ReaderFont.serif),
    readerFontSize: double.tryParse(m['reader_font_size'] ?? '') ?? 19,
    readerLineHeight: double.tryParse(m['reader_line_height'] ?? '') ?? 1.5,
    dailyGoal: int.tryParse(m['daily_goal'] ?? '') ?? 20,
    reminderEnabled: m['reminder_enabled'] == 'true',
    reminderMinutes: int.tryParse(m['reminder_minutes'] ?? '') ?? 20 * 60,
    scanSteadiness: _enum(
      ScanSteadiness.values,
      m['scan_steadiness'],
      ScanSteadiness.normal,
    ),
    keepPageImages: m['keep_page_images'] != 'false',
    tidyPages: m['tidy_pages'] != 'false',
    studyCardTypes: _cardTypes(m['study_card_types']),
    voiceId: (m['voice_id'] ?? '').isEmpty ? null : m['voice_id'],
    readingRate: double.tryParse(m['reading_rate'] ?? '') ?? 0.9,
    bestCombo: int.tryParse(m['best_combo'] ?? '') ?? 0,
    shelfScanned: m['shelf_scanned'] == 'true',
    onlineCoverLookup: m['online_cover_lookup'] != 'false',
    internetFeatures: m['internet_features'] != 'false',
    internetPin: (m['internet_pin'] ?? '').isEmpty ? null : m['internet_pin'],
    googleBooksKey: (m[googleBooksKeySetting] ?? '').isEmpty
        ? null
        : m[googleBooksKeySetting],
    badgesEarned: m['badges_earned'] == null
        ? null
        : {
            for (final e in m['badges_earned']!.split(','))
              if (e.contains('@')) e.split('@')[0]: e.split('@')[1],
          },
    room: m['room'] ?? '',
  );

  static Set<StudyCardType> _cardTypes(String? raw) {
    if (raw == null) return defaultStudyCardTypes;
    final set = {
      for (final n in raw.split(','))
        ...StudyCardType.values.where((t) => t.name == n),
    };
    return set.isEmpty ? defaultStudyCardTypes : set;
  }

  static T _enum<T extends Enum>(List<T> values, String? name, T fallback) =>
      values.firstWhere((v) => v.name == name, orElse: () => fallback);

  AppSettings copyWith({
    String? uiLanguage,
    String? defaultBookLanguage,
    String? targetLanguage,
    LibraryView? libraryView,
    int? shelfCount,
    int? readerLevel,
    ShelfTheme? shelfTheme,
    bool? spreadScan,
    bool? autoScan,
    bool? standScan,
    bool? standIntroSeen,
    ReaderMode? readerMode,
    ReaderTheme? readerTheme,
    ReaderFont? readerFont,
    double? readerFontSize,
    double? readerLineHeight,
    int? dailyGoal,
    bool? reminderEnabled,
    int? reminderMinutes,
    ScanSteadiness? scanSteadiness,
    bool? keepPageImages,
    bool? tidyPages,
    Set<StudyCardType>? studyCardTypes,
    String? Function()? voiceId,
    double? readingRate,
    int? bestCombo,
    bool? shelfScanned,
    bool? onlineCoverLookup,
    bool? internetFeatures,
    String? internetPin,
    String? Function()? googleBooksKey,
    Map<String, String>? badgesEarned,
    String? room,
  }) => AppSettings(
    uiLanguage: uiLanguage ?? this.uiLanguage,
    defaultBookLanguage: defaultBookLanguage ?? this.defaultBookLanguage,
    targetLanguage: targetLanguage ?? this.targetLanguage,
    libraryView: libraryView ?? this.libraryView,
    shelfCount: shelfCount ?? this.shelfCount,
    readerLevel: readerLevel ?? this.readerLevel,
    shelfTheme: shelfTheme ?? this.shelfTheme,
    spreadScan: spreadScan ?? this.spreadScan,
    autoScan: autoScan ?? this.autoScan,
    standScan: standScan ?? this.standScan,
    standIntroSeen: standIntroSeen ?? this.standIntroSeen,
    readerMode: readerMode ?? this.readerMode,
    readerTheme: readerTheme ?? this.readerTheme,
    readerFont: readerFont ?? this.readerFont,
    readerFontSize: readerFontSize ?? this.readerFontSize,
    readerLineHeight: readerLineHeight ?? this.readerLineHeight,
    dailyGoal: dailyGoal ?? this.dailyGoal,
    reminderEnabled: reminderEnabled ?? this.reminderEnabled,
    reminderMinutes: reminderMinutes ?? this.reminderMinutes,
    scanSteadiness: scanSteadiness ?? this.scanSteadiness,
    keepPageImages: keepPageImages ?? this.keepPageImages,
    tidyPages: tidyPages ?? this.tidyPages,
    studyCardTypes: studyCardTypes ?? this.studyCardTypes,
    voiceId: voiceId == null ? this.voiceId : voiceId(),
    readingRate: readingRate ?? this.readingRate,
    bestCombo: bestCombo ?? this.bestCombo,
    shelfScanned: shelfScanned ?? this.shelfScanned,
    onlineCoverLookup: onlineCoverLookup ?? this.onlineCoverLookup,
    internetFeatures: internetFeatures ?? this.internetFeatures,
    internetPin: internetPin ?? this.internetPin,
    googleBooksKey: googleBooksKey == null
        ? this.googleBooksKey
        : googleBooksKey(),
    badgesEarned: badgesEarned ?? this.badgesEarned,
    room: room ?? this.room,
  );
}

/// Açılışta veritabanından okunan ayarlar; main() içinde verilir.
final initialSettingsProvider = Provider<AppSettings>(
  (ref) => const AppSettings(),
);

class SettingsController extends Notifier<AppSettings> {
  @override
  AppSettings build() {
    final s = ref.read(initialSettingsProvider);
    Speech.voiceId = s.voiceId;
    Speech.readingRate = s.readingRate;
    return s;
  }

  /// null: otomatik (yüklü en kaliteli ses).
  Future<void> setVoice(String? id) async {
    state = state.copyWith(voiceId: () => id);
    Speech.voiceId = id;
    await _save('voice_id', id ?? '');
  }

  Future<void> setReadingRate(double v) async {
    state = state.copyWith(readingRate: v);
    Speech.readingRate = v;
    await _save('reading_rate', '$v');
  }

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

  Future<void> setStandScan(bool v) async {
    state = state.copyWith(standScan: v);
    await _save('stand_scan', '$v');
  }

  Future<void> setStandIntroSeen() async {
    state = state.copyWith(standIntroSeen: true);
    await _save('stand_intro_seen', 'true');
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

  Future<void> setDailyGoal(int v) async {
    state = state.copyWith(dailyGoal: v);
    await _save('daily_goal', '$v');
  }

  Future<void> setReminder({bool? enabled, int? minutes}) async {
    state = state.copyWith(reminderEnabled: enabled, reminderMinutes: minutes);
    await _save('reminder_enabled', '${state.reminderEnabled}');
    await _save('reminder_minutes', '${state.reminderMinutes}');
  }

  Future<void> setScanSteadiness(ScanSteadiness v) async {
    state = state.copyWith(scanSteadiness: v);
    await _save('scan_steadiness', v.name);
  }

  Future<void> setKeepPageImages(bool v) async {
    state = state.copyWith(keepPageImages: v);
    await _save('keep_page_images', '$v');
  }

  Future<void> setTidyPages(bool v) async {
    state = state.copyWith(tidyPages: v);
    await _save('tidy_pages', '$v');
  }

  Future<void> setStudyCardTypes(Set<StudyCardType> v) async {
    if (v.isEmpty) return;
    state = state.copyWith(studyCardTypes: v);
    await _save('study_card_types', v.map((t) => t.name).join(','));
  }

  Future<void> setShelfTheme(ShelfTheme v) async {
    state = state.copyWith(shelfTheme: v);
    await _save('shelf_theme', v.name);
  }

  /// Oturumdaki kombo bütün zamanların en uzunuysa saklar.
  Future<void> recordCombo(int combo) async {
    if (combo <= state.bestCombo) return;
    state = state.copyWith(bestCombo: combo);
    await _save('best_combo', '$combo');
  }

  Future<void> setShelfScanned() async {
    if (state.shelfScanned) return;
    state = state.copyWith(shelfScanned: true);
    await _save('shelf_scanned', 'true');
  }

  Future<void> setOnlineCoverLookup(bool v) async {
    state = state.copyWith(onlineCoverLookup: v);
    await _save('online_cover_lookup', '$v');
  }

  Future<void> setInternetFeatures(bool v) async {
    state = state.copyWith(internetFeatures: v);
    await _save('internet_features', '$v');
  }

  Future<void> setInternetPin(String pin) async {
    state = state.copyWith(internetPin: pin);
    await _save('internet_pin', pin);
  }

  /// null ya da boş: anahtar silinir.
  Future<void> setGoogleBooksKey(String? key) async {
    final k = key?.trim() ?? '';
    state = state.copyWith(googleBooksKey: () => k.isEmpty ? null : k);
    await _save(googleBooksKeySetting, k);
  }

  /// Yeni kazanılan rozetleri bugünün tarihiyle ekler.
  Future<void> addEarnedBadges(Map<String, String> earned) async {
    final all = {...?state.badgesEarned, ...earned};
    state = state.copyWith(badgesEarned: all);
    await _save(
      'badges_earned',
      [for (final e in all.entries) '${e.key}@${e.value}'].join(','),
    );
  }

  Future<void> setShelfCount(int v) async {
    final count = v < 1 ? 1 : v;
    state = state.copyWith(shelfCount: count);
    await _save('shelf_count', '$count');
  }

  Future<void> setReaderLevel(int level) async {
    state = state.copyWith(readerLevel: level);
    await _save('reader_level', '$level');
  }

  Future<void> setRoom(String v) async {
    state = state.copyWith(room: v);
    await _save('room', v);
  }

  Future<void> setLibraryView(LibraryView v) async {
    state = state.copyWith(libraryView: v);
    await _save('library_view', v.name);
  }
}

final settingsProvider = NotifierProvider<SettingsController, AppSettings>(
  SettingsController.new,
);
