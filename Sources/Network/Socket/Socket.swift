import Platform

public struct Socket: ~Copyable, Sendable {
    public let descriptor: Descriptor

    public init(family: Family = .inet, type: Type = .stream) throws {
        try self.init(descriptor: Platform.openSocket(
            family: family.rawValue,
            type: type.rawValue))
    }

    private init(descriptor: consuming Descriptor) throws {
        self.descriptor = descriptor
    #if os(macOS)
        try self.setOption(.noSignalPipe, to: true)
    #endif
        try self.setOption(.reuseAddr, to: true)
        self.isNonBlocking = true
    }

    public func bind(to address: Address) throws {
        do {
            switch address {
            case .ip4(let address): try Platform.bind(descriptor, to: address)
            case .ip6(let address): try Platform.bind(descriptor, to: address)
            case .unix(let address): try Platform.bind(descriptor, to: address)
            }
        } catch let error as SystemError {
            throw Socket.Error(error)
        }
    }

    public func listen(backlog: Int = 256) throws {
        do {
            try Platform.listen(descriptor, backlog: Int32(backlog))
        } catch let error as SystemError {
            throw Socket.Error(error)
        }
    }

    public func accept() throws -> Socket {
        do {
            return try Socket(descriptor: Platform.accept(descriptor))
        } catch let error as SystemError {
            throw Socket.Error(error)
        }
    }

    public func connect(to address: Address) throws {
        do {
            switch address {
            case .ip4(let address): try Platform.connect(descriptor, to: address)
            case .ip6(let address): try Platform.connect(descriptor, to: address)
            case .unix(let address): try Platform.connect(descriptor, to: address)
            }
        } catch let error as SystemError {
            throw Socket.Error(error)
        }
    }

    public func close() throws {
        do {
            try Platform.close(descriptor)
        } catch let error as SystemError {
            throw Socket.Error(error)
        }
    }

    func throwIfSocketError() throws {
        let code: Int32
        do {
            code = try Platform.socketError(descriptor)
        } catch let error as SystemError {
            throw Socket.Error(error)
        }
        guard code == 0 else {
            throw Socket.Error(SystemError(number: Int(code)))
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
