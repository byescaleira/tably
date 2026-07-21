// swift-tools-version: 6.2
import PackageDescription

let package = Package(
    name: "FeatureProfile",
    platforms: [
        .iOS(.v26),
        .macOS(.v26),
        .tvOS(.v26),
        .watchOS(.v26),
        .visionOS(.v26),
    ],
    products: [
        .library(name: "FeatureProfile", targets: ["FeatureProfile"]),
    ],
    dependencies: [
        .package(path: "../TablyDomain"),
        .package(url: "https://github.com/byescaleira/cosmos.git", from: "0.2.0"),
    ],
    targets: [
        .target(name: "FeatureProfile", dependencies: [
            .product(name: "TablyDomain", package: "TablyDomain"),
            .product(name: "Cosmos", package: "cosmos"),
        ]),
        .testTarget(name: "FeatureProfileTests", dependencies: ["FeatureProfile"]),
    ],
    swiftLanguageModes: [.v6]
)