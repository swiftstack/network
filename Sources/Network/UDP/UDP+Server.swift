import _Concurrency
import Event
import Platform

extension UDP {
    public actor Server {
        let endpoint: Endpoint
        let socket: UDP.Socket
        var isBound = false

        public nonisolated var address: String {
            return endpoint.rawValue
        }

        public final class Datagram: Sendable {
            public let bytes: UniqueArray<UInt8>
            public let from: Network.Socket.Address

            init(
                bytes: consuming UniqueArray<UInt8>,
                from: Network.Socket.Address
            ) {
                self.bytes = bytes
                self.from = from
            }
        }

        public typealias Address = Network.Socket.Address
        public typealias OnData = (Datagram) async -> Void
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
                    var bytes = UniqueArray<UInt8>(
                        repeating: 0,
                        count: 16348)
                    let (count, from) = try await socket
                        .receive(into: &bytes)
                    bytes.removeLast(bytes.count - count)
                    let datagram = Datagram(bytes: consume bytes, from: from)
                    Task { await onData(datagram) }
                } catch EventError.terminated, EventError.cancelled {
                    return
                } catch {
                    await onError(error)
                }
            }
        }

        func handleData(_ datagram: Datagram) async {}

        func handleError (_ error: Swift.Error) async {}
    }
}
