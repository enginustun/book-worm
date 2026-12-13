import 'dart:async';

/// Bir sayfanın okunmuş sayılması için üzerinde durulması gereken süre
/// (saniye). Dakikada ~200 kelime (rahat bir okur; 400 ile sayfanın yarısı
/// okunmadan sayılıyordu) esas alınır: 250 kelimelik sayfa 75 sn. Az yazılı
/// (resimli, boş) sayfaya 2 sn yeter; süre 3 ile 120 sn arasında tutulur.
int requiredReadSeconds(int words) {
  if (words < 20) return 2;
  return (words * 60 / readingWordsPerMinute).round().clamp(3, 120);
}

/// [requiredReadSeconds]'ın esas aldığı okuma hızı.
const readingWordsPerMinute = 200;

/// Metindeki kelime sayısı.
int wordCount(String text) => _word.allMatches(text).length;
final _word = RegExp(r'[\p{L}\p{N}]+', unicode: true);

/// Okuma ekranında o an okunan sayfada geçen süreyi sayar. Uygulama önde
/// değilse ya da son dokunuştan beri [idleLimit] geçtiyse (sesli okuma
/// sürerken hariç) süre işlemez. Sayfalar değişirken birikenler [onFlush]
/// ile (sayfa, saniye) olarak kaydedilir: sayfa değişince, bir sayfada
/// [flushEvery] saniye birikince ve kapanırken.
class PageDwell {
  PageDwell({
    required this.onFlush,
    this.listening,
    this.idleLimit = const Duration(minutes: 3),
    this.flushEvery = 5,
    DateTime Function()? clock,
    bool startTimer = true,
  }) : _clock = clock ?? DateTime.now {
    _lastTouch = _clock();
    if (startTimer) {
      _timer = Timer.periodic(const Duration(seconds: 1), (_) => tick());
    }
  }

  final void Function(int page, int seconds) onFlush;
  final Duration idleLimit;
  final int flushEvery;
  final DateTime Function() _clock;
  late DateTime _lastTouch;
  Timer? _timer;
  bool _active = true;
  int? _page;
  int _pending = 0;

  /// Sesli okuma sürüyor mu: sürüyorsa dokunulmasa da dinleniyor sayılır.
  final bool Function()? listening;

  /// O an okunan sayfa (null: sayfa yok).
  int? get page => _page;
  set page(int? value) {
    if (value == _page) return;
    flush();
    _page = value;
  }

  /// Kullanıcı ekrana dokundu.
  void touch() => _lastTouch = _clock();

  /// Uygulama öne geldi / arka plana geçti.
  void setActive(bool active) {
    _active = active;
    if (active) {
      touch();
    } else {
      flush();
    }
  }

  /// Bir saniye geçti.
  void tick() {
    if (!_active || _page == null) return;
    final idle = _clock().difference(_lastTouch) > idleLimit;
    if (idle && !(listening?.call() ?? false)) return;
    _pending++;
    if (_pending >= flushEvery) flush();
  }

  void flush() {
    final page = _page;
    if (_pending == 0 || page == null) return;
    final s = _pending;
    _pending = 0;
    onFlush(page, s);
  }

  void dispose() {
    _timer?.cancel();
    flush();
  }
}
