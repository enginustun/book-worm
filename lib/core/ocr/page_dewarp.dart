import 'dart:math';
import 'dart:typed_data';

/// Kıvrık satırları düzleştirme hesabı. Kitabın kıvrımı (en çok cilde
/// yakın yerde) satırları yay yapar; izdüşüm düzeltmesi bunu gideremez.
/// Vision satırın yalnız dört köşesini verdiğinden (kelime kutuları da o
/// dörtgenin düz bölünmesidir) kıvrım görüntünün kendisinden ölçülür.
/// Flutter'a bağlı değildir; `page_tidy.dart` kullanır.

/// Düzlenmiş ama kıvrımı duran sayfanın gri kopyası.
class GrayPage {
  const GrayPage(this.pixels, this.width, this.height);

  final Uint8List pixels;
  final int width;
  final int height;
}

/// Düz sayfadaki (u, v) noktası kıvrık sayfada (u, v + [at]) noktasıdır.
/// Kayma, yatayda ve dikeyde yumuşak bir yüzeydir (kübik B-spline).
class PageWarp {
  PageWarp._(this._area, this._c);

  static const _nu = 14;
  static const _nv = 7;
  static const _size = _nu * _nv;

  /// Yüzeyin ölçüldüğü alan: (sol, üst, sağ, alt).
  final (double, double, double, double) _area;
  final Float64List _c;

  double at(double u, double v) {
    final (l, t, r, b) = _area;
    final cv = v.clamp(t, b);
    if (u >= l && u <= r) return _inside(u, cv);
    // Yazının dışında kenardaki eğimle sürer.
    final edge = u < l ? l : r;
    final step = (r - l) * 0.02 * (u < l ? 1 : -1);
    final slope = (_inside(edge + step, cv) - _inside(edge, cv)) / step;
    return _inside(edge, cv) + slope * (u - edge);
  }

  double _inside(double u, double v) {
    final row = Float64List(8);
    final (iu, iv) = _weights(u, v, row);
    var sum = 0.0;
    for (var j = 0; j < 4; j++) {
      for (var i = 0; i < 4; i++) {
        sum += _c[(iv + j) * _nu + iu + i] * row[i] * row[4 + j];
      }
    }
    return sum;
  }

  /// Noktayı etkileyen ilk düğümler; ağırlıklar [out] içine (4 yatay, 4
  /// dikey).
  (int, int) _weights(double u, double v, Float64List out) {
    final (l, t, r, b) = _area;
    int axis(double x, int n, int at) {
      final s = x.clamp(0.0, 1.0) * (n - 3);
      final i = min(s.floor(), n - 4);
      final f = s - i;
      final g = 1 - f;
      out[at] = g * g * g / 6;
      out[at + 1] = (3 * f * f * f - 6 * f * f + 4) / 6;
      out[at + 2] = (3 * g * g * g - 6 * g * g + 4) / 6;
      out[at + 3] = f * f * f / 6;
      return i;
    }

    // Kıvrım cilde yakın sertleşir: düğümler iki kenarda sıklaşır.
    final x = ((u - l) / (r - l)).clamp(0.0, 1.0);
    final dense = 0.4 * x + 0.6 * acos(1 - 2 * x) / pi;
    return (axis(dense, _nu, 0), axis((v - t) / (b - t), _nv, 4));
  }

  /// Kıvrık sayfadaki (x, y) noktasının düz sayfadaki v'si.
  double flatten(double x, double y) {
    var v = y;
    for (var i = 0; i < 12; i++) {
      v = y - at(x, v);
    }
    return v;
  }

  /// Satırlar birbirine girmiyor ve kayma akla yatkın mı.
  bool _sane(double pitch) {
    final (l, t, r, b) = _area;
    for (var i = 0; i <= 20; i++) {
      final u = l + (r - l) * i / 20;
      for (var j = 0; j < 40; j++) {
        final v = t + (b - t) * j / 40;
        final step = (b - t) / 40;
        final d = at(u, v);
        final stretch = 1 + (at(u, v + step) - d) / step;
        if (d.abs() > pitch * 4 || stretch < 0.6 || stretch > 1.6) return false;
      }
    }
    return true;
  }
}

/// Cilde doğru kıvrılan kâğıtta harfler yandan görünür ve daralır. Satırları
/// düzlenmiş sayfadaki x ile harflerin eşit enli olduğu sayfadaki x arası:
/// yazının sol kenarı yerinde kalır, dar yerler açılır.
class PageStretch {
  PageStretch._(this._area, this._cells, this.width);

  static const _columns = 96;
  static const _rows = 12;

  final (double, double, double, double) _area;

  /// Her satırda, sol kenardan başlayan düzlenmiş x'ler.
  final Float64List _cells;

  /// Yazının açılmış eni.
  final double width;

  /// [loose]: yerel genişletme, 1 + yüzey.
  factory PageStretch._from(PageWarp loose) {
    final (l, t, r, b) = loose._area;
    const n = _columns;
    final g = [
      for (var j = 0; j <= _rows; j++)
        [
          for (var i = 0; i < n; i++)
            1 + loose.at(l + (r - l) * (i + 0.5) / n, t + (b - t) * j / _rows),
        ],
    ];
    final cells = Float64List((_rows + 1) * (n + 1));
    var width = 0.0;
    for (final row in g) {
      final flat = _flatOf(row);
      for (var i = 0; i < n; i++) {
        row[i] = row[i].clamp(flat * 0.8, flat * _most);
      }
      width += row.reduce((a, b) => a + b) / flat * (r - l) / n / (_rows + 1);
    }
    for (final (j, row) in g.indexed) {
      // Yazının iki kenarı da dik kalsın: bütün satırlar aynı ene gelir.
      final k = width / row.reduce((a, b) => a + b);
      for (var i = 0; i < n; i++) {
        cells[j * (n + 1) + i + 1] = cells[j * (n + 1) + i] + row[i] * k;
      }
    }
    return PageStretch._(loose._area, cells, width);
  }

  /// Bundan çok açılmaz; harfler seçilmeyecek kadar dardır.
  static const _most = 2.4;

  /// Sayfanın düz yerindeki genişletme.
  static double _flatOf(List<double> row) =>
      ([...row]..sort())[row.length ~/ 4];

  double _cell(int j, double f, int i) =>
      _cells[j * (_columns + 1) + i] * (1 - f) +
      _cells[min(j + 1, _rows) * (_columns + 1) + i] * f;

  (int, double) _row(double v) {
    final (_, t, _, b) = _area;
    final y = ((v - t) / (b - t)).clamp(0.0, 1.0) * _rows;
    final j = min(y.floor(), _rows - 1);
    return (j, y - j);
  }

  /// Düz satırdaki [x]'in açılmış yeri; [v] satırın yüksekliği.
  double open(double x, double v) {
    final (l, _, r, _) = _area;
    final (j, f) = _row(v);
    final s = (x - l) / (r - l) * _columns;
    // Yazının dışında kenardaki ölçek sürer.
    final i = s.floor().clamp(0, _columns - 1);
    final a = _cell(j, f, i);
    return l + a + (_cell(j, f, i + 1) - a) * (s - i);
  }

  /// [open] işleminin tersi.
  double close(double x, double v) {
    final (l, _, r, _) = _area;
    final (j, f) = _row(v);
    final to = x - l;
    var i = 0;
    var last = _columns - 1;
    while (i < last) {
      final m = (i + last + 1) ~/ 2;
      if (_cell(j, f, m) <= to) {
        i = m;
      } else {
        last = m - 1;
      }
    }
    final a = _cell(j, f, i);
    return l + (i + (to - a) / (_cell(j, f, i + 1) - a)) * (r - l) / _columns;
  }
}

/// Ölçüm sonucu: satırların düz çizgiden ortalama (RMS) sapması, piksel.
/// [warp] null ise satırlar zaten düzdür ya da kıvrım güvenle ölçülemedi.
class DewarpResult {
  const DewarpResult(
    this.warp, {
    this.stretch,
    required this.before,
    required this.after,
  });

  final PageWarp? warp;

  /// Harf enleri sayfa boyunca zaten eşitse ya da ölçülemediyse null.
  final PageStretch? stretch;
  final double before;
  final double after;
}

/// [page] üstündeki kıvrımı ölçer. Alan yazının kapladığı yer, [pitch] iki
/// satır arası; piksel. [lines] okunan satırlardır: harf enleri onlardan
/// ölçülür.
DewarpResult findWarp(
  GrayPage page, {
  required double left,
  required double top,
  required double right,
  required double bottom,
  required double pitch,
  List<TracedLine> lines = const [],
}) {
  const none = DewarpResult(null, before: 0, after: 0);
  if (right - left < pitch * 6 || bottom - top < pitch * 4 || pitch < 12) {
    return none;
  }
  final tracer = _Tracer(page, (left, top, right, bottom), pitch);
  final flat = PageWarp._(tracer.area, Float64List(PageWarp._size));
  // Önce komşu şeritler arasındaki kayma toplanır (satır atlama olmaz),
  // sonra her satır kendi ortalamasına göre inceltilir.
  var warp = flat;
  // İlk turlarda ciltteki dik düşüş yanlış ölçüm sayılmasın: hata payı
  // geniş başlar.
  for (final (reach, error) in const [(0.42, 0.2), (0.3, 0.1), (0.2, 0.04)]) {
    final found = tracer.bySteps(warp, reach, error);
    if (found == null) return none;
    warp = found;
  }
  for (final (reach, error) in const [(0.45, 0.15), (0.3, 0.06), (0.2, 0.03)]) {
    warp = tracer.byLines(warp, reach, error)?.$1 ?? warp;
  }
  final after = tracer.byLines(warp, 0.45, 0.03)?.$2 ?? double.infinity;
  final before = tracer.bow(warp);
  if (!warp._sane(pitch) || after > pitch * 0.12 || before < pitch * 0.035) {
    return DewarpResult(null, before: before, after: before);
  }
  return DewarpResult(
    warp,
    stretch: tracer.stretch(warp, lines),
    before: before,
    after: after,
  );
}

/// Okunan satırın kıvrık sayfadaki orta çizgisi (sol ve sağ uç) ve metni.
typedef TracedLine = ({Point<double> left, Point<double> right, String text});

/// Kelimenin sayfadaki yeri ve harflerinden beklenen eni.
typedef _Word = ({double from, double to, double size});

/// Harflerin kitap yazısındaki olağan enleri (binde bir punto). Yalnız
/// birbirine oranları kullanılır, yazı tipi farkı satırlarda ortalanır.
double _widthOf(String word) {
  const widths = {
    278: "iıjlt/",
    250: ".,:;'‘’!|",
    333: 'frI()-"',
    444: 'acçezs?“”',
    500: 'bdgğhknoöpquüvxy0123456789',
    556: 'FPS',
    611: 'ELTZ',
    667: 'BCR',
    722: 'wADGHKNOQUVXY',
    778: 'm',
    889: 'MW—',
  };
  var sum = -40.0;
  for (final c in word.split('')) {
    sum += _charWidths[c] ??= widths.entries
        .firstWhere(
          (e) => e.value.contains(c),
          orElse: () => const MapEntry(500, ''),
        )
        .key
        .toDouble();
  }
  return sum;
}

final _charWidths = <String, double>{};

class _Tracer {
  _Tracer(this.page, this.area, this.pitch)
    : count = max(8, ((area.$3 - area.$1) / (pitch * 0.45)).round()) {
    _ink = _inkOf(page, pitch);
  }

  final GrayPage page;
  final (double, double, double, double) area;
  final double pitch;

  /// Dikey şerit sayısı; her şerit birkaç harf enindedir.
  final int count;
  late final Float32List _ink;

  double get _stripe => (area.$3 - area.$1) / count;
  double _u(int strip) => area.$1 + (strip + 0.5) * _stripe;

  /// Kâğıttan ne kadar koyu: yerel ortalamanın altındaki kısım. Işık farkı
  /// ve gölge böylece silinir.
  static Float32List _inkOf(GrayPage p, double pitch) {
    final w = p.width;
    final h = p.height;
    final sums = Float64List((w + 1) * (h + 1));
    for (var y = 0; y < h; y++) {
      var row = 0.0;
      for (var x = 0; x < w; x++) {
        row += p.pixels[y * w + x];
        sums[(y + 1) * (w + 1) + x + 1] = sums[y * (w + 1) + x + 1] + row;
      }
    }
    final r = pitch.round();
    final ink = Float32List(w * h);
    for (var y = 0; y < h; y++) {
      final y0 = max(0, y - r) * (w + 1);
      final y1 = min(h, y + r) * (w + 1);
      final rows = (y1 - y0) ~/ (w + 1);
      for (var x = 0; x < w; x++) {
        final x0 = max(0, x - r);
        final x1 = min(w, x + r);
        final mean =
            (sums[y1 + x1] - sums[y0 + x1] - sums[y1 + x0] + sums[y0 + x0]) /
            (rows * (x1 - x0));
        final d = (mean - p.pixels[y * w + x]) / max(40, mean);
        ink[y * w + x] = d < 0.04 ? 0 : min(0.5, d);
      }
    }
    return ink;
  }

  int get _first => (area.$2 - pitch).floor();
  int get _rows => (area.$4 + pitch).ceil() - _first;

  /// [warp] uygulanmış sayfada her şeridin yukarıdan aşağı mürekkep izi;
  /// yumuşatılmış, yerel ortalaması sıfır.
  List<Float64List> _profiles(PageWarp warp) {
    const samples = 12;
    const grid = 16;
    final rows = _rows;
    final out = <Float64List>[];
    for (var s = 0; s < count; s++) {
      final raw = Float64List(rows);
      for (var k = 0; k < samples; k++) {
        final u = area.$1 + (s + (k + 0.5) / samples) * _stripe;
        final x = u.round();
        if (x < 0 || x >= page.width) continue;
        // Kayma dikeyde yavaş değişir: aralarda doğrusal.
        var next = warp.at(u, _first.toDouble());
        for (var from = 0; from < rows; from += grid) {
          final start = next;
          next = warp.at(u, (_first + from + grid).toDouble());
          for (var i = 0; i < grid && from + i < rows; i++) {
            final y = _first + from + i + start + (next - start) * i / grid;
            final y0 = y.floor();
            if (y0 < 0 || y0 + 1 >= page.height) continue;
            final f = y - y0;
            raw[from + i] +=
                _ink[y0 * page.width + x] * (1 - f) +
                _ink[(y0 + 1) * page.width + x] * f;
          }
        }
      }
      out.add(_centered(_blur(raw, max(1, (pitch * 0.06).round()))));
    }
    return out;
  }

  static Float64List _box(Float64List a, int r) {
    final n = a.length;
    final out = Float64List(n);
    var sum = 0.0;
    for (var i = 0; i < min(r, n); i++) {
      sum += a[i];
    }
    for (var i = 0; i < n; i++) {
      if (i + r < n) sum += a[i + r];
      if (i - r - 1 >= 0) sum -= a[i - r - 1];
      out[i] = sum / (2 * r + 1);
    }
    return out;
  }

  static Float64List _blur(Float64List a, int r) => _box(_box(a, r), r);

  Float64List _centered(Float64List a) {
    final mean = _box(a, (pitch / 2).round());
    for (var i = 0; i < a.length; i++) {
      mean[i] = a[i] - mean[i];
    }
    return mean;
  }

  /// [b] izinin [a]'ya göre kayması (piksel) ve benzerliği; [center]
  /// çevresinde ±[half] satırlık pencerede.
  static (double, double)? _shift(
    Float64List a,
    Float64List b,
    int center,
    int half,
    int reach,
  ) {
    final from = max(reach + 1, center - half);
    final to = min(a.length - reach - 2, center + half);
    if (to - from < half) return null;
    var aa = 0.0;
    for (var i = from; i <= to; i++) {
      aa += a[i] * a[i];
    }
    if (aa < 1e-6) return null;
    final scores = Float64List(2 * reach + 3);
    var best = -1;
    for (var lag = -reach - 1; lag <= reach + 1; lag++) {
      var ab = 0.0;
      var bb = 0.0;
      for (var i = from; i <= to; i++) {
        final v = b[i + lag];
        ab += a[i] * v;
        bb += v * v;
      }
      final k = lag + reach + 1;
      scores[k] = bb < 1e-6 ? 0 : ab / sqrt(aa * bb);
      if (lag.abs() <= reach && (best < 0 || scores[k] > scores[best])) {
        best = k;
      }
    }
    // Sınırdaki tepe gerçek tepe değildir.
    final l = scores[best - 1];
    final m = scores[best];
    final r = scores[best + 1];
    if (m < l || m < r) return null;
    final bend = l - 2 * m + r;
    final sub = bend < -1e-9 ? 0.5 * (l - r) / bend : 0.0;
    return (best - reach - 1 + sub, m);
  }

  /// Yan yana şeritlerin kaymalarından yüzey.
  PageWarp? bySteps(PageWarp old, double reach, double error) {
    final p = _profiles(old);
    final fit = _Fitter(old);
    final lag = (pitch * reach).round();
    final half = (pitch * 1.5).round();
    var used = 0;
    for (var v = pitch * 1.5; v < _rows - pitch * 1.5; v += pitch * 0.75) {
      for (var s = 0; s + 1 < count; s++) {
        for (var gap = 1; gap <= 2 && s + gap < count; gap++) {
          final found = _shift(p[s], p[s + gap], v.round(), half, lag);
          if (found == null || found.$2 < 0.45) continue;
          used++;
          final y = _first + v;
          final a = _u(s);
          final b = _u(s + gap);
          fit.add(
            [(b, y, 1), (a, y, -1)],
            found.$1 + old.at(b, y) - old.at(a, y),
            found.$2 * found.$2 / gap,
          );
        }
      }
    }
    if (used < count * 2) return null;
    return fit.solve(pitch * error);
  }

  /// Her satırın kendi ortalamasından sapmasından yüzey ve [old] uygulanmış
  /// sayfadaki ortalama sapma.
  (PageWarp, double)? byLines(PageWarp old, double reach, double error) {
    final p = _profiles(old);
    final rows = _rows;
    final all = Float64List(rows);
    for (final strip in p) {
      for (var i = 0; i < rows; i++) {
        all[i] += strip[i];
      }
    }
    final centers = _peaks(all);
    if (centers.length < 4) return null;
    final fit = _Fitter(old);
    final lag = (pitch * reach).round();
    final half = (pitch * 0.5).round();
    final residuals = <double>[];
    var lines = 0;
    for (final c in centers) {
      final y = (_first + c).toDouble();
      final found = <(double, double, double)>[];
      for (var s = 0; s < count; s++) {
        final shift = _shift(all, p[s], c, half, lag);
        if (shift == null || shift.$2 < 0.6) continue;
        found.add((_u(s), shift.$1, shift.$2 * shift.$2));
      }
      if (found.length < 5) continue;
      lines++;
      // Satırın kendi yüksekliği bilinmez; yalnız biçimi kullanılır.
      final total = found.fold(0.0, (a, f) => a + f.$3);
      final middle = found.fold(0.0, (a, f) => a + f.$2 * f.$3) / total;
      for (final (u, shift, weight) in found) {
        residuals.add((shift - middle) * (shift - middle));
        fit.add(
          [(u, y, 1), for (final f in found) (f.$1, y, -f.$3 / total)],
          shift -
              middle +
              old.at(u, y) -
              found.fold(0.0, (a, f) => a + old.at(f.$1, y) * f.$3 / total),
          weight,
        );
      }
    }
    if (lines < 4) return null;
    residuals.sort();
    // Birkaç yanlış ölçüm ortalamayı bozmasın.
    final good = residuals.take((residuals.length * 0.95).ceil());
    final rms = sqrt(good.reduce((a, b) => a + b) / good.length);
    return (fit.solve(pitch * error), rms);
  }

  /// Satırların ortası: izin en güçlü tepeleri, aralarında en az 0,6 satır.
  List<int> _peaks(Float64List all) {
    final order = [
      for (var i = 1; i + 1 < all.length; i++)
        if (all[i] > 0 && all[i] >= all[i - 1] && all[i] > all[i + 1]) i,
    ]..sort((a, b) => all[b].compareTo(all[a]));
    if (order.isEmpty) return order;
    final strong = all[order[order.length ~/ 4]] * 0.1;
    final out = <int>[];
    for (final i in order) {
      if (all[i] < strong) break;
      if (out.every((o) => (o - i).abs() > pitch * 0.6)) out.add(i);
    }
    return out..sort();
  }

  /// Satırda mürekkepli sütun öbekleri: (baş, son).
  List<(double, double)> _runs(
    PageWarp warp,
    double y,
    double from,
    double to,
  ) {
    final a = max(1, from.round());
    final b = min(page.width - 2, to.round());
    final half = (pitch * 0.34).round();
    final runs = <(double, double)>[];
    var start = -1;
    for (var x = a; x <= b + 1; x++) {
      var dark = 0;
      if (x <= b) {
        final middle = y + warp.at(x.toDouble(), y);
        bool inked(double at) {
          final row = at.round();
          return row >= 0 &&
              row < page.height &&
              _ink[row * page.width + x] > 0.13;
        }

        // Satır arasında da süren iz harf değil, sayfanın kenarıdır.
        var between = 0;
        for (var i = -2; i <= 2; i++) {
          if (inked(middle - pitch * 0.5 + i)) between++;
          if (inked(middle + pitch * 0.5 + i)) between++;
        }
        for (var i = -half; i <= half && dark < 2 && between < 7; i++) {
          if (inked(middle + i)) dark++;
        }
      }
      if (dark == 2 && start < 0) start = x;
      if (dark < 2 && start >= 0) {
        runs.add((start.toDouble(), x.toDouble()));
        start = -1;
      }
    }
    return runs;
  }

  /// Öbekleri satırın kelimelerine paylaştırır: kelimeler harflerinden
  /// beklenen ene, araları boşluğa en çok benzesin. [loose] o ana dek
  /// bulunan genişletme, [slack] kelime eninde beklenen oynama.
  static List<_Word>? _wordsIn(
    List<(double, double)> runs,
    List<double> sizes,
    double Function(double x) open,
    double slack,
  ) {
    final n = sizes.length;
    final m = runs.length;
    if (m < n) return null;
    final from = [for (final r in runs) open(r.$1)];
    final to = [for (final r in runs) open(r.$2)];
    const space = 320;
    final unit =
        (to.last - from.first) /
        (sizes.reduce((a, b) => a + b) + (n - 1) * space);
    // Satırın başında ve sonunda yazı olmayan izler (cilt gölgesi, parmak)
    // atlanabilir.
    double skip(int a, int b) {
      var ink = 0.0;
      for (var i = a; i <= b; i++) {
        ink += (to[i] - from[i]) / unit / 120;
      }
      return ink * ink;
    }

    // cost[i][r]: ilk i + 1 kelime r. öbekte biter.
    final cost = [for (var i = 0; i < n; i++) List.filled(m, double.infinity)];
    final starts = [for (var i = 0; i < n; i++) List.filled(m, 0)];
    for (var i = 0; i < n; i++) {
      for (var r = i; r < m; r++) {
        var loose = 0.0;
        for (var q = r; q >= i; q--) {
          // Harflerin arası dardır; açık kalan yer kelimenin sınırıdır.
          if (q < r) {
            final gap = (from[q + 1] - to[q]) / unit;
            loose += pow(max(0.0, (gap - 130) / 60), 2);
          }
          final size = (to[r] - from[q]) / unit / sizes[i];
          if (size > 2) break;
          var c = log(size) / slack;
          c = c * c + loose;
          if (i == 0) {
            c += skip(0, q - 1);
          } else {
            final gap = (from[q] - to[q - 1]) / unit;
            final tight = max(0.0, (220 - gap) / 60);
            c += cost[i - 1][q - 1] + tight * tight;
          }
          if (c < cost[i][r]) {
            cost[i][r] = c;
            starts[i][r] = q;
          }
        }
      }
    }
    var end = m - 1;
    double whole(int r) => cost[n - 1][r] + skip(r + 1, m - 1);
    for (var r = n - 1; r < m; r++) {
      if (whole(r) < whole(end)) end = r;
    }
    if (whole(end).isInfinite) return null;
    final words = <_Word>[];
    var r = end;
    for (var i = n - 1; i >= 0; i--) {
      final q = starts[i][r];
      words.add((from: runs[q].$1, to: runs[r].$2, size: sizes[i]));
      r = q - 1;
    }
    return words;
  }

  /// Harf enlerinin sayfa boyunca değişimi: her kelimenin eni, harflerinden
  /// beklenenle karşılaştırılır.
  PageStretch? stretch(PageWarp warp, List<TracedLine> lines) {
    final all = Float64List(_rows);
    for (final strip in _profiles(warp)) {
      for (var i = 0; i < all.length; i++) {
        all[i] += strip[i];
      }
    }
    final centers = _peaks(all);
    final found = <(double, List<(double, double)>, List<double>)>[];
    for (final line in lines) {
      final words = line.text.split(' ').where((w) => w.isNotEmpty).toList();
      if (words.length < 4) continue;
      final span = line.right - line.left;
      final heights = [
        for (var i = 0; i <= 8; i++)
          () {
            final at = line.left + span * (i / 8);
            return warp.flatten(at.x, at.y);
          }(),
      ]..sort();
      final y = heights[4];
      // Satırın gerçek ortası izdedir.
      final near = [
        for (final c in centers)
          if ((_first + c - y).abs() < pitch * 0.45) _first + c.toDouble(),
      ]..sort((a, b) => (a - y).abs().compareTo((b - y).abs()));
      if (near.isEmpty) continue;
      found.add((
        near.first,
        _runs(
          warp,
          near.first,
          line.left.x - pitch * 0.3,
          line.right.x + pitch * 0.3,
        ),
        [for (final w in words) _widthOf(w)],
      ));
    }
    var surface = PageWarp._(area, Float64List(PageWarp._size));
    for (final (slack, error) in const [
      (0.35, 0.2),
      (0.25, 0.15),
      (0.2, 0.1),
      (0.15, 0.08),
    ]) {
      final fit = _Fitter(surface);
      var used = 0;
      for (final (y, runs, sizes) in found) {
        // Bu turdaki yüzeyle açılmış x.
        final table = Float64List(page.width + 2);
        for (var x = 0; x <= page.width; x++) {
          table[x + 1] = table[x] + max(0.3, 1 + surface.at(x + 0.5, y));
        }
        double open(double x) => table[x.round()];
        final words = _wordsIn(runs, sizes, open, slack);
        if (words == null) continue;
        double ratio(_Word w) => (open(w.to) - open(w.from)) / w.size;
        final ratios = [for (final w in words) ratio(w)]..sort();
        final middle = ratios[ratios.length ~/ 2];
        final good = [
          for (final w in words)
            if (w.size > 600 && log(ratio(w) / middle).abs() < slack * 2) w,
        ];
        if (good.length < 3) continue;
        // Satırın kendi ölçeği (eğik yazı, başlık) bilinmez, elenir.
        final total = good.fold(0.0, (s, w) => s + w.size);
        final scale = good.fold(0.0, (s, w) => s + w.to - w.from) / total;
        for (final w in good) {
          used++;
          final width = w.to - w.from;
          fit.add(
            [
              for (final (u, v, k) in _along(w, y)) (u, v, k / width),
              for (final o in good)
                for (final (u, v, k) in _along(o, y))
                  (u, v, -k * w.size / total / width),
            ],
            w.size * scale / width - 1,
            min(1, width / pitch / 2),
          );
        }
      }
      if (used < 80) return null;
      // Ölçek serbesttir (hepsi birlikte küçülse de oranlar tutar): yazının
      // ortası yerinde dursun.
      final (l, t, r, b) = area;
      for (var i = 0; i <= 12; i++) {
        final y = t + (b - t) * i / 12;
        fit.add(
          [
            for (var k = 0; k < 40; k++)
              (l + (r - l) * (0.2 + 0.6 * (k + 0.5) / 40), y, 1 / 40),
          ],
          0,
          used.toDouble(),
        );
      }
      surface = fit.solve(error, u: 0.006, v: 0.1, level: 0);
    }
    return PageStretch._from(surface);
  }

  /// Kelimenin üstünde integral noktaları.
  List<(double, double, double)> _along(_Word word, double y) {
    final size = word.to - word.from;
    final n = max(2, (size / pitch / 0.35).ceil());
    return [
      for (var i = 0; i < n; i++)
        (word.from + size * (i + 0.5) / n, y, size / n),
    ];
  }

  /// [warp]'ın düzelttiği kıvrım: satır boyunca ortalama sapma.
  double bow(PageWarp warp) {
    var sum = 0.0;
    var n = 0;
    for (var y = area.$2; y <= area.$4; y += pitch) {
      final d = [for (var s = 0; s < count; s++) warp.at(_u(s), y)];
      final mean = d.reduce((a, b) => a + b) / count;
      for (final x in d) {
        sum += (x - mean) * (x - mean);
        n++;
      }
    }
    return sqrt(sum / n);
  }
}

/// Yüzey katsayılarını ölçümlerden bulur; aykırı ölçümlerin ağırlığı
/// düşer, ölçüm olmayan yerde yüzey düz sürer.
class _Fitter {
  _Fitter(this._shape);

  static const _n = PageWarp._size;

  final PageWarp _shape;
  final _rows = <(Float64List, double, double)>[];

  void add(List<(double, double, double)> points, double value, double weight) {
    final row = Float64List(_n);
    final w = Float64List(8);
    for (final (u, v, k) in points) {
      final (iu, iv) = _shape._weights(u, v, w);
      for (var j = 0; j < 4; j++) {
        for (var i = 0; i < 4; i++) {
          row[(iv + j) * PageWarp._nu + iu + i] += k * w[i] * w[4 + j];
        }
      }
    }
    _rows.add((row, value, weight));
  }

  /// [scale]: olağan ölçüm hatası, piksel.
  PageWarp solve(
    double scale, {
    double u = 0.003,
    double v = 0.01,
    double level = 0.01,
  }) {
    const nu = PageWarp._nu;
    const nv = PageWarp._nv;
    var c = Float64List(_n);
    final smooth = Float64List(_n * _n);
    void penalty(List<(int, double)> terms, double k) {
      for (final (i, a) in terms) {
        for (final (j, b) in terms) {
          smooth[i * _n + j] += a * b * k;
        }
      }
    }

    final amount = _rows.length / _n;
    for (var row = 0; row < nv; row++) {
      for (var column = 0; column < nu; column++) {
        final i = row * nu + column;
        if (column + 2 < nu) {
          penalty([(i, 1), (i + 1, -2), (i + 2, 1)], amount * u);
        }
        if (row + 2 < nv) {
          penalty([(i, 1), (i + nu, -2), (i + 2 * nu, 1)], amount * v);
        }
        // Küçük çekim: ölçüm hiç yoksa kayma da yok.
        penalty([(i, 1)], amount * 1e-5);
      }
      // Satırın ortalama yüksekliği değişmez.
      penalty([for (var i = 0; i < nu; i++) (row * nu + i, 1)], amount * level);
    }
    for (var round = 0; round < 6; round++) {
      final a = Float64List.fromList(smooth);
      final b = Float64List(_n);
      for (final (row, value, weight) in _rows) {
        var w = weight;
        if (round > 0) {
          var got = 0.0;
          for (var i = 0; i < _n; i++) {
            got += row[i] * c[i];
          }
          final e = (got - value) / (scale * 2);
          w /= (1 + e * e) * (1 + e * e);
        }
        for (var i = 0; i < _n; i++) {
          final r = row[i];
          if (r == 0) continue;
          b[i] += w * r * value;
          for (var j = 0; j < _n; j++) {
            a[i * _n + j] += w * r * row[j];
          }
        }
      }
      c = _cholesky(a, b);
    }
    return PageWarp._(_shape._area, c);
  }

  static Float64List _cholesky(Float64List a, Float64List b) {
    for (var i = 0; i < _n; i++) {
      for (var j = 0; j <= i; j++) {
        var s = a[i * _n + j];
        for (var k = 0; k < j; k++) {
          s -= a[i * _n + k] * a[j * _n + k];
        }
        a[i * _n + j] = i == j ? sqrt(max(s, 1e-12)) : s / a[j * _n + j];
      }
    }
    final x = Float64List.fromList(b);
    for (var i = 0; i < _n; i++) {
      for (var k = 0; k < i; k++) {
        x[i] -= a[i * _n + k] * x[k];
      }
      x[i] /= a[i * _n + i];
    }
    for (var i = _n - 1; i >= 0; i--) {
      for (var k = i + 1; k < _n; k++) {
        x[i] -= a[k * _n + i] * x[k];
      }
      x[i] /= a[i * _n + i];
    }
    return x;
  }
}
