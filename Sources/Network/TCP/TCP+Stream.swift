import Platform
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
            let (pointer, count) = buffer.withUnsafeMutableBufferPointer {
                ($0.baseAddress.map { UnsafeMutableRawPointer($0) }, $0.count)
            }
            guard let pointer, count > 0 else {
                return 0
            }
            let read = try await socket.receive(to: pointer, count: count)
            guard read != -1 else {
                throw SystemError()
            }
            return read
        }

        public func write(
            from buffer: Span<UInt8>
        ) async throws -> Int {
            let (pointer, count) = buffer.withUnsafeBufferPointer {
                ($0.baseAddress.map { UnsafeRawPointer($0) }, $0.count)
            }
            guard let pointer, count > 0 else {
                return 0
            }
            let written = try await socket.send(bytes: pointer, count: count)
            guard written != -1 else {
                throw SystemError()
            }
            return written
        }
    }
}
