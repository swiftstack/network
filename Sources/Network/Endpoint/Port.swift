public struct Port: RawRepresentable, Sendable {
    let value: UInt16

    enum Error: String, Swift.Error {
        case invalidPort = "port should be less than UIn16.max"
    }

    public init(rawValue: UInt16) {
        value = rawValue
    }

    public var rawValue: UInt16 {
        value
    }

    public init(_ value: Int) throws {
        guard value <= UInt16.max else {
            throw Error.invalidPort
        }
        self.init(rawValue: .init(value))
    }
}

extension Port: ExpressibleByIntegerLiteral {
    public init(integerLiteral value: Int) {
        self.value = .init(value)
    }
}
