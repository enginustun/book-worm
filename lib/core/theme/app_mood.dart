import 'package:material_ui/material_ui.dart';

import '../settings/app_settings.dart';

/// Uygulamanın genel ruh hali raf temasından gelir: ceviz sıcak koyu,
/// açık meşe sıcak açık, beyaz sade açık, koyu nötr koyu. Renkler rafın
/// ahşabından ve duvarından türetilmiştir; her ekran bu şemayı kullanır.
ColorScheme moodScheme(ShelfTheme t) => switch (t) {
  ShelfTheme.walnut =>
    ColorScheme.fromSeed(
      seedColor: const Color(0xFFA47551),
      brightness: Brightness.dark,
    ).copyWith(
      primary: const Color(0xFFE3B88E),
      onPrimary: const Color(0xFF3D2410),
      primaryContainer: const Color(0xFF6B4A2E),
      onPrimaryContainer: const Color(0xFFFFDDBF),
      secondary: const Color(0xFFD9BFA6),
      onSecondary: const Color(0xFF3B2A1B),
      secondaryContainer: const Color(0xFF574030),
      onSecondaryContainer: const Color(0xFFF6DFCA),
      tertiary: const Color(0xFFB9CDA0),
      onTertiary: const Color(0xFF253516),
      surface: const Color(0xFF2A1D16),
      surfaceDim: const Color(0xFF231811),
      surfaceBright: const Color(0xFF4A372A),
      surfaceContainerLowest: const Color(0xFF211610),
      surfaceContainerLow: const Color(0xFF30221A),
      surfaceContainer: const Color(0xFF36271E),
      surfaceContainerHigh: const Color(0xFF3F2F24),
      surfaceContainerHighest: const Color(0xFF4A382C),
      onSurface: const Color(0xFFF2E6DA),
      onSurfaceVariant: const Color(0xFFD3C0AF),
      outline: const Color(0xFF9C8676),
      outlineVariant: const Color(0xFF5A4637),
      inverseSurface: const Color(0xFFF2E6DA),
      onInverseSurface: const Color(0xFF2A1D16),
      inversePrimary: const Color(0xFF8A5A2B),
    ),
  ShelfTheme.oak =>
    ColorScheme.fromSeed(
      seedColor: const Color(0xFFCFA676),
      brightness: Brightness.light,
    ).copyWith(
      primary: const Color(0xFF8A5A2B),
      onPrimary: const Color(0xFFFFFFFF),
      primaryContainer: const Color(0xFFF3D9B8),
      onPrimaryContainer: const Color(0xFF3A2410),
      secondary: const Color(0xFF75593F),
      onSecondary: const Color(0xFFFFFFFF),
      secondaryContainer: const Color(0xFFEDD9C2),
      onSecondaryContainer: const Color(0xFF3A2A1C),
      surface: const Color(0xFFFBF5EC),
      surfaceDim: const Color(0xFFE6D9C8),
      surfaceBright: const Color(0xFFFFFBF6),
      surfaceContainerLowest: const Color(0xFFFFFCF8),
      surfaceContainerLow: const Color(0xFFF7EEE2),
      surfaceContainer: const Color(0xFFF2E7D8),
      surfaceContainerHigh: const Color(0xFFECDFCD),
      surfaceContainerHighest: const Color(0xFFE6D6C2),
      onSurface: const Color(0xFF2B1D12),
      onSurfaceVariant: const Color(0xFF5C4838),
      outline: const Color(0xFF8E7663),
      outlineVariant: const Color(0xFFD9C6B2),
      inverseSurface: const Color(0xFF3B2A1E),
      onInverseSurface: const Color(0xFFF8EDE1),
      inversePrimary: const Color(0xFFE3B88E),
    ),
  ShelfTheme.white =>
    ColorScheme.fromSeed(
      seedColor: const Color(0xFF8A7F74),
      brightness: Brightness.light,
    ).copyWith(
      primary: const Color(0xFF5B5148),
      onPrimary: const Color(0xFFFFFFFF),
      primaryContainer: const Color(0xFFE7DED4),
      onPrimaryContainer: const Color(0xFF221B14),
      secondary: const Color(0xFF6A6058),
      onSecondary: const Color(0xFFFFFFFF),
      secondaryContainer: const Color(0xFFEAE4DC),
      onSecondaryContainer: const Color(0xFF27211B),
      surface: const Color(0xFFFAF9F7),
      surfaceDim: const Color(0xFFE2DED9),
      surfaceBright: const Color(0xFFFFFFFF),
      surfaceContainerLowest: const Color(0xFFFFFFFF),
      surfaceContainerLow: const Color(0xFFF5F3F0),
      surfaceContainer: const Color(0xFFF0EDE9),
      surfaceContainerHigh: const Color(0xFFEAE6E1),
      surfaceContainerHighest: const Color(0xFFE4DFD9),
      onSurface: const Color(0xFF1F1C1A),
      onSurfaceVariant: const Color(0xFF4F4A45),
      outline: const Color(0xFF807A74),
      outlineVariant: const Color(0xFFD3CDC6),
    ),
  ShelfTheme.dark =>
    ColorScheme.fromSeed(
      seedColor: const Color(0xFF55585E),
      brightness: Brightness.dark,
    ).copyWith(
      primary: const Color(0xFFBCC6D9),
      onPrimary: const Color(0xFF1D2533),
      primaryContainer: const Color(0xFF3A4352),
      onPrimaryContainer: const Color(0xFFDCE4F4),
      secondary: const Color(0xFFC3C6CC),
      onSecondary: const Color(0xFF2A2D31),
      secondaryContainer: const Color(0xFF3B3E43),
      onSecondaryContainer: const Color(0xFFE2E3E8),
      surface: const Color(0xFF1A1B1D),
      surfaceDim: const Color(0xFF151618),
      surfaceBright: const Color(0xFF3A3C40),
      surfaceContainerLowest: const Color(0xFF141517),
      surfaceContainerLow: const Color(0xFF1F2023),
      surfaceContainer: const Color(0xFF25272A),
      surfaceContainerHigh: const Color(0xFF2E3033),
      surfaceContainerHighest: const Color(0xFF383A3E),
      onSurface: const Color(0xFFE6E6E8),
      onSurfaceVariant: const Color(0xFFC0C2C7),
      outline: const Color(0xFF8A8D93),
      outlineVariant: const Color(0xFF44474C),
    ),
};

/// Ruh haline göre uygulama teması.
ThemeData moodTheme(ShelfTheme t) {
  final scheme = moodScheme(t);
  return ThemeData(
    colorScheme: scheme,
    scaffoldBackgroundColor: scheme.surface,
    appBarTheme: AppBarTheme(
      backgroundColor: scheme.surface,
      foregroundColor: scheme.onSurface,
      surfaceTintColor: Colors.transparent,
    ),
    bottomSheetTheme: BottomSheetThemeData(
      backgroundColor: scheme.surfaceContainerLow,
      surfaceTintColor: Colors.transparent,
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: scheme.surfaceContainerHigh,
      surfaceTintColor: Colors.transparent,
    ),
    popupMenuTheme: PopupMenuThemeData(
      color: scheme.surfaceContainerHigh,
      surfaceTintColor: Colors.transparent,
    ),
    cardTheme: CardThemeData(
      color: scheme.surfaceContainerLow,
      surfaceTintColor: Colors.transparent,
    ),
  );
}

/// Temaya göre okunaklı "başarı" yeşili (hedef tamam, doğru cevap).
Color successColor(BuildContext context) =>
    Theme.of(context).brightness == Brightness.dark
    ? const Color(0xFF81C784)
    : const Color(0xFF2E7D32);

/// Temaya göre okunaklı turuncu (kombo, uyarı).
Color accentOrange(BuildContext context) =>
    Theme.of(context).brightness == Brightness.dark
    ? const Color(0xFFFFB74D)
    : const Color(0xFFF57C00);
