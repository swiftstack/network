import Event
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

        public func start() async throws {
            try await bind()
            try socket.listen()
            await startAsync()
        }

        func startAsync() async {
            while true {
                do {
                    let client = try await socket.accept()
                    Task { await onClient(client) }
                } catch Loop.Error.terminated {
                    return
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
