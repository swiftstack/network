import IPC
import Testing
import Event
import Platform

@testable import Network

@Test("UDP Socket default")
func udpSocketDefault() async throws {
    let message = [UInt8]("ping".utf8)
    let ready = Condition()

    Task {
        let server = try! Socket.Address("127.0.0.1", port: 3012)
        let socket = try UDP.Socket()
            .bind(to: server)
        await ready.notify()

        let result = try await socket.receive(maxLength: message.count)
        _ = try await socket.send(bytes: result.bytes, to: result.from)
    }

    Task {
        await ready.wait()
        do {
            let server = try! Socket.Address("127.0.0.1", port: 3012)
            let socket = try UDP.Socket()

            let written = try await socket.send(bytes: message, to: server)
            #expect(written == message.count)

            let result = try await socket.receive(maxLength: message.count)
            #expect(result.from == server)
            #expect(result.bytes.count == message.count)
            #expect(result.bytes == message)
        } catch {
            Issue.record("\(error)")
        }
        await loop.terminate()
    }

    await loop.run()
}

@Test("UDP Socket IPv4")
func udpSocketIPv4() async throws {
    let message = [UInt8]("ping".utf8)
    let ready = Condition()

    Task {
        let server = try! Socket.Address("127.0.0.1", port: 3014)
        let socket = try UDP.Socket(family: .inet)
            .bind(to: server)
        await ready.notify()

        let result = try await socket.receive(maxLength: message.count)
        _ = try await socket.send(bytes: result.bytes, to: result.from)
    }

    Task {
        await ready.wait()
        do {
            let server = try! Socket.Address("127.0.0.1", port: 3014)
            let socket = try UDP.Socket(family: .inet)

            let written = try await socket.send(bytes: message, to: server)
            #expect(written == message.count)

            let result = try await socket.receive(maxLength: message.count)
            #expect(result.from == server)
            #expect(result.bytes.count == message.count)
            #expect(result.bytes == message)
        } catch {
            Issue.record("\(error)")
        }
        await loop.terminate()
    }

    await loop.run()
}

@Test("UDP Socket IPv6")
func udpSocketIPv6() async throws {
    let message = [UInt8]("ping".utf8)
    let ready = Condition()

    Task {
        let server = try! Socket.Address("::1", port: 3004)
        let socket = try UDP.Socket(family: .inet6)
            .bind(to: server)
        await ready.notify()

        let result = try await socket.receive(maxLength: message.count)
        _ = try await socket.send(bytes: result.bytes, to: result.from)
    }

    Task {
        await ready.wait()
        do {
            let server = try! Socket.Address("::1", port: 3004)
            let socket = try UDP.Socket(family: .inet6)

            let written = try await socket.send(bytes: message, to: server)
            #expect(written == message.count)

            let result = try await socket.receive(maxLength: message.count)
            #expect(result.from == server)
            #expect(result.bytes.count == message.count)
            #expect(result.bytes == message)
        } catch {
            Issue.record("\(error)")
        }
        await loop.terminate()
    }

    await loop.run()
}

@Test("UDP Socket Unix")
func udpSocketUnix() async throws {
    let message = [UInt8]("ping".utf8)

    #if os(macOS)
    let serverSocket = "/private/tmp/testdatagramserver.sock"
    let clientSocket = "/private/tmp/testdatagramclient.sock"
    #else
    let serverSocket = "/tmp/testdatagramserver.sock"
    let clientSocket = "/tmp/testdatagramclient.sock"
    #endif

    unlink(serverSocket)
    unlink(clientSocket)

    let ready = Condition()

    Task {
        let server = try! Socket.Address(serverSocket)
        let socket = try UDP.Socket(family: .local)
            .bind(to: server)
        await ready.notify()

        let result = try await socket.receive(maxLength: message.count)
        _ = try await socket.send(bytes: result.bytes, to: result.from)
    }

    Task {
        await ready.wait()
        do {
            let server = try! Socket.Address(serverSocket)
            let client = try! Socket.Address(clientSocket)
            let socket = try UDP.Socket(family: .local)
                .bind(to: client)

            let written = try await socket.send(bytes: message, to: server)
            #expect(written == message.count)

            let result = try await socket.receive(maxLength: message.count)
            #expect(result.from == server)
            #expect(result.bytes.count == message.count)
            #expect(result.bytes == message)
        } catch {
            Issue.record("\(error)")
        }
        await loop.terminate()
    }

    await loop.run()
}
