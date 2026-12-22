import Platform

extension Socket {
    public func bind(to address: String, port: Port) throws {
        try bind(to: try Address(address, port: port))
    }

    public func bind(to address: String) throws {
        try bind(to: try Address(unix: address))
    }
}

extension Socket {
    public func connect(to address: String, port: Port) throws {
        try connect(to: try Address(address, port: port))
    }

    public func connect(to address: String) throws {
        try connect(to: try Address(address))
    }
}

extension Socket {
    public func send(_ bytes: Span<UInt8>) throws -> Int {
        return try positiveResult {
            try Platform.send(descriptor, bytes, flags: noSignal)
        }
    }

    public func send(_ bytes: Span<UInt8>, to address: Address) throws -> Int {
        switch address {
        case .ip4(let address):
            return try positiveResult {
                try Platform.send(
                    descriptor,
                    bytes,
                    to: address,
                    flags: noSignal)
            }
        case .ip6(let address):
            return try positiveResult {
                try Platform.send(
                    descriptor,
                    bytes,
                    to: address,
                    flags: noSignal)
            }
        case .unix(let address):
            return try positiveResult {
                try Platform.send(
                    descriptor,
                    bytes,
                    to: address,
                    flags: noSignal)
            }
        }
    }
}

extension Socket {
    public func receive(to buffer: inout MutableSpan<UInt8>) throws -> Int {
        return try positiveResult {
            try Platform.receive(descriptor, to: &buffer)
        }
    }

    public func receive(
        to buffer: inout MutableSpan<UInt8>
    ) throws -> (count: Int, from: Address) {
        var storage = sockaddr_storage()
        let received = try positiveResult {
            try Platform.receive(
                descriptor,
                to: &buffer,
                from: &storage)
        }
        guard let address = Address(storage) else {
            throw Socket.Error.invalidArgument
        }
        return (received, address)
    }
}
