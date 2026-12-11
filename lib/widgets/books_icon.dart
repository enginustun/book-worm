import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

/// Kitaplık simgesi: rafta yan yana üç kitap, sonuncusu komşusuna yaslanmış.
/// Renk ve boy [IconTheme]'den gelir; [filled] seçili hâl (dolu kitaplar).
class BooksIcon extends StatelessWidget {
  const BooksIcon({super.key, this.filled = false});

  final bool filled;

  @override
  Widget build(BuildContext context) {
    final theme = IconTheme.of(context);
    final size = theme.size ?? 24;
    return SizedBox.square(
      dimension: size,
      child: CustomPaint(
        painter: _BooksPainter(
          color: theme.color ?? Colors.black,
          filled: filled,
        ),
      ),
    );
  }
}

class _BooksPainter extends CustomPainter {
  const _BooksPainter({required this.color, required this.filled});

  final Color color;
  final bool filled;

  @override
  void paint(Canvas canvas, Size size) {
    // 24'lük ızgarada çizilir.
    final s = size.width / 24;
    canvas.scale(s);
    final stroke = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.8
      ..strokeJoin = StrokeJoin.round;
    final fill = Paint()..color = color;
    final cut = Paint()
      ..color = color
      ..blendMode = BlendMode.clear;
    canvas.saveLayer(Offset.zero & const Size(24, 24), Paint());
    void book(Rect r, {double angle = 0}) {
      canvas.save();
      // Yaslanan kitap sol alt köşesi üstünde döner.
      canvas.translate(r.left, r.bottom);
      canvas.rotate(angle);
      final local = Rect.fromLTWH(0, -r.height, r.width, r.height);
      final rr = RRect.fromRectAndRadius(local, const Radius.circular(1.2));
      if (filled) {
        canvas.drawRRect(rr, fill);
        // Sırttaki şerit.
        canvas.drawRect(
          Rect.fromLTWH(1.2, -r.height * 0.78, r.width - 2.4, 1.4),
          cut,
        );
      } else {
        canvas.drawRRect(rr.deflate(0.9), stroke);
        canvas.drawLine(
          Offset(1.6, -r.height * 0.72),
          Offset(r.width - 1.6, -r.height * 0.72),
          stroke..strokeWidth = 1.3,
        );
        stroke.strokeWidth = 1.8;
      }
      canvas.restore();
    }

    book(const Rect.fromLTWH(3, 4, 4.6, 16));
    book(const Rect.fromLTWH(8.6, 6.5, 4.2, 13.5));
    // Sonuncusu sağa boşluğa doğru değil, komşusuna yaslanır.
    book(const Rect.fromLTWH(17.4, 5.5, 4.4, 14.6), angle: -math.pi / 9);
    canvas.restore();
    // Raf.
    canvas.drawLine(
      const Offset(1.5, 21),
      const Offset(22.5, 21),
      Paint()
        ..color = color
        ..strokeWidth = 1.8
        ..strokeCap = StrokeCap.round,
    );
  }

  @override
  bool shouldRepaint(_BooksPainter old) =>
      old.color != color || old.filled != filled;
}
