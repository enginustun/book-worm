import AVFoundation
import Flutter
import SwiftUI
import Translation
import UIKit

/// Telaffuz (AVSpeechSynthesizer, cihazda, internetsiz), iOS'un kendi
/// sözlüğü ve Apple Çeviri (cihazda, dil indirildiyse internetsiz).
/// Kanal: bookworm/speech
class SpeechPlugin: NSObject, FlutterPlugin, AVSpeechSynthesizerDelegate {
  private let synthesizer = AVSpeechSynthesizer()

  /// Sesli okuma için ayrı sentezleyici: okunan kelime Dart'a bildirilir.
  private let reader = AVSpeechSynthesizer()
  private var channel: FlutterMethodChannel?
  /// Her okuma metninin kimliği: durdurulan eski metnin geç gelen
  /// bildirimleri yeni okumaya karışmasın.
  private var readingIds: [ObjectIdentifier: Int] = [:]

  static func register(with registrar: FlutterPluginRegistrar) {
    let channel = FlutterMethodChannel(
      name: "bookworm/speech", binaryMessenger: registrar.messenger())
    let plugin = SpeechPlugin()
    plugin.channel = channel
    plugin.reader.delegate = plugin
    registrar.addMethodCallDelegate(plugin, channel: channel)
  }

  /// Dil için kullanılabilir sesler (yenilik sesleri hariç).
  private func voices(for language: String) -> [AVSpeechSynthesisVoice] {
    let prefix = String(language.prefix(2))
    return AVSpeechSynthesisVoice.speechVoices().filter { v in
      guard v.language.hasPrefix(prefix) else { return false }
      if #available(iOS 17.0, *), v.voiceTraits.contains(.isNoveltyVoice) {
        return false
      }
      return true
    }
  }

  /// Seçilen ses; yoksa yüklü en kaliteli ses (Premium > Gelişmiş >
  /// standart), eşitse tam dil eşleşmesi (en-US) öne.
  private func voice(id: String?, language: String) -> AVSpeechSynthesisVoice? {
    if let id = id, let v = AVSpeechSynthesisVoice(identifier: id) { return v }
    return voices(for: language).max { a, b in
      if a.quality.rawValue != b.quality.rawValue {
        return a.quality.rawValue < b.quality.rawValue
      }
      return (a.language == language ? 1 : 0) < (b.language == language ? 1 : 0)
    } ?? AVSpeechSynthesisVoice(language: language)
  }

  private func setUpAudio() {
    try? AVAudioSession.sharedInstance().setCategory(
      .playback, mode: .spokenAudio, options: [.duckOthers])
  }

  // MARK: AVSpeechSynthesizerDelegate (yalnız sesli okuma)

  func speechSynthesizer(
    _ synthesizer: AVSpeechSynthesizer,
    willSpeakRangeOfSpeechString characterRange: NSRange,
    utterance: AVSpeechUtterance
  ) {
    guard let id = readingIds[ObjectIdentifier(utterance)] else { return }
    channel?.invokeMethod(
      "onReadRange",
      arguments: [
        "id": id, "start": characterRange.location,
        "end": characterRange.location + characterRange.length,
      ])
  }

  func speechSynthesizer(
    _ synthesizer: AVSpeechSynthesizer, didFinish utterance: AVSpeechUtterance
  ) {
    guard let id = readingIds.removeValue(forKey: ObjectIdentifier(utterance))
    else { return }
    channel?.invokeMethod("onReadDone", arguments: ["id": id])
  }

  func speechSynthesizer(
    _ synthesizer: AVSpeechSynthesizer, didCancel utterance: AVSpeechUtterance
  ) {
    readingIds.removeValue(forKey: ObjectIdentifier(utterance))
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
      setUpAudio()
      if synthesizer.isSpeaking { synthesizer.stopSpeaking(at: .immediate) }
      let utterance = AVSpeechUtterance(string: text)
      utterance.voice = voice(id: args["voice"] as? String, language: language)
      utterance.rate = (args["slow"] as? Bool ?? false)
        ? AVSpeechUtteranceDefaultSpeechRate * 0.6
        : AVSpeechUtteranceDefaultSpeechRate * 0.9
      synthesizer.speak(utterance)
      result(nil)
    case "voices":
      let language = args["language"] as? String ?? "en-US"
      result(voices(for: language).map { v in
        [
          "id": v.identifier, "name": v.name, "language": v.language,
          // 1 standart, 2 gelişmiş, 3 premium
          "quality": v.quality.rawValue,
        ] as [String: Any]
      })
    case "bestVoice":
      let language = args["language"] as? String ?? "en-US"
      result(voice(id: nil, language: language)?.identifier)
    case "readAloud":
      // Bir sayfa metni; okunan aralık onReadRange ile, bitiş onReadDone ile
      // bildirilir. Yeni okuma öncekini durdurur.
      let text = args["text"] as? String ?? ""
      let language = args["language"] as? String ?? "en-US"
      setUpAudio()
      readingIds.removeAll()
      if reader.isSpeaking { reader.stopSpeaking(at: .immediate) }
      let utterance = AVSpeechUtterance(string: text)
      readingIds[ObjectIdentifier(utterance)] = args["id"] as? Int ?? 0
      utterance.voice = voice(id: args["voice"] as? String, language: language)
      utterance.rate = AVSpeechUtteranceDefaultSpeechRate
        * Float(args["rate"] as? Double ?? 0.9)
      reader.speak(utterance)
      result(nil)
    case "pauseReading":
      reader.pauseSpeaking(at: .word)
      result(nil)
    case "continueReading":
      reader.continueSpeaking()
      result(nil)
    case "stopReading":
      readingIds.removeAll()
      reader.stopSpeaking(at: .immediate)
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
