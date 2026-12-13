import 'dart:async';
import 'dart:io';

import 'package:camera/camera.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/ocr/vision_ocr.dart';
import '../../core/settings/app_settings.dart';
import '../../l10n/app_localizations.dart';
import '../../core/files/system_files.dart';
import 'stand_detector.dart';

/// Canlı kamera; sayfa ya da kapak kenarlarını bulup yeşil çerçeveyle
/// gösterir. Kenarlar bir süre sabit kalınca kendiliğinden çeker (tuş da
/// var). Çekilen fotoğraf perspektifi düzeltilmiş olarak döner; kenar
/// bulunamazsa orijinal fotoğraf döner.
///
/// [splitSpread] açıkken açık kitabın iki sayfası tek çekimde alınır ve
/// ikiye bölünür. Canlı kenar bulma tek sayfayı bulabildiği için bu modda
/// kapalıdır, ekranda bir hizalama kılavuzu görünür.
class PageCamera extends StatefulWidget {
  const PageCamera({
    super.key,
    required this.onCaptured,
    this.autoCapture = true,
    this.splitSpread = false,
    this.hint,
    this.steadiness = ScanSteadiness.normal,
    this.correct = true,
    this.stand = false,
  });

  /// Stand modu: telefon kitabın üstüne sabitlenmiştir. Çekim kararını
  /// [StandDetector] verir (sayfa çevrildi, oturdu, el yok, yeni sayfa);
  /// bulanık çekim kendiliğinden yinelenir, ekran açık kalır, geri bildirim
  /// sesle verilir. Kapalıyken eski akış aynen çalışır.
  final bool stand;

  /// Kapalıyken sayfa kenarı aranmaz, ham fotoğraf döner (kitap sırtı
  /// gibi köşeleri sonra elle düzeltilecek çekimler için).
  final bool correct;

  /// Düzleştirilmiş görüntü yolları: tek sayfada bir, açık kitapta iki.
  final ValueChanged<List<String>> onCaptured;
  final bool autoCapture;
  final bool splitSpread;
  final String? hint;
  final ScanSteadiness steadiness;

  @override
  State<PageCamera> createState() => _PageCameraState();
}

class _PageCameraState extends State<PageCamera> with WidgetsBindingObserver {
  /// Kenar arama sıklığı.
  static const _detectGap = Duration(milliseconds: 300);

  /// Köşeler bu kadar art arda (normalde yaklaşık 0,9 sn) yerinde kalınca
  /// çekilir (Ayarlar > Çekim hassasiyeti).
  int get _stableFramesNeeded => widget.steadiness.stableFrames;

  /// Köşelerin "yerinde" sayılması için en çok kayma (görüntünün oranı).
  static const _maxDrift = 0.02;

  /// Küçük gri önizlemede iki kare arasındaki ortalama fark (0-255).
  /// Bunun altı "sabit", [_changeDiff] üstü "sayfa çevriliyor" sayılır.
  double get _stillDiff => widget.steadiness.stillDiff;
  static const _changeDiff = 20.0;

  /// Çekimden sonra aynı sayfayı yeniden çekmemek için otomatik çekim,
  /// görüntü belirgin biçimde değişene (sayfa çevrilene) kadar bekler.
  bool _armed = true;
  List<double>? _signature;

  CameraController? _controller;
  String? _error;
  bool _busy = false;
  bool _capturing = false;
  DateTime _lastDetect = DateTime.fromMillisecondsSinceEpoch(0);
  List<Offset>? _corners;
  int _stableFrames = 0;

  /// Stand modunda çekim kararı ve bu oturumda kabul edilen çekimlerin
  /// keskinliği (bulanık çekimi ayırt etmek için).
  late final StandDetector _stand = StandDetector(
    stillDiff: widget.steadiness.stillDiff,
    stableFrames: widget.steadiness.stableFrames,
    changeDiff: _changeDiff,
  );
  final _sharpness = <double>[];
  int _retakes = 0;

  /// Aynı sayfa bu kadar kez bulanık çıkarsa yine de kaydedilir.
  static const _maxRetakes = 2;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    // Ekran dik kalır; telefon yan tutulsa da önizleme dönmez. Çekilen
    // sayfa yazının yönüne göre dikleştirilir (bkz. correctFile).
    SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
    if (widget.stand) unawaited(_keepAwake(true));
    _init();
  }

  bool _landscape = false;

  /// Telefon yan tutulunca çift sayfa kılavuzu da yan döner.
  void _onControllerChanged() {
    final o = _controller?.value.deviceOrientation;
    final landscape =
        o == DeviceOrientation.landscapeLeft ||
        o == DeviceOrientation.landscapeRight;
    if (landscape != _landscape && mounted) {
      setState(() => _landscape = landscape);
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    SystemChrome.setPreferredOrientations(const []);
    if (widget.stand) unawaited(_keepAwake(false));
    _controller?.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final controller = _controller;
    if (controller == null) return;
    if (state == AppLifecycleState.inactive) {
      _controller = null;
      controller.dispose();
    } else if (state == AppLifecycleState.resumed) {
      _init();
    }
  }

  Future<void> _init() async {
    try {
      final cameras = await availableCameras();
      final back = cameras.firstWhere(
        (c) => c.lensDirection == CameraLensDirection.back,
        orElse: () => cameras.first,
      );
      final controller = CameraController(
        back,
        // Önizleme ve kare akışı için 1080p yeterli; fotoğraf bundan
        // bağımsız olarak tam boy çekilir (ios/Runner/FullSizePhoto.swift).
        ResolutionPreset.veryHigh,
        enableAudio: false,
        imageFormatGroup: ImageFormatGroup.bgra8888,
      );
      await controller.initialize();
      // Önizleme, kare akışı ve fotoğraf hep dik sensör yönünde kalsın.
      await controller.lockCaptureOrientation(DeviceOrientation.portraitUp);
      controller.addListener(_onControllerChanged);
      await controller.startImageStream(_onFrame);
      if (!mounted) {
        await controller.dispose();
        return;
      }
      setState(() {
        _controller = controller;
        _error = null;
      });
    } catch (e) {
      if (mounted) setState(() => _error = '$e');
    }
  }

  static Future<void> _keepAwake(bool on) async {
    try {
      await StandVision.keepAwake(on);
    } catch (e) {
      debugPrint('Ekran açık tutulamadı: $e');
    }
  }

  Future<void> _onFrame(CameraImage image) async {
    if (_busy || _capturing) return;
    final now = DateTime.now();
    if (now.difference(_lastDetect) < _detectGap) return;
    _busy = true;
    _lastDetect = now;
    try {
      final plane = image.planes.first;
      final signature = _frameSignature(
        plane.bytes,
        image.width,
        image.height,
        plane.bytesPerRow,
      );
      if (widget.stand) {
        await _onStandFrame(image, signature);
        return;
      }
      final diff = _signature == null
          ? double.infinity
          : _signatureDiff(signature, _signature!);
      _signature = signature;
      // Çift sayfada kenar bulma tek sayfayı bulabildiği için kullanılmaz;
      // yalnızca görüntünün sabit kalmasına bakılır.
      final corners = widget.splitSpread || !widget.correct
          ? null
          : await DocumentDetector.detectInFrame(
              bytes: plane.bytes,
              width: image.width,
              height: image.height,
              bytesPerRow: plane.bytesPerRow,
            );
      if (!mounted) return;
      if (diff > _changeDiff ||
          (!widget.splitSpread && corners == null && _corners == null)) {
        _armed = true;
      }
      final still = diff < _stillDiff;
      final stable = widget.splitSpread
          ? still
          : corners != null &&
                _corners != null &&
                still &&
                _maxCornerDrift(corners, _corners!) < _maxDrift;
      setState(() {
        _stableFrames = stable ? _stableFrames + 1 : 0;
        _corners = corners;
      });
      final needed = widget.splitSpread
          ? _stableFramesNeeded + 1
          : _stableFramesNeeded;
      if (widget.autoCapture && _armed && _stableFrames >= needed) {
        _armed = false;
        unawaited(_capture());
      }
    } catch (e) {
      debugPrint('Kenar bulma hatası: $e');
    } finally {
      _busy = false;
    }
  }

  /// Stand modunda bir kare: el aranır, [StandDetector] karar verir.
  Future<void> _onStandFrame(CameraImage image, List<double> coarse) async {
    final plane = image.planes.first;
    final fine = fineSignature(
      plane.bytes,
      image.width,
      image.height,
      plane.bytesPerRow,
    );
    var hands = const <Rect>[];
    try {
      hands = await StandVision.handsInFrame(
        bytes: plane.bytes,
        width: image.width,
        height: image.height,
        bytesPerRow: plane.bytesPerRow,
      );
    } catch (e) {
      debugPrint('El arama hatası: $e');
    }
    if (!mounted || _capturing) return;
    var shoot = _stand.update(
      StandFrame(coarse: coarse, fine: fine, hands: hands),
    );
    // Kitap yerleştirilirken halıya ya da masaya bakılıp çekilmesin: çekim
    // kararından sonra karede yazı aranır (her karede değil, pahalı).
    if (shoot) {
      var lines = 99;
      try {
        lines = await StandVision.textLinesInFrame(
          bytes: plane.bytes,
          width: image.width,
          height: image.height,
          bytesPerRow: plane.bytesPerRow,
        );
      } catch (e) {
        debugPrint('Sayfa denetimi hatası: $e');
      }
      if (!mounted) return;
      if (!StandDetector.looksLikePage(lines)) {
        _stand.noPage();
        shoot = false;
      }
    }
    setState(() {});
    if (shoot) unawaited(_capture());
  }

  /// Karenin 24x32 bloklu gri özeti; her blok 4x4 noktanın ortalaması.
  static List<double> _frameSignature(
    Uint8List bytes,
    int width,
    int height,
    int bytesPerRow,
  ) {
    const gx = 24, gy = 32, samples = 4;
    final out = List<double>.filled(gx * gy, 0);
    final bw = width / gx, bh = height / gy;
    for (var by = 0; by < gy; by++) {
      for (var bx = 0; bx < gx; bx++) {
        var sum = 0;
        for (var sy = 0; sy < samples; sy++) {
          final y = (by * bh + (sy + 0.5) * bh / samples).toInt();
          final row = y * bytesPerRow;
          for (var sx = 0; sx < samples; sx++) {
            final x = (bx * bw + (sx + 0.5) * bw / samples).toInt();
            final i = row + x * 4; // BGRA
            sum += bytes[i] + bytes[i + 1] + bytes[i + 2];
          }
        }
        out[by * gx + bx] = sum / (3 * samples * samples);
      }
    }
    return out;
  }

  static double _signatureDiff(List<double> a, List<double> b) {
    var sum = 0.0;
    for (var i = 0; i < a.length; i++) {
      sum += (a[i] - b[i]).abs();
    }
    return sum / a.length;
  }

  static double _maxCornerDrift(List<Offset> a, List<Offset> b) {
    var max = 0.0;
    for (var i = 0; i < a.length && i < b.length; i++) {
      final d = (a[i] - b[i]).distance;
      if (d > max) max = d;
    }
    return max;
  }

  Future<void> _capture() async {
    final controller = _controller;
    if (controller == null || _capturing) return;
    // Standda titreşim telefonu sarsıp çekimi bulandırabilir.
    if (!widget.stand) HapticFeedback.mediumImpact();
    await _process(
      () async => (await controller.takePicture()).path,
      temporary: true,
    );
  }

  /// Galeriden seçilen fotoğraf da çekilmiş gibi işlenir.
  Future<void> _pickFromGallery() async {
    if (_capturing) return;
    await _process(SystemFiles.pickImage);
  }

  /// [temporary] açıkken ham fotoğraf, düzeltilmiş kopyası yazılınca silinir
  /// (yoksa her çekimde geçici klasörde birkaç MB birikir).
  Future<void> _process(
    Future<String?> Function() source, {
    bool temporary = false,
  }) async {
    setState(() => _capturing = true);
    try {
      final path = await source();
      if (path == null) {
        if (widget.stand) _stand.retake();
        return;
      }
      if (widget.stand && !await _standSharpEnough(path)) return;
      var paths = [path];
      if (widget.correct) {
        try {
          final corrected = await DocumentDetector.correctFile(
            path,
            splitSpread: widget.splitSpread,
          );
          if (corrected.paths.isNotEmpty) {
            paths = corrected.paths;
            if (temporary) unawaited(_deleteRaw(path));
          }
        } catch (e) {
          debugPrint('Düzeltme hatası: $e');
        }
      }
      if (mounted) widget.onCaptured(paths);
      if (widget.stand) {
        _stand.captured();
        unawaited(StandVision.feedback().catchError((_) {}));
      }
    } catch (e) {
      if (widget.stand) _stand.retake();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(AppLocalizations.of(context).captureFailed('$e')),
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _capturing = false;
          _stableFrames = 0;
        });
      }
    }
  }

  static Future<void> _deleteRaw(String path) async {
    try {
      await File(path).delete();
    } on FileSystemException catch (e) {
      debugPrint('Ham fotoğraf silinemedi: $e');
    }
  }

  /// Stand modunda çekilen fotoğraf bulanıksa siler, yeniden çekim ister ve
  /// false döner. Ölçülemezse kabul eder.
  Future<bool> _standSharpEnough(String path) async {
    double value;
    try {
      value = await StandVision.sharpness(path);
    } catch (e) {
      debugPrint('Keskinlik ölçülemedi: $e');
      return true;
    }
    if (_retakes < _maxRetakes && StandDetector.isBlurry(value, _sharpness)) {
      _retakes++;
      _stand.retake();
      unawaited(StandVision.feedback(problem: true).catchError((_) {}));
      try {
        await File(path).delete();
      } catch (_) {}
      return false;
    }
    _retakes = 0;
    _sharpness.add(value);
    return true;
  }

  String _standHint(AppLocalizations l10n) => switch (_stand.phase) {
    StandPhase.waiting =>
      _sharpness.isEmpty ? l10n.standHintStart : l10n.standHintTurn,
    StandPhase.moving => l10n.standHintMoving,
    StandPhase.settling => l10n.standHintSettling,
    StandPhase.handInFrame => l10n.standHintHand,
    StandPhase.steady => l10n.standHintSteady,
    StandPhase.samePage => l10n.standHintSame,
    StandPhase.noPage => l10n.standHintNoPage,
    StandPhase.capturing => l10n.standHintCapturing,
  };

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final controller = _controller;
    if (_error != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text(l10n.cameraError(_error!), textAlign: TextAlign.center),
        ),
      );
    }
    if (controller == null) {
      return const ColoredBox(
        color: Colors.black,
        child: Center(child: CircularProgressIndicator()),
      );
    }
    return ColoredBox(
      color: Colors.black,
      child: Column(
        children: [
          Expanded(
            child: ClipRect(
              child: FittedBox(
                fit: BoxFit.cover,
                child: SizedBox(
                  width: controller.value.previewSize?.height ?? 1,
                  height: controller.value.previewSize?.width ?? 1,
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      CameraPreview(controller),
                      if (widget.splitSpread)
                        IgnorePointer(
                          child: CustomPaint(
                            painter: _SpreadGuidePainter(sideways: _landscape),
                          ),
                        ),
                      if (_corners != null)
                        IgnorePointer(
                          child: CustomPaint(painter: _QuadPainter(_corners!)),
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
            child: Column(
              children: [
                if (widget.stand)
                  _StandStatus(
                    text: _capturing
                        ? l10n.standHintCapturing
                        : _standHint(l10n),
                    phase: _capturing ? StandPhase.capturing : _stand.phase,
                    progress: _stand.progress,
                    debug: kDebugMode
                        ? 'Δ ${_stand.lastMotion.toStringAsFixed(1)}'
                              ' · aynı ${_stand.lastSameness?.toStringAsFixed(2) ?? '-'}'
                              ' · keskin ${_sharpness.isEmpty ? '-' : _sharpness.last.toStringAsFixed(0)}'
                        : null,
                  )
                else
                  Text(
                    widget.autoCapture && !_armed && !_capturing
                        ? l10n.turnPageHint
                        : widget.splitSpread
                        ? l10n.spreadHint
                        : _corners == null
                        ? (widget.hint ?? l10n.pointAtPage)
                        : (widget.autoCapture
                              ? l10n.holdStill
                              : l10n.pageDetected),
                    style: const TextStyle(color: Colors.white),
                    textAlign: TextAlign.center,
                  ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: Align(
                        alignment: Alignment.centerLeft,
                        child: IconButton(
                          key: const ValueKey('pick_from_gallery'),
                          tooltip: l10n.pickFromGallery,
                          color: Colors.white,
                          iconSize: 30,
                          onPressed: _capturing ? null : _pickFromGallery,
                          icon: const Icon(Icons.photo_library_outlined),
                        ),
                      ),
                    ),
                    _ShutterButton(busy: _capturing, onPressed: _capture),
                    const Expanded(child: SizedBox()),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ShutterButton extends StatelessWidget {
  const _ShutterButton({required this.busy, required this.onPressed});

  final bool busy;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: AppLocalizations.of(context).takePhoto,
      child: GestureDetector(
        onTap: busy ? null : onPressed,
        child: Container(
          width: 72,
          height: 72,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(color: Colors.white, width: 4),
          ),
          padding: const EdgeInsets.all(4),
          child: DecoratedBox(
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: busy ? Colors.white38 : Colors.white,
            ),
            child: busy
                ? const Padding(
                    padding: EdgeInsets.all(18),
                    child: CircularProgressIndicator(strokeWidth: 3),
                  )
                : null,
          ),
        ),
      ),
    );
  }
}

/// Açık kitap modunda hizalama kılavuzu: iki sayfalık çerçeve ve ortada
/// cilt çizgisi.
/// Telefon yan tutulduğunda ([sideways]) kitap ekranda dik görünür; çerçeve
/// uzun olur ve cilt çizgisi yatay çizilir.
class _SpreadGuidePainter extends CustomPainter {
  const _SpreadGuidePainter({required this.sideways});

  final bool sideways;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = sideways
        ? Rect.fromCenter(
            center: size.center(Offset.zero),
            width: size.width * 0.9,
            height: (size.width * 0.9 / 0.72).clamp(0, size.height * 0.92),
          )
        : Rect.fromCenter(
            center: size.center(Offset.zero),
            width: size.width * 0.94,
            height: size.width * 0.94 * 0.72,
          );
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3
      ..color = Colors.white70;
    canvas.drawRRect(
      RRect.fromRectAndRadius(rect, const Radius.circular(12)),
      paint,
    );
    paint.strokeWidth = 2;
    if (sideways) {
      for (var x = rect.left; x < rect.right; x += 16) {
        canvas.drawLine(
          Offset(x, rect.center.dy),
          Offset((x + 8).clamp(rect.left, rect.right), rect.center.dy),
          paint,
        );
      }
    } else {
      for (var y = rect.top; y < rect.bottom; y += 16) {
        canvas.drawLine(
          Offset(rect.center.dx, y),
          Offset(rect.center.dx, (y + 8).clamp(rect.top, rect.bottom)),
          paint,
        );
      }
    }
  }

  @override
  bool shouldRepaint(_SpreadGuidePainter old) => old.sideways != sideways;
}

class _QuadPainter extends CustomPainter {
  _QuadPainter(this.corners);

  final List<Offset> corners;

  @override
  void paint(Canvas canvas, Size size) {
    if (corners.length != 4) return;
    final path = Path()
      ..addPolygon([
        for (final c in corners) Offset(c.dx * size.width, c.dy * size.height),
      ], true);
    canvas.drawPath(path, Paint()..color = const Color(0x335DCAA5));
    canvas.drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 5
        ..strokeJoin = StrokeJoin.round
        ..color = const Color(0xFF5DCAA5),
    );
  }

  @override
  bool shouldRepaint(_QuadPainter old) => old.corners != corners;
}

/// Tek bir fotoğraf çekip yolunu geri döndüren tam ekran sayfa
/// (ör. sonradan arka kapak eklemek için).
class CaptureImageScreen extends StatelessWidget {
  const CaptureImageScreen({super.key, required this.title});

  final String title;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        title: Text(title),
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
      ),
      body: PageCamera(
        onCaptured: (paths) => Navigator.pop(context, paths.first),
      ),
    );
  }
}

/// Stand modunda uzaktan okunacak büyük durum satırı: renkli nokta (ya da
/// sabitlik halkası) ve kısa yönerge.
class _StandStatus extends StatelessWidget {
  const _StandStatus({
    required this.text,
    required this.phase,
    required this.progress,
    this.debug,
  });

  final String text;
  final StandPhase phase;
  final double progress;
  final String? debug;

  @override
  Widget build(BuildContext context) {
    final color = switch (phase) {
      StandPhase.handInFrame ||
      StandPhase.samePage ||
      StandPhase.noPage => Colors.orangeAccent,
      StandPhase.steady || StandPhase.capturing => const Color(0xFF5DCAA5),
      _ => Colors.white70,
    };
    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            SizedBox(
              width: 28,
              height: 28,
              child: phase == StandPhase.steady
                  ? CircularProgressIndicator(
                      value: progress,
                      strokeWidth: 4,
                      color: color,
                      backgroundColor: Colors.white24,
                    )
                  : DecoratedBox(
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: color,
                      ),
                    ),
            ),
            const SizedBox(width: 12),
            Flexible(
              child: Text(
                text,
                key: const ValueKey('stand_status'),
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 22,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
        if (debug != null)
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Text(
              debug!,
              style: const TextStyle(color: Colors.white38, fontSize: 11),
            ),
          ),
      ],
    );
  }
}
