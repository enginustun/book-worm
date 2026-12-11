import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../core/theme/app_mood.dart';

/// Günlük hedef halkası: [progress] 0..1 doldukça halka dolar (1'den büyük
/// değer tam halka). Dolunca [doneColor] olur. Ortasında [child].
class GoalRing extends StatelessWidget {
  const GoalRing({
    super.key,
    required this.progress,
    this.size = 28,
    this.stroke = 3,
    this.color,
    this.doneColor,
    this.child,
  });

  final double progress;
  final double size;
  final double stroke;
  final Color? color;

  /// Yoksa temaya uygun yeşil.
  final Color? doneColor;
  final Widget? child;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final p = progress.clamp(0.0, 1.0);
    final done = progress >= 1;
    return TweenAnimationBuilder<double>(
      tween: Tween(end: p),
      duration: const Duration(milliseconds: 500),
      curve: Curves.easeOutCubic,
      builder: (context, value, child) => CustomPaint(
        painter: _RingPainter(
          value: value,
          stroke: stroke,
          track: theme.colorScheme.outlineVariant.withValues(alpha: 0.6),
          color: done
              ? (doneColor ?? successColor(context))
              : (color ?? theme.colorScheme.primary),
        ),
        child: child,
      ),
      child: SizedBox.square(
        dimension: size,
        child: Center(child: child),
      ),
    );
  }
}

class _RingPainter extends CustomPainter {
  _RingPainter({
    required this.value,
    required this.stroke,
    required this.track,
    required this.color,
  });

  final double value;
  final double stroke;
  final Color track;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = (Offset.zero & size).deflate(stroke / 2);
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.round;
    canvas.drawArc(rect, 0, math.pi * 2, false, paint..color = track);
    if (value <= 0) return;
    canvas.drawArc(
      rect,
      -math.pi / 2,
      math.pi * 2 * value,
      false,
      paint..color = color,
    );
  }

  @override
  bool shouldRepaint(_RingPainter old) =>
      old.value != value || old.color != color || old.track != track;
}
