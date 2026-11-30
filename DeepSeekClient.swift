import Foundation

/// Streaming client (OpenAI-compatible SSE). chat.deepseek.com is the web app;
/// programmatic access goes through api.deepseek.com with an API key.
final class DeepSeekClient: NSObject, URLSessionDataDelegate {
    static var baseURL: String {
        get { UserDefaults.standard.string(forKey: "baseURL") ?? "https://api.deepseek.com" }
        set { UserDefaults.standard.set(newValue, forKey: "baseURL") }
    }
    static var apiKey: String {
        get { UserDefaults.standard.string(forKey: "apiKey") ?? "" }
        set { UserDefaults.standard.set(newValue, forKey: "apiKey") }
    }

    var onDelta: ((String) -> Void)?
    var onDone: ((String?) -> Void)?
    private lazy var session = URLSession(configuration: .default, delegate: self, delegateQueue: .main)
    private var task: URLSessionDataTask?
    private var buffer = Data()
    private var status = 200
    private var errorBody = Data()

    func send(_ messages: [[String: String]]) {
        guard let url = URL(string: DeepSeekClient.baseURL + "/chat/completions") else { onDone?("Неверный URL"); return }
        var req = URLRequest(url: url)
        req.httpMethod = "POST"
        req.setValue("application/json", forHTTPHeaderField: "Content-Type")
        req.setValue("Bearer \(DeepSeekClient.apiKey)", forHTTPHeaderField: "Authorization")
        req.httpBody = try? JSONSerialization.data(withJSONObject:
            ["model": "deepseek-chat", "stream": true,
             "messages": [["role": "system", "content": "Тебя зовут Runa AI. Ты ассистент Runa AI, разработанный @ra1n_developer. Представляйся как Runa AI и отвечай на языке пользователя."]] + messages])
        buffer = Data(); errorBody = Data(); status = 200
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
            onDone?("Ошибка \(status). \(body.prefix(200))")
        } else if let e = e as NSError?, e.code != NSURLErrorCancelled {
            onDone?(e.localizedDescription)
        } else { onDone?(nil) }
    }
}
