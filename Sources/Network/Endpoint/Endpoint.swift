public enum Endpoint: Sendable {
    case host(Host, port: Port)
    case unix(path: String)

    public enum Host: Sendable {
        case name(String)
        case address(IPAddress)
    }
}

extension Endpoint: RawRepresentable {
    public var rawValue: String {
        switch self {
        case .host(let host, let port): "\(host.rawValue):\(port.rawValue)"
        case .unix(path: let path): path
        }
    }

    public init(rawValue: String) {
        if rawValue.starts(with: "/") {
            self = .unix(path: rawValue)
        } else {
            self = .init(rawValue: rawValue)
        }
    }
}

extension Endpoint.Host: RawRepresentable {
    public var rawValue: String {
        switch self {
        case .name(let name): name
        case .address(let address): address.description
        }
    }

    public init(rawValue: String) {
        guard let address = IPAddress(rawValue) else {
            self = .name(rawValue)
            return
        }
        self = .address(address)
    }
}

extension Endpoint.Host: ExpressibleByStringLiteral {
    public init(stringLiteral host: String) {
        self.init(rawValue: host)
    }
}
