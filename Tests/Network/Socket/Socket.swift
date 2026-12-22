import Testing
import Platform

@testable import Network

extension NetworkTests {

    @Test("Socket")
    func socket() async throws {
        var socket = try Socket()
        try socket.bind(to: "127.0.0.1", port: 3000)
        #expect(try .ip4(.init("127.0.0.1", 3000)) == socket.selfAddress)
        let isNonBlocking = socket.isNonBlocking
        #expect(isNonBlocking)
    }

    @Test("socket.reuseAddr")
    func socketReuseAddr() async throws {
        let socket = try Socket()
        #expect(socket.reuseAddr == true)
    }

    @Test("unix socket.reuseAddr")
    func unixSocketReuseAddr() async throws {
        unlink("/tmp/unix1")
        try Socket(family: .local).bind(to: "/tmp/unix1")
        #expect(throws: Socket.Error.alreadyInUse) {
            try Socket(family: .local).bind(to: "/tmp/unix1")
        }
    }

    @Test("socket.reusePort")
    func socketReusePort() async throws {
        let socket = try Socket()
        #expect(socket.reusePort == false)
        socket.reusePort = true
        #expect(socket.reusePort == true)
    }

    #if os(macOS)
    @Test("socket.noSignalPipe")
    func socketNoSignalPipe() async throws {
        let socket = try Socket()
        #expect(socket.noSignalPipe == true)
    }
    #endif

    @Test("socket.broadcast")
    func socketBroadcast() async throws {
        let socket = try Socket()
        #expect(socket.broadcast == false)
        socket.broadcast = true
        #expect(socket.broadcast == true)
    }
}
