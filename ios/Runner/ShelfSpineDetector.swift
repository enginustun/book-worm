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
    /// Satırın yönü: dx/dy (dikey yazıda sırtın eğimi).
    let slope: CGFloat
  }

  struct Spine {
    /// Sol üstten, 0-1 arası (köşeleri çevreleyen dikdörtgen).
    let rect: CGRect
    /// Eğik sırtın köşeleri, 0-1 arası: sol üst, sağ üst, sağ alt, sol alt.
    let corners: [CGPoint]
    let lines: [Line]
  }

  /// Analiz kopyasının eni (piksel).
  static let workWidth: CGFloat = 900

  static func detect(image: CIImage, languages: [String]) -> [Spine] {
    let scale = workWidth / image.extent.width
    let small = image.transformed(by: CGAffineTransform(scaleX: scale, y: scale))
    let w0 = Int(small.extent.width.rounded())
    let h0 = Int(small.extent.height.rounded())
    guard w0 > 10, h0 > 10, let pixels0 = rgba(small, width: w0, height: h0) else { return [] }

    // Yazı: tam çözünürlükte daha iyi okunur (en fazla 2600 piksel).
    let ocrScale = min(1, 2600 / max(image.extent.width, image.extent.height))
    let ocrImage = image.transformed(by: CGAffineTransform(scaleX: ocrScale, y: ocrScale))
    let request = VNRecognizeTextRequest()
    request.recognitionLevel = .accurate
    request.usesLanguageCorrection = true
    request.recognitionLanguages = languages
    request.minimumTextHeight = 0.008
    try? VNImageRequestHandler(ciImage: ocrImage, options: [:]).perform([request])

    // Fotoğraf yatık çekilmiş olabilir (her iki yöne): dikey yazıların
    // ortanca eğiminden fotoğrafın açısı bulunur, analiz görüntüsü o açıyla
    // döndürülüp sırtlar dikleştirilir; bulunan köşeler geri döndürülür.
    // Her sırtın kendi eğimi ayrıca aranır (bkz. refine).
    struct Obs {
      let text: String
      let tl: CGPoint, tr: CGPoint, bl: CGPoint, br: CGPoint
    }
    var observations: [Obs] = []
    for obs in request.results ?? [] {
      guard let cand = obs.topCandidates(1).first else { continue }
      let text = cand.string.trimmingCharacters(in: .whitespaces)
      if text.count < 2 { continue }
      func px(_ p: CGPoint) -> CGPoint { CGPoint(x: p.x * CGFloat(w0), y: (1 - p.y) * CGFloat(h0)) }
      observations.append(Obs(
        text: text, tl: px(obs.topLeft), tr: px(obs.topRight), bl: px(obs.bottomLeft),
        br: px(obs.bottomRight)))
    }
    let tilts = observations.compactMap { o -> CGFloat? in
      let dx = o.tr.x - o.tl.x, dy = o.tr.y - o.tl.y
      return abs(dy) > abs(dx) * 1.5 ? dx / dy : nil
    }.sorted()
    guard !tilts.isEmpty else { return [] }
    let angle = atan(tilts[tilts.count / 2])
    let rotate = abs(angle) > 0.01
    let cosA = cos(angle), sinA = sin(angle)
    let c0 = CGPoint(x: CGFloat(w0) / 2, y: CGFloat(h0) / 2)
    let w = rotate ? Int(abs(CGFloat(w0) * cosA) + abs(CGFloat(h0) * sinA)) : w0
    let h = rotate ? Int(abs(CGFloat(w0) * sinA) + abs(CGFloat(h0) * cosA)) : h0
    let c1 = CGPoint(x: CGFloat(w) / 2, y: CGFloat(h) / 2)
    /// Özgün → döndürülmüş (sol üstten piksel).
    func forward(_ p: CGPoint) -> CGPoint {
      guard rotate else { return p }
      let x = p.x - c0.x, y = p.y - c0.y
      return CGPoint(x: x * cosA - y * sinA + c1.x, y: x * sinA + y * cosA + c1.y)
    }
    /// Döndürülmüş → özgün.
    func back(_ q: CGPoint) -> CGPoint {
      guard rotate else { return q }
      let x = q.x - c1.x, y = q.y - c1.y
      return CGPoint(x: x * cosA + y * sinA + c0.x, y: -x * sinA + y * cosA + c0.y)
    }
    var pixels = pixels0
    if rotate {
      // Dışarıda kalan yerlere en yakın kenar pikseli (yapay kenar olmasın).
      pixels = [UInt8](repeating: 0, count: w * h * 4)
      for y in 0..<h {
        for x in 0..<w {
          let p = back(CGPoint(x: x, y: y))
          let sx = min(max(Int(p.x), 0), w0 - 1), sy = min(max(Int(p.y), 0), h0 - 1)
          let s = (sy * w0 + sx) * 4, d = (y * w + x) * 4
          pixels[d] = pixels0[s]; pixels[d + 1] = pixels0[s + 1]; pixels[d + 2] = pixels0[s + 2]
        }
      }
    }

    // Dikey satırlar, analiz görüntüsünün pikselinde (sol üstten).
    var lines: [Line] = []
    /// Sırtın üstünde yatay yazılar (yazar adı, cilt numarası): sırta
    /// sonradan eklenir, kenar bulmada kullanılmaz.
    var flat: [Line] = []
    for o in observations {
      var (tl, tr, bl, br) = (forward(o.tl), forward(o.tr), forward(o.bl), forward(o.br))
      // Vision eğik bir satırı bazen dik bir kutuyla verir (yönü belirsiz).
      // Uzun ve ince kutu dikey satırdır: fotoğrafın açısıyla eğik bir
      // şerit kabul edilir, döndürülmüş görüntüde dikey olur.
      let ox = [o.tl.x, o.tr.x, o.bl.x, o.br.x], oy = [o.tl.y, o.tr.y, o.bl.y, o.br.y]
      let bw = ox.max()! - ox.min()!, bh = oy.max()! - oy.min()!
      let ownDx = o.tr.x - o.tl.x, ownDy = o.tr.y - o.tl.y
      let axisAligned = abs(ownDx) < 0.5 || abs(ownDy) < 0.5
      if rotate, axisAligned, bh > bw * 1.5 {
        let s = abs(sinA), c = cosA
        let cos2 = c * c - s * s
        let length = max(bh * 0.5, (bh * c - bw * s) / cos2)
        let thick = max(4, (bw * c - bh * s) / cos2)
        let mid = forward(CGPoint(x: (ox.max()! + ox.min()!) / 2, y: (oy.max()! + oy.min()!) / 2))
        tl = CGPoint(x: mid.x + thick / 2, y: mid.y - length / 2)
        tr = CGPoint(x: mid.x + thick / 2, y: mid.y + length / 2)
        bl = CGPoint(x: mid.x - thick / 2, y: mid.y - length / 2)
        br = CGPoint(x: mid.x - thick / 2, y: mid.y + length / 2)
      }
      let midA = (tl.x + bl.x) / 2, midB = (tr.x + br.x) / 2
      let base = CGPoint(x: tr.x - tl.x, y: tr.y - tl.y)
      let size = hypot(tl.x - bl.x, tl.y - bl.y)
      let xs = [tl.x, tr.x, bl.x, br.x], ys = [tl.y, tr.y, bl.y, br.y]
      let rect = CGRect(
        x: xs.min()!, y: ys.min()!, width: xs.max()! - xs.min()!, height: ys.max()! - ys.min()!)
      guard abs(base.y) > abs(base.x) * 1.5 else {
        if abs(base.x) > abs(base.y) * 1.5 {
          flat.append(Line(
            text: o.text, axis: rect.minX...rect.maxX, size: Double(size), rect: rect, slope: 0))
        }
        continue
      }
      lines.append(Line(
        text: o.text, axis: min(midA, midB)...max(midA, midB), size: Double(size), rect: rect,
        slope: base.x / base.y))
    }
    if lines.isEmpty { return [] }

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
            strength[cut] > 0.3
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

    // Sırtlar çoğu zaman biraz yatıktır: her sırtın sol ve sağ kenarı,
    // eğimi aynı iki doğru olarak (x = merkez + eğim·(y - orta)) aranır.
    // Eğim yazı satırlarının yönünden başlar; kenar, boyunca yatay renk
    // değişiminin en çok satırda güçlü olduğu doğrudur.
    var gradient = [Int](repeating: 0, count: w * h)
    for y in 0..<h {
      for x in 1..<(w - 1) { gradient[y * w + x] = diff(color(x - 1, y), color(x + 1, y)) }
    }
    let minTop = Int(lines.map { $0.rect.minY }.min()!)
    let maxBottom = Int(lines.map { $0.rect.maxY }.max()!)
    struct Edges {
      var left: CGFloat
      var right: CGFloat
      var slope: CGFloat
      var mid: CGFloat
      func l(_ y: Int) -> CGFloat { left + slope * (CGFloat(y) - mid) }
      func r(_ y: Int) -> CGFloat { right + slope * (CGFloat(y) - mid) }
    }
    func lineScore(_ x0: CGFloat, _ slope: CGFloat, _ mid: CGFloat, _ ya: Int, _ yb: Int) -> Int {
      var hits = 0
      for y in stride(from: ya, through: yb, by: 2) {
        let x = Int((x0 + slope * (CGFloat(y) - mid)).rounded())
        guard x > 1, x < w - 2 else { continue }
        let i = y * w + x
        if max(gradient[i - 1], gradient[i], gradient[i + 1]) > threshold { hits += 1 }
      }
      return hits
    }
    func refine(_ a: Int, _ b: Int, _ ls: [Line]) -> Edges {
      let slopes = ls.map { $0.slope }.sorted()
      let prior = slopes[slopes.count / 2]
      let ya = max(0, Int(ls.map { $0.rect.minY }.min()!)), yb = min(h - 1, Int(ls.map { $0.rect.maxY }.max()!))
      let mid = CGFloat(ya + yb) / 2
      let reach = CGFloat(max(4, (b - a) / 3))
      var best = Edges(left: CGFloat(a), right: CGFloat(b), slope: 0, mid: mid)
      var bestScore = lineScore(CGFloat(a), 0, mid, ya, yb) + lineScore(CGFloat(b), 0, mid, ya, yb)
      for k in -12...12 {
        let slope = prior + CGFloat(k) * 0.008
        guard abs(slope) < 0.3 else { continue }
        // Yazı iki kenarın arasında kalmalı.
        func inside(_ x: CGFloat, left: Bool) -> Bool {
          ls.allSatisfy { l in
            let y = Int(l.rect.midY)
            let ex = x + slope * (CGFloat(y) - mid)
            let axis = (l.axis.lowerBound + l.axis.upperBound) / 2
            let half = CGFloat(l.size) * 0.3
            return left ? ex <= axis - half : ex >= axis + half
          }
        }
        var lBest: (CGFloat, Int)?
        var x = CGFloat(a) - reach
        while x <= CGFloat(a) + reach {
          if inside(x, left: true) {
            let sc = lineScore(x, slope, mid, ya, yb)
            if sc > (lBest?.1 ?? -1) { lBest = (x, sc) }
          }
          x += 1
        }
        var rBest: (CGFloat, Int)?
        x = CGFloat(b) - reach
        while x <= CGFloat(b) + reach {
          if inside(x, left: false) {
            let sc = lineScore(x, slope, mid, ya, yb)
            if sc > (rBest?.1 ?? -1) { rBest = (x, sc) }
          }
          x += 1
        }
        if let lb = lBest, let rb = rBest, lb.1 + rb.1 > bestScore, rb.0 - lb.0 > 4 {
          bestScore = lb.1 + rb.1
          best = Edges(left: lb.0, right: rb.0, slope: slope, mid: mid)
        }
      }
      return best
    }

    // Üst ve alt kenar: kitabın üstündeki duvar ve altındaki raf tahtası
    // her sütunda yazıların çok üstünde / altında örneklenir; şeridin
    // satır rengi o arka plana dönünce kitap biter. Şerit sırtla birlikte
    // eğiktir.
    let refTop = max(0, minTop - h * 15 / 100)
    let refBottom = min(h - 1, maxBottom + h * 10 / 100)
    var found: [(Edges, [Line], Int, Int)] = []
    for (a, b, ls) in groups {
      let e = refine(a, b, ls)
      let inset = max(1, (e.right - e.left) / 5)
      func span(_ y: Int) -> (Int, Int) {
        let xa = max(0, Int(e.l(y) + inset)), xb = min(w - 1, Int(e.r(y) - inset))
        return (xa, max(xa + 1, xb))
      }
      guard e.right - e.left > 2 * inset + 1 else { continue }
      func rowColor(_ y: Int) -> (Int, Int, Int) {
        let (xa, xb) = span(y)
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
      found.append((e, ls, top, bottom))
    }
    // Kitaplar aynı rafa basar: alt kenar ortak raf çizgisinin yakınında,
    // orada dikey renk değişiminin en güçlü olduğu satırdır (beyaz sırt
    // beyaz rafla karışsa da, kitabın gölgesi taşsa da).
    var spines: [Spine] = []
    guard !found.isEmpty else { return [] }
    let shelfLine = found.map { $0.3 }.sorted()[found.count / 2]
    for (e, ls, top, _) in found {
      let inset = max(1, (e.right - e.left) / 5)
      func rowEdge(_ y: Int) -> Int {
        guard y >= 2, y < h - 2 else { return 0 }
        let xa = max(0, Int(e.l(y) + inset)), xb = min(w - 1, Int(e.r(y) - inset))
        guard xb > xa else { return 0 }
        var sum = 0
        for x in xa..<xb { sum += diff(color(x, y - 2), color(x, y + 2)) }
        return sum / (xb - xa)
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
      // Köşeler: üst ve alt kenar sırta diktir (eğik kitap köşesine basar).
      func corner(_ x: CGFloat, _ y: Int, _ centerX: CGFloat) -> CGPoint {
        let p = back(CGPoint(x: x, y: CGFloat(y) - e.slope * (x - centerX)))
        return CGPoint(
          x: min(max(p.x, 0), CGFloat(w0)) / CGFloat(w0),
          y: min(max(p.y, 0), CGFloat(h0)) / CGFloat(h0))
      }
      let topC = (e.l(top) + e.r(top)) / 2, bottomC = (e.l(bottom) + e.r(bottom)) / 2
      let corners = [
        corner(e.l(top), top, topC), corner(e.r(top), top, topC),
        corner(e.r(bottom), bottom, bottomC), corner(e.l(bottom), bottom, bottomC),
      ]
      let xs = corners.map { $0.x }, ys = corners.map { $0.y }
      let rect = CGRect(
        x: xs.min()!, y: ys.min()!, width: xs.max()! - xs.min()!, height: ys.max()! - ys.min()!)
      let inside = flat.filter {
        let y = Int($0.rect.midY)
        return $0.rect.midX > e.l(y) && $0.rect.midX < e.r(y)
          && y > top && y < bottom
      }
      let ordered = (ls + inside).sorted {
        ($0.rect.minY, $0.rect.minX) < ($1.rect.minY, $1.rect.minX)
      }
      spines.append(Spine(rect: rect, corners: corners, lines: ordered))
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
