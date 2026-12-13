import Foundation
#if canImport(UIKit)
  import UIKit
#endif

/// OCR'ın sık karıştırdığı harfleri kitap dilinin yazım denetimiyle düzeltir.
/// Yalnızca sözlükte olmayan bir kelimede, tek bir harf değişikliği sözlükte
/// olan tek bir kelime veriyorsa düzeltme yapılır ("ber" -> "her",
/// "bectic" -> "hectic"). Sözlükteki kelimelere dokunulmaz; yanlış düzeltme
/// riskini düşük tutmak için birden çok aday çıkarsa kelime olduğu gibi kalır.
final class OcrWordFixer {
  /// İtalik yazılarda karışan harfler: OCR'ın verdiği -> olası doğrusu.
  private static let swaps: [(String, String)] = [
    ("b", "h"), ("T", "I"), ("l", "I"), ("I", "l"), ("rn", "m"),
    ("1", "l"), ("0", "o"), ("c", "e"), ("u", "n"), ("n", "u"),
  ]

  private static let word = try! NSRegularExpression(
    pattern: "\\p{L}[\\p{L}0-9'’]*\\p{L}|\\p{L}")

  /// İngilizcede baştaki "I" çoğu zaman "T" ya da "l" okunur: T've, Tm, l'll.
  private static let englishI = try! NSRegularExpression(
    pattern: "^[Tl1](['’])(ve|m|ll|d|re)$|^[Tl1I](ve)$")

  private let checker = UITextChecker()
  private let language: String?
  private let english: Bool
  /// Kitaba özgü kelimeler (adlar, yerler; küçük harfle): sözlükte olmasa da
  /// doğru sayılır.
  private let custom: Set<String>

  /// [code] Vision dil kodu (ör. "en-US"); yazım denetimi bu dili
  /// desteklemiyorsa yalnızca dile özgü kurallar uygulanır.
  init(languageCode code: String, customWords: [String] = []) {
    custom = Set(customWords.map { $0.lowercased() })
    let base = code.split(separator: "-").first.map(String.init) ?? code
    let available = UITextChecker.availableLanguages
    language =
      available.first { $0.replacingOccurrences(of: "_", with: "-") == code }
      ?? available.first { $0.hasPrefix(base) }
    english = base == "en"
  }

  /// Vision'ın bir satır için verdiği adaylardan (en güvenliden başlayarak)
  /// en tutarlısını seçer. Adaylar çoğu zaman yalnız noktalamada ayrılır;
  /// ilk aday satır sonundaki ".’" ikilisini "?" okuyabilir ya da tırnağı
  /// düşürebilir. Kelime atan ya da harf ekleyip silen adaylar seçilmez
  /// (kelime atmak da yazım yanlışını azaltır; "belp" → "bel" olmasın).
  /// 1. Harfleri ilk adayla aynı olanlardan noktalaması en tutarlı olan.
  /// 2. Harf sayısı aynı kalan (yalnız harf değişen) adaylardan yazım
  ///    yanlışı daha az olan.
  func pick(_ candidates: [String]) -> String {
    guard let first = candidates.first else { return "" }
    let pool = candidates.map(Self.repairEnd)
    let top = pool[0]
    let key = Self.letters(first)
    let topStops = Self.stops(top)
    var best = top
    var bestScore = Self.punctuationScore(top)
    for c in pool.dropFirst()
    where Self.letters(c) == key && Self.stops(c) >= topStops {
      let sc = Self.punctuationScore(c)
      if sc > bestScore {
        best = c
        bestScore = sc
      }
    }
    guard language != nil else { return best }
    var bad = misspelled(best)
    if bad == 0 { return best }
    let words = Self.words(best).count
    let size = Self.letters(best).count
    for c in pool.dropFirst() {
      guard Self.words(c).count == words, Self.letters(c).count == size,
        Self.punctuationScore(c) >= bestScore, Self.stops(c) >= Self.stops(best)
      else { continue }
      let n = misspelled(c)
      if n < bad {
        best = c
        bad = n
      }
    }
    return best
  }

  private static let quotes: Set<Character> = ["'", "\"", "‘", "’", "“", "”"]

  /// Satır sonundaki ’ işaretini OCR çoğu zaman önündeki noktayla birlikte
  /// "?" okur: "much.?" → "much.'", "me??" → "me?'".
  private static func repairEnd(_ s: String) -> String {
    s.replacingOccurrences(
      of: "(?<=\\p{L})([.?])\\?(?=\\s|$)", with: "$1'", options: .regularExpression)
  }

  /// Satırdaki harf ve rakamlar, küçük harfle (noktalama ve boşluk yok).
  private static func letters(_ s: String) -> String {
    String(s.lowercased().filter { $0.isLetter || $0.isNumber })
  }

  /// Cümle sonu işaretleri sayısı; seçilen aday bunları düşürmemeli.
  private static func stops(_ s: String) -> Int {
    s.filter { $0 == "." || $0 == "?" || $0 == "!" }.count
  }

  /// Tırnak ve cümle sonu tutarlılığı: cümle bitip tırnak kapanıyorsa (.’)
  /// ve satır tırnakla açılıp kapanıyorsa iyi, "??" ya da ".?" kötü.
  private static func punctuationScore(_ s: String) -> Int {
    var score = 0
    let t = s.trimmingCharacters(in: .whitespaces)
    if t.range(of: "[.!?,]['’\"”]$", options: .regularExpression) != nil { score += 2 }
    if let f = t.first, let l = t.last, t.count > 1, quotes.contains(f), quotes.contains(l) {
      score += 1
    }
    if t.contains("??") || t.contains(".?") { score -= 2 }
    return score
  }

  private static func words(_ s: String) -> [String] {
    let ns = s as NSString
    return word.matches(in: s, range: NSRange(location: 0, length: ns.length))
      .map { ns.substring(with: $0.range) }
  }

  private func misspelled(_ s: String) -> Int {
    Self.words(s).filter { !isValid($0) }.count
  }

  func fix(_ line: String) -> String {
    var result = line
    let ns = line as NSString
    for m in Self.word.matches(in: line, range: NSRange(location: 0, length: ns.length)).reversed() {
      let w = ns.substring(with: m.range)
      let fixed = fixWord(w)
      if fixed != w, let r = Range(m.range, in: result) {
        result.replaceSubrange(r, with: fixed)
      }
    }
    return result
  }

  private func fixWord(_ w: String) -> String {
    if english {
      let r = NSRange(location: 0, length: (w as NSString).length)
      if let m = Self.englishI.firstMatch(in: w, range: r) {
        let apostrophe = m.range(at: 1).location == NSNotFound
          ? "'" : (w as NSString).substring(with: m.range(at: 1))
        let suffix = (w as NSString).substring(
          with: m.range(at: 2).location == NSNotFound ? m.range(at: 3) : m.range(at: 2))
        return "I\(apostrophe)\(suffix)"
      }
    }
    guard let language, w.count >= 2, !isValid(w) else { return w }
    var candidates = Set<String>()
    for (from, to) in Self.swaps {
      var search = w.startIndex..<w.endIndex
      while let r = w.range(of: from, range: search) {
        let v = w.replacingCharacters(in: r, with: to)
        if isValid(v, language) { candidates.insert(v) }
        search = r.upperBound..<w.endIndex
      }
      if w.components(separatedBy: from).count > 2 {
        let v = w.replacingOccurrences(of: from, with: to)
        if isValid(v, language) { candidates.insert(v) }
      }
    }
    return candidates.count == 1 ? candidates.first! : w
  }

  private func isValid(_ w: String, _ lang: String? = nil) -> Bool {
    if custom.contains(w.lowercased()) { return true }
    // Sayılar ve tek harfler sözlükte aranmaz.
    if w.count < 2 || w.allSatisfy({ $0.isNumber }) { return true }
    guard let lang = lang ?? language else { return true }
    let range = NSRange(location: 0, length: (w as NSString).length)
    return checker.rangeOfMisspelledWord(
      in: w, range: range, startingAt: 0, wrap: false, language: lang
    ).location == NSNotFound
  }
}
