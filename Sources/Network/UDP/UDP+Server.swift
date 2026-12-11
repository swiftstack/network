import Event
import Logging
import Platform

extension UDP {
    public actor Server {
        let endpoint: Endpoint
        let socket: UDP.Socket
        var isBound = false

        public nonisolated var address: String {
            return endpoint.rawValue
        }

        public typealias Address = Network.Socket.Address
        public typealias OnData = ([UInt8], Address) async -> Void
        public typealias OnError = (Swift.Error) async -> Void

        lazy var onData: OnData = handleData
        lazy var onError: OnError = handleError

        public init(_ endpoint: Endpoint) throws {
            self.endpoint = endpoint
            self.socket = try UDP.Socket()
        }

        public init(host: Endpoint.Host, port: Port) throws {
            try self.init(.host(host, port: port))
        }

        deinit {
            try? socket.close()
        }

        @discardableResult
        public func onData(_ handler: @escaping OnData) async -> Self {
            onData = handler
            return self
        }

        @discardableResult
        public func onError(_ handler: @escaping OnError) async -> Self {
            onError = handler
            return self
        }

        @discardableResult
        public func reusePort() async throws -> Self {
            socket.reusePort()
            return self
        }

        @discardableResult
        public func bind() async throws -> Self {
            try await socket.bind(to: endpoint)
            isBound = true
            return self
        }

        public func start() async throws {
            if !isBound {
                try await bind()
            }
            await startAsync()
        }

        func startAsync() async {
            while true {
                do {
                    let (bytes, from) = try await socket
                        .receive(maxLength: 16348)
                    Task { await onData(bytes, from) }
                } catch Loop.Error.terminated {
                    return
                } catch {
                    await onError(error)
                }
            }
        }

        func handleData (bytes: [UInt8], from: Network.Socket.Address) async {
            logger.warning("unhandled client: \(from)")
        }

        func handleError (_ error: Swift.Error) async {
            logger.error("\(String(describing: error))")
        }
    }
}
