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
        case .host(let host, let port):
            switch host {
            case .address(.v6):
                return "[\(host.rawValue)]:\(port.rawValue)"
            default:
                return "\(host.rawValue):\(port.rawValue)"
            }
        case .unix(path: let path): return path
        }
    }

    public init?(rawValue: String) {
        if rawValue.starts(with: "/") {
            self = .unix(path: rawValue)
            return
        }

        let hostPart: String
        let portPart: String
        let wasBracketed = rawValue.hasPrefix("[")

        if wasBracketed {
            guard let closing = rawValue.firstIndex(of: "]") else {
                return nil
            }
            let afterClosing = rawValue.index(after: closing)
            guard afterClosing < rawValue.endIndex,
                  rawValue[afterClosing] == ":"
            else {
                return nil
            }
            hostPart = String(
                rawValue[rawValue.index(after: rawValue.startIndex)..<closing])
            portPart = String(
                rawValue[rawValue.index(after: afterClosing)...])
        } else {
            guard let colon = rawValue.lastIndex(of: ":") else {
                return nil
            }
            hostPart = String(rawValue[..<colon])
            portPart = String(rawValue[rawValue.index(after: colon)...])
        }

        guard !hostPart.isEmpty,
              let portValue = UInt16(portPart)
        else {
            return nil
        }

        let host = Endpoint.Host(rawValue: hostPart)
        if wasBracketed {
            guard case .address(.v6) = host else {
                return nil
            }
        }
        self = .host(host, port: Port(rawValue: portValue))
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
