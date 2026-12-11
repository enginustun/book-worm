import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

/// Sayfa sayfa okumada kitap sayfası gibi çevirme: `PageView` sayfaları
/// kaydırmaz; o an çevrilen sayfa sol kenarı (sırt) üstünde okura doğru
/// kalkıp döner, altındaki sonraki sayfa yerinde durur ve açıldıkça görünür.
///
/// `PageView` sonraki sayfayı üste çizdiği için sonraki sayfa, çevrilen
/// sayfanın ekrandaki sağ kenarından itibaren kırpılır.
class PageTurn extends StatelessWidget {
  const PageTurn({
    super.key,
    required this.controller,
    required this.index,
    required this.background,
    required this.child,
  });

  final PageController controller;
  final int index;

  /// Sayfanın kâğıt rengi: çevrilen sayfa alttakini göstermesin.
  final Color background;
  final Widget child;

  /// Perspektif: sayfa kalkarken yakın kenarı büyür.
  static const _perspective = 0.0009;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) => AnimatedBuilder(
      animation: controller,
      child: ColoredBox(color: background, child: child),
      builder: (context, page) {
        final width = box.maxWidth;
        final p = controller.hasClients && controller.position.haveDimensions
            ? controller.page!
            : index.toDouble();
        final turning = p.floor();
        final t = p - turning;
        // PageView'in kaydırmasını geri al: sayfalar yerinde durur.
        final stay = Offset((p - index) * width, 0);
        final isTurning = index == turning;
        final isNext = index == turning + 1;
        // Ağaç her sayfada aynı kalır (sayfanın kaydırma yeri korunsun);
        // yalnızca açı ve kırpma değişir. Görünmeyen sayfalar tümüyle
        // kırpılır, dokunuş da almaz.
        final angle = isTurning ? turnAngle(t, width) : 0.0;
        final clipLeft = isTurning
            ? 0.0
            : isNext
            ? turnedEdge(t, width)
            : width;
        final shade = isTurning ? 0.25 * t : 0.0;
        final shadow = isNext && t > 0 && t < 1
            ? 0.28 * math.sin(t * math.pi)
            : 0.0;
        return Transform.translate(
          offset: stay,
          child: Transform(
            alignment: Alignment.centerLeft,
            transform: Matrix4.identity()
              ..setEntry(3, 2, angle == 0 ? 0.0 : _perspective)
              ..rotateY(angle),
            child: ClipRect(
              clipper: _FromLeft(clipLeft),
              child: Stack(
                fit: StackFit.expand,
                children: [
                  page!,
                  // Kalktıkça ışıktan uzaklaşır.
                  IgnorePointer(
                    child: ColoredBox(
                      color: Colors.black.withValues(alpha: shade),
                    ),
                  ),
                  // Çevrilen sayfanın alttakine düşen gölgesi.
                  Positioned(
                    left: clipLeft.clamp(0.0, width),
                    top: 0,
                    bottom: 0,
                    width: 36,
                    child: IgnorePointer(
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            colors: [
                              Colors.black.withValues(alpha: shadow),
                              Colors.transparent,
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    ),
  );
}

/// [t] kadar (0 düz, 1 bitti) çevrilen sayfanın sağ kenarının ekrandaki
/// yeri: kenar parmakla birlikte gider.
double turnedEdge(double t, double width) => width * (1 - t);

/// Sağ kenarı [turnedEdge] yerine düşüren dönme açısı (perspektifle kalkan
/// sayfa için ikiye bölerek bulunur).
double turnAngle(double t, double width) {
  if (t <= 0) return 0;
  if (t >= 1) return math.pi / 2;
  final target = turnedEdge(t, width);
  double edgeAt(double a) =>
      width * math.cos(a) / (1 - PageTurn._perspective * width * math.sin(a));
  var lo = 0.0, hi = math.pi / 2;
  for (var i = 0; i < 24; i++) {
    final mid = (lo + hi) / 2;
    if (edgeAt(mid) > target) {
      lo = mid;
    } else {
      hi = mid;
    }
  }
  return (lo + hi) / 2;
}

class _FromLeft extends CustomClipper<Rect> {
  const _FromLeft(this.left);

  final double left;

  @override
  Rect getClip(Size size) =>
      Rect.fromLTRB(left.clamp(0, size.width), 0, size.width, size.height);

  @override
  bool shouldReclip(_FromLeft old) => old.left != left;
}
