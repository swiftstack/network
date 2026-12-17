extension TCP.Socket {
    @discardableResult
    public func bind(to endpoint: Endpoint) async throws -> Self {
        switch endpoint {
        case .host(let host, let port):
            try await bind(to: host, port: port)
        case .unix(let path):
            try bind(to: try Network.Socket.Address(unix: path))
        }
    }

    @discardableResult
    public func bind(to host: Endpoint.Host, port: Port) async throws -> Self {
        switch host {
        case .address(let address):
            return try bind(to: try Network.Socket.Address(address, port: port))
        case .name(let name):
            let result = try await DNS.resolve(domain: name)
            guard let address = result.first else {
                throw DNS.Error.invalidResourceRecord
            }
            return try bind(to: try Network.Socket.Address(address, port: port))
        }
    }

    @discardableResult
    public func connect(
        to address: IPAddress,
        port: Port,
        deadline: Instant? = nil
    ) async throws -> Self {
        try await connect(
            to: try Network.Socket.Address(address, port: port),
            deadline: deadline)
    }

    @discardableResult
    public func connect(
        to address: String,
        port: Port,
        deadline: Instant? = nil
    ) async throws -> Self {
        try await connect(
            to: try Network.Socket.Address(address, port: port),
            deadline: deadline)
    }

    @discardableResult
    public func connect(
        to address: String,
        deadline: Instant? = nil
    ) async throws -> Self {
        try await connect(
            to: try Network.Socket.Address(address),
            deadline: deadline)
    }
}
