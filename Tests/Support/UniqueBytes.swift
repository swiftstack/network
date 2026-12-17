func matches(
    _ actual: borrowing UniqueArray<UInt8>,
    _ expected: [UInt8]
) -> Bool {
    guard actual.count == expected.count else {
        return false
    }
    for index in expected.indices where actual[index] != expected[index] {
        return false
    }
    return true
}

func matches(
    _ actual: borrowing UniqueArray<UInt8>,
    _ expected: borrowing UniqueArray<UInt8>
) -> Bool {
    actual == expected
}
