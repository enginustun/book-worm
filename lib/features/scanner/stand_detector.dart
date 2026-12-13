import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui';

/// Stand modunda (telefon kitabın üstüne sabitlenmiş) ne zaman çekileceğine
/// karar verir. Saf mantık; kamera ve Vision bilgisi her karede dışarıdan
/// verilir, böylece testte de çalışır.
///
/// Akış: sayfa çevrilirken görüntü büyük ölçüde değişir ([moving]), sonra
/// kâğıt yerine iner ([settling]), görüntü birkaç kare yerinde kalınca
/// ([steady]) ve sayfanın üstünde el yoksa çekilir. Aynı sayfa ikinci kez
/// çekilmez: yeni kare son *çekilen* sayfayla karşılaştırılır, el sayfaya
/// girip çıkınca da tekrar çekim olmaz.
enum StandPhase {
  /// İlk kare bekleniyor ya da sayfa çekildi, çevrilmesi bekleniyor.
  waiting,

  /// Sayfa çevriliyor (görüntü hızla değişiyor).
  moving,

  /// Hareket azaldı, kâğıdın oturması bekleniyor.
  settling,

  /// Sayfanın üstünde el var.
  handInFrame,

  /// Görüntü sabit, sayılıyor ([StandDetector.progress]).
  steady,

  /// Görüntü sabit ama son çekilen sayfayla aynı.
  samePage,

  /// Görüntü sabit ama karede yazılı sayfa yok (halı, masa, boş kâğıt).
  noPage,

  /// Çekim kararı verildi.
  capturing,
}

/// Bir karenin stand modu için özeti.
class StandFrame {
  const StandFrame({
    required this.coarse,
    required this.fine,
    this.hands = const [],
  });

  /// Kaba gri özet (hareket için); bkz. `PageCamera._frameSignature`.
  final List<double> coarse;

  /// İnce, parlaklığa göre normalleştirilmiş özet (aynı sayfa mı?); bkz.
  /// [fineSignature].
  final List<double> fine;

  /// Karede bulunan ellerin kutuları; 0-1 arası, sol üstten.
  final List<Rect> hands;
}

class StandDetector {
  StandDetector({
    required this.stillDiff,
    required this.stableFrames,
    this.changeDiff = 20,
    this.sameDiff = 0.3,
  });

  /// Kaba özette iki kare arası ortalama fark (0-255); altı "sabit".
  final double stillDiff;

  /// Çekim için gereken art arda sabit kare sayısı.
  final int stableFrames;

  /// Bunun üstü "sayfa çevriliyor".
  final double changeDiff;

  /// İnce özette (standart sapma birimi) bunun altı "aynı sayfa".
  /// Cihazda ölçülerek ayarlanacak; emin olunmayan durumda tekrar çekim
  /// sayfa kaçırmaktan iyidir, o yüzden düşük tutuldu.
  final double sameDiff;

  StandPhase _phase = StandPhase.waiting;
  StandPhase get phase => _phase;

  List<double>? _prevCoarse;
  List<double>? _lastCaptured;
  List<double>? _pendingFine;
  bool _sawMotion = false;
  bool _retake = false;
  int _steady = 0;

  /// Son karenin önceki kareyle farkı ve son çekimle farkı (ayar için
  /// ekranda gösterilir).
  double lastMotion = 0;
  double? lastSameness;

  /// Sabit sayımı, 0-1.
  double get progress =>
      _phase == StandPhase.steady ? (_steady / _needed).clamp(0, 1) : 0;

  int get _needed => stableFrames + 1;

  /// Bir kare işler; çekilmesi gerekiyorsa true döner. Çekim bitince
  /// [captured] ya da [retake] çağrılmalı.
  bool update(StandFrame frame) {
    final prev = _prevCoarse;
    _prevCoarse = frame.coarse;
    final motion = prev == null
        ? double.infinity
        : meanAbsDiff(frame.coarse, prev);
    lastMotion = motion;
    if (_phase == StandPhase.capturing) return false;

    if (motion > changeDiff) {
      if (prev != null) _sawMotion = true;
      return _set(StandPhase.moving);
    }
    if (frame.hands.any(handCoversPage)) {
      return _set(StandPhase.handInFrame);
    }
    if (motion >= stillDiff) {
      return _set(_sawMotion ? StandPhase.settling : _restPhase);
    }

    _steady++;
    if (_steady < _needed) {
      _phase = StandPhase.steady;
      return false;
    }
    final last = _lastCaptured;
    lastSameness = last == null ? null : meanAbsDiff(frame.fine, last);
    if (last != null && !_retake) {
      if (!_sawMotion || lastSameness! < sameDiff) {
        _steady = _needed; // sabit kalmayı sürdür, yeniden sayma
        _phase = _sawMotion ? StandPhase.samePage : StandPhase.waiting;
        return false;
      }
    }
    _pendingFine = frame.fine;
    _phase = StandPhase.capturing;
    _steady = 0;
    return true;
  }

  /// Çekilen sayfa kaydedildi; sonraki sayfa beklenir.
  void captured() {
    _lastCaptured = _pendingFine ?? _lastCaptured;
    _pendingFine = null;
    _sawMotion = false;
    _retake = false;
    _steady = 0;
    _phase = StandPhase.waiting;
  }

  /// Çekim kararından sonra karede sayfa bulunamadı; çekilmez. Görüntü
  /// sabit kalırsa birkaç kare sonra yeniden bakılır (kitap yerleşince).
  void noPage() {
    _pendingFine = null;
    _steady = 0;
    _phase = StandPhase.noPage;
  }

  /// Karede yazılı sayfa var mı? Vision'ın hızlı modunda en az [minLines]
  /// satır okunmalı; desenli halı ya da masa yazı vermez. Yalnız başlığı
  /// olan sayfa (ör. kitap adı ve yazar) iki satırla geçer, boş sayfa
  /// çekilmez.
  static bool looksLikePage(int textLines, {int minLines = 2}) =>
      textLines >= minLines;

  /// Çekim kullanılmadı (bulanık ya da hata); aynı sayfa yeniden çekilir.
  void retake() {
    _pendingFine = null;
    _retake = true;
    _steady = 0;
    _phase = StandPhase.settling;
  }

  StandPhase get _restPhase =>
      _lastCaptured == null ? StandPhase.settling : StandPhase.waiting;

  bool _set(StandPhase p) {
    _phase = p;
    _steady = 0;
    return false;
  }

  /// İki özetin ortalama mutlak farkı.
  static double meanAbsDiff(List<double> a, List<double> b) {
    final n = math.min(a.length, b.length);
    if (n == 0) return double.infinity;
    var sum = 0.0;
    for (var i = 0; i < n; i++) {
      sum += (a[i] - b[i]).abs();
    }
    return sum / n;
  }

  /// Sayfanın ortasına giren el çekimi durdurur. Kitabı kenarından tutan
  /// başparmaklar (çerçevenin dış şeridinde kalan küçük kesişme) sayılmaz.
  static bool handCoversPage(Rect hand) {
    const center = Rect.fromLTRB(0.12, 0.12, 0.88, 0.88);
    final overlap = hand.intersect(center);
    if (overlap.width <= 0 || overlap.height <= 0) return false;
    return overlap.width * overlap.height >= 0.01;
  }

  /// Çekilen fotoğraf bulanık mı? Keskinlik sayfanın içeriğine göre
  /// değiştiği için sabit eşik yerine bu oturumda kabul edilen çekimlerin
  /// ortancasıyla karşılaştırılır. Daha önce çekim yoksa kabul edilir.
  static bool isBlurry(double sharpness, List<double> accepted) {
    if (accepted.length < 2) return false;
    final sorted = [...accepted]..sort();
    final median = sorted[sorted.length ~/ 2];
    return sharpness < median * 0.55;
  }
}

/// Karenin ince özeti: ortadaki %90'lık alanda 48x64 blok, her blok 3x3
/// noktanın gri ortalaması; sonra ortalaması 0, standart sapması 1 olacak
/// biçimde normalleştirilir (ışık değişse de aynı sayfa aynı kalır).
List<double> fineSignature(
  Uint8List bytes,
  int width,
  int height,
  int bytesPerRow,
) {
  const gx = 48, gy = 64, samples = 3;
  final left = width * 0.05, top = height * 0.05;
  final bw = width * 0.9 / gx, bh = height * 0.9 / gy;
  final out = List<double>.filled(gx * gy, 0);
  for (var by = 0; by < gy; by++) {
    for (var bx = 0; bx < gx; bx++) {
      var sum = 0;
      for (var sy = 0; sy < samples; sy++) {
        final y = (top + by * bh + (sy + 0.5) * bh / samples).toInt();
        final row = y * bytesPerRow;
        for (var sx = 0; sx < samples; sx++) {
          final x = (left + bx * bw + (sx + 0.5) * bw / samples).toInt();
          final i = row + x * 4; // BGRA
          sum += bytes[i] + bytes[i + 1] + bytes[i + 2];
        }
      }
      out[by * gx + bx] = sum / (3 * samples * samples);
    }
  }
  return normalizeSignature(out);
}

/// Ortalamayı 0, standart sapmayı 1 yapar (düz görüntüde yalnız ortalama
/// çıkarılır).
List<double> normalizeSignature(List<double> v) {
  if (v.isEmpty) return v;
  final mean = v.reduce((a, b) => a + b) / v.length;
  var sq = 0.0;
  for (final x in v) {
    sq += (x - mean) * (x - mean);
  }
  final sd = math.sqrt(sq / v.length);
  final scale = sd < 1 ? 1.0 : sd;
  return [for (final x in v) (x - mean) / scale];
}
