// swift-tools-version: 6.2
import PackageDescription

let package = Package(
    name: "TablyNetworking",
    platforms: [
        .iOS(.v26),
        .macOS(.v26),
        .tvOS(.v26),
        .watchOS(.v26),
        .visionOS(.v26),
    ],
    products: [
        .library(name: "TablyNetworking", targets: ["TablyNetworking"]),
    ],
    dependencies: [
        .package(path: "../TablyDomain"),
        // Nebula primitives drive every request: JSON decode/encode, error wrapping, logging, signposts, URL helpers.
        .package(url: "https://github.com/byescaleira/nebula.git", from: "0.1.0"),
    ],
    targets: [
        .target(name: "TablyNetworking", dependencies: [
            .product(name: "TablyDomain", package: "TablyDomain"),
            .product(name: "Nebula", package: "nebula"),
        ]),
        .testTarget(name: "TablyNetworkingTests", dependencies: ["TablyNetworking"]),
    ],
    swiftLanguageModes: [.v6]
)