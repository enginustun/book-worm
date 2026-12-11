import CoreImage
import Foundation
import Vision

/// Raf fotoğrafındaki kitap sırtlarını bulur (cihazda, Vision ile).
///
/// 1. Vision yazıyı her yönde okur; dikey satırlar sırt yazısıdır.
/// 2. Sırt kenarları: yazıların yoğun olduğu bant boyunca, yatay renk
///    değişiminin çoğu satırda güçlü olduğu dikey çizgiler. Bir yazının
///    içinden geçen çizgi kenar sayılmaz (aynı sırtta iki sütun olabilir).
/// 3. İki kenar arasında yazı varsa orası bir sırttır; yazısız dar şeritler
///    rengi daha yakın komşu sırta katılır.
/// 4. Üst ve alt kenar: sırt şeridinde yazının üstünde ve altında dikey
///    renk değişiminin en güçlü olduğu satır.
enum ShelfSpineDetector {
  struct Line {
    let text: String
    /// Satırın orta ekseninin yatay aralığı (eğik sırtta geniştir).
    let axis: ClosedRange<CGFloat>
    /// Yazı yüksekliği (piksel; dikey satırda harf boyu yatay ölçülür).
    let size: Double
    let rect: CGRect
  }

  struct Spine {
    /// Sol üstten, 0-1 arası.
    let rect: CGRect
    let lines: [Line]
  }

  /// Analiz kopyasının eni (piksel).
  static let workWidth: CGFloat = 900

  static func detect(image: CIImage, languages: [String]) -> [Spine] {
    let scale = workWidth / image.extent.width
    let small = image.transformed(by: CGAffineTransform(scaleX: scale, y: scale))
    let w = Int(small.extent.width.rounded())
    let h = Int(small.extent.height.rounded())
    guard w > 10, h > 10 else { return [] }

    // Yazı: tam çözünürlükte daha iyi okunur (en fazla 2600 piksel).
    let ocrScale = min(1, 2600 / max(image.extent.width, image.extent.height))
    let ocrImage = image.transformed(by: CGAffineTransform(scaleX: ocrScale, y: ocrScale))
    let request = VNRecognizeTextRequest()
    request.recognitionLevel = .accurate
    request.usesLanguageCorrection = true
    request.recognitionLanguages = languages
    request.minimumTextHeight = 0.008
    try? VNImageRequestHandler(ciImage: ocrImage, options: [:]).perform([request])

    // Dikey satırlar, analiz görüntüsünün pikselinde (sol üstten).
    var lines: [Line] = []
    /// Sırtın üstünde yatay yazılar (yazar adı, cilt numarası): sırta
    /// sonradan eklenir, kenar bulmada kullanılmaz.
    var flat: [Line] = []
    for obs in request.results ?? [] {
      guard let cand = obs.topCandidates(1).first else { continue }
      func px(_ p: CGPoint) -> CGPoint { CGPoint(x: p.x * CGFloat(w), y: (1 - p.y) * CGFloat(h)) }
      let tl = px(obs.topLeft), tr = px(obs.topRight), bl = px(obs.bottomLeft)
      let br = px(obs.bottomRight)
      let midA = (tl.x + bl.x) / 2, midB = (tr.x + br.x) / 2
      let base = CGPoint(x: tr.x - tl.x, y: tr.y - tl.y)
      let size = hypot(tl.x - bl.x, tl.y - bl.y)
      let box = obs.boundingBox
      let rect = CGRect(
        x: box.minX * CGFloat(w), y: (1 - box.maxY) * CGFloat(h),
        width: box.width * CGFloat(w), height: box.height * CGFloat(h))
      let text = cand.string.trimmingCharacters(in: .whitespaces)
      if text.count < 2 { continue }
      guard abs(base.y) > abs(base.x) * 1.5 else {
        if abs(base.x) > abs(base.y) * 1.5 {
          flat.append(Line(
            text: text, axis: rect.minX...rect.maxX, size: Double(size), rect: rect))
        }
        continue
      }
      lines.append(Line(
        text: text, axis: min(midA, midB)...max(midA, midB), size: Double(size), rect: rect))
    }
    if lines.isEmpty { return [] }

    guard let pixels = rgba(small, width: w, height: h) else { return [] }
    func color(_ x: Int, _ y: Int) -> (Int, Int, Int) {
      let i = (y * w + x) * 4
      return (Int(pixels[i]), Int(pixels[i + 1]), Int(pixels[i + 2]))
    }
    func diff(_ a: (Int, Int, Int), _ b: (Int, Int, Int)) -> Int {
      abs(a.0 - b.0) + abs(a.1 - b.1) + abs(a.2 - b.2)
    }

    // Bant: yazıların çoğunun bulunduğu satırlar.
    let tops = lines.map { $0.rect.minY }.sorted()
    let bottoms = lines.map { $0.rect.maxY }.sorted()
    var y0 = Int(tops[tops.count / 4])
    var y1 = Int(bottoms[bottoms.count * 3 / 4])
    if y1 - y0 < 20 { y0 = Int(tops.first!); y1 = Int(bottoms.last!) }
    y0 = max(0, y0); y1 = min(h - 1, y1)

    // Her sütunda güçlü yatay değişimin kesintisiz sürdüğü en uzun satır
    // dizisi (bandın oranı olarak). Kitap kenarı uzun ve kesintisizdir,
    // harf kenarları kısa.
    var strength = [Double](repeating: 0, count: w)
    let threshold = 28
    for x in 2..<(w - 2) {
      var best = 0
      var run = 0
      var miss = 0
      for y in y0...y1 {
        let d = max(
          diff(color(x - 1, y), color(x + 1, y)),
          diff(color(x - 2, y), color(x, y)), diff(color(x, y), color(x + 2, y)))
        if d > threshold {
          run += 1
          miss = 0
          best = max(best, run)
        } else {
          // Tek tük kopukluk (yansıma, gölge) sayılmaz.
          miss += 1
          if miss > 3 { run = 0 }
        }
      }
      strength[x] = Double(best) / Double(max(y1 - y0, 1))
    }
    // Yazının içinden geçen çizgiler kenar olamaz.
    var blocked = [Bool](repeating: false, count: w)
    for l in lines {
      // Harflerin gövdesi: orta eksen ± harf boyunun bir kısmı.
      let half = CGFloat(l.size) * 0.25
      let a = Int(l.axis.lowerBound - half), b = Int(l.axis.upperBound + half)
      if a < b { for x in max(0, a)...min(w - 1, b) { blocked[x] = true } }
    }
    // Tepe noktaları: yerel en büyük, eşik üstü, aralarında en az mesafe.
    let minGap = max(6, w / 70)
    var peaks: [Int] = []
    let order = (0..<w).filter { !blocked[$0] && strength[$0] > 0.35 }
      .sorted { strength[$0] > strength[$1] }
    for x in order where peaks.allSatisfy({ abs($0 - x) >= minGap }) {
      peaks.append(x)
    }
    peaks.sort()

    // Yazı grupları: her satır hangi iki kenar arasında?
    func interval(of x: CGFloat) -> (Int, Int) {
      let left = peaks.last { CGFloat($0) <= x } ?? 0
      let right = peaks.first { CGFloat($0) > x } ?? (w - 1)
      return (left, right)
    }
    var groups: [(Int, Int, [Line])] = []
    for l in lines.sorted(by: { $0.rect.midX < $1.rect.midX }) {
      let (a, b) = interval(of: (l.axis.lowerBound + l.axis.upperBound) / 2)
      if let i = groups.firstIndex(where: { $0.0 == a && $0.1 == b }) {
        groups[i].2.append(l)
      } else {
        groups.append((a, b, [l]))
      }
    }
    groups.sort { $0.0 < $1.0 }
    if groups.isEmpty { return [] }
    // Aynı aralıkta yan yana iki yazı sütunu ve aralarında (zayıf da olsa)
    // kesintisiz bir kenar varsa iki ayrı sırttır (koyu sırtlar yan yana).
    var split: [(Int, Int, [Line])] = []
    for (a, b, ls) in groups {
      var pieces: [(Int, Int, [Line])] = [(a, b, [])]
      let sorted = ls.sorted { $0.axis.lowerBound < $1.axis.lowerBound }
      for l in sorted {
        var last = pieces.removeLast()
        if let prev = last.2.max(by: { $0.axis.upperBound < $1.axis.upperBound }) {
          let from = Int(prev.axis.upperBound + CGFloat(prev.size) * 0.2)
          let to = Int(l.axis.lowerBound - CGFloat(l.size) * 0.2)
          if to - from >= 2,
            let cut = (from...to).max(by: { strength[$0] < strength[$1] }),
            strength[cut] > 0.2
          {
            pieces.append((last.0, cut, last.2))
            last = (cut, last.1, [])
          }
        }
        last.2.append(l)
        pieces.append(last)
      }
      split.append(contentsOf: pieces.filter { !$0.2.isEmpty })
    }
    groups = split
    // Yazısız dar şeritleri (aynı sırtın renk bandı) komşuya kat.
    let widths = groups.map { $0.1 - $0.0 }.sorted()
    let median = widths[widths.count / 2]
    func meanColor(_ a: Int, _ b: Int) -> (Int, Int, Int) {
      var r = 0, g = 0, bl = 0, n = 0
      for x in stride(from: max(0, a + 1), to: min(w, b), by: 1) {
        for y in stride(from: y0, through: y1, by: 4) {
          let c = color(x, y); r += c.0; g += c.1; bl += c.2; n += 1
        }
      }
      n = max(n, 1)
      return (r / n, g / n, bl / n)
    }
    for i in 0..<groups.count {
      // Solundaki yazısız şerit.
      let prevEnd = i == 0 ? nil : groups[i - 1].1
      if let gapStart = peaks.last(where: { $0 < groups[i].0 }), gapStart != prevEnd,
        groups[i].0 - gapStart < median / 2
      {
        let gap = meanColor(gapStart, groups[i].0)
        if diff(gap, meanColor(groups[i].0, groups[i].1)) < 120 { groups[i].0 = gapStart }
      }
      let nextStart = i == groups.count - 1 ? nil : groups[i + 1].0
      if let gapEnd = peaks.first(where: { $0 > groups[i].1 }), gapEnd != nextStart,
        gapEnd - groups[i].1 < median / 2
      {
        let gap = meanColor(groups[i].1, gapEnd)
        if diff(gap, meanColor(groups[i].0, groups[i].1)) < 120 { groups[i].1 = gapEnd }
      }
    }

    // Üst ve alt kenar: kitabın üstündeki duvar ve altındaki raf tahtası
    // her sütunda yazıların çok üstünde / altında örneklenir; şeridin
    // satır rengi o arka plana dönünce kitap biter.
    let minTop = Int(lines.map { $0.rect.minY }.min()!)
    let maxBottom = Int(lines.map { $0.rect.maxY }.max()!)
    let refTop = max(0, minTop - h * 15 / 100)
    let refBottom = min(h - 1, maxBottom + h * 10 / 100)
    var found: [(Int, Int, [Line], Int, Int, Int, Int)] = []
    for (a, b, ls) in groups {
      let inset = max(1, (b - a) / 5)
      let xa = a + inset, xb = b - inset
      guard xb > xa else { continue }
      func rowColor(_ y: Int) -> (Int, Int, Int) {
        var r = 0, g = 0, bl = 0
        for x in xa..<xb { let c = color(x, y); r += c.0; g += c.1; bl += c.2 }
        let n = xb - xa
        return (r / n, g / n, bl / n)
      }
      let textTop = Int(ls.map { $0.rect.minY }.min()!)
      let textBottom = Int(ls.map { $0.rect.maxY }.max()!)
      let topBg = rowColor(refTop)
      let bottomBg = rowColor(refBottom)
      /// [from]'dan [step] yönünde, art arda 3 satır arka plana benzeyene dek.
      func edge(from: Int, to: Int, step: Int, bg: (Int, Int, Int)) -> Int {
        var y = from
        var run = 0
        while y != to {
          if diff(rowColor(y), bg) < 50 {
            run += 1
            if run == 3 { return y - step * 3 }
          } else {
            run = 0
          }
          y += step
        }
        return to
      }
      let top = edge(from: textTop, to: refTop, step: -1, bg: topBg)
      let bottom = edge(from: textBottom, to: refBottom, step: 1, bg: bottomBg)
      found.append((a, b, ls, top, bottom, xa, xb))
    }
    // Kitaplar aynı rafa basar: alt kenar ortak raf çizgisinin yakınında,
    // orada dikey renk değişiminin en güçlü olduğu satırdır (beyaz sırt
    // beyaz rafla karışsa da, kitabın gölgesi taşsa da).
    var spines: [Spine] = []
    guard !found.isEmpty else { return [] }
    let shelfLine = found.map { $0.4 }.sorted()[found.count / 2]
    for (a, b, ls, top, _, xa, xb) in found {
      func rowEdge(_ y: Int) -> Int {
        guard y >= 2, y < h - 2 else { return 0 }
        var sum = 0
        for x in xa..<xb { sum += diff(color(x, y - 2), color(x, y + 2)) }
        return sum / max(xb - xa, 1)
      }
      let textBottom = Int(ls.map { $0.rect.maxY }.max()!)
      let lo = max(textBottom, shelfLine - h * 5 / 100)
      let hi = min(h - 3, shelfLine + h / 100)
      let bottom = lo < hi ? (lo...hi).max { rowEdge($0) < rowEdge($1) }! : shelfLine
      // Üst: arka plan eşleşmesi gölgede erken bitmeyebilir; bulunan yer ile
      // yazının üstü arasında güçlü bir yatay kenarın en üstteki.
      let textTop = Int(ls.map { $0.rect.minY }.min()!)
      var top = top
      let tLo = max(2, top - h / 100), tHi = textTop - h / 100
      if tLo < tHi {
        let edges = (tLo...tHi).map { ($0, rowEdge($0)) }
        let peak = edges.map { $0.1 }.max() ?? 0
        if peak > 40, let first = edges.first(where: { $0.1 >= peak * 6 / 10 }) {
          top = first.0
        }
      }
      let rect = CGRect(
        x: CGFloat(a) / CGFloat(w), y: CGFloat(top) / CGFloat(h),
        width: CGFloat(b - a) / CGFloat(w), height: CGFloat(bottom - top) / CGFloat(h))
      let inside = flat.filter {
        $0.rect.midX > CGFloat(a) && $0.rect.midX < CGFloat(b)
          && $0.rect.midY > CGFloat(top) && $0.rect.midY < CGFloat(bottom)
      }
      let ordered = (ls + inside).sorted {
        ($0.rect.minY, $0.rect.minX) < ($1.rect.minY, $1.rect.minX)
      }
      spines.append(Spine(rect: rect, lines: ordered))
    }
    return spines
  }

  private static func rgba(_ image: CIImage, width: Int, height: Int) -> [UInt8]? {
    var data = [UInt8](repeating: 0, count: width * height * 4)
    let context = CIContext(options: [.workingColorSpace: NSNull()])
    // render(toBitmap:) ilk satıra görüntünün üstünü yazar.
    context.render(
      image, toBitmap: &data, rowBytes: width * 4,
      bounds: CGRect(x: 0, y: 0, width: width, height: height),
      format: .RGBA8, colorSpace: CGColorSpaceCreateDeviceRGB())
    return data
  }
}
