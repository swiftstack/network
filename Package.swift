// swift-tools-version:6.4
import PackageDescription

let package = Package(
    name: "Network",
    platforms: [
        .iOS(.v27),
        .tvOS(.v27),
        .macOS(.v27),
        .watchOS(.v27),
        .visionOS(.v27),
    ],
    products: [
        .library(
            name: "Network",
            targets: ["Network"]),
    ],
    dependencies: [
        .package(
            name: "Platform"),
        .package(
            name: "Event"),
        .package(
            name: "Stream"),
        .package(
            name: "IPC"),
    ],
    targets: [
        .target(
            name: "Network",
            dependencies: [
                .product(name: "Platform", package: "platform"),
                .product(name: "Event", package: "event"),
                .product(name: "Stream", package: "stream"),
            ],
            swiftSettings: [
                .enableExperimentalFeature("Lifetimes"),
                .treatWarning("EmbeddedRestrictions", as: .error)
            ]),
        .testTarget(
            name: "Tests",
            dependencies: [
                .target(name: "Network"),
                .product(name: "IPC", package: "ipc"),
            ]),
        .executableTarget(
            name: "Benchmarks",
            dependencies: [
                .target(name: "Network"),
                .product(name: "Event", package: "event"),
                .product(name: "Stream", package: "stream"),
            ],
            path: "./Benchmarks",
        ),
    ]
)

// MARK: - custom package source

#if canImport(ObjectiveC)
import Darwin.C
#else
import Glibc
#endif

extension Package.Dependency {
    enum Source: String {
        case local, remote, github

        static var `default`: Self { .github }

        var baseUrl: String {
            switch self {
            case .local: return "../"
            case .remote: return "https://swiftstack.io/"
            case .github: return "https://github.com/swiftstack/"
            }
        }

        func url(for name: String) -> String {
            return self == .local
                ? baseUrl + name.lowercased()
                : baseUrl + name.lowercased() + ".git"
        }
    }

    static func package(name: String) -> Package.Dependency {
        guard let pointer = getenv("SWIFTSTACK") else {
            return .package(name: name, source: .default)
        }
        guard let source = Source(rawValue: String(cString: pointer)) else {
            fatalError("Invalid source. Use local, remote or github")
        }
        return .package(name: name, source: source)
    }

    static func package(name: String, source: Source) -> Package.Dependency {
        return source == .local
            ? .package(name: name, path: source.url(for: name))
            : .package(url: source.url(for: name), branch: "dev")
    }
}
