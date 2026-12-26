import Foundation

nonisolated struct ChatGPTModel: Hashable, Identifiable {
    let slug: String
    let name: String
    var id: String { slug }
}

/// Requests against the public Responses API, paid with the person's ChatGPT plan.
struct ChatGPTClient {
    let account: ChatGPTAccount
    private static let base = URL(string: "https://api.openai.com/v1")!

    /// Models this account may use, in OpenAI's order.
    func models() async throws -> [ChatGPTModel] {
        let (bytes, status) = try await send("models", body: nil)
        let data = try await Self.collect(bytes)
        guard status == 200 else { throw Self.error(status: status, body: data) }
        let object = (try? JSONSerialization.jsonObject(with: data)) as? [String: Any]
        return (object?["models"] as? [[String: Any]] ?? []).compactMap { model in
            guard model["visibility"] as? String == "list", let slug = model["slug"] as? String else { return nil }
            return ChatGPTModel(slug: slug, name: model["display_name"] as? String ?? slug)
        }
    }

    /// Sends the conversation and returns the finished text. `schema` asks for JSON of that shape.
    func respond(model: String, instructions: String, messages: [(role: String, text: String)],
                 schema: [String: Any]) async throws -> String {
        var body: [String: Any] = [
            "model": model,
            "instructions": instructions,
            "input": messages.map { ["role": $0.role, "content": $0.text] },
            "store": false,
            "stream": true,
            "text": ["format": ["type": "json_schema", "name": "program_reply", "strict": true, "schema": schema]],
        ]
        do {
            return try await stream(body)
        } catch ChatGPTError.unsupported {
            // Structured output is not promised for plan usage; the instructions describe the JSON as well.
            body["text"] = nil
            return try await stream(body)
        }
    }

    private func stream(_ body: [String: Any]) async throws -> String {
        let (bytes, status) = try await send("responses", body: try JSONSerialization.data(withJSONObject: body))
        guard status == 200 else { throw Self.error(status: status, body: try await Self.collect(bytes)) }
        var text = ""
        for try await line in bytes.lines where line.hasPrefix("data:") {
            let payload = Data(line.dropFirst(5).utf8)
            guard let event = (try? JSONSerialization.jsonObject(with: payload)) as? [String: Any] else { continue }
            switch event["type"] as? String {
            case "response.output_text.delta":
                text += event["delta"] as? String ?? ""
            case "response.completed":
                return text
            case "response.failed":
                let failure = (event["response"] as? [String: Any])?["error"] as? [String: Any]
                throw Self.error(code: failure?["code"] as? String, status: 0)
            case "error":
                let failure = event["error"] as? [String: Any] ?? event
                throw Self.error(code: failure["code"] as? String, status: 0)
            case "response.incomplete":
                throw ChatGPTError.failed("yanıt yarıda kaldı")
            default:
                break
            }
        }
        throw ChatGPTError.unavailable
    }

    private func send(_ path: String, body: Data?) async throws -> (URLSession.AsyncBytes, Int) {
        func attempt(_ token: String) async throws -> (URLSession.AsyncBytes, Int) {
            var request = URLRequest(url: Self.base.appending(path: path), timeoutInterval: 180)
            request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
            if let body {
                request.httpMethod = "POST"
                request.httpBody = body
                request.setValue("application/json", forHTTPHeaderField: "Content-Type")
                request.setValue("text/event-stream", forHTTPHeaderField: "Accept")
            }
            let (bytes, response) = try await URLSession.shared.bytes(for: request)
            return (bytes, (response as? HTTPURLResponse)?.statusCode ?? 0)
        }
        let first = try await attempt(account.accessToken())
        guard first.1 == 401 else { return first }
        return try await attempt(account.accessToken(forceRefresh: true))
    }

    private static func collect(_ bytes: URLSession.AsyncBytes) async throws -> Data {
        var data = Data()
        for try await byte in bytes { data.append(byte) }
        return data
    }

    private static func error(status: Int, body: Data) -> ChatGPTError {
        let object = (try? JSONSerialization.jsonObject(with: body)) as? [String: Any]
        return error(code: (object?["error"] as? [String: Any])?["code"] as? String, status: status)
    }

    static func error(code: String?, status: Int) -> ChatGPTError {
        switch code {
        case "subscription_sharing_usage_limit_exceeded": return .limitReached
        case "subscription_sharing_user_not_eligible": return .notEligible
        case "subscription_sharing_unsupported_capability": return .unsupported
        case "subscription_sharing_invalid_user": return .signInAgain
        case "subscription_sharing_usage_unavailable", "subscription_sharing_user_unavailable": return .unavailable
        default: break
        }
        switch status {
        case 400: return .unsupported
        case 401: return .signInAgain
        case 403: return .notEligible
        case 429: return .limitReached
        case 500...: return .unavailable
        default: return .failed(code ?? "HTTP \(status)")
        }
    }
}
