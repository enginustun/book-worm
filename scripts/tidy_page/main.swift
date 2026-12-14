import Foundation
import ImageIO
import Vision

// read <foto>: satırlar JSON; render <foto> <çıktı>: plan
// stdin'den; gray: ölçüm görüntüsü.
let args = CommandLine.arguments
if args[1] == "read" {
  let source = CGImageSourceCreateWithURL(URL(fileURLWithPath: args[2]) as CFURL, nil)!
  let image = CGImageSourceCreateImageAtIndex(source, 0, nil)!
  let info = CGImageSourceCopyPropertiesAtIndex(source, 0, nil) as! [CFString: Any]
  let raw = info[kCGImagePropertyOrientation] as? UInt32 ?? 1
  let request = VNRecognizeTextRequest()
  request.recognitionLevel = .accurate
  request.recognitionLanguages = ["en-US"]
  try VNImageRequestHandler(
    cgImage: image, orientation: CGImagePropertyOrientation(rawValue: raw)!
  ).perform([request])
  let w = Double(raw > 4 ? image.height : image.width)
  let h = Double(raw > 4 ? image.width : image.height)
  let lines = (request.results ?? []).map { o in
    [
      "text": o.topCandidates(1)[0].string, "confidence": Double(o.confidence),
      "quad": [o.topLeft, o.topRight, o.bottomRight, o.bottomLeft].flatMap {
        [Double($0.x) * w, (1 - Double($0.y)) * h]
      },
    ] as [String: Any]
  }
  let json: [String: Any] = ["width": w, "height": h, "lines": lines]
  FileHandle.standardOutput.write(try JSONSerialization.data(withJSONObject: json))
} else if args[1] == "gray" {
  // gray <foto> <genişlik> <yükseklik> <8 köşe değeri>
  FileHandle.standardOutput.write(
    try PageTidier.gray(
      path: args[2], source: PageTidier.points(args[5...].map { Double($0)! }),
      width: Int(args[3])!, height: Int(args[4])!))
} else {
  let data = FileHandle.standardInput.readDataToEndOfFile()
  let map = try JSONSerialization.jsonObject(with: data) as! [String: Any]
  print(try PageTidier.render(path: args[2], output: args[3], plan: PageTidier.Plan(map)!))
}
