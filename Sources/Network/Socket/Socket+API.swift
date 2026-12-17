import Platform

extension Socket {
    @discardableResult
    public func bind(to address: String, port: Port) throws -> Self {
        try bind(to: try Address(address, port: port))
    }

    @discardableResult
    public func bind(to address: String) throws -> Self {
        try bind(to: try Address(unix: address))
    }
}

extension Socket {
    @discardableResult
    public func connect(to address: String, port: Port) throws -> Self {
        try connect(to: try Address(address, port: port))
    }

    @discardableResult
    public func connect(to address: String) throws -> Self {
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
