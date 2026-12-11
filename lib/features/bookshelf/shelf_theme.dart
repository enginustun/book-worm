import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../core/settings/app_settings.dart';
import '../../l10n/app_localizations.dart';

/// Raf temasının renkleri: arka duvar, raf tahtası, damar ve gölge.
class ShelfStyle {
  const ShelfStyle({
    required this.wall,
    required this.plank,
    required this.grain,
    required this.shade,
  });

  /// Arka duvar: üstten alta.
  final List<Color> wall;

  /// Tahta: üst yüz, ön yüz, alt kenar.
  final List<Color> plank;

  /// Ahşap damarı (yoksa düz boyalı raf).
  final Color? grain;

  /// Kitapların dibindeki ve rafın altındaki gölge yoğunluğu.
  final double shade;
}

ShelfStyle shelfStyle(ShelfTheme t) => switch (t) {
  ShelfTheme.walnut => const ShelfStyle(
    wall: [Color(0xFF3B2A20), Color(0xFF2A1D16)],
    plank: [Color(0xFFA47551), Color(0xFF7A5234), Color(0xFF5A3A24)],
    grain: Color(0x2A2A160A),
    shade: 1,
  ),
  ShelfTheme.oak => const ShelfStyle(
    wall: [Color(0xFFCBA57C), Color(0xFFB38C63)],
    plank: [Color(0xFFE8C99F), Color(0xFFCFA676), Color(0xFFA9804F)],
    grain: Color(0x30704A22),
    shade: 0.7,
  ),
  ShelfTheme.white => const ShelfStyle(
    wall: [Color(0xFFF3F1ED), Color(0xFFE4E0DA)],
    plank: [Color(0xFFFFFFFF), Color(0xFFEDEAE5), Color(0xFFCFC9C1)],
    grain: null,
    shade: 0.45,
  ),
  ShelfTheme.dark => const ShelfStyle(
    wall: [Color(0xFF26282B), Color(0xFF1A1B1D)],
    plank: [Color(0xFF55585E), Color(0xFF3A3C41), Color(0xFF242528)],
    grain: null,
    shade: 1,
  ),
};

/// Raf görünümündeyken ekranın geri kalanı (üst çubuk, alt menü, düğmeler,
/// menüler) rafla kaynaşsın: renkler rafın ahşabından türetilir. Üst çubuk
/// ve alt menü ahşap rengindedir ([ShelfWood]), seçili öğe ve düğmeler
/// tahtanın açık ya da koyu tonunda.
ThemeData shelfUiTheme(ThemeData base, ShelfTheme t) {
  final style = shelfStyle(t);
  final wood = style.plank[1];
  final darkWood = wood.computeLuminance() < 0.35;
  final darkWall = style.wall.first.computeLuminance() < 0.35;
  final fg = darkWood ? const Color(0xFFF7EEE6) : const Color(0xFF2B1D12);
  // Seçili öğe ve düğme zemini: koyu ahşapta açık ton, açıkta koyu ton.
  final pill = darkWood ? style.plank[0] : style.plank[2];
  final pillFg = pill.computeLuminance() < 0.4
      ? const Color(0xFFFFF8F2)
      : const Color(0xFF2B1D12);
  final scheme =
      ColorScheme.fromSeed(
        seedColor: wood,
        brightness: darkWall ? Brightness.dark : Brightness.light,
      ).copyWith(
        surfaceContainer: wood,
        onSurfaceVariant: fg.withValues(alpha: 0.85),
        secondaryContainer: pill,
        onSecondaryContainer: pillFg,
        primaryContainer: pill,
        onPrimaryContainer: pillFg,
      );
  // Tema baştan kurulur: yalnız renk şeması değişirse yazılar ve diğer
  // türetilen renkler eski (açık) temada kalır, koyu zeminde okunmaz.
  final theme = ThemeData(
    colorScheme: scheme,
    typography: base.typography,
    platform: base.platform,
    visualDensity: base.visualDensity,
    appBarTheme: AppBarTheme(
      backgroundColor: wood,
      foregroundColor: fg,
      surfaceTintColor: Colors.transparent,
      scrolledUnderElevation: 0,
      iconTheme: IconThemeData(color: fg),
      actionsIconTheme: IconThemeData(color: fg),
      titleTextStyle: base.textTheme.titleLarge?.copyWith(color: fg),
    ),
    floatingActionButtonTheme: FloatingActionButtonThemeData(
      backgroundColor: pill,
      foregroundColor: pillFg,
    ),
    popupMenuTheme: PopupMenuThemeData(color: scheme.surfaceContainerHigh),
  );
  // Uygulamanın teması gibi yerelleştirilir (yazı boyları birleştirilir);
  // yoksa iki tema arasındaki geçiş yazı stillerini karıştıramaz.
  return ThemeData.localize(
    theme,
    base.typography.geometryThemeFor(ScriptCategory.englishLike),
  );
}

/// Ahşap yüzey (üst çubuk, alt menü): tahtanın rengi ve damarları.
class ShelfWood extends StatelessWidget {
  const ShelfWood({super.key, required this.style, this.child});

  final ShelfStyle style;
  final Widget? child;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      gradient: LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          Color.lerp(style.plank[0], style.plank[1], 0.55)!,
          style.plank[1],
        ],
      ),
    ),
    child: style.grain == null
        ? child
        : CustomPaint(painter: _GrainPainter(style.grain!), child: child),
  );
}

String shelfThemeLabel(AppLocalizations l10n, ShelfTheme t) => switch (t) {
  ShelfTheme.walnut => l10n.themeWalnut,
  ShelfTheme.oak => l10n.themeOak,
  ShelfTheme.white => l10n.themeWhite,
  ShelfTheme.dark => l10n.themeDark,
};

/// Raf tahtası: tema renkleri, ahşapsa ince damarlar, altında gölge.
class ShelfPlank extends StatelessWidget {
  const ShelfPlank({super.key, required this.style});

  final ShelfStyle style;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      gradient: LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: style.plank,
        stops: const [0, 0.35, 1],
      ),
      boxShadow: [
        BoxShadow(
          color: Colors.black.withValues(alpha: 0.5 * style.shade),
          blurRadius: 8,
          offset: const Offset(0, 5),
        ),
      ],
    ),
    child: style.grain == null
        ? null
        : CustomPaint(painter: _GrainPainter(style.grain!)),
  );
}

/// Tahtada uzunlamasına, hafif dalgalı damarlar (her çizimde aynı).
class _GrainPainter extends CustomPainter {
  _GrainPainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final random = math.Random(7);
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.8;
    for (var i = 0; i < 9; i++) {
      final y = size.height * (0.1 + 0.85 * random.nextDouble());
      final amp = 0.6 + random.nextDouble() * 1.4;
      final wave = 40 + random.nextDouble() * 120;
      final phase = random.nextDouble() * math.pi * 2;
      final path = Path()..moveTo(0, y);
      for (var x = 0.0; x <= size.width; x += 6) {
        path.lineTo(x, y + amp * math.sin(x / wave + phase));
      }
      canvas.drawPath(path, paint);
    }
  }

  @override
  bool shouldRepaint(_GrainPainter old) => old.color != color;
}

/// Tema seçim penceresi: her tema küçük bir raf önizlemesiyle.
Future<ShelfTheme?> pickShelfTheme(BuildContext context, ShelfTheme current) {
  final l10n = AppLocalizations.of(context);
  return showModalBottomSheet<ShelfTheme>(
    context: context,
    builder: (context) => SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.only(bottom: 12, left: 4),
              child: Text(
                l10n.shelfTheme,
                style: Theme.of(context).textTheme.titleMedium,
              ),
            ),
            Row(
              children: [
                for (final t in ShelfTheme.values)
                  Expanded(
                    child: _ThemeSwatch(
                      key: ValueKey('shelf_theme_${t.name}'),
                      style: shelfStyle(t),
                      label: shelfThemeLabel(l10n, t),
                      selected: t == current,
                      onTap: () => Navigator.pop(context, t),
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    ),
  );
}

class _ThemeSwatch extends StatelessWidget {
  const _ThemeSwatch({
    super.key,
    required this.style,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final ShelfStyle style;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    const spines = [
      (Color(0xFF7B2D26), 0.8),
      (Color(0xFF1F4E5F), 0.95),
      (Color(0xFFB08D3C), 0.75),
      (Color(0xFF2E5E3A), 0.88),
    ];
    return GestureDetector(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.all(4),
        child: Column(
          children: [
            Container(
              height: 90,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: selected ? scheme.primary : scheme.outlineVariant,
                  width: selected ? 3 : 1,
                ),
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: style.wall,
                ),
              ),
              clipBehavior: Clip.antiAlias,
              child: Column(
                children: [
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 10),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          for (final (c, h) in spines)
                            Padding(
                              padding: const EdgeInsets.only(right: 2),
                              child: FractionallySizedBox(
                                heightFactor: h,
                                child: Container(width: 9, color: c),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                  SizedBox(height: 10, child: ShelfPlank(style: style)),
                  const SizedBox(height: 14),
                ],
              ),
            ),
            const SizedBox(height: 6),
            Text(label, style: Theme.of(context).textTheme.labelMedium),
          ],
        ),
      ),
    );
  }
}
