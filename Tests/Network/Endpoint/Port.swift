import Testing
@testable import Network

extension NetworkTests {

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

    @Test("Port zero and negative")
    func portZeroAndNegative() async throws {
        let zero = 0
        #expect(try Port(zero).rawValue == 0)
        let negative = -1
        #expect(throws: Port.Error.invalidPort) {
            try Port(negative)
        }
    }

    @Test("Port upper bound")
    func portUpperBound() async throws {
        let port = try Port(Int(UInt16.max))
        #expect(port.rawValue == UInt16.max)
        #expect(throws: Port.Error.invalidPort) {
            try Port(Int(UInt16.max) + 1)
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
}
