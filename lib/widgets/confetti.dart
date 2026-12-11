import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

/// Bir kez patlayan küçük konfeti: parçalar üstten saçılır, dönerek düşer
/// ve söner. Dokunmaları engellemez; azaltılmış hareket ayarında çizilmez.
class ConfettiBurst extends StatefulWidget {
  const ConfettiBurst({super.key, this.count = 70});

  final int count;

  @override
  State<ConfettiBurst> createState() => _ConfettiBurstState();
}

class _ConfettiBurstState extends State<ConfettiBurst>
    with SingleTickerProviderStateMixin {
  late final _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2200),
  );
  late final List<_Piece> _pieces;

  static const _colors = [
    Color(0xFFE53935),
    Color(0xFFFB8C00),
    Color(0xFFFDD835),
    Color(0xFF43A047),
    Color(0xFF1E88E5),
    Color(0xFF8E24AA),
  ];

  @override
  void initState() {
    super.initState();
    final r = math.Random(7);
    _pieces = [
      for (var i = 0; i < widget.count; i++)
        _Piece(
          // Yatay hız ve yukarı doğru ilk hız (ekran oranı / saniye).
          vx: (r.nextDouble() - 0.5) * 1.3,
          vy: -0.35 - r.nextDouble() * 0.35,
          spin: (r.nextDouble() - 0.5) * 14,
          size: 6 + r.nextDouble() * 6,
          color: _colors[i % _colors.length],
          delay: r.nextDouble() * 0.12,
        ),
    ];
    _controller.forward();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.maybeDisableAnimationsOf(context) ?? false) {
      return const SizedBox.shrink();
    }
    return IgnorePointer(
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, _) => CustomPaint(
          size: Size.infinite,
          painter: _ConfettiPainter(_pieces, _controller.value * 2.2),
        ),
      ),
    );
  }
}

class _Piece {
  const _Piece({
    required this.vx,
    required this.vy,
    required this.spin,
    required this.size,
    required this.color,
    required this.delay,
  });

  final double vx;
  final double vy;
  final double spin;
  final double size;
  final Color color;
  final double delay;
}

class _ConfettiPainter extends CustomPainter {
  _ConfettiPainter(this.pieces, this.seconds);

  final List<_Piece> pieces;
  final double seconds;

  @override
  void paint(Canvas canvas, Size size) {
    const gravity = 1.1;
    final paint = Paint();
    for (final p in pieces) {
      final t = seconds - p.delay;
      if (t <= 0) continue;
      final x = 0.5 + p.vx * t;
      final y = 0.42 + p.vy * t + gravity * t * t / 2;
      final fade = (1 - (t - 1.4) / 0.6).clamp(0.0, 1.0);
      if (fade <= 0) continue;
      paint.color = p.color.withValues(alpha: fade);
      canvas.save();
      canvas.translate(x * size.width, y * size.height);
      canvas.rotate(p.spin * t);
      // Dönen kâğıt: eni dönüşle daralıp genişler.
      final w = p.size * (0.35 + 0.65 * math.cos(p.spin * t * 0.7).abs());
      canvas.drawRect(
        Rect.fromCenter(center: Offset.zero, width: w, height: p.size * 0.6),
        paint,
      );
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(_ConfettiPainter old) => old.seconds != seconds;
}
