import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../core/settings/app_settings.dart';
import '../bookshelf/shelf_theme.dart';
import 'room_catalog.dart';
import 'room_scene.dart';
import 'room_spots.dart';
import 'sun.dart';

/// Odanın bir anı: ışık, eşyaların yerleri, raf ahşabı ve saat (duvar
/// saati için).
class RoomLook {
  const RoomLook({
    required this.light,
    required this.layout,
    required this.wood,
    required this.time,
  });

  final RoomLight light;
  final RoomLayout layout;
  final ShelfStyle wood;
  final DateTime time;

  CaseGeom get geom => layout.geom;

  bool has(DecorItem i) => layout.has(i);

  /// Kitaplığın içine düşen lamba ışığı (0-1+).
  double get caseLamp {
    final lamp = layout.spotOf(DecorItem.floorLamp)?.id;
    return 0.5 +
        (has(DecorItem.shelfLights) ? 0.85 : 0) +
        (lamp == 'floorCorner' || lamp == 'floorWindow' ? 0.3 : 0);
  }

  @override
  bool operator ==(Object other) =>
      other is RoomLook &&
      other.light.sun == light.sun &&
      other.light.lamps == light.lamps &&
      other.light.power == light.power &&
      other.layout.state.encode() == layout.state.encode() &&
      other.geom.rows.length == geom.rows.length &&
      other.layout.booksWidth == layout.booksWidth &&
      other.wood == wood &&
      other.time.minute == time.minute &&
      other.time.hour == time.hour;

  @override
  int get hashCode => Object.hash(light.sun, light.lamps, wood, time.minute);
}

/// Bir eşyanın asıl çizildiği yer; başka bir yere konunca o kadar kaydırılır.
(double, double, double) _home(DecorItem i) => switch (i.kind) {
  DecorKind.floor =>
    i == DecorItem.floorLamp ? (-0.36, 0, 0.25) : (1.07, 0, 0.36),
  DecorKind.seat => (-0.95, 0, 1.675),
  DecorKind.chandelier => (chandelierX, 0, chandelierZ),
  DecorKind.wall => (-1.15, 1.72, 0.012),
  _ => (0, 0, 0),
};

/// Yerdeki eşya ön katmanda mı (kitaplığın önünde).
bool _inFront(Spot s) => s.z > 0.6;

/// Kitapların arkasında kalan her şey: duvarlar, pencere, zemin, duvar
/// eşyaları, masa, bitkiler ve kitaplığın kendisi.
class RoomBackPainter extends CustomPainter {
  RoomBackPainter(this.proj, this.look);

  final Proj proj;
  final RoomLook look;

  @override
  void paint(Canvas canvas, Size size) {
    final d = _Draw(canvas, proj, look);
    final layout = look.layout;
    d.shell();
    for (final (i, _) in layout.placedOf(DecorKind.rug)) {
      d.rug(warm: i == DecorItem.rugWarm);
    }
    d.sunPatch();
    d.washes();
    for (final (i, s) in layout.placedOf(DecorKind.wall)) {
      d.item(i, s);
    }
    if (look.has(DecorItem.fairyLights)) d.fairyLights();
    if (look.has(DecorItem.desk)) d.desk();
    for (final (i, _) in layout.placedOf(DecorKind.window)) {
      i == DecorItem.curtains ? d.curtains() : d.blinds();
    }
    for (final (i, s) in layout.placedOf(DecorKind.floor)) {
      if (!_inFront(s)) d.item(i, s);
    }
    d.bookcase();
    for (final (i, s) in layout.placedOf(DecorKind.small)) {
      // Rafa konanlar kitap gibi raf öğesidir (ShelfDecorSprite).
      if (s.id != shelfSpot) d.item(i, s);
    }
  }

  @override
  bool shouldRepaint(RoomBackPainter old) =>
      old.look != look || old.proj.height != proj.height;
}

/// Kitapların önünde kalanlar: gözlerdeki süsler, öndeki eşyalar, ışıklar.
class RoomFrontPainter extends CustomPainter {
  RoomFrontPainter(this.proj, this.look);

  final Proj proj;
  final RoomLook look;

  @override
  void paint(Canvas canvas, Size size) {
    final d = _Draw(canvas, proj, look);
    final layout = look.layout;
    d.boardFronts();
    d.bookends();
    if (look.has(DecorItem.shelfLights)) d.shelfLights();
    final front = [
      for (final k in [DecorKind.floor, DecorKind.seat])
        for (final e in layout.placedOf(k))
          if (_inFront(e.$2)) e,
    ]..sort((a, b) => a.$2.z.compareTo(b.$2.z));
    for (final (i, s) in front) {
      d.item(i, s);
    }
    d.sunBeam();
    d.ceilingLight();
    d.glows();
  }

  @override
  bool shouldRepaint(RoomFrontPainter old) =>
      old.look != look || old.proj.height != proj.height;
}

/// Kitaplık renginin ahşap/boya görünümü.
ShelfStyle finishStyle(CaseFinish f) => switch (f) {
  CaseFinish.oak => shelfStyle(ShelfTheme.oak),
  CaseFinish.walnut => shelfStyle(ShelfTheme.walnut),
  CaseFinish.white => shelfStyle(ShelfTheme.white),
  CaseFinish.black => const ShelfStyle(
    wall: [Color(0xFF26282B), Color(0xFF1A1B1D)],
    plank: [Color(0xFF3B3D42), Color(0xFF2A2C30), Color(0xFF17181A)],
    grain: null,
    shade: 1,
  ),
  CaseFinish.sage => const ShelfStyle(
    wall: [Color(0xFF8FA58A), Color(0xFF7C9378)],
    plank: [Color(0xFFB4C7AE), Color(0xFF93AB8D), Color(0xFF6F8769)],
    grain: null,
    shade: 0.6,
  ),
  CaseFinish.navy => const ShelfStyle(
    wall: [Color(0xFF2C3E5C), Color(0xFF22304A)],
    plank: [Color(0xFF4A6286), Color(0xFF354C70), Color(0xFF243752)],
    grain: null,
    shade: 0.9,
  ),
  CaseFinish.rose => const ShelfStyle(
    wall: [Color(0xFFE4BFC0), Color(0xFFD4A9AB)],
    plank: [Color(0xFFF3D5D3), Color(0xFFE2B5B4), Color(0xFFC48F90)],
    grain: null,
    shade: 0.6,
  ),
};

/// Marketteki küçük önizleme: eşya gündüz ışığında, tek başına.
class DecorThumbPainter extends CustomPainter {
  DecorThumbPainter(this.item, this.wood);

  final DecorItem item;
  final ShelfStyle wood;

  @override
  void paint(Canvas canvas, Size size) {
    final (x, y, z, span) = _focus(item);
    final proj = Proj.focus(size: size, cx: x, cy: y, cz: z, span: span);
    final geom = CaseGeom(5);
    final spot = legacySpot(item)!;
    final state = RoomState(
      owned: {item, DecorItem.desk},
      placed: {item: item.kind == DecorKind.small ? 'top1' : spot},
    );
    final look = RoomLook(
      light: RoomLight.at((elevation: 45, azimuth: 180), lamps: true),
      layout: RoomLayout(state, geom, 0.4),
      wood: wood,
      time: DateTime(2026, 1, 1, 10, 10),
    );
    final d = _Draw(canvas, proj, look);
    canvas.clipRect(Offset.zero & size);
    switch (item) {
      case DecorItem.desk:
        d.desk();
      case DecorItem.rugWarm:
        d.rug(warm: true);
      case DecorItem.rugBlue:
        d.rug(warm: false);
      case DecorItem.curtains:
        d.window(thumb: true);
        d.curtains();
      case DecorItem.blinds:
        d.window(thumb: true);
        d.blinds();
      case DecorItem.shelfLights:
        d.bookcase();
        d.shelfLights();
      case DecorItem.fairyLights:
        d.fairyLights();
      case DecorItem.chandCrystal ||
          DecorItem.chandGlobes ||
          DecorItem.chandSputnik ||
          DecorItem.chandLantern ||
          DecorItem.chandRing ||
          DecorItem.chandRattan ||
          DecorItem.chandLinear ||
          DecorItem.chandCluster ||
          DecorItem.chandDrum ||
          DecorItem.chandCage:
        d.chandelier(item);
      default:
        d.item(item, look.layout.spotOf(item)!);
    }
    d.glows();
  }

  @override
  bool shouldRepaint(DecorThumbPainter old) =>
      old.item != item || old.wood != wood;
}

/// Marketteki zemin önizlemesi: kaplamanın bir parçası, üstten hafif eğik.
class FloorThumbPainter extends CustomPainter {
  FloorThumbPainter(this.style);

  final FloorStyle style;

  @override
  void paint(Canvas canvas, Size size) {
    final proj = Proj.focus(size: size, cx: 0, cy: 0, cz: 1, span: 1.5);
    final look = RoomLook(
      light: RoomLight.at((elevation: 45, azimuth: 225), lamps: false),
      layout: RoomLayout(const RoomState(), CaseGeom(3), 0),
      wood: shelfStyle(ShelfTheme.oak),
      time: DateTime(2026, 1, 1, 12),
    );
    canvas.clipRect(Offset.zero & size);
    _Draw(
      canvas,
      proj,
      look,
    ).floorSurface(style, x0: -1.2, x1: 1.2, z0: -0.5, z1: 2.5);
  }

  @override
  bool shouldRepaint(FloorThumbPainter old) => old.style != style;
}

/// Marketteki kitaplık önizlemesi: boş kitaplık, birkaç kitapla.
class CaseThumbPainter extends CustomPainter {
  CaseThumbPainter(this.model, this.finish);

  final CaseModel model;
  final CaseFinish finish;

  @override
  void paint(Canvas canvas, Size size) {
    final rows = switch (model) {
      CaseModel.short => 2,
      CaseModel.wall => 2,
      CaseModel.tall => 6,
      _ => 4,
    };
    final geom = CaseGeom(rows, model: model);
    final h = geom.top - geom.legs;
    final span = math.max(h, geom.x1 - geom.x0) * 1.15;
    final proj = Proj.focus(
      size: size,
      cx: Room.caseCenter,
      cy: (geom.top + geom.legs) / 2 - 0.6,
      cz: 0.2,
      span: span,
    );
    final look = RoomLook(
      light: RoomLight.at((elevation: 45, azimuth: 180), lamps: false),
      layout: RoomLayout(const RoomState(), geom, 0),
      wood: finishStyle(finish),
      time: DateTime(2026, 1, 1, 10, 10),
    );
    canvas.clipRect(Offset.zero & size);
    final d = _Draw(canvas, proj, look);
    // Duvar rafı ve cam için arkada duvar rengi.
    canvas.drawRect(
      Offset.zero & size,
      Paint()..color = const Color(0xFFCDBDA8),
    );
    d.bookcase();
    // Birkaç kitap sırtı.
    final rnd = math.Random(3);
    const cols = [
      Color(0xFF7B2D26),
      Color(0xFF1F4E5F),
      Color(0xFFD9C7A6),
      Color(0xFF4E6B3A),
      Color(0xFF8A5A2B),
    ];
    for (final row in geom.rows.take(2)) {
      var x = geom.innerLeft + 0.03;
      for (var i = 0; i < 5; i++) {
        final w = 0.03 + rnd.nextDouble() * 0.02;
        final bh = 0.2 + rnd.nextDouble() * 0.1;
        d.flat(
          x,
          row.bottom,
          x + w,
          row.bottom + bh,
          Room.bookZ,
          cols[i],
          lamp: 0.3,
        );
        x += w + 0.003;
      }
    }
  }

  @override
  bool shouldRepaint(CaseThumbPainter old) =>
      old.model != model || old.finish != finish;
}

/// Rafta kitap gibi duran süs: kutusunu doldurur, tabanı kutunun altında.
/// Işığı raf renklendirir (kitaplar gibi), burada gün ışığında çizilir.
class ShelfDecorSprite extends StatelessWidget {
  const ShelfDecorSprite({
    super.key,
    required this.item,
    required this.wood,
    required this.width,
    required this.height,
    this.elevation = 2,
  });

  final DecorItem item;
  final ShelfStyle wood;
  final double width;
  final double height;
  final double elevation;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: width,
    height: height,
    child: CustomPaint(painter: _ShelfDecorPainter(item, wood)),
  );
}

class _ShelfDecorPainter extends CustomPainter {
  _ShelfDecorPainter(this.item, this.wood);

  final DecorItem item;
  final ShelfStyle wood;

  @override
  void paint(Canvas canvas, Size size) {
    final (_, h) = item.shelfSize;
    // Eşya yüksekliği h metre; kutu yüksekliğine oturacak ölçek.
    // Çizimler öğenin kutusundan farklı büyüklükte; her biri kutusuna oturur.
    final fit = switch (item) {
      DecorItem.shell => 2.4,
      DecorItem.tableClock => 1.7,
      DecorItem.trailingPlant => 1.5,
      _ => 1.3,
    };
    final span = h * fit * size.shortestSide / size.height;
    final proj = Proj.focus(size: size, cx: 0, cy: h / 2, cz: 0.2, span: span);
    final spot = Spot(shelfSpot, DecorKind.small, 0, 0, 0.2);
    final look = RoomLook(
      light: RoomLight.at((elevation: 45, azimuth: 180), lamps: false),
      layout: RoomLayout(const RoomState(), CaseGeom(3), 0),
      wood: wood,
      time: DateTime(2026, 1, 1, 10, 10),
    );
    _Draw(canvas, proj, look).item(item, spot);
  }

  @override
  bool shouldRepaint(_ShelfDecorPainter old) =>
      old.item != item || old.wood != wood;
}

/// Önizlemede eşyanın ortası ve kaplayacağı alan (metre).
(double, double, double, double) _focus(DecorItem i) {
  final top = CaseGeom(5).top;
  return switch (i) {
    DecorItem.desk => (-1.16, 0.45, 0.3, 1.3),
    DecorItem.armchair => (-0.95, 0.45, 1.65, 1.05),
    DecorItem.floorLamp => (-0.32, 0.85, 0.25, 1.9),
    DecorItem.monstera => (1.08, 0.6, 0.35, 1.3),
    DecorItem.ficus => (1.08, 0.75, 0.35, 1.6),
    DecorItem.rugWarm || DecorItem.rugBlue => (-0.2, 0.0, 1.5, 2.2),
    DecorItem.curtains || DecorItem.blinds => (Room.right, 1.3, 1.4, 2.9),
    DecorItem.poster => (-1.15, 1.7, 0.0, 0.9),
    DecorItem.wallClock => (-1.15, 1.72, 0.0, 0.5),
    DecorItem.trailingPlant => (0.43, top - 0.05, 0.17, 0.6),
    DecorItem.globe => (0.43, top + 0.17, 0.17, 0.45),
    DecorItem.deskLamp => (0.55, top + 0.22, 0.17, 0.6),
    DecorItem.smallPlant ||
    DecorItem.shell ||
    DecorItem.tableClock => (0.43, top + 0.1, 0.17, 0.35),
    DecorItem.shelfLights => (0.43, 1.1, 0.2, 2.3),
    DecorItem.fairyLights => (-0.9, 2.45, 0.0, 1.9),
    _ => (chandelierX, 2.2, chandelierZ, 0.95),
  };
}

/// Güneşin pencereye göre yatay açısı (radyan; 0: tam karşıdan). Oda
/// biraz masal: pencere sabahtan akşama güneş alsın diye açı daraltılır.
double windowAngle(double azimuth) =>
    sunOffWindow(azimuth) * 0.6 * math.pi / 180;

/// Güneşin pencerenin dik doğrultusundan (güneybatı, 225°) yatay sapması
/// (derece, -180..180). Pencere güneybatıya bakar: güneş akşama doğru
/// önünden geçer, sabah arkada kalır.
double sunOffWindow(double azimuth) => ((azimuth - 225 + 540) % 360) - 180;

typedef _V = (double, double, double);

class _Draw {
  _Draw(this.c, this.p, this.look, {this.caseView = false});

  /// Kitaplığın içi için ortalanmış bakış (bkz. [Proj.recenteredX]).
  final bool caseView;

  _Draw get _inCase => caseView
      ? this
      : _Draw(
          c,
          p.recenteredX(Room.caseCenter, Room.bookZ),
          look,
          caseView: true,
        );

  final Canvas c;
  final Proj p;
  final RoomLook look;

  RoomLight get l => look.light;

  /// [i] eşyasını [s] yerine çizer.
  void item(DecorItem i, Spot s) {
    final (hx, hy, hz) = _home(i);
    final d = _Draw(c, p.shifted(s.x - hx, s.y - hy, s.z - hz), look);
    final inCase = s.id == shelfSpot;
    switch (i) {
      case DecorItem.floorLamp:
        d.floorLamp();
      case DecorItem.monstera:
        d.monstera();
      case DecorItem.ficus:
        d.ficus();
      case DecorItem.armchair:
        d.armchair();
      case DecorItem.poster:
        d.poster();
      case DecorItem.wallClock:
        d.wallClock();
      case DecorItem.deskLamp:
        d.deskLamp(inCase: inCase);
      case DecorItem.trailingPlant:
        d.trailingPlant(inCase: inCase);
      case DecorItem.globe:
        d.globe(inCase: inCase);
      case DecorItem.smallPlant:
        d.smallPlant(inCase: inCase);
      case DecorItem.shell:
        d.shell2(inCase: inCase);
      case DecorItem.tableClock:
        d.tableClock(inCase: inCase);
      default:
    }
  }

  Paint _fill(Color base, {double lamp = 0, double alpha = 1}) =>
      Paint()..color = l.shade(base, lamp: lamp).withValues(alpha: alpha);

  void poly(List<_V> pts, Color base, {double lamp = 0, double alpha = 1}) =>
      c.drawPath(p.quad(pts), _fill(base, lamp: lamp, alpha: alpha));

  /// Arka duvara paralel düz dikdörtgen.
  void flat(
    double x0,
    double y0,
    double x1,
    double y1,
    double z,
    Color base, {
    double lamp = 0,
    double radius = 0,
    double alpha = 1,
  }) {
    final r = p.rect(x0, y0, x1, y1, z);
    c.drawRRect(
      RRect.fromRectAndRadius(r, Radius.circular(radius * p.scale(z))),
      _fill(base, lamp: lamp, alpha: alpha),
    );
  }

  /// Yatay (zemine paralel) dikdörtgen.
  void level(
    double x0,
    double x1,
    double y,
    double z0,
    double z1,
    Color base, {
    double lamp = 0,
    double alpha = 1,
  }) => poly(
    [(x0, y, z0), (x1, y, z0), (x1, y, z1), (x0, y, z1)],
    base,
    lamp: lamp,
    alpha: alpha,
  );

  /// Yerde duran silindirin (saksı, ayak) yandan görünüşü.
  void cylinder(
    double x,
    double y0,
    double y1,
    double z,
    double r0,
    double r1,
    Color base, {
    double lamp = 0,
    Color? top,
  }) {
    final s0 = p.scale(z);
    final b = p.p(x, y0, z);
    final t = p.p(x, y1, z);
    final ry0 = r0 * s0 * 0.22;
    final ry1 = r1 * s0 * 0.22;
    final path = Path()
      ..moveTo(t.dx - r1 * s0, t.dy)
      ..lineTo(b.dx - r0 * s0, b.dy)
      ..arcToPoint(
        Offset(b.dx + r0 * s0, b.dy),
        radius: Radius.elliptical(r0 * s0, ry0),
        clockwise: false,
      )
      ..lineTo(t.dx + r1 * s0, t.dy)
      ..close();
    final col = l.shade(base, lamp: lamp);
    c.drawPath(
      path,
      Paint()
        ..shader =
            LinearGradient(
              colors: [
                Color.lerp(col, Colors.black, 0.25)!,
                col,
                Color.lerp(col, Colors.white, 0.08)!,
                Color.lerp(col, Colors.black, 0.35)!,
              ],
              stops: const [0, 0.35, 0.55, 1],
            ).createShader(
              Rect.fromLTRB(b.dx - r0 * s0, t.dy, b.dx + r0 * s0, b.dy),
            ),
    );
    // Üst ağız göz hizasının altındaysa görünür.
    if (y1 < p.camY) {
      c.drawOval(
        Rect.fromCenter(center: t, width: r1 * s0 * 2, height: ry1 * 2),
        Paint()
          ..color = l.shade(
            top ?? Color.lerp(base, Colors.black, 0.4)!,
            lamp: lamp,
          ),
      );
    }
  }

  // ---------------------------------------------------------------- oda

  void shell() {
    const L = Room.left, R = Room.right, N = Room.near, C = Room.ceiling;
    // Tavan, yan duvarlar, arka duvar.
    poly(
      [(L, C, 0), (R, C, 0), (R, C, N), (L, C, N)],
      const Color(0xFFE7E0D6),
      lamp: 0.12,
    );
    poly(
      [(L, 0, 0), (L, C, 0), (L, C, N), (L, 0, N)],
      const Color(0xFFBFAF9C),
      lamp: 0.12,
    );
    final back = p.rect(L, 0, R, C, 0);
    final wall = l.shade(const Color(0xFFCDBDA8), lamp: 0.12);
    c.drawRect(
      back,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color.lerp(wall, Colors.black, 0.08)!, wall],
        ).createShader(back),
    );
    // Sıva dokusu: büyük, silik lekeler.
    final rnd = math.Random(7);
    for (var i = 0; i < 26; i++) {
      final o = Offset(
        back.left + rnd.nextDouble() * back.width,
        back.top + rnd.nextDouble() * back.height,
      );
      final r = back.width * (0.04 + rnd.nextDouble() * 0.1);
      final dark = rnd.nextBool();
      c.drawCircle(
        o,
        r,
        Paint()
          ..shader = RadialGradient(
            colors: [
              (dark ? Colors.black : Colors.white).withValues(alpha: 0.05),
              Colors.transparent,
            ],
          ).createShader(Rect.fromCircle(center: o, radius: r)),
      );
    }
    window();
    floorSurface(look.layout.state.floor);
    crown();
    // Süpürgelikler.
    flat(L, 0, R, 0.09, 0.002, const Color(0xFFEDE5D9), lamp: 0.12);
    poly(
      [
        (R - 0.002, 0, 0),
        (R - 0.002, 0.09, 0),
        (R - 0.002, 0.09, N),
        (R - 0.002, 0, N),
      ],
      const Color(0xFFE4DBCD),
      lamp: 0.12,
    );
    poly(
      [
        (L + 0.002, 0, 0),
        (L + 0.002, 0.09, 0),
        (L + 0.002, 0.09, N),
        (L + 0.002, 0, N),
      ],
      const Color(0xFFD7CCBD),
      lamp: 0.12,
    );
  }

  /// Zemin kaplaması: seçilen stile göre parke ya da fayans.
  void floorSurface(
    FloorStyle style, {
    double x0 = Room.left,
    double x1 = Room.right,
    double z0 = 0,
    double z1 = Room.near,
  }) {
    final area = p.quad([(x0, 0, z0), (x1, 0, z0), (x1, 0, z1), (x0, 0, z1)]);
    c.drawPath(area, _fill(style.base, lamp: 0.12));
    c.save();
    c.clipPath(area);
    final grout = l.shade(style.line).withValues(alpha: 0.55);
    final line = Paint()
      ..color = grout
      ..strokeWidth = 0.6;
    switch (style) {
      case FloorStyle.oak || FloorStyle.walnut:
        const plank = 0.17;
        var i = 0;
        for (var x = x0; x < x1; x += plank, i++) {
          final v = math.Random(i * 31 + 5).nextDouble();
          poly(
            [(x, 0, z0), (x + plank, 0, z0), (x + plank, 0, z1), (x, 0, z1)],
            Color.lerp(style.base, style.alt, v)!,
            lamp: 0.12,
          );
          c.drawLine(p.p(x, 0, z0), p.p(x, 0, z1), line);
          final r = math.Random(i * 7 + 1);
          for (
            var z = z0 + r.nextDouble() * 0.9;
            z < z1;
            z += 0.7 + r.nextDouble()
          ) {
            c.drawLine(p.p(x, 0, z), p.p(x + plank, 0, z), line);
          }
        }
      case FloorStyle.herringbone:
        const w = 0.16, t = 0.1;
        var k = 0;
        for (var x = x0; x < x1; x += w, k++) {
          var j = 0;
          for (var z = z0 - w; z < z1; z += t, j++) {
            final v = math.Random(k * 97 + j * 13).nextDouble();
            final up = k.isEven;
            final a = up ? z : z + w, b = up ? z + w : z;
            final path = [
              (x, 0.0, a),
              (x + w, 0.0, b),
              (x + w, 0.0, b + t),
              (x, 0.0, a + t),
            ];
            poly(path, Color.lerp(style.base, style.alt, v)!, lamp: 0.12);
            c.drawPath(
              p.quad(path),
              Paint()
                ..style = PaintingStyle.stroke
                ..color = grout
                ..strokeWidth = 0.4,
            );
          }
        }
      case FloorStyle.greyTile ||
          FloorStyle.marble ||
          FloorStyle.checker ||
          FloorStyle.terracotta:
        final size = switch (style) {
          FloorStyle.marble => 0.6,
          FloorStyle.terracotta => 0.3,
          _ => 0.4,
        };
        var i = 0;
        for (var x = x0; x < x1; x += size, i++) {
          var j = 0;
          for (var z = z0; z < z1; z += size, j++) {
            final v = math.Random(i * 53 + j * 17).nextDouble();
            final col = style == FloorStyle.checker
                ? ((i + j).isEven ? style.base : style.alt)
                : Color.lerp(style.base, style.alt, v * 0.8)!;
            final q = [
              (x, 0.0, z),
              (x + size, 0.0, z),
              (x + size, 0.0, z + size),
              (x, 0.0, z + size),
            ];
            poly(q, col, lamp: 0.12);
            c.drawPath(
              p.quad(q),
              Paint()
                ..style = PaintingStyle.stroke
                ..color = grout
                ..strokeWidth = 0.9,
            );
            if (style == FloorStyle.marble && v > 0.4) {
              // Damar: tek ince çizgi.
              c.drawLine(
                p.p(x + size * 0.1, 0, z + size * (0.2 + v * 0.5)),
                p.p(x + size * 0.9, 0, z + size * (0.7 - v * 0.4)),
                Paint()
                  ..color = l
                      .shade(const Color(0xFF9AA3AE))
                      .withValues(alpha: 0.35)
                  ..strokeWidth = 0.5,
              );
            }
          }
        }
    }
    c.restore();
  }

  /// Tavanla duvarların birleştiği yerde kartonpiyer: üstte açık silme,
  /// ortada oyuk, altta gölge çizgisi.
  void crown() {
    const L = Room.left, R = Room.right, N = Room.near, C = Room.ceiling;
    const h = 0.13;
    const col = Color(0xFFF2ECE2);
    // Arka duvar.
    flat(L, C - h, R, C, 0.004, col, lamp: 0.12);
    flat(
      L,
      C - h * 0.45,
      R,
      C - h * 0.3,
      0.005,
      const Color(0xFFD9D0C2),
      lamp: 0.12,
    );
    flat(
      L,
      C - h - 0.012,
      R,
      C - h,
      0.004,
      const Color(0xFF8E7F6E),
      lamp: 0.0,
      alpha: 0.35,
    );
    // Yan duvarlar.
    for (final (x, tone) in [(L + 0.003, 0.0), (R - 0.003, 0.0)]) {
      poly(
        [(x, C - h, 0), (x, C, 0), (x, C, N), (x, C - h, N)],
        Color.lerp(col, const Color(0xFFCFC4B2), 0.25 + tone)!,
        lamp: 0.12,
      );
      poly(
        [
          (x, C - h * 0.45, 0),
          (x, C - h * 0.3, 0),
          (x, C - h * 0.3, N),
          (x, C - h * 0.45, N),
        ],
        const Color(0xFFC4B9A8),
        lamp: 0.12,
      );
      poly(
        [
          (x, C - h - 0.012, 0),
          (x, C - h, 0),
          (x, C - h, N),
          (x, C - h - 0.012, N),
        ],
        const Color(0xFF8E7F6E),
        lamp: 0.0,
        alpha: 0.35,
      );
    }
  }

  /// Sol duvardaki (dünyada sağ; sahne çevrik çizilir) yerden tavana pencere:
  /// güneybatıya bakar, dışarıda bulutlu boğaz manzarası, güneş yalnız
  /// batarken görünür.
  void window({bool thumb = false}) {
    const R = Room.right, N = Room.near, C = Room.ceiling;
    final (z0, z1) = Room.windowZ;
    final (y0, y1) = Room.windowY;
    final glass = p.quad([(R, y0, z0), (R, y1, z0), (R, y1, z1), (R, y0, z1)]);
    final wallPath = thumb
        ? p.quad([
            (R, y0 - 0.25, z0 - 0.25),
            (R, y1 + 0.25, z0 - 0.25),
            (R, y1 + 0.25, z1 + 0.25),
            (R, y0 - 0.25, z1 + 0.25),
          ])
        : p.quad([(R, 0, 0), (R, C, 0), (R, C, N), (R, 0, N)]);
    c.drawPath(
      Path.combine(PathOperation.difference, wallPath, glass),
      _fill(const Color(0xFFD6C7B3), lamp: 0.12),
    );
    if (thumb) {
      // Market önizlemesi: düz gökyüzü; gerçek manzara ayrı katmanda
      // ([RoomOutsidePainter]), burada cam yeri boş (saydam) bırakılır.
      final gb = glass.getBounds();
      c.drawPath(
        glass,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [l.skyTop, l.skyBottom],
          ).createShader(gb),
      );
    }
    // Çerçeve: kenarlar, iki dikme, üstte kasa, altta alt kasa.
    const fw = 0.05;
    const x = R - 0.003;
    const frame = Color(0xFFF1EDE6);
    final bars = <(double, double, double, double)>[
      (z0, z0 + fw, y0, y1),
      (z1 - fw, z1, y0, y1),
      for (var k = 1; k < _paneCols; k++)
        (
          z0 + (z1 - z0) * k / _paneCols - fw / 2,
          z0 + (z1 - z0) * k / _paneCols + fw / 2,
          y0,
          y1,
        ),
      (z0, z1, y1 - fw, y1),
      (z0, z1, y0, y0 + 0.1),
      (z0, z1, _transomY() - fw / 3, _transomY() + fw / 3),
    ];
    for (final (za, zb, ya, yb) in bars) {
      poly(
        [(x, ya, za), (x, yb, za), (x, yb, zb), (x, ya, zb)],
        frame,
        lamp: 0.12,
      );
    }
    // Cama hafif yansıma: ışığın geldiği yöne doğru çapraz parıltı.
    final b = glass.getBounds();
    c.save();
    c.clipPath(glass);
    c.drawPath(
      Path()
        ..moveTo(b.left + b.width * 0.1, b.bottom)
        ..lineTo(b.left + b.width * 0.35, b.bottom)
        ..lineTo(b.left + b.width * 0.75, b.top)
        ..lineTo(b.left + b.width * 0.5, b.top)
        ..close(),
      Paint()..color = Colors.white.withValues(alpha: 0.05),
    );
    c.restore();
    // Eşik.
    level(
      R - 0.1,
      R,
      0.012,
      z0 - 0.04,
      z1 + 0.04,
      const Color(0xFFD9D2C6),
      lamp: 0.12,
    );
  }

  static const _paneCols = 3;

  double _transomY() {
    final (y0, y1) = Room.windowY;
    return y0 + (y1 - y0) * 0.8;
  }

  /// Pencerenin camlarının güneş ışığı: zemine düşen yerleri.
  List<List<_V>> _sunPanes() {
    final el = l.sun.elevation;
    final da = sunOffWindow(l.sun.azimuth);
    if (el < 1 || da.abs() > 78 || l.sunStrength <= 0) return const [];
    final a = da * 0.6 * math.pi / 180;
    final e = el * math.pi / 180;
    final horiz = math.cos(e) / math.sin(e);
    const R = Room.right;
    _V hit(double y, double z) =>
        (R - y * horiz * math.cos(a), 0, z - y * horiz * math.sin(a));
    final (z0, z1) = Room.windowZ;
    final (y0, y1) = Room.windowY;
    const fw = 0.05;
    final ym = _transomY();
    final panes = <(double, double, double, double)>[];
    for (var k = 0; k < _paneCols; k++) {
      final za = z0 + (z1 - z0) * k / _paneCols + (k == 0 ? fw : fw / 2);
      final zb =
          z0 +
          (z1 - z0) * (k + 1) / _paneCols -
          (k == _paneCols - 1 ? fw : fw / 2);
      panes.add((za, zb, y0 + 0.1, ym - fw / 3));
      panes.add((za, zb, ym + fw / 3, y1 - fw));
    }
    return [
      for (final (za, zb, ya, yb) in panes)
        [hit(ya, za), hit(yb, za), hit(yb, zb), hit(ya, zb)],
    ];
  }

  void sunPatch() {
    final panes = _sunPanes();
    if (panes.isEmpty) return;
    if (look.has(DecorItem.blinds)) return;
    const L = Room.left, R = Room.right, N = Room.near;
    c.save();
    c.clipPath(p.quad([(L, 0, 0), (R, 0, 0), (R, 0, N), (L, 0, N)]));
    final paint = Paint()
      ..color = Color.lerp(
        l.sunColor,
        const Color(0xFFFFB45E),
        0.3,
      )!.withValues(alpha: 0.3 * l.sunStrength)
      ..blendMode = BlendMode.screen
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 1.5);
    for (final q in panes) {
      c.drawPath(p.quad(q), paint);
    }
    c.restore();
  }

  void sunBeam() {
    final panes = _sunPanes();
    if (panes.isEmpty || look.has(DecorItem.blinds)) return;
    final (z0, z1) = Room.windowZ;
    final (y0, y1) = Room.windowY;
    const R = Room.right;
    final all = [for (final q in panes) ...q];
    // Pencereden zemine uzanan hafif ışık hüzmesi.
    final pts = [
      p.p(R, y1, z0),
      p.p(R, y1, z1),
      p.p(R, y0, z1),
      for (final v in all) p.p(v.$1, v.$2, v.$3),
    ];
    final hull = _hull(pts);
    final b = Rect.fromPoints(p.p(R, y1, z0), p.p(all[0].$1, 0, all[0].$3));
    c.drawPath(
      Path()..addPolygon(hull, true),
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            l.sunColor.withValues(alpha: 0.09 * l.sunStrength),
            l.sunColor.withValues(alpha: 0.03 * l.sunStrength),
          ],
        ).createShader(b)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6),
    );
  }

  // ---------------------------------------------------------- kitaplık

  void bookcase() {
    if (!caseView) return _inCase.bookcase();
    final geom = look.geom;
    final model = geom.model;
    final x0 = geom.x0, x1 = geom.x1;
    const f = Room.caseDepth, back = 0.02, bd = Room.caseBoard;
    final legs = geom.legs;
    final top = geom.top;
    final plank = look.wood.plank;
    final lamp = look.caseLamp;
    final eye = p.camY;
    final glow = look.has(DecorItem.shelfLights) ? l.lamps : 0.0;
    if (model.isFloating) {
      _floatingBoards(geom, plank, lamp, glow);
      return;
    }
    // Metal ayaklar (arkadakiler önce).
    final metal = const Color(0xFF26231F);
    for (final z in [back + 0.02, f - 0.02]) {
      flat(x0 + 0.02, 0, x0 + 0.05, legs, z, metal, lamp: 0.2);
      flat(x1 - 0.05, 0, x1 - 0.02, legs, z, metal, lamp: 0.2);
    }
    flat(x0 + 0.02, 0.03, x1 - 0.02, 0.055, f - 0.02, metal, lamp: 0.2);
    final glassEdge = const Color(0xFFD6EDEA);
    // Gözler.
    for (final (i, row) in geom.rows.indexed) {
      final ix0 = x0 + bd, ix1 = x1 - bd;
      final (b, t) = (row.bottom, row.top);
      if (model.boxed) {
        // Arka pano: üstten LED ışığı.
        final panel = p.rect(ix0, b, ix1, t, back);
        final pc = l.shade(Color.lerp(plank[2], plank[1], 0.3)!, lamp: lamp);
        c.drawRect(
          panel,
          Paint()
            ..shader = LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                Color.lerp(pc, RoomLight.lampColor, glow * 0.55)!,
                Color.lerp(pc, Colors.black, 0.18)!,
              ],
            ).createShader(panel),
        );
        _grain(panel, i);
        // İç yanlar: yalnız görünenler (kamera hangi yandaysa).
        final camX = p.camX;
        if (camX < ix1) {
          poly(
            [(ix1, b, back), (ix1, t, back), (ix1, t, f), (ix1, b, f)],
            Color.lerp(plank[1], plank[2], 0.5)!,
            lamp: lamp,
          );
        }
        if (camX > ix0) {
          poly(
            [(ix0, b, back), (ix0, t, back), (ix0, t, f), (ix0, b, f)],
            plank[1],
            lamp: lamp,
          );
        }
        // Gözün dibinde gölge.
        final floorLine = p.rect(ix0, b, ix1, b + 0.05, back);
        c.drawRect(
          floorLine,
          Paint()
            ..shader = LinearGradient(
              begin: Alignment.bottomCenter,
              end: Alignment.topCenter,
              colors: [
                Colors.black.withValues(alpha: 0.25),
                Colors.transparent,
              ],
            ).createShader(floorLine),
        );
      }
    }
    // Tahtaların üst ve alt yüzleri: bütün gözlerin arka panelleri çizildikten
    // sonra, yoksa alttaki gözün arkası tahtanın üstünü örter.
    for (final row in geom.rows) {
      final ix0 = x0 + bd, ix1 = x1 - bd;
      final (b, t) = (row.bottom, row.top);
      if (b < eye) {
        if (model.isGlass) {
          level(ix0, ix1, b, back, f, glassEdge, lamp: lamp, alpha: 0.35);
        } else {
          level(ix0, ix1, b, back, f, plank[0], lamp: lamp + glow * 0.3);
        }
      }
      if (t > eye) {
        if (model.isGlass) {
          level(ix0, ix1, t, back, f, glassEdge, lamp: lamp, alpha: 0.3);
        } else {
          level(
            ix0,
            ix1,
            t,
            back,
            f,
            Color.lerp(plank[2], Colors.black, 0.2)!,
            lamp: lamp,
          );
        }
      }
    }
    // Ön yüz: yan tahtalar, üst ve alt tahta, gözleri ayıran tahtalar.
    final front = plank[1];
    if (model.isGlass) {
      // İnce metal çerçeve ve cam raflar.
      const post = 0.018;
      flat(x0, legs, x0 + post, top, f, front, lamp: lamp * 0.6);
      flat(x1 - post, legs, x1, top, f, front, lamp: lamp * 0.6);
      flat(x0, top - 0.02, x1, top, f, front, lamp: lamp * 0.6);
      for (final row in geom.rows) {
        flat(
          x0 + post,
          row.bottom - 0.014,
          x1 - post,
          row.bottom,
          f,
          glassEdge,
          lamp: lamp,
          alpha: 0.8,
        );
      }
      if (look.has(DecorItem.shelfLights)) return;
    } else {
      flat(x0, legs, x0 + bd, top, f, front, lamp: lamp * 0.6);
      flat(x1 - bd, legs, x1, top, f, front, lamp: lamp * 0.6);
      flat(x0, top - bd, x1, top, f, front, lamp: lamp * 0.6);
      flat(x0, legs, x1, legs + bd, f, front, lamp: lamp * 0.6);
      for (final row in geom.rows.skip(1)) {
        flat(
          x0 + bd,
          row.top,
          x1 - bd,
          row.top + bd,
          f,
          plank[0],
          lamp: lamp * 0.6,
        );
      }
      // Sol dış yan (kamera solda kalırsa görünmez).
      if (p.camX < x0) {
        poly(
          [(x0, legs, back), (x0, top, back), (x0, top, f), (x0, legs, f)],
          plank[2],
          lamp: lamp * 0.4,
        );
      }
    }
    // Kitaplığın arkasındaki duvarda yumuşak gölge: kenarları belli olmasın.
    final shadow = p.rect(x0 - 0.07, legs + 0.05, x0 + 0.02, top - 0.1, 0.001);
    c.drawRRect(
      RRect.fromRectAndRadius(shadow, Radius.circular(shadow.width / 2)),
      Paint()
        ..color = Colors.black.withValues(alpha: 0.16)
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, shadow.width * 0.35),
    );
  }

  /// Duvar rafı: yalnız yüzen tahtalar; altlarına duvara gölge düşer.
  void _floatingBoards(
    CaseGeom geom,
    List<Color> plank,
    double lamp,
    double glow,
  ) {
    const f = Room.caseDepth, back = 0.02, bd = Room.caseBoard;
    final x0 = geom.x0, x1 = geom.x1;
    final eye = p.camY;
    for (final row in geom.rows) {
      final b = row.bottom;
      final shade = p.rect(x0, b - 0.16, x1, b - bd, 0.001);
      c.drawRect(
        shade,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Colors.black.withValues(alpha: 0.28), Colors.transparent],
          ).createShader(shade),
      );
      if (b < eye) {
        level(x0, x1, b, back, f, plank[0], lamp: lamp + glow * 0.3);
      } else {
        level(
          x0,
          x1,
          b - bd,
          back,
          f,
          Color.lerp(plank[2], Colors.black, 0.2)!,
          lamp: lamp,
        );
      }
      flat(x0, b - bd, x1, b, f, plank[1], lamp: lamp * 0.6);
      // Sağ uç.
      if (p.camX < x1) {
        poly(
          [(x1, b - bd, back), (x1, b, back), (x1, b, f), (x1, b - bd, f)],
          plank[2],
          lamp: lamp * 0.5,
        );
      }
    }
  }

  void _grain(Rect r, int seed) {
    final g = look.wood.grain;
    if (g == null) return;
    final rnd = math.Random(seed + 40);
    final paint = Paint()
      ..color = g.withValues(alpha: g.a * 0.8)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.7;
    for (var i = 0; i < 4; i++) {
      final y = r.top + rnd.nextDouble() * r.height;
      final path = Path()..moveTo(r.left, y);
      for (var x = r.left; x <= r.right; x += r.width / 8) {
        path.lineTo(x, y + math.sin(x / r.width * 6 + i) * r.height * 0.04);
      }
      c.drawPath(path, paint);
    }
  }

  /// Raf ışıkları: her gözün tavanında ince LED şerit.
  void shelfLights() {
    if (!caseView) return _inCase.shelfLights();
    final x0 = look.geom.x0, x1 = look.geom.x1;
    const bd = Room.caseBoard, f = Room.caseDepth;
    final on = l.lamps;
    for (final row in look.geom.rows) {
      final a = p.p(x0 + bd + 0.01, row.top - 0.006, f - 0.03);
      final b = p.p(x1 - bd - 0.01, row.top - 0.006, f - 0.03);
      c.drawLine(
        a,
        b,
        Paint()
          ..color = Color.lerp(
            const Color(0xFF9A9389),
            const Color(0xFFFFF1C9),
            on,
          )!
          ..strokeWidth = math.max(1.2, 0.012 * p.scale(f))
          ..strokeCap = StrokeCap.round,
      );
      if (on > 0) {
        final glow = Rect.fromPoints(
          a.translate(0, -2),
          b.translate(0, 0.12 * p.scale(f)),
        );
        c.drawRect(
          glow,
          Paint()
            ..shader = LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                RoomLight.lampColor.withValues(alpha: 0.4 * on),
                RoomLight.lampColor.withValues(alpha: 0),
              ],
            ).createShader(glow),
        );
      }
    }
  }

  // ------------------------------------------------------------ eşyalar

  void rug({required bool warm}) {
    const x0 = -1.15, x1 = 0.75, z0 = 0.95, z1 = 2.15;
    final base = warm ? const Color(0xFFB5563A) : const Color(0xFF2F4A6B);
    final edge = warm ? const Color(0xFFE9C9A0) : const Color(0xFFD9D2C3);
    final inner = warm ? const Color(0xFFD08A52) : const Color(0xFF5C7EA3);
    level(x0, x1, 0.004, z0, z1, edge, lamp: 0.3);
    level(x0 + 0.06, x1 - 0.06, 0.005, z0 + 0.06, z1 - 0.06, base, lamp: 0.3);
    level(x0 + 0.2, x1 - 0.2, 0.006, z0 + 0.2, z1 - 0.2, inner, lamp: 0.3);
    level(x0 + 0.28, x1 - 0.28, 0.007, z0 + 0.28, z1 - 0.28, base, lamp: 0.3);
    // Ortada baklava deseni.
    const cx = (x0 + x1) / 2, cz = (z0 + z1) / 2;
    poly(
      [
        (cx - 0.3, 0.008, cz),
        (cx, 0.008, cz - 0.22),
        (cx + 0.3, 0.008, cz),
        (cx, 0.008, cz + 0.22),
      ],
      edge,
      lamp: 0.3,
    );
    poly(
      [
        (cx - 0.16, 0.009, cz),
        (cx, 0.009, cz - 0.12),
        (cx + 0.16, 0.009, cz),
        (cx, 0.009, cz + 0.12),
      ],
      inner,
      lamp: 0.3,
    );
  }

  void poster() {
    const x0 = -1.42, x1 = -0.88, y0 = 1.35, y1 = 2.08, z = 0.012;
    flat(x0, y0, x1, y1, z, const Color(0xFF2B2622), lamp: 0.4);
    flat(
      x0 + 0.03,
      y0 + 0.03,
      x1 - 0.03,
      y1 - 0.03,
      z,
      const Color(0xFFF2E8D8),
      lamp: 0.4,
    );
    // Soyut dağ ve güneş.
    flat(
      -1.2,
      1.78,
      -1.04,
      1.94,
      z,
      const Color(0xFFE59A4C),
      lamp: 0.4,
      radius: 0.08,
    );
    poly(
      [(-1.36, 1.45, z), (-1.18, 1.8, z), (-1.02, 1.45, z)],
      const Color(0xFF3F6B5B),
      lamp: 0.4,
    );
    poly(
      [(-1.16, 1.45, z), (-1.02, 1.68, z), (-0.91, 1.45, z)],
      const Color(0xFF7FA48B),
      lamp: 0.4,
    );
  }

  void wallClock() {
    const cx = -1.15, cy = 1.72, z = 0.015, r = 0.17;
    final o = p.p(cx, cy, z);
    final s = p.scale(z);
    c.drawCircle(
      o + Offset(0.01 * s, 0.015 * s),
      r * s,
      Paint()..color = Colors.black.withValues(alpha: 0.18),
    );
    c.drawCircle(o, r * s, _fill(const Color(0xFF2E2A26), lamp: 0.4));
    c.drawCircle(o, (r - 0.018) * s, _fill(const Color(0xFFF6F1E7), lamp: 0.4));
    _clockFace(o, (r - 0.018) * s);
  }

  void _clockFace(Offset o, double r) {
    final ink = l.shade(const Color(0xFF2B2724), lamp: 0.4);
    for (var h = 0; h < 12; h++) {
      final a = h * math.pi / 6;
      final d = Offset(math.sin(a), -math.cos(a));
      c.drawLine(
        o + d * r * 0.82,
        o + d * r * 0.95,
        Paint()
          ..color = ink
          ..strokeWidth = math.max(0.6, r * 0.05),
      );
    }
    final t = look.time;
    final ha = (t.hour % 12 + t.minute / 60) * math.pi / 6;
    final ma = t.minute * math.pi / 30;
    c.drawLine(
      o,
      o + Offset(math.sin(ha), -math.cos(ha)) * r * 0.5,
      Paint()
        ..color = ink
        ..strokeWidth = math.max(1, r * 0.09)
        ..strokeCap = StrokeCap.round,
    );
    c.drawLine(
      o,
      o + Offset(math.sin(ma), -math.cos(ma)) * r * 0.75,
      Paint()
        ..color = ink
        ..strokeWidth = math.max(0.8, r * 0.06)
        ..strokeCap = StrokeCap.round,
    );
  }

  void fairyLights() {
    const x0 = -1.8, x1 = 1.25, z = 0.02, y = 2.5;
    final path = Path();
    final bulbs = <Offset>[];
    const n = 4;
    for (var k = 0; k < n; k++) {
      final a = x0 + (x1 - x0) * k / n;
      final b = x0 + (x1 - x0) * (k + 1) / n;
      for (var i = 0; i <= 12; i++) {
        final t = i / 12;
        final x = a + (b - a) * t;
        final sag = 0.14 * 4 * t * (1 - t);
        final o = p.p(x, y - sag, z);
        k == 0 && i == 0 ? path.moveTo(o.dx, o.dy) : path.lineTo(o.dx, o.dy);
        if (i % 2 == 1) bulbs.add(o);
      }
    }
    c.drawPath(
      path,
      Paint()
        ..color = l.shade(const Color(0xFF3B352E))
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.8,
    );
    final on = l.lamps;
    final s = p.scale(z);
    for (final o in bulbs) {
      if (on > 0) {
        c.drawCircle(
          o,
          0.07 * s,
          Paint()
            ..shader = RadialGradient(
              colors: [
                const Color(0xFFFFD27A).withValues(alpha: 0.55 * on),
                Colors.transparent,
              ],
            ).createShader(Rect.fromCircle(center: o, radius: 0.07 * s))
            ..blendMode = BlendMode.screen,
        );
      }
      c.drawCircle(
        o,
        0.011 * s,
        Paint()
          ..color = Color.lerp(
            const Color(0xFFD9CDB5),
            const Color(0xFFFFF3C4),
            on,
          )!,
      );
    }
  }

  void desk() {
    const x0 = -1.72, x1 = -0.62, y = 0.76, z0 = 0.03, z1 = 0.63, t = 0.04;
    final wood = look.wood.plank;
    final metal = const Color(0xFF24211E);
    // Arka ayaklar, sonra üst tabla, sonra ön ayaklar.
    flat(x0 + 0.03, 0, x0 + 0.06, y - t, z0 + 0.03, metal, lamp: 0.3);
    flat(x1 - 0.06, 0, x1 - 0.03, y - t, z0 + 0.03, metal, lamp: 0.3);
    poly(
      [
        (x0 + 0.045, 0.06, z0 + 0.03),
        (x0 + 0.045, 0.06, z1 - 0.03),
        (x0 + 0.045, 0.09, z1 - 0.03),
        (x0 + 0.045, 0.09, z0 + 0.03),
      ],
      metal,
      lamp: 0.3,
    );
    final deskLamp = look.has(DecorItem.deskLamp) ? 0.9 : 0.3;
    level(x0, x1, y, z0, z1, wood[0], lamp: deskLamp);
    flat(x0, y - t, x1, y, z1, wood[1], lamp: deskLamp * 0.6);
    flat(x0 + 0.03, 0, x0 + 0.07, y - t, z1 - 0.02, metal, lamp: 0.3);
    flat(x1 - 0.07, 0, x1 - 0.03, y - t, z1 - 0.02, metal, lamp: 0.3);
    // Masada bir kitap yığını ve kupa.
    final stack = [
      (const Color(0xFF7B2D26), 0.04),
      (const Color(0xFF1F4E5F), 0.035),
      (const Color(0xFFD9C7A6), 0.03),
    ];
    var by = y;
    for (final (col, h) in stack) {
      level(
        -1.3,
        -1.02,
        by + h,
        0.3,
        0.5,
        Color.lerp(col, Colors.white, 0.75)!,
        lamp: deskLamp,
      );
      flat(-1.3, by, -1.02, by + h, 0.5, col, lamp: deskLamp);
      by += h;
    }
    cylinder(
      -1.14,
      by,
      by + 0.1,
      0.4,
      0.045,
      0.045,
      const Color(0xFFE9E3D8),
      lamp: deskLamp,
      top: const Color(0xFF4A2E1E),
    );
  }

  void deskLamp({bool inCase = false}) {
    const y = 0.0, z = 0.0;
    final metal = const Color(0xFF2A2724);
    final base = p.p(0, y, z);
    final elbow = p.p(-0.05, 0.34, z);
    final head = p.p(0.19, 0.44, z + 0.05);
    final s = p.scale(z);
    c.drawOval(
      Rect.fromCenter(center: base, width: 0.16 * s, height: 0.04 * s),
      _fill(metal, lamp: 0.5),
    );
    final arm = Paint()
      ..color = l.shade(metal, lamp: 0.5)
      ..strokeWidth = 0.014 * s
      ..strokeCap = StrokeCap.round;
    c.drawLine(base, elbow, arm);
    c.drawLine(elbow, head, arm);
    // Başlık: aşağı bakan koni.
    final cone = Path()
      ..moveTo(head.dx - 0.03 * s, head.dy - 0.03 * s)
      ..lineTo(head.dx + 0.05 * s, head.dy - 0.02 * s)
      ..lineTo(head.dx + 0.1 * s, head.dy + 0.09 * s)
      ..lineTo(head.dx - 0.04 * s, head.dy + 0.1 * s)
      ..close();
    c.drawPath(cone, _fill(metal, lamp: 0.5));
    final mouth = Rect.fromLTRB(
      head.dx - 0.04 * s,
      head.dy + 0.08 * s,
      head.dx + 0.1 * s,
      head.dy + 0.12 * s,
    );
    c.drawOval(
      mouth,
      Paint()
        ..color = Color.lerp(
          const Color(0xFF8A8378),
          const Color(0xFFFFF4D6),
          l.lamps,
        )!,
    );
  }

  void floorLamp() {
    const x = -0.36, z = 0.25;
    final metal = const Color(0xFF2A2724);
    cylinder(x, 0, 0.025, z, 0.13, 0.13, metal, lamp: 0.4);
    flat(x - 0.008, 0.02, x + 0.008, 1.5, z, metal, lamp: 0.4);
    // Kumaş başlık: içi yanınca ışık geçirir.
    final shade = Color.lerp(
      const Color(0xFFE8DCC6),
      const Color(0xFFFFE2A8),
      l.lamps,
    )!;
    final t0 = p.p(x, 1.78, z), b0 = p.p(x, 1.46, z);
    final s = p.scale(z);
    final path = Path()
      ..moveTo(t0.dx - 0.12 * s, t0.dy)
      ..lineTo(t0.dx + 0.12 * s, t0.dy)
      ..lineTo(b0.dx + 0.17 * s, b0.dy)
      ..lineTo(b0.dx - 0.17 * s, b0.dy)
      ..close();
    c.drawPath(
      path,
      Paint()
        ..color = l.lamps > 0
            ? Color.lerp(l.shade(shade), shade, l.lamps)!
            : l.shade(shade),
    );
  }

  void curtains() {
    const R = Room.right - 0.02;
    final (z0, z1) = Room.windowZ;
    final (_, y1) = Room.windowY;
    final rod = y1 + 0.12;
    poly(
      [
        (R, rod - 0.012, z0 - 0.3),
        (R, rod + 0.012, z0 - 0.3),
        (R, rod + 0.012, z1 + 0.3),
        (R, rod - 0.012, z1 + 0.3),
      ],
      const Color(0xFF3A332B),
      lamp: 0.3,
    );
    final cloth = const Color(0xFFB99B7A);
    // Her iki yanda kıvrımlı perde (pencereyi az kapatır).
    for (final (a, b) in [(z0 - 0.28, z0 + 0.1), (z1 - 0.1, z1 + 0.28)]) {
      const folds = 5;
      for (var i = 0; i < folds; i++) {
        final za = a + (b - a) * i / folds;
        final zb = a + (b - a) * (i + 1) / folds;
        final col = Color.lerp(cloth, Colors.black, i.isEven ? 0.0 : 0.16)!;
        poly(
          [(R, 0.05, za), (R, rod, za), (R, rod, zb), (R, 0.05, zb)],
          col,
          lamp: 0.35,
        );
      }
    }
  }

  void blinds() {
    const R = Room.right - 0.025;
    final (z0, z1) = Room.windowZ;
    final (y0, y1) = Room.windowY;
    // Yarı açık jaluzi: üst yarısı kapalı çıtalar.
    final slat = const Color(0xFFF3F0EA);
    final bottom = y0 + (y1 - y0) * 0.45;
    for (var y = y1; y > bottom; y -= 0.035) {
      poly(
        [
          (R, y - 0.024, z0 - 0.02),
          (R, y, z0 - 0.02),
          (R, y, z1 + 0.02),
          (R, y - 0.024, z1 + 0.02),
        ],
        slat,
        lamp: 0.3,
      );
    }
    level(
      R - 0.03,
      R,
      bottom - 0.01,
      z0 - 0.02,
      z1 + 0.02,
      const Color(0xFFD8D2C8),
      lamp: 0.3,
    );
  }

  void trailingPlant({bool inCase = false}) {
    const x = 0.0, y = 0.0, z = 0.0;
    final lamp = inCase ? look.caseLamp : 0.4;
    cylinder(
      x,
      y,
      y + 0.13,
      z,
      0.07,
      0.085,
      const Color(0xFFE4DCCD),
      lamp: lamp,
      top: const Color(0xFF4B3A2A),
    );
    final s = p.scale(z);
    final leaf = l.shade(const Color(0xFF4E8A45), lamp: lamp);
    final dark = l.shade(const Color(0xFF356B33), lamp: lamp);
    final rnd = math.Random(5);
    // Saksıdan sarkan sarmaşıklar.
    for (final (dx, len) in [
      (-0.06, 0.55),
      (0.0, 0.35),
      (0.07, 0.7),
      (0.12, 0.45),
    ]) {
      final start = p.p(x + dx, y + 0.12, z + 0.17);
      final vine = Path()..moveTo(start.dx, start.dy);
      for (var t = 0.0; t <= 1.0; t += 0.1) {
        final o =
            start + Offset(math.sin(t * 5 + dx * 30) * 0.03 * s, t * len * s);
        vine.lineTo(o.dx, o.dy);
        final r = (0.02 + rnd.nextDouble() * 0.012) * s;
        c.drawOval(
          Rect.fromCenter(
            center: o + Offset(rnd.nextBool() ? r : -r, 0),
            width: r * 2,
            height: r * 1.4,
          ),
          Paint()..color = rnd.nextBool() ? leaf : dark,
        );
      }
      c.drawPath(
        vine,
        Paint()
          ..color = dark
          ..style = PaintingStyle.stroke
          ..strokeWidth = 0.6,
      );
    }
    for (var i = 0; i < 9; i++) {
      final o = p.p(
        x - 0.08 + rnd.nextDouble() * 0.16,
        y + 0.12 + rnd.nextDouble() * 0.08,
        z,
      );
      c.drawOval(
        Rect.fromCenter(center: o, width: 0.05 * s, height: 0.035 * s),
        Paint()..color = i.isEven ? leaf : dark,
      );
    }
  }

  void globe({bool inCase = false}) {
    const x = 0.0, y = 0.0, z = 0.0;
    final lamp = inCase ? look.caseLamp : 0.4;
    final s = p.scale(z);
    cylinder(
      x,
      y,
      y + 0.02,
      z,
      0.06,
      0.06,
      const Color(0xFF6B4A2B),
      lamp: lamp,
    );
    flat(
      x - 0.006,
      y + 0.02,
      x + 0.006,
      y + 0.07,
      z,
      const Color(0xFF6B4A2B),
      lamp: lamp,
    );
    final o = p.p(x, y + 0.18, z);
    final r = 0.11 * s;
    c.drawCircle(o, r, _fill(const Color(0xFF3E78A8), lamp: lamp));
    c.save();
    c.clipPath(Path()..addOval(Rect.fromCircle(center: o, radius: r)));
    final land = _fill(const Color(0xFFC9B47A), lamp: lamp);
    c.drawOval(
      Rect.fromCenter(
        center: o + Offset(-r * 0.3, -r * 0.3),
        width: r * 0.8,
        height: r * 0.6,
      ),
      land,
    );
    c.drawOval(
      Rect.fromCenter(
        center: o + Offset(r * 0.35, r * 0.1),
        width: r * 0.5,
        height: r * 0.9,
      ),
      land,
    );
    c.drawCircle(
      o + Offset(-r * 0.35, -r * 0.4),
      r * 0.6,
      Paint()..color = Colors.white.withValues(alpha: 0.12),
    );
    c.restore();
    c.drawArc(
      Rect.fromCircle(center: o, radius: r * 1.12),
      math.pi * 0.6,
      math.pi * 1.5,
      false,
      Paint()
        ..color = l.shade(const Color(0xFFB08D4F))
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.012 * s,
    );
  }

  void smallPlant({bool inCase = false}) {
    const x = 0.0, y = 0.0, z = 0.0;
    final lamp = inCase ? look.caseLamp : 0.4;
    cylinder(
      x,
      y,
      y + 0.1,
      z,
      0.045,
      0.06,
      const Color(0xFFF2EEE6),
      lamp: lamp,
      top: const Color(0xFF4B3A2A),
    );
    final s = p.scale(z);
    final base = p.p(x, y + 0.1, z);
    final rnd = math.Random(9);
    for (var i = 0; i < 9; i++) {
      final a = -math.pi / 2 + (i - 4) * 0.28;
      final len = (0.1 + rnd.nextDouble() * 0.06) * s;
      final tip = base + Offset(math.cos(a), math.sin(a)) * len;
      final col = l.shade(
        i.isEven ? const Color(0xFF5C9B4F) : const Color(0xFF3F7A3B),
        lamp: lamp,
      );
      c.drawLine(
        base,
        tip,
        Paint()
          ..color = col
          ..strokeWidth = 0.6,
      );
      c.save();
      c.translate(tip.dx, tip.dy);
      c.rotate(a + math.pi / 2);
      c.drawOval(
        Rect.fromCenter(
          center: Offset.zero,
          width: 0.035 * s,
          height: 0.06 * s,
        ),
        Paint()..color = col,
      );
      c.restore();
    }
  }

  void shell2({bool inCase = false}) {
    const x = 0.0, y = 0.0, z = 0.0;
    final lamp = inCase ? look.caseLamp : 0.4;
    flat(
      x - 0.05,
      y,
      x + 0.05,
      y + 0.02,
      z,
      const Color(0xFF3A2C20),
      lamp: lamp,
    );
    flat(
      x - 0.004,
      y + 0.02,
      x + 0.004,
      y + 0.05,
      z,
      const Color(0xFF3A2C20),
      lamp: lamp,
    );
    final o = p.p(x, y + 0.12, z);
    final s = p.scale(z);
    final col = l.shade(const Color(0xFFF1E4D0), lamp: lamp);
    final ink = l.shade(const Color(0xFFB59C80), lamp: lamp);
    c.drawCircle(o, 0.07 * s, Paint()..color = col);
    // Sarmal çizgisi.
    final spiral = Path();
    for (var t = 0.0; t < 4 * math.pi; t += 0.2) {
      final r = 0.065 * s * (1 - t / (4 * math.pi));
      final pt = o + Offset(math.cos(t), math.sin(t)) * r;
      t == 0 ? spiral.moveTo(pt.dx, pt.dy) : spiral.lineTo(pt.dx, pt.dy);
    }
    c.drawPath(
      spiral,
      Paint()
        ..color = ink
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.9,
    );
  }

  void tableClock({bool inCase = false}) {
    const x = 0.0, y = 0.0, z = 0.0;
    final lamp = inCase ? look.caseLamp : 0.4;
    flat(
      x - 0.06,
      y,
      x + 0.06,
      y + 0.17,
      z,
      const Color(0xFFE6C9B8),
      lamp: lamp,
      radius: 0.01,
    );
    final o = p.p(x, y + 0.1, z);
    final r = 0.045 * p.scale(z);
    c.drawCircle(o, r, _fill(const Color(0xFFFBF7EF), lamp: lamp));
    _clockFace(o, r);
  }

  void monstera() {
    const x = 1.07, z = 0.36;
    cylinder(
      x,
      0,
      0.36,
      z,
      0.13,
      0.16,
      const Color(0xFFE8E2D6),
      lamp: 0.3,
      top: const Color(0xFF4B3A2A),
    );
    final s = p.scale(z);
    final base = p.p(x, 0.34, z);
    final rnd = math.Random(2);
    final leaves = [
      (-2.3, 0.75, 0.0),
      (-1.9, 0.95, 0.3),
      (-1.4, 1.05, -0.2),
      (-1.05, 0.9, 0.4),
      (-0.7, 0.7, 0.1),
      (-2.7, 0.55, -0.3),
      (-1.6, 0.6, 0.5),
    ];
    for (final (a, len, tilt) in leaves) {
      final tip = base + Offset(math.cos(a), math.sin(a)) * len * 0.62 * s;
      final stem = Paint()
        ..color = l.shade(const Color(0xFF4F7A3A), lamp: 0.3)
        ..strokeWidth = 0.012 * s
        ..style = PaintingStyle.stroke;
      final mid = Offset.lerp(base, tip, 0.5)! + Offset(0, 0.05 * s);
      c.drawPath(
        Path()
          ..moveTo(base.dx, base.dy)
          ..quadraticBezierTo(mid.dx, mid.dy, tip.dx, tip.dy),
        stem,
      );
      final col = l.shade(
        Color.lerp(
          const Color(0xFF2F6B35),
          const Color(0xFF4C9447),
          rnd.nextDouble(),
        )!,
        lamp: 0.3,
      );
      _monsteraLeaf(tip, 0.14 * s, a + math.pi / 2 + tilt, col);
    }
  }

  void _monsteraLeaf(Offset o, double r, double angle, Color col) {
    c.save();
    c.translate(o.dx, o.dy);
    c.rotate(angle);
    final leaf = Path()
      ..addOval(
        Rect.fromCenter(
          center: Offset(0, -r * 0.55),
          width: r * 1.5,
          height: r * 1.25,
        ),
      );
    // Yaprağın yarıkları.
    final cuts = Path();
    for (final side in [-1.0, 1.0]) {
      for (var i = 0; i < 3; i++) {
        final y = -r * (0.25 + i * 0.3);
        cuts.addPolygon([
          Offset(side * r * 0.2, y),
          Offset(side * r * 0.8, y - r * 0.08),
          Offset(side * r * 0.8, y + r * 0.04),
        ], true);
      }
    }
    c.drawPath(
      Path.combine(PathOperation.difference, leaf, cuts),
      Paint()..color = col,
    );
    c.drawLine(
      Offset.zero,
      Offset(0, -r * 1.1),
      Paint()
        ..color = Color.lerp(col, Colors.white, 0.2)!
        ..strokeWidth = r * 0.05,
    );
    c.restore();
  }

  void ficus() {
    const x = 1.07, z = 0.36;
    cylinder(
      x,
      0,
      0.34,
      z,
      0.12,
      0.15,
      const Color(0xFF8A5A3C),
      lamp: 0.3,
      top: const Color(0xFF4B3A2A),
    );
    final s = p.scale(z);
    flat(x - 0.012, 0.3, x + 0.012, 1.2, z, const Color(0xFF6B4E35), lamp: 0.3);
    final rnd = math.Random(4);
    for (var i = 0; i < 70; i++) {
      final cy = 0.85 + rnd.nextDouble() * 0.85;
      final spread = 0.28 * math.sin((cy - 0.8) / 0.95 * math.pi);
      final o = p.p(x + (rnd.nextDouble() * 2 - 1) * spread, cy, z);
      final col = l.shade(
        Color.lerp(
          const Color(0xFF2E5E2E),
          const Color(0xFF5E9A4A),
          rnd.nextDouble(),
        )!,
        lamp: 0.3,
      );
      c.save();
      c.translate(o.dx, o.dy);
      c.rotate(rnd.nextDouble() * math.pi);
      c.drawOval(
        Rect.fromCenter(center: Offset.zero, width: 0.05 * s, height: 0.09 * s),
        Paint()..color = col,
      );
      c.restore();
    }
  }

  void armchair() {
    const x0 = -1.38, x1 = -0.52, z0 = 1.3, z1 = 2.05;
    final fabric = const Color(0xFF5B6E5A);
    final dark = Color.lerp(fabric, Colors.black, 0.25)!;
    final wood = const Color(0xFF6B4A2E);
    // Ayaklar.
    for (final (x, z) in [
      (x0 + 0.06, z1 - 0.06),
      (x1 - 0.06, z1 - 0.06),
      (x0 + 0.06, z0 + 0.06),
      (x1 - 0.06, z0 + 0.06),
    ]) {
      flat(x - 0.015, 0, x + 0.015, 0.14, z, wood, lamp: 0.3);
    }
    // Sırtlık, oturak, kollar.
    flat(x0, 0.14, x1, 0.95, z0, dark, lamp: 0.3, radius: 0.06);
    flat(
      x0 + 0.12,
      0.4,
      x1 - 0.12,
      0.88,
      z0 + 0.04,
      fabric,
      lamp: 0.3,
      radius: 0.05,
    );
    level(
      x0 + 0.1,
      x1 - 0.1,
      0.42,
      z0,
      z1 - 0.05,
      Color.lerp(fabric, Colors.white, 0.08)!,
      lamp: 0.3,
    );
    flat(x0 + 0.1, 0.14, x1 - 0.1, 0.42, z1 - 0.05, dark, lamp: 0.3);
    for (final (a, b) in [(x0, x0 + 0.12), (x1 - 0.12, x1)]) {
      level(
        a,
        b,
        0.62,
        z0,
        z1,
        Color.lerp(fabric, Colors.white, 0.05)!,
        lamp: 0.3,
      );
      flat(a, 0.14, b, 0.62, z1, dark, lamp: 0.3, radius: 0.03);
    }
    // Yastık.
    flat(
      x0 + 0.28,
      0.45,
      x0 + 0.58,
      0.72,
      z0 + 0.14,
      const Color(0xFFD9A55B),
      lamp: 0.3,
      radius: 0.06,
    );
  }

  /// Tavan ışığı: avize seçildiyse o, yoksa sade sarkıt lamba.
  void ceilingLight() {
    for (final (i, _) in look.layout.placedOf(DecorKind.chandelier)) {
      return chandelier(i);
    }
    pendant();
  }

  /// Tavandaki yuvarlak kapak (gerçek avizelerdeki gibi): perspektifli elips
  /// ve kenar kalınlığı.
  void _canopy(double r, Color col, {double thick = 0.035}) {
    const C = Room.ceiling;
    List<_V> ring(double y, double rr) => [
      for (var i = 0; i < 28; i++)
        (
          chandelierX + rr * math.cos(i * math.pi / 14),
          y,
          chandelierZ + rr * math.sin(i * math.pi / 14),
        ),
    ];
    poly(ring(C - thick, r), Color.lerp(col, Colors.black, 0.25)!, lamp: 0.2);
    // Yan yüz: alt halkayı ön yarıda tavana bağlar.
    poly(ring(C - thick, r), col, lamp: 0.25);
    c.drawPath(
      p.quad(ring(C - thick, r)),
      Paint()
        ..style = PaintingStyle.stroke
        ..color = l.shade(Color.lerp(col, Colors.black, 0.45)!)
        ..strokeWidth = 0.8,
    );
    final top = Offset(
      p.p(chandelierX, C - thick, chandelierZ).dx,
      p.p(chandelierX, C - thick, chandelierZ).dy,
    );
    c.drawCircle(
      top,
      r * p.scale(chandelierZ) * 0.22,
      Paint()..color = l.shade(Color.lerp(col, Colors.white, 0.35)!),
    );
  }

  void _cord(Offset a, Offset b, Color col, double w) => c.drawLine(
    a,
    b,
    Paint()
      ..color = l.shade(col, lamp: 0.2)
      ..strokeWidth = w
      ..strokeCap = StrokeCap.round,
  );

  /// Yanan ampul rengi.
  Color _bulb(Color off) => Color.lerp(off, const Color(0xFFFFF0C2), l.lamps)!;

  void _orb(Offset o, double r, Color glass) {
    c.drawCircle(
      o,
      r,
      Paint()
        ..shader = RadialGradient(
          center: const Alignment(-0.3, -0.35),
          colors: [
            Color.lerp(l.shade(glass, lamp: 0.2), _bulb(glass), l.lamps)!,
            Color.lerp(
              l.shade(Color.lerp(glass, Colors.black, 0.35)!, lamp: 0.2),
              _bulb(glass),
              l.lamps * 0.7,
            )!,
          ],
        ).createShader(Rect.fromCircle(center: o, radius: r)),
    );
  }

  void chandelier(DecorItem item) {
    const C = Room.ceiling;
    const x = chandelierX, z = chandelierZ;
    final s = p.scale(z);
    Offset at(double dx, double y, [double dz = 0]) => p.p(x + dx, y, z + dz);
    const brass = Color(0xFFB8934F);
    const black = Color(0xFF26231F);
    switch (item) {
      case DecorItem.chandCrystal:
        _canopy(0.07, brass);
        final yc = C - 0.62;
        _cord(at(0, C - 0.03), at(0, yc), brass, 1.6);
        // İki halka: üstte küçük, altta büyük; mum ampuller ve kristal damlalar.
        for (final (ry, rr) in [(yc + 0.12, 0.17), (yc - 0.04, 0.32)]) {
          final ring = [
            for (var i = 0; i < 24; i++)
              at(
                rr * math.cos(i * math.pi / 12),
                ry,
                rr * math.sin(i * math.pi / 12),
              ),
          ];
          c.drawPath(
            Path()..addPolygon(ring, true),
            Paint()
              ..style = PaintingStyle.stroke
              ..color = l.shade(brass, lamp: 0.25)
              ..strokeWidth = 1.6,
          );
          for (var i = 0; i < 8; i++) {
            final a = i * math.pi / 4 + 0.2;
            final o = at(rr * math.cos(a), ry, rr * math.sin(a));
            _cord(o, o - Offset(0, 0.07 * s), const Color(0xFFEFE6D2), 2.2);
            c.drawCircle(
              o - Offset(0, 0.09 * s),
              0.017 * s,
              Paint()..color = _bulb(const Color(0xFFD8CBA8)),
            );
            final drop = at(rr * math.cos(a), ry - 0.02, rr * math.sin(a));
            final d = Path()
              ..moveTo(drop.dx, drop.dy)
              ..lineTo(drop.dx + 0.013 * s, drop.dy + 0.045 * s)
              ..lineTo(drop.dx, drop.dy + 0.09 * s)
              ..lineTo(drop.dx - 0.013 * s, drop.dy + 0.045 * s)
              ..close();
            c.drawPath(
              d,
              Paint()
                ..color = Color.lerp(
                  l.shade(const Color(0xFFBFD9EA), lamp: 0.2),
                  Colors.white,
                  l.lamps * 0.6,
                )!.withValues(alpha: 0.9),
            );
          }
        }
        _orb(at(0, yc - 0.1), 0.045 * s, const Color(0xFFD8CBA8));
      case DecorItem.chandGlobes:
        _canopy(0.09, const Color(0xFFE4E0D8));
        for (final (dx, dz, drop, r) in [
          (-0.18, 0.0, 0.5, 0.075),
          (0.0, 0.05, 0.75, 0.09),
          (0.2, -0.04, 0.55, 0.07),
        ]) {
          final top = at(dx * 0.5, C - 0.03);
          final o = at(dx, C - drop, dz);
          _cord(top, o, black, 1.0);
          _orb(o, r * s, const Color(0xFFF1EEE6));
        }
      case DecorItem.chandSputnik:
        _canopy(0.07, brass);
        final yc = C - 0.5;
        final o = at(0, yc);
        _cord(at(0, C - 0.03), o, brass, 1.6);
        final r = 0.04 * s;
        for (var i = 0; i < 14; i++) {
          final a = i * math.pi * 2 / 14;
          final tip =
              o + Offset(math.cos(a) * 0.3 * s, math.sin(a) * 0.3 * s * 0.8);
          _cord(o, tip, brass, 1.0);
          c.drawCircle(
            tip,
            0.022 * s,
            Paint()..color = _bulb(const Color(0xFFE6DAB8)),
          );
        }
        c.drawCircle(o, r, Paint()..color = l.shade(brass, lamp: 0.25));
      case DecorItem.chandLantern:
        _canopy(0.075, black);
        final top = at(0, C - 0.4), bot = at(0, C - 0.78);
        _cord(at(0, C - 0.03), top, black, 1.6);
        final wTop = 0.1 * s, wBot = 0.16 * s;
        final body = Path()
          ..moveTo(top.dx - wTop, top.dy)
          ..lineTo(top.dx + wTop, top.dy)
          ..lineTo(bot.dx + wBot, bot.dy)
          ..lineTo(bot.dx - wBot, bot.dy)
          ..close();
        c.drawPath(
          body,
          Paint()
            ..color = Color.lerp(
              l.shade(const Color(0xFF8A9AA2), lamp: 0.2),
              const Color(0xFFFFE9B0),
              l.lamps * 0.85,
            )!.withValues(alpha: 0.9),
        );
        final fr = Paint()
          ..color = l.shade(black, lamp: 0.2)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.6;
        c.drawPath(body, fr);
        c.drawLine(top, bot, fr..strokeWidth = 1.0);
        c.drawLine(
          Offset(
            (top.dx + bot.dx) / 2 - (wTop + wBot) / 4,
            (top.dy + bot.dy) / 2,
          ),
          Offset(
            (top.dx + bot.dx) / 2 + (wTop + wBot) / 4,
            (top.dy + bot.dy) / 2,
          ),
          fr,
        );
        final cap = Path()
          ..moveTo(top.dx - wTop * 1.3, top.dy)
          ..lineTo(top.dx, top.dy - 0.07 * s)
          ..lineTo(top.dx + wTop * 1.3, top.dy)
          ..close();
        c.drawPath(cap, Paint()..color = l.shade(black, lamp: 0.2));
      case DecorItem.chandRing:
        _canopy(0.07, const Color(0xFFE4E0D8));
        final yc = C - 0.55;
        final pts = [
          for (var i = 0; i < 28; i++)
            at(
              0.34 * math.cos(i * math.pi / 14),
              yc,
              0.34 * math.sin(i * math.pi / 14),
            ),
        ];
        for (final k in [0, 9, 18]) {
          _cord(at(0, C - 0.03), pts[k], black, 0.8);
        }
        c.drawPath(
          Path()..addPolygon(pts, true),
          Paint()
            ..style = PaintingStyle.stroke
            ..color = l.shade(const Color(0xFF9A7650), lamp: 0.2)
            ..strokeWidth = 0.05 * s,
        );
        // Halkanın içi yanınca parlar.
        c.drawPath(
          Path()..addPolygon(pts, true),
          Paint()
            ..style = PaintingStyle.stroke
            ..color = RoomLight.lampColor.withValues(alpha: 0.9 * l.lamps)
            ..strokeWidth = 0.014 * s,
        );
      case DecorItem.chandRattan:
        _canopy(0.07, black);
        final top = at(0, C - 0.4);
        _cord(at(0, C - 0.03), top, black, 1.2);
        final rect = Rect.fromCenter(
          center: top + Offset(0, 0.14 * s),
          width: 0.62 * s,
          height: 0.28 * s,
        );
        final dome = Path()..addArc(rect, math.pi, math.pi);
        c.drawPath(
          dome,
          Paint()..color = l.shade(const Color(0xFFC49A62), lamp: 0.2),
        );
        final weave = Paint()
          ..color = l.shade(const Color(0xFF8A6838)).withValues(alpha: 0.6)
          ..strokeWidth = 0.7;
        c.save();
        c.clipPath(dome);
        for (var i = 1; i < 6; i++) {
          c.drawLine(
            Offset(rect.left, rect.center.dy - rect.height * i / 12),
            Offset(rect.right, rect.center.dy - rect.height * i / 12),
            weave,
          );
          c.drawLine(
            Offset(rect.left + rect.width * i / 6, rect.top),
            Offset(rect.left + rect.width * i / 6, rect.center.dy),
            weave,
          );
        }
        c.restore();
        c.drawOval(
          Rect.fromCenter(
            center: rect.centerLeft + Offset(rect.width / 2, 0),
            width: rect.width,
            height: 0.07 * s,
          ),
          Paint()..color = _bulb(const Color(0xFF6A5230)),
        );
      case DecorItem.chandLinear:
        _canopy(0.06, black);
        final yc = C - 0.5;
        final a = at(-0.4, yc), b = at(0.4, yc);
        _cord(at(-0.3, C - 0.03), at(-0.3, yc), black, 0.9);
        _cord(at(0.3, C - 0.03), at(0.3, yc), black, 0.9);
        c.drawLine(
          a,
          b,
          Paint()
            ..color = l.shade(black, lamp: 0.2)
            ..strokeWidth = 0.035 * s
            ..strokeCap = StrokeCap.round,
        );
        c.drawLine(
          a + Offset(0, 0.02 * s),
          b + Offset(0, 0.02 * s),
          Paint()
            ..color = Color.lerp(
              const Color(0xFF55504A),
              const Color(0xFFFFF0C2),
              l.lamps,
            )!
            ..strokeWidth = 0.014 * s,
        );
      case DecorItem.chandCluster:
        _canopy(0.11, brass);
        for (final (dx, drop) in [
          (-0.2, 0.45),
          (-0.1, 0.7),
          (0.0, 0.52),
          (0.12, 0.8),
          (0.22, 0.4),
        ]) {
          final top = at(dx * 0.4, C - 0.03);
          final o = at(dx, C - drop);
          _cord(top, o, black, 0.8);
          final shade = Path()
            ..moveTo(o.dx - 0.02 * s, o.dy)
            ..lineTo(o.dx + 0.02 * s, o.dy)
            ..lineTo(o.dx + 0.06 * s, o.dy + 0.09 * s)
            ..lineTo(o.dx - 0.06 * s, o.dy + 0.09 * s)
            ..close();
          c.drawPath(shade, Paint()..color = l.shade(brass, lamp: 0.25));
          c.drawOval(
            Rect.fromCenter(
              center: o + Offset(0, 0.09 * s),
              width: 0.12 * s,
              height: 0.03 * s,
            ),
            Paint()..color = _bulb(const Color(0xFF5A4630)),
          );
        }
      case DecorItem.chandDrum:
        _canopy(0.08, const Color(0xFFE4E0D8));
        final top = at(0, C - 0.4);
        _cord(at(0, C - 0.03), top, black, 1.0);
        final w = 0.3 * s, h = 0.26 * s;
        final body = Rect.fromLTWH(top.dx - w, top.dy, w * 2, h);
        c.drawRect(
          body,
          Paint()
            ..shader = LinearGradient(
              colors: [
                Color.lerp(
                  l.shade(const Color(0xFFD9CFBE), lamp: 0.2),
                  const Color(0xFFFFE6A8),
                  l.lamps * 0.7,
                )!,
                Color.lerp(
                  l.shade(const Color(0xFFEFE6D6), lamp: 0.2),
                  const Color(0xFFFFF2CC),
                  l.lamps * 0.9,
                )!,
                Color.lerp(
                  l.shade(const Color(0xFFC9BEAA), lamp: 0.2),
                  const Color(0xFFFFE6A8),
                  l.lamps * 0.6,
                )!,
              ],
            ).createShader(body),
        );
        c.drawOval(
          Rect.fromCenter(center: top, width: w * 2, height: 0.07 * s),
          Paint()..color = l.shade(const Color(0xFFB5AA95), lamp: 0.2),
        );
        c.drawOval(
          Rect.fromCenter(
            center: top + Offset(0, h),
            width: w * 2,
            height: 0.07 * s,
          ),
          Paint()
            ..color = Color.lerp(
              l.shade(const Color(0xFFD0C6B2), lamp: 0.2),
              const Color(0xFFFFF0C2),
              l.lamps,
            )!,
        );
      case DecorItem.chandCage:
        _canopy(0.065, black);
        final top = at(0, C - 0.35), yc = at(0, C - 0.55);
        _cord(at(0, C - 0.03), top, black, 1.0);
        final r = 0.12 * s;
        final o = Offset(top.dx, (top.dy + yc.dy) / 2 + r * 0.6);
        c.drawCircle(
          o,
          0.03 * s,
          Paint()..color = _bulb(const Color(0xFFD9B45A)),
        );
        final wire = Paint()
          ..color = l.shade(black, lamp: 0.2)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 0.9;
        c.drawCircle(o, r, wire);
        for (final f in [0.4, 0.75]) {
          c.drawOval(
            Rect.fromCenter(center: o, width: r * 2 * f, height: r * 2),
            wire,
          );
        }
        c.drawOval(
          Rect.fromCenter(center: o, width: r * 2, height: r * 0.7),
          wire,
        );
        _cord(top, o - Offset(0, r), black, 1.0);
      default:
    }
  }

  void pendant() {
    const x = chandelierX, z = chandelierZ, y = 2.22;
    final o = p.p(x, y, z);
    final s = p.scale(z);
    c.drawLine(
      p.p(x, Room.ceiling, z),
      o,
      Paint()
        ..color = l.shade(const Color(0xFF2B2622))
        ..strokeWidth = 0.8,
    );
    final dome = Rect.fromCenter(
      center: o + Offset(0, 0.06 * s),
      width: 0.32 * s,
      height: 0.2 * s,
    );
    c.drawArc(
      dome,
      math.pi,
      math.pi,
      true,
      _fill(const Color(0xFF34302B), lamp: 0.2),
    );
    c.drawOval(
      Rect.fromCenter(
        center: o + Offset(0, 0.06 * s),
        width: 0.3 * s,
        height: 0.05 * s,
      ),
      Paint()
        ..color = Color.lerp(
          const Color(0xFF6D665C),
          const Color(0xFFFFF2D0),
          l.lamps,
        )!,
    );
  }

  /// Lambaların duvara ve zemine vuran ışığı (arka katmanda, duvarlarla
  /// karışır).
  void washes() {
    final on = l.lamps * l.power;
    if (on <= 0) return;
    void wash(Offset o, double r, double a) {
      c.drawCircle(
        o,
        r,
        Paint()
          ..blendMode = BlendMode.screen
          ..shader = RadialGradient(
            colors: [
              RoomLight.lampColor.withValues(alpha: (a * on).clamp(0, 1)),
              RoomLight.lampColor.withValues(
                alpha: (a * on * 0.35).clamp(0, 1),
              ),
              Colors.transparent,
            ],
            stops: const [0, 0.4, 1],
          ).createShader(Rect.fromCircle(center: o, radius: r)),
      );
    }

    // Tavan lambası: altındaki zemin ve arka duvar.
    wash(p.p(chandelierX, 0, 1.45), 1.5 * p.scale(1.45), 0.45);
    wash(p.p(chandelierX, 1.6, 0), 1.6 * p.scale(0), 0.32);
    final floor = look.layout.spotOf(DecorItem.floorLamp);
    if (floor != null) {
      final wz = math.min(floor.z, 0.0);
      wash(p.p(floor.x, 1.6, wz), 0.9 * p.scale(wz), 0.55);
      wash(
        p.p(floor.x, 0, floor.z + 0.25),
        0.8 * p.scale(floor.z + 0.25),
        0.35,
      );
    }
    final desk = look.layout.spotOf(DecorItem.deskLamp);
    if (desk != null) {
      wash(p.p(desk.x + 0.2, desk.y + 0.25, 0), 0.6 * p.scale(0), 0.45);
    }
    if (look.has(DecorItem.shelfLights)) {
      final x0 = look.geom.x0, x1 = look.geom.x1;
      final mid = look.geom.top / 2;
      wash(p.p((x0 + x1) / 2, mid, 0), 1.2 * p.scale(0), 0.3);
      wash(p.p((x0 + x1) / 2, 0, 0.7), 0.8 * p.scale(0.7), 0.25);
    }
    if (look.has(DecorItem.fairyLights)) {
      wash(p.p(-0.3, 2.45, 0), 1.6 * p.scale(0), 0.15);
    }
  }

  /// Gözleri ayıran tahtaların ön yüzü, kitapların üstünde yeniden çizilir:
  /// yüksek kitabın üstü (üst yüzü) bir üstteki tahtanın arkasında kalsın,
  /// onun üstüne binmesin.
  void boardFronts() {
    if (!caseView) return _inCase.boardFronts();
    final geom = look.geom;
    final model = geom.model;
    if (!model.boxed) return;
    const f = Room.caseDepth, bd = Room.caseBoard;
    final plank = look.wood.plank;
    final lamp = look.caseLamp;
    for (final row in geom.rows.skip(1)) {
      flat(
        geom.x0 + bd,
        row.top,
        geom.x1 - bd,
        row.top + bd,
        f,
        plank[0],
        lamp: lamp * 0.6,
      );
    }
  }

  /// Kitapların bittiği yerde metal kitap desteği (raf ekranındaki rafın
  /// sağ kenarı burası).
  void bookends() {
    final w = look.layout.booksWidth;
    if (w <= 0 || w >= look.geom.innerWidth - 0.02) return;
    final x = look.geom.innerLeft + w + 0.006;
    const z = Room.caseDepth - 0.06;
    final metal = const Color(0xFF2B2926);
    for (final row in look.geom.rows) {
      final h = math.min(0.16, (row.top - row.bottom) * 0.5);
      flat(
        x,
        row.bottom,
        x + 0.008,
        row.bottom + h,
        z,
        metal,
        lamp: look.caseLamp,
      );
      level(
        x,
        x + 0.08,
        row.bottom + 0.004,
        z - 0.12,
        z,
        metal,
        lamp: look.caseLamp,
      );
    }
  }

  /// Gece yanan lambaların çevresine yayılan ışık.
  void glows() {
    final on = l.lamps * l.power;
    if (on <= 0) return;
    void glow(Offset o, double r, double a, {Color? color}) {
      final col = color ?? RoomLight.lampColor;
      c.drawCircle(
        o,
        r,
        Paint()
          ..shader = RadialGradient(
            colors: [
              col.withValues(alpha: (a * on).clamp(0, 1)),
              col.withValues(alpha: (a * on * 0.3).clamp(0, 1)),
              Colors.transparent,
            ],
            stops: const [0, 0.35, 1],
          ).createShader(Rect.fromCircle(center: o, radius: r)),
      );
    }

    final pend = p.p(chandelierX, 2.1, chandelierZ);
    glow(pend, 1.1 * p.scale(chandelierZ), 0.28);
    final floor = look.layout.spotOf(DecorItem.floorLamp);
    if (floor != null) {
      glow(p.p(floor.x, 1.62, floor.z), 0.8 * p.scale(floor.z), 0.45);
      glow(
        p.p(floor.x, 0.0, floor.z + 0.15),
        0.5 * p.scale(floor.z + 0.15),
        0.2,
      );
    }
    final desk = look.layout.spotOf(DecorItem.deskLamp);
    if (desk != null) {
      final z = desk.z + 0.05;
      final head = p.p(desk.x + 0.22, desk.y + 0.37, z);
      final s = p.scale(z);
      final pool = p.p(desk.x + 0.25, desk.y, z + 0.05);
      final cone = Path()
        ..moveTo(head.dx - 0.04 * s, head.dy)
        ..lineTo(head.dx + 0.1 * s, head.dy)
        ..lineTo(pool.dx + 0.3 * s, pool.dy)
        ..lineTo(pool.dx - 0.3 * s, pool.dy)
        ..close();
      c.drawPath(
        cone,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              RoomLight.lampColor.withValues(alpha: (0.4 * on).clamp(0, 1)),
              RoomLight.lampColor.withValues(alpha: (0.08 * on).clamp(0, 1)),
            ],
          ).createShader(cone.getBounds())
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3),
      );
      c.drawOval(
        Rect.fromCenter(center: pool, width: 0.7 * s, height: 0.14 * s),
        Paint()
          ..color = RoomLight.lampColor.withValues(
            alpha: (0.35 * on).clamp(0, 1),
          )
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5),
      );
      glow(head, 0.35 * s, 0.4);
    }
    if (look.has(DecorItem.shelfLights)) {
      final x0 = look.geom.x0, x1 = look.geom.x1;
      final r = p.rect(x0, look.geom.legs, x1, look.geom.top, Room.caseDepth);
      c.drawRRect(
        RRect.fromRectAndRadius(
          r.inflate(r.width * 0.15),
          Radius.circular(r.width * 0.3),
        ),
        Paint()
          ..color = RoomLight.lampColor.withValues(
            alpha: (0.12 * on).clamp(0, 1),
          )
          ..maskFilter = MaskFilter.blur(BlurStyle.normal, r.width * 0.15),
      );
    }
  }
}

/// Noktaların dışbükey zarfı (ışık hüzmesi için).
List<Offset> _hull(List<Offset> pts) {
  final s = [
    ...pts,
  ]..sort((a, b) => a.dx != b.dx ? a.dx.compareTo(b.dx) : a.dy.compareTo(b.dy));
  double cross(Offset o, Offset a, Offset b) =>
      (a.dx - o.dx) * (b.dy - o.dy) - (a.dy - o.dy) * (b.dx - o.dx);
  final lower = <Offset>[], upper = <Offset>[];
  for (final p in s) {
    while (lower.length >= 2 &&
        cross(lower[lower.length - 2], lower.last, p) <= 0) {
      lower.removeLast();
    }
    lower.add(p);
  }
  for (final p in s.reversed) {
    while (upper.length >= 2 &&
        cross(upper[upper.length - 2], upper.last, p) <= 0) {
      upper.removeLast();
    }
    upper.add(p);
  }
  return [...lower..removeLast(), ...upper..removeLast()];
}
