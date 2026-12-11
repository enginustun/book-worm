import 'package:material_ui/material_ui.dart';

import '../../core/ocr/vision_ocr.dart';
import '../../l10n/app_localizations.dart';
import '../scanner/page_camera.dart';
import 'corner_editor.dart';

/// Kitap sırtı çekimi: fotoğraf çekilir, sırt otomatik aranır, dört köşe
/// elle düzeltilir; sonuç dik ve perspektifi düzeltilmiş görüntünün geçici
/// yoludur.
Future<String?> captureSpine(BuildContext context) =>
    Navigator.of(context, rootNavigator: true).push<String>(
      MaterialPageRoute(
        fullscreenDialog: true,
        builder: (_) => const SpineCaptureScreen(),
      ),
    );

/// Bulunamazsa başlangıç köşeleri: ortada dik, ince bir şerit.
const defaultSpineCorners = [
  Offset(0.42, 0.1),
  Offset(0.58, 0.1),
  Offset(0.58, 0.9),
  Offset(0.42, 0.9),
];

class SpineCaptureScreen extends StatefulWidget {
  const SpineCaptureScreen({super.key});

  @override
  State<SpineCaptureScreen> createState() => _SpineCaptureScreenState();
}

class _SpineCaptureScreenState extends State<SpineCaptureScreen> {
  String? _photo;
  List<Offset> _corners = defaultSpineCorners;
  bool _found = false;
  bool _busy = false;

  Future<void> _onCaptured(List<String> paths) async {
    setState(() {
      _photo = paths.first;
      _busy = true;
    });
    List<Offset>? found;
    try {
      found = await DocumentDetector.detectSpine(paths.first);
    } catch (e) {
      debugPrint('Sırt bulunamadı: $e');
    }
    if (!mounted) return;
    setState(() {
      _found = found != null && found.length == 4;
      _corners = _found ? found! : defaultSpineCorners;
      _busy = false;
    });
  }

  Future<void> _save() async {
    setState(() => _busy = true);
    try {
      final out = await DocumentDetector.cropQuad(
        _photo!,
        _corners,
        tall: true,
      );
      if (mounted) Navigator.pop(context, out);
    } catch (e) {
      if (!mounted) return;
      setState(() => _busy = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(AppLocalizations.of(context).captureFailed('$e')),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final photo = _photo;
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        title: Text(l10n.stepSpine),
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
      ),
      body: photo == null
          ? PageCamera(
              hint: l10n.pointAtSpine,
              autoCapture: false,
              correct: false,
              onCaptured: _onCaptured,
            )
          : SafeArea(
              child: Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
                    child: Text(
                      _found ? l10n.spineFoundHint : l10n.spineAdjustHint,
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: Colors.white70),
                    ),
                  ),
                  Expanded(
                    child: _busy
                        ? const Center(child: CircularProgressIndicator())
                        : CornerEditor(
                            imagePath: photo,
                            corners: _corners,
                            onChanged: (c) => setState(() => _corners = c),
                          ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(24, 12, 24, 16),
                    child: Row(
                      children: [
                        Expanded(
                          child: OutlinedButton.icon(
                            style: OutlinedButton.styleFrom(
                              foregroundColor: Colors.white,
                            ),
                            onPressed: _busy
                                ? null
                                : () => setState(() {
                                    _photo = null;
                                    _corners = defaultSpineCorners;
                                  }),
                            icon: const Icon(Icons.refresh),
                            label: Text(l10n.retakePage),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: FilledButton(
                            key: const ValueKey('spine_save'),
                            onPressed: _busy ? null : _save,
                            child: Text(l10n.continueLabel),
                          ),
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
