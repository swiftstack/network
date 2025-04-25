import Stream

extension TCP {
    public class Client {
        var stream: Stream?

        public let endpoint: Endpoint

        public var isConnected: Bool {
            return stream != nil
        }

        public init(endpoint: Endpoint) {
            self.endpoint = endpoint
        }

        public init(host: Endpoint.Host, port: Port) {
            self.endpoint = .host(host, port: port)
        }

        public enum Error: Swift.Error {
            case alreadyConnected
        }

        @discardableResult
        public func connect() async throws -> Stream {
            guard !isConnected else {
                throw Error.alreadyConnected
            }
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
            let stream = Stream(socket: socket)
            self.stream = stream
            return stream
        }

        public func disconnect() throws {
            if let stream = self.stream {
                try stream.socket.close()
                self.stream = nil
            }
        }
    }
}
