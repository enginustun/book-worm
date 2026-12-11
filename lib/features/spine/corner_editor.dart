import 'dart:io';
import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';

/// Fotoğraf üstünde dört köşeyi (sol üst, sağ üst, sağ alt, sol alt; 0-1
/// arası) parmakla ayarlatır. Köşe sürüklenirken büyüteç gösterilir.
class CornerEditor extends StatefulWidget {
  const CornerEditor({
    super.key,
    required this.imagePath,
    required this.corners,
    required this.onChanged,
    this.imageSize,
  });

  /// Görüntünün (yönü uygulanmış) boyutu; verilmezse dosyadan okunur.
  final Size? imageSize;

  final String imagePath;
  final List<Offset> corners;
  final ValueChanged<List<Offset>> onChanged;

  @override
  State<CornerEditor> createState() => _CornerEditorState();
}

class _CornerEditorState extends State<CornerEditor> {
  late Size? _imageSize = widget.imageSize;
  int? _dragging;
  Offset? _touch;

  @override
  void initState() {
    super.initState();
    if (_imageSize == null) _loadSize();
  }

  Future<void> _loadSize() async {
    final bytes = await File(widget.imagePath).readAsBytes();
    final buffer = await ui.ImmutableBuffer.fromUint8List(bytes);
    final descriptor = await ui.ImageDescriptor.encoded(buffer);
    // EXIF yönü 90° ise en ve boy yer değiştirir; Image.file da yönü
    // uyguladığı için görüntülenen boyutu kodu çözerek alırız.
    final codec = await descriptor.instantiateCodec(targetWidth: 64);
    final frame = await codec.getNextFrame();
    final img = frame.image;
    if (mounted) {
      setState(
        () => _imageSize = Size(img.width.toDouble(), img.height.toDouble()),
      );
    }
    img.dispose();
    codec.dispose();
    descriptor.dispose();
    buffer.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final size = _imageSize;
    if (size == null) {
      return const Center(child: CircularProgressIndicator());
    }
    return LayoutBuilder(
      builder: (context, box) {
        final fitted = applyBoxFit(BoxFit.contain, size, box.biggest);
        final rect = Alignment.center.inscribe(
          fitted.destination,
          Offset.zero & box.biggest,
        );
        Offset toView(Offset c) =>
            rect.topLeft + Offset(c.dx * rect.width, c.dy * rect.height);
        Offset toImage(Offset v) => Offset(
          ((v.dx - rect.left) / rect.width).clamp(0.0, 1.0),
          ((v.dy - rect.top) / rect.height).clamp(0.0, 1.0),
        );
        final points = widget.corners.map(toView).toList();
        return GestureDetector(
          onPanStart: (d) {
            var best = -1;
            var bestDist = 48.0;
            for (var i = 0; i < points.length; i++) {
              final dist = (points[i] - d.localPosition).distance;
              if (dist < bestDist) {
                best = i;
                bestDist = dist;
              }
            }
            if (best >= 0) {
              setState(() {
                _dragging = best;
                _touch = d.localPosition;
              });
            }
          },
          onPanUpdate: (d) {
            final i = _dragging;
            if (i == null) return;
            final next = [...widget.corners];
            next[i] = toImage(toView(next[i]) + d.delta);
            setState(() => _touch = toView(next[i]));
            widget.onChanged(next);
          },
          onPanEnd: (_) => setState(() {
            _dragging = null;
            _touch = null;
          }),
          child: Stack(
            children: [
              Positioned.fromRect(
                rect: rect,
                child: Image.file(File(widget.imagePath), fit: BoxFit.fill),
              ),
              Positioned.fill(
                child: CustomPaint(painter: _QuadPainter(points, _dragging)),
              ),
              if (_touch != null)
                Positioned(
                  left: (_touch!.dx - 50).clamp(0, box.maxWidth - 100),
                  top: _touch!.dy - 140 < 0
                      ? _touch!.dy + 40
                      : _touch!.dy - 140,
                  child: RawMagnifier(
                    size: const Size(100, 100),
                    magnificationScale: 2,
                    focalPointOffset: Offset(
                      _touch!.dx -
                          ((_touch!.dx - 50).clamp(0, box.maxWidth - 100) + 50),
                      _touch!.dy -
                          ((_touch!.dy - 140 < 0
                                  ? _touch!.dy + 40
                                  : _touch!.dy - 140) +
                              50),
                    ),
                    decoration: const MagnifierDecoration(
                      shape: CircleBorder(
                        side: BorderSide(color: Colors.white, width: 2),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}

class _QuadPainter extends CustomPainter {
  _QuadPainter(this.points, this.active);

  final List<Offset> points;
  final int? active;

  @override
  void paint(Canvas canvas, Size size) {
    final path = Path()..addPolygon(points, true);
    // Seçim dışı karartılır.
    canvas.drawPath(
      Path.combine(
        PathOperation.difference,
        Path()..addRect(Offset.zero & size),
        path,
      ),
      Paint()..color = Colors.black54,
    );
    canvas.drawPath(
      path,
      Paint()
        ..color = Colors.lightBlueAccent
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2,
    );
    // Tutamaç: içi yarı saydam halka, ortada köşenin tam yerini gösteren +.
    for (var i = 0; i < points.length; i++) {
      final p = points[i];
      final r = i == active ? 16.0 : 13.0;
      canvas.drawCircle(
        p,
        r,
        Paint()..color = Colors.lightBlueAccent.withAlpha(40),
      );
      canvas.drawCircle(
        p,
        r,
        Paint()
          ..color = Colors.white
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3.5,
      );
      canvas.drawCircle(
        p,
        r,
        Paint()
          ..color = Colors.lightBlueAccent
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2,
      );
      final arm = r - 4;
      // Önce koyu kenar, üstüne beyaz çizgi: her zeminde seçilsin.
      for (final (color, width) in [
        (Colors.black54, 3.0),
        (Colors.white, 1.2),
      ]) {
        final paint = Paint()
          ..color = color
          ..strokeWidth = width
          ..strokeCap = StrokeCap.round;
        canvas.drawLine(p - Offset(arm, 0), p + Offset(arm, 0), paint);
        canvas.drawLine(p - Offset(0, arm), p + Offset(0, arm), paint);
      }
    }
  }

  @override
  bool shouldRepaint(_QuadPainter old) =>
      old.points != points || old.active != active;
}
