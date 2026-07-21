// swift-tools-version: 6.2
import PackageDescription

let package = Package(
    name: "TablyInfra",
    platforms: [
        .iOS(.v26),
        .macOS(.v26),
        .tvOS(.v26),
        .watchOS(.v26),
        .visionOS(.v26),
    ],
    products: [
        .library(name: "TablyInfra", targets: ["TablyInfra"]),
    ],
    dependencies: [
        .package(path: "../TablyDomain"),
        .package(url: "https://github.com/byescaleira/nebula.git", from: "0.1.0"),
    ],
    targets: [
        .target(name: "TablyInfra", dependencies: [
            .product(name: "TablyDomain", package: "TablyDomain"),
            .product(name: "Nebula", package: "nebula"),
        ]),
        .testTarget(name: "TablyInfraTests", dependencies: ["TablyInfra"]),
    ],
    swiftLanguageModes: [.v6]
)