// swift-tools-version: 6.2
import PackageDescription

let package = Package(
    name: "FeatureContent",
    platforms: [
        .iOS(.v26),
        .macOS(.v26),
        .tvOS(.v26),
        .watchOS(.v26),
        .visionOS(.v26),
    ],
    products: [
        .library(name: "FeatureContent", targets: ["FeatureContent"]),
    ],
    dependencies: [
        .package(path: "../TablyDomain"),
        .package(url: "https://github.com/byescaleira/cosmos.git", from: "0.2.0"),
    ],
    targets: [
        .target(name: "FeatureContent", dependencies: [
            .product(name: "TablyDomain", package: "TablyDomain"),
            .product(name: "Cosmos", package: "cosmos"),
        ]),
        .testTarget(name: "FeatureContentTests", dependencies: ["FeatureContent"]),
    ],
    swiftLanguageModes: [.v6]
)