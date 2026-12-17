import Platform

public final class Socket: Sendable {
    public let descriptor: Descriptor

    public convenience init(family: Family = .inet, type: Type = .stream) throws {
        let descriptor = try Platform.openSocket(
            family: family.rawValue,
            type: type.rawValue)
        try self.init(descriptor: descriptor)
    }

    private init(descriptor: consuming Descriptor) throws {
        self.descriptor = descriptor
    #if os(macOS)
        self.noSignalPipe = true
    #endif
        self.reuseAddr = true
        self.isNonBlocking = true
    }

    @discardableResult
    public func bind(to address: Address) throws -> Self {
        do {
            switch address {
            case .ip4(let address): try Platform.bind(descriptor, to: address)
            case .ip6(let address): try Platform.bind(descriptor, to: address)
            case .unix(let address): try Platform.bind(descriptor, to: address)
            }
        } catch let error as SystemError {
            throw Socket.Error(error)
        }
        return self
    }

    @discardableResult
    public func listen(backlog: Int = 256) throws -> Self {
        do {
            try Platform.listen(descriptor, backlog: Int32(backlog))
        } catch let error as SystemError {
            throw Socket.Error(error)
        }
        return self
    }

    public func accept() throws -> Socket {
        do {
            return try Socket(descriptor: Platform.accept(descriptor))
        } catch let error as SystemError {
            throw Socket.Error(error)
        }
    }

    @discardableResult
    public func connect(to address: Address) throws -> Self {
        do {
            switch address {
            case .ip4(let address): try Platform.connect(descriptor, to: address)
            case .ip6(let address): try Platform.connect(descriptor, to: address)
            case .unix(let address): try Platform.connect(descriptor, to: address)
            }
        } catch let error as SystemError {
            throw Socket.Error(error)
        }
        return self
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
