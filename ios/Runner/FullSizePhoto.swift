import AVFoundation
import ObjectiveC

/// Fotoğrafı, önizleme 1080p kalırken kameranın tam boyunda çektirir.
/// `camera` eklentisi büyük fotoğrafı yalnız `ResolutionPreset.max` ile
/// ister; o ayar kare akışını da tam boya çıkarır ve canlı aramayı (kenar,
/// el) ağırlaştırır. Bu yüzden çekim isteğinin boyu burada büyütülür.
enum FullSizePhoto {
  /// Bunun üstü (24 ve 48 MP) ya gecikmeli teslim ister ya da belirgin
  /// yavaştır; sayfa için 12 MP boyu yeter.
  static let longestSide: Int32 = 4500

  /// Uygulama açılırken bir kez çağrılır.
  static func install() { _ = exchanged }

  private static let exchanged: Bool = {
    guard #available(iOS 16.0, *),
      let original = class_getInstanceMethod(
        AVCapturePhotoOutput.self,
        #selector(AVCapturePhotoOutput.capturePhoto(with:delegate:))),
      let replacement = class_getInstanceMethod(
        AVCapturePhotoOutput.self,
        #selector(AVCapturePhotoOutput.bookworm_capturePhoto(with:delegate:)))
    else { return false }
    method_exchangeImplementations(original, replacement)
    return true
  }()

  /// Desteklenen boylardan `longestSide` sınırını aşmayan en büyüğü.
  /// `limit`, çıkışın hazırlandığı en büyük boydur; üstü istenirse iOS
  /// istisna atar.
  static func best(
    _ supported: [CMVideoDimensions], limit: CMVideoDimensions
  ) -> CMVideoDimensions? {
    supported
      .filter {
        max($0.width, $0.height) <= longestSide
          && $0.width <= limit.width && $0.height <= limit.height
      }
      .max { area($0) < area($1) }
  }

  static func area(_ d: CMVideoDimensions) -> Int64 { Int64(d.width) * Int64(d.height) }
}

extension AVCapturePhotoOutput {
  /// Yer değiştirildiği için içindeki çağrı iOS'un kendi çekimine gider.
  @available(iOS 16.0, *)
  @objc fileprivate func bookworm_capturePhoto(
    with settings: AVCapturePhotoSettings, delegate: AVCapturePhotoCaptureDelegate
  ) {
    let device = connection(with: .video)?.inputPorts
      .lazy.compactMap { ($0.input as? AVCaptureDeviceInput)?.device }.first
    if let format = device?.activeFormat,
      let size = FullSizePhoto.best(format.supportedMaxPhotoDimensions, limit: maxPhotoDimensions),
      FullSizePhoto.area(size) > FullSizePhoto.area(settings.maxPhotoDimensions)
    {
      settings.maxPhotoDimensions = size
    }
    #if DEBUG
      let sizes = device?.activeFormat.supportedMaxPhotoDimensions
        .map { "\($0.width)x\($0.height)" }.joined(separator: ", ")
      NSLog(
        "Fotoğraf boyu: %dx%d (desteklenen: %@)", settings.maxPhotoDimensions.width,
        settings.maxPhotoDimensions.height, sizes ?? "?")
    #endif
    bookworm_capturePhoto(with: settings, delegate: delegate)
  }
}
