import 'package:flutter/services.dart';

import 'page_dewarp.dart';
import 'page_tidy.dart';

/// Apple Vision ile tanınan bir satır. Konum 0-1 arası, sol üst köşeden.
class VisionLine {
  VisionLine(this.text, this.confidence, this.box, {List<Offset>? quad})
    : quad =
          quad ?? [box.topLeft, box.topRight, box.bottomRight, box.bottomLeft];

  final String text;
  final double confidence;
  final Rect box;

  /// Köşeler (sol üst, sağ üst, sağ alt, sol alt); eğik satırda [box]
  /// kutusundan farklıdır.
  final List<Offset> quad;
}

class VisionOcrResult {
  VisionOcrResult(this.lines, this.ms, this.imageSize);

  final List<VisionLine> lines;
  final int ms;
  final Size imageSize;
}

/// iOS'taki VisionOcrPlugin.swift ile konuşan ince sarmalayıcı.
class VisionOcr {
  static const _channel = MethodChannel('bookworm/vision_ocr');

  static Future<VisionOcrResult> recognizeFile(
    String path, {
    List<String> languages = const ['en-US'],
  }) async {
    final map = await _channel.invokeMapMethod<String, Object?>(
      'recognizeFile',
      {'path': path, 'languages': languages},
    );
    final lines = (map!['lines'] as List).cast<Map>().map((l) {
      double d(String k) => (l[k] as num).toDouble();
      return VisionLine(
        l['text'] as String,
        d('confidence'),
        Rect.fromLTWH(d('left'), d('top'), d('width'), d('height')),
        quad: _toCorners(l['quad']),
      );
    }).toList();
    return VisionOcrResult(
      lines,
      map['ms'] as int,
      Size((map['width'] as num).toDouble(), (map['height'] as num).toDouble()),
    );
  }
}

/// Sayfa düzeltme sonucu. [paths] boşsa sayfa bulunamadı; açık kitap
/// modunda iki yol döner (sol, sağ).
class DocumentCorrection {
  DocumentCorrection(this.paths, this.corners, this.ms);

  final List<String> paths;

  /// Tek sayfa modunda düzleştirilmiş görüntü (yoksa boş).
  String? get path => paths.isEmpty ? null : paths.first;

  /// Sol üst, sağ üst, sağ alt, sol alt; 0-1 arası, sol üstten.
  final List<Offset>? corners;
  final int ms;
}

List<Offset>? _toCorners(Object? raw) {
  if (raw is! List) return null;
  final v = raw.cast<num>();
  return [
    for (var i = 0; i + 1 < v.length; i += 2)
      Offset(v[i].toDouble(), v[i + 1].toDouble()),
  ];
}

/// Apple Vision ile sayfa kenarı bulma ve perspektif düzeltme.
class DocumentDetector {
  static const _channel = MethodChannel('bookworm/vision_ocr');

  /// Canlı karede (BGRA) sayfanın köşelerini bulur.
  static Future<List<Offset>?> detectInFrame({
    required Uint8List bytes,
    required int width,
    required int height,
    required int bytesPerRow,
  }) async {
    final raw = await _channel.invokeMethod<Object?>('detectDocumentInFrame', {
      'bytes': bytes,
      'width': width,
      'height': height,
      'bytesPerRow': bytesPerRow,
    });
    return _toCorners(raw);
  }

  /// Fotoğraftaki kitap sırtının köşeleri (sol üst, sağ üst, sağ alt, sol
  /// alt; 0-1 arası). Bulunamazsa null.
  static Future<List<Offset>?> detectSpine(String path) async => _toCorners(
    await _channel.invokeMethod<Object?>('detectSpine', {'path': path}),
  );

  /// Raf fotoğrafındaki kitap sırtları, soldan sağa (bkz.
  /// `ios/Runner/ShelfSpineDetector.swift`).
  static Future<List<DetectedSpine>> detectShelfSpines(
    String path, {
    required List<String> languages,
  }) async {
    final raw = await _channel.invokeMethod<List<Object?>>(
      'detectShelfSpines',
      {'path': path, 'languages': languages},
    );
    return [
      for (final item in raw ?? const [])
        if (item case final Map<Object?, Object?> m)
          DetectedSpine(
            rect: Rect.fromLTWH(
              (m['left']! as num).toDouble(),
              (m['top']! as num).toDouble(),
              (m['width']! as num).toDouble(),
              (m['height']! as num).toDouble(),
            ),
            lines: [
              for (final l in (m['lines'] as List<Object?>? ?? const []))
                if (l case final Map<Object?, Object?> line)
                  (line['text']! as String, (line['size']! as num).toDouble()),
            ],
            corners: switch (m['corners']) {
              final List<Object?> c when c.length == 8 => [
                for (var i = 0; i < 8; i += 2)
                  Offset(
                    (c[i]! as num).toDouble(),
                    (c[i + 1]! as num).toDouble(),
                  ),
              ],
              _ => null,
            },
          ),
    ];
  }

  /// [corners] ile perspektifi düzeltilmiş kopyanın yolu. [tall] açıkken
  /// yatık sonuç dik çevrilir.
  static Future<String> cropQuad(
    String path,
    List<Offset> corners, {
    bool tall = false,
  }) async => (await _channel.invokeMethod<String>('cropQuad', {
    'path': path,
    'corners': [
      for (final c in corners) ...[c.dx, c.dy],
    ],
    'tall': tall,
  }))!;

  /// Fotoğraftaki sayfayı bulur ve perspektifi düzeltilmiş kopyasını yazar.
  static Future<DocumentCorrection> correctFile(
    String path, {
    bool splitSpread = false,
  }) async {
    final map = await _channel.invokeMapMethod<String, Object?>(
      'correctDocumentFile',
      {'path': path, 'splitSpread': splitSpread},
    );
    return DocumentCorrection(
      (map!['paths'] as List).cast<String>(),
      _toCorners(map['corners']),
      map['ms'] as int,
    );
  }
}

/// Sayfa düzenlemenin görüntü kısmı (PageTidier.swift).
class PageTidier {
  static const _channel = MethodChannel('bookworm/vision_ocr');

  /// Kıvrımın ölçüleceği gri görüntü.
  static Future<GrayPage> gray(String path, TidyTrace trace) async => GrayPage(
    (await _channel.invokeMethod<Uint8List>('grayPage', {
      'path': path,
      'trace': trace.toMap(),
    }))!,
    trace.width,
    trace.height,
  );

  /// [path] fotoğrafını [plan] ile düzenleyip [output] yoluna yazar.
  /// Yazının dışında resim varsa yazmaz, false döner.
  static Future<bool> render(String path, String output, TidyPlan plan) async =>
      await _channel.invokeMethod<bool>('tidyPage', {
        'path': path,
        'output': output,
        'plan': plan.toMap(),
      }) ??
      false;
}

/// Sayfa fotoğrafının küçük kopyasını yazar (PageImageCompressor.swift).
class ImageCompressor {
  static const _channel = MethodChannel('bookworm/vision_ocr');

  /// Küçük kopyayı [output] yoluna yazar; [path] değişmez. Fotoğraf zaten
  /// küçükse ya da daha önce sıkıştırıldıysa yazmaz ve false döner.
  static Future<bool> compress(
    String path,
    String output, {
    int maxSide = 2000,
    double quality = 0.72,
    int maxBytes = 600000,
  }) async =>
      await _channel.invokeMethod<bool>('compressImage', {
        'path': path,
        'output': output,
        'maxSide': maxSide,
        'quality': quality,
        'maxBytes': maxBytes,
      }) ??
      false;
}

/// Raf fotoğrafında bulunan bir sırt: 0-1 arası dikdörtgen (sol üstten) ve
/// üstündeki yazı satırları (metin, harf boyu).
class DetectedSpine {
  DetectedSpine({
    required this.rect,
    required this.lines,
    List<Offset>? corners,
  }) : corners =
           corners ??
           [rect.topLeft, rect.topRight, rect.bottomRight, rect.bottomLeft];

  final Rect rect;
  final List<(String, double)> lines;

  /// Kırpma için köşeler (sırt yatıksa eğik): sol üst, sağ üst, sağ alt,
  /// sol alt.
  final List<Offset> corners;
}

/// Stand modunun yerel yardımcıları (VisionOcrPlugin.swift).
class StandVision {
  static const _channel = MethodChannel('bookworm/vision_ocr');

  /// Canlı karedeki (BGRA) ellerin kutuları; 0-1 arası, sol üstten.
  static Future<List<Rect>> handsInFrame({
    required Uint8List bytes,
    required int width,
    required int height,
    required int bytesPerRow,
  }) async {
    final map = await _channel.invokeMapMethod<String, Object?>(
      'analyzeStandFrame',
      {
        'bytes': bytes,
        'width': width,
        'height': height,
        'bytesPerRow': bytesPerRow,
      },
    );
    return [
      for (final h in (map?['hands'] as List? ?? const []))
        if (h case final List<Object?> v when v.length == 4)
          Rect.fromLTRB(
            (v[0]! as num).toDouble(),
            (v[1]! as num).toDouble(),
            (v[2]! as num).toDouble(),
            (v[3]! as num).toDouble(),
          ),
    ];
  }

  /// Canlı karede (BGRA) hızlı modda okunan yazı satırı sayısı; karede
  /// sayfa olup olmadığını anlamak için.
  static Future<int> textLinesInFrame({
    required Uint8List bytes,
    required int width,
    required int height,
    required int bytesPerRow,
  }) async =>
      (await _channel.invokeMethod<int>('textLinesInFrame', {
        'bytes': bytes,
        'width': width,
        'height': height,
        'bytesPerRow': bytesPerRow,
      })) ??
      0;

  /// Fotoğrafın keskinliği (yalnız aynı oturumdaki çekimlerle
  /// karşılaştırılır).
  static Future<double> sharpness(String path) async =>
      (await _channel.invokeMethod<num>('imageSharpness', {
        'path': path,
      }))!.toDouble();

  /// Kısa sistem sesi: [problem] false ise "çekildi, sonraki sayfa".
  static Future<void> feedback({bool problem = false}) => _channel.invokeMethod(
    'standFeedback',
    {'kind': problem ? 'problem' : 'ok'},
  );

  /// Ekranın kendiliğinden kararıp kilitlenmesini engeller.
  static Future<void> keepAwake(bool on) =>
      _channel.invokeMethod('setKeepAwake', {'on': on});
}
