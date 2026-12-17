import Platform

public struct Socket: Sendable {
    public let descriptor: Descriptor

    public init(family: Family = .inet, type: Type = .stream) throws {
        let fd = socket(family.rawValue, type.rawValue, 0)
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
        var copy = address
        try positiveResult {
            Platform.bind(descriptor.rawValue, rebounded(&copy), address.size)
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
        var copy = address
        try positiveResult {
            Platform.connect(descriptor.rawValue, rebounded(&copy), copy.size)
        }
        return self
    }

    public func close() throws {
        try positiveResult {
            Platform.close(descriptor.rawValue)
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
