// Mac için ölçüm aracı (scripts/ocr_eval/run.sh). Her fotoğrafı uygulamadaki
// gibi (doğru mod, dil düzeltmesi açık) okur ve iki biçimde yazar:
//   <ad>.json: her satır için [eski metin, yeni metin, güven, sol, üst, sağ, alt, adaylar]
//   <ad>.old.txt / <ad>.new.txt: satırlar alt alta.
// Eski = ilk aday + OcrWordFixer.fix; yeni = OcrWordFixer.pick (10 aday) + fix.
import Foundation
import ImageIO
import Vision

let args = CommandLine.arguments
guard args.count >= 4 else {
  print("Kullanım: run.sh <dil> <çıktı klasörü> foto...")
  exit(1)
}
let language = args[1]
let outDir = URL(fileURLWithPath: args[2])
try? FileManager.default.createDirectory(at: outDir, withIntermediateDirectories: true)
let customWords = (ProcessInfo.processInfo.environment["CUSTOM_WORDS"] ?? "")
  .split(separator: ",").map { String($0).trimmingCharacters(in: .whitespaces) }
  .filter { !$0.isEmpty }
let fixer = OcrWordFixer(languageCode: language, customWords: customWords)

for path in args[3...] {
  let url = URL(fileURLWithPath: path)
  guard let source = CGImageSourceCreateWithURL(url as CFURL, nil),
    let image = CGImageSourceCreateImageAtIndex(source, 0, nil)
  else {
    print("açılamadı:", path)
    continue
  }
  let props = CGImageSourceCopyPropertiesAtIndex(source, 0, nil) as? [CFString: Any]
  let raw = (props?[kCGImagePropertyOrientation] as? UInt32) ?? 1
  let orientation = CGImagePropertyOrientation(rawValue: raw) ?? .up

  let request = VNRecognizeTextRequest()
  request.recognitionLevel = .accurate
  request.usesLanguageCorrection = true
  request.recognitionLanguages = [language]
  if !customWords.isEmpty { request.customWords = customWords }
  let start = Date()
  try VNImageRequestHandler(cgImage: image, orientation: orientation, options: [:])
    .perform([request])
  let ms = Int(Date().timeIntervalSince(start) * 1000)

  var rows: [[Any]] = []
  var oldText: [String] = []
  var newText: [String] = []
  var changed = 0
  for obs in request.results ?? [] {
    let candidates = obs.topCandidates(10)
    guard let first = candidates.first else { continue }
    let old = fixer.fix(first.string)
    let new = fixer.fix(fixer.pick(candidates.map { $0.string }))
    if old != new { changed += 1 }
    let b = obs.boundingBox
    rows.append([
      old, new, Double(first.confidence),
      Double(b.minX), Double(1 - b.maxY), Double(b.maxX), Double(1 - b.minY),
      candidates.map { $0.string },
    ])
    oldText.append(old)
    newText.append(new)
  }
  // Dil düzeltmesi kapalı ikinci okuma: düzeltmenin bozduğu kelimeleri
  // (ünlemler, adlar) ve noktalamayı karşılaştırmak için.
  let raw2 = VNRecognizeTextRequest()
  raw2.recognitionLevel = .accurate
  raw2.usesLanguageCorrection = false
  raw2.recognitionLanguages = [language]
  try VNImageRequestHandler(cgImage: image, orientation: orientation, options: [:])
    .perform([raw2])
  let noCorrection = (raw2.results ?? []).map { obs in
    [obs.topCandidates(5).map { $0.string }, Double(obs.boundingBox.minY)] as [Any]
  }

  let name = url.deletingPathExtension().lastPathComponent
  let json = try JSONSerialization.data(
    withJSONObject: ["image": path, "ms": ms, "width": image.width, "height": image.height,
                     "lines": rows, "noCorrection": noCorrection], options: [.prettyPrinted])
  try json.write(to: outDir.appendingPathComponent("\(name).json"))
  try oldText.joined(separator: "\n").write(
    to: outDir.appendingPathComponent("\(name).old.txt"), atomically: true, encoding: .utf8)
  try newText.joined(separator: "\n").write(
    to: outDir.appendingPathComponent("\(name).new.txt"), atomically: true, encoding: .utf8)
  print("\(name): \(rows.count) satır, \(changed) satırda farklı aday, \(ms) ms, \(image.width)x\(image.height)")
}
