extension UDP.Socket {
    @discardableResult
    public func bind(to endpoint: Endpoint) async throws -> Self {
        switch endpoint {
        case .host(let host, let port):
            try await bind(to: host, port: port)
        case .unix(let path):
            try bind(to: try Network.Socket.Address(unix: path))
        }
    }

    @discardableResult
    public func bind(to host: Endpoint.Host, port: Port) async throws -> Self {
        switch host {
        case .address(let address):
            return try bind(to: try Network.Socket.Address(address, port: port))
        case .name(let name):
            let result = try await DNS.resolve(domain: name)
            guard let address = result.first else {
                throw DNS.Error.invalidResourceRecord
            }
            return try bind(to: try Network.Socket.Address(address, port: port))
        }
    }
}

extension UDP.Socket {
    public func send(
        bytes: UnsafeRawBufferPointer,
        to address: Network.Socket.Address,
        deadline: Instant? = nil
    ) async throws -> Int {
        try await send(
            bytes: bytes.baseAddress!,
            count: bytes.count,
            to: address,
            deadline: deadline)
    }

    public func send(
        bytes: [UInt8],
        to address: Network.Socket.Address,
        deadline: Instant? = nil
    ) async throws -> Int {
        try await send(
            bytes: bytes,
            count: bytes.count,
            to: address,
            deadline: deadline)
    }

    public func receive(
        maxLength: Int,
        deadline: Instant? = nil
    ) async throws -> (bytes: [UInt8], from: Network.Socket.Address) {
        let buffer = UnsafeMutableRawBufferPointer.allocate(
            byteCount: maxLength,
            alignment: MemoryLayout<UInt>.alignment)
        defer { buffer.deallocate() }
        let result = try await receive(to: buffer, deadline: deadline)
        return (bytes: [UInt8](buffer[..<result.count]), from: result.from)
    }

    public func receive(
        to buffer: UnsafeMutableRawBufferPointer,
        deadline: Instant? = nil
    ) async throws -> (count: Int, from: Network.Socket.Address) {
        try await receive(
            to: buffer.baseAddress!,
            count: buffer.count,
            deadline: deadline)
    }
}
