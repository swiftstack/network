import Platform

public enum IPAddress: Sendable {
    case v4(IPv4)
    case v6(IPv6)
}

extension IPAddress {
    init?(_ address: String) {
        if let address = in_addr.init(address) {
            self = .v4(IPv4(rawValue: address))
        } else if let address = in6_addr.init(address) {
            self = .v6(IPv6(rawValue: address))
        } else {
            return nil
        }
    }
}

public struct IPv4: Sendable {
    let rawValue: in_addr

    init(rawValue: in_addr) {
        self.rawValue = rawValue
    }

    public init(_ address: UInt32) {
        self.rawValue = in_addr(s_addr: address)
    }

    public init(
        _ fragment1: UInt8,
        _ fragment2: UInt8,
        _ fragment3: UInt8,
        _ fragment4: UInt8
    ) {
        self.init(
            UInt32(fragment1) |
            UInt32(fragment2) << 8 |
            UInt32(fragment3) << 16 |
            UInt32(fragment4) << 24
        )
    }
}

public struct IPv6: Sendable {
    let rawValue: in6_addr

    init(rawValue: in6_addr) {
        self.rawValue = rawValue
    }

    public init(
        _ fragment1: UInt16,
        _ fragment2: UInt16,
        _ fragment3: UInt16,
        _ fragment4: UInt16,
        _ fragment5: UInt16,
        _ fragment6: UInt16,
        _ fragment7: UInt16,
        _ fragment8: UInt16
    ) {
        self.rawValue = in6_addr(
            (
                fragment1.bigEndian,
                fragment2.bigEndian,
                fragment3.bigEndian,
                fragment4.bigEndian,
                fragment5.bigEndian,
                fragment6.bigEndian,
                fragment7.bigEndian,
                fragment8.bigEndian
            )
        )
    }
}

extension IPAddress: CustomStringConvertible {
    public var description: String {
        switch self {
        case .v4(let ipV4): ipV4.description
        case .v6(let ipV6): ipV6.description
        }
    }
}

extension IPv4: CustomStringConvertible {
    public var description: String {
        rawValue.description
    }
}

extension IPv6: CustomStringConvertible {
    public var description: String {
        rawValue.description
    }
}

extension IPv4: Equatable {
    public static func == (lhs: IPv4, rhs: IPv4) -> Bool {
        lhs.rawValue == rhs.rawValue
    }
}

extension IPv6: Equatable {
    public static func == (lhs: IPv6, rhs: IPv6) -> Bool {
        lhs.rawValue == rhs.rawValue
    }
}

extension IPAddress: Equatable {
    public static func == (lhs: IPAddress, rhs: IPAddress) -> Bool {
        switch (lhs, rhs) {
        case let (.v4(lhs), v4(rhs)): lhs == rhs
        case let (.v6(lhs), v6(rhs)): lhs == rhs
        default: false
        }
    }
}
