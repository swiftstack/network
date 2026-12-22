import _Concurrency
import Event
import Platform

extension UDP {
    public actor Server {
        let endpoint: Endpoint
        let socket: UDP.Socket
        var isBound = false

        private var isStarted = false
        private var isStopped = false

        /// Reused between datagrams; each datagram copies only its own bytes.
        var receiveBuffer = UniqueArray<UInt8>(repeating: 0, count: 16384)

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
        public typealias OnData = @Sendable (Datagram) async -> Void
        public typealias OnError = @Sendable (Swift.Error) async -> Void

        var onData: OnData = { _ in }
        var onError: OnError = { _ in }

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
            try socket.reusePort()
            return self
        }

        @discardableResult
        public func bind() async throws -> Self {
            try await socket.bind(to: endpoint)
            isBound = true
            return self
        }

        public func start() async throws {
            guard !isStarted else {
                return
            }
            isStarted = true
            isStopped = false
            defer { isStarted = false }

            if !isBound {
                try await bind()
            }
            await startAsync()
        }

        /// Wakes the receive loop and closes the socket.
        public func stop() {
            isStopped = true
            try? socket.close()
        }

        func startAsync() async {
            while !isStopped {
                do {
                    var buffer = UniqueArray<UInt8>()
                    swap(&buffer, &receiveBuffer)
                    defer { swap(&buffer, &receiveBuffer) }

                    let (count, from) = try await socket
                        .receive(into: &buffer)
                    let bytes = UniqueArray(
                        copying: buffer.span.extracting(first: count))
                    let datagram = Datagram(bytes: bytes, from: from)
                    Task { await onData(datagram) }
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
