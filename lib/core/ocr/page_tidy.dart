import 'dart:math';
import 'dart:typed_data';

import 'page_dewarp.dart';

/// Sayfa düzenleme hesabı: OCR satırlarından yazı bloğunu bulur, dümdüz bir
/// dikdörtgene çevirir ve kitabın sabit tuvaline yerleştirir. Görüntüye
/// dokunmaz (onu `ios/Runner/PageTidier.swift` yapar), Flutter'a bağlı
/// değildir; Mac'te denemek: scripts/tidy_page/run.sh

typedef Pt = Point<double>;

/// Okunan satır: köşeler piksel, sol üstten (sol üst, sağ üst, sağ alt,
/// sol alt).
class TidyLine {
  const TidyLine(this.quad, {this.confidence = 1, this.text = ''});

  final List<Pt> quad;
  final double confidence;
  final String text;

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

  List<Pt> get corners => [
    Pt(left, top),
    Pt(right, top),
    Pt(right, bottom),
    Pt(left, bottom),
  ];
}

/// Görüntünün nasıl çizileceği. Konumlar tuvalde piksel, sol üstten.
class TidyPlan {
  const TidyPlan({
    required this.canvas,
    required this.source,
    required this.base,
    required this.target,
    required this.feather,
    required this.line,
    required this.paper,
    required this.checks,
    required this.kept,
    required this.trace,
    required this._space,
    required this._place,
  });

  final BookCanvas canvas;

  /// [base] dikdörtgenine gelecek dörtgenin fotoğraftaki köşeleri (piksel).
  final List<Pt> source;

  /// Düzleştirme yoksa [target] ile aynı. Varsa kıvrımı duran sayfanın
  /// kendi dikdörtgeni; tuvaldeki yeri [toMap] içindeki `warp` ile bulunur.
  final TidyRect base;

  /// Sayfanın tuvalde göründüğü yer; dışı kâğıt rengi.
  final TidyRect target;

  /// Kesilen kenarın kâğıt rengine karışacağı genişlik; yazıya değmez.
  final double feather;

  /// Tuvalde satır yüksekliği.
  final double line;

  /// Kâğıt renginin örnekleneceği satır araları.
  final List<TidyRect> paper;

  /// Yazının üstünde ya da altında kalan büyük boşluklar, fotoğrafta
  /// (piksel). Burada resim varsa sayfa olduğu gibi bırakılır.
  final List<TidyRect> checks;

  /// Sayfada kalan satırların, verilen listedeki sıraları.
  final List<int> kept;

  /// Kıvrımın ölçüleceği ara görüntü.
  final TidyTrace trace;

  final _Space _space;
  final ({double scale, double dx, double dy}) _place;

  /// Fotoğrafta okunmuş satır kutularının tuvaldeki yerleri (piksel).
  /// Kutular eksene paralel olduğundan eğik satırda olduklarından yüksektir;
  /// eğim, aynı fotoğraftan okunan [read] satırlarının en yakınından alınır.
  List<TidyRect> mapBoxes(List<TidyRect> boxes, List<TidyLine> read) {
    return [
      for (final b in boxes)
        () {
          final r = _space.lineBox(_slanted(b, _slopeNear(b, read)));
          final (:scale, :dx, :dy) = _place;
          return TidyRect(
            dx + r.left * scale,
            dy + r.top * scale,
            dx + r.right * scale,
            dy + r.bottom * scale,
          );
        }(),
    ];
  }

  /// Tuval noktası → ara görüntüdeki kaynağına uzaklık (dx, dy), [step]
  /// aralıklı ızgarada; aralar doğrusal.
  Map<String, Object>? _warpMap() {
    if (_space._warp == null) return null;
    const step = 16;
    final columns = (canvas.width / step).ceil() + 1;
    final rows = (canvas.height / step).ceil() + 1;
    final offsets = Float32List(columns * rows * 2);
    for (var j = 0; j < rows; j++) {
      for (var i = 0; i < columns; i++) {
        final x = (i * step).toDouble();
        final y = (j * step).toDouble();
        final from = _space.toTrace(
          Pt((x - _place.dx) / _place.scale, (y - _place.dy) / _place.scale),
        );
        offsets[(j * columns + i) * 2] = from.x - x;
        offsets[(j * columns + i) * 2 + 1] = from.y - y;
      }
    }
    return {
      'step': step,
      'columns': columns,
      'rows': rows,
      'offsets': offsets.toList(),
    };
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
      'base': rect(base),
      'target': rect(target),
      'warp': ?_warpMap(),
      'feather': feather,
      'line': line,
      'paper': [for (final r in paper) rect(r)],
      'checks': [for (final r in checks) rect(r)],
    };
  }
}

/// Kıvrımın ölçüleceği ara görüntü: fotoğrafın [source] dörtgeni
/// [width] × [height] piksele düzlenir. Yazı alanı ve satır aralığı bu
/// görüntünün pikselleriyledir.
class TidyTrace {
  TidyTrace._(
    this.source,
    this.width,
    this.height,
    this.text,
    this.pitch,
    this._lines,
    this._origin,
    this._scale,
  );

  final List<Pt> source;
  final int width;
  final int height;
  final TidyRect text;
  final double pitch;

  /// Sayfanın satırları, fotoğrafta.
  final List<TidyLine> _lines;

  double get _middle => (text.top + text.bottom) / 2;

  /// Düz uzayın başlangıç noktası ve ölçeği.
  final Pt _origin;
  final double _scale;

  TidyRect get area => TidyRect(0, 0, width.toDouble(), height.toDouble());

  /// Ara görüntüdeki noktanın fotoğraftaki yeri.
  Pt toPhoto(Pt p) => _toPhoto.apply(p);
  late final _toPhoto = _Homography.fromQuads(area.corners, source);
  late final _fromPhoto = _Homography.fromQuads(source, area.corners);

  DewarpResult findWarpIn(GrayPage page) => findWarp(
    page,
    left: text.left,
    top: text.top,
    right: text.right,
    bottom: text.bottom,
    pitch: pitch,
    lines: [
      for (final l in _lines)
        (
          left: _fromPhoto.apply(l.left),
          right: _fromPhoto.apply(l.right),
          text: l.text,
        ),
    ],
  );

  /// Swift'e giden biçim (PageTidier.gray).
  Map<String, Object> toMap() => {
    'source': [
      for (final p in source) ...[p.x, p.y],
    ],
    'width': width,
    'height': height,
  };
}

/// Fotoğraf ile satırları yatay olan düz (henüz yerleşmemiş) uzay arası.
class _Space {
  _Space(this._toFlat)
    : _fromFlat = _toFlat.inverse(),
      _trace = null,
      _warp = null,
      _stretch = null;

  /// Ara görüntüdeki kıvrımı da giderir.
  _Space.warped(TidyTrace trace, PageWarp warp, this._stretch)
    : _toFlat = trace._fromPhoto,
      _fromFlat = trace._toPhoto,
      _trace = trace,
      _warp = warp;

  final _Homography _toFlat;
  final _Homography _fromFlat;
  final TidyTrace? _trace;
  final PageWarp? _warp;
  final PageStretch? _stretch;

  /// Sütunun sol kenarı, açılmış ara görüntüde.
  late final Pt _origin = () {
    final trace = _trace!;
    final o = trace._origin;
    return Pt(_stretch?.open(o.x, trace._middle) ?? o.x, o.y);
  }();

  Pt toFlat(Pt photo) {
    final p = _toFlat.apply(photo);
    final warp = _warp;
    if (warp == null) return p;
    final y = warp.flatten(p.x, p.y);
    return Pt(_stretch?.open(p.x, y) ?? p.x, y) - _origin;
  }

  /// Düz noktanın ara görüntüdeki yeri.
  Pt toTrace(Pt flat) {
    final p = flat + _origin;
    final x = _stretch?.close(p.x, p.y) ?? p.x;
    return Pt(x, p.y + _warp!.at(x, p.y));
  }

  /// Fotoğrafta [width] enindeki sütunun düz uzaydaki eni.
  double columnWidth(double width) {
    final trace = _trace;
    if (trace == null) return width;
    final w = width * trace._scale;
    final stretch = _stretch;
    if (stretch == null) return w;
    return stretch.open(trace._origin.x + w, trace._middle) - _origin.x;
  }

  Pt toPhoto(Pt flat) => _fromFlat.apply(_warp == null ? flat : toTrace(flat));

  /// Satır dörtgeninin düz uzaydaki kutusu. Kıvrık satırı saran dörtgen
  /// satırdan yüksektir; yükseklik satır aralığını geçmez, orta çizgisi
  /// boyunca bakılır.
  TidyRect lineBox(List<Pt> quad) {
    if (_warp == null) return _bounds(quad.map(toFlat));
    final line = TidyLine(quad);
    final middle = [
      for (var i = 0; i <= 8; i++)
        toFlat(line.left + (line.right - line.left) * (i / 8)),
    ];
    final y = _median([for (final p in middle) p.y]);
    final half =
        min(
          (toFlat(_mid(quad[3], quad[2])).y - toFlat(_mid(quad[0], quad[1])).y)
              .abs(),
          _trace!.pitch * 1.15,
        ) /
        2;
    return TidyRect(toFlat(quad[0]).x, y - half, toFlat(quad[1]).x, y + half);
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
/// [canvas] null ise dolu sayfadan yeni tuval çıkarılır. Kıvrık satırlar
/// için iki kez çağrılır: ilk planın [TidyPlan.trace] görüntüsünde ölçülen
/// kıvrım ikincisine [dewarp] ile verilir.
TidyResult planTidy(
  List<TidyLine> lines, {
  required double width,
  required double height,
  BookCanvas? canvas,
  ({TidyTrace trace, PageWarp warp, PageStretch? stretch})? dewarp,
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
  final space = dewarp == null
      ? _Space(toFlat)
      : _Space.warped(dewarp.trace, dewarp.warp, dewarp.stretch);
  final column = space.columnWidth(block.width);

  // Düzlenmiş (henüz ölçeksiz) uzayda hangi satırlar sütuna ait.
  final full = block.longLines >= _fullPageLines;
  final boxes = [for (final l in readable) space.lineBox(l.quad)];
  final kept = keepColumnLines(
    boxes,
    columnWidth: column,
    // Kısa satırlı sayfada (içindekiler) sütun olduğundan dar bulunur;
    // sağdaki sayfa numaraları kitabın sütun eni kadar uzakta olabilir.
    pageWidth: full || canvas == null
        ? column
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
  if (textTop < line * 5 && !startsWithHeader(kept, column)) {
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

  // İki kenara dayanan yeterince satır varsa sütun eni güvenilirdir; kısa
  // sayfanın (bölüm sonu) yazısı da öbür sayfalarla aynı boyda olur. Satır
  // aralığıyla çelişiyorsa (dar sütun) harf boyuna uyulur.
  final justified = boxes
      .where((b) => b.left.abs() < column * 0.025)
      .where((b) => (b.right - column).abs() < column * 0.025)
      .length;
  final pitch = _pitchOf(kept, line);
  final spacing =
      pitch / text.width * (1 - 2 * BookCanvas.margin) / canvas.lineHeight;
  // Üst bilgili sayfa bölüm başı değildir: üstte kalan yer masadır.
  final topGap = _hasRunningHeader(kept, column) ? 0.0 : text.top;
  final place = placeOnCanvas(
    text: text,
    lineHeight: line,
    fullColumn: full || justified >= 5 && spacing > 0.7 && spacing < 1.4,
    topGap: topGap,
    canvas: canvas,
  );
  Pt toCanvas(double x, double y) =>
      Pt(place.dx + x * place.scale, place.dy + y * place.scale);
  // Çerçeve yazıdan bir satır kadar geniş; tuvalin dışına taşmaz.
  final pad = line * 0.9;
  // Yanlarda daha dar: cilt gölgesi yazıya çok yakındır.
  final side = line * 0.6;
  // Bölüm başında başlığın üstündeki tek haneli numarayı Vision çoğu zaman
  // okumaz; kesilmesin diye yukarıda birkaç satır daha bırakılır.
  final above = _isSunk(topGap * place.scale, canvas)
      ? min(line * 5, topGap)
      : pad;
  final a = toCanvas(text.left - side, text.top - above);
  final b = toCanvas(text.right + side, text.bottom + pad);
  final target = TidyRect(
    max(0, a.x),
    max(0, a.y),
    min(canvas.width.toDouble(), b.x),
    min(canvas.height.toDouble(), b.y),
  );
  Pt toFlatPoint(double x, double y) =>
      Pt((x - place.dx) / place.scale, (y - place.dy) / place.scale);
  Pt toSource(double x, double y) => space.toPhoto(toFlatPoint(x, y));
  final aboveY = toSource((target.left + target.right) / 2, target.top).y;
  final belowY = toSource((target.left + target.right) / 2, target.bottom).y;
  return TidyResult(
    TidyOutcome.ready,
    TidyPlan(
      trace:
          dewarp?.trace ??
          _traceOf(
            text,
            kept,
            lines: [
              for (final (i, b) in boxes.indexed)
                if (kept.contains(b)) readable[i],
            ],
            line: line,
            space: space,
            place: place,
          ),
      space: space,
      place: place,
      canvas: canvas,
      source:
          dewarp?.trace.source ??
          [for (final c in target.corners) toSource(c.x, c.y)],
      base: dewarp?.trace.area ?? target,
      target: target,
      feather: side * place.scale * 0.75,
      line: line * place.scale,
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

/// İki satır arası; [line] satır yüksekliği.
double _pitchOf(List<TidyRect> kept, double line) {
  final centers = [for (final r in kept) (r.top + r.bottom) / 2]..sort();
  final gaps = [
    for (var i = 1; i < centers.length; i++)
      // Üst bilgiyle numara aynı satırdadır.
      if (centers[i] - centers[i - 1] > line * 0.4) centers[i] - centers[i - 1],
  ];
  return gaps.isEmpty ? line : _median(gaps).clamp(line * 0.6, line * 2);
}

/// Kıvrımın ölçüleceği görüntü: yazı bloğu, tuvaldeki boyunda. Kıvrılan
/// satırlar kutulardan taşabileceğinden dikeyde bol pay bırakılır.
TidyTrace _traceOf(
  TidyRect text,
  List<TidyRect> kept, {
  required List<TidyLine> lines,
  required double line,
  required _Space space,
  required ({double scale, double dx, double dy}) place,
}) {
  final pitch = _pitchOf(kept, line);
  final side = line * 1.5;
  final area = TidyRect(
    text.left - side,
    text.top - line * 6,
    text.right + side,
    text.bottom + line * 4,
  );
  final s = place.scale;
  return TidyTrace._(
    [for (final c in area.corners) space.toPhoto(c)],
    (area.width * s).round(),
    (area.height * s).round(),
    TidyRect(
      (text.left - area.left) * s,
      (text.top - area.top) * s,
      (text.right - area.left) * s,
      (text.bottom - area.top) * s,
    ),
    pitch * s,
    lines,
    Pt(-area.left * s, -area.top * s),
    s,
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
  final gap = _headerGap(lines, columnWidth);
  return gap == null || gap > 1.15;
}

/// Üst bilgi gövdenin hemen üstünde mi; bölüm adı gövdeden çok daha uzaktır.
bool _hasRunningHeader(List<TidyRect> lines, double columnWidth) {
  final gap = _headerGap(lines, columnWidth);
  return gap != null && gap > 1.15 && gap < 3.5;
}

/// En üstteki kutunun ilk uzun satıra uzaklığı, satır aralığı cinsinden;
/// uzun satır yoksa null.
double? _headerGap(List<TidyRect> lines, double columnWidth) {
  double middle(TidyRect r) => (r.top + r.bottom) / 2;
  final sorted = [...lines]..sort((a, b) => middle(a).compareTo(middle(b)));
  final body = sorted.indexWhere((r) => r.width > columnWidth * 0.5);
  if (body < 0 || sorted.length - body < 3) return null;
  if (body == 0) return 0;
  final pitch = _median([
    for (var i = body + 1; i < sorted.length; i++)
      middle(sorted[i]) - middle(sorted[i - 1]),
  ]);
  return (middle(sorted[body]) - middle(sorted.first)) / pitch;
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
