import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/scheduler.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/db/database.dart';
import '../../core/providers.dart';
import '../../l10n/app_localizations.dart';
import '../../widgets/book_cover.dart';
import '../../widgets/book_spine.dart';
import 'book_box.dart';

/// Görüntünün en/boy oranı (EXIF yönü uygulanmış); okunamazsa null.
final imageAspectProvider = FutureProvider.family<double?, String?>((
  ref,
  path,
) async {
  if (path == null) return null;
  final file = File(ref.read(appFilesProvider).resolve(path));
  if (!await file.exists()) return null;
  final codec = await ui.instantiateImageCodec(
    await file.readAsBytes(),
    targetWidth: 64,
  );
  final image = (await codec.getNextFrame()).image;
  final aspect = image.width / image.height;
  image.dispose();
  codec.dispose();
  return aspect;
});

/// Kitabın oranları: en/boy ön kapaktan, kalınlık/boy sırt fotoğrafından
/// (yoksa sayfa sayısından tahmin).
BookSize bookSizeOf(WidgetRef ref, Book book, {required double height}) {
  final cover = ref.watch(imageAspectProvider(book.coverPath)).value;
  final spine = ref.watch(imageAspectProvider(book.spinePath)).value;
  return BookSize.fromRatios(
    height: height,
    widthRatio: (cover ?? 2 / 3).clamp(0.45, 1.0),
    thicknessRatio: (spine ?? spineWidthRatio(book.totalPages)).clamp(
      0.03,
      0.35,
    ),
  );
}

/// Kitabın 3B görüntüsü: ön ve arka kapak, sırt ve sayfa kenarları.
class Book3D extends ConsumerWidget {
  const Book3D({
    super.key,
    required this.book,
    required this.height,
    required this.yaw,
    required this.pitch,
  });

  final Book book;
  final double height;
  final double yaw;
  final double pitch;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final size = bookSizeOf(ref, book, height: height);
    final color =
        ref.watch(coverColorProvider(book.coverPath)).value ??
        fallbackBookColor(book.id);
    final board = Color.lerp(color, Colors.black, 0.3)!;
    return BookBox(
      size: size,
      yaw: yaw,
      pitch: pitch,
      faceBuilder: (context, face) => switch (face) {
        BookFace.front => BookCover(
          path: book.coverPath,
          title: book.title,
          borderRadius: 0,
        ),
        BookFace.back =>
          book.backCoverPath == null
              ? ColoredBox(color: color)
              : BookCover(
                  path: book.backCoverPath,
                  title: book.title,
                  borderRadius: 0,
                ),
        BookFace.spine => BookSpine(book: book),
        BookFace.foreEdge => PageEdges(vertical: true, board: board),
        BookFace.top ||
        BookFace.bottom => PageEdges(vertical: false, board: board),
      },
    );
  }
}

/// Parmakla döndürülen kitap: sürükleyince döner, bırakınca yavaşlayarak
/// durur. [target] değişince o yüze döner.
class SpinningBook extends StatefulWidget {
  const SpinningBook({
    super.key,
    required this.book,
    required this.height,
    this.controller,
    this.from,
    this.autoSpin = false,
  });

  /// Kendiliğinden yavaşça döner; tutulunca durur, 2,5 saniye dokunulmazsa
  /// yumuşakça yeniden başlar (kitap detayında).
  final bool autoSpin;

  final Book book;
  final double height;
  final SpinController? controller;

  /// Verilirse kitap bu yüzden başlayıp yavaşça varsayılan açıya döner
  /// (raftan gelirken sırttan).
  final BookFace? from;

  @override
  State<SpinningBook> createState() => _SpinningBookState();
}

/// Kitabı bir yüzüne döndürmek için.
class SpinController extends ChangeNotifier {
  BookFace? _target;
  BookFace? get target => _target;

  void show(BookFace face) {
    _target = face;
    notifyListeners();
  }
}

class _SpinningBookState extends State<SpinningBook>
    with SingleTickerProviderStateMixin {
  /// Önden hafif çapraz başlar: sırt ve ön kapak birlikte görünür.
  static const _restYaw = -0.45;
  static const _restPitch = 0.12;
  double _yaw = _restYaw;
  double _pitch = _restPitch;

  /// Hedefe yaklaşma hızı: saniyede kalan farkın bu kadarı kalır.
  double _snapRate = 0.0005;
  double _yawVel = 0;
  double _pitchVel = 0;
  double? _snapYaw;
  double? _snapPitch;
  late final Ticker _ticker = createTicker(_tick);
  Duration _last = Duration.zero;

  static const _maxPitch = 1.2;

  /// Kendiliğinden dönme hızı (radyan/saniye) ve şu anki payı (0-1, yumuşak
  /// başlangıç için).
  static const _autoSpeed = 0.55;
  static const _autoResume = 2.5;
  double _autoRamp = 0;
  bool _touching = false;

  /// Son dokunuştan beri geçen süre (saniye; kare süreleriyle sayılır).
  double _idle = _autoResume;

  bool get _autoOn =>
      widget.autoSpin &&
      !(MediaQuery.maybeDisableAnimationsOf(context) ?? false);

  @override
  void initState() {
    super.initState();
    widget.controller?.addListener(_onTarget);
    if (widget.from case final face?) {
      final (yaw, pitch) = faceAngles(face);
      _yaw = yaw;
      _pitch = pitch;
      _snapYaw = _restYaw;
      _snapPitch = _restPitch;
      _snapRate = 0.08;
      _start();
    }
    if (widget.autoSpin) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && _autoOn) _start();
      });
    }
  }

  @override
  void dispose() {
    widget.controller?.removeListener(_onTarget);
    _ticker.dispose();
    super.dispose();
  }

  void _onTarget() {
    final face = widget.controller?.target;
    if (face == null) return;
    final (yaw, pitch) = faceAngles(face);
    // En kısa yoldan dönülsün.
    final turns = ((_yaw - yaw) / (2 * math.pi)).round();
    _snapYaw = yaw + turns * 2 * math.pi;
    _snapPitch = pitch;
    _snapRate = 0.0005;
    _yawVel = _pitchVel = 0;
    _start();
  }

  void _start() {
    if (!_ticker.isActive) {
      _last = Duration.zero;
      _ticker.start();
    }
  }

  void _tick(Duration now) {
    final dt = _last == Duration.zero
        ? 1 / 60
        : (now - _last).inMicroseconds / 1e6;
    _last = now;
    setState(() {
      if (_snapYaw != null) {
        // Hedefe yumuşakça yaklaş.
        final k = 1 - math.pow(_snapRate, dt).toDouble();
        _yaw += (_snapYaw! - _yaw) * k;
        _pitch += (_snapPitch! - _pitch) * k;
        if ((_snapYaw! - _yaw).abs() < 0.002 &&
            (_snapPitch! - _pitch).abs() < 0.002) {
          _yaw = _snapYaw!;
          _pitch = _snapPitch!;
          _snapYaw = _snapPitch = null;
          _ticker.stop();
        }
        return;
      }
      _yaw += _yawVel * dt;
      _pitch = (_pitch + _pitchVel * dt).clamp(-_maxPitch, _maxPitch);
      // Savrulma sürtünmeyle söner.
      final decay = math.pow(0.04, dt).toDouble();
      _yawVel *= decay;
      _pitchVel *= decay;
      final settled = _yawVel.abs() < 0.05 && _pitchVel.abs() < 0.05;
      if (_autoOn && !_touching) {
        // Dokunulmayalı yeterince olduysa dönme yumuşakça hızlanır; eğim
        // dinlenme açısına iner.
        _idle += dt;
        final idle = _idle >= _autoResume;
        _autoRamp = (idle && settled) ? math.min(1, _autoRamp + dt / 1.2) : 0;
        _yaw -= _autoSpeed * _autoRamp * dt;
        if (_autoRamp > 0) {
          _pitch += (_restPitch - _pitch) * (1 - math.pow(0.3, dt));
        }
        return;
      }
      if (settled) _ticker.stop();
    });
  }

  @override
  Widget build(BuildContext context) {
    const perPixel = 0.012;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onPanDown: (_) {
        _ticker.stop();
        _snapYaw = _snapPitch = null;
        _touching = true;
        _autoRamp = 0;
      },
      onPanCancel: () {
        _touching = false;
        _idle = 0;
        _start();
      },
      onPanUpdate: (d) => setState(() {
        _yaw -= d.delta.dx * perPixel;
        _pitch = (_pitch + d.delta.dy * perPixel).clamp(-_maxPitch, _maxPitch);
      }),
      onPanEnd: (d) {
        _touching = false;
        _idle = 0;
        _yawVel = -d.velocity.pixelsPerSecond.dx * perPixel;
        _pitchVel = d.velocity.pixelsPerSecond.dy * perPixel;
        _start();
      },
      child: Center(
        child: Book3D(
          key: const ValueKey('book3d'),
          book: widget.book,
          height: widget.height,
          yaw: _yaw,
          pitch: _pitch,
        ),
      ),
    );
  }
}

/// Tam ekran 3B kitap: döndür, ön/arka/sırt düğmeleriyle o yüze geç.
Future<void> showBook3D(BuildContext context, Book book) =>
    Navigator.of(context, rootNavigator: true).push(
      PageRouteBuilder<void>(
        opaque: false,
        barrierColor: Colors.black87,
        transitionDuration: const Duration(milliseconds: 250),
        pageBuilder: (_, _, _) => Book3DScreen(book: book),
        transitionsBuilder: (_, anim, _, child) =>
            FadeTransition(opacity: anim, child: child),
      ),
    );

class Book3DScreen extends StatefulWidget {
  const Book3DScreen({super.key, required this.book});

  final Book book;

  @override
  State<Book3DScreen> createState() => _Book3DScreenState();
}

class _Book3DScreenState extends State<Book3DScreen> {
  final _spin = SpinController();

  @override
  void dispose() {
    _spin.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final height = MediaQuery.sizeOf(context).height * 0.5;
    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        foregroundColor: Colors.white,
        title: Text(widget.book.title),
      ),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: SpinningBook(
                book: widget.book,
                height: height,
                controller: _spin,
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(16),
              child: SegmentedButton<BookFace>(
                emptySelectionAllowed: true,
                selected: const {},
                style: SegmentedButton.styleFrom(foregroundColor: Colors.white),
                onSelectionChanged: (s) {
                  if (s.isNotEmpty) _spin.show(s.first);
                },
                segments: [
                  ButtonSegment(
                    value: BookFace.front,
                    label: Text(l10n.faceFront),
                  ),
                  ButtonSegment(
                    value: BookFace.spine,
                    label: Text(l10n.stepSpine),
                  ),
                  ButtonSegment(
                    value: BookFace.back,
                    label: Text(l10n.faceBack),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
