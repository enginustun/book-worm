import 'dart:math';

/// Sayfa düzenleme hesabı: OCR satırlarından yazı bloğunu bulur, dümdüz bir
/// dikdörtgene çevirir ve kitabın sabit tuvaline yerleştirir. Görüntüye
/// dokunmaz (onu `ios/Runner/PageTidier.swift` yapar), Flutter'a bağlı
/// değildir; Mac'te denemek: scripts/tidy_page/run.sh

typedef Pt = Point<double>;

/// Okunan satır: köşeler piksel, sol üstten (sol üst, sağ üst, sağ alt,
/// sol alt).
class TidyLine {
  const TidyLine(this.quad, {this.confidence = 1});

  final List<Pt> quad;
  final double confidence;

  Pt get left => _mid(quad[0], quad[3]);
  Pt get right => _mid(quad[1], quad[2]);
  Pt get center => _mid(left, right);
  double get width => left.distanceTo(right);
  double get height => quad[0].distanceTo(quad[3]);
  double get slope => (right.y - left.y) / (right.x - left.x);
}

Pt _mid(Pt a, Pt b) => Pt((a.x + b.x) / 2, (a.y + b.y) / 2);

/// Kitabın tuvali; ilk dolu sayfadan çıkar, sonraki sayfalar ona uyar.
class BookCanvas {
  const BookCanvas({required this.aspect, required this.lineHeight});

  /// Boy / en.
  final double aspect;

  /// Satır yüksekliğinin tuval enine oranı.
  final double lineHeight;

  /// Uzun kenar, piksel.
  static const longSide = 2000;

  /// Kenar payının tuval enine oranı.
  static const margin = 0.06;

  int get width => aspect >= 1 ? (longSide / aspect).round() : longSide;
  int get height => aspect >= 1 ? longSide : (longSide * aspect).round();
}

class TidyRect {
  const TidyRect(this.left, this.top, this.right, this.bottom);

  final double left, top, right, bottom;
  double get width => right - left;
  double get height => bottom - top;
}

/// Görüntünün nasıl çizileceği. Konumlar tuvalde piksel, sol üstten.
class TidyPlan {
  const TidyPlan({
    required this.canvas,
    required this.source,
    required this.target,
    required this.feather,
    required this.paper,
    required this.checks,
    required this.kept,
  });

  final BookCanvas canvas;

  /// [target] dikdörtgenine gelecek dörtgenin fotoğraftaki köşeleri (piksel).
  final List<Pt> source;
  final TidyRect target;

  /// Kesilen kenarın kâğıt rengine karışacağı genişlik; yazıya değmez.
  final double feather;

  /// Kâğıt renginin örnekleneceği satır araları.
  final List<TidyRect> paper;

  /// Yazının üstünde ya da altında kalan büyük boşluklar, fotoğrafta
  /// (piksel). Burada resim varsa sayfa olduğu gibi bırakılır.
  final List<TidyRect> checks;

  /// Sayfada kalan satırların, verilen listedeki sıraları.
  final List<int> kept;

  /// Fotoğrafta okunmuş satır kutularının tuvaldeki yerleri (piksel).
  /// Kutular eksene paralel olduğundan eğik satırda olduklarından yüksektir;
  /// eğim, aynı fotoğraftan okunan [read] satırlarının en yakınından alınır.
  List<TidyRect> mapBoxes(List<TidyRect> boxes, List<TidyLine> read) {
    final toCanvas = _Homography.fromQuads(source, [
      Pt(target.left, target.top),
      Pt(target.right, target.top),
      Pt(target.right, target.bottom),
      Pt(target.left, target.bottom),
    ]);
    return [
      for (final b in boxes)
        _bounds(_slanted(b, _slopeNear(b, read)).map(toCanvas.apply)),
    ];
  }

  static double _slopeNear(TidyRect box, List<TidyLine> read) {
    final center = Pt((box.left + box.right) / 2, (box.top + box.bottom) / 2);
    var slope = 0.0;
    var nearest = double.infinity;
    for (final l in read) {
      // Dar kutunun (sayfa numarası) eğimi ölçülemez.
      if (l.width < l.height * 3 || l.slope.abs() > 0.36) continue;
      final d = center.squaredDistanceTo(l.center);
      if (d < nearest) {
        nearest = d;
        slope = l.slope;
      }
    }
    return slope;
  }

  /// [box] içini tam dolduran, [slope] eğimli satırın köşeleri.
  static List<Pt> _slanted(TidyRect box, double slope) {
    final rise = min(box.width * slope.abs(), box.height * 0.7);
    final left = slope > 0 ? box.top : box.top + rise;
    final right = slope > 0 ? box.top + rise : box.top;
    final line = box.height - rise;
    return [
      Pt(box.left, left),
      Pt(box.right, right),
      Pt(box.right, right + line),
      Pt(box.left, left + line),
    ];
  }

  /// Swift'e giden biçim (PageTidier.Plan).
  Map<String, Object> toMap() {
    List<double> rect(TidyRect r) => [r.left, r.top, r.right, r.bottom];
    return {
      'width': canvas.width,
      'height': canvas.height,
      'source': [
        for (final p in source) ...[p.x, p.y],
      ],
      'target': rect(target),
      'feather': feather,
      'paper': [for (final r in paper) rect(r)],
      'checks': [for (final r in checks) rect(r)],
    };
  }
}

enum TidyOutcome {
  /// [TidyResult.plan] uygulanır.
  ready,

  /// Kitabın tuvali henüz belli değil; dolu bir sayfa gelince yapılır.
  waiting,

  /// Düzenlemeye yetecek yazı yok (boş sayfa, kapak, resim).
  skip,
}

class TidyResult {
  const TidyResult(this.outcome, [this.plan]);

  final TidyOutcome outcome;
  final TidyPlan? plan;
}

/// Tuval için gereken uzun satır sayısı: yarım sayfadan tuval çıkarılmaz.
const _fullPageLines = 20;

/// Bundan az satırla blok güvenle bulunamaz.
const _minLines = 4;

/// [lines] satırlı, [width] × [height] piksel fotoğrafın düzenleme planı.
/// [canvas] null ise dolu sayfadan yeni tuval çıkarılır.
TidyResult planTidy(
  List<TidyLine> lines, {
  required double width,
  required double height,
  BookCanvas? canvas,
}) {
  const skip = TidyResult(TidyOutcome.skip);
  final indexes = [
    for (final (i, l) in lines.indexed)
      if (l.confidence >= 0.3 && l.slope.abs() < 0.36) i,
  ];
  final readable = [for (final i in indexes) lines[i]];
  // Tek haneli sayfa numarası gibi dar kutular sütunu bulmakta kullanılmaz
  // ama sayfada kalır.
  final wide = [
    for (final l in readable)
      if (l.width > l.height) l,
  ];
  if (wide.length < _minLines) return skip;

  final block = _Block.find(wide, width);
  if (block == null) return skip;
  final toFlat = block.flatten(width, height);
  if (toFlat == null) return skip;

  // Düzlenmiş (henüz ölçeksiz) uzayda hangi satırlar sütuna ait.
  final full = block.longLines >= _fullPageLines;
  final boxes = [for (final l in readable) _bounds(l.quad.map(toFlat.apply))];
  final kept = keepColumnLines(
    boxes,
    columnWidth: block.width,
    // Kısa satırlı sayfada (içindekiler) sütun olduğundan dar bulunur;
    // sağdaki sayfa numaraları kitabın sütun eni kadar uzakta olabilir.
    pageWidth: full || canvas == null
        ? block.width
        : _median([for (final b in boxes) b.height]) *
              (1 - 2 * BookCanvas.margin) /
              canvas.lineHeight,
  );
  if (kept.length < _minLines) return skip;
  final line = _median([for (final r in kept) r.height]);
  var textTop = kept.map((r) => r.top).reduce(min);
  // Bulanık fotoğrafta küçük harfli üst bilgi ve sayfa numarası okunmaz;
  // kırpılmasınlar diye yerleri yazıdan sayılır. Yazı zaten aşağıda
  // başlıyorsa üstündeki boşluk korunur (bkz. [_isSunk]).
  if (textTop < line * 5 && !startsWithHeader(kept, block.width)) {
    textTop = max(0, textTop - line * 2);
  }
  final text = TidyRect(
    kept.map((r) => r.left).reduce(min),
    textTop,
    kept.map((r) => r.right).reduce(max),
    kept.map((r) => r.bottom).reduce(max),
  );
  if (canvas == null) {
    if (!full) return const TidyResult(TidyOutcome.waiting);
    const inner = 1 - 2 * BookCanvas.margin;
    canvas = BookCanvas(
      aspect: (text.height / text.width * inner + 2 * BookCanvas.margin).clamp(
        1.0,
        2.0,
      ),
      lineHeight: line / text.width * inner,
    );
  }

  final place = placeOnCanvas(
    text: text,
    lineHeight: line,
    fullColumn: full,
    topGap: text.top,
    canvas: canvas,
  );
  Pt toCanvas(double x, double y) =>
      Pt(place.dx + x * place.scale, place.dy + y * place.scale);
  // Çerçeve yazıdan bir satır kadar geniş; tuvalin dışına taşmaz.
  final pad = line * 0.9;
  // Bölüm başında başlığın üstündeki tek haneli numarayı Vision çoğu zaman
  // okumaz; kesilmesin diye yukarıda birkaç satır daha bırakılır.
  final above = _isSunk(text.top * place.scale, canvas)
      ? min(line * 5, text.top)
      : pad;
  final a = toCanvas(text.left - pad, text.top - above);
  final b = toCanvas(text.right + pad, text.bottom + pad);
  final target = TidyRect(
    max(0, a.x),
    max(0, a.y),
    min(canvas.width.toDouble(), b.x),
    min(canvas.height.toDouble(), b.y),
  );
  final fromFlat = toFlat.inverse();
  Pt toSource(double x, double y) => fromFlat.apply(
    Pt((x - place.dx) / place.scale, (y - place.dy) / place.scale),
  );
  final aboveY = toSource((target.left + target.right) / 2, target.top).y;
  final belowY = toSource((target.left + target.right) / 2, target.bottom).y;
  return TidyResult(
    TidyOutcome.ready,
    TidyPlan(
      canvas: canvas,
      source: [
        toSource(target.left, target.top),
        toSource(target.right, target.top),
        toSource(target.right, target.bottom),
        toSource(target.left, target.bottom),
      ],
      target: target,
      feather: pad * place.scale * 0.7,
      paper: [
        for (final r in paperStrips(kept))
          TidyRect(
            toCanvas(r.left, 0).x,
            toCanvas(0, r.top).y,
            toCanvas(r.right, 0).x,
            toCanvas(0, r.bottom).y,
          ),
      ],
      kept: [
        for (final (i, b) in boxes.indexed)
          if (kept.contains(b)) indexes[i],
      ],
      checks: [
        if (aboveY > height * 0.2)
          TidyRect(width * 0.25, height * 0.05, width * 0.75, aboveY),
        if (height - belowY > height * 0.2)
          TidyRect(width * 0.25, belowY, width * 0.75, height * 0.95),
      ],
    ),
  );
}

/// Sütuna ait satır kutuları. Sütun 0 ile [columnWidth] arasındadır; yana
/// taşan (karşı sayfa, masadaki yazı), çok küçük ya da çok uzak kutular
/// atılır. Üst bilgi ve sayfa numarası sütunun hizasında olduğundan kalır.
/// Kitabın sütunu ([pageWidth]) daha genişse iki yana o kadar pay verilir.
List<TidyRect> keepColumnLines(
  List<TidyRect> boxes, {
  required double columnWidth,
  double pageWidth = 0,
}) {
  final line = _median([for (final b in boxes) b.height]);
  final side = 2 * line + max(0.0, pageWidth - columnWidth);
  final aligned = [
    for (final b in boxes)
      if (b.height > line * 0.35 &&
          b.height < line * 4 &&
          b.left > -side &&
          b.right < columnWidth + side)
        b,
  ]..sort((a, b) => a.top.compareTo(b.top));
  if (aligned.isEmpty) return aligned;
  // Ortadaki satırdan yukarı ve aşağı, büyük bir boşluğa dek. Bölüm
  // başlığının altındaki boşluk 10 satırı bulabilir.
  final gap = line * 14;
  var from = aligned.length ~/ 2;
  var to = from;
  while (from > 0 && aligned[from].top - aligned[from - 1].bottom < gap) {
    from--;
  }
  while (to < aligned.length - 1 &&
      aligned[to + 1].top - aligned[to].bottom < gap) {
    to++;
  }
  return aligned.sublist(from, to + 1);
}

/// Sayfanın en üstünde okunmuş bir üst bilgi ya da sayfa numarası var mı:
/// ilk uzun satırın üstünde, ondan satır aralığından uzak duran kısa kutu.
/// Uzun satır yoksa karar verilemez, var sayılır.
bool startsWithHeader(List<TidyRect> lines, double columnWidth) {
  double middle(TidyRect r) => (r.top + r.bottom) / 2;
  final sorted = [...lines]..sort((a, b) => middle(a).compareTo(middle(b)));
  final body = sorted.indexWhere((r) => r.width > columnWidth * 0.5);
  if (body < 0 || sorted.length - body < 3) return true;
  if (body == 0) return false;
  final pitch = _median([
    for (var i = body + 1; i < sorted.length; i++)
      middle(sorted[i]) - middle(sorted[i - 1]),
  ]);
  return middle(sorted[body]) - middle(sorted.first) > pitch * 1.15;
}

/// Alt alta satırların arasındaki yazısız şeritler.
List<TidyRect> paperStrips(List<TidyRect> lines) {
  final sorted = [...lines]..sort((a, b) => a.top.compareTo(b.top));
  final strips = <TidyRect>[];
  for (var i = 0; i + 1 < sorted.length; i++) {
    final a = sorted[i];
    final b = sorted[i + 1];
    final left = max(a.left, b.left);
    final right = min(a.right, b.right);
    if (right - left < a.height) continue;
    // Kutular üst üste binse de harflerin arası boştur: ortada ince şerit.
    final middle = (a.bottom + b.top) / 2;
    final half = max((b.top - a.bottom) / 2 * 0.8, a.height * 0.06);
    strips.add(TidyRect(left, middle - half, right, middle + half));
  }
  return strips;
}

/// Yazı sayfanın belirgin aşağısında mı başlıyor (bölüm başı).
bool _isSunk(double gap, BookCanvas canvas) => gap > canvas.height * 0.12;

/// Bloğun tuvaldeki yeri: tuval = d + blok × scale.
({double scale, double dx, double dy}) placeOnCanvas({
  required TidyRect text,
  required double lineHeight,
  required bool fullColumn,
  required double topGap,
  required BookCanvas canvas,
}) {
  final w = canvas.width.toDouble();
  final h = canvas.height.toDouble();
  final margin = w * BookCanvas.margin;
  // Dolu sütun her sayfada aynı ene gelir (satır yüksekliği ölçümü oynak);
  // kısa satırlı sayfada harf boyu eşitlenir.
  var scale = fullColumn
      ? (w - 2 * margin) / text.width
      : w * canvas.lineHeight / lineHeight;
  // Sığmayan blok küçülür; dikeyde kenar payının yarısına taşabilir.
  scale = min(scale, (w - 2 * margin) / text.width);
  scale = min(scale, (h - margin) / text.height);
  final blockHeight = text.height * scale;
  // Olağan sayfa üste yaslanır. Yazı fotoğrafta belirgin aşağıda
  // başlıyorsa (bölüm başı) o boşluk korunur.
  final gap = topGap * scale;
  final room = h - margin - blockHeight;
  final top = _isSunk(gap, canvas) ? max(margin, min(gap, room)) : margin;
  final y = min(top, h - margin / 2 - blockHeight);
  return (
    scale: scale,
    dx: (w - text.width * scale) / 2 - text.left * scale,
    dy: y - text.top * scale,
  );
}

/// Ana yazı sütunu: uzun satırlardan sol ve sağ kenar, üstteki ve alttaki
/// eğim. Kitabın kıvrımı yüzünden eğim yukarıdan aşağı değişir.
class _Block {
  _Block(this.width, this.longLines, this._left, this._right, this._slope);

  final double width;
  final int longLines;
  final _Fit _left;
  final _Fit _right;
  final _Fit _slope;

  static _Block? find(List<TidyLine> lines, double imageWidth) {
    final widths = [for (final l in lines) l.width]..sort();
    final column = widths[((widths.length - 1) * 0.85).round()];
    final long = [
      for (final l in lines)
        if (l.width > column * 0.75 && l.width < column * 1.25) l,
    ];
    if (long.length < _minLines) return null;
    // Girintili ve erken biten satırlar kenarı içeri çekmesin.
    final left = _edge([for (final l in long) l.left], -1, column);
    final right = _edge([for (final l in long) l.right], 1, column);
    final slope = long.length < 8
        ? _Fit(_median([for (final l in long) l.slope]), 0)
        : _Fit.through([for (final l in long) Pt(l.slope, l.center.y)]);
    final y = _median([for (final l in long) l.center.y]);
    final width = right.at(y) - left.at(y);
    if (width < imageWidth * 0.25) return null;
    return _Block(width, long.length, left, right, slope);
  }

  /// Kenar doğrusu: en dıştaki satırların üstünden yeniden geçirilir.
  static _Fit _edge(List<Pt> points, int side, double column) {
    if (points.length < 8) {
      final xs = [for (final p in points) p.x]..sort();
      return _Fit(side < 0 ? xs.first : xs.last, 0);
    }
    var used = points;
    var fit = _Fit.through(used);
    for (var i = 0; i < 3; i++) {
      final outer = [
        for (final p in used)
          if ((p.x - fit.at(p.y)) * side > -column * 0.012) p,
      ];
      if (outer.length < 6) break;
      used = outer;
      fit = _Fit.through(used);
    }
    return fit;
  }

  /// Fotoğraftan düz uzaya: sütun x'te 0…[width], satırlar yatay. y'nin
  /// başlangıcı fotoğrafın üst kenarı. Kenarlar anlamsızsa null.
  _Homography? flatten(double imageWidth, double imageHeight) {
    Pt corner(_Fit edge, double y) {
      // Eğim doğrusu sütunun ortasından geçer.
      final middle = (_left.at(y) + _right.at(y)) / 2;
      final x = edge.at(y);
      return Pt(x, y + _slope.at(y).clamp(-0.2, 0.2) * (x - middle));
    }

    final top = imageHeight * 0.1;
    final bottom = imageHeight * 0.9;
    final quad = [
      corner(_left, top),
      corner(_right, top),
      corner(_right, bottom),
      corner(_left, bottom),
    ];
    final topWidth = quad[0].distanceTo(quad[1]);
    final bottomWidth = quad[3].distanceTo(quad[2]);
    final leftHeight = quad[0].distanceTo(quad[3]);
    final rightHeight = quad[1].distanceTo(quad[2]);
    bool similar(double a, double b) => a / b > 0.6 && a / b < 1.67;
    if (_right.at(top) <= _left.at(top) ||
        _right.at(bottom) <= _left.at(bottom) ||
        !similar(topWidth, bottomWidth) ||
        !similar(leftHeight, rightHeight)) {
      return null;
    }
    return _Homography.fromQuads(quad, [
      Pt(0, top),
      Pt(width, top),
      Pt(width, bottom),
      Pt(0, bottom),
    ]);
  }
}

/// x = a + b·y; aykırı noktalardan etkilenmez (Theil-Sen).
class _Fit {
  const _Fit(this.a, this.b);

  factory _Fit.through(List<Pt> points) {
    final slopes = <double>[];
    for (var i = 0; i < points.length; i++) {
      for (var j = i + 1; j < points.length; j++) {
        final dy = points[j].y - points[i].y;
        if (dy.abs() > 1) slopes.add((points[j].x - points[i].x) / dy);
      }
    }
    final b = slopes.isEmpty ? 0.0 : _median(slopes);
    return _Fit(_median([for (final p in points) p.x - b * p.y]), b);
  }

  final double a;
  final double b;

  double at(double y) => a + b * y;
}

/// Düzlemler arası izdüşüm (3×3).
class _Homography {
  const _Homography(this.m);

  final List<double> m;

  factory _Homography.fromQuads(List<Pt> from, List<Pt> to) {
    final rows = <List<double>>[];
    for (var i = 0; i < 4; i++) {
      final f = from[i];
      final t = to[i];
      rows
        ..add([f.x, f.y, 1, 0, 0, 0, -f.x * t.x, -f.y * t.x, t.x])
        ..add([0, 0, 0, f.x, f.y, 1, -f.x * t.y, -f.y * t.y, t.y]);
    }
    for (var c = 0; c < 8; c++) {
      var pivot = c;
      for (var r = c + 1; r < 8; r++) {
        if (rows[r][c].abs() > rows[pivot][c].abs()) pivot = r;
      }
      final t = rows[c];
      rows[c] = rows[pivot];
      rows[pivot] = t;
      for (var r = 0; r < 8; r++) {
        if (r == c) continue;
        final k = rows[r][c] / rows[c][c];
        for (var i = c; i < 9; i++) {
          rows[r][i] -= k * rows[c][i];
        }
      }
    }
    return _Homography([
      for (var i = 0; i < 8; i++) rows[i][8] / rows[i][i],
      1,
    ]);
  }

  Pt apply(Pt p) {
    final w = m[6] * p.x + m[7] * p.y + m[8];
    return Pt(
      (m[0] * p.x + m[1] * p.y + m[2]) / w,
      (m[3] * p.x + m[4] * p.y + m[5]) / w,
    );
  }

  _Homography inverse() {
    final [a, b, c, d, e, f, g, h, i] = m;
    return _Homography([
      e * i - f * h,
      c * h - b * i,
      b * f - c * e,
      f * g - d * i,
      a * i - c * g,
      c * d - a * f,
      d * h - e * g,
      b * g - a * h,
      a * e - b * d,
    ]);
  }
}

TidyRect _bounds(Iterable<Pt> points) => TidyRect(
  points.map((p) => p.x).reduce(min),
  points.map((p) => p.y).reduce(min),
  points.map((p) => p.x).reduce(max),
  points.map((p) => p.y).reduce(max),
);

double _median(List<double> values) {
  final sorted = [...values]..sort();
  return sorted[sorted.length ~/ 2];
}
