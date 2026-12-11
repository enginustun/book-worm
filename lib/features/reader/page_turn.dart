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
/// yeri: kenar parmakla birlikte gider. Kalkışın başında kenar ekranın
/// dışında kalır ([turnAngle]).
double turnedEdge(double t, double width) =>
    math.min(width, _edgeAt(turnAngle(t, width), width));

/// Açıyla dönen sayfanın sağ kenarının perspektifle ekrandaki yeri.
double _edgeAt(double a, double width) =>
    width * math.cos(a) / (1 - PageTurn._perspective * width * math.sin(a));

/// Sayfanın dönme açısı. Perspektifte kalkan sayfanın kenarı önce okura
/// yaklaşıp büyür (sin a = k'ya kadar dışa gider), sonra içe döner; kenar
/// parmağı izlesin diye açı içe dönen koldan ikiye bölerek bulunur. Bu kol
/// t = 0'da sıfırdan büyük bir açıda başladığından ilk %12'de açı sıfırdan
/// yumuşakça oraya çıkar (kenar o sırada ekranın dışında): geri çevirirken
/// sonda sayfanın birden düzleşip zıplaması böylece olmaz.
double turnAngle(double t, double width) {
  if (t <= 0) return 0;
  if (t >= 1) return math.pi / 2;
  final k = math.min(PageTurn._perspective * width, 0.99);
  final target = width * (1 - t);
  var lo = math.asin(k), hi = math.pi / 2;
  for (var i = 0; i < 24; i++) {
    final mid = (lo + hi) / 2;
    if (_edgeAt(mid, width) > target) {
      lo = mid;
    } else {
      hi = mid;
    }
  }
  final angle = (lo + hi) / 2;
  const lift = 0.12;
  if (t >= lift) return angle;
  final u = t / lift;
  return angle * u * u * (3 - 2 * u);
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
