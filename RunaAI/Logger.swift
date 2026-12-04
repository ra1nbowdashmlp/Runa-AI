import Foundation

/// A small ring buffer of recent events, for the Log screen in Settings.
/// Not a crash reporter: just enough to see what the app and the site did.
final class AppLog {
    static let shared = AppLog()
    struct Entry { let time: Date; let tag: String; let text: String }
    private(set) var entries: [Entry] = []
    private let max = 300
    private let df: DateFormatter = { let d = DateFormatter(); d.dateFormat = "HH:mm:ss"; return d }()

    func add(_ tag: String, _ text: String) {
        entries.append(Entry(time: Date(), tag: tag, text: text))
        if entries.count > max { entries.removeFirst(entries.count - max) }
        NotificationCenter.default.post(name: .logChanged, object: nil)
    }

    func clear() { entries.removeAll(); NotificationCenter.default.post(name: .logChanged, object: nil) }

    func formatted() -> String {
        entries.map { "[\(df.string(from: $0.time))] \($0.tag): \($0.text)" }.joined(separator: "\n")
    }
}

extension Notification.Name { static let logChanged = Notification.Name("logChanged") }
