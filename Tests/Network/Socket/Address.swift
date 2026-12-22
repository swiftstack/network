import IPC
import Testing
import Event
import Platform

@testable import Network

extension NetworkTests {

    @Test("Socket.Address IPv4")
    func socketAddressIPv4() async throws {
        let address = try Socket.Address(ip4: "127.0.0.1", port: 4000)

        var sockaddr = sockaddr_in()
        inet_pton(AF_INET, "127.0.0.1", &sockaddr.sin_addr)
    #if os(macOS)
        sockaddr.sin_len = sa_family_t(sockaddr_in.size)
    #endif
        sockaddr.sin_family = sa_family_t(AF_INET)
        sockaddr.sin_port = UInt16(4000).byteSwapped

        #expect(address == Socket.Address.ip4(sockaddr))
        #expect(address.size == socklen_t(MemoryLayout<sockaddr_in>.size))
        #expect(address.description == "127.0.0.1:4000")
    }

    @Test("Socket.Address IPv6")
    func socketAddressIPv6() async throws {
        let address = try Socket.Address(ip6: "::1", port: 4001)

        var sockaddr = sockaddr_in6()
        inet_pton(AF_INET6, "::1", &sockaddr.sin6_addr)
    #if os(macOS)
        sockaddr.sin6_len = sa_family_t(sockaddr_in6.size)
    #endif
        sockaddr.sin6_family = sa_family_t(AF_INET6)
        sockaddr.sin6_port = UInt16(4001).byteSwapped

        #expect(address == Socket.Address.ip6(sockaddr))
        #expect(address.size == socklen_t(MemoryLayout<sockaddr_in6>.size))
        #expect(address.description == "::1:4001")
    }

    @Test("Socket.Address Unix")
    func socketAddressUnix() async throws {
        unlink("/tmp/testunix")
        let address = try Socket.Address(unix: "/tmp/testunix")

        var bytes = [UInt8]("/tmp/testunix".utf8)
        var sockaddr = sockaddr_un()
        let size = MemoryLayout.size(ofValue: sockaddr.sun_path)
        guard bytes.count < size else {
            throw Socket.Error.invalidArgument
        }
    #if os(macOS)
        sockaddr.sun_len = sa_family_t(sockaddr_un.size)
    #endif
        sockaddr.family = AF_UNIX
        memcpy(&sockaddr.sun_path, &bytes, bytes.count)

        #expect(address == Socket.Address.unix(sockaddr))
        #expect(address.size == socklen_t(MemoryLayout<sockaddr_un>.size))
        #expect(address.description == "/tmp/testunix")

        #expect(throws: Socket.Error.invalidArgument) {
            _ = try Socket.Address(unix: "testunix.com")
        }
    }

    @Test("Socket.Address detect IPv4")
    func socketAddressIPv4Detect() async throws {
        let address = try Socket.Address(ip4: "127.0.0.1", port: 4002)
        let detected = try Socket.Address("127.0.0.1", port: 4002)
        #expect(address == detected)
    }

    @Test("Socket.Address detect IPv6")
    func socketAddressIPv6Detect() async throws {
        let address = try Socket.Address(ip6: "::1", port: 4003)
        let detected = try Socket.Address("::1", port: 4003)
        #expect(address == detected)
    }

    @Test("Socket.Address detect unix")
    func socketAddressUnixDetect() async throws {
        unlink("/tmp/testunixdetect")
        let address = try Socket.Address(unix: "/tmp/testunixdetect")
        let detected = try Socket.Address("/tmp/testunixdetect")
        #expect(address == detected)
    }

    @Test("Socket.Address detect localhost")
    func socketAddressLocal() async throws {
        let ready = Condition()
        let serverPort = Port(rawValue: .random(in: 20000...60000))
        let clientPort = Port(rawValue: .random(in: 20000...60000))

        let server = Task {
            let socket = try await TCP.Socket()
                .reusePort()
                .bind(to: "127.0.0.1", port: serverPort)
                .listen()
            await ready.notify()

            _ = try await socket.accept()
        }

        let client = Task {
            await ready.wait()
            do {
                let socket = try TCP.Socket()
                _ = try await socket
                    .reusePort()
                    .bind(to: "127.0.0.1", port: clientPort)
                    .connect(to: "127.0.0.1", port: serverPort)

                var sockaddr = sockaddr_in()
                inet_pton(AF_INET, "127.0.0.1", &sockaddr.sin_addr)
                sockaddr.sin_port = clientPort.rawValue.byteSwapped
                sockaddr.sin_family = sa_family_t(AF_INET)
                #if os(macOS)
                sockaddr.sin_len = 16
                #endif

                #expect(socket.selfAddress == Socket.Address.ip4(sockaddr))
            } catch {
                Issue.record("\(error)")
            }
        }

        try await server.value
        await client.value
    }

    @Test("Socket.Address detect remote")
    func socketAddressRemote() async throws {
        let ready = Condition()
        let serverPort = Port(rawValue: .random(in: 20000...60000))
        let clientPort = Port(rawValue: .random(in: 20000...60000))

        let server = Task {
            let socket = try await TCP.Socket()
                .reusePort()
                .bind(to: "127.0.0.1", port: serverPort)
                .listen()
            await ready.notify()

            _ = try await socket.accept()
        }

        let client = Task {
            await ready.wait()
            do {
                let socket = try TCP.Socket()
                _ = try await socket
                    .reusePort()
                    .bind(to: "127.0.0.1", port: clientPort)
                    .connect(to: "127.0.0.1", port: serverPort)

                var sockaddr = sockaddr_in()
                inet_pton(AF_INET, "127.0.0.1", &sockaddr.sin_addr)
                sockaddr.sin_port = serverPort.rawValue.byteSwapped
                sockaddr.sin_family = sa_family_t(AF_INET)
                #if os(macOS)
                sockaddr.sin_len = 16
                #endif

                #expect(socket.peerAddress == Socket.Address.ip4(sockaddr))
            } catch {
                Issue.record("\(error)")
            }
        }

        try await server.value
        await client.value
    }

    @Test("Socket.Address detect localhost v6")
    func socketAddressV6Local() async throws {
        let ready = Condition()
        let serverPort = Port(rawValue: .random(in: 20000...60000))
        let clientPort = Port(rawValue: .random(in: 20000...60000))

        let server = Task {
            let socket = try await TCP.Socket(family: .inet6)
                .reusePort()
                .bind(to: "::1", port: serverPort)
                .listen()
            await ready.notify()

            _ = try await socket.accept()
        }

        let client = Task {
            await ready.wait()
            do {
                let socket = try TCP.Socket(family: .inet6)
                _ = try await socket
                    .reusePort()
                    .bind(to: "::1", port: clientPort)
                    .connect(to: "::1", port: serverPort)

                var sockaddr = sockaddr_in6()
                inet_pton(AF_INET6, "::1", &sockaddr.sin6_addr)
                sockaddr.sin6_port = clientPort.rawValue.byteSwapped
                sockaddr.sin6_family = sa_family_t(AF_INET6)
                #if os(macOS)
                sockaddr.sin6_len = 28
                #endif

                #expect(socket.selfAddress == Socket.Address.ip6(sockaddr))
            } catch {
                Issue.record("\(error)")
            }
        }

        try await server.value
        await client.value
    }

    @Test("Socket.Address detect remote v6")
    func socketAddressV6Remote() async throws {
        let ready = Condition()
        let serverPort = Port(rawValue: .random(in: 20000...60000))
        let clientPort = Port(rawValue: .random(in: 20000...60000))

        let server = Task {
            let socket = try await TCP.Socket(family: .inet6)
                .reusePort()
                .bind(to: "::1", port: serverPort)
                .listen()
            await ready.notify()

            _ = try await socket.accept()
        }

        let client = Task {
            await ready.wait()
            do {
                let socket = try TCP.Socket(family: .inet6)
                _ = try await socket
                    .reusePort()
                    .bind(to: "::1", port: clientPort)
                    .connect(to: "::1", port: serverPort)

                var sockaddr = sockaddr_in6()
                inet_pton(AF_INET6, "::1", &sockaddr.sin6_addr)
                sockaddr.sin6_port = serverPort.rawValue.byteSwapped
                sockaddr.sin6_family = sa_family_t(AF_INET6)
                #if os(macOS)
                sockaddr.sin6_len = 28
                #endif

                #expect(socket.peerAddress == Socket.Address.ip6(sockaddr))
            } catch {
                Issue.record("\(error)")
            }
        }

        try await server.value
        await client.value
    }
}
