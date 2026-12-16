let connections = 64
let messagesPerConnection = 1024
let byteCount = 1024

try await benchmarkTCPServer(
    connections: connections,
    messages: messagesPerConnection,
    byteCount: byteCount)
try await benchmarkTCPStream(
    connections: connections,
    messages: messagesPerConnection,
    byteCount: byteCount)
