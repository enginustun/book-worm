import AVFoundation
import Flutter
import SwiftUI
import Translation
import UIKit

/// Telaffuz (AVSpeechSynthesizer, cihazda, internetsiz), iOS'un kendi
/// sözlüğü ve Apple Çeviri (cihazda, dil indirildiyse internetsiz).
/// Kanal: bookworm/speech
class SpeechPlugin: NSObject, FlutterPlugin {
  private let synthesizer = AVSpeechSynthesizer()

  static func register(with registrar: FlutterPluginRegistrar) {
    let channel = FlutterMethodChannel(
      name: "bookworm/speech", binaryMessenger: registrar.messenger())
    registrar.addMethodCallDelegate(SpeechPlugin(), channel: channel)
  }

  func handle(_ call: FlutterMethodCall, result: @escaping FlutterResult) {
    let args = call.arguments as? [String: Any] ?? [:]
    switch call.method {
    case "speak":
      guard let text = args["text"] as? String else {
        result(FlutterError(code: "args", message: "text yok", details: nil))
        return
      }
      let language = args["language"] as? String ?? "en-US"
      try? AVAudioSession.sharedInstance().setCategory(
        .playback, mode: .spokenAudio, options: [.duckOthers])
      if synthesizer.isSpeaking { synthesizer.stopSpeaking(at: .immediate) }
      let utterance = AVSpeechUtterance(string: text)
      utterance.voice = AVSpeechSynthesisVoice(language: language)
      utterance.rate = (args["slow"] as? Bool ?? false)
        ? AVSpeechUtteranceDefaultSpeechRate * 0.6
        : AVSpeechUtteranceDefaultSpeechRate * 0.9
      synthesizer.speak(utterance)
      result(nil)
    case "hasSystemDefinition":
      let word = args["word"] as? String ?? ""
      result(UIReferenceLibraryViewController.dictionaryHasDefinition(forTerm: word))
    case "showSystemDictionary":
      let word = args["word"] as? String ?? ""
      DispatchQueue.main.async {
        guard
          let root = UIApplication.shared.connectedScenes
            .compactMap({ ($0 as? UIWindowScene)?.keyWindow?.rootViewController })
            .first
        else { return }
        var top = root
        while let presented = top.presentedViewController { top = presented }
        top.present(UIReferenceLibraryViewController(term: word), animated: true)
      }
      result(nil)
    case "translate":
      let text = args["text"] as? String ?? ""
      let source = args["source"] as? String ?? "en"
      let target = args["target"] as? String ?? "tr"
      guard #available(iOS 26.0, *) else {
        result(FlutterError(code: "unsupported", message: "iOS 26 gerekli", details: nil))
        return
      }
      Task {
        let from = Locale.Language(identifier: source)
        let to = Locale.Language(identifier: target)
        let status = await LanguageAvailability().status(from: from, to: to)
        guard status == .installed else {
          result(FlutterError(
            code: status == .supported ? "notInstalled" : "unsupported",
            message: nil, details: nil))
          return
        }
        do {
          let session = TranslationSession(installedSource: from, target: to)
          let response = try await session.translate(text)
          result(response.targetText)
        } catch {
          result(FlutterError(code: "failed", message: "\(error)", details: nil))
        }
      }
    case "prepareTranslation":
      // Dil paketini indirmek için sistemin izin penceresi gerekiyor; bu da
      // yalnızca SwiftUI'nin translationTask'ı üzerinden açılabiliyor.
      let source = args["source"] as? String ?? "en"
      let target = args["target"] as? String ?? "tr"
      guard #available(iOS 18.0, *) else {
        result(false)
        return
      }
      DispatchQueue.main.async {
        guard
          let root = UIApplication.shared.connectedScenes
            .compactMap({ ($0 as? UIWindowScene)?.keyWindow?.rootViewController })
            .first
        else {
          result(false)
          return
        }
        var top = root
        while let presented = top.presentedViewController { top = presented }
        var host: UIViewController?
        let view = PrepareTranslationView(
          source: Locale.Language(identifier: source),
          target: Locale.Language(identifier: target)
        ) { ok in
          host?.dismiss(animated: false)
          result(ok)
        }
        let controller = UIHostingController(rootView: view)
        controller.view.backgroundColor = .clear
        controller.modalPresentationStyle = .overFullScreen
        host = controller
        top.present(controller, animated: false)
      }
    default:
      result(FlutterMethodNotImplemented)
    }
  }
}

/// Görünmez görünüm: çeviri dil paketinin indirilmesini ister.
@available(iOS 18.0, *)
private struct PrepareTranslationView: View {
  let source: Locale.Language
  let target: Locale.Language
  let done: (Bool) -> Void
  @State private var configuration: TranslationSession.Configuration?

  var body: some View {
    Color.clear
      .onAppear {
        configuration = TranslationSession.Configuration(source: source, target: target)
      }
      .translationTask(configuration) { session in
        do {
          try await session.prepareTranslation()
          done(true)
        } catch {
          done(false)
        }
      }
  }
}
