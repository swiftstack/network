extension Socket {
    public func send(bytes: Span<UInt8>) throws -> Int {
        let (pointer, count) = bytes.withUnsafeBufferPointer { buffer in
            (
                buffer.baseAddress.map { UnsafeRawPointer($0) },
                buffer.count
            )
        }
        guard let pointer, count > 0 else {
            return 0
        }
        return try send(bytes: pointer, count: count)
    }

    public func send(bytes: Span<UInt8>, to address: Address) throws -> Int {
        let (pointer, count) = bytes.withUnsafeBufferPointer { buffer in
            (
                buffer.baseAddress.map { UnsafeRawPointer($0) },
                buffer.count
            )
        }
        guard let pointer, count > 0 else {
            return 0
        }
        return try send(bytes: pointer, count: count, to: address)
    }

    public func receive(to buffer: inout MutableSpan<UInt8>) throws -> Int {
        let (pointer, count) = buffer.withUnsafeMutableBufferPointer {
            buffer in
            (
                buffer.baseAddress.map { UnsafeMutableRawPointer($0) },
                buffer.count
            )
        }
        guard let pointer, count > 0 else {
            return 0
        }
        return try receive(to: pointer, count: count)
    }

    public func receive(
        to buffer: inout MutableSpan<UInt8>
    ) throws -> (count: Int, from: Address) {
        let (pointer, count) = buffer.withUnsafeMutableBufferPointer {
            buffer in
            (
                buffer.baseAddress.map { UnsafeMutableRawPointer($0) },
                buffer.count
            )
        }
        guard let pointer, count > 0 else {
            throw Socket.Error.invalidArgument
        }
        return try receive(to: pointer, count: count)
    }
}
