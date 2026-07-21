// swift-tools-version: 6.2
import PackageDescription

let package = Package(
    name: "TablyDomain",
    platforms: [
        .iOS(.v26),
        .macOS(.v26),
        .tvOS(.v26),
        .watchOS(.v26),
        .visionOS(.v26),
    ],
    products: [
        .library(name: "TablyDomain", targets: ["TablyDomain"]),
    ],
    dependencies: [
        // Nebula = the author's foundation/architecture library (logging, errors, JSON, standards).
        // Used here only for `NebulaError` as the single shared error envelope across Domain/Networking/Features.
        .package(url: "https://github.com/byescaleira/nebula.git", from: "0.1.0"),
    ],
    targets: [
        .target(name: "TablyDomain", dependencies: [
            .product(name: "Nebula", package: "nebula"),
        ]),
        .testTarget(name: "TablyDomainTests", dependencies: ["TablyDomain"]),
    ],
    swiftLanguageModes: [.v6]
)