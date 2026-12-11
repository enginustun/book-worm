import 'dart:async';

/// Okuma süresini sayar: ekran açık, uygulama önde ve son dokunuştan beri
/// [idleLimit] geçmediyse her [tick] süreye eklenir. Biriken süre dakikada
/// bir ve kapanınca [onFlush] ile kaydedilir.
class ReadingTimer {
  ReadingTimer({
    required this.onFlush,
    this.tick = const Duration(seconds: 15),
    this.idleLimit = const Duration(minutes: 3),
    DateTime Function()? clock,
  }) : _clock = clock ?? DateTime.now {
    _lastTouch = _clock();
    _timer = Timer.periodic(tick, (_) => tickNow());
  }

  final void Function(int seconds) onFlush;
  final Duration tick;
  final Duration idleLimit;
  final DateTime Function() _clock;
  late DateTime _lastTouch;
  Timer? _timer;
  bool _active = true;
  int _pending = 0;

  /// Kullanıcı sayfaya dokundu ya da sayfa değişti.
  void touch() => _lastTouch = _clock();

  /// Uygulama arka plana geçti / öne geldi.
  void setActive(bool active) {
    _active = active;
    if (active) {
      touch();
    } else {
      flush();
    }
  }

  void tickNow() {
    if (!_active || _clock().difference(_lastTouch) > idleLimit) return;
    _pending += tick.inSeconds;
    if (_pending >= 60) flush();
  }

  void flush() {
    if (_pending == 0) return;
    final s = _pending;
    _pending = 0;
    onFlush(s);
  }

  void dispose() {
    _timer?.cancel();
    flush();
  }
}
