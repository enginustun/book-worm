import 'dart:math' as math;

/// Raftaki bir yer: dik kitap ya da yatık yığın. Fizik değil, geometri:
/// kitap bırakıldığı yerde durur; yanında boşluk varsa en yakın dayanağa
/// (komşu kitap ya da yan tahta) doğru devrilip ona yaslanır, dayanak çok
/// uzaksa yan yatar.
class ShelfItem {
  const ShelfItem({
    required this.id,
    required this.width,
    required this.height,
    this.pile = false,
    this.x,
  });

  final int id;

  /// Dik kitapta sırtın eni; yığında en uzun kitabın boyu.
  final double width;

  /// Dik kitapta boyu; yığında yığının yüksekliği.
  final double height;
  final bool pile;

  /// Kayıtlı yeri (rafın iç sol kenarından); null: komşusunun yanına dizilir.
  final double? x;
}

/// Bir yerin duruşu. [angle] artı sola, eksi sağa yatıklık (radyan); ±π/2
/// yan yatmış demek. Sola yatan kitap sol alt köşesi, sağa yatan sağ alt
/// köşesi üstünde döner. [side] kitabın yatma yönü (-1 sol, 1 sağ, 0 dik):
/// dayanağına bitişik olduğu için dik dursa da yönünü korur, dayanağı
/// alınınca o yana devrilir.
class ItemPose {
  const ItemPose(this.x, this.angle, [this.side = 0]);

  final double x;
  final double angle;
  final int side;

  bool get flat => angle.abs() > 1.5;

  @override
  String toString() =>
      'ItemPose(${x.toStringAsFixed(1)}, ${angle.toStringAsFixed(3)}, $side)';
}

/// Yan yatmaya geçilen eğim: bundan dik yaslanmak yerine kitap yatar
/// (yatacak yer varsa).
const flatAfter = 1.0;

/// Dizilen kitapların arasında bırakılan küçük boşluk: hepsi aynı açıda
/// durmasın diye kitaba göre 0-4 px.
double packGap(int id) => const [0.0, 1.5, 3.0, 4.0, 2.0][(id * 7 + 3) % 5];

/// Yerleri kesinleştirir: yeri olmayan kitap soldakinin yanına dizilir,
/// üst üste binenler sağa itilir, sağ tahtayı aşanlar sola itilir.
List<double> settlePositions(List<ShelfItem> items, double capacity) {
  final xs = <double>[];
  var right = 0.0;
  for (final it in items) {
    var x = it.x ?? right + packGap(it.id);
    if (x < right) x = right;
    xs.add(x);
    right = x + it.width;
  }
  // Sağ tahtadan taşan varsa geriye doğru sıkıştır.
  var limit = capacity;
  for (var i = items.length - 1; i >= 0; i--) {
    if (xs[i] + items[i].width > limit) xs[i] = limit - items[i].width;
    limit = xs[i];
  }
  for (var i = 0; i < xs.length; i++) {
    if (xs[i] < 0) xs[i] = 0;
  }
  return xs;
}

/// Kitabın ağırlığı: boyu × kalınlığı (kalınlık sayfa sayısından gelir).
double bookWeight(ShelfItem it) => it.width * it.height;

/// Her yerin duruşu. Yerler [settlePositions] ile kesinleşmiş olmalı.
///
/// [sides]: kitapların bilinen yatma yönü. Yatık kitap o yöne yaslanmayı
/// sürdürür (dayanağı alınınca aynı yana devrilmeye devam eder); dik duran
/// her seferinde yeniden bakılır (yanı açıldıysa uygun yana düşer). Yönü bilinmeyen (yeni bırakılan) kitap en yakın
/// dayanağa yatar; ondan uzaklaşan bir komşu o yanda daha uzak sayılır.
/// [random] verilirse iki yanı da açık yeni kitap çoğunlukla yakın yana,
/// bazen öbür yana düşer (yakınlıkla ağırlıklı).
///
/// Birbirine doğru yatan iki kitap grubu ortada buluşmaz: ağır basan grup
/// hafif olanı kendi yönüne iter, hepsi aynı yana yatar. Kitaplar sırayla
/// birbirine yaslanır: dayanağa en yakın olan ona, sonraki ona...
List<ItemPose> restPoses(
  List<ShelfItem> items,
  List<double> xs,
  double capacity, {
  Map<int, int> sides = const {},
  math.Random? random,
}) {
  final n = items.length;
  double gapLeft(int i) =>
      i == 0 ? xs[0] : xs[i] - (xs[i - 1] + items[i - 1].width);
  double gapRight(int i) => i == n - 1
      ? capacity - (xs[i] + items[i].width)
      : xs[i + 1] - (xs[i] + items[i].width);
  double gapOn(int i, int s) => s < 0 ? gapLeft(i) : gapRight(i);

  final side = List<int>.filled(n, 0);
  final fresh = <int>[];
  // Dik duranlar her seferinde yeniden bakılır: yanındaki kitap alınınca
  // boşluk açıldıysa uygun yana düşer.
  final upright = <int>[];
  for (var i = 0; i < n; i++) {
    if (items[i].pile) continue;
    final known = sides[items[i].id];
    if (known == null) {
      fresh.add(i);
    } else if (known == 0) {
      upright.add(i);
    } else {
      side[i] = known.sign;
    }
  }

  // Önce yönü bilinenlerin açıları (yeniler dik varsayılır): yeni kitap
  // yönünü komşularının duruşuna göre seçer.
  var angles = _leanAngles(items, xs, capacity, side);

  for (final i in [...upright, ...fresh]) {
    final h = items[i].height;
    // Komşu bu kitaptan uzağa yatıyorsa değeceği yer o kadar uzaktadır.
    double effective(int s) {
      final gap = gapOn(i, s);
      final j = i + s;
      if (j < 0 || j >= n || items[j].pile) return gap;
      final away = s > 0 ? -angles[j] : angles[j];
      if (away <= 0) return gap;
      final contact = math.min(h, items[j].height);
      return gap + contact * math.tan(math.min(away, 1.3));
    }

    // O yandaki komşu bu kitaba doğru yatıyorsa o boşluk onundur.
    bool taken(int s) {
      final j = i + s;
      return j >= 0 && j < n && !items[j].pile && side[j] == -s;
    }

    // Tabanı komşuya değse de komşu ondan uzağa yatıyorsa o yan açıktır.
    final l = taken(-1) ? 0.0 : effective(-1);
    final r = taken(1) ? 0.0 : effective(1);
    var s = 0;
    if (l <= 1 && r <= 1) {
      s = 0;
    } else if (l <= 1) {
      // Bir yanı dayalı: öbür yandaki boşluk küçükse ona yaslanır (kitaplar
      // hep aynı durmasın), büyükse dik durur.
      s = r < h * 0.08 ? 1 : 0;
    } else if (r <= 1) {
      s = l < h * 0.08 ? -1 : 0;
    } else if (random != null && fresh.contains(i)) {
      // Yeni bırakılan kitap iki yanı da açıksa çoğunlukla yakın yana
      // düşer; yakınlık farkı azaldıkça öbür yana düşme şansı artar.
      final dl = effective(-1), dr = effective(1);
      final pLeft = dr * dr / (dl * dl + dr * dr);
      s = random.nextDouble() < pLeft ? -1 : 1;
    } else {
      s = effective(-1) <= effective(1) ? -1 : 1;
    }
    side[i] = s;
  }

  // Birbirine doğru yatan gruplar: ağır basan hafifi kendi yönüne iter.
  // Bir grup döndükçe yeni karşılaşmalar çıkabilir; sırayla çözülür.
  // Yatan grubun ağırlığı ([i]'den [dir] yönüne yaslanan kitaplar).
  double runWeight(int i, int dir) {
    var w = 0.0;
    for (var k = i; k >= 0 && k < n && side[k] == dir; k -= dir) {
      w += bookWeight(items[k]);
    }
    return w;
  }

  for (var round = 0; round < 2 * n; round++) {
    var changed = false;
    // Dik kitaplar dengesizdir: belirgin eğimle yaslanan grup, bitişik dik
    // kitapları (bir blok) arkalarında boşluk varsa birlikte devirir. Blok
    // çok ağırsa (grubun dört katından fazla) direnir.
    for (var i = 0; i < n; i++) {
      for (final dir in const [1, -1]) {
        final j = i + dir;
        if (side[i] != dir || j < 0 || j >= n) continue;
        if (side[j] != 0 || items[j].pile) continue;
        // Hafifçe değen (az eğik) kitap komşusunu itecek kadar güç vermez.
        if (gapOn(i, dir) < items[i].height * 0.03) continue;
        // Blok: j'den dir yönüne bitişik dik kitaplar.
        var end = j;
        var block = bookWeight(items[j]);
        while (gapOn(end, dir) <= 1) {
          final k = end + dir;
          if (k < 0 || k >= n || side[k] != 0 || items[k].pile) break;
          end = k;
          block += bookWeight(items[k]);
        }
        if (gapOn(end, dir) <= 1) continue; // Arkası dayalı: devrilemez.
        if (runWeight(i, dir) * 4 <= block) continue;
        for (var k = j; k != end + dir; k += dir) {
          side[k] = dir;
        }
        changed = true;
      }
    }
    for (var i = 0; i + 1 < n; i++) {
      if (side[i] != 1 || side[i + 1] != -1) continue;
      var a = i; // Sağa yatan grup: a..i
      while (a > 0 && side[a - 1] == 1) {
        a--;
      }
      var b = i + 1; // Sola yatan grup: i+1..b
      while (b + 1 < n && side[b + 1] == -1) {
        b++;
      }
      var right = 0.0, left = 0.0;
      for (var k = a; k <= i; k++) {
        right += bookWeight(items[k]);
      }
      for (var k = i + 1; k <= b; k++) {
        left += bookWeight(items[k]);
      }
      // Eşitse yeni bırakılan taraf yenilir (yerleşik düzen bozulmasın).
      bool freshIn(int from, int to) => fresh.any((k) => k >= from && k <= to);
      final rightWins = right != left
          ? right > left
          : freshIn(i + 1, b) || !freshIn(a, i);
      if (rightWins) {
        for (var k = i + 1; k <= b; k++) {
          side[k] = 1;
        }
      } else {
        for (var k = a; k <= i; k++) {
          side[k] = -1;
        }
      }
      changed = true;
    }
    if (!changed) break;
  }

  angles = _leanAngles(items, xs, capacity, side);
  return [for (var i = 0; i < n; i++) ItemPose(xs[i], angles[i], side[i])];
}

/// Yatma yönleri belli kitapların açıları: sağa yatanlar sağdan sola, sola
/// yatanlar soldan sağa, her biri dayanağına (yan tahta, dik kitap ya da
/// aynı yana yatmış komşusu) değene kadar devrilir.
List<double> _leanAngles(
  List<ShelfItem> items,
  List<double> xs,
  double capacity,
  List<int> side,
) {
  final n = items.length;
  final angles = List<double>.filled(n, 0);
  // Sağa yatanları hesaplayan yardımcı; sola yatanlar için ayna görüntüsü
  // verilir (x' = kapasite - x - en).
  void solve(int dir) {
    double xOf(int i) => dir > 0 ? xs[i] : capacity - xs[i] - items[i].width;
    final order = [for (var i = 0; i < n; i++) i];
    // Dayanağa yakından uzağa: sağa yatanlarda sağdan sola.
    if (dir > 0) {
      order.sort((a, b) => b.compareTo(a));
    }
    for (final i in order) {
      if (side[i] != dir || items[i].pile) continue;
      final it = items[i];
      final pivot = xOf(i) + it.width; // Döndüğü alt köşe.
      final j = i + dir;
      // Dayanağın yüzü: x = c + y·tan(a), tepesi (qx, qy).
      double c, a, qx, qy;
      if (j < 0 || j >= n) {
        c = capacity;
        a = 0;
        qx = capacity;
        qy = double.infinity;
      } else {
        final nb = items[j];
        final nx = xOf(j);
        final na = side[j] == dir ? angles[j].abs() : 0.0;
        if (na > 1.5) {
          // Yan yatmış komşu: alçak, dik bir duvar gibi.
          c = nx + nb.width;
          a = 0;
          qx = c;
          qy = nb.width;
        } else {
          a = na;
          // Komşu öbür alt köşesi üstünde döndüğü için bu köşesi kalkar.
          c = nx + nb.width - nb.width / math.cos(a);
          qx = nx + nb.width * (1 - math.cos(a)) + nb.height * math.sin(a);
          qy = nb.width * math.sin(a) + nb.height * math.cos(a);
        }
      }
      final gap = c - pivot;
      final room = j < 0 || j >= n ? capacity - pivot : xOf(j) - pivot;
      if (gap <= 0.5) {
        // Dayanağa bitişik: onunla aynı açıda durur.
        angles[i] = dir * -a;
        continue;
      }
      // Kitabın üst köşesi dayanağın yüzüne değer...
      var angle = a + math.asin(math.min(1, gap * math.cos(a) / it.height));
      // ...ya da dayanak daha alçaksa onun tepesi kitabın yüzüne.
      if (it.height * math.cos(angle) > qy) {
        angle = math.atan2(qx - pivot, qy);
      }
      if (angle > flatAfter) {
        if (room >= it.height) {
          angles[i] = dir * -math.pi / 2;
          continue;
        }
        angle = math.min(angle, 1.3);
      }
      angles[i] = dir * -angle;
    }
  }

  solve(1);
  solve(-1);
  return angles;
}

/// Yerin rafta kapladığı aralık (yan yatan kitap devrildiği yana uzanır).
(double, double) footprint(ShelfItem it, ItemPose pose) {
  if (!pose.flat) return (pose.x, pose.x + it.width);
  return pose.angle > 0
      ? (pose.x - it.height, pose.x)
      : (pose.x + it.width, pose.x + it.width + it.height);
}

/// [width] enindeki kitabın [want] yerine bırakılabileceği en yakın boş yer
/// (dik kitapların tabanları ve yan yatanlar arasında; [skip] sürüklenen
/// kitabın kendisi). Sığacak boşluk yoksa null. Dönen: (yer, sıra).
(double, int)? freeSpot(
  List<ShelfItem> items,
  List<ItemPose> poses,
  double capacity,
  double width,
  double want, {
  int? skip,
}) {
  final taken = <(double, double, int)>[];
  for (var i = 0; i < items.length; i++) {
    if (items[i].id == skip) continue;
    final (a, b) = footprint(items[i], poses[i]);
    taken.add((a, b, i));
  }
  taken.sort((p, q) => p.$1.compareTo(q.$1));
  // Boşluklar: (sol, sağ, sağındaki yerin sırası).
  final gaps = <(double, double)>[];
  var left = 0.0;
  for (final (a, b, _) in taken) {
    if (a > left) gaps.add((left, a));
    left = math.max(left, b);
  }
  if (capacity > left) gaps.add((left, capacity));
  (double, int)? best;
  var bestDistance = double.infinity;
  for (final (a, b) in gaps) {
    if (b - a < width) continue;
    final x = want.clamp(a, b - width).toDouble();
    final d = (x - want).abs();
    if (d < bestDistance) {
      bestDistance = d;
      // Sırası: tabanı bu yerin solunda kalan kitap sayısı.
      var index = 0;
      for (var i = 0; i < items.length; i++) {
        if (items[i].id == skip) continue;
        if (poses[i].x < x) index++;
      }
      best = (x, index);
    }
  }
  return best;
}
