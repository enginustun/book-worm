import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/srs/sm2.dart';

/// Kartın atıldığı yön ve karşılığı: sağ bildim, sol bilemedim, yukarı
/// zorlandım. Aşağı bir şey yapmaz.
enum SwipeDirection {
  right(ReviewGrade.good),
  left(ReviewGrade.again),
  up(ReviewGrade.hard);

  const SwipeDirection(this.grade);

  final ReviewGrade grade;

  static SwipeDirection of(ReviewGrade g) =>
      values.firstWhere((d) => d.grade == g);
}

/// Sürüklenip atılan kart. Sürüklerken yöne doğru eğilir; eşik geçilince
/// renk ve damga belirir, bir kez titrer. Eşik geçilmeden bırakılırsa
/// yerine yaylanır. Düğmelerle de atılabilir: [SwipeCardState.swipe].
class SwipeCard extends StatefulWidget {
  const SwipeCard({
    super.key,
    required this.child,
    required this.onSwiped,
    required this.labelFor,
    this.onTap,
  });

  final Widget child;
  final void Function(SwipeDirection) onSwiped;

  /// Damganın yazısı (Bildim, Bilemedim, Zorlandım).
  final String Function(SwipeDirection) labelFor;
  final VoidCallback? onTap;

  @override
  State<SwipeCard> createState() => SwipeCardState();
}

/// Yönlerin rengi (damga, ışıma, düğmeler).
Color swipeColor(SwipeDirection d) => switch (d) {
  SwipeDirection.right => Colors.green,
  SwipeDirection.left => Colors.red,
  SwipeDirection.up => Colors.orange,
};

class SwipeCardState extends State<SwipeCard>
    with SingleTickerProviderStateMixin {
  Offset _offset = Offset.zero;
  late final AnimationController _anim = AnimationController(vsync: this);
  Animation<Offset>? _tween;
  bool _gone = false;
  SwipeDirection? _armed;

  @override
  void initState() {
    super.initState();
    _anim.addListener(() {
      final t = _tween;
      if (t != null) setState(() => _offset = t.value);
    });
  }

  @override
  void dispose() {
    _anim.dispose();
    super.dispose();
  }

  /// Kartın alanı (LayoutBuilder'dan; build sırasında da okunabilir).
  Size _size = const Size(360, 600);

  /// O anki sürüklemenin yönü (eşiği geçmese de) ve eşiğe oranı (0-1+).
  (SwipeDirection?, double) _intent(Offset o) {
    final s = _size;
    if (o.dy < 0 && -o.dy > o.dx.abs()) {
      return (SwipeDirection.up, -o.dy / (s.height * 0.22));
    }
    if (o.dx == 0) return (null, 0);
    return (
      o.dx > 0 ? SwipeDirection.right : SwipeDirection.left,
      o.dx.abs() / (s.width * 0.3),
    );
  }

  /// İçerik kayan kartta kaydırma bildirimleri: kaydırma kenara dayanınca
  /// sürükleme karta geçer (yukarı atmak için önce sonuna kadar kaydırılır,
  /// sonra kart kalkar). Kart kalkmışken ters yöne çekilirse önce kart iner.
  bool onScroll(ScrollNotification n) {
    if (n.metrics.axis != Axis.vertical || _gone) return false;
    if (n is OverscrollNotification && n.dragDetails != null) {
      _onUpdate(n.dragDetails!);
    } else if (n is ScrollUpdateNotification &&
        n.dragDetails != null &&
        _offset != Offset.zero) {
      _onUpdate(n.dragDetails!);
    } else if (n is ScrollEndNotification && _offset != Offset.zero) {
      _onEnd(n.dragDetails ?? DragEndDetails());
    }
    return false;
  }

  void _onUpdate(DragUpdateDetails d) {
    if (_gone) return;
    _anim.stop();
    setState(() => _offset += d.delta);
    final (dir, p) = _intent(_offset);
    final armed = p >= 1 ? dir : null;
    if (armed != null && armed != _armed) HapticFeedback.selectionClick();
    _armed = armed;
  }

  void _onEnd(DragEndDetails d) {
    if (_gone) return;
    final v = d.velocity.pixelsPerSecond;
    var (dir, p) = _intent(_offset);
    // Hızlı fiske de sayılır.
    if (p < 1) {
      if (v.dy < -900 && -v.dy > v.dx.abs()) {
        dir = SwipeDirection.up;
        p = 1;
      } else if (v.dx.abs() > 900 && v.dx.abs() > v.dy.abs()) {
        dir = v.dx > 0 ? SwipeDirection.right : SwipeDirection.left;
        p = 1;
      }
    }
    if (dir != null && p >= 1) {
      swipe(dir);
    } else {
      _armed = null;
      _animateTo(
        Offset.zero,
        const Duration(milliseconds: 380),
        Curves.elasticOut,
      );
    }
  }

  /// Kartı [dir] yönüne atar; uçuş bitince [SwipeCard.onSwiped] çağrılır.
  Future<void> swipe(SwipeDirection dir) async {
    if (_gone) return;
    _gone = true;
    _armed = dir;
    HapticFeedback.mediumImpact();
    final s = _size;
    final target = switch (dir) {
      SwipeDirection.right => Offset(s.width * 1.5, _offset.dy + 40),
      SwipeDirection.left => Offset(-s.width * 1.5, _offset.dy + 40),
      SwipeDirection.up => Offset(_offset.dx, -s.height * 1.3),
    };
    await _animateTo(target, const Duration(milliseconds: 260), Curves.easeIn);
    if (mounted) widget.onSwiped(dir);
  }

  Future<void> _animateTo(Offset to, Duration d, Curve curve) {
    _tween = Tween(
      begin: _offset,
      end: to,
    ).animate(CurvedAnimation(parent: _anim, curve: curve));
    _anim.duration = d;
    return _anim.forward(from: 0).orCancel.catchError((_) {});
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      _size = box.biggest.isFinite ? box.biggest : _size;
      return _card();
    },
  );

  Widget _card() {
    final (dir, p) = _intent(_offset);
    final strength = _gone ? 1.0 : p.clamp(0.0, 1.0);
    final color = dir == null ? null : swipeColor(dir);
    return GestureDetector(
      onTap: widget.onTap,
      onPanUpdate: _onUpdate,
      onPanEnd: _onEnd,
      child: Transform.translate(
        offset: _offset,
        child: Transform.rotate(
          // Yana atarken alttan tutulmuş gibi eğilir.
          angle: (_offset.dx / _size.width) * 0.35,
          alignment: const Alignment(0, 1.4),
          child: Stack(
            fit: StackFit.passthrough,
            children: [
              DecoratedBox(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(24),
                  boxShadow: [
                    if (color != null && strength > 0)
                      BoxShadow(
                        color: color.withValues(alpha: 0.5 * strength),
                        blurRadius: 30 * strength,
                        spreadRadius: 2,
                      ),
                  ],
                ),
                child: widget.child,
              ),
              if (dir != null && strength > 0.15)
                Positioned(
                  top: dir == SwipeDirection.up ? null : 28,
                  bottom: dir == SwipeDirection.up ? 90 : null,
                  left: dir == SwipeDirection.right ? 24 : null,
                  right: dir == SwipeDirection.left ? 24 : null,
                  child: dir == SwipeDirection.up
                      ? SizedBox(
                          width: _size.width,
                          child: Center(child: _stamp(dir, strength)),
                        )
                      : _stamp(dir, strength),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _stamp(SwipeDirection dir, double strength) {
    final color = swipeColor(dir);
    return IgnorePointer(
      child: Opacity(
        opacity: strength,
        child: Transform.rotate(
          angle: switch (dir) {
            SwipeDirection.right => -0.25,
            SwipeDirection.left => 0.25,
            SwipeDirection.up => 0,
          },
          child: Container(
            key: ValueKey('stamp_${dir.name}'),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
            decoration: BoxDecoration(
              border: Border.all(color: color, width: 4),
              borderRadius: BorderRadius.circular(10),
              color: Theme.of(context).colorScheme.surface
                  .withValues(alpha: 0.85),
            ),
            child: Text(
              widget.labelFor(dir).toUpperCase(),
              style: TextStyle(
                color: color,
                fontSize: 28,
                fontWeight: FontWeight.w900,
                letterSpacing: 2,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Kartın dokununca dönmesi: yarıda yüz değişir ([onHalf]).
class FlipCard extends StatefulWidget {
  const FlipCard({super.key, required this.child});

  final Widget child;

  @override
  State<FlipCard> createState() => FlipCardState();
}

class FlipCardState extends State<FlipCard>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 360),
  );

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  /// Döndürür; yarı yolda [onHalf] (yüzü değiştir) çağrılır.
  Future<void> flip(VoidCallback onHalf) async {
    if (_c.isAnimating) return;
    await _c.animateTo(0.5, curve: Curves.easeIn);
    onHalf();
    await _c.animateTo(1, curve: Curves.easeOut);
    _c.value = 0;
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _c,
    child: widget.child,
    builder: (context, child) {
      final v = _c.value;
      // 0 → π/2 (kenardan görünür), yüz değişir, -π/2 → 0.
      final angle = v < 0.5 ? v * math.pi : (v - 1) * math.pi;
      return Transform(
        alignment: Alignment.center,
        transform: Matrix4.identity()
          ..setEntry(3, 2, 0.0012)
          ..rotateY(angle),
        child: child,
      );
    },
  );
}
