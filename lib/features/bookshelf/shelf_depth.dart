import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/db/database.dart';
import '../../widgets/book_spine.dart';

/// Rafta dik duran bir kitabın "kalınlık kabuğu": kitabı hafif perspektifle
/// gösteren iki ek yüz (üstten sayfalar, yandan kapak). Yalnız çizimdir;
/// yerleşim, devrilme, yığma ve dokunma alanları kitabın düz sırt dikdörtgeniyle
/// çalışmaya devam eder.
///
/// Dört değer, sırtın dört köşesinin kitabın arkasına doğru ekrandaki
/// kayması (raf pikseli): sol üst, sağ üst, sol alt, sağ alt.
class ShelfDepth {
  const ShelfDepth(this.tl, this.tr, this.bl, this.br);

  final Offset tl;
  final Offset tr;
  final Offset bl;
  final Offset br;

  /// Üst yüz görünür mü (kitabın üstü göz hizasının altında).
  bool get seesTop => tl.dy < -0.5 && tr.dy < -0.5;

  /// Görünen yan: -1 sol, 1 sağ, 0 yok (kitap kameranın önünde).
  int get side {
    if (tl.dx.abs() < 0.6) return 0;
    // Arka kenar sağa kayıyorsa kitap kameranın solundadır: sağ yüzü görünür.
    return tl.dx > 0 ? 1 : -1;
  }
}

/// Rafta yatan kitabın üst kapağı: sırtın üstünde, arkaya doğru uzanan yüz.
/// Kutunun alt kenarı sırtın üst kenarıdır.
class LyingTop extends ConsumerWidget {
  const LyingTop({super.key, required this.book, required this.depth});

  final Book book;
  final ShelfDepth depth;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cover =
        ref.watch(coverColorProvider(book.coverPath)).value ??
        fallbackBookColor(book.id);
    return CustomPaint(painter: _LyingTopPainter(depth, cover));
  }
}

class _LyingTopPainter extends CustomPainter {
  _LyingTopPainter(this.depth, this.cover);

  final ShelfDepth depth;
  final Color cover;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height;
    final path = Path()
      ..moveTo(0, h)
      ..lineTo(w, h)
      ..lineTo(w + depth.tr.dx, h + depth.tr.dy)
      ..lineTo(depth.tl.dx, h + depth.tl.dy)
      ..close();
    final col = Color.lerp(cover, const Color(0xFFFFFFFF), 0.08)!;
    canvas.drawPath(path, Paint()..color = col);
    // Ön kenara doğru hafif koyulaşma (cilt payı) ve ince kenar çizgisi.
    canvas.drawPath(
      path,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.bottomCenter,
          end: Alignment.topCenter,
          colors: const [Color(0x33000000), Color(0x00000000)],
        ).createShader(path.getBounds()),
    );
    canvas.drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.6
        ..color = Color.lerp(cover, const Color(0xFF000000), 0.35)!,
    );
  }

  @override
  bool shouldRepaint(_LyingTopPainter old) =>
      old.depth != depth || old.cover != cover;
}

/// Odadaki rafın kalınlık hesabı. [depthPx]: verilirse kitabın derinliği (raf
/// pikseli); yoksa boyunun yüzde 60'ı. Yatık kitapta [height] yığının üstüdür.
typedef ShelfDepthOf = ShelfDepth? Function(
  int shelf,
  double x,
  double width,
  double height, {
  double? depthPx,
});

/// Sırtın arkasına kalınlık yüzlerini çizer (sırtın altında kalır).
class ShelfDepthSkin extends ConsumerWidget {
  const ShelfDepthSkin({
    super.key,
    required this.book,
    required this.depth,
    required this.width,
    required this.height,
    required this.child,
  });

  final Book book;
  final ShelfDepth depth;
  final double width;
  final double height;
  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cover =
        ref.watch(coverColorProvider(book.coverPath)).value ??
        fallbackBookColor(book.id);
    return Stack(
      clipBehavior: Clip.none,
      children: [
        Positioned.fill(
          child: IgnorePointer(
            child: CustomPaint(
              painter: _DepthPainter(depth, Size(width, height), cover),
            ),
          ),
        ),
        child,
      ],
    );
  }
}

class _DepthPainter extends CustomPainter {
  _DepthPainter(this.depth, this.box, this.cover);

  final ShelfDepth depth;
  final Size box;
  final Color cover;

  @override
  void paint(Canvas canvas, Size size) {
    final w = box.width, h = box.height;
    final tl = Offset.zero, tr = Offset(w, 0);
    final bl = Offset(0, h), br = Offset(w, h);
    Path quad(Offset a, Offset b, Offset c, Offset d) => Path()
      ..moveTo(a.dx, a.dy)
      ..lineTo(b.dx, b.dy)
      ..lineTo(c.dx, c.dy)
      ..lineTo(d.dx, d.dy)
      ..close();

    // Yan yüz önce: üst yüz köşede onun üstüne biner.
    final side = depth.side;
    if (side != 0) {
      final (f0, f1, b0, b1) = side > 0
          ? (tr, br, tr + depth.tr, br + depth.br)
          : (tl, bl, tl + depth.tl, bl + depth.bl);
      final path = quad(f0, f1, b1, b0);
      final color = Color.lerp(cover, const Color(0xFF000000), 0.22)!;
      canvas.drawPath(path, Paint()..color = color);
      // Kapağın kenarına doğru hafif koyulaşma.
      canvas.drawPath(
        path,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.centerLeft,
            end: Alignment.centerRight,
            colors: side > 0
                ? const [Color(0x00000000), Color(0x33000000)]
                : const [Color(0x33000000), Color(0x00000000)],
          ).createShader(path.getBounds()),
      );
    }
    if (depth.seesTop) {
      final path = quad(tl, tr, tr + depth.tr, tl + depth.tl);
      canvas.drawPath(path, Paint()..color = const Color(0xFFE6DAC0));
      // Sayfa kenarı çizgileri: arka kenara paralel ince çizgiler.
      final line = Paint()
        ..color = const Color(0x22000000)
        ..strokeWidth = 0.5;
      for (final t in const [0.3, 0.55, 0.8]) {
        canvas.drawLine(
          Offset.lerp(tl, tl + depth.tl, t)!,
          Offset.lerp(tr, tr + depth.tr, t)!,
          line,
        );
      }
      // Kapak kalınlığı: üst yüzün iki ucunda koyu şerit.
      final edge = Paint()
        ..color = Color.lerp(cover, const Color(0xFF000000), 0.2)!;
      canvas.drawLine(tl, tl + depth.tl, edge..strokeWidth = 1);
      canvas.drawLine(tr, tr + depth.tr, edge);
    }
  }

  @override
  bool shouldRepaint(_DepthPainter old) =>
      old.depth != depth || old.cover != cover || old.box != box;
}
