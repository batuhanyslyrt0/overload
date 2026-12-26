import Foundation
import Network

/// Receives the browser redirect of one sign-in at http://127.0.0.1:<port>/auth/callback.
/// It listens on the phone itself only and is stopped as soon as the sign-in ends.
nonisolated final class LoopbackServer: @unchecked Sendable {
    static let path = "/auth/callback"

    // All mutable state is used on `queue` only.
    private let queue = DispatchQueue(label: "overload.loopback")
    private var listener: NWListener?
    private var ready: CheckedContinuation<UInt16, Error>?
    private var onCallback: (@Sendable (URLComponents) -> Void)?

    func start(onCallback: @escaping @Sendable (URLComponents) -> Void) async throws -> UInt16 {
        try await withCheckedThrowingContinuation { continuation in
            queue.async {
                do {
                    let parameters = NWParameters.tcp
                    parameters.requiredLocalEndpoint = .hostPort(host: "127.0.0.1", port: .any)
                    let listener = try NWListener(using: parameters)
                    self.listener = listener
                    self.onCallback = onCallback
                    self.ready = continuation
                    listener.stateUpdateHandler = { [self] state in changed(state) }
                    listener.newConnectionHandler = { [self] connection in accept(connection) }
                    listener.start(queue: self.queue)
                } catch {
                    continuation.resume(throwing: error)
                }
            }
        }
    }

    func stop() {
        queue.async {
            self.listener?.cancel()
            self.listener = nil
            self.onCallback = nil
        }
    }

    private func changed(_ state: NWListener.State) {
        switch state {
        case .ready:
            ready?.resume(returning: listener?.port?.rawValue ?? 0)
            ready = nil
        case .failed(let error):
            ready?.resume(throwing: error)
            ready = nil
        case .cancelled:
            ready?.resume(throwing: CancellationError())
            ready = nil
        default:
            break
        }
    }

    private func accept(_ connection: NWConnection) {
        connection.start(queue: queue)
        read(connection, buffer: Data())
    }

    private func read(_ connection: NWConnection, buffer: Data) {
        connection.receive(minimumIncompleteLength: 1, maximumLength: 16_384) { [weak self] data, _, isComplete, error in
            guard let self else { return connection.cancel() }
            let all = buffer + (data ?? Data())
            if let end = all.range(of: Data("\r\n".utf8)) {
                self.answer(connection, requestLine: String(decoding: all[..<end.lowerBound], as: UTF8.self))
            } else if error != nil || isComplete || all.count > 32_768 {
                connection.cancel()
            } else {
                self.read(connection, buffer: all)
            }
        }
    }

    private func answer(_ connection: NWConnection, requestLine: String) {
        let words = requestLine.split(separator: " ")
        let target = words.count == 3 && words[0] == "GET" ? URLComponents(string: String(words[1])) : nil
        let isCallback = target?.path == Self.path
        let body = isCallback
            ? "<!doctype html><meta charset=utf-8><meta name=viewport content='width=device-width'><title>Overload</title><p style='font:18px -apple-system;padding:40px 24px'>Giriş alındı. Overload'a dönebilirsin."
            : ""
        let response = """
        HTTP/1.1 \(isCallback ? "200 OK" : "404 Not Found")\r
        Content-Type: text/html; charset=utf-8\r
        Content-Length: \(body.utf8.count)\r
        Cache-Control: no-store\r
        Connection: close\r
        \r
        \(body)
        """
        let callback = isCallback ? onCallback : nil
        if isCallback { onCallback = nil }
        connection.send(content: Data(response.utf8), completion: .contentProcessed { _ in
            connection.cancel()
            if let target { callback?(target) }
        })
    }
}
