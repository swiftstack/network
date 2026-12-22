import Stream

extension TCP {
    /// A connection factory. The connection itself is owned by the returned
    /// `Stream`, so there is never more than one owner of a socket.
    public struct Client: Sendable {
        public let endpoint: Endpoint

        public init(endpoint: Endpoint) {
            self.endpoint = endpoint
        }

        public init(host: Endpoint.Host, port: Port) {
            self.init(endpoint: .host(host, port: port))
        }

        public borrowing func connect() async throws -> Stream {
            let socket = try TCP.Socket()
            switch endpoint {
            case let .host(.address(address), port):
                try await socket.connect(to: address, port: port)
            case let .host(.name(name), port):
                let result = try await DNS.resolve(domain: name)
                guard let address = result.first else {
                    throw DNS.Error.invalidResourceRecord
                }
                try await socket.connect(to: address, port: port)
            case .unix(let path):
                try await socket.connect(to: path)
            }
            return Stream(socket: socket)
        }
    }
}
