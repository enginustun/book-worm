import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart' show ValueListenable;
import 'package:material_ui/material_ui.dart';

import 'room_scene.dart';
import 'sun.dart';
import 'weather.dart';

/// Testlerde kapatılır: sürekli kare isteyen hareket `pumpAndSettle`'ı bitirmez.
bool roomOutsideAnimated = true;

/// Pencerenin dışı: derinlikli boğaz manzarası. Ufuk, karşı yaka, köprü, deniz
/// ve yakın çatılar katman katmandır; gemiler, arabalar, kuşlar, yağmur ve kar
/// saat ([clock], saniye) ile hareket eder. Sabit katmanlar bir kez kaydedilir
/// (sahne ya da ışık değişince yeniden), her karede yalnız hareket edenler
/// çizilir.
class RoomOutsidePainter extends CustomPainter {
  RoomOutsidePainter({
    required this.proj,
    required this.light,
    required this.clock,
  }) : super(repaint: clock);

  final Proj proj;
  final RoomLight light;
  final ValueListenable<double> clock;

  // Pencere düzleminde birim koordinat: u (0 arka, 1 ön), v (0 zemin, 1 tavan).
  static const _h = 0.46; // ufuk çizgisi (v)
  static const _eye = 90.0; // gözün denizden yüksekliği (m)
  static const _f = 1.4; // odak (pencere ~66° görür)

  // Sabit katmanların önbelleği.
  static ({String key, ui.Picture back, ui.Picture bridge, ui.Picture front})?
  _cache;
  static ui.Picture? _cloudPic;
  static String? _cloudKey;

  /// Pencere düzlemindeki (u, v) noktasının ekran yeri. Pencere yan duvarda
  /// eğik görünse de dışarısı gerçekte uzaktadır: ufuk çizgisi ekranda tam
  /// yatay (bakış hizasında) olur ve v sabitken çizgiler yataydır; böylece
  /// gemiler düz bir çizgide ilerler. Yatay konum camın iki kenarı arasında
  /// doğrusal dağılır (aynı hızda giden gemi ekranda aynı hızda gider).
  Offset _at(double u, double v) {
    final (z0, z1) = Room.windowZ;
    final (y0, y1) = Room.windowY;
    const R = Room.right;
    final xa = proj.p(R, (y0 + y1) / 2, z0).dx;
    final xb = proj.p(R, (y0 + y1) / 2, z1).dx;
    final k = proj.scale((z0 + z1) / 2) * (y1 - y0);
    return Offset(xa + (xb - xa) * u, proj.vanishing.dy - (v - _h) * k);
  }

  double get _sc {
    final (z0, z1) = Room.windowZ;
    return proj.scale((z0 + z1) / 2);
  }

  Path _glass() {
    final (z0, z1) = Room.windowZ;
    final (y0, y1) = Room.windowY;
    const R = Room.right;
    // Çerçeve duvardan 3 mm önde çizilir; yakın kenarda perspektif bu farkı
    // birkaç piksele çıkarır. Manzarayı çerçevenin altına doğru biraz içeri
    // alarak duvarla çerçeve arasında boşluk kalmasını önlüyoruz.
    const e = 0.02;
    return proj.quad([
      (R, y0 + e, z0 + e),
      (R, y1 - e, z0 + e),
      (R, y1 - e, z1 - e),
      (R, y0 + e, z1 - e),
    ]);
  }

  /// Sabit katmanların önbellek anahtarı.
  String get _key {
    final l = light;
    return [
      proj.height.round(),
      proj.ox.round(),
      (l.sun.elevation * 2).round(),
      l.sun.azimuth.round(),
      l.weather.index,
      (l.lamps * 10).round(),
    ].join('/');
  }

  /// Pencere düzleminde [v0] ile [v1] arası şerit (u taşırılmış).
  Path _band(double v0, double v1) => Path()
    ..addPolygon([
      _at(-0.3, v0),
      _at(1.3, v0),
      _at(1.3, v1),
      _at(-0.3, v1),
    ], true);

  ui.Picture _record(void Function(Canvas) draw) {
    final rec = ui.PictureRecorder();
    final c = Canvas(rec);
    c.clipPath(_glass());
    draw(c);
    return rec.endRecording();
  }

  @override
  void paint(Canvas canvas, Size size) {
    final key = _key;
    var cache = _cache;
    if (cache == null || cache.key != key) {
      cache = (
        key: key,
        back: _record(_paintBack),
        bridge: _record(_paintBridgeStructure),
        front: _record(_paintFront),
      );
      _cache = cache;
    }
    final t = clock.value;
    canvas.save();
    canvas.clipPath(_glass());
    canvas.drawPicture(cache.back);
    _clouds(canvas, t, key);
    _waves(canvas, t);
    _seaLife(canvas, t, far: true);
    canvas.drawPicture(cache.bridge);
    _traffic(canvas, t);
    _seaLife(canvas, t, far: false);
    canvas.drawPicture(cache.front);
    _birds(canvas, t);
    _precipitation(canvas, t);
    _haze(canvas);
    canvas.restore();
  }

  @override
  bool shouldRepaint(RoomOutsidePainter old) =>
      old.proj.height != proj.height ||
      old.light != light ||
      old.clock != clock;

  // ---------------------------------------------------------------- renkler

  RoomLight get l => light;
  double get _day => smoothstep(-7, 10, l.sun.elevation);
  double get _glow => math.max(0.0, 1 - (l.sun.elevation - 2).abs() / 10);
  double get _night => 1 - smoothstep(-8, 6, l.sun.elevation);
  WeatherKind get _w => l.weather;

  Color _tone(Color night, Color day, Color dusk, {double dusky = 0.85}) =>
      Color.lerp(Color.lerp(night, day, _day), dusk, _glow * dusky)!;

  /// Sis için uzaktaki rengi gökyüzüne yaklaştırır ([depth] 0 yakın, 1 uzak).
  Color _fogged(Color c, double depth) => Color.lerp(
    c,
    l.skyBottom,
    ((_w.haze * 0.8 + 0.12) * depth + _w.haze * 0.2).clamp(0.0, 1.0),
  )!;

  double _bodyU(double az) => 0.5 + (az - 250) / 115;
  double _bodyV(double e) => _h + e * 0.0085;

  // ---------------------------------------------------------- sabit: arka

  void _paintBack(Canvas c) {
    final sc = _sc;
    final sun = l.sun;
    final el = sun.elevation;
    // Pencere yan duvarda olduğu için yatay çizgiler eğik görünür: gökyüzü ve
    // deniz dörtgen olarak (u ve v taşırılarak) çizilir.
    final skyPath = _band(_h, 1.7);
    final skyRect = skyPath.getBounds();
    c.drawPath(
      skyPath,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [l.skyTop, l.skyBottom],
        ).createShader(skyRect),
    );
    if (l.stars > 0) {
      final rnd = math.Random(3);
      final star = Paint()
        ..color = Colors.white.withValues(
          alpha: 0.85 * l.stars * (1 - _w.cloud * 0.9),
        );
      for (var i = 0; i < 40; i++) {
        c.drawCircle(
          _at(rnd.nextDouble(), _h + 0.12 + rnd.nextDouble() * (1 - _h - 0.12)),
          0.5 + rnd.nextDouble() * 0.9,
          star,
        );
      }
    }
    // Güneş (yalnız akşam batarken pencereden görünür) ve ay.
    void body(double az, double e, {required bool moon}) {
      final u = _bodyU(az), v = _bodyV(e);
      if (u < -0.1 || u > 1.1 || v > 1.1 || e < (moon ? 3 : -3)) return;
      final vis = 1 - _w.cloud * (moon ? 0.85 : 0.9);
      final o = _at(u, v);
      final r = (moon ? 0.06 : 0.09) * sc;
      final glowColor = moon ? const Color(0xFFDCE6FF) : l.sunColor;
      c.drawCircle(
        o,
        r * 6,
        Paint()
          ..shader = RadialGradient(
            colors: [
              glowColor.withValues(alpha: (moon ? 0.25 : 0.65) * vis),
              Colors.transparent,
            ],
          ).createShader(Rect.fromCircle(center: o, radius: r * 6)),
      );
      c.drawCircle(
        o,
        r,
        Paint()
          ..color =
              (moon
                      ? const Color(0xFFF4F1E4)
                      : Color.lerp(l.sunColor, Colors.white, 0.55)!)
                  .withValues(alpha: vis),
      );
      if (moon) {
        c.drawCircle(
          o + Offset(r * 0.45, -r * 0.2),
          r * 0.9,
          Paint()..color = Color.lerp(l.skyTop, l.skyBottom, v.clamp(0, 1))!,
        );
      }
    }

    body(sun.azimuth, el, moon: false);
    body((sun.azimuth + 180) % 360, -el * 0.8, moon: true);
    final sunU = _bodyU(sun.azimuth);
    if (_glow > 0 && sunU > -0.4 && sunU < 1.4) {
      final o = _at(sunU, _h);
      final r = 1.3 * sc;
      c.drawCircle(
        o,
        r,
        Paint()
          ..shader = RadialGradient(
            colors: [
              const Color(0xFFFF8A4C)
                  .withValues(alpha: 0.55 * _glow * (1 - _w.cloud * 0.6)),
              Colors.transparent,
            ],
          ).createShader(Rect.fromCircle(center: o, radius: r)),
      );
    }

    // Karşı yaka: üç sıra tepe, uzaktan yakına koyulaşır (hava perspektifi).
    final far = _tone(
      const Color(0xFF0B1022),
      const Color(0xFF8499B3),
      const Color(0xFF5B4468),
    );
    for (var layer = 0; layer < 3; layer++) {
      final depth = 1 - layer / 3;
      final base = Color.lerp(
        far,
        l.skyBottom,
        0.55 * depth * (0.5 + _day * 0.5),
      )!;
      final col = _fogged(base, depth);
      final hr = math.Random(5 + layer * 7);
      final amp = 0.075 - layer * 0.012;
      final pts = <Offset>[_at(-0.05, _h - 0.01)];
      var hv = 0.03 + layer * 0.004;
      for (var k = 0; k <= 22; k++) {
        hv = (hv + (hr.nextDouble() - 0.5) * 0.035).clamp(0.012, amp);
        final ku = -0.05 + k * 0.05;
        // Güneşin battığı yerde tepeler alçalır: boğazın çıkışı.
        final gap = smoothstep(0.03, 0.14, (ku - sunU).abs());
        pts.add(_at(ku, _h + 0.004 + (hv - 0.004) * gap - layer * 0.004));
      }
      pts.add(_at(1.05, _h - 0.01));
      c.drawPath(Path()..addPolygon(pts, true), Paint()..color = col);
    }
    // Yakadaki kasaba: küçük evler, bir cami (kubbe ve iki minare).
    final town = _fogged(
      _tone(
        const Color(0xFF080C1A),
        const Color(0xFF6D7C94),
        const Color(0xFF4A3A58),
      ),
      0.5,
    );
    final tr = math.Random(31);
    for (var u = 0.0; u < 0.5; u += 0.012 + tr.nextDouble() * 0.014) {
      final hh = 0.006 + tr.nextDouble() * 0.012;
      final w = 0.01 + tr.nextDouble() * 0.01;
      final v0 =
          _h + 0.004 + 0.006 * (1 - smoothstep(0.03, 0.14, (u - sunU).abs()));
      c.drawRect(
        Rect.fromPoints(_at(u, v0), _at(u + w, v0 + hh)),
        Paint()..color = town,
      );
      if (_night > 0.05 && tr.nextDouble() < 0.55) {
        c.drawCircle(
          _at(u + w / 2, v0 + hh / 2),
          0.0035 * sc,
          Paint()
            ..color = const Color(0xFFFFD27A).withValues(alpha: 0.9 * _night),
        );
      }
    }
    const mu = 0.1;
    final mb = _h + 0.014;
    c.drawArc(
      Rect.fromCenter(center: _at(mu, mb), width: 0.1 * sc, height: 0.1 * sc),
      math.pi,
      math.pi,
      true,
      Paint()..color = town,
    );
    for (final dx in [-0.045, 0.045]) {
      final a = _at(mu + dx, mb - 0.004), t = _at(mu + dx, mb + 0.075);
      c.drawLine(
        a,
        t,
        Paint()
          ..color = town
          ..strokeWidth = 0.018 * sc,
      );
      c.drawCircle(t, 0.011 * sc, Paint()..color = town);
    }

    // Deniz: ufukta gökyüzünün rengi, yakında koyu; ufka doğru dalga sıraları.
    final seaTop = _tone(
      const Color(0xFF0F1A38),
      const Color(0xFF86AEC8),
      const Color(0xFFE59A7C),
    );
    final seaBottom = _tone(
      const Color(0xFF070B1A),
      const Color(0xFF2F6384),
      const Color(0xFF3B3F6A),
    );
    final grayFactor = _w.cloud * 0.55;
    final seaPath = _band(-0.8, _h);
    final sea = seaPath.getBounds();
    c.drawPath(
      seaPath,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Color.lerp(seaTop, l.skyBottom, grayFactor)!,
            Color.lerp(seaBottom, const Color(0xFF3A4452), grayFactor * 0.8)!,
          ],
        ).createShader(sea),
    );
  }

  // ------------------------------------------------------ bulutlar (kayar)

  void _clouds(Canvas canvas, double t, String key) {
    final ck = '${key}c';
    if (_cloudKey != ck || _cloudPic == null) {
      final rec = ui.PictureRecorder();
      _paintClouds(Canvas(rec));
      _cloudPic = rec.endRecording();
      _cloudKey = ck;
    }
    // Bir pencere eni kadar kaydıkça başa sarar (üç kopya yan yana).
    final speed = 0.004 * (0.5 + _w.cloud);
    final shift = (t * speed) % 1.0;
    final dir = _at(1, 0.5) - _at(0, 0.5);
    for (final k in [-1, 0, 1]) {
      canvas.save();
      canvas.translate(dir.dx * (shift + k), dir.dy * (shift + k));
      canvas.drawPicture(_cloudPic!);
      canvas.restore();
    }
  }

  /// Bir pencere eninde (u 0..1) bulutlar.
  void _paintClouds(Canvas c) {
    final sc = _sc;
    final cover = _w.cloud;
    if (cover <= 0.02) return;
    final cloudTop = _tone(
      const Color(0xFF2B3558),
      Color.lerp(
        const Color(0xFFFFFFFF),
        const Color(0xFF9AA3AF),
        cover * 0.7,
      )!,
      const Color(0xFFFFC09A),
    );
    final cloudBase = _tone(
      const Color(0xFF141A33),
      Color.lerp(const Color(0xFFA3AFC2), const Color(0xFF5A6270), cover)!,
      const Color(0xFFB45B78),
      dusky: 0.9,
    );
    final sunU = _bodyU(l.sun.azimuth);
    final rnd = math.Random(21);
    final count = (6 + cover * 14).round();
    final sigma = 0.05 * sc;
    for (var i = 0; i < count; i++) {
      final cu = rnd.nextDouble();
      final low = i < count ~/ 2;
      final cv = low
          ? _h + 0.04 + rnd.nextDouble() * 0.16
          : _h + 0.24 + rnd.nextDouble() * (1 - _h - 0.3);
      final w = (low ? 0.5 : 0.32) + rnd.nextDouble() * 0.3;
      final hh = low ? 0.045 : 0.09;
      final near = _glow * (1 - ((cu - sunU).abs() * 1.5).clamp(0.0, 1.0));
      final top = Color.lerp(cloudTop, const Color(0xFFFFD2A0), near * 0.6)!;
      for (var j = 0; j < 5; j++) {
        final bu = cu + (j - 2) * w * 0.2 + (rnd.nextDouble() - 0.5) * 0.04;
        final bw = w * (0.3 + rnd.nextDouble() * 0.2);
        final bh = hh * (0.7 + rnd.nextDouble() * 0.7);
        final o = _at(bu, cv + (rnd.nextDouble() - 0.5) * 0.02);
        final size = Size(bw * 1.85 * sc, bh * 2.4 * sc);
        final blur = Paint()
          ..maskFilter = MaskFilter.blur(BlurStyle.normal, sigma);
        c.drawOval(
          Rect.fromCenter(
            center: o + Offset(0, size.height * 0.16),
            width: size.width,
            height: size.height,
          ),
          blur..color = cloudBase.withValues(alpha: 0.75 * (0.4 + cover * 0.6)),
        );
        c.drawOval(
          Rect.fromCenter(
            center: o - Offset(0, size.height * 0.1),
            width: size.width * 0.9,
            height: size.height * 0.75,
          ),
          blur..color = top.withValues(alpha: 0.85 * (0.4 + cover * 0.6)),
        );
      }
    }
  }

  // ----------------------------------------------------------- köprü

  // Köprü, referans fotoğraftaki gibi açılı görünür: yakın ucu sol altta
  // büyük, uzak ucu sağda ufka yakın ve küçük. Ekseni (d, s) düzleminde bir
  // doğrudur; d bakıştaki uzaklık, s yanal yer (metre).
  static const _bd0 = 240.0, _bd1 = 1400.0;
  static const _tower1 = 430.0, _tower2 = 920.0;
  static const _deckH = 64.0; // tabliye denizden yükseklik
  static const _towerH = 200.0;

  /// Eksenin [d] uzaklığındaki yanal yeri.
  double _bs(double d) => -160 + 1.265 * (d - _tower1);

  /// Köprü ekseninde [d] uzaklığında, yanal [w] metre (±16: iki kenar) ve
  /// denizden [h] metre yüksekteki nokta (pencere düzleminde ekran yeri).
  ///
  /// Yanal kayma bütün köprüde aynı (eğik paralel) yönde çizilir: yakın kenar
  /// ekranda sola ve biraz aşağıda, uzak kenar sağa ve yukarıdadır. Böylece
  /// bütün kuleler, halatlar ve tabliye tek bir bakış açısını paylaşır; kule
  /// ayakları hep aynı yöne dönük görünür.
  Offset _bp(double d, double w, double h) {
    final u = 0.5 + _bs(d) * _f / (d * 1.85);
    final v = _h + (h - _eye) * _f / (d * 2.42);
    final pm = _f * _sc / d;
    return _at(u, v) + Offset(w * 0.7 * pm, -w * 0.16 * pm);
  }

  /// Ana halatın yüksekliği: kuleler arasında sarkar, dışarıda tabliyeye iner.
  double _cableH(double d) {
    if (d >= _tower1 && d <= _tower2) {
      final x = (d - _tower1) / (_tower2 - _tower1);
      return _towerH - (_towerH - _deckH - 22) * 4 * x * (1 - x);
    }
    if (d < _tower1) {
      final x = (d - _bd0) / (_tower1 - _bd0);
      return _deckH + 6 + (_towerH - _deckH - 6) * math.pow(x, 1.4);
    }
    final x = (_bd1 - d) / (_bd1 - _tower2);
    return _deckH + 6 + (_towerH - _deckH - 6) * math.pow(x, 1.4);
  }

  /// Köprünün sabit yapısı: tabliye, kuleler, ana halatlar, askılar.
  void _paintBridgeStructure(Canvas c) {
    final base = _tone(
      const Color(0xFF05070F),
      const Color(0xFF6B7587),
      const Color(0xFF45384F),
    );
    // Uzaklaştıkça havaya karışır (referanstaki sisli görünüm).
    Color tint(double d) => _fogged(
      Color.lerp(base, l.skyBottom, ((d - 300) / 1400).clamp(0.0, 0.5))!,
      0.35,
    );
    // Tabliye: yol yüzeyi (üstten görünür) ve yan kirişi.
    final road = <Offset>[
      for (var d = _bd0; d <= _bd1; d += 20) _bp(d, -16, _deckH),
      for (var d = _bd1; d >= _bd0; d -= 20) _bp(d, 16, _deckH),
    ];
    c.drawPath(
      Path()..addPolygon(road, true),
      Paint()..color = Color.lerp(tint(600), const Color(0xFF2A2D36), 0.45)!,
    );
    // Yan kiriş: yakın kenardan aşağı.
    for (var d = _bd0; d < _bd1; d += 20) {
      c.drawPath(
        Path()..addPolygon([
          _bp(d, -16, _deckH),
          _bp(d + 20, -16, _deckH),
          _bp(d + 20, -16, _deckH - 5),
          _bp(d, -16, _deckH - 5),
        ], true),
        Paint()..color = tint(d),
      );
    }
    // Şerit çizgisi.
    final lane = Path();
    for (var d = _bd0; d <= _bd1; d += 20) {
      final o = _bp(d, 0, _deckH);
      d == _bd0 ? lane.moveTo(o.dx, o.dy) : lane.lineTo(o.dx, o.dy);
    }
    c.drawPath(
      lane,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.5
        ..color = Colors.white.withValues(alpha: 0.25),
    );
    // Kuleler: yakın ve uzak ayak, üç çapraz kiriş (referans gibi).
    for (final td in [_tower1, _tower2]) {
      final col = tint(td);
      final pm = _f * _sc / td;
      for (final w in [-16.0, 16.0]) {
        c.drawLine(
          _bp(td, w, 0),
          _bp(td, w, _towerH),
          Paint()
            ..color = col
            ..strokeWidth = math.max(1.2, 6 * pm),
        );
      }
      // Kule ayaklarının altında su içinde temel bloğu.
      c.drawPath(
        Path()..addPolygon([
          _bp(td, -19, 0),
          _bp(td, 19, 0),
          _bp(td, 19, 7),
          _bp(td, -19, 7),
        ], true),
        Paint()..color = Color.lerp(col, Colors.black, 0.18)!,
      );
      for (final h in [_towerH - 6, 140.0, _deckH - 2]) {
        c.drawLine(
          _bp(td, -16, h),
          _bp(td, 16, h),
          Paint()
            ..color = col
            ..strokeWidth = math.max(0.8, 3.2 * pm),
        );
      }
    }
    // Ana halatlar (yakın ve uzak kenar), askılar.
    for (final w in [-16.0, 16.0]) {
      final path = Path();
      var first = true;
      for (var d = _bd0; d <= _bd1; d += 10) {
        final o = _bp(d, w, _cableH(d));
        first ? path.moveTo(o.dx, o.dy) : path.lineTo(o.dx, o.dy);
        first = false;
      }
      c.drawPath(
        path,
        Paint()
          ..color = tint(600)
          ..style = PaintingStyle.stroke
          ..strokeWidth = math.max(0.8, 2.2 * _f * _sc / 600),
      );
      final hang = Paint()
        ..color = tint(600).withValues(alpha: 0.75)
        ..strokeWidth = 0.4;
      for (var d = _bd0 + 10; d <= _bd1; d += 22) {
        if ((d - _tower1).abs() < 8 || (d - _tower2).abs() < 8) continue;
        c.drawLine(_bp(d, w, _cableH(d)), _bp(d, w, _deckH), hang);
      }
    }
    // Geceleri tabliye kenar ışıkları, halat ışıkları, kule uçlarında kırmızı.
    if (_night > 0.05) {
      final sc = _sc;
      final lit = Paint()
        ..color = const Color(0xFFFFD9A0).withValues(alpha: 0.95 * _night);
      final refl = Paint()
        ..color = const Color(0xFFFFD9A0).withValues(alpha: 0.2 * _night)
        ..strokeWidth = 0.9;
      for (var d = _bd0; d <= _bd1; d += 24) {
        for (final w in [-16.0, 16.0]) {
          final o = _bp(d, w, _deckH + 1);
          c.drawCircle(o, math.max(0.7, 0.9 * _f * sc / d * 2.2), lit);
        }
        final r = _bp(d, -16, -_deckH * 0.35);
        c.drawLine(r, r + Offset(0, 0.045 * sc), refl);
      }
      final blue = Paint()
        ..color = const Color(0xFF8EC4FF).withValues(alpha: 0.5 * _night);
      for (var d = _bd0; d <= _bd1; d += 40) {
        c.drawCircle(_bp(d, -16, _cableH(d)), 0.9, blue);
      }
      for (final td in [_tower1, _tower2]) {
        for (final w in [-16.0, 16.0]) {
          c.drawCircle(
            _bp(td, w, _towerH + 3),
            math.max(1.0, 3.2 * _f * sc / td),
            Paint()..color = const Color(0xFFFF4A3A).withValues(alpha: _night),
          );
        }
      }
    }
  }

  /// Köprüdeki arabalar: iki yönde, dört şeritte, kendi hızlarında; gittikleri
  /// yönde farları yanar.
  void _traffic(Canvas c, double t) {
    final n = _night;
    const palette = [
      Color(0xFFC0392B),
      Color(0xFF2E4A7D),
      Color(0xFFE8E4DA),
      Color(0xFF2B2B2B),
      Color(0xFFD9A93B),
      Color(0xFF4C7A4A),
    ];
    const lanes = [-11.0, -5.5, 5.5, 11.0];
    final len = _bd1 - _bd0;
    for (var i = 0; i < 40; i++) {
      final r = math.Random(i * 97 + 3);
      final lane = lanes[i % 4];
      final away = lane > 0; // uzağa (sağa) giden şeritler
      final speed = 9 + r.nextDouble() * 9; // m/s (görsel olarak yavaş)
      final pos =
          ((r.nextDouble() * len + (away ? 1 : -1) * t * speed) % len + len) %
          len;
      final d = _bd0 + pos;
      final pm = _f * _sc / d;
      final o = _bp(d, lane, _deckH + 0.6);
      final col = _fogged(
        palette[r.nextInt(palette.length)],
        (d / 1500).clamp(0.0, 1.0),
      );
      final w = 4.6 * pm * 0.9, h = 1.7 * pm;
      final rect = Rect.fromCenter(
        center: o - Offset(0, h / 2),
        width: math.max(w, 1.6),
        height: math.max(h, 1.0),
      );
      c.drawRRect(
        RRect.fromRectAndRadius(rect, Radius.circular(rect.height * 0.3)),
        Paint()..color = Color.lerp(col, Colors.black, n * 0.55)!,
      );
      if (n > 0.1) {
        final front = away ? rect.centerRight : rect.centerLeft;
        final back = away ? rect.centerLeft : rect.centerRight;
        c.drawCircle(
          front,
          math.max(1.6, h * 1.5),
          Paint()..color = const Color(0xFFFFE9A0).withValues(alpha: 0.22 * n),
        );
        c.drawCircle(
          front,
          math.max(0.7, h * 0.35),
          Paint()..color = const Color(0xFFFFF2B0).withValues(alpha: n),
        );
        c.drawCircle(
          back,
          math.max(0.6, h * 0.3),
          Paint()..color = const Color(0xFFFF3B30).withValues(alpha: n),
        );
      }
    }
  }

  // ------------------------------------------------------------- deniz

  /// Denizin hafif hareketi: dalga çizgileri yavaşça kayar ve parlar, uzakta
  /// sık ve ince, yakında seyrek ve kalın; güneş alçakken suyun üstünde
  /// kırpışan bir parıltı yolu oluşur.
  void _waves(Canvas c, double t) {
    final wr = math.Random(8);
    for (var i = 0; i < 90; i++) {
      final d = 115 + math.pow(wr.nextDouble(), 2.0) * 1300;
      final v = _h - _eye * _f / (d * 2.42);
      final u0 = wr.nextDouble();
      final len = (0.015 + wr.nextDouble() * 0.05) * (120 / d + 0.4);
      final phase = wr.nextDouble() * 6.28;
      // Dalgalar rüzgârla yavaşça kayar (yakında daha çabuk görünür).
      final u = ((u0 + t * 0.9 * _f / (d * 1.85)) % 1.5) - 0.25;
      final twinkle = 0.55 + 0.45 * math.sin(t * 1.4 + phase);
      final bob = math.sin(t * 0.9 + phase) * 0.0012;
      c.drawLine(
        _at(u, v + bob),
        _at(u + len, v + bob),
        Paint()
          ..color = Colors.white.withValues(
            alpha: (0.08 + 0.14 * _day) * twinkle * (1 - _w.haze * 0.6),
          )
          ..strokeWidth = 0.3 + 0.8 * (120 / d).clamp(0.0, 1.0),
      );
    }
    final el = l.sun.elevation;
    final sunU = _bodyU(l.sun.azimuth);
    if (el > -1 && sunU > -0.3 && sunU < 1.3 && _w.cloud < 0.85) {
      final g = _Seq(14);
      final strength = smoothstep(-1, 4, el) * (1 - _w.cloud);
      for (var i = 0; i < 60; i++) {
        final k = g.next();
        final v = _h - 0.012 - k * (_h - 0.05);
        final spread = 0.01 + 0.06 * k;
        final u = sunU + (g.next() - 0.5) * spread * 2;
        final tw = math.max(0.0, math.sin(t * (1.6 + g.next()) + i * 1.7));
        c.drawLine(
          _at(u, v),
          _at(u + 0.015 + 0.03 * k, v),
          Paint()
            ..color = Color.lerp(
              l.sunColor,
              Colors.white,
              0.35,
            )!.withValues(alpha: 0.6 * strength * tw)
            ..strokeWidth = 0.7 + 0.8 * k,
        );
      }
    }
  }

  // ------------------------------------------------------------ gemiler

  static const _ships = [
    (kind: 0, d: 330.0, period: 230.0, phase: 0.1, dir: 1), // vapur
    (kind: 1, d: 700.0, period: 420.0, phase: 0.55, dir: -1), // tanker
    (kind: 2, d: 520.0, period: 360.0, phase: 0.8, dir: 1), // yük
    (kind: 3, d: 190.0, period: 190.0, phase: 0.35, dir: -1), // yelkenli
    (kind: 0, d: 260.0, period: 300.0, phase: 0.9, dir: -1),
  ];

  void _seaLife(Canvas c, double t, {required bool far}) {
    // Köprünün arkasında kalanlar d > 480, önünde kalanlar d <= 480.
    for (final (i, s) in _ships.indexed) {
      if ((s.d > 480) != far) continue;
      _ship(c, t, i, s);
    }
    // Derinlik ekseninde (izleyiciye doğru / uzaklaşan) giden gemiler.
    for (final (i, s) in _depthShips.indexed) {
      final d = _depthShipD(t, s);
      if ((d > 480) != far) continue;
      _depthShip(c, t, i, s, d);
    }
  }

  // Yanal konum [s] sabit; derinlik d zamanla değişir. toward: izleyiciye doğru.
  static const _depthShips = [
    (kind: 1, s: -45.0, period: 560.0, phase: 0.3, toward: false),
    (kind: 0, s: 130.0, period: 400.0, phase: 0.7, toward: true),
    (kind: 2, s: 230.0, period: 640.0, phase: 0.05, toward: false),
  ];

  double _depthShipD(
    double t,
    ({int kind, double s, double period, double phase, bool toward}) s,
  ) {
    final f = ((t / s.period) + s.phase) % 1.0;
    return s.toward ? 1300 - f * 1100 : 200 + f * 1100;
  }

  Offset _dp(double d, double s, double h) =>
      _at(0.5 + s * _f / (d * 1.85), _h + (h - _eye) * _f / (d * 2.42));

  void _depthShip(
    Canvas c,
    double t,
    int idx,
    ({int kind, double s, double period, double phase, bool toward}) sp,
    double d,
  ) {
    final f = ((t / sp.period) + sp.phase) % 1.0;
    final fade = math.min(1.0, math.min(f, 1 - f) / 0.06);
    final night = _night;
    final pm = _f * _sc / d;
    final bob = math.sin(t * 0.7 + idx * 2.1) * 0.3 * pm;
    final o = _dp(d, sp.s, 0) + Offset(0, bob);
    final beam = switch (sp.kind) {
      1 => 30.0,
      2 => 26.0,
      _ => 13.0,
    };
    final tone = Color.lerp(
      Colors.white,
      const Color(0xFF8FA3C0),
      night * 0.6,
    )!;
    final bool lay = fade < 0.999;
    if (lay) {
      c.saveLayer(null, Paint()..color = Colors.white.withValues(alpha: fade));
    }
    // İz: geminin gerisinde, derinlik boyunca yumuşak köpük şeridi.
    const puffs = 18;
    final trail = 40.0 + beam * 6;
    for (var i = puffs; i >= 1; i--) {
      final k = i / puffs;
      final dd = sp.toward ? d + trail * k : d - trail * k;
      if (dd < 120) continue;
      final pp = _dp(dd, sp.s, 0) + Offset(0, 0.4 * _f * _sc / dd);
      final q = _f * _sc / dd;
      final wob = math.sin(i * 1.7 + t * 0.2) * beam * 0.1 * k * q;
      c.drawOval(
        Rect.fromCenter(
          center: pp + Offset(wob, 0),
          width: beam * (0.8 + 0.9 * k) * q,
          height: (2.0 + 3 * k) * q,
        ),
        Paint()
          ..color = tone.withValues(alpha: 0.3 * math.pow(1 - k, 1.3))
          ..maskFilter = MaskFilter.blur(
            BlurStyle.normal,
            math.max(1.0, 1.6 * q),
          ),
      );
    }
    Color hull(Color c0) => Color.lerp(
      _fogged(c0, (d / 800).clamp(0.0, 1.0)),
      Colors.black,
      night * 0.6,
    )!;
    Offset pt(double x, double y) => o + Offset(x * pm, -y * pm);
    void poly(List<Offset> pts, Color col) =>
        c.drawPath(Path()..addPolygon(pts, true), Paint()..color = col);
    final hw = beam / 2;
    final (Color body, Color boot, Color house) = switch (sp.kind) {
      1 => (
        const Color(0xFF5E2B26),
        const Color(0xFF3B3B3F),
        const Color(0xFFD9D4CA),
      ),
      2 => (
        const Color(0xFF2E3D52),
        const Color(0xFF26303F),
        const Color(0xFFE8E4DA),
      ),
      _ => (
        const Color(0xFFF1EDE4),
        const Color(0xFFB03A2E),
        const Color(0xFFE6E0D4),
      ),
    };
    final hullH = sp.kind == 0 ? 4.0 : 7.0;
    // Gövde: dipte biraz dar, üstte geniş.
    poly([
      pt(-hw * 0.8, 0),
      pt(hw * 0.8, 0),
      pt(hw, hullH),
      pt(-hw, hullH),
    ], hull(body));
    poly([
      pt(-hw * 0.8, 0),
      pt(hw * 0.8, 0),
      pt(hw * 0.85, 1.6),
      pt(-hw * 0.85, 1.6),
    ], hull(boot));
    if (sp.toward) {
      // Pruva: güvertede alçak, arkada köprüüstü görünür.
      poly([
        pt(-hw * 0.5, hullH),
        pt(hw * 0.5, hullH),
        pt(0, hullH + 1.2),
      ], hull(body));
    }
    final hx = sp.toward ? hw * 0.55 : hw * 0.7;
    final hh = sp.kind == 0 ? 10.0 : 20.0;
    if (sp.kind == 2) {
      const boxes = [
        Color(0xFFC0392B),
        Color(0xFF2E86C1),
        Color(0xFFD4AC0D),
        Color(0xFF27AE60),
      ];
      final r = math.Random(idx * 7);
      for (var row = 0; row < 3; row++) {
        for (var j = -2; j < 2; j++) {
          poly([
            pt(j * hw * 0.45, hullH + row * 2.6),
            pt((j + 1) * hw * 0.45, hullH + row * 2.6),
            pt((j + 1) * hw * 0.45, hullH + (row + 1) * 2.6),
            pt(j * hw * 0.45, hullH + (row + 1) * 2.6),
          ], hull(boxes[r.nextInt(boxes.length)]));
        }
      }
    }
    poly([
      pt(-hx, hullH),
      pt(hx, hullH),
      pt(hx, hullH + hh),
      pt(-hx, hullH + hh),
    ], hull(house));
    poly([
      pt(-hx, hullH + hh),
      pt(hx, hullH + hh),
      pt(hx * 0.8, hullH + hh + 2.5),
      pt(-hx * 0.8, hullH + hh + 2.5),
    ], hull(const Color(0xFFB9B3A8)));
    if (sp.kind != 2) {
      poly(
        [
          pt(-1.5, hullH + hh + 2.5),
          pt(1.5, hullH + hh + 2.5),
          pt(1.2, hullH + hh + 8),
          pt(-1.2, hullH + hh + 8),
        ],
        hull(sp.kind == 0 ? const Color(0xFFC0392B) : const Color(0xFF444444)),
      );
    }
    if (night > 0.1) {
      const lit = Color(0xFFFFD27A);
      for (var x = -hx + 1.5; x < hx; x += 3) {
        c.drawCircle(
          pt(x, hullH + hh * 0.5),
          0.7 * pm,
          Paint()..color = lit.withValues(alpha: night),
        );
      }
      c.drawCircle(
        pt(-hx, hullH + 3),
        0.8 * pm,
        Paint()..color = const Color(0xFFE53935).withValues(alpha: night),
      );
      c.drawCircle(
        pt(hx, hullH + 3),
        0.8 * pm,
        Paint()..color = const Color(0xFF3DDB6A).withValues(alpha: night),
      );
      c.drawLine(
        pt(0, -0.5),
        pt(0, -0.5) + Offset(0, 10 * pm),
        Paint()
          ..color = lit.withValues(alpha: 0.14 * night)
          ..strokeWidth = pm * 3,
      );
    }
    if (lay) c.restore();
  }

  void _ship(
    Canvas c,
    double t,
    int idx,
    ({int kind, double d, double period, double phase, int dir}) s,
  ) {
    // Yavaşça gider; görüş alanının dışında başlar ve biter.
    final f = ((t / s.period) + s.phase) % 1.0;
    final u = s.dir > 0 ? -0.25 + f * 1.5 : 1.25 - f * 1.5;
    final v = _h - _eye * _f / (s.d * 2.42);
    if (v < 0) return;
    final pm = _f * _sc / s.d; // metrenin ekrandaki boyu
    // Gemi dalgada hafifçe sallanır.
    final o =
        _at(u, v) +
        Offset(0, math.sin(t * 0.7 + idx * 1.9) * 0.35 * (_f * _sc / s.d));
    // Ekranda ilerleme yönü: u arttıkça gemi solda (yakın tarafa) gider.
    final dirX = -s.dir.toDouble();
    final night = _night;
    Color hull(Color c0) => Color.lerp(
      _fogged(c0, (s.d / 800).clamp(0.0, 1.0)),
      Colors.black,
      night * 0.6,
    )!;
    Offset pt(double x, double y) => o + Offset(x * dirX * pm, -y * pm);
    void poly(List<Offset> pts, Color col) =>
        c.drawPath(Path()..addPolygon(pts, true), Paint()..color = col);
    const lit = Color(0xFFFFD27A);
    switch (s.kind) {
      case 0: // vapur
        poly([
          pt(-20, 0),
          pt(20, 0),
          pt(23, 3.4),
          pt(-22, 3.4),
        ], hull(const Color(0xFFF1EDE4)));
        poly([
          pt(-18, 3.4),
          pt(18, 3.4),
          pt(15, 7),
          pt(-15, 7),
        ], hull(const Color(0xFFE6E0D4)));
        poly([
          pt(-10, 7),
          pt(10, 7),
          pt(8, 10),
          pt(-8, 10),
        ], hull(const Color(0xFFDDD6C8)));
        poly([
          pt(-1, 10),
          pt(4, 10),
          pt(4, 15),
          pt(-1, 15),
        ], hull(const Color(0xFFC0392B)));
        poly([
          pt(-20, 1.4),
          pt(21, 1.4),
          pt(21.5, 2.4),
          pt(-20, 2.4),
        ], hull(const Color(0xFFB03A2E)));
        if (night > 0.1) {
          for (var x = -14.0; x < 16; x += 3) {
            c.drawCircle(
              pt(x, 5),
              0.6 * pm,
              Paint()..color = lit.withValues(alpha: night),
            );
          }
        }
        _wake(
          c,
          o,
          dirX,
          pm,
          22,
          7,
          t,
          night,
          speed: (260 / s.period).clamp(0.5, 1.6),
        );
      case 1: // tanker
        poly([
          pt(-90, 0),
          pt(90, 0),
          pt(100, 5),
          pt(-90, 5),
        ], hull(const Color(0xFF5E2B26)));
        poly([
          pt(-90, 5),
          pt(100, 5),
          pt(100, 6.5),
          pt(-90, 6.5),
        ], hull(const Color(0xFF3B3B3F)));
        poly([
          pt(-86, 6.5),
          pt(-62, 6.5),
          pt(-62, 22),
          pt(-86, 22),
        ], hull(const Color(0xFFD9D4CA)));
        poly([
          pt(-84, 22),
          pt(-64, 22),
          pt(-64, 25),
          pt(-84, 25),
        ], hull(const Color(0xFFB9B3A8)));
        poly([
          pt(-80, 25),
          pt(-74, 25),
          pt(-74, 33),
          pt(-80, 33),
        ], hull(const Color(0xFF444444)));
        for (var x = -55.0; x < 90; x += 22) {
          c.drawLine(
            pt(x, 6.5),
            pt(x, 9.5),
            Paint()
              ..color = hull(const Color(0xFF555555))
              ..strokeWidth = pm * 1.2,
          );
        }
        if (night > 0.1) {
          for (var x = -84.0; x < -64; x += 4) {
            c.drawCircle(
              pt(x, 15),
              0.8 * pm,
              Paint()..color = lit.withValues(alpha: night),
            );
          }
        }
        _wake(
          c,
          o,
          dirX,
          pm,
          95,
          18,
          t,
          night,
          speed: (260 / s.period).clamp(0.5, 1.6),
        );
      case 2: // yük gemisi: konteyner blokları
        poly([
          pt(-55, 0),
          pt(60, 0),
          pt(66, 5.5),
          pt(-55, 5.5),
        ], hull(const Color(0xFF2E3D52)));
        const boxes = [
          Color(0xFFC0392B),
          Color(0xFF2E86C1),
          Color(0xFFD4AC0D),
          Color(0xFF27AE60),
          Color(0xFFE67E22),
        ];
        final r = math.Random(idx * 11);
        for (var x = -50.0; x < 55; x += 8) {
          final rows = 1 + r.nextInt(3);
          for (var k = 0; k < rows; k++) {
            poly([
              pt(x, 5.5 + k * 2.6),
              pt(x + 7.6, 5.5 + k * 2.6),
              pt(x + 7.6, 8 + k * 2.6),
              pt(x, 8 + k * 2.6),
            ], hull(boxes[r.nextInt(boxes.length)]));
          }
        }
        poly([
          pt(-55, 5.5),
          pt(-44, 5.5),
          pt(-44, 18),
          pt(-55, 18),
        ], hull(const Color(0xFFE8E4DA)));
        if (night > 0.1) {
          c.drawCircle(
            pt(-50, 13),
            0.8 * pm,
            Paint()..color = lit.withValues(alpha: night),
          );
        }
        _wake(
          c,
          o,
          dirX,
          pm,
          62,
          12,
          t,
          night,
          speed: (260 / s.period).clamp(0.5, 1.6),
        );
      default: // yelkenli
        poly([
          pt(-6, 0),
          pt(6, 0),
          pt(8, 1.5),
          pt(-7, 1.5),
        ], hull(const Color(0xFFF1EDE4)));
        poly([
          pt(0, 1.5),
          pt(0, 13),
          pt(6, 1.8),
        ], hull(const Color(0xFFFAF6EE)));
        poly([
          pt(-0.8, 1.5),
          pt(-0.8, 10),
          pt(-5.5, 1.8),
        ], hull(const Color(0xFFE9E2D4)));
        if (night > 0.1) {
          c.drawCircle(
            pt(0, 1.8),
            0.6 * pm,
            Paint()..color = const Color(0xFF3DDB6A).withValues(alpha: night),
          );
        }
        _wake(
          c,
          o,
          dirX,
          pm,
          7,
          3,
          t,
          night,
          speed: (260 / s.period).clamp(0.5, 1.6),
        );
    }
    // Geceleri geminin ışığı suya yansır.
    if (night > 0.1) {
      for (final x in [-8.0, 0.0, 8.0]) {
        final a = pt(x * s.d / 500 * 2, -0.5);
        c.drawLine(
          a,
          a + Offset(0, 9 * pm),
          Paint()
            ..color = lit.withValues(alpha: 0.14 * night)
            ..strokeWidth = pm * 2.4,
        );
      }
    }
  }

  /// Geminin arkasındaki iz: sternden çıkan yumuşak, pamuk gibi köpük öbekleri;
  /// geriye süzülüp büyür ve uzaklaştıkça yavaşça kaybolur. [dirX]: ekranda
  /// ilerleme yönü (iz ters yöndedir). [len]: yarı boy, [beam]: genişlik (m).
  void _wake(
    Canvas c,
    Offset o,
    double dirX,
    double pm,
    double len,
    double beam,
    double t,
    double night, {
    double speed = 1,
  }) {
    final tone = Color.lerp(
      Colors.white,
      const Color(0xFF8FA3C0),
      night * 0.6,
    )!;
    final stern = o + Offset(-dirX * len * pm * 0.95, 0.4 * pm);
    final tail = len * 7 * pm;
    final spread = beam * pm * 0.9;
    // Hızlı gemi: daha sık öbek; akış yavaş.
    final puffs = (8 + 10 * speed).round();
    for (var i = 0; i < puffs; i++) {
      // Her öbek sternden doğar, geriye süzülür, büyür, sönükleşir.
      final age = ((t * 0.02 + i / puffs) % 1.0);
      final x = stern.dx - dirX * tail * age;
      final wob = math.sin(i * 2.3 + t * 0.2) * spread * (0.2 + 0.8 * age);
      final y = stern.dy + wob * 0.5;
      final fade = math.pow(1 - age, 1.6) * math.min(1.0, age / 0.06);
      final w = (beam * 0.9 + 22 * age) * pm;
      final h = (1.2 + 3.2 * age) * pm;
      c.drawOval(
        Rect.fromCenter(center: Offset(x, y), width: w, height: h),
        Paint()
          ..color = tone.withValues(alpha: 0.34 * fade)
          ..maskFilter = MaskFilter.blur(
            BlurStyle.normal,
            math.max(1.0, h * 0.6),
          ),
      );
    }
    // Sterne yakın yoğun, yumuşak köpük.
    c.drawOval(
      Rect.fromCenter(
        center: stern + Offset(-dirX * len * pm * 0.25, 0),
        width: len * pm * 0.9,
        height: 2.2 * pm,
      ),
      Paint()
        ..color = tone.withValues(alpha: 0.4)
        ..maskFilter = MaskFilter.blur(
          BlurStyle.normal,
          math.max(1.0, 1.4 * pm),
        ),
    );
    // Pruvada küçük, yumuşak dalga.
    final bow = o + Offset(dirX * len * pm * 1.02, 0.2 * pm);
    c.drawOval(
      Rect.fromCenter(center: bow, width: 6 * pm, height: 1.6 * pm),
      Paint()
        ..color = tone.withValues(alpha: 0.4)
        ..maskFilter = MaskFilter.blur(
          BlurStyle.normal,
          math.max(0.8, 0.9 * pm),
        ),
    );
  }

  // -------------------------------------------------------- yakın çatılar

  void _paintFront(Canvas c) {
    final sc = _sc;
    final roof = _fogged(
      _tone(
        const Color(0xFF0C1020),
        const Color(0xFF6D5E57),
        const Color(0xFF3F2F40),
      ),
      0,
    );
    final snowy = _w.snowAmount;
    final cr = math.Random(11);
    var u = -0.02;
    while (u < 1.05) {
      final w = 0.08 + cr.nextDouble() * 0.12;
      final hh = 0.025 + cr.nextDouble() * 0.06;
      c.drawPath(
        Path()..addPolygon([
          _at(u, 0),
          _at(u, hh),
          _at(u + w, hh + 0.012),
          _at(u + w, 0),
        ], true),
        Paint()..color = roof,
      );
      if (snowy > 0) {
        c.drawPath(
          Path()..addPolygon([
            _at(u, hh),
            _at(u + w, hh + 0.012),
            _at(u + w, hh + 0.006),
            _at(u, hh - 0.006),
          ], true),
          Paint()..color = const Color(0xFFEFF3F8),
        );
      }
      if (_night > 0.05) {
        final lit = Paint()
          ..color = const Color(0xFFFFD27A).withValues(alpha: 0.9 * _night);
        for (var wx = u + 0.012; wx < u + w - 0.015; wx += 0.03) {
          if (cr.nextDouble() < 0.4) {
            c.drawCircle(_at(wx, hh * 0.5), 0.006 * sc, lit);
          }
        }
      }
      u += w + cr.nextDouble() * 0.02;
    }
  }

  // ---------------------------------------------------------------- kuşlar

  /// Arada bir bir martı (bazen birkaç) pencereden geçer.
  void _birds(Canvas c, double t) {
    const slot = 28.0;
    final k = (t / slot).floor();
    final r = math.Random(k * 53 + 7);
    if (r.nextDouble() < 0.4) return;
    final dur = 11 + r.nextDouble() * 5;
    final lt = t - k * slot - r.nextDouble() * 6;
    if (lt < 0 || lt > dur) return;
    final f = lt / dur;
    final right = r.nextBool();
    final baseV = _h + 0.1 + r.nextDouble() * 0.28;
    final birds = 1 + r.nextInt(3);
    final sc = _sc;
    final col = Color.lerp(
      const Color(0xFFFFFFFF),
      const Color(0xFF2A2D36),
      _night * 0.8,
    )!;
    for (var b = 0; b < birds; b++) {
      final u =
          (right ? -0.1 + f * 1.25 : 1.15 - f * 1.25) -
          b * 0.045 * (right ? 1 : -1);
      final v = baseV + math.sin(f * 6 + b) * 0.02 + b * 0.012;
      final o = _at(u, v);
      final flap = math.sin(t * 9 + b * 1.7);
      final s = 0.02 * sc * (1 - b * 0.12);
      final path = Path()
        ..moveTo(o.dx - s, o.dy - s * 0.35 * flap)
        ..quadraticBezierTo(
          o.dx - s * 0.4,
          o.dy - s * (0.5 + 0.4 * flap),
          o.dx,
          o.dy,
        )
        ..quadraticBezierTo(
          o.dx + s * 0.4,
          o.dy - s * (0.5 + 0.4 * flap),
          o.dx + s,
          o.dy - s * 0.35 * flap,
        );
      c.drawPath(
        path,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = math.max(0.8, s * 0.18)
          ..strokeCap = StrokeCap.round
          ..color = col,
      );
    }
  }

  // --------------------------------------------------------- yağış, sis

  void _precipitation(Canvas c, double t) {
    final rain = _w.rainAmount, snow = _w.snowAmount;
    if (rain <= 0 && snow <= 0) return;
    final box = _glass().getBounds();
    if (rain > 0) {
      final p = Paint()
        ..color = Color.lerp(
          const Color(0xFFB8C8DC),
          const Color(0xFF6B7A90),
          _night,
        )!.withValues(alpha: 0.5)
        ..strokeWidth = 0.7;
      for (var i = 0; i < 110; i++) {
        final r = math.Random(i * 31 + 1);
        final speed = 1.4 + r.nextDouble() * 0.8;
        final y = (r.nextDouble() + t * speed * 0.6) % 1.0;
        final x = r.nextDouble();
        final len = box.height * (0.035 + r.nextDouble() * 0.03);
        final o = Offset(
          box.left + box.width * x + y * box.width * 0.05,
          box.top + box.height * y,
        );
        c.drawLine(o, o + Offset(box.width * 0.012, len), p);
      }
      // Denize düşen damlaların halkaları.
      for (var i = 0; i < 24; i++) {
        final r = math.Random(i * 17 + 5);
        final ph = (t * 0.9 + r.nextDouble()) % 1.0;
        final o = _at(r.nextDouble(), 0.02 + r.nextDouble() * (_h - 0.06));
        c.drawOval(
          Rect.fromCenter(
            center: o,
            width: 14 * ph * (1 + 0.3 * r.nextDouble()),
            height: 4 * ph,
          ),
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 0.5
            ..color = Colors.white.withValues(alpha: 0.25 * (1 - ph)),
        );
      }
    }
    if (snow > 0) {
      final p = Paint()..color = Colors.white.withValues(alpha: 0.85);
      for (var i = 0; i < 90; i++) {
        final r = math.Random(i * 13 + 9);
        final speed = 0.08 + r.nextDouble() * 0.08;
        final y = (r.nextDouble() + t * speed) % 1.0;
        final x = r.nextDouble() + math.sin(t * 0.8 + i) * 0.012;
        c.drawCircle(
          Offset(box.left + box.width * x, box.top + box.height * y),
          0.7 + r.nextDouble() * 1.6,
          p,
        );
      }
    }
  }

  /// Sis ya da hafif pus: uzak katmanlar silinir.
  void _haze(Canvas c) {
    final amount = _w.haze;
    if (amount <= 0.02) return;
    final path = _band(-0.8, 1.7);
    final rect = path.getBounds();
    final col = Color.lerp(l.skyBottom, const Color(0xFFE6E8EC), 0.5)!;
    c.drawPath(
      path,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            col.withValues(alpha: amount * 0.35),
            col.withValues(alpha: amount * 0.6),
            col.withValues(alpha: amount * 0.25),
          ],
          stops: const [0, 0.5, 1],
        ).createShader(rect),
    );
  }
}

/// Tekrarlanabilir sayı dizisi (aynı tohum aynı sıra).
class _Seq {
  _Seq(int seed) : _r = math.Random(seed);

  final math.Random _r;

  double next() => _r.nextDouble();
}
