import _Concurrency
import Event
import Platform

extension TCP {
    public actor Server {
        let endpoint: Endpoint
        let socket: TCP.Socket

        public nonisolated var address: String {
            return endpoint.rawValue
        }

        public typealias OnClient = @Sendable (TCP.Socket) async -> Void
        public typealias OnError = @Sendable (Swift.Error) async -> Void

        lazy var onClient: OnClient = handleClient
        lazy var onError: OnError = handleError

        public init(_ endpoint: Endpoint) throws {
            self.endpoint = endpoint
            self.socket = try TCP.Socket()
        }

        public init(host: Endpoint.Host, port: Port) throws {
            try self.init(.host(host, port: port))
        }

        deinit {
            try? socket.close()
        }

        @discardableResult
        public func onClient(_ handler: @escaping OnClient) async -> Self {
            onClient = handler
            return self
        }

        @discardableResult
        public func onError(_ handler: @escaping OnError) async -> Self {
            onError = handler
            return self
        }

        @discardableResult
        public func reusePort() -> Self {
            socket.reusePort()
            return self
        }

        // @testable
        @discardableResult
        func bind() async throws -> Self {
            try await socket.bind(to: endpoint)
            return self
        }

        // @testable
        @discardableResult
        func listen() throws -> Self {
            try socket.listen()
            return self
        }

        public func start() async throws {
            try await bind()
            try listen()
            await startAsync()
        }

        func startAsync() async {
            while true {
                do {
                    let client = try await socket.accept()
                    Task { await onClient(client) }
                } catch EventError.terminated, EventError.cancelled {
                    return
                } catch {
                    await onError(error)
                }
            }
        }

        func handleClient (_ socket: Socket) async {
            try? socket.close()
        }

        func handleError (_ error: Swift.Error) async {}
    }
}
