import _Concurrency
import Platform
import Synchronization

struct DNS {
    static let cache = Cache()

    static let nameservers: [IPAddress] = [.v4(IPv4(8, 8, 8, 8))]

    static func makeRequest(
        query: Message,
        deadline: Instant? = nil,
        server: Socket.Address? = nil
    ) async throws -> Message {
        let server = try server ?? {
            guard let nameserver = nameservers.first else {
                throw DNS.Error.invalidResourceRecord
            }
            return try Socket.Address(nameserver, port: .dns)
        }()
        let socket = try UDP.Socket()
        defer { try? socket.close() }

        let request = query.bytes
        _ = try await socket.send(
            request.span,
            to: server,
            deadline: deadline)
        var buffer = UniqueArray<UInt8>(repeating: 0, count: 1024)
        let result = try await socket.receive(
            into: &buffer,
            deadline: deadline)

        let response = try Message(
            from: buffer.span.extracting(first: result.count))
        guard response.id == query.id else {
            throw DNS.Error.invalidMessage
        }
        guard response.type == .response else {
            throw DNS.Error.invalidMessage
        }
        guard response.kind == query.kind else {
            throw DNS.Error.invalidMessage
        }
        guard !response.isTruncated else {
            throw DNS.Error.truncated
        }
        guard response.responseCode == .noError else {
            throw DNS.Error.invalidResponseCode
        }
        return response
    }

    public static func resolve(
        domain: String,
        type: ResourceType = .a,
        deadline: Instant? = nil,
        server: Socket.Address? = nil
    ) async throws -> [IPAddress] {
        let key = Cache.Key(
            domain: domain,
            type: type.rawValue,
            server: server?.description)
        let now = ContinuousClock.now
        if let addresses = cache.value(for: key, at: now) {
            return addresses
        }

        let response = try await makeRequest(
            query: Message(domain: domain, type: type),
            deadline: deadline,
            server: server)

        var result = [IPAddress]()
        for record in response.answer {
            switch record.data {
            case .a(let address): result.append(.v4(address))
            case .aaaa(let address): result.append(.v6(address))
            case .ns: break
            }
        }

        let ttl = response.answer.map(\.ttl).min() ?? 0
        cache.insert(result, for: key, ttl: ttl, at: ContinuousClock.now)
        return result
    }
}

extension DNS {
    /// A bounded cache keyed by the whole query, so an A result is never
    /// served for an AAAA lookup or for another nameserver.
    final class Cache: Sendable {
        struct Key: Hashable {
            let domain: String
            let type: UInt16
            let server: String?
        }

        struct Entry {
            let addresses: [IPAddress]
            let expires: ContinuousClock.Instant
        }

        private let state = Mutex<[Key: Entry]>([:])
        private let limit = 1024

        func value(
            for key: Key,
            at now: ContinuousClock.Instant
        ) -> [IPAddress]? {
            state.withLock { cache in
                guard let entry = cache[key] else { return nil }
                guard entry.expires > now else {
                    cache[key] = nil
                    return nil
                }
                return entry.addresses
            }
        }

        func insert(
            _ addresses: [IPAddress],
            for key: Key,
            ttl: Int,
            at now: ContinuousClock.Instant
        ) {
            guard !addresses.isEmpty, ttl > 0 else { return }
            let expires = now + .seconds(min(ttl, 300))
            state.withLock { cache in
                if cache.count >= limit {
                    cache.removeAll(keepingCapacity: true)
                }
                cache[key] = Entry(addresses: addresses, expires: expires)
            }
        }
    }
}
