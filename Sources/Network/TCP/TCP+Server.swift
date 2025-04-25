import Logging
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

        public init(host: Endpoint.Host, reusePort port: Port) throws {
            try self.init(.host(host, port: port))
            // should be set before bind
            self.socket.socket.reusePort = true
        }

        deinit {
            try? socket.close()
        }

        @discardableResult
        public func onClient(_ handler: @escaping OnClient) async -> Self {
            self.onClient = handler
            return self
        }

        @discardableResult
        public func onError(_ handler: @escaping OnError) async -> Self {
            self.onError = handler
            return self
        }

        public func start() async throws {
            try await bind()
            try socket.listen()
            await startAsync()
        }

        // @testable
        @discardableResult
        func bind() async throws -> Self {
            try await socket.bind(to: endpoint)
            return self
        }

        func startAsync() async {
            while true {
                do {
                    let client = try await socket.accept()
                    Task { await onClient(client) }
                } catch {
                    await onError(error)
                }
            }
        }

        func handleClient (_ socket: Socket) async {
            try? socket.close()
            logger.warning("unhandled client")
        }

        func handleError (_ error: Swift.Error) async {
            switch error {
            /* connection reset by peer */
            /* do nothing, it's fine. */
            case let error as Network.Socket.Error
            where error == .connectionReset: break
            /* log other errors */
            default: logger.error("\(String(describing: error))")
            }
        }
    }
}
