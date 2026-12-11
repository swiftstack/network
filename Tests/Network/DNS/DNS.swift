import Testing
import Event

@testable import Network

@Test("DNS.makeRequest(query:)")
func dnsMakeRequest() async throws {
    Task {
        do {
            let query = Message(domain: "dns.swiftstack.io", type: .a)
            let response = try await DNS.makeRequest(query: query)

            #expect(response.answer.count == 1)

            for answer in response.answer {
                #expect(answer.name == "dns.swiftstack.io")
                #expect(answer.ttl > 0)
                #expect(answer.data == .a(.init(127, 0, 0, 1)))
            }

            #expect(response.authority == [])
            #expect(response.additional == [])
        } catch {
            Issue.record("\(error)")
        }
        await loop.terminate()
    }

    await loop.run()
}

@Test("DNS.resolve(domain:)")
func dnsResolve() async throws {
    Task {
        do {
            let addresses = try await DNS.resolve(domain: "dns.swiftstack.io")
            #expect(addresses.count == 1)
            #expect(addresses.first == .v4(.init(127, 0, 0, 1)))
        } catch {
            Issue.record("\(error)")
        }
        await loop.terminate()
    }

    await loop.run()
}
