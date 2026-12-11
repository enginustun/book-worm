// Mac için deneme aracı (scripts/shelf_spines/run.sh): sırtları bulup çizer.
import CoreImage
import AppKit

let path = CommandLine.arguments[1]
let out = CommandLine.arguments[2]
var img = CIImage(contentsOf: URL(fileURLWithPath: path), options: [.applyOrientationProperty: true])!
img = img.transformed(by: CGAffineTransform(translationX: -img.extent.minX, y: -img.extent.minY))
let t = Date()
let spines = ShelfSpineDetector.detect(image: img, languages: ["en-US"])
print("ms", Int(Date().timeIntervalSince(t)*1000), "spines", spines.count)
for s in spines {
  print(String(format: "%.3f %.3f %.3f %.3f", s.rect.minX, s.rect.minY, s.rect.width, s.rect.height), s.lines.map { "\($0.text)[\(Int($0.size))]" })
}
// Çizim
let ctx = CIContext()
let cg = ctx.createCGImage(img, from: img.extent)!
let W = cg.width, H = cg.height
let bmp = CGContext(data: nil, width: W, height: H, bitsPerComponent: 8, bytesPerRow: 0, space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
bmp.draw(cg, in: CGRect(x: 0, y: 0, width: W, height: H))
bmp.setStrokeColor(CGColor(red: 1, green: 0, blue: 0, alpha: 1)); bmp.setLineWidth(6)
for s in spines {
  let pts = s.corners.map { CGPoint(x: $0.x*CGFloat(W), y: (1-$0.y)*CGFloat(H)) }
  bmp.addLines(between: pts + [pts[0]]); bmp.strokePath()
}
let dest = CGImageDestinationCreateWithURL(URL(fileURLWithPath: out) as CFURL, "public.jpeg" as CFString, 1, nil)!
CGImageDestinationAddImage(dest, bmp.makeImage()!, nil); CGImageDestinationFinalize(dest)
