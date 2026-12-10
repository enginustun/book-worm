import 'dart:async';
import 'dart:io';

import 'package:camera/camera.dart';
import 'package:flutter/services.dart';
import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/ocr/vision_ocr.dart';
import '../../l10n/app_localizations.dart';
import 'stable_text.dart';

/// Aşama 0 teknik denemesi: canlı kameradan saniyede bir kare alır,
/// ML Kit ile metne çevirir, kareler arası oynamayı süzer ve süreleri
/// gösterir. Fotoğraf çekince ML Kit ile Apple Vision'ı karşılaştırır.
class OcrDemoScreen extends StatefulWidget {
  const OcrDemoScreen({super.key});

  @override
  State<OcrDemoScreen> createState() => _OcrDemoScreenState();
}

class _OcrDemoScreenState extends State<OcrDemoScreen>
    with WidgetsBindingObserver {
  /// Analiz edilen kareler arasındaki en kısa süre (~1 kare/sn).
  static const _minFrameGap = Duration(milliseconds: 1000);

  /// kare/sn hesabının penceresi.
  static const _rateWindow = Duration(seconds: 5);

  /// Tarama çerçevesinin önizlemeye oranı (dikey ekranda genişlik, yükseklik).
  /// Çerçevenin dışında kalan yazılar (klavye, masa vb.) atılır.
  static const _frameWidth = 0.84;
  static const _frameHeight = 0.72;

  final _recognizer = TextRecognizer(script: TextRecognitionScript.latin);
  final _stable = StableText();

  /// Deneme için kitap dili: Vision'a hangi dilin öncelikli verileceğini
  /// belirler. İngilizce kitapta Türkçe vermek "ASIMOV"u "ASİMOV" yapıyor.
  String _bookLanguage = 'en';
  Set<String> _visionSupported = const {};

  List<String> get _visionLanguages {
    final wanted = _bookLanguage == 'tr' ? ['tr-TR', 'en-US'] : ['en-US'];
    final ok = wanted.where(_visionSupported.contains).toList();
    return ok.isEmpty ? const ['en-US'] : ok;
  }

  CameraController? _controller;
  String? _error;

  bool _busy = false;
  bool _paused = false;
  DateTime _lastFrameAt = DateTime.fromMillisecondsSinceEpoch(0);

  String _text = '';
  int _lastOcrMs = 0;
  double _avgOcrMs = 0;
  int _framesAnalyzed = 0;
  final _analyzedTimes = <DateTime>[];
  int _lastCaptureMs = 0;

  /// Canlı karede bulunan sayfa köşeleri (0-1, sol üstten) ve süresi.
  List<Offset>? _pageCorners;
  int _detectMs = 0;
  String _frameSize = '';
  bool _capturing = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _initCamera();
    _initVision();
  }

  /// Apple Vision'ın desteklediği dillerden Türkçe ve İngilizce'yi seçer.
  Future<void> _initVision() async {
    try {
      final supported = await VisionOcr.supportedLanguages();
      debugPrint('Vision dilleri: $supported');
      _visionSupported = supported.toSet();
    } catch (e) {
      debugPrint('Vision dilleri alınamadı: $e');
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _controller?.dispose();
    _recognizer.close();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final controller = _controller;
    if (controller == null || !controller.value.isInitialized) return;
    if (state == AppLifecycleState.inactive) {
      controller.dispose();
      _controller = null;
    } else if (state == AppLifecycleState.resumed) {
      _initCamera();
    }
  }

  Future<void> _initCamera() async {
    try {
      final cameras = await availableCameras();
      final back = cameras.firstWhere(
        (c) => c.lensDirection == CameraLensDirection.back,
        orElse: () => cameras.first,
      );
      final controller = CameraController(
        back,
        ResolutionPreset.veryHigh, // 1920x1080: küçük yazılar için
        enableAudio: false,
        imageFormatGroup: ImageFormatGroup.bgra8888,
      );
      await controller.initialize();
      await controller.startImageStream(_onFrame);
      if (!mounted) return;
      setState(() {
        _controller = controller;
        _error = null;
      });
    } on CameraException catch (e) {
      setState(() => _error = '${e.code} ${e.description ?? ''}');
    } catch (e) {
      setState(() => _error = '$e');
    }
  }

  Future<void> _onFrame(CameraImage image) async {
    if (_busy || _paused) return;
    final now = DateTime.now();
    if (now.difference(_lastFrameAt) < _minFrameGap) return;
    _busy = true;
    _lastFrameAt = now;
    try {
      final input = _toInputImage(image);
      if (input == null) return;
      final sw = Stopwatch()..start();
      final result = await _recognizer.processImage(input);
      sw.stop();

      final plane = image.planes.first;
      final detectSw = Stopwatch()..start();
      List<Offset>? corners;
      try {
        corners = await DocumentDetector.detectInFrame(
          bytes: plane.bytes,
          width: image.width,
          height: image.height,
          bytesPerRow: plane.bytesPerRow,
        );
      } catch (e) {
        debugPrint('Sayfa bulma hatası: $e');
      }
      detectSw.stop();
      if (!mounted) return;
      _analyzedTimes
        ..add(DateTime.now())
        ..removeWhere((t) => DateTime.now().difference(t) > _rateWindow);
      setState(() {
        _framesAnalyzed++;
        _pageCorners = corners;
        _detectMs = detectSw.elapsedMilliseconds;
        _frameSize = '${image.width}x${image.height}';
        _lastOcrMs = sw.elapsedMilliseconds;
        _avgOcrMs = _avgOcrMs + (_lastOcrMs - _avgOcrMs) / _framesAnalyzed;
        if (!_paused) {
          final region = _frameRegion(
            Size(image.width.toDouble(), image.height.toDouble()),
          );
          _text = _stable.add(_mlKitLinesIn(result, region));
        }
      });
    } catch (e) {
      debugPrint('OCR hatası: $e');
    } finally {
      _busy = false;
    }
  }

  /// Görüntüdeki merkezi tarama çerçevesi (piksel). Çerçeve merkeze göre
  /// simetrik olduğu için kare yatay gelirse oranlar yer değiştirir.
  Rect _frameRegion(Size size) {
    final landscape = size.width > size.height;
    return Rect.fromCenter(
      center: size.center(Offset.zero),
      width: size.width * (landscape ? _frameHeight : _frameWidth),
      height: size.height * (landscape ? _frameWidth : _frameHeight),
    );
  }

  /// Çerçevenin içinde kalan ML Kit satırları (tek harfli gürültü hariç).
  List<String> _mlKitLinesIn(RecognizedText result, Rect? region) => [
    for (final block in result.blocks)
      for (final line in block.lines)
        if ((region == null || region.contains(line.boundingBox.center)) &&
            line.text.trim().length > 1)
          line.text,
  ];

  InputImage? _toInputImage(CameraImage image) {
    // iOS'ta bgra8888 tek düzlem olarak gelir.
    if (image.planes.isEmpty) return null;
    final plane = image.planes.first;
    return InputImage.fromBytes(
      bytes: plane.bytes,
      metadata: InputImageMetadata(
        size: Size(image.width.toDouble(), image.height.toDouble()),
        rotation: InputImageRotation.rotation0deg, // iOS'ta kullanılmıyor
        format: InputImageFormat.bgra8888,
        bytesPerRow: plane.bytesPerRow,
      ),
    );
  }

  /// Kare akışı açıkken tam çözünürlüklü fotoğraf çeker ve aynı fotoğrafı
  /// ML Kit ile Apple Vision'a okutup sonuçları yan yana gösterir.
  Future<void> _capture() async {
    final controller = _controller;
    if (controller == null || _capturing) return;
    setState(() => _capturing = true);
    HapticFeedback.mediumImpact();
    try {
      final sw = Stopwatch()..start();
      final file = await controller.takePicture();
      final captureMs = sw.elapsedMilliseconds;

      // Önce sayfayı bul ve düzleştir; bulunamazsa orijinal fotoğraf okunur.
      DocumentCorrection? correction;
      try {
        correction = await DocumentDetector.correctFile(file.path);
      } catch (e) {
        debugPrint('Düzeltme hatası: $e');
      }
      final corrected = correction?.path != null;
      final ocrPath = correction?.path ?? file.path;

      final mlSw = Stopwatch()..start();
      final mlResult = await _recognizer.processImage(
        InputImage.fromFilePath(ocrPath),
      );
      mlSw.stop();

      VisionOcrResult? vision;
      String? visionError;
      try {
        vision = await VisionOcr.recognizeFile(
          ocrPath,
          languages: _visionLanguages,
        );
      } catch (e) {
        visionError = '$e';
      }

      // Düzleştirilmiş sayfa zaten kırpılmış: süzgeç yok. Bulunamadıysa
      // tarama çerçevesiyle süzülür (boyut Vision'dan, yönü düzeltilmiş).
      final region = corrected || vision == null
          ? null
          : _frameRegion(vision.imageSize);
      final mlLines = _mlKitLinesIn(mlResult, region);
      final visionRegion = corrected ? null : _frameRegion(const Size(1, 1));
      final visionLines = vision?.lines
          .where((l) => visionRegion?.contains(l.box.center) ?? true)
          .map((l) => l.text)
          .toList();

      if (!mounted) return;
      setState(() => _lastCaptureMs = captureMs);
      await Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => _CaptureResultScreen(
            captureMs: captureMs,
            imagePath: ocrPath,
            corrected: corrected,
            correctionMs: correction?.ms ?? 0,
            results: [
              _EngineResult(
                'ML Kit',
                mlSw.elapsedMilliseconds,
                mlLines.join('\n'),
              ),
              _EngineResult(
                'Apple Vision (${_visionLanguages.join(', ')})',
                vision?.ms ?? 0,
                visionLines?.join('\n') ?? 'Hata: $visionError',
              ),
            ],
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(AppLocalizations.of(context).captureFailed('$e')),
        ),
      );
    } finally {
      if (mounted) setState(() => _capturing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final controller = _controller;
    return Scaffold(
      backgroundColor: Colors.black,
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              flex: 3,
              child: _error != null
                  ? Center(
                      child: Padding(
                        padding: const EdgeInsets.all(24),
                        child: Text(
                          AppLocalizations.of(context).cameraError(_error!),
                          style: const TextStyle(color: Colors.white),
                        ),
                      ),
                    )
                  : controller == null
                  ? const Center(child: CircularProgressIndicator())
                  : Stack(
                      fit: StackFit.expand,
                      children: [
                        ClipRect(
                          child: FittedBox(
                            fit: BoxFit.cover,
                            child: SizedBox(
                              width: controller.value.previewSize?.height ?? 1,
                              height: controller.value.previewSize?.width ?? 1,
                              child: Stack(
                                fit: StackFit.expand,
                                children: [
                                  CameraPreview(controller),
                                  const _ScanFrame(
                                    widthFactor: _frameWidth,
                                    heightFactor: _frameHeight,
                                  ),
                                  if (_pageCorners != null)
                                    IgnorePointer(
                                      child: CustomPaint(
                                        painter: _PagePainter(_pageCorners!),
                                      ),
                                    ),
                                ],
                              ),
                            ),
                          ),
                        ),
                        Positioned(top: 8, left: 8, child: _stats()),
                      ],
                    ),
            ),
            Expanded(flex: 2, child: _textPanel()),
            _controls(),
          ],
        ),
      ),
    );
  }

  Widget _stats() {
    final l10n = AppLocalizations.of(context);
    final fps = _analyzedTimes.length / 2;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.black54,
        borderRadius: BorderRadius.circular(8),
      ),
      child: DefaultTextStyle(
        style: const TextStyle(color: Colors.white, fontSize: 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(l10n.ocrStats(_lastOcrMs, _avgOcrMs.round())),
            Text(l10n.analysisRate(fps.toStringAsFixed(1))),
            Text(l10n.framesAnalyzed(_framesAnalyzed)),
            Text(
              l10n.pageDetection(
                _pageCorners != null ? l10n.pageFound : l10n.pageNotFound,
                _detectMs,
              ),
            ),
            if (_frameSize.isNotEmpty) Text(l10n.frameSize(_frameSize)),
            if (_lastCaptureMs > 0) Text(l10n.lastCapture(_lastCaptureMs)),
          ],
        ),
      ),
    );
  }

  Widget _textPanel() {
    return Container(
      width: double.infinity,
      color: const Color(0xFFFAF7F0),
      padding: const EdgeInsets.all(12),
      child: SingleChildScrollView(
        child: SelectableText(
          _text.isEmpty ? AppLocalizations.of(context).pointCameraHint : _text,
          style: const TextStyle(fontSize: 15, height: 1.4),
        ),
      ),
    );
  }

  Widget _controls() {
    final l10n = AppLocalizations.of(context);
    return Container(
      color: Colors.black,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: [
          SegmentedButton<String>(
            showSelectedIcon: false,
            style: SegmentedButton.styleFrom(
              foregroundColor: Colors.white,
              selectedForegroundColor: Colors.black,
              selectedBackgroundColor: Colors.white,
              visualDensity: VisualDensity.compact,
            ),
            segments: const [
              ButtonSegment(value: 'en', label: Text('EN')),
              ButtonSegment(value: 'tr', label: Text('TR')),
            ],
            selected: {_bookLanguage},
            onSelectionChanged: (v) => setState(() => _bookLanguage = v.first),
          ),
          TextButton.icon(
            onPressed: () => setState(() {
              _paused = !_paused;
              if (!_paused) _stable.clear();
            }),
            icon: Icon(
              _paused ? Icons.play_arrow : Icons.pause,
              color: Colors.white,
            ),
            label: Text(
              _paused ? l10n.resume : l10n.pause,
              style: const TextStyle(color: Colors.white),
            ),
          ),
          FilledButton.icon(
            onPressed: _capturing ? null : _capture,
            icon: const Icon(Icons.camera_alt),
            label: Text(l10n.takePhoto),
          ),
        ],
      ),
    );
  }
}

/// Önizleme üzerindeki tarama çerçevesi; dışı hafifçe karartılır.
class _ScanFrame extends StatelessWidget {
  const _ScanFrame({required this.widthFactor, required this.heightFactor});

  final double widthFactor;
  final double heightFactor;

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: LayoutBuilder(
        builder: (context, c) {
          final rect = Rect.fromCenter(
            center: Offset(c.maxWidth / 2, c.maxHeight / 2),
            width: c.maxWidth * widthFactor,
            height: c.maxHeight * heightFactor,
          );
          return CustomPaint(size: c.biggest, painter: _FramePainter(rect));
        },
      ),
    );
  }
}

class _FramePainter extends CustomPainter {
  _FramePainter(this.rect);

  final Rect rect;

  @override
  void paint(Canvas canvas, Size size) {
    final rrect = RRect.fromRectAndRadius(rect, const Radius.circular(16));
    final shade = Path()
      ..fillType = PathFillType.evenOdd
      ..addRect(Offset.zero & size)
      ..addRRect(rrect);
    canvas.drawPath(shade, Paint()..color = const Color(0x66000000));
    canvas.drawRRect(
      rrect,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3
        ..color = Colors.white,
    );
  }

  @override
  bool shouldRepaint(_FramePainter old) => old.rect != rect;
}

/// Canlı önizlemede bulunan sayfanın çerçevesi.
class _PagePainter extends CustomPainter {
  _PagePainter(this.corners);

  final List<Offset> corners;

  @override
  void paint(Canvas canvas, Size size) {
    if (corners.length != 4) return;
    final path = Path()
      ..addPolygon([
        for (final c in corners) Offset(c.dx * size.width, c.dy * size.height),
      ], true);
    canvas.drawPath(path, Paint()..color = const Color(0x332E7D5B));
    canvas.drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4
        ..color = const Color(0xFF4CD08A),
    );
  }

  @override
  bool shouldRepaint(_PagePainter old) => old.corners != corners;
}

class _EngineResult {
  _EngineResult(this.name, this.ms, this.text);

  final String name;
  final int ms;
  final String text;
}

class _CaptureResultScreen extends StatelessWidget {
  const _CaptureResultScreen({
    required this.captureMs,
    required this.imagePath,
    required this.corrected,
    required this.correctionMs,
    required this.results,
  });

  final int captureMs;
  final String imagePath;
  final bool corrected;
  final int correctionMs;
  final List<_EngineResult> results;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return DefaultTabController(
      length: results.length + 1,
      child: Scaffold(
        appBar: AppBar(
          title: Text(l10n.lastCapture(captureMs)),
          bottom: TabBar(
            isScrollable: true,
            tabs: [
              Tab(text: l10n.pageTab),
              for (final r in results) Tab(text: '${r.name} · ${r.ms} ms'),
            ],
          ),
        ),
        body: TabBarView(
          children: [
            ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Text(
                  corrected
                      ? l10n.pageCorrected(correctionMs)
                      : l10n.pageNotCorrected,
                ),
                const SizedBox(height: 12),
                Image.file(File(imagePath)),
              ],
            ),
            for (final r in results)
              Stack(
                children: [
                  SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(16, 16, 16, 80),
                    child: SelectableText(
                      r.text.isEmpty ? l10n.noTextFound : r.text,
                      style: const TextStyle(fontSize: 16, height: 1.5),
                    ),
                  ),
                  Positioned(
                    right: 16,
                    bottom: 16,
                    child: FloatingActionButton.small(
                      tooltip: l10n.copyText,
                      onPressed: () =>
                          Clipboard.setData(ClipboardData(text: r.text)),
                      child: const Icon(Icons.copy),
                    ),
                  ),
                ],
              ),
          ],
        ),
      ),
    );
  }
}
