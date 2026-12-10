import Flutter
import ImageIO
import UIKit
import Vision

/// Apple Vision ile cihaz üstü metin tanıma. ML Kit ile karşılaştırmak için
/// Aşama 0'da eklendi. Kanal: "bookworm/vision_ocr".
final class VisionOcrPlugin: NSObject {
  static func register(with registrar: FlutterPluginRegistrar) {
    let channel = FlutterMethodChannel(
      name: "bookworm/vision_ocr", binaryMessenger: registrar.messenger())
    channel.setMethodCallHandler { call, result in
      switch call.method {
      case "supportedLanguages":
        let request = VNRecognizeTextRequest()
        request.recognitionLevel = .accurate
        result((try? request.supportedRecognitionLanguages()) ?? [])
      case "recognizeFile":
        guard let args = call.arguments as? [String: Any],
          let path = args["path"] as? String
        else {
          result(FlutterError(code: "bad_args", message: "path gerekli", details: nil))
          return
        }
        let languages = args["languages"] as? [String] ?? ["en-US"]
        DispatchQueue.global(qos: .userInitiated).async {
          let response = recognize(path: path, languages: languages)
          DispatchQueue.main.async { result(response) }
        }
      case "detectDocumentInFrame":
        guard let args = call.arguments as? [String: Any],
          let bytes = args["bytes"] as? FlutterStandardTypedData,
          let width = args["width"] as? Int,
          let height = args["height"] as? Int,
          let bytesPerRow = args["bytesPerRow"] as? Int
        else {
          result(FlutterError(code: "bad_args", message: "kare bilgisi eksik", details: nil))
          return
        }
        DispatchQueue.global(qos: .userInitiated).async {
          let image = CIImage(
            bitmapData: bytes.data, bytesPerRow: bytesPerRow,
            size: CGSize(width: width, height: height), format: .BGRA8,
            colorSpace: CGColorSpaceCreateDeviceRGB())
          let quad = detectDocument(in: VNImageRequestHandler(ciImage: image, options: [:]))
          DispatchQueue.main.async { result(quad.map(quadToList)) }
        }
      case "correctDocumentFile":
        guard let args = call.arguments as? [String: Any],
          let path = args["path"] as? String
        else {
          result(FlutterError(code: "bad_args", message: "path gerekli", details: nil))
          return
        }
        DispatchQueue.global(qos: .userInitiated).async {
          let response = correctDocument(path: path)
          DispatchQueue.main.async { result(response) }
        }
      default:
        result(FlutterMethodNotImplemented)
      }
    }
  }

  private static func recognize(path: String, languages: [String]) -> Any {
    let url = URL(fileURLWithPath: path) as CFURL
    guard let source = CGImageSourceCreateWithURL(url, nil),
      let image = CGImageSourceCreateImageAtIndex(source, 0, nil)
    else {
      return FlutterError(code: "bad_image", message: "Görüntü açılamadı", details: path)
    }
    let props = CGImageSourceCopyPropertiesAtIndex(source, 0, nil) as? [CFString: Any]
    let rawOrientation = (props?[kCGImagePropertyOrientation] as? UInt32) ?? 1
    let orientation = CGImagePropertyOrientation(rawValue: rawOrientation) ?? .up
    // 5-8 arası EXIF yönleri görüntüyü 90° döndürür: en ve boy yer değiştirir.
    let rotated = rawOrientation >= 5
    let width = rotated ? image.height : image.width
    let height = rotated ? image.width : image.height

    let request = VNRecognizeTextRequest()
    request.recognitionLevel = .accurate
    request.usesLanguageCorrection = true
    request.recognitionLanguages = languages

    let start = Date()
    let handler = VNImageRequestHandler(cgImage: image, orientation: orientation, options: [:])
    do {
      try handler.perform([request])
    } catch {
      return FlutterError(code: "vision_failed", message: error.localizedDescription, details: nil)
    }
    let ms = Int(Date().timeIntervalSince(start) * 1000)

    // Vision kutuları 0-1 arası ve sol alttan başlar; üstten başlayana çeviriyoruz.
    let lines: [[String: Any]] = (request.results ?? []).compactMap { obs in
      guard let candidate = obs.topCandidates(1).first else { return nil }
      let box = obs.boundingBox
      return [
        "text": candidate.string,
        "confidence": Double(candidate.confidence),
        "left": Double(box.minX),
        "top": Double(1 - box.maxY),
        "width": Double(box.width),
        "height": Double(box.height),
      ]
    }
    return ["lines": lines, "ms": ms, "width": width, "height": height]
  }

  // MARK: - Sayfa kenarı bulma

  /// Sayfanın dört köşesi; 0-1 arası, sol alttan (Vision düzeni).
  struct Quad {
    let topLeft: CGPoint
    let topRight: CGPoint
    let bottomRight: CGPoint
    let bottomLeft: CGPoint
  }

  private static func detectDocument(in handler: VNImageRequestHandler) -> Quad? {
    let request = VNDetectDocumentSegmentationRequest()
    do {
      try handler.perform([request])
    } catch {
      return nil
    }
    guard let obs = request.results?.first, obs.confidence > 0.5 else { return nil }
    return Quad(
      topLeft: obs.topLeft, topRight: obs.topRight,
      bottomRight: obs.bottomRight, bottomLeft: obs.bottomLeft)
  }

  /// Dart'a giden köşe listesi: [x, y] çiftleri, sol üstten (y aşağı doğru).
  private static func quadToList(_ q: Quad) -> [Double] {
    [q.topLeft, q.topRight, q.bottomRight, q.bottomLeft].flatMap {
      [Double($0.x), Double(1 - $0.y)]
    }
  }

  /// Fotoğrafta sayfayı bulur, perspektifini düzeltir ve yeni JPEG yolunu
  /// döndürür. Sayfa bulunamazsa "path" boş gelir.
  private static func correctDocument(path: String) -> Any {
    guard let source = CIImage(contentsOf: URL(fileURLWithPath: path), options: [.applyOrientationProperty: true])
    else {
      return FlutterError(code: "bad_image", message: "Görüntü açılamadı", details: path)
    }
    let image = source.transformed(by: CGAffineTransform(translationX: -source.extent.minX, y: -source.extent.minY))
    let start = Date()
    guard let quad = detectDocument(in: VNImageRequestHandler(ciImage: image, options: [:])) else {
      return ["path": NSNull(), "corners": NSNull(), "ms": Int(Date().timeIntervalSince(start) * 1000)]
    }
    let w = image.extent.width
    let h = image.extent.height
    func px(_ p: CGPoint) -> CIVector { CIVector(x: p.x * w, y: p.y * h) }
    let corrected = image.applyingFilter(
      "CIPerspectiveCorrection",
      parameters: [
        "inputTopLeft": px(quad.topLeft), "inputTopRight": px(quad.topRight),
        "inputBottomRight": px(quad.bottomRight), "inputBottomLeft": px(quad.bottomLeft),
      ])
    let context = CIContext()
    let out = URL(fileURLWithPath: NSTemporaryDirectory())
      .appendingPathComponent("page_\(UUID().uuidString).jpg")
    do {
      try context.writeJPEGRepresentation(
        of: corrected, to: out, colorSpace: CGColorSpaceCreateDeviceRGB(),
        options: [kCGImageDestinationLossyCompressionQuality as CIImageRepresentationOption: 0.9])
    } catch {
      return FlutterError(code: "write_failed", message: error.localizedDescription, details: nil)
    }
    return [
      "path": out.path, "corners": quadToList(quad),
      "ms": Int(Date().timeIntervalSince(start) * 1000),
    ]
  }
}
