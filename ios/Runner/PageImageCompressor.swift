import CoreGraphics
import Foundation
import ImageIO

/// Okunmuş sayfa fotoğrafının küçük kopyasını yazar. Kaynağa dokunmaz;
/// yerine koymak Dart tarafının işidir (`page_image_compressor.dart`).
/// Mac'te denemek: scripts/compress_image/run.sh
enum PageImageCompressor {
  /// Sıkıştırılmış dosyanın içindeki işaret (TIFF Software). Dosyayla
  /// birlikte taşındığından yedekten dönünce de ikinci kez sıkıştırılmaz.
  static let marker = "LingoWorm compressed"

  /// Uzun kenar ve dosya boyu zaten küçükse ya da fotoğraf daha önce
  /// sıkıştırıldıysa gerek yok.
  static func needsWork(
    longSide: Int, bytes: Int, marked: Bool, maxSide: Int, maxBytes: Int
  ) -> Bool {
    !marked && (longSide > maxSide || bytes >= maxBytes)
  }

  enum Failure: Error { case unreadable, writeFailed }

  /// Küçük kopyayı `output` yoluna yazar; gerek yoksa ya da sonuç daha
  /// küçük çıkmadıysa yazmadan false döner.
  static func compress(
    path: String, output: String, maxSide: Int, quality: Double, maxBytes: Int
  ) throws -> Bool {
    let url = URL(fileURLWithPath: path) as CFURL
    guard let source = CGImageSourceCreateWithURL(url, nil),
      let info = CGImageSourceCopyPropertiesAtIndex(source, 0, nil) as? [CFString: Any],
      let width = info[kCGImagePropertyPixelWidth] as? Int,
      let height = info[kCGImagePropertyPixelHeight] as? Int,
      let bytes = fileSize(path)
    else { throw Failure.unreadable }
    let tiff = info[kCGImagePropertyTIFFDictionary] as? [CFString: Any]
    let marked = tiff?[kCGImagePropertyTIFFSoftware] as? String == marker
    guard
      needsWork(
        longSide: max(width, height), bytes: bytes, marked: marked,
        maxSide: maxSide, maxBytes: maxBytes)
    else { return false }

    // Küçük resim yönü de uygular; kaynak küçükse büyütülmez.
    let options: [CFString: Any] = [
      kCGImageSourceCreateThumbnailFromImageAlways: true,
      kCGImageSourceCreateThumbnailWithTransform: true,
      kCGImageSourceThumbnailMaxPixelSize: min(maxSide, max(width, height)),
      kCGImageSourceShouldCacheImmediately: true,
    ]
    guard let image = CGImageSourceCreateThumbnailAtIndex(source, 0, options as CFDictionary)
    else { throw Failure.unreadable }

    guard
      let target = CGImageDestinationCreateWithURL(
        URL(fileURLWithPath: output) as CFURL, "public.jpeg" as CFString, 1, nil)
    else { throw Failure.writeFailed }
    CGImageDestinationAddImage(
      target, image,
      [
        kCGImageDestinationLossyCompressionQuality: quality,
        kCGImagePropertyTIFFDictionary: [kCGImagePropertyTIFFSoftware: marker],
      ] as CFDictionary)
    guard CGImageDestinationFinalize(target), let written = fileSize(output) else {
      try? FileManager.default.removeItem(atPath: output)
      throw Failure.writeFailed
    }
    if written >= bytes {
      try? FileManager.default.removeItem(atPath: output)
      return false
    }
    return true
  }

  private static func fileSize(_ path: String) -> Int? {
    (try? FileManager.default.attributesOfItem(atPath: path))?[.size] as? Int
  }
}
