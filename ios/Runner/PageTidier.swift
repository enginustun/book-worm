import CoreImage
import Foundation
import ImageIO

/// Sayfa düzenlemenin görüntü kısmı: verilen dörtgeni düz dikdörtgene
/// çevirip kâğıt rengi tuvale yerleştirir. Nereye geleceğini Dart hesaplar
/// (`page_tidy.dart`). Konumlar piksel, sol üstten.
/// Mac'te denemek: scripts/tidy_page/run.sh
enum PageTidier {
  struct Plan {
    var width: Int
    var height: Int
    /// Fotoğraftaki dört köşe: sol üst, sağ üst, sağ alt, sol alt.
    var source: [CGPoint]
    /// Dörtgenin tuvaldeki yeri.
    var target: CGRect
    var feather: CGFloat
    /// Tuvalde, satır aralarındaki yazısız şeritler.
    var paper: [CGRect]
    /// Fotoğrafta, yazının dışında kalan büyük boşluklar.
    var checks: [CGRect]
  }

  enum Failure: Error { case unreadable, writeFailed }

  private static let context = CIContext()
  private static let rgb = CGColorSpace(name: CGColorSpace.sRGB)!

  /// Düzenlenmiş sayfayı `output` yoluna yazar. Yazının dışında resim varsa
  /// yazmadan false döner; kırpmak resmi keserdi.
  static func render(path: String, output: String, plan: Plan) throws -> Bool {
    guard
      let loaded = CIImage(
        contentsOf: URL(fileURLWithPath: path), options: [.applyOrientationProperty: true])
    else { throw Failure.unreadable }
    let image = loaded.transformed(
      by: CGAffineTransform(translationX: -loaded.extent.minX, y: -loaded.extent.minY))
    let h = image.extent.height
    func px(_ p: CGPoint) -> CIVector { CIVector(x: p.x, y: h - p.y) }
    var page = image.applyingFilter(
      "CIPerspectiveCorrection",
      parameters: [
        "inputTopLeft": px(plan.source[0]), "inputTopRight": px(plan.source[1]),
        "inputBottomRight": px(plan.source[2]), "inputBottomLeft": px(plan.source[3]),
      ])
    guard page.extent.width > 1, page.extent.height > 1 else { throw Failure.unreadable }
    let canvasHeight = CGFloat(plan.height)
    let target = flip(plan.target, canvasHeight)
    page = page.transformed(by: CGAffineTransform(translationX: -page.extent.minX, y: -page.extent.minY))
    page = page.transformed(
      by: CGAffineTransform(
        scaleX: target.width / page.extent.width, y: target.height / page.extent.height),
      highQualityDownsample: true)
    page = page.transformed(by: CGAffineTransform(translationX: target.minX, y: target.minY))

    let strips = plan.paper.map { flip($0, canvasHeight) }
    guard let paper = paperColor(of: page, strips: strips)
    else { throw Failure.unreadable }
    for check in plan.checks where hasPicture(image, in: flip(check, h), paper: paper) {
      return false
    }

    let canvas = CGRect(x: 0, y: 0, width: plan.width, height: plan.height)
    func sheet(_ c: [CGFloat]) -> CIImage {
      CIImage(color: CIColor(red: c[0], green: c[1], blue: c[2], colorSpace: rgb)!)
        .cropped(to: canvas)
    }
    let lit = evenLight(page, paper: sheet(paper), radius: plan.feather * 2)
    // Çerçeve, ışığı düzeltilmiş kâğıdın rengini alır ki birleşme yeri
    // görünmesin.
    let background = sheet(paperColor(of: lit, strips: strips, share: 1) ?? paper)
    // Kenar kâğıt rengine yumuşak karışsın; geçiş yazıya kadar gelmez.
    let sigma = plan.feather / 4
    let mask = CIImage(color: .white)
      .cropped(to: target.insetBy(dx: plan.feather / 2, dy: plan.feather / 2))
      .composited(over: CIImage(color: .black).cropped(to: canvas))
      .clampedToExtent()
      .applyingGaussianBlur(sigma: sigma)
      .cropped(to: canvas)
    // Fotoğrafın dışında kalan yer de kâğıt rengi olur.
    let result = lit
      .composited(over: background)
      .applyingFilter(
      "CIBlendWithMask",
      parameters: [kCIInputBackgroundImageKey: background, kCIInputMaskImageKey: mask]
    ).cropped(to: canvas)
    do {
      try context.writeJPEGRepresentation(
        of: result.settingProperties([
          // Zaten küçük ve sıkıştırılmış; PageImageCompressor bir daha ellemesin.
          kCGImagePropertyTIFFDictionary: [
            kCGImagePropertyTIFFSoftware: PageImageCompressor.marker
          ]
        ]), to: URL(fileURLWithPath: output), colorSpace: rgb,
        options: [kCGImageDestinationLossyCompressionQuality as CIImageRepresentationOption: 0.72])
    } catch {
      try? FileManager.default.removeItem(atPath: output)
      throw Failure.writeFailed
    }
    return true
  }

  /// Sayfadaki ışık farkını (cilt gölgesi, telefonun gölgesi) giderir:
  /// yerel kâğıt tonu her yerde `paper` olur, böylece çerçeveyle sayfa
  /// arasında iz kalmaz. Yerel kâğıt, harfler silinecek kadar geniş bir
  /// en parlak süzgeci ve bulanıklıkla bulunur.
  private static func evenLight(_ page: CIImage, paper: CIImage, radius: CGFloat) -> CIImage {
    let area = page.extent
    let step: CGFloat = 8
    let local = page
      .clampedToExtent()
      .transformed(by: CGAffineTransform(scaleX: 1 / step, y: 1 / step))
      .applyingFilter("CIMorphologyMaximum", parameters: [kCIInputRadiusKey: radius / step])
      .applyingGaussianBlur(sigma: radius / step)
      .transformed(by: CGAffineTransform(scaleX: step, y: step))
      .cropped(to: area)
      // Koyu yer (masa, parmak) kâğıt gibi parlatılmasın.
      .applyingFilter(
        "CIColorClamp",
        parameters: ["inputMinComponents": CIVector(x: 0.12, y: 0.12, z: 0.12, w: 0)])
    // Bölme süzgeci arkadakini öndekine böler: sayfa / yerel kâğıt.
    return local
      .applyingFilter("CIDivideBlendMode", parameters: [kCIInputBackgroundImageKey: page])
      .applyingFilter("CIMultiplyCompositing", parameters: [kCIInputBackgroundImageKey: paper])
      .cropped(to: area)
  }

  private static func flip(_ r: CGRect, _ height: CGFloat) -> CGRect {
    CGRect(x: r.minX, y: height - r.maxY, width: r.width, height: r.height)
  }

  /// Satır aralarındaki en parlak yarının ortancası: gölge ve mürekkep
  /// karışmaz.
  private static func paperColor(
    of page: CIImage, strips: [CGRect], share: Double = 0.5
  ) -> [CGFloat]? {
    var samples: [[UInt8]] = []
    for strip in strips {
      let area = strip.intersection(page.extent).integral
      guard area.width >= 4, area.height >= 1 else { continue }
      samples += pixels(page, area, maxSide: 80)
    }
    return brightPaper(samples, share: share)
  }

  /// En parlak `share` payının kanal kanal ortancası.
  static func brightPaper(_ samples: [[UInt8]], share: Double) -> [CGFloat]? {
    guard !samples.isEmpty else { return nil }
    let bright = samples.sorted { luma($0) > luma($1) }.prefix(
      max(1, Int(Double(samples.count) * share)))
    return (0..<3).map { c in
      let values = bright.map { $0[c] }.sorted()
      return CGFloat(values[values.count / 2]) / 255
    }
  }

  /// Boşlukta kâğıttan belirgin farklı çok nokta varsa resim sayılır.
  private static func hasPicture(_ image: CIImage, in area: CGRect, paper: [CGFloat]) -> Bool {
    let region = area.intersection(image.extent).integral
    guard region.width >= 8, region.height >= 8 else { return false }
    let points = pixels(image, region, maxSide: 200)
    let levels = points.map(luma).sorted()
    // Sayfanın o bölümü gölgede olabilir: boşluğun kendi kâğıdına göre bak.
    let base = levels[levels.count * 3 / 4]
    let dark = levels.filter { $0 < base * 0.72 }.count
    return Double(dark) / Double(levels.count) > 0.06
  }

  private static func luma(_ p: [UInt8]) -> Double {
    0.299 * Double(p[0]) + 0.587 * Double(p[1]) + 0.114 * Double(p[2])
  }

  /// Bölgenin en çok `maxSide` noktalık örneği (RGB).
  private static func pixels(_ image: CIImage, _ area: CGRect, maxSide: CGFloat) -> [[UInt8]] {
    let step = max(1, max(area.width, area.height) / maxSide)
    let cut = image.cropped(to: area)
      .transformed(by: CGAffineTransform(translationX: -area.minX, y: -area.minY))
      .transformed(by: CGAffineTransform(scaleX: 1 / step, y: 1 / step))
    let w = max(1, Int(area.width / step))
    let h = max(1, Int(area.height / step))
    var data = [UInt8](repeating: 0, count: w * h * 4)
    context.render(
      cut, toBitmap: &data, rowBytes: w * 4, bounds: CGRect(x: 0, y: 0, width: w, height: h),
      format: .RGBA8, colorSpace: rgb)
    return stride(from: 0, to: data.count, by: 4).compactMap {
      data[$0 + 3] > 250 ? [data[$0], data[$0 + 1], data[$0 + 2]] : nil
    }
  }
}

extension PageTidier.Plan {
  /// Dart'tan gelen harita.
  init?(_ map: [String: Any]) {
    func rect(_ v: [Double]) -> CGRect? {
      v.count == 4 ? CGRect(x: v[0], y: v[1], width: v[2] - v[0], height: v[3] - v[1]) : nil
    }
    guard let width = map["width"] as? Int, let height = map["height"] as? Int,
      let source = map["source"] as? [Double], source.count == 8,
      let target = (map["target"] as? [Double]).flatMap(rect),
      let feather = map["feather"] as? Double,
      let paper = map["paper"] as? [[Double]], let checks = map["checks"] as? [[Double]]
    else { return nil }
    self.init(
      width: width, height: height,
      source: stride(from: 0, to: 8, by: 2).map { CGPoint(x: source[$0], y: source[$0 + 1]) },
      target: target, feather: feather,
      paper: paper.compactMap(rect), checks: checks.compactMap(rect))
  }
}
