public struct Port: RawRepresentable, Sendable {
    let value: UInt16

    enum Error: String, Swift.Error {
        case invalidPort = "port should be in 0...UInt16.max"
    }

    public init(rawValue: UInt16) {
        value = rawValue
    }

    public var rawValue: UInt16 {
        value
    }

    public init(_ value: Int) throws {
        guard let value = UInt16(exactly: value) else {
            throw Error.invalidPort
        }
        self.init(rawValue: value)
    }
}

extension Port: ExpressibleByIntegerLiteral {
    // UInt16 as the literal type makes an out-of-range literal a compile
    // error instead of a runtime trap.
    public typealias IntegerLiteralType = UInt16

    public init(integerLiteral value: UInt16) {
        self.value = value
    }
}
