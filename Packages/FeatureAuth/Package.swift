// swift-tools-version: 6.2
import PackageDescription

let package = Package(
    name: "FeatureAuth",
    platforms: [
        .iOS(.v26),
        .macOS(.v26),
        .tvOS(.v26),
        .watchOS(.v26),
        .visionOS(.v26),
    ],
    products: [
        .library(name: "FeatureAuth", targets: ["FeatureAuth"]),
    ],
    dependencies: [
        .package(path: "../TablyDomain"),
        // Cosmos is the UI layer (added now so the package compiles; atoms land in UI/ later).
        .package(url: "https://github.com/byescaleira/cosmos.git", from: "0.2.0"),
    ],
    targets: [
        .target(name: "FeatureAuth", dependencies: [
            .product(name: "TablyDomain", package: "TablyDomain"),
            .product(name: "Cosmos", package: "cosmos"),
        ]),
        .testTarget(name: "FeatureAuthTests", dependencies: ["FeatureAuth"]),
    ],
    swiftLanguageModes: [.v6]
)