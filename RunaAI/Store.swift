import Foundation

struct StoredMessage: Codable { var isUser: Bool; var text: String; var thumb: Data? }

struct Conversation: Codable {
    var id: String
    var title: String
    var url: String?          // address of this chat on chat.deepseek.com, used to continue it
    var updated: Date
    var messages: [StoredMessage]
    var warmMode: Bool = false    // friendlier, warmer, more playful tone for this chat
}

final class ConversationStore {
    static let shared = ConversationStore()
    private(set) var items: [Conversation] = []
    private let file = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0].appendingPathComponent("history.json")

    private init() {
        if let d = try? Data(contentsOf: file), let a = try? JSONDecoder().decode([Conversation].self, from: d) { items = a }
    }
    func save(_ c: Conversation) {
        items.removeAll { $0.id == c.id }
        items.insert(c, at: 0); persist()
    }
    func delete(id: String) { items.removeAll { $0.id == id }; persist() }
    func clear() { items = []; persist() }
    private func persist() { if let d = try? JSONEncoder().encode(items) { try? d.write(to: file, options: .atomic) } }
}
