import Platform

// MARK: convert

func rebounded<T>(
    _ pointer: UnsafePointer<T>
) -> UnsafePointer<sockaddr> {
    UnsafeRawPointer(pointer).assumingMemoryBound(to: sockaddr.self)
}

func rebounded<T>(
    _ pointer: UnsafeMutablePointer<T>
) -> UnsafeMutablePointer<sockaddr> {
    UnsafeMutableRawPointer(pointer).assumingMemoryBound(to: sockaddr.self)
}

extension in_addr {
    init?(_ address: String) {
        var addr = in_addr()
        switch inet_pton(AF_INET, address, &addr) {
        case 1: self = addr
        default: return nil
        }
    }
}

extension in6_addr {
    init?(_ address: String) {
        var addr6 = in6_addr()
        switch inet_pton(AF_INET6, address, &addr6) {
        case 1: self = addr6
        default: return nil
        }
    }
}

// MARK: convenience initializers

extension sockaddr_in {
    init(_ storage: sockaddr_storage) {
        var storage = storage
        var sockaddr = sockaddr_in()
        memcpy(&sockaddr, &storage, Int(sockaddr_in.size))
        self = sockaddr
    }
}

extension sockaddr_in6 {
    init(_ storage: sockaddr_storage) {
        var storage = storage
        var sockaddr = sockaddr_in6()
        memcpy(&sockaddr, &storage, Int(sockaddr_in6.size))
        self = sockaddr
    }
}

extension sockaddr_un {
    init(_ storage: sockaddr_storage) {
        var storage = storage
        var sockaddr = sockaddr_un()
        memcpy(&sockaddr, &storage, Int(sockaddr_un.size))
        self = sockaddr
    }
}

// MARK: convenience properties

extension sockaddr_storage {
    static var size: socklen_t {
        socklen_t(MemoryLayout<sockaddr_storage>.size)
    }
}

extension sockaddr_in {
    var address: String {
        self.sin_addr.description
    }

    var port: UInt16 {
        get { return self.sin_port.bigEndian }
        set { self.sin_port = in_port_t(newValue).bigEndian }
    }

    var family: Int32 {
        get { return Int32(self.sin_family) }
        set { self.sin_family = sa_family_t(newValue) }
    }

    static var size: socklen_t {
        socklen_t(MemoryLayout<sockaddr_in>.size)
    }

    public init(_ address: in_addr, _ port: UInt16) throws {
        var sockaddr = sockaddr_in()
    #if os(macOS)
        sockaddr.sin_len = UInt8(MemoryLayout<sockaddr_in>.size)
    #endif
        sockaddr.family = AF_INET
        sockaddr.sin_addr = address
        sockaddr.port = port
        self = sockaddr
    }

    public init(_ address: String, _ port: Port) throws {
        guard let address = in_addr(address) else {
            throw Socket.Error.invalidArgument
        }
        try self.init(address, port.rawValue)
    }
}

extension sockaddr_in6 {
    var address: String {
        sin6_addr.description
    }

    var port: UInt16 {
        get { self.sin6_port.bigEndian }
        set { self.sin6_port = in_port_t(newValue).bigEndian }
    }

    var family: Int32 {
        get { Int32(self.sin6_family) }
        set { self.sin6_family = sa_family_t(newValue) }
    }

    static var size: socklen_t {
        socklen_t(MemoryLayout<sockaddr_in6>.size)
    }

    public init(_ address: in6_addr, _ port: UInt16) throws {
        var sockaddr = sockaddr_in6()
    #if os(macOS)
        sockaddr.sin6_len = UInt8(MemoryLayout<sockaddr_in6>.size)
    #endif
        sockaddr.family = AF_INET6
        sockaddr.sin6_addr = address
        sockaddr.port = port
        self = sockaddr
    }

    public init(_ address: String, _ port: Port) throws {
        guard let address = in6_addr(address) else {
            throw Socket.Error.invalidArgument
        }
        try self.init(address, port.rawValue)
    }
}

extension sockaddr_un {
    var address: String {
        var path = self.sun_path
        return withUnsafeBytes(of: &path) { buffer in
            let index = buffer.firstIndex(of: 0) ?? buffer.endIndex
            guard index > buffer.startIndex else { return .init() }
            return .init(decoding: buffer[..<index], as: UTF8.self)
        }
    }

    var family: Int32 {
        get { Int32(self.sun_family) }
        set { self.sun_family = sa_family_t(newValue) }
    }

    static var size: socklen_t {
        socklen_t(MemoryLayout<sockaddr_un>.size)
    }

    public init(_ address: String) throws {
        guard address.starts(with: "/") else {
            throw Socket.Error.invalidArgument
        }
        let bytes = address.utf8.span
        var sockaddr = sockaddr_un()
        let size = MemoryLayout.size(ofValue: sockaddr.sun_path)
        guard bytes.count < size else {
            throw Socket.Error.invalidArgument
        }
    #if os(macOS)
        sockaddr.sun_len = UInt8(sockaddr_un.size)
#endif
        sockaddr.family = AF_UNIX
        withUnsafeMutableBytes(of: &sockaddr.sun_path) { buffer in
            var destination = MutableSpan<UInt8>(_unsafeBytes: buffer)
            destination.updateSubrange(0..<bytes.count, copying: bytes)
        }
        self = sockaddr
    }
}

// MARK: CustomStringConvertible

extension sockaddr_in: @retroactive CustomStringConvertible {}
extension sockaddr_in6: @retroactive CustomStringConvertible {}
extension in_addr: @retroactive CustomStringConvertible {}
extension in6_addr: @retroactive CustomStringConvertible {}

extension sockaddr_in {
    public var description: String {
        "\(address):\(port)"
    }
}

extension sockaddr_in6 {
    public var description: String {
        "\(address):\(port)"
    }
}

extension in_addr {
    public var description: String {
        .init(unsafeUninitializedCapacity: Int(INET_ADDRSTRLEN)) { buffer in
            buffer.initialize(repeating: 0)
            var addr = self
            guard
                inet_ntop(
                    AF_INET,
                    &addr,
                    buffer.baseAddress,
                    socklen_t(INET_ADDRSTRLEN)
                ) != nil
            else {
                return 0
            }
            return buffer.firstIndex(of: 0) ?? 0
        }
    }
}

extension in6_addr {
    public var description: String {
        .init(unsafeUninitializedCapacity: Int(INET6_ADDRSTRLEN)) { buffer in
            buffer.initialize(repeating: 0)
            var addr = self
            guard
                inet_ntop(
                    AF_INET6,
                    &addr,
                    buffer.baseAddress,
                    socklen_t(INET6_ADDRSTRLEN)
                ) != nil
            else {
                return 0
            }
            return buffer.firstIndex(of: 0) ?? 0
        }
    }
}

extension in6_addr {
    init(
        _ addr16:
            (UInt16, UInt16, UInt16, UInt16, UInt16, UInt16, UInt16, UInt16)
    ) {
        #if os(Linux)
            self = in6_addr(
                __in6_u: in6_addr.__Unnamed_union___in6_u(
                    __u6_addr16: (addr16)
                )
            )
        #else
            self = in6_addr(
                __u6_addr: in6_addr.__Unnamed_union___u6_addr(
                    __u6_addr16: (addr16)
                )
            )
        #endif
    }
}

// Equatable

extension in_addr: @retroactive Equatable {}
extension in6_addr: @retroactive Equatable {}

protocol NativeStructEquatable {}
extension in_addr: NativeStructEquatable {}
extension in6_addr: NativeStructEquatable {}

// Compare the fields, not the raw bytes: the C structs contain padding and
// the unix path has trailing garbage after the terminating zero.
extension sockaddr_in: @retroactive Equatable {
    public static func == (lhs: Self, rhs: Self) -> Bool {
        lhs.sin_family == rhs.sin_family
            && lhs.sin_port == rhs.sin_port
            && lhs.sin_addr == rhs.sin_addr
    }
}

extension sockaddr_in6: @retroactive Equatable {
    public static func == (lhs: Self, rhs: Self) -> Bool {
        lhs.sin6_family == rhs.sin6_family
            && lhs.sin6_port == rhs.sin6_port
            && lhs.sin6_addr == rhs.sin6_addr
            && lhs.sin6_scope_id == rhs.sin6_scope_id
    }
}

extension sockaddr_un: @retroactive Equatable {
    public static func == (lhs: Self, rhs: Self) -> Bool {
        lhs.sun_family == rhs.sun_family
            && lhs.address == rhs.address
    }
}

extension NativeStructEquatable {
    public static func == (lhs: Self, rhs: Self) -> Bool {
        withUnsafeBytes(of: lhs) { lhs in
            withUnsafeBytes(of: rhs) { rhs in
                lhs.elementsEqual(rhs)
            }
        }
    }
}
