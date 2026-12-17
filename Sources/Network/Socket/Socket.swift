import Platform

public struct Socket: Sendable {
    public let descriptor: Descriptor

    public init(family: Family = .inet, type: Type = .stream) throws {
        let fd = try system {
            socket(family.rawValue, type.rawValue, 0)
        }
        guard let descriptor = Descriptor(rawValue: fd) else {
            throw Socket.Error.badDescriptor
        }
        try self.init(descriptor: descriptor)
    }

    private init(descriptor: Descriptor) throws {
        self.descriptor = descriptor
    #if os(macOS)
        self.noSignalPipe = true
    #endif
        self.reuseAddr = true
        self.isNonBlocking = true
    }

    @discardableResult
    public func bind(to address: Address) throws -> Self {
        try withAddress(address) { pointer, size in
            _ = try positiveResult {
                Platform.bind(descriptor.rawValue, pointer, size)
            }
        }
        return self
    }

    @discardableResult
    public func listen(backlog: Int = 256) throws -> Self {
        try positiveResult {
            Platform.listen(descriptor.rawValue, Int32(backlog))
        }
        return self
    }

    public func accept() throws -> Socket {
        let client = try positiveResult {
            Platform.accept(descriptor.rawValue, nil, nil)
        }
        guard let descriptor = Descriptor(rawValue: client) else {
            throw Socket.Error.badDescriptor
        }
        return try Socket(descriptor: descriptor)
    }

    @discardableResult
    public func connect(to address: Address) throws -> Self {
        try withAddress(address) { pointer, size in
            _ = try positiveResult {
                Platform.connect(descriptor.rawValue, pointer, size)
            }
        }
        return self
    }

    public func close() throws {
        try positiveResult {
            Platform.close(descriptor.rawValue)
        }
    }

    func throwIfSocketError() throws {
        var code: Int32 = 0
        var length = socklen_t(MemoryLayout<Int32>.size)
        let result = getsockopt(
            descriptor.rawValue,
            SOL_SOCKET,
            SO_ERROR,
            &code,
            &length
        )
        guard result != -1 else {
            throw Socket.Error()
        }
        guard code == 0 else {
            throw Socket.Error(SystemError(number: Int(code)))
        }
    }

    private func withAddress(
        _ address: Address,
        _ body: (UnsafePointer<sockaddr>, socklen_t) throws -> Void
    ) rethrows {
        switch address {
        case .ip4(let address):
            var address = address
            try withUnsafePointer(to: &address) { pointer in
                try body(rebounded(pointer), sockaddr_in.size)
            }
        case .ip6(let address):
            var address = address
            try withUnsafePointer(to: &address) { pointer in
                try body(rebounded(pointer), sockaddr_in6.size)
            }
        case .unix(let address):
            var address = address
            try withUnsafePointer(to: &address) { pointer in
                try body(rebounded(pointer), sockaddr_un.size)
            }
        }
    }

    @inline(__always)
    @discardableResult
    func positiveResult<Result: SignedInteger>(
        _ task: () throws -> Result
    ) throws -> Result {
        do {
            let result = try task()
            guard result != -1 else {
                throw Socket.Error()
            }
            return result
        } catch let error as SystemError {
            throw Socket.Error(error)
        }
    }
}
