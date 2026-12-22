import _Concurrency
import Event
import Platform

extension TCP {
    public actor Server {
        let endpoint: Endpoint
        let socket: TCP.Socket

        private var isStarted = false
        private var isStopped = false

        public nonisolated var address: String {
            return endpoint.rawValue
        }

        public typealias OnClient = @Sendable (TCP.Socket) async -> Void
        public typealias OnError = @Sendable (Swift.Error) async -> Void

        var onClient: OnClient = { socket in try? socket.close() }
        var onError: OnError = { _ in }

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
        public func reusePort() throws -> Self {
            try socket.reusePort()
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
            guard !isStarted else {
                return
            }
            isStarted = true
            isStopped = false
            defer { isStarted = false }

            try await bind()
            try listen()
            await startAsync()
        }

        /// Wakes the accept loop and closes the listening socket.
        public func stop() {
            isStopped = true
            try? socket.close()
        }

        func startAsync() async {
            while !isStopped {
                do {
                    let client = try await socket.accept()
                    Task { await onClient(client) }
                } catch EventError.terminated, EventError.cancelled {
                    return
                } catch {
                    await onError(error)
                    if isStopped {
                        return
                    }
                    // A permanent socket error would otherwise spin forever.
                    if let error = error as? Network.Socket.Error,
                        !error.shouldTryAgain {
                        return
                    }
                }
            }
        }
    }
}
