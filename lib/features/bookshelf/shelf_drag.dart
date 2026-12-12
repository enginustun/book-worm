import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

/// Ekranda [v]'yi saat yönünde [angle] kadar döndürür.
Offset rotated(Offset v, double angle) {
  final c = math.cos(angle), s = math.sin(angle);
  return Offset(v.dx * c - v.dy * s, v.dx * s + v.dy * c);
}

/// Elde tutulan kitap: parmak kitabın neresinden tuttuysa orada kalır; kitap
/// yatarken ve dikilirken de o noktanın çevresinde döner.
class DragGrip {
  /// [point]: tutulan nokta, dik duran kitabın ortasına göre. [angle]:
  /// tutulduğu andaki ekran açısı. [fingerUp]: parmağın raf tabanından
  /// yüksekliği.
  factory DragGrip({
    required Offset point,
    required Size size,
    required double angle,
    required double fingerUp,
  }) {
    final flat = angle.abs() > 1.5;
    var standing = point;
    if (!flat) {
      // Eğik kitap elde dikilirken ayağı tabanın altına inmesin: gerektiği
      // kadar yukarı kayar. Dik kitapta kayma olmaz.
      final lack = size.height / 2 - (fingerUp + point.dy);
      if (angle.abs() > 0.1 && lack > 0) {
        standing = Offset(
          point.dx,
          (point.dy + lack).clamp(-size.height / 2, size.height / 2),
        );
      }
    }
    return DragGrip._(
      point,
      standing,
      size,
      angle,
      flat ? angle : -math.pi / 2,
    );
  }

  const DragGrip._(
    this.point,
    this.standingPoint,
    this.size,
    this.startAngle,
    this.lyingAngle,
  );

  final Offset point;
  final Offset standingPoint;
  final Size size;
  final double startAngle;
  final double lyingAngle;

  bool get startsLying => startAngle.abs() > 1.5;

  /// Parmak [finger]'dayken dik ve yatık kitabın ortası.
  Offset standingCenter(Offset finger) => finger - standingPoint;
  Offset lyingCenter(Offset finger) => finger - rotated(point, lyingAngle);
}

/// Parmağın altında çizilen kitap: raftaki duruşundan başlar, bırakılınca
/// yatacaksa yatar, dikilecekse dikilir.
class DraggedBook extends StatefulWidget {
  const DraggedBook({
    super.key,
    required this.grip,
    required this.lying,
    required this.tilt,
    required this.child,
  });

  final DragGrip grip;
  final ValueNotifier<bool> lying;

  /// Dik taşınırken hafif eğim.
  final double tilt;
  final Widget child;

  @override
  State<DraggedBook> createState() => DraggedBookState();
}

class DraggedBookState extends State<DraggedBook>
    with SingleTickerProviderStateMixin {
  late final _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 180),
  );
  late double _fromAngle = widget.grip.startAngle;
  late Offset _fromPoint = widget.grip.point;

  double get _toAngle =>
      widget.lying.value ? widget.grip.lyingAngle : widget.tilt;
  Offset get _toPoint =>
      widget.lying.value ? widget.grip.point : widget.grip.standingPoint;

  double get _t => Curves.easeOut.transform(_controller.value);
  double _angle = 0;
  Offset _point = Offset.zero;

  @override
  void initState() {
    super.initState();
    _angle = _fromAngle;
    _point = _fromPoint;
    widget.lying.addListener(_turn);
    _controller.forward();
  }

  void _turn() {
    _fromAngle = _angle;
    _fromPoint = _point;
    _controller.forward(from: 0);
  }

  @override
  void dispose() {
    widget.lying.removeListener(_turn);
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _controller,
    child: widget.child,
    builder: (context, child) {
      _angle = _fromAngle + (_toAngle - _fromAngle) * _t;
      _point = Offset.lerp(_fromPoint, _toPoint, _t)!;
      final size = widget.grip.size;
      // Sol üst köşe parmaktadır: ortası, tutulan nokta parmağa gelecek
      // kadar kaydırılır.
      return Transform.translate(
        offset: -size.center(Offset.zero) - rotated(_point, _angle),
        child: Transform.rotate(angle: _angle, child: child),
      );
    },
  );
}
