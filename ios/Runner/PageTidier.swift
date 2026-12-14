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
    /// Dörtgenin düzlendiği yer; düzleştirme yoksa tuvalde `target`.
    var base: CGRect
    /// Sayfanın tuvalde göründüğü yer.
    var target: CGRect
    /// Kıvrık satırları düzleştiren kaydırma ızgarası.
    var warp: Warp?
    var feather: CGFloat
    /// Satır yüksekliği.
    var line: CGFloat
    /// Tuvalde, satır aralarındaki yazısız şeritler.
    var paper: [CGRect]
    /// Fotoğrafta, yazının dışında kalan büyük boşluklar.
    var checks: [CGRect]
  }

  /// Tuvaldeki (i × step, j × step) noktasının `base` düzlemindeki kaynağına
  /// uzaklığı: dx, dy; satır satır.
  struct Warp {
    var step: CGFloat
    var columns: Int
    var rows: Int
    var offsets: [Float]
  }

  enum Failure: Error { case unreadable, writeFailed, noKernel }

  private static let context = CIContext()
  private static let rgb = CGColorSpace(name: CGColorSpace.sRGB)!

  /// Düzenlenmiş sayfayı `output` yoluna yazar. Yazının dışında resim varsa
  /// yazmadan false döner; kırpmak resmi keserdi.
  static func render(path: String, output: String, plan: Plan) throws -> Bool {
    let image = try open(path)
    let h = image.extent.height
    let canvasHeight = CGFloat(plan.height)
    let target = flip(plan.target, canvasHeight)
    var page = try flatten(image, source: plan.source, to: plan.base.size)
    let canvas = CGRect(x: 0, y: 0, width: plan.width, height: plan.height)
    if let warp = plan.warp {
      page = try straighten(page, base: plan.base, warp: warp, canvas: canvas).cropped(to: target)
    } else {
      page = page.transformed(by: CGAffineTransform(translationX: target.minX, y: target.minY))
    }

    let strips = plan.paper.map { flip($0, canvasHeight) }
    guard let paper = paperColor(of: page, strips: strips)
    else { throw Failure.unreadable }
    for check in plan.checks where hasPicture(image, in: flip(check, h), paper: paper) {
      return false
    }

    func sheet(_ c: [CGFloat]) -> CIImage {
      CIImage(color: CIColor(red: c[0], green: c[1], blue: c[2], colorSpace: rgb)!)
        .cropped(to: canvas)
    }
    // Fotoğrafın dışı siyah sayılır: en parlak süzgeci onu görmez, kenardaki
    // gölge kendi kâğıdına göre düzelir.
    let dark = CIImage(color: CIColor(red: 0, green: 0, blue: 0)).cropped(to: target)
    let lit = evenLight(page.composited(over: dark), paper: sheet(paper), line: plan.line)
    // Çerçeve, ışığı düzeltilmiş sayfanın kenarlarındaki kâğıdın rengini
    // alır ki birleşme yeri görünmesin.
    let rim = target.insetBy(dx: plan.line * 0.2, dy: plan.line * 0.2)
    let band = plan.line * 0.3
    let edges = [
      rim.divided(atDistance: band, from: .minXEdge).slice,
      rim.divided(atDistance: band, from: .maxXEdge).slice,
      rim.divided(atDistance: band, from: .minYEdge).slice,
      rim.divided(atDistance: band, from: .maxYEdge).slice,
    ]
    let background = sheet(paperColor(of: lit, strips: edges, share: 0.7) ?? paper)
    // Fotoğrafın kenarındaki koyu çizgi kalmasın diye sınır biraz içeriden.
    let inside = page.composited(over: CIImage(color: .clear).cropped(to: target))
      .clampedToExtent()
      .applyingFilter("CIMorphologyMinimum", parameters: [kCIInputRadiusKey: 3])
      .applyingGaussianBlur(sigma: 1.5).cropped(to: target)
    // Kenar kâğıt rengine yumuşak karışsın; geçiş yazıya kadar gelmez.
    let sigma = plan.feather / 5
    let mask = CIImage(color: .white)
      .cropped(to: target.insetBy(dx: plan.feather * 0.7, dy: plan.feather * 0.7))
      .composited(over: CIImage(color: .black).cropped(to: canvas))
      .clampedToExtent()
      .applyingGaussianBlur(sigma: sigma)
      .cropped(to: canvas)
    let result = lit
      .applyingFilter(
        "CIBlendWithAlphaMask",
        parameters: [kCIInputBackgroundImageKey: background, kCIInputMaskImageKey: inside]
      )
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

  private static func open(_ path: String) throws -> CIImage {
    guard
      let loaded = CIImage(
        contentsOf: URL(fileURLWithPath: path), options: [.applyOrientationProperty: true])
    else { throw Failure.unreadable }
    return loaded.transformed(
      by: CGAffineTransform(translationX: -loaded.extent.minX, y: -loaded.extent.minY))
  }

  /// Fotoğraftaki dörtgeni `size` boyunda dikdörtgen yapar (sol alt 0,0).
  private static func flatten(_ image: CIImage, source: [CGPoint], to size: CGSize) throws
    -> CIImage
  {
    let h = image.extent.height
    func px(_ p: CGPoint) -> CIVector { CIVector(x: p.x, y: h - p.y) }
    // Süzgeç, köşeleri fotoğrafın dışında kalan dörtgeni kırpar; dışarısı
    // saydam eklenir ki sonuç tam istenen dörtgen olsun.
    let xs = source.map(\.x)
    let ys = source.map { h - $0.y }
    let around = CGRect(
      x: xs.min()!, y: ys.min()!, width: xs.max()! - xs.min()!, height: ys.max()! - ys.min()!
    ).insetBy(dx: -2, dy: -2).integral.union(image.extent)
    let page = image.composited(over: CIImage(color: .clear).cropped(to: around)).applyingFilter(
      "CIPerspectiveCorrection",
      parameters: [
        "inputTopLeft": px(source[0]), "inputTopRight": px(source[1]),
        "inputBottomRight": px(source[2]), "inputBottomLeft": px(source[3]),
      ])
    guard page.extent.width > 1, page.extent.height > 1 else { throw Failure.unreadable }
    return page
      .transformed(by: CGAffineTransform(translationX: -page.extent.minX, y: -page.extent.minY))
      .transformed(
        by: CGAffineTransform(
          scaleX: size.width / page.extent.width, y: size.height / page.extent.height),
        highQualityDownsample: true)
  }

  /// Dörtgenin düzlenmiş gri kopyası, satır satır, yukarıdan aşağı. Dart
  /// satırların kıvrımını bununla ölçer (`page_dewarp.dart`).
  static func gray(path: String, source: [CGPoint], width: Int, height: Int) throws -> Data {
    let size = CGRect(x: 0, y: 0, width: width, height: height)
    let page = try flatten(open(path), source: source, to: size.size)
      .composited(over: CIImage(color: .white).cropped(to: size))
    var data = Data(count: width * height)
    data.withUnsafeMutableBytes {
      context.render(
        page, toBitmap: $0.baseAddress!, rowBytes: width, bounds: size, format: .L8,
        colorSpace: CGColorSpace(name: CGColorSpace.genericGrayGamma2_2)!)
    }
    return data
  }

  /// Izgaradaki kaymalarla görüntüyü yeniden örnekler (Catmull-Rom; harf
  /// kenarları yumuşamasın).
  private static let warpKernel: CIKernel? = {
    let code = """
      #include <CoreImage/CoreImage.h>
      using namespace metal;
      static float4 weights(float t) {
        float t2 = t * t, t3 = t2 * t;
        return float4(-t3 + 2 * t2 - t, 3 * t3 - 5 * t2 + 2, -3 * t3 + 4 * t2 + t, t3 - t2) * 0.5;
      }
      [[ stitchable ]] float4 straighten(
        coreimage::sampler page, coreimage::sampler grid,
        float step, float canvasHeight, float baseHeight, coreimage::destination dest)
      {
        float2 p = float2(dest.coord().x, canvasHeight - dest.coord().y);
        float2 node = p / step;
        float2 cell = floor(node);
        float2 f = node - cell;
        #define AT(i, j) grid.sample(grid.transform(cell + float2(i, j) + 0.5)).xy
        float2 d = mix(mix(AT(0, 0), AT(1, 0), f.x), mix(AT(0, 1), AT(1, 1), f.x), f.y);
        float2 from = p + d;
        from.y = baseHeight - from.y;
        float2 corner = floor(from - 0.5);
        float2 t = from - 0.5 - corner;
        float4 wx = weights(t.x), wy = weights(t.y);
        float4 sum = 0;
        for (int j = 0; j < 4; j++)
          for (int i = 0; i < 4; i++)
            sum += page.sample(page.transform(corner + float2(i, j) + 0.5)) * wx[i] * wy[j];
        // Fotoğrafın dışı saydamdır; kenarda yarı saydam kalmasın.
        return sum.a < 0.99 ? float4(0) : float4(clamp(sum.rgb, 0.0, 1.0), 1);
      }
      """
    return try? CIKernel.kernels(withMetalString: code).first
  }()

  private static func straighten(_ page: CIImage, base: CGRect, warp: Warp, canvas: CGRect) throws
    -> CIImage
  {
    guard let kernel = warpKernel else { throw Failure.noKernel }
    // Izgaranın ilk satırı bellekte ilk satırdır; CIImage'da en üstte kalır,
    // bu yüzden satırlar ters konur ki y, ızgaradaki satır olsun.
    var cells = [Float](repeating: 0, count: warp.columns * warp.rows * 4)
    for j in 0..<warp.rows {
      let to = (warp.rows - 1 - j) * warp.columns
      for i in 0..<warp.columns {
        cells[(to + i) * 4] = warp.offsets[(j * warp.columns + i) * 2]
        cells[(to + i) * 4 + 1] = warp.offsets[(j * warp.columns + i) * 2 + 1]
        cells[(to + i) * 4 + 3] = 1
      }
    }
    let grid = CIImage(
      bitmapData: cells.withUnsafeBufferPointer { Data(buffer: $0) },
      bytesPerRow: warp.columns * 16,
      size: CGSize(width: warp.columns, height: warp.rows), format: .RGBAf, colorSpace: nil)
    guard
      let out = kernel.apply(
        extent: canvas,
        roiCallback: { index, _ in index == 0 ? page.extent : grid.extent },
        arguments: [page, grid, warp.step, canvas.height, base.height])
    else { throw Failure.noKernel }
    return out
  }

  /// Sayfadaki ışık farkını (cilt gölgesi, telefonun gölgesi) giderir:
  /// yerel kâğıt tonu her yerde `paper` olur, böylece çerçeveyle sayfa
  /// arasında iz kalmaz. Yerel kâğıt, en parlak süzgeci ve bulanıklıkla
  /// bulunur. Pencere dar ve uzundur: her sütunda satır arasını görür (harf
  /// silinir) ama cilde doğru hızla koyulaşan gölgeyi izler.
  private static func evenLight(_ page: CIImage, paper: CIImage, line: CGFloat) -> CIImage {
    let area = page.extent
    let step: CGFloat = 4
    func odd(_ v: CGFloat) -> Int { max(1, Int(v / step / 2)) * 2 + 1 }
    let local = page
      .clampedToExtent()
      .transformed(by: CGAffineTransform(scaleX: 1 / step, y: 1 / step))
      .applyingFilter(
        "CIMorphologyRectangleMaximum",
        parameters: ["inputWidth": odd(line * 0.3), "inputHeight": odd(line * 2.2)])
      .applyingGaussianBlur(sigma: line * 0.15 / step)
      .transformed(by: CGAffineTransform(scaleX: step, y: step))
      .cropped(to: area)
      // Koyu yer (masa, parmak) kâğıt gibi parlatılmasın.
      .applyingFilter(
        "CIColorClamp",
        parameters: ["inputMinComponents": CIVector(x: 0.04, y: 0.04, z: 0.04, w: 0)])
    // Bölme süzgeci arkadakini öndekine böler: sayfa / yerel kâğıt.
    return local
      .applyingFilter("CIDivideBlendMode", parameters: [kCIInputBackgroundImageKey: page])
      .applyingFilter("CIMultiplyCompositing", parameters: [kCIInputBackgroundImageKey: paper])
      .cropped(to: area)
  }

  /// Dart'tan gelen x, y dizisi.
  static func points(_ v: [Double]) -> [CGPoint] {
    stride(from: 0, to: v.count, by: 2).map { CGPoint(x: v[$0], y: v[$0 + 1]) }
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
      let base = (map["base"] as? [Double]).flatMap(rect),
      let target = (map["target"] as? [Double]).flatMap(rect),
      let feather = map["feather"] as? Double, let line = map["line"] as? Double,
      let paper = map["paper"] as? [[Double]], let checks = map["checks"] as? [[Double]]
    else { return nil }
    var warp: PageTidier.Warp?
    if let w = map["warp"] as? [String: Any] {
      guard let step = w["step"] as? Int, let columns = w["columns"] as? Int,
        let rows = w["rows"] as? Int, let offsets = w["offsets"] as? [Double],
        offsets.count == columns * rows * 2
      else { return nil }
      warp = .init(step: CGFloat(step), columns: columns, rows: rows, offsets: offsets.map(Float.init))
    }
    self.init(
      width: width, height: height,
      source: PageTidier.points(source),
      base: base, target: target, warp: warp, feather: feather, line: line,
      paper: paper.compactMap(rect), checks: checks.compactMap(rect))
  }
}
