// swift-tools-version: 6.2
import PackageDescription

let package = Package(
    name: "TablyKit",
    defaultLocalization: "en",
    platforms: [.iOS("27.0"), .macOS("27.0"), .tvOS("27.0"), .visionOS("27.0")],
    products: [
        .library(name: "TablyWidgetKit", targets: ["TablyDomain", "TablyDesignSystem"]),
        .library(
            name: "TablyKit",
            targets: [
                "TablyDomain", "TablyData", "FeatureCore", "FeatureSettings", "FeatureStore",
                "AppShell",
            ]),
    ],
    dependencies: [
        .package(url: "https://github.com/airbnb/lottie-spm.git", from: "4.5.0"),
        .package(url: "https://github.com/FluidInference/FluidAudio.git", exact: "0.17.7"),
    ],
    targets: [
        .target(name: "TablyDomain"),
        .target(name: "TablyAPI"),
        .target(name: "TablyMarkdown", resources: [.copy("Resources")]),
        .target(
            name: "TablyData",
            dependencies: [
                "TablyDomain", "TablyAPI",
                .product(
                    name: "FluidAudio", package: "FluidAudio",
                    condition: .when(platforms: [.iOS, .macOS, .visionOS])),
            ],
            resources: [.copy("Resources")]),
        .target(name: "TablyDesignSystem"),
        .target(name: "TablyResource", resources: [.process("Assets")]),
        .target(
            name: "FeatureCore",
            dependencies: [
                "TablyDomain", "TablyDesignSystem", "TablyResource", "TablyMarkdown",
                .product(name: "Lottie", package: "lottie-spm"),
            ]),
        .target(
            name: "FeatureGuides",
            dependencies: ["TablyDomain", "TablyDesignSystem", "FeatureCore"]),
        .target(
            name: "FeatureAccount",
            dependencies: ["TablyDomain", "TablyDesignSystem", "TablyMarkdown", "FeatureCore"]),
        .target(
            name: "FeatureCompose",
            dependencies: ["TablyDomain", "TablyDesignSystem", "TablyMarkdown", "FeatureCore"]),
        .target(
            name: "FeatureContent",
            dependencies: ["TablyDomain", "TablyDesignSystem", "TablyMarkdown", "FeatureCore"]),
        .target(
            name: "FeatureFeed",
            dependencies: ["TablyDomain", "TablyDesignSystem", "TablyMarkdown", "FeatureCore"]),
        .target(
            name: "FeatureHome",
            dependencies: ["TablyDomain", "TablyDesignSystem", "FeatureCore"]),
        .target(
            name: "FeatureLibrary",
            dependencies: ["TablyDomain", "TablyDesignSystem", "FeatureCore"]),
        .target(
            name: "FeatureListen",
            dependencies: ["TablyDomain", "TablyDesignSystem", "FeatureCore"]),
        .target(
            name: "FeatureSources",
            dependencies: ["TablyDomain", "TablyDesignSystem", "TablyMarkdown", "FeatureCore"]),
        .target(
            name: "FeatureStore",
            dependencies: ["TablyDomain", "TablyDesignSystem", "TablyResource", "FeatureCore"]),
        .target(
            name: "FeatureSearch",
            dependencies: ["TablyDomain", "TablyDesignSystem", "FeatureCore"]),
        .target(
            name: "FeatureSettings",
            dependencies: [
                "TablyDomain", "TablyDesignSystem", "TablyResource", "FeatureCore", "FeatureStore",
            ]),
        .target(
            name: "AppShell",
            dependencies: [
                "TablyDomain", "TablyData", "TablyDesignSystem", "FeatureCore",
                "FeatureAccount", "FeatureCompose", "FeatureContent", "FeatureFeed",
                "FeatureGuides", "FeatureHome", "FeatureLibrary", "FeatureListen",
                "FeatureSearch", "FeatureSettings", "FeatureSources", "FeatureStore",
            ]),
        .testTarget(name: "TablyDomainTests", dependencies: ["TablyDomain"]),
        .testTarget(name: "TablyMarkdownTests", dependencies: ["TablyMarkdown"]),
        .testTarget(
            name: "TablyAPITests", dependencies: ["TablyAPI"], resources: [.copy("Fixtures")]),
        .testTarget(
            name: "TablyDataTests", dependencies: ["TablyDomain", "TablyData", "TablyAPI"],
            resources: [.copy("Fixtures")]),
        .testTarget(name: "TablyDesignSystemTests", dependencies: ["TablyDesignSystem"]),
        .testTarget(name: "TablyResourceTests", dependencies: ["TablyResource"]),
        .testTarget(
            name: "FeatureCoreTests",
            dependencies: [
                "TablyDomain", "TablyData", "TablyDesignSystem", "TablyResource", "TablyMarkdown",
                "FeatureCore",
            ]),
        .testTarget(
            name: "FeatureGuidesTests",
            dependencies: ["TablyDomain", "TablyData", "FeatureCore", "FeatureGuides"]),
        .testTarget(
            name: "FeatureAccountTests",
            dependencies: [
                "TablyDomain", "TablyData", "TablyMarkdown", "FeatureCore", "FeatureAccount",
            ]),
        .testTarget(
            name: "FeatureComposeTests",
            dependencies: [
                "TablyDomain", "TablyData", "TablyMarkdown", "FeatureCore", "FeatureCompose",
            ]),
        .testTarget(
            name: "FeatureContentTests",
            dependencies: [
                "TablyDomain", "TablyData", "TablyMarkdown", "FeatureCore", "FeatureContent",
            ]),
        .testTarget(
            name: "FeatureFeedTests",
            dependencies: ["TablyDomain", "TablyData", "FeatureCore", "FeatureFeed"]),
        .testTarget(
            name: "FeatureHomeTests",
            dependencies: ["TablyDomain", "TablyData", "FeatureCore", "FeatureHome"]),
        .testTarget(
            name: "FeatureLibraryTests",
            dependencies: ["TablyDomain", "TablyData", "FeatureCore", "FeatureLibrary"]),
        .testTarget(
            name: "FeatureListenTests",
            dependencies: ["TablyDomain", "TablyData", "FeatureCore", "FeatureListen"]),
        .testTarget(
            name: "FeatureSourcesTests",
            dependencies: ["TablyDomain", "FeatureCore", "FeatureSources"]),
        .testTarget(
            name: "FeatureStoreTests",
            dependencies: ["TablyDomain", "FeatureCore", "FeatureStore"]),
        .testTarget(
            name: "FeatureSearchTests",
            dependencies: ["TablyDomain", "FeatureCore", "FeatureSearch"]),
        .testTarget(
            name: "FeatureSettingsTests",
            dependencies: ["TablyDomain", "TablyData", "FeatureCore", "FeatureSettings"]),
        .testTarget(
            name: "AppShellTests",
            dependencies: ["TablyDomain", "TablyData", "FeatureCore", "AppShell"]),
    ]
)
