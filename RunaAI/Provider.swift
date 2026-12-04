import Foundation

/// Two ways to talk to a model:
///  - `.deepseekWeb` drives chat.deepseek.com inside a WKWebView (no API key, signed in with Google).
///  - `.customAPI` calls any OpenAI-compatible /chat/completions endpoint (NVIDIA NIM, OpenAI,
///    a self-hosted "abliterated" model server, etc.) with a base URL, API key and model name.
enum ProviderKind: String, Codable { case deepseekWeb, customAPI }

struct APIProvider: Codable, Equatable {
    var id: String
    var name: String
    var baseURL: String     // e.g. https://integrate.api.nvidia.com/v1  or  https://api.openai.com/v1
    var apiKey: String
    var model: String
}

final class ProviderStore {
    static let shared = ProviderStore()
    private let d = UserDefaults.standard

    var kind: ProviderKind {
        get { ProviderKind(rawValue: d.string(forKey: "providerKind") ?? "") ?? .deepseekWeb }
        set { d.set(newValue.rawValue, forKey: "providerKind"); NotificationCenter.default.post(name: .providerChanged, object: nil) }
    }
    /// Whether the person has been through the first-run "choose your AI" screen yet.
    var onboarded: Bool {
        get { d.bool(forKey: "onboarded") }
        set { d.set(newValue, forKey: "onboarded") }
    }
    var customProviders: [APIProvider] {
        get { (try? JSONDecoder().decode([APIProvider].self, from: d.data(forKey: "customProviders") ?? Data())) ?? [] }
        set { d.set((try? JSONEncoder().encode(newValue)) ?? Data(), forKey: "customProviders") }
    }
    var activeProviderID: String? {
        get { d.string(forKey: "activeProviderID") }
        set { d.set(newValue, forKey: "activeProviderID"); NotificationCenter.default.post(name: .providerChanged, object: nil) }
    }
    var activeProvider: APIProvider? { customProviders.first { $0.id == activeProviderID } }

    /// A few ready-made presets: base URL and a typical model name filled in, API key left blank.
    static let presets: [(name: String, baseURL: String, model: String)] = [
        ("NVIDIA NIM", "https://integrate.api.nvidia.com/v1", "meta/llama-3.1-405b-instruct"),
        ("OpenAI", "https://api.openai.com/v1", "gpt-4o-mini"),
        ("Свой сервер", "http://127.0.0.1:8000/v1", "model"),
    ]

    func upsert(_ p: APIProvider) {
        var list = customProviders
        if let i = list.firstIndex(where: { $0.id == p.id }) { list[i] = p } else { list.append(p) }
        customProviders = list
    }
    func remove(_ id: String) {
        customProviders = customProviders.filter { $0.id != id }
        if activeProviderID == id { activeProviderID = customProviders.first?.id }
    }
}

extension Notification.Name { static let providerChanged = Notification.Name("providerChanged") }

/// Minimal OpenAI-compatible streaming client (SSE over /chat/completions), used for custom APIs.
final class APIClient: NSObject, URLSessionDataDelegate {
    var onDelta: ((String) -> Void)?
    var onDone: ((String?) -> Void)?
    private lazy var session = URLSession(configuration: .default, delegate: self, delegateQueue: .main)
    private var task: URLSessionDataTask?
    private var buffer = Data(), errorBody = Data(), status = 200

    func send(_ provider: APIProvider, messages: [[String: String]]) {
        guard let url = URL(string: provider.baseURL.hasSuffix("/") ? provider.baseURL + "chat/completions" : provider.baseURL + "/chat/completions") else {
            AppLog.shared.add("API", "Неверный Base URL: \(provider.baseURL)"); onDone?("Неверный Base URL"); return
        }
        var req = URLRequest(url: url)
        req.httpMethod = "POST"
        req.setValue("application/json", forHTTPHeaderField: "Content-Type")
        req.setValue("Bearer \(provider.apiKey)", forHTTPHeaderField: "Authorization")
        req.httpBody = try? JSONSerialization.data(withJSONObject: ["model": provider.model, "stream": true, "messages": messages])
        buffer = Data(); errorBody = Data(); status = 200
        AppLog.shared.add("API", "Запрос к \(provider.name) (\(provider.model))")
        task = session.dataTask(with: req); task?.resume()
    }

    func cancel() { task?.cancel() }

    func urlSession(_ s: URLSession, dataTask: URLSessionDataTask, didReceive r: URLResponse,
                    completionHandler: @escaping (URLSession.ResponseDisposition) -> Void) {
        status = (r as? HTTPURLResponse)?.statusCode ?? 200
        completionHandler(.allow)
    }

    func urlSession(_ s: URLSession, dataTask: URLSessionDataTask, didReceive data: Data) {
        if status != 200 { errorBody.append(data); return }
        buffer.append(data)
        while let r = buffer.range(of: Data([10])) {
            let line = String(data: buffer.subdata(in: buffer.startIndex..<r.lowerBound), encoding: .utf8) ?? ""
            buffer.removeSubrange(buffer.startIndex..<r.upperBound)
            guard line.hasPrefix("data:") else { continue }
            let p = line.dropFirst(5).trimmingCharacters(in: .whitespaces)
            guard p != "[DONE]", let d = p.data(using: .utf8),
                  let j = try? JSONSerialization.jsonObject(with: d) as? [String: Any],
                  let c = (j["choices"] as? [[String: Any]])?.first,
                  let delta = c["delta"] as? [String: Any],
                  let text = delta["content"] as? String else { continue }
            onDelta?(text)
        }
    }

    func urlSession(_ s: URLSession, task: URLSessionTask, didCompleteWithError e: Error?) {
        if status != 200 {
            let body = String(data: errorBody, encoding: .utf8) ?? ""
            AppLog.shared.add("API", "Ошибка \(status): \(body.prefix(200))")
            onDone?("Ошибка \(status). \(body.prefix(200))")
        } else if let e = e as NSError?, e.code != NSURLErrorCancelled {
            AppLog.shared.add("API", "Сбой сети: \(e.localizedDescription)")
            onDone?(e.localizedDescription)
        } else { AppLog.shared.add("API", "Ответ получен"); onDone?(nil) }
    }
}
