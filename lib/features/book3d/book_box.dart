import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:vector_math/vector_math_64.dart' show Vector3;

/// Kitabın bir yüzü.
enum BookFace { front, back, spine, foreEdge, top, bottom }

/// Kitap kutusunun ölçüleri (mantıksal piksel): en, boy, kalınlık.
class BookSize {
  const BookSize(this.width, this.height, this.thickness);

  final double width;
  final double height;
  final double thickness;

  /// [height] boyunda, oranları verilen kitap.
  factory BookSize.fromRatios({
    required double height,
    required double widthRatio,
    required double thicknessRatio,
  }) => BookSize(height * widthRatio, height, height * thicknessRatio);

  Size faceSize(BookFace f) => switch (f) {
    BookFace.front || BookFace.back => Size(width, height),
    BookFace.spine || BookFace.foreEdge => Size(thickness, height),
    BookFace.top || BookFace.bottom => Size(width, thickness),
  };
}

/// Yüzün kutu merkezine göre yerleşimi. Görüntüleyici -z yönünde durur
/// (Flutter perspektifinde z büyüdükçe uzaklaşır); yüzün kendi dışa bakan
/// normali yerleşimden sonra hep (0, 0, -1) yönündeki vektördür.
Matrix4 facePlacement(BookFace f, BookSize s) => switch (f) {
  BookFace.front => Matrix4.translationValues(0, 0, -s.thickness / 2),
  BookFace.back => Matrix4.translationValues(
    0,
    0,
    s.thickness / 2,
  )..multiply(Matrix4.rotationY(math.pi)),
  BookFace.spine => Matrix4.translationValues(
    -s.width / 2,
    0,
    0,
  )..multiply(Matrix4.rotationY(math.pi / 2)),
  BookFace.foreEdge => Matrix4.translationValues(
    s.width / 2,
    0,
    0,
  )..multiply(Matrix4.rotationY(-math.pi / 2)),
  BookFace.top => Matrix4.translationValues(
    0,
    -s.height / 2,
    0,
  )..multiply(Matrix4.rotationX(-math.pi / 2)),
  BookFace.bottom => Matrix4.translationValues(
    0,
    s.height / 2,
    0,
  )..multiply(Matrix4.rotationX(math.pi / 2)),
};

/// Kutunun dönüşü: önce yatay (yaw, Y ekseni), sonra dikey (pitch, X).
Matrix4 bookRotation(double yaw, double pitch) =>
    Matrix4.rotationX(pitch)..multiply(Matrix4.rotationY(yaw));

/// Yüzü tam karşıdan gösteren dönüş (yaw, pitch).
(double, double) faceAngles(BookFace f) => switch (f) {
  BookFace.front => (0.0, 0.0),
  BookFace.back => (math.pi, 0.0),
  BookFace.spine => (-math.pi / 2, 0.0),
  BookFace.foreEdge => (math.pi / 2, 0.0),
  BookFace.top => (0.0, math.pi / 2),
  BookFace.bottom => (0.0, -math.pi / 2),
};

/// Kitabın köşegeni; perspektif gözü bunun [_eyeDistance] katı uzaktadır.
double _extentOf(BookSize s) => math.sqrt(
  s.width * s.width + s.height * s.height + s.thickness * s.thickness,
);
const _eyeDistance = 3;

/// Sırt tam karşıdan görünürken perspektifin onu büyütme oranı: sırt kitabın
/// ortasından yarım en kadar öndedir.
double spineZoom(BookSize s) =>
    1 / (1 - s.width / 2 / (_extentOf(s) * _eyeDistance));

/// Dönüşten sonra yüzün dışa bakan normali (birim vektör).
Vector3 faceNormal(Matrix4 placed) {
  final o = placed.transform3(Vector3.zero());
  return (placed.transform3(Vector3(0, 0, -1)) - o)..normalize();
}

/// Görünen yüzler, uzaktan yakına (çizim sırası). [perspective] Flutter
/// perspektif katsayısı: göz (0, 0, -1/perspective) noktasındadır. Bir yüz,
/// gözden yüzün merkezine giden doğrultuya karşı bakıyorsa görünür; yalnız
/// normalin z'sine bakmak perspektifte yanlış yüzü öne çıkarır (örn. göz
/// hizasının üstündeki üst kenar kapağın üstüne çizilir).
List<(BookFace, Matrix4)> visibleFaces(
  BookSize s,
  double yaw,
  double pitch, {
  double perspective = 0,
}) {
  final r = bookRotation(yaw, pitch);
  final eye = perspective > 0 ? Vector3(0, 0, -1 / perspective) : null;
  final faces = <(BookFace, Matrix4, double)>[];
  for (final f in BookFace.values) {
    final m = r.clone()..multiply(facePlacement(f, s));
    final center = m.transform3(Vector3.zero());
    final normal = faceNormal(m);
    final toward = eye == null
        ? normal.z
        : normal.dot(center - eye) / (center - eye).length;
    if (toward < -1e-3) faces.add((f, m, center.z));
  }
  faces.sort((a, b) => b.$3.compareTo(a.$3));
  return [for (final (f, m, _) in faces) (f, m)];
}

/// Işık sol üst önden gelir; yüzün aydınlığı 0 (karanlık) – 1.
double faceLight(Matrix4 placed) {
  final light = Vector3(-0.45, -0.55, -1)..normalize();
  return faceNormal(placed).dot(light).clamp(0.0, 1.0);
}

/// Altı yüzlü kitap kutusu. [faceBuilder] her yüzün içeriğini (yüz
/// boyutunda) çizer; ışık gölgesi üstüne eklenir.
class BookBox extends StatelessWidget {
  const BookBox({
    super.key,
    required this.size,
    required this.yaw,
    required this.pitch,
    required this.faceBuilder,
    this.perspective,
  });

  final BookSize size;
  final double yaw;
  final double pitch;
  final Widget Function(BuildContext, BookFace) faceBuilder;

  /// Verilmezse göz kitaptan, kitabın köşegeninin üç katı uzakta durur.
  final double? perspective;

  @override
  Widget build(BuildContext context) {
    final extent = _extentOf(size);
    final p = perspective ?? 1 / (extent * _eyeDistance);
    final view = Matrix4.identity()..setEntry(3, 2, p);
    return SizedBox.square(
      dimension: extent,
      child: Stack(
        clipBehavior: Clip.none,
        alignment: Alignment.center,
        children: [
          for (final (face, m) in visibleFaces(
            size,
            yaw,
            pitch,
            perspective: p,
          ))
            Transform(
              key: ValueKey(face),
              alignment: Alignment.center,
              transform: view.clone()..multiply(m),
              child: SizedBox.fromSize(
                size: size.faceSize(face),
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    faceBuilder(context, face),
                    IgnorePointer(
                      child: ColoredBox(
                        color: Colors.black.withAlpha(
                          ((1 - faceLight(m)) * 110).round(),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Sayfa kenarı: krem zemin üstünde sayfa yönünde ince çizgiler; iki
/// uçta kapak kartonu. [vertical] sayfalar dikey diziliyse (ön kenar).
class PageEdges extends StatelessWidget {
  const PageEdges({super.key, required this.vertical, required this.board});

  final bool vertical;
  final Color board;

  @override
  Widget build(BuildContext context) =>
      CustomPaint(painter: _PagesPainter(vertical, board));
}

class _PagesPainter extends CustomPainter {
  _PagesPainter(this.vertical, this.board);

  final bool vertical;
  final Color board;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(
      Offset.zero & size,
      Paint()..color = const Color(0xFFF3EAD7),
    );
    // Kalınlık doğrultusu: ön kenarda en (x), üst/altta boy (y).
    final depth = vertical ? size.width : size.height;
    final length = vertical ? size.height : size.width;
    final rnd = math.Random(7);
    final line = Paint()..strokeWidth = 0.6;
    for (var d = 2.0; d < depth - 2; d += 1.3) {
      line.color = Color.fromARGB(25 + rnd.nextInt(45), 120, 100, 70);
      if (vertical) {
        canvas.drawLine(Offset(d, 0), Offset(d, length), line);
      } else {
        canvas.drawLine(Offset(0, d), Offset(length, d), line);
      }
    }
    // Kapak kartonları.
    final b = Paint()..color = board;
    const t = 1.8;
    if (vertical) {
      canvas
        ..drawRect(Rect.fromLTWH(0, 0, t, length), b)
        ..drawRect(Rect.fromLTWH(depth - t, 0, t, length), b);
    } else {
      canvas
        ..drawRect(Rect.fromLTWH(0, 0, length, t), b)
        ..drawRect(Rect.fromLTWH(0, depth - t, length, t), b);
    }
  }

  @override
  bool shouldRepaint(_PagesPainter old) =>
      old.vertical != vertical || old.board != board;
}
