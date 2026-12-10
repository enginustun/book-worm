import AVFoundation
import Flutter
import UIKit

/// Telaffuz (AVSpeechSynthesizer, cihazda, internetsiz) ve iOS'un kendi
/// sözlüğü. Kanal: bookworm/speech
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
    default:
      result(FlutterMethodNotImplemented)
    }
  }
}
