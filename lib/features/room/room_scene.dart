import 'dart:ui';

import 'room_catalog.dart';

/// Odanın ölçüleri (metre). x sağa, y yukarı, z izleyiciye doğru; arka
/// duvar z = 0, zemin y = 0. Oda tek açıdan, tek kaçış noktalı perspektifle
/// görünür ([Proj]).
abstract final class Room {
  static const left = -1.75;
  static const right = 1.3;
  static const near = 3.3;
  static const ceiling = 2.7;

  /// Yere kadar uzanan pencere (z ve y aralığı); güneybatıya bakar. Sahne
  /// ekrana yatay çevrilmiş çizilir ([Proj.p]): dünyanın sağ duvarı ekranda solda.
  static const windowZ = (0.45, 2.3);
  static const windowY = (0.0, 2.42);

  /// Kitaplık: arka duvara dayalı, pencerenin solunda; ortası sabit, eni
  /// modele göre değişir. Yüksekliği raf sayısından çıkar ([CaseGeom]).
  static const caseCenter = 0.43;
  static const caseDepth = 0.34;
  static const caseBoard = 0.035;

  /// Kitaplık en çok bu kadar yükselir (tavan 2,7 m).
  static const caseCeiling = 2.5;

  /// Masa (arka duvar dibinde, solda).
  static const deskX = (-1.72, -0.62);
  static const deskTop = 0.76;

  /// Kitapların sırt yüzü bu derinlikte (ön kenarın biraz gerisi).
  static double get bookZ => caseDepth - 0.15;
}

/// Sahnenin ekrana izdüşümü. Sahne yüksekliği verilir; eni ondan çıkar.
class Proj {
  Proj(this.height)
    : f = height * 0.7,
      oy = height * 0.37,
      ox = height * 0.52,
      camX = -0.1,
      camY = 1.32,
      camZ = 4.3;

  /// Küçük bir eşyayı tek başına göstermek için (market önizlemesi).
  Proj.focus({
    required Size size,
    required double cx,
    required double cy,
    required double cz,
    required double span,
  }) : height = size.height,
       f = size.shortestSide / span * 2.55,
       // Eşyaya biraz yukarıdan bakılır; ortası yine ekranın ortasında.
       oy = size.height / 2 - size.shortestSide / span * 2.55 * 0.2,
       ox = size.width / 2,
       camX = cx,
       camY = cy + 0.6,
       camZ = cz + 3;

  Proj._raw(
    this.height,
    this.f,
    this.ox,
    this.oy,
    this.camX,
    this.camY,
    this.camZ,
  );

  /// Aynı görünüş, sahnedeki her şey ([dx], [dy], [dz]) kadar kaymış gibi.
  Proj shifted(double dx, double dy, double dz) =>
      Proj._raw(height, f, ox, oy, camX - dx, camY - dy, camZ - dz);

  /// Kitaplığın içi için: kamera yana kaymış sayılır, [zRef] düzleminde
  /// (kitapların durduğu yer) görüntü aynı kalır. Kitaplığın yan içi
  /// görünmez, tahtalar iki yandan simetrik görünür; böylece düz çizilen
  /// kitaplarla çelişmez.
  Proj recenteredX(double x, double zRef) => Proj._raw(
    height,
    f,
    ox - f * (x - camX) / (camZ - zRef),
    oy,
    x,
    camY,
    camZ,
  );

  final double height;
  final double f;
  final double ox;
  final double oy;

  /// Kameranın yeri (metre); oda görünümünde kaçış noktası bunun önünde.
  final double camX;
  final double camY;
  final double camZ;

  /// Sahnenin eni (ekrandan geniş; yana kaydırılır).
  double get width => height * 0.95;
  Size get size => Size(width, height);

  Offset p(double x, double y, double z) {
    final d = camZ - z;
    return Offset(ox - f * (x - camX) / d, oy - f * (y - camY) / d);
  }

  /// O derinlikte bir metrenin ekrandaki boyu.
  double scale(double z) => f / (camZ - z);

  /// Kaçış noktası.
  Offset get vanishing => Offset(ox, oy);

  /// Arka duvara paralel düz bir dikdörtgen.
  Rect rect(double x0, double y0, double x1, double y1, double z) =>
      Rect.fromPoints(p(x0, y0, z), p(x1, y1, z));

  Path quad(List<(double, double, double)> pts) {
    final path = Path();
    for (var i = 0; i < pts.length; i++) {
      final o = p(pts[i].$1, pts[i].$2, pts[i].$3);
      i == 0 ? path.moveTo(o.dx, o.dy) : path.lineTo(o.dx, o.dy);
    }
    return path..close();
  }
}

/// Kitaplığın bir gözü: iç alt ve üst yükseklik (metre).
typedef CaseRow = ({double bottom, double top});

/// Kitaplığın ölçüleri: raf ekranındaki her raf bir göz. Göz yüksekliği
/// 0,36 m; raf çoksa kitaplık modelin üst sınırına sığsın diye gözler
/// basıklaşır (en az 0,16 m), sonra tavana kadar uzar.
class CaseGeom {
  factory CaseGeom(int shelves, {CaseModel model = CaseModel.classic}) {
    final n = shelves < 1 ? 1 : shelves;
    const b = Room.caseBoard;
    final bottom = model.legs + b;
    double top(double h) => bottom + n * h + (n - 1) * b + b;
    var h = (model.maxTop - b - bottom - (n - 1) * b) / n;
    h = h > 0.36 ? 0.36 : (h < 0.16 ? 0.16 : h);
    if (top(h) > Room.caseCeiling) {
      h = (Room.caseCeiling - b - bottom - (n - 1) * b) / n;
    }
    final rows = [
      for (var i = 0; i < n; i++)
        // 0: en üst göz.
        (
          bottom: bottom + (n - 1 - i) * (h + b),
          top: bottom + (n - 1 - i) * (h + b) + h,
        ),
    ];
    final x0 = Room.caseCenter - model.width / 2;
    return CaseGeom._(model, rows, rows.first.top + b, x0, x0 + model.width);
  }

  CaseGeom._(this.model, this.rows, this.top, this.x0, this.x1);

  final CaseModel model;
  final List<CaseRow> rows;

  /// Kitaplığın üst yüzü.
  final double top;
  final double x0;
  final double x1;

  /// Zeminden (asılıysa asılma yerinden) ilk tahtanın altına yükseklik.
  double get legs => model.legs;

  double get innerWidth => x1 - x0 - 2 * Room.caseBoard;
  double get innerLeft => x0 + Room.caseBoard;
}
