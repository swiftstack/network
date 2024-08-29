import Testing
import Event

@testable import Network

@Test("DNS.makeRequest(query:")
func dnsMakeRequest() async throws {
    Task {
        let query = Message(domain: "example.com", type: .a)
        let response = try await DNS.makeRequest(query: query)

        #expect(response.answer.count == 1)

        for answer in response.answer {
            #expect(answer.name == "example.com")
            #expect(answer.ttl > 0)
            #expect(answer.data == .a(.init(93, 184, 215, 14)))
        }

        #expect(response.authority == [])
        #expect(response.additional == [])

        await loop.terminate()
    }

    await loop.run()
}

@Test("DNS.resolve(domain:")
func dnsResolve() async throws {
    Task {
        let addresses = try await DNS.resolve(domain: "example.com")
        #expect(addresses.count == 1)
        #expect(addresses.first == .v4(.init(93, 184, 215, 14)))

        await loop.terminate()
    }

    await loop.run()
}
