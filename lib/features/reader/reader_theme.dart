import 'package:material_ui/material_ui.dart';

import '../../core/settings/app_settings.dart';

/// Okuma temasının renkleri.
class ReaderColors {
  const ReaderColors(this.background, this.text, this.muted, this.bar);

  final Color background;
  final Color text;
  final Color muted;
  final Color bar;

  /// [shelf]: "Rafa uy" seçiliyken sayfa rengi raf temasından gelir.
  factory ReaderColors.of(ReaderTheme theme, [ShelfTheme? shelf]) =>
      switch (theme) {
        ReaderTheme.auto => switch (shelf ?? ShelfTheme.white) {
          // Ceviz: koyu kahve zemin, krem yazı (göz yormayan sıcak koyu).
          ShelfTheme.walnut => const ReaderColors(
            Color(0xFF241912),
            Color(0xFFE9DAC6),
            Color(0xFF9C8676),
            Color(0xFF30221A),
          ),
          ShelfTheme.oak => ReaderColors.of(ReaderTheme.sepia),
          ShelfTheme.white => const ReaderColors(
            Color(0xFFFAF9F7),
            Color(0xFF1F1C1A),
            Color(0xFF8A847E),
            Color(0xFFF0EDE9),
          ),
          ShelfTheme.dark => const ReaderColors(
            Color(0xFF17181A),
            Color(0xFFD9DADD),
            Color(0xFF808389),
            Color(0xFF222326),
          ),
        },
        ReaderTheme.light => const ReaderColors(
          Color(0xFFFFFFFF),
          Color(0xFF1F1F1F),
          Color(0xFF8A8A8A),
          Color(0xFFF3F3F3),
        ),
        ReaderTheme.sepia => const ReaderColors(
          Color(0xFFF4ECD8),
          Color(0xFF4A3B2A),
          Color(0xFF9A8670),
          Color(0xFFE9DFC6),
        ),
        ReaderTheme.dark => const ReaderColors(
          Color(0xFF121212),
          Color(0xFFDADADA),
          Color(0xFF808080),
          Color(0xFF1F1F1F),
        ),
      };

  bool get isDark => background.computeLuminance() < 0.3;
}
