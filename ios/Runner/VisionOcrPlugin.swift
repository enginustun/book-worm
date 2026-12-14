import AudioToolbox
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
      case "recognizeFile":
        guard let args = call.arguments as? [String: Any],
          let path = args["path"] as? String
        else {
          result(FlutterError(code: "bad_args", message: "path gerekli", details: nil))
          return
        }
        let languages = args["languages"] as? [String] ?? ["en-US"]
        let customWords = args["customWords"] as? [String] ?? []
        DispatchQueue.global(qos: .userInitiated).async {
          let response = recognize(path: path, languages: languages, customWords: customWords)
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
        let split = args["splitSpread"] as? Bool ?? false
        DispatchQueue.global(qos: .userInitiated).async {
          let response = correctDocument(path: path, splitSpread: split)
          DispatchQueue.main.async { result(response) }
        }
      case "detectSpine":
        guard let path = (call.arguments as? [String: Any])?["path"] as? String else {
          result(FlutterError(code: "bad_args", message: "path gerekli", details: nil))
          return
        }
        DispatchQueue.global(qos: .userInitiated).async {
          let response = detectSpine(path: path)
          DispatchQueue.main.async { result(response) }
        }
      case "detectShelfSpines":
        guard let args = call.arguments as? [String: Any],
          let path = args["path"] as? String
        else {
          result(FlutterError(code: "bad_args", message: "path gerekli", details: nil))
          return
        }
        let languages = args["languages"] as? [String] ?? ["en-US"]
        DispatchQueue.global(qos: .userInitiated).async {
          var response: Any = []
          if let image = orientedImage(path) {
            response = ShelfSpineDetector.detect(image: image, languages: languages).map { s in
              [
                "left": Double(s.rect.minX), "top": Double(s.rect.minY),
                "width": Double(s.rect.width), "height": Double(s.rect.height),
                "corners": s.corners.flatMap { [Double($0.x), Double($0.y)] },
                "lines": s.lines.map { ["text": $0.text, "size": $0.size] },
              ] as [String: Any]
            }
          }
          DispatchQueue.main.async { result(response) }
        }
      case "cropQuad":
        guard let args = call.arguments as? [String: Any],
          let path = args["path"] as? String,
          let corners = args["corners"] as? [Double], corners.count == 8
        else {
          result(FlutterError(code: "bad_args", message: "path ve corners gerekli", details: nil))
          return
        }
        let tall = args["tall"] as? Bool ?? false
        DispatchQueue.global(qos: .userInitiated).async {
          let response = cropQuad(path: path, corners: corners, tall: tall)
          DispatchQueue.main.async { result(response) }
        }
      case "compressImage":
        guard let args = call.arguments as? [String: Any],
          let path = args["path"] as? String,
          let output = args["output"] as? String,
          let maxSide = args["maxSide"] as? Int,
          let quality = args["quality"] as? Double,
          let maxBytes = args["maxBytes"] as? Int
        else {
          result(FlutterError(code: "bad_args", message: "sıkıştırma bilgisi eksik", details: nil))
          return
        }
        DispatchQueue.global(qos: .utility).async {
          var response: Any
          do {
            response = try PageImageCompressor.compress(
              path: path, output: output, maxSide: maxSide, quality: quality, maxBytes: maxBytes)
          } catch {
            response = FlutterError(code: "compress_failed", message: "\(error)", details: path)
          }
          DispatchQueue.main.async { result(response) }
        }
      case "tidyPage":
        guard let args = call.arguments as? [String: Any],
          let path = args["path"] as? String,
          let output = args["output"] as? String,
          let plan = (args["plan"] as? [String: Any]).flatMap(PageTidier.Plan.init)
        else {
          result(FlutterError(code: "bad_args", message: "düzenleme bilgisi eksik", details: nil))
          return
        }
        DispatchQueue.global(qos: .utility).async {
          var response: Any
          do {
            response = try PageTidier.render(path: path, output: output, plan: plan)
          } catch {
            response = FlutterError(code: "tidy_failed", message: "\(error)", details: path)
          }
          DispatchQueue.main.async { result(response) }
        }
      case "grayPage":
        guard let args = call.arguments as? [String: Any],
          let path = args["path"] as? String,
          let trace = args["trace"] as? [String: Any],
          let source = trace["source"] as? [Double], source.count == 8,
          let width = trace["width"] as? Int,
          let height = trace["height"] as? Int
        else {
          result(FlutterError(code: "bad_args", message: "ölçüm bilgisi eksik", details: nil))
          return
        }
        DispatchQueue.global(qos: .utility).async {
          var response: Any
          do {
            response = FlutterStandardTypedData(
              bytes: try PageTidier.gray(
                path: path, source: PageTidier.points(source), width: width, height: height))
          } catch {
            response = FlutterError(code: "tidy_failed", message: "\(error)", details: path)
          }
          DispatchQueue.main.async { result(response) }
        }
      case "analyzeStandFrame":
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
          let hands = detectHands(in: VNImageRequestHandler(ciImage: image, options: [:]))
          DispatchQueue.main.async { result(["hands": hands]) }
        }
      case "textLinesInFrame":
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
          let count = textLines(in: VNImageRequestHandler(ciImage: image, options: [:]))
          DispatchQueue.main.async { result(count) }
        }
      case "imageSharpness":
        guard let path = (call.arguments as? [String: Any])?["path"] as? String else {
          result(FlutterError(code: "bad_args", message: "path gerekli", details: nil))
          return
        }
        DispatchQueue.global(qos: .userInitiated).async {
          let value = sharpness(path: path)
          DispatchQueue.main.async { result(value) }
        }
      case "standFeedback":
        // Stand modunda ekrana bakılmadan anlaşılsın diye kısa sistem
        // sesleri (sessiz anahtarı açıksa çalmaz). Titreşim standı
        // sarsabileceği için kullanılmaz.
        let kind = (call.arguments as? [String: Any])?["kind"] as? String
        AudioServicesPlaySystemSound(kind == "problem" ? 1053 : 1057)
        result(nil)
      case "setKeepAwake":
        let on = (call.arguments as? [String: Any])?["on"] as? Bool ?? false
        UIApplication.shared.isIdleTimerDisabled = on
        result(nil)
      default:
        result(FlutterMethodNotImplemented)
      }
    }
  }

  // MARK: - Kitap sırtı

  private static func orientedImage(_ path: String) -> CIImage? {
    guard let source = CIImage(
      contentsOf: URL(fileURLWithPath: path), options: [.applyOrientationProperty: true])
    else { return nil }
    return source.transformed(
      by: CGAffineTransform(translationX: -source.extent.minX, y: -source.extent.minY))
  }

  /// Fotoğraftaki kitap sırtı: ince uzun dikdörtgen. Bulunamazsa nil.
  /// Köşeler sol üstten, 0-1 arası (Dart düzeni).
  private static func detectSpine(path: String) -> Any {
    guard let image = orientedImage(path) else { return NSNull() }
    let request = VNDetectRectanglesRequest()
    request.minimumAspectRatio = 0.03
    request.maximumAspectRatio = 0.5
    request.minimumSize = 0.2
    request.quadratureTolerance = 25
    request.minimumConfidence = 0.4
    request.maximumObservations = 5
    try? VNImageRequestHandler(ciImage: image, options: [:]).perform([request])
    // En büyük adayı seç.
    let best = (request.results ?? []).max { a, b in
      a.boundingBox.width * a.boundingBox.height < b.boundingBox.width * b.boundingBox.height
    }
    guard let obs = best else { return NSNull() }
    return quadToList(Quad(
      topLeft: obs.topLeft, topRight: obs.topRight,
      bottomRight: obs.bottomRight, bottomLeft: obs.bottomLeft))
  }

  /// Verilen dört köşeyle (sol üstten, 0-1, Dart düzeni) perspektifi
  /// düzeltilmiş JPEG yazar. [tall] açıkken sonuç yatıksa saat yönünde
  /// çevrilip dik yapılır (İngilizce sırt yazısı yukarıdan aşağı okunur).
  private static func cropQuad(path: String, corners c: [Double], tall: Bool) -> Any {
    guard let image = orientedImage(path) else {
      return FlutterError(code: "bad_image", message: "Görüntü açılamadı", details: path)
    }
    let w = image.extent.width
    let h = image.extent.height
    func v(_ i: Int) -> CIVector { CIVector(x: c[i * 2] * w, y: (1 - c[i * 2 + 1]) * h) }
    var out = image.applyingFilter(
      "CIPerspectiveCorrection",
      parameters: [
        "inputTopLeft": v(0), "inputTopRight": v(1),
        "inputBottomRight": v(2), "inputBottomLeft": v(3),
      ])
    out = out.transformed(by: CGAffineTransform(translationX: -out.extent.minX, y: -out.extent.minY))
    if tall && out.extent.width > out.extent.height {
      out = out.transformed(by: CGAffineTransform(rotationAngle: -.pi / 2))
      out = out.transformed(by: CGAffineTransform(translationX: -out.extent.minX, y: -out.extent.minY))
    }
    let url = URL(fileURLWithPath: NSTemporaryDirectory())
      .appendingPathComponent("crop_\(UUID().uuidString).jpg")
    do {
      try CIContext().writeJPEGRepresentation(
        of: out, to: url, colorSpace: CGColorSpaceCreateDeviceRGB(),
        options: [kCGImageDestinationLossyCompressionQuality as CIImageRepresentationOption: 0.9])
    } catch {
      return FlutterError(code: "write_failed", message: error.localizedDescription, details: nil)
    }
    return url.path
  }

  private static func recognize(path: String, languages: [String], customWords: [String] = [])
    -> Any
  {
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
    // Kitaba özgü adlar dil düzeltmesinde "yanlış" sayılıp bozulmasın.
    if !customWords.isEmpty { request.customWords = customWords }

    let start = Date()
    let handler = VNImageRequestHandler(cgImage: image, orientation: orientation, options: [:])
    do {
      try handler.perform([request])
    } catch {
      return FlutterError(code: "vision_failed", message: error.localizedDescription, details: nil)
    }
    let ms = Int(Date().timeIntervalSince(start) * 1000)

    let fixer = OcrWordFixer(
      languageCode: languages.first ?? "en-US", customWords: customWords)

    // Vision kutuları 0-1 arası ve sol alttan başlar; üstten başlayana çeviriyoruz.
    let lines: [[String: Any]] = (request.results ?? []).compactMap { obs in
      // İlk aday her zaman en doğrusu değil; adaylar arasından yazım
      // denetimine en uygun olan seçilir (bkz. OcrWordFixer.pick).
      let candidates = obs.topCandidates(10)
      guard let candidate = candidates.first else { return nil }
      let box = obs.boundingBox
      return [
        "text": fixer.fix(fixer.pick(candidates.map { $0.string })),
        "confidence": Double(candidate.confidence),
        "left": Double(box.minX),
        "top": Double(1 - box.maxY),
        "width": Double(box.width),
        "height": Double(box.height),
        // Köşeler: sol üst, sağ üst, sağ alt, sol alt (eğik satırda kutudan
        // farklı).
        "quad": [obs.topLeft, obs.topRight, obs.bottomRight, obs.bottomLeft]
          .flatMap { [Double($0.x), Double(1 - $0.y)] },
      ]
    }
    return ["lines": lines, "ms": ms, "width": width, "height": height]
  }

  // MARK: - Stand modu

  /// Karedeki ellerin kutuları; 0-1 arası, sol üstten (Dart düzeni). Kutu,
  /// güvenle bulunan eklem noktalarını kapsar.
  private static func detectHands(in handler: VNImageRequestHandler) -> [[Double]] {
    let request = VNDetectHumanHandPoseRequest()
    request.maximumHandCount = 4
    do {
      try handler.perform([request])
    } catch {
      return []
    }
    return (request.results ?? []).compactMap { obs in
      guard let points = try? obs.recognizedPoints(.all) else { return nil }
      let good = points.values.filter { $0.confidence > 0.3 }
      guard good.count >= 4 else { return nil }
      let xs = good.map { Double($0.location.x) }
      let ys = good.map { 1 - Double($0.location.y) }
      return [xs.min()!, ys.min()!, xs.max()!, ys.max()!]
    }
  }

  /// Karede hızlı modda okunan, en az üç harfli ve güvenle tanınan satır
  /// sayısı. Kare yan ya da ters olabilir; Vision her yöndeki yazıyı bulur.
  private static func textLines(in handler: VNImageRequestHandler) -> Int {
    let request = VNRecognizeTextRequest()
    request.recognitionLevel = .fast
    request.usesLanguageCorrection = false
    do {
      try handler.perform([request])
    } catch {
      return 0
    }
    return (request.results ?? []).filter { obs in
      guard let c = obs.topCandidates(1).first, c.confidence > 0.3 else { return false }
      return c.string.filter { $0.isLetter }.count >= 3
    }.count
  }

  /// Fotoğrafın keskinliği: küçük gri kopyanın ortasında Laplace
  /// süzgecinin varyansı. Yalnızca aynı oturumdaki çekimlerle
  /// karşılaştırmak için anlamlı (içeriğe göre değişir).
  private static func sharpness(path: String) -> Any {
    let url = URL(fileURLWithPath: path) as CFURL
    let options: [CFString: Any] = [
      kCGImageSourceCreateThumbnailFromImageAlways: true,
      kCGImageSourceThumbnailMaxPixelSize: 1200,
    ]
    guard let source = CGImageSourceCreateWithURL(url, nil),
      let thumb = CGImageSourceCreateThumbnailAtIndex(source, 0, options as CFDictionary)
    else {
      return FlutterError(code: "bad_image", message: "Görüntü açılamadı", details: path)
    }
    let w = thumb.width
    let h = thumb.height
    var gray = [UInt8](repeating: 0, count: w * h)
    let drawn: Bool = gray.withUnsafeMutableBytes { buffer in
      guard let ctx = CGContext(
        data: buffer.baseAddress, width: w, height: h, bitsPerComponent: 8,
        bytesPerRow: w, space: CGColorSpaceCreateDeviceGray(),
        bitmapInfo: CGImageAlphaInfo.none.rawValue)
      else { return false }
      ctx.draw(thumb, in: CGRect(x: 0, y: 0, width: w, height: h))
      return true
    }
    if !drawn {
      return FlutterError(code: "bad_image", message: "Görüntü çizilemedi", details: path)
    }
    var sum = 0.0
    var sumSq = 0.0
    var count = 0.0
    let x0 = max(1, w / 10), x1 = min(w - 1, w - w / 10)
    let y0 = max(1, h / 10), y1 = min(h - 1, h - h / 10)
    if x1 <= x0 || y1 <= y0 { return 0.0 }
    for y in y0..<y1 {
      let row = y * w
      for x in x0..<x1 {
        let c = Int(gray[row + x])
        let lap = Double(
          Int(gray[row + x - 1]) + Int(gray[row + x + 1]) + Int(gray[row - w + x])
            + Int(gray[row + w + x]) - 4 * c)
        sum += lap
        sumSq += lap * lap
        count += 1
      }
    }
    let mean = sum / count
    return sumSq / count - mean * mean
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

  /// Fotoğrafta sayfayı bulur, perspektifini düzeltir ve JPEG olarak yazar.
  /// [splitSpread] açıkken görüntü açık kitabın iki sayfası sayılır ve
  /// ortadaki cilt boşluğundan ikiye bölünür (sol sayfa önce).
  /// Dönen "paths" boşsa sayfa bulunamadı (tek sayfa modunda).
  private static func correctDocument(path: String, splitSpread: Bool) -> Any {
    guard let source = CIImage(contentsOf: URL(fileURLWithPath: path), options: [.applyOrientationProperty: true])
    else {
      return FlutterError(code: "bad_image", message: "Görüntü açılamadı", details: path)
    }
    let image = source.transformed(by: CGAffineTransform(translationX: -source.extent.minX, y: -source.extent.minY))
    let start = Date()
    let quad = detectDocument(in: VNImageRequestHandler(ciImage: image, options: [:]))
    func elapsed() -> Int { Int(Date().timeIntervalSince(start) * 1000) }

    var page: CIImage
    if let quad = quad {
      let w = image.extent.width
      let h = image.extent.height
      func px(_ p: CGPoint) -> CIVector { CIVector(x: p.x * w, y: p.y * h) }
      page = image.applyingFilter(
        "CIPerspectiveCorrection",
        parameters: [
          "inputTopLeft": px(quad.topLeft), "inputTopRight": px(quad.topRight),
          "inputBottomRight": px(quad.bottomRight), "inputBottomLeft": px(quad.bottomLeft),
        ])
      page = page.transformed(by: CGAffineTransform(translationX: -page.extent.minX, y: -page.extent.minY))
    } else if splitSpread {
      // Açık kitapta kenar bulunamazsa bütün fotoğraf kullanılır.
      page = image
    } else {
      return ["paths": [String](), "corners": NSNull(), "ms": elapsed()]
    }

    // Telefon yan tutulduysa (çift sayfada sık) fotoğraftaki yazı yatıktır.
    // Telefon kitabın üstünde yere paralel tutulunca cihaz yönü
    // bilinemediği için yön yazının kendisinden bulunur.
    let (upright, boxes) = uprightByText(page)
    page = upright

    var parts = [page]
    if splitSpread {
      let gutter = findGutter(boxes: boxes)
      let w = page.extent.width
      let h = page.extent.height
      let left = page.cropped(to: CGRect(x: 0, y: 0, width: w * gutter, height: h))
      var right = page.cropped(to: CGRect(x: w * gutter, y: 0, width: w * (1 - gutter), height: h))
      right = right.transformed(by: CGAffineTransform(translationX: -right.extent.minX, y: 0))
      parts = [left, right]
    }

    let context = CIContext()
    var paths: [String] = []
    for part in parts {
      let out = URL(fileURLWithPath: NSTemporaryDirectory())
        .appendingPathComponent("page_\(UUID().uuidString).jpg")
      do {
        try context.writeJPEGRepresentation(
          of: part, to: out, colorSpace: CGColorSpaceCreateDeviceRGB(),
          options: [kCGImageDestinationLossyCompressionQuality as CIImageRepresentationOption: 0.9])
      } catch {
        return FlutterError(code: "write_failed", message: error.localizedDescription, details: nil)
      }
      paths.append(out.path)
    }
    return ["paths": paths, "corners": quad.map(quadToList) ?? NSNull(), "ms": elapsed()]
  }

  /// Yazının yönünü bulup görüntüyü dikleştirir. Vision'ın doğru modu yatık
  /// ya da ters yazıyı da okur ve her satırın köşelerini verir; satırların
  /// sol üst → sağ üst yönü yazının taban çizgisidir. Bu açı en yakın 90
  /// dereceye yuvarlanıp tersine döndürülür. Dik görüntüyü ve (0-1 arası)
  /// metin kutularını döndürür.
  private static func uprightByText(_ image: CIImage) -> (CIImage, [CGRect]) {
    func normalized(_ img: CIImage) -> CIImage {
      img.transformed(by: CGAffineTransform(translationX: -img.extent.minX, y: -img.extent.minY))
    }
    func read(_ img: CIImage) -> [VNRecognizedTextObservation] {
      // Yön ve cilt boşluğu için küçük kopya yeter ve hızlıdır.
      let scale = min(1, 1000 / max(img.extent.width, img.extent.height))
      let small = img.transformed(by: CGAffineTransform(scaleX: scale, y: scale))
      let request = VNRecognizeTextRequest()
      request.recognitionLevel = .accurate
      request.usesLanguageCorrection = false
      try? VNImageRequestHandler(ciImage: small, options: [:]).perform([request])
      return request.results ?? []
    }
    let observations = read(image)
    var dx: CGFloat = 0
    var dy: CGFloat = 0
    for o in observations {
      dx += (o.topRight.x - o.topLeft.x) * image.extent.width
      dy += (o.topRight.y - o.topLeft.y) * image.extent.height
    }
    let quarter = Int((atan2(dy, dx) / (.pi / 2)).rounded())
    if observations.isEmpty || quarter % 4 == 0 {
      return (image, observations.map { $0.boundingBox })
    }
    let rotated = normalized(
      image.transformed(by: CGAffineTransform(rotationAngle: -CGFloat(quarter) * .pi / 2)))
    return (rotated, read(rotated).map { $0.boundingBox })
  }

  /// İki sayfalık görüntüde cilt boşluğunun yatay konumu (0-1). Ortanın
  /// %38-62 aralığında en az yazı satırının kesiştiği dikey çizgi seçilir;
  /// eşitlikte ortaya en yakını.
  private static func findGutter(boxes: [CGRect]) -> CGFloat {
    if boxes.isEmpty { return 0.5 }
    var best: CGFloat = 0.5
    var bestScore = Int.max
    var x: CGFloat = 0.38
    while x <= 0.62 {
      let score = boxes.filter { $0.minX < x && $0.maxX > x }.count
      if score < bestScore || (score == bestScore && abs(x - 0.5) < abs(best - 0.5)) {
        best = x
        bestScore = score
      }
      x += 0.005
    }
    return best
  }
}
