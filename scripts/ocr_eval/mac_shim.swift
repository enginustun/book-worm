// Mac'te UIKit olmadığı için OcrWordFixer'ın kullandığı UITextChecker'ın
// NSSpellChecker ile yazılmış karşılığı (yalnız ocr_eval için).
import AppKit

final class UITextChecker {
  static var availableLanguages: [String] { NSSpellChecker.shared.availableLanguages }

  func rangeOfMisspelledWord(
    in string: String, range: NSRange, startingAt: Int, wrap: Bool, language: String
  ) -> NSRange {
    NSSpellChecker.shared.checkSpelling(
      of: string, startingAt: startingAt, language: language, wrap: wrap,
      inSpellDocumentWithTag: 0, wordCount: nil)
  }
}
