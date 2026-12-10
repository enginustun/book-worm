import Flutter
import SafariServices
import UIKit
import UniformTypeIdentifiers

/// Dosya paylaşma (paylaşım menüsü: Dosyalar'a kaydet, AirDrop...) ve
/// Dosyalar'dan dosya seçme, uygulama içinde web sayfası açma.
/// Kanal: bookworm/files
class FilesPlugin: NSObject, FlutterPlugin, UIDocumentPickerDelegate {
  private var pending: FlutterResult?

  static func register(with registrar: FlutterPluginRegistrar) {
    let channel = FlutterMethodChannel(
      name: "bookworm/files", binaryMessenger: registrar.messenger())
    registrar.addMethodCallDelegate(FilesPlugin(), channel: channel)
  }

  private func topController() -> UIViewController? {
    var top = UIApplication.shared.connectedScenes
      .compactMap { ($0 as? UIWindowScene)?.keyWindow?.rootViewController }
      .first
    while let presented = top?.presentedViewController { top = presented }
    return top
  }

  func handle(_ call: FlutterMethodCall, result: @escaping FlutterResult) {
    let args = call.arguments as? [String: Any] ?? [:]
    switch call.method {
    case "share":
      guard let path = args["path"] as? String, let top = topController() else {
        result(false)
        return
      }
      let controller = UIActivityViewController(
        activityItems: [URL(fileURLWithPath: path)], applicationActivities: nil)
      controller.popoverPresentationController?.sourceView = top.view
      controller.completionWithItemsHandler = { _, completed, _, _ in
        result(completed)
      }
      top.present(controller, animated: true)
    case "pick":
      guard let top = topController() else {
        result(nil)
        return
      }
      let ext = args["extension"] as? String ?? "zip"
      let type = UTType(filenameExtension: ext) ?? .data
      let picker = UIDocumentPickerViewController(forOpeningContentTypes: [type], asCopy: true)
      picker.delegate = self
      pending = result
      top.present(picker, animated: true)
    case "openUrl":
      // Uygulamadan çıkmadan, içeride Safari görünümüyle.
      guard
        let string = args["url"] as? String, let url = URL(string: string),
        let top = topController()
      else {
        result(false)
        return
      }
      top.present(SFSafariViewController(url: url), animated: true)
      result(true)
    default:
      result(FlutterMethodNotImplemented)
    }
  }

  func documentPicker(_ controller: UIDocumentPickerViewController, didPickDocumentsAt urls: [URL]) {
    pending?(urls.first?.path)
    pending = nil
  }

  func documentPickerWasCancelled(_ controller: UIDocumentPickerViewController) {
    pending?(nil)
    pending = nil
  }
}
