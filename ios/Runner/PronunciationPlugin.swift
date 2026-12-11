import AVFoundation
import Flutter
import Speech

/// Telaffuz alıştırması: mikrofondan konuşma tanıma (Speech). Cihaz destekliyorsa
/// tanıma cihazda yapılır, ses telefondan çıkmaz.
/// Kanal: bookworm/pronounce
/// - start {language, hints}: dinlemeye başlar; ara sonuçlar onPartial {text},
///   bitince onFinal {text} ya da onError {code} ile bildirilir.
/// - stop: dinlemeyi bitirir (son sonuç onFinal ile gelir).
/// - cancel: sonuç beklemeden bırakır.
class PronunciationPlugin: NSObject, FlutterPlugin {
  private var channel: FlutterMethodChannel?
  private let engine = AVAudioEngine()
  private var request: SFSpeechAudioBufferRecognitionRequest?
  private var task: SFSpeechRecognitionTask?
  private var session = 0

  static func register(with registrar: FlutterPluginRegistrar) {
    let channel = FlutterMethodChannel(
      name: "bookworm/pronounce", binaryMessenger: registrar.messenger())
    let plugin = PronunciationPlugin()
    plugin.channel = channel
    registrar.addMethodCallDelegate(plugin, channel: channel)
  }

  func handle(_ call: FlutterMethodCall, result: @escaping FlutterResult) {
    let args = call.arguments as? [String: Any] ?? [:]
    switch call.method {
    case "start":
      let language = args["language"] as? String ?? "en-US"
      let hints = args["hints"] as? [String] ?? []
      authorize { error in
        if let error = error {
          result(FlutterError(code: error, message: nil, details: nil))
          return
        }
        do {
          try self.start(language: language, hints: hints)
          result(nil)
        } catch {
          self.tearDown()
          result(FlutterError(code: "failed", message: "\(error)", details: nil))
        }
      }
    case "stop":
      if engine.isRunning {
        engine.stop()
        engine.inputNode.removeTap(onBus: 0)
      }
      request?.endAudio()
      result(nil)
    case "cancel":
      session += 1
      task?.cancel()
      tearDown()
      result(nil)
    default:
      result(FlutterMethodNotImplemented)
    }
  }

  /// Konuşma tanıma ve mikrofon izni; hata kodu ya da nil.
  private func authorize(_ done: @escaping (String?) -> Void) {
    SFSpeechRecognizer.requestAuthorization { status in
      DispatchQueue.main.async {
        guard status == .authorized else { return done("speechDenied") }
        let answer: (Bool) -> Void = { granted in
          DispatchQueue.main.async { done(granted ? nil : "micDenied") }
        }
        if #available(iOS 17.0, *) {
          AVAudioApplication.requestRecordPermission(completionHandler: answer)
        } else {
          AVAudioSession.sharedInstance().requestRecordPermission(answer)
        }
      }
    }
  }

  private func start(language: String, hints: [String]) throws {
    task?.cancel()
    tearDown()
    guard let recognizer = SFSpeechRecognizer(locale: Locale(identifier: language)),
      recognizer.isAvailable
    else {
      throw NSError(domain: "pronounce", code: 1, userInfo: [
        NSLocalizedDescriptionKey: "unavailable"
      ])
    }
    let audio = AVAudioSession.sharedInstance()
    try audio.setCategory(.playAndRecord, mode: .measurement, options: [.defaultToSpeaker, .duckOthers])
    try audio.setActive(true, options: .notifyOthersOnDeactivation)

    let request = SFSpeechAudioBufferRecognitionRequest()
    request.shouldReportPartialResults = true
    request.contextualStrings = Array(hints.prefix(100))
    request.taskHint = .dictation
    if recognizer.supportsOnDeviceRecognition {
      request.requiresOnDeviceRecognition = true
    }
    if #available(iOS 16.0, *) { request.addsPunctuation = false }
    self.request = request

    let input = engine.inputNode
    let format = input.outputFormat(forBus: 0)
    input.installTap(onBus: 0, bufferSize: 1024, format: format) { buffer, _ in
      request.append(buffer)
    }
    engine.prepare()
    try engine.start()

    session += 1
    let id = session
    task = recognizer.recognitionTask(with: request) { [weak self] res, error in
      DispatchQueue.main.async {
        guard let self = self, id == self.session else { return }
        if let res = res {
          let text = res.bestTranscription.formattedString
          self.channel?.invokeMethod(
            res.isFinal ? "onFinal" : "onPartial", arguments: ["text": text])
          if res.isFinal { self.tearDown() }
        } else if error != nil {
          // Hiç konuşulmadan bitince de hata gelir: boş sonuç say.
          self.channel?.invokeMethod("onFinal", arguments: ["text": ""])
          self.tearDown()
        }
      }
    }
  }

  private func tearDown() {
    if engine.isRunning {
      engine.stop()
      engine.inputNode.removeTap(onBus: 0)
    }
    request = nil
    task = nil
    try? AVAudioSession.sharedInstance().setActive(
      false, options: .notifyOthersOnDeactivation)
  }
}
