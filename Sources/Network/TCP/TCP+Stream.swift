import Stream

extension TCP {
    public class Stream: InputStream, OutputStream {
        let socket: TCP.Socket

        public init(socket: TCP.Socket) {
            self.socket = socket
        }

        public func read(
            to buffer: inout MutableSpan<UInt8>
        ) async throws -> Int {
            try await socket.receive(to: &buffer)
        }

        public func write(
            from buffer: Span<UInt8>
        ) async throws -> Int {
            try await socket.send(bytes: buffer)
        }
    }
}
