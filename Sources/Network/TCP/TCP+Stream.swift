import Stream

extension TCP {
    public struct Stream: ~Copyable, InputStream, OutputStream {
        var socket: TCP.Socket

        public init(socket: consuming TCP.Socket) {
            self.socket = socket
        }

        public mutating func read(
            to buffer: inout MutableSpan<UInt8>
        ) async throws -> Int {
            try await socket.receive(to: &buffer)
        }

        public mutating func write(
            _ buffer: Span<UInt8>
        ) async throws -> Int {
            try await socket.send(buffer)
        }

        public borrowing func close() throws {
            try socket.close()
        }
    }
}
