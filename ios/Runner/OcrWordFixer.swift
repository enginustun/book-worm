import Foundation
import UIKit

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

  /// [code] Vision dil kodu (ör. "en-US"); yazım denetimi bu dili
  /// desteklemiyorsa yalnızca dile özgü kurallar uygulanır.
  init(languageCode code: String) {
    let base = code.split(separator: "-").first.map(String.init) ?? code
    let available = UITextChecker.availableLanguages
    language =
      available.first { $0.replacingOccurrences(of: "_", with: "-") == code }
      ?? available.first { $0.hasPrefix(base) }
    english = base == "en"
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
    guard let lang = lang ?? language else { return true }
    let range = NSRange(location: 0, length: (w as NSString).length)
    return checker.rangeOfMisspelledWord(
      in: w, range: range, startingAt: 0, wrap: false, language: lang
    ).location == NSNotFound
  }
}
