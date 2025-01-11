import Testing
@testable import Network

@Test("Port valid")
func portValid() async throws {
    #expect(throws: Never.self) {
        try Port(Int(80))
    }
}

@Test("Port invalid")
func portInvalid() async throws {
    #expect(throws: Port.Error.invalidPort) {
        try Port(Int.max)
    }
}

@Test("Port RawRepresentable")
func portRawRepresentable() async throws {
    #expect((Port.self as Any.Type) is any RawRepresentable<UInt16>.Type)
}

@Test("Port ExpressibleByIntegerLiteral")
func portExpressibleByIntegerLiteral() async throws {
    #expect((Port.self as Any.Type) is any ExpressibleByIntegerLiteral.Type)
}
