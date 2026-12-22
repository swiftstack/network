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
        let reuseAddr = try socket.getOption(.reuseAddr)
        #expect(reuseAddr == true)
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
        let reusePort = try socket.getOption(.reusePort)
        #expect(reusePort == false)
        try socket.setOption(.reusePort, to: true)
        let reusePortSet = try socket.getOption(.reusePort)
        #expect(reusePortSet == true)
    }

    #if os(macOS)
    @Test("socket.noSignalPipe")
    func socketNoSignalPipe() async throws {
        let socket = try Socket()
        let noSignalPipe = try socket.getOption(.noSignalPipe)
        #expect(noSignalPipe == true)
    }
    #endif

    @Test("socket.broadcast")
    func socketBroadcast() async throws {
        let socket = try Socket()
        let broadcast = try socket.getOption(.broadcast)
        #expect(broadcast == false)
        try socket.setOption(.broadcast, to: true)
        let broadcastSet = try socket.getOption(.broadcast)
        #expect(broadcastSet == true)
    }
}
