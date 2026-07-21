// swift-tools-version: 6.2
import PackageDescription

let package = Package(
    name: "FeatureFeed",
    platforms: [
        .iOS(.v26),
        .macOS(.v26),
        .tvOS(.v26),
        .watchOS(.v26),
        .visionOS(.v26),
    ],
    products: [
        .library(name: "FeatureFeed", targets: ["FeatureFeed"]),
    ],
    dependencies: [
        .package(path: "../TablyDomain"),
        .package(url: "https://github.com/byescaleira/cosmos.git", from: "0.2.0"),
    ],
    targets: [
        .target(name: "FeatureFeed", dependencies: [
            .product(name: "TablyDomain", package: "TablyDomain"),
            .product(name: "Cosmos", package: "cosmos"),
        ]),
        .testTarget(name: "FeatureFeedTests", dependencies: ["FeatureFeed"]),
    ],
    swiftLanguageModes: [.v6]
)