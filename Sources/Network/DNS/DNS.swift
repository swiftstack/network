import Platform

struct DNS {
    // FIXME:
    @MainActor
    static var cache = [String: [IPAddress]]()

    static let nameservers: [IPAddress] = [.v4(IPv4(8, 8, 8, 8))]

    static func makeRequest(
        query: Message,
        deadline: Instant? = nil
    ) async throws -> Message {
        guard let nameserver = nameservers.first else {
            throw DNS.Error.invalidResourceRecord
        }
        let server = try Socket.Address(nameserver, port: .dns)
        let socket = try UDP.Socket()

        let request = query.bytes
        _ = try await socket.send(
            bytes: request.span,
            to: server,
            deadline: deadline)
        var buffer = UniqueArray<UInt8>(repeating: 0, count: 1024)
        let result = try await socket.receive(
            into: &buffer,
            deadline: deadline)

        return try Message(
            from: buffer.span.extracting(first: result.count))
    }

    public static func resolve(
        domain: String,
        type: ResourceType = .a,
        deadline: Instant? = nil
    ) async throws -> [IPAddress] {
        // TODO: separate by resource type
        guard await cache[domain] == nil else {
            return await cache[domain]!
        }

        let response = try await makeRequest(
            query: Message(domain: domain, type: type),
            deadline: deadline)

        let result = response.answer.reduce([IPAddress]()) { result, next in
            var result = result
            if case let .a(address) = next.data {
                result.append(.v4(address))
            } else if case let .aaaa(address) = next.data {
                result.append(.v6(address))
            }
            return result
        }

        await MainActor.run {
            cache[domain] = result
        }
        return result
    }
}
