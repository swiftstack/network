import IPC
import Testing
import Event
import Platform

@testable import Stream
@testable import Network

extension NetworkTests {

    @Test("TCP Socket default")
    func socketDefault() async throws {
        let message = [UInt8]("ping".utf8)
        let ready = Condition()

        Task {
            do {
                let socket = try await TCP.Socket()
                    .bind(to: "127.0.0.1", port: 3010)
                    .listen()
                await ready.notify()

                let client = try await socket.accept()
                var buffer = UniqueArray<UInt8>(
                    repeating: 0,
                    count: message.count)
                let received = try await client.receive(into: &buffer)
                #expect(received == message.count)
                _ = try await client.send(buffer.span)
            } catch {
                Issue.record("\(error)")
                await ready.notify()
                await loop.terminate()
            }
        }

        Task {
            await ready.wait()
            do {
                let socket = try await TCP.Socket()
                    .connect(to: "127.0.0.1", port: 3010)

                let written = try await socket.send(message.span)
                #expect(written == message.count)

                var buffer = UniqueArray<UInt8>(
                    repeating: 0,
                    count: message.count)
                let received = try await socket.receive(into: &buffer)
                #expect(received == message.count)
                let isExpected = matches(buffer, message)
                #expect(isExpected)
            } catch {
                Issue.record("\(error)")
            }
            await loop.terminate()
        }

        await loop.run()
    }

    @Test("TCP Socket IPv4")
    func socketIPv4() async throws {
        let message = [UInt8]("ping".utf8)
        let ready = Condition()

        Task {
            let socket = try await TCP.Socket(family: .inet)
                .bind(to: "127.0.0.1", port: 3001)
                .listen()
            await ready.notify()

            let client = try await socket.accept()
            var buffer = UniqueArray<UInt8>(
                repeating: 0,
                count: message.count)
            let received = try await client.receive(into: &buffer)
            #expect(received == message.count)
            _ = try await client.send(buffer.span)
        }

        Task {
            await ready.wait()
            do {
                let socket = try await TCP.Socket(family: .inet)
                    .connect(to: "127.0.0.1", port: 3001)

                let written = try await socket.send(message.span)
                #expect(written == message.count)

                var buffer = UniqueArray<UInt8>(
                    repeating: 0,
                    count: message.count)
                let received = try await socket.receive(into: &buffer)
                #expect(received == message.count)
                let isExpected = matches(buffer, message)
                #expect(isExpected)
            } catch {
                Issue.record("\(error)")
            }
            await loop.terminate()
        }

        await loop.run()
    }

    @Test("Socket IPv6")
    func socketIPv6() async throws {
        let message = [UInt8]("ping".utf8)
        let ready = Condition()

        Task {
            let socket = try await TCP.Socket(family: .inet6)
                .bind(to: "::1", port: 3003)
                .listen()
            await ready.notify()

            let client = try await socket.accept()
            var buffer = UniqueArray<UInt8>(
                repeating: 0,
                count: message.count)
            let received = try await client.receive(into: &buffer)
            #expect(received == message.count)
            _ = try await client.send(buffer.span)
        }

        Task {
            await ready.wait()
            do {
                let socket = try await TCP.Socket(family: .inet6)
                    .connect(to: "::1", port: 3003)

                let written = try await socket.send(message.span)
                #expect(written == message.count)

                var buffer = UniqueArray<UInt8>(
                    repeating: 0,
                    count: message.count)
                let received = try await socket.receive(into: &buffer)
                #expect(received == message.count)
                let isExpected = matches(buffer, message)
                #expect(isExpected)
            } catch {
                Issue.record("\(error)")
            }
            await loop.terminate()
        }

        await loop.run()
    }

    @Test("Socket Unix")
    func socketUnix() async throws {
        let message = [UInt8]("ping".utf8)

        #if os(macOS)
        let address = "/private/tmp/teststream.sock"
        #else
        let address = "/tmp/teststream.sock"
        #endif

        unlink(address)

        let ready = Condition()

        Task {
            let socket = try await TCP.Socket(family: .local)
                .bind(to: .unix(path: address))
                .listen()

            await ready.notify()

            let client = try await socket.accept()
            var buffer = UniqueArray<UInt8>(
                repeating: 0,
                count: message.count)
            let received = try await client.receive(into: &buffer)
            #expect(received == message.count)
            _ = try await client.send(buffer.span)
        }

        Task {
            await ready.wait()
            do {
                let socket = try await TCP.Socket(family: .local)
                    .connect(to: address)

                let written = try await socket.send(message.span)
                #expect(written == message.count)

                var buffer = UniqueArray<UInt8>(
                    repeating: 0,
                    count: message.count)
                let received = try await socket.receive(into: &buffer)
                #expect(received == message.count)
                let isExpected = matches(buffer, message)
                #expect(isExpected)
            } catch {
                Issue.record("\(error)")
            }
            await loop.terminate()
        }

        await loop.run()
    }

    // AF_UNIX + SOCK_SEQPACKET is not supported on macOS.
    #if os(Linux)
    @Test("Socket Unix Sequenced")
    func socketUnixSequenced() async throws {
        let message = [UInt8]("ping".utf8)

        unlink("/tmp/testsequenced.sock")

        let ready = Condition()

        Task {
            do {
                let socket = try await TCP.Socket(
                    .init(family: .local, type: .sequenced))
                    .bind(to: .unix(path: "/tmp/testsequenced.sock"))
                    .listen()

                await ready.notify()

                let client = try await socket.accept()
                var buffer = UniqueArray<UInt8>(
                    repeating: 0,
                    count: message.count)
                let received = try await client.receive(into: &buffer)
                #expect(received == message.count)
                _ = try await client.send(buffer.span)
            } catch {
                Issue.record("\(error)")
                await ready.notify()
                await loop.terminate()
            }
        }

        Task {
            await ready.wait()
            do {
                let socket = try await TCP.Socket(
                    .init(family: .local, type: .sequenced))
                    .connect(to: "/tmp/testsequenced.sock")

                let written = try await socket.send(message.span)
                #expect(written == message.count)

                var buffer = UniqueArray<UInt8>(
                    repeating: 0,
                    count: message.count)
                let received = try await socket.receive(into: &buffer)
                #expect(received == message.count)
                let isExpected = matches(buffer, message)
                #expect(isExpected)
            } catch {
                Issue.record("\(error)")
            }
            await loop.terminate()
        }

        await loop.run()
    }
    #endif

    @Test("TCP Socket connect refused")
    func socketConnectRefused() async throws {
        let probe = try Socket()
            .bind(to: try Socket.Address("127.0.0.1", port: 0))
        guard case .ip4(let address) = probe.selfAddress else {
            Issue.record("expected an IPv4 address")
            return
        }
        let port = Port(rawValue: address.port)
        try probe.close()

        Task {
            do {
                _ = try await TCP.Socket()
                    .connect(to: "127.0.0.1", port: port)
                Issue.record("connect to a closed port should fail")
            } catch let error as Socket.Error {
                #expect(error == .system(ECONNREFUSED))
            } catch {
                Issue.record("unexpected error: \(error)")
            }
            await loop.terminate()
        }

        await loop.run()
    }
}
