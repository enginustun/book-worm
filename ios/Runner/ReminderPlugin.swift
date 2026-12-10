import Flutter
import UserNotifications

/// Günlük tekrar hatırlatması: yerel bildirim, internet gerekmez.
/// Dart tarafı her gün için ayrı bildirim kurar (o günkü kart sayısıyla).
/// Kanal: bookworm/reminder
class ReminderPlugin: NSObject, FlutterPlugin, UNUserNotificationCenterDelegate {
  private static let prefix = "daily_review_"

  static func register(with registrar: FlutterPluginRegistrar) {
    let channel = FlutterMethodChannel(
      name: "bookworm/reminder", binaryMessenger: registrar.messenger())
    let instance = ReminderPlugin()
    registrar.addMethodCallDelegate(instance, channel: channel)
  }

  func handle(_ call: FlutterMethodCall, result: @escaping FlutterResult) {
    let center = UNUserNotificationCenter.current()
    let args = call.arguments as? [String: Any] ?? [:]
    switch call.method {
    case "requestPermission":
      center.requestAuthorization(options: [.alert, .sound, .badge]) { granted, _ in
        DispatchQueue.main.async { result(granted) }
      }
    case "schedule":
      // items: [{id, at (ms), title, body}]
      let items = args["items"] as? [[String: Any]] ?? []
      Self.removeAll(center) {
        for item in items {
          guard
            let id = item["id"] as? String,
            let ms = item["at"] as? NSNumber
          else { continue }
          let content = UNMutableNotificationContent()
          content.title = item["title"] as? String ?? ""
          content.body = item["body"] as? String ?? ""
          content.sound = .default
          let date = Date(timeIntervalSince1970: ms.doubleValue / 1000)
          let parts = Calendar.current.dateComponents(
            [.year, .month, .day, .hour, .minute], from: date)
          let trigger = UNCalendarNotificationTrigger(dateMatching: parts, repeats: false)
          center.add(
            UNNotificationRequest(
              identifier: Self.prefix + id, content: content, trigger: trigger))
        }
        DispatchQueue.main.async { result(nil) }
      }
    case "cancel":
      Self.removeAll(center) { DispatchQueue.main.async { result(nil) } }
    default:
      result(FlutterMethodNotImplemented)
    }
  }

  private static func removeAll(_ center: UNUserNotificationCenter, then: @escaping () -> Void) {
    center.getPendingNotificationRequests { requests in
      let ids = requests.map(\.identifier).filter { $0.hasPrefix(prefix) }
      center.removePendingNotificationRequests(withIdentifiers: ids)
      then()
    }
  }
}
