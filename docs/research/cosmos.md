# Cosmos — SwiftUI Design System (byescaleira ecosystem)

**Author:** Rafael Escaleira (`byescaleira` on GitHub) — the same author as the `nebula` Swift foundation/architecture library and `prism` modular Swift package. (Note: the "lucabelezzi" framing in the request was a misattribution; the actual owner is `byescaleira`, and the working dir of this project is `rafael.escaleira`.)

Repo: https://github.com/byescaleira/cosmos · MIT · created 2026-06-22, latest release **0.2.0** (2026-07-20).

## 1. Install via SPM

`Package.swift`:

```swift
dependencies: [
    .package(url: "https://github.com/byescaleira/cosmos.git", from: "0.2.0")
]
// target:
.product(name: "Cosmos", package: "cosmos")
```

- Swift tools 6.3 (builds on Xcode 26 / Swift 6.3 and Xcode 27 / Swift 6.4), language mode v6.
- Platforms: `.iOS(.v26)`, `.macOS(.v26)`, `.tvOS(.v26)`, `.watchOS(.v26)`, `.visionOS(.v26)`.
- Single SPM module (`import Cosmos`), **zero third-party dependencies**, **no UIKit symbols** (haptics via `.sensoryFeedback`, colors via SwiftUI `Color`, fonts via CoreText).
- Versioning policy: **Cosmos major == OS major** (current baseline "Cosmos 26"). `@available(iOS 26, *)` ≈ "available since Cosmos 26". `CosmosTheme.version` pins a design-language look so an app can keep an older visual language on a newer OS.

## 2. What Cosmos provides

**Architecture:** atomic design in one target.
```
Sources/Cosmos/
├── Base/            # Foundation
│   ├── Configuration/   # CosmosConfiguration + 9 behavior contracts
│   ├── Theme/           # CosmosTheme + color/typography/spacing/radius/motion tokens
│   └── Environment/     # @Entry definitions, helpers
├── Atoms/           # CosmosButton, CosmosText, CosmosCard, CosmosList, CosmosToggle, … (~25 atoms)
├── Modifiers/       # .cosmos* view modifiers
└── Resources/       # .xcstrings (en, pt-BR)
```

**Two `Sendable` value types flow through the SwiftUI environment as `@Entry` values:**

- **`CosmosConfiguration`** — nine cross-cutting **behavior** contracts: `CosmosAccessibilityConfiguration`, `CosmosLocalizationConfiguration`, `CosmosLogConfiguration`, `CosmosErrorConfiguration`, `CosmosLoadingConfiguration`, `CosmosEnableConfiguration`, `CosmosHapticsConfiguration`, `CosmosMotionConfiguration`, `CosmosTrackingConfiguration`.
- **`CosmosTheme`** — **visual** tokens + per-component default selectors.

Both default to sensible values, so every atom renders correctly **with no explicit injection**.

**Components (atoms, all `Cosmos`-prefixed):** Button (with `.glass` variant on iOS 26), Card (header/body/footer), DatePicker, Divider, GroupBox, Icon, Label, Link, List, SelectableList, LocalizedText, Menu, Picker (`.tabs` since Cosmos 27), Progress, Section, SecureField, Slider, Stepper, TabView, Text, TextField, TextEditor, Toggle, AsyncImage, ScrollView. Style-protocol-conforming atoms (ButtonStyle, ToggleStyle, LabelStyle, ProgressViewStyle, GroupBoxStyle, MenuStyle, TextFieldStyle) support SE-0299 dot-syntax.

**Color system & dark mode:** `CosmosColorTokens` — semantic tokens: `primary`, `secondary`, `accent`, `background`, `surface`, `success`, `warning`, `error`, `outline`. Defaults are platform-conditional and **adaptive through SwiftUI `Color`** (e.g. `Color(.label)`, `Color(.systemBackground)` on iOS/tvOS, `Color(nsColor:)` on macOS, `Color.primary`/materials on watchOS/visionOS) — so **dark mode comes for free** via the system's dynamic colors. High-contrast variants surface through an app-layer asset catalog; atoms adapt at runtime via `@Environment(\.colorSchemeContrast)` and `ShapeStyle.resolve(in:)`.

**Typography:** `CosmosTypographyTokens` (largeTitle, title, body, caption, …) with Dynamic Type mapping. Ships **no bundled fonts** (defaults to system). Custom fonts: register via `UIAppFonts` in Info.plist or CoreText `CTFontManagerRegisterFontsForURL`, then opt in with `theme.withCustomFont("DMSans-Regular")` or `.cosmosCustomFont("DMSans-Regular")` (resolved via `Font.custom(_:size:relativeTo:)`, so Dynamic Type still scales it).

**Spacing:** `CosmosSpacingTokens` — 4-pt grid: `none=0, xs=4, small=8, medium=12, large=16, xl=24, xxl=32`. Accessed via the `CosmosPadding` selector and `.cosmosPadding(_:)` (apply `@ScaledMetric` at the call site to scale non-text metrics at accessibility sizes).

**Radii:** `CosmosRadiusTokens` — none / small / medium / large / full.

**Motion:** `CosmosMotionTokens` (springs / durations / transitions) accessed via `.cosmosAnimation(.press, value:)`, `.cosmosTransition(.sheet)`, `.cosmosContentTransition(.numericText())`. Atoms never write raw `Animation.spring(...)`. Reduce Motion is respected through a config-aware `CosmosMotionPolicy` (not the bare env value).

**Cross-cutting per atom:** accessibility (`cosmosAccessibilityLabel/Hint/Identifier`), haptics (`.sensoryFeedback`), motion, localization (`CosmosText(_:)` takes a key; `CosmosText(verbatim:)` bypasses), tracking (`cosmosTrackingId` — falls back to a11y id). Condition modifiers `.cosmosEnabled`, `.cosmosVisible`, `.cosmosReadOnly`, `.cosmosLoading` gate atoms consistently.

## 3. Bootstrapping in an app

There is **no `CosmosProvider` type** — the system uses SwiftUI `@Entry` environment values plus focused `.cosmos*` modifiers. Two paths:

**(a) Static theming (default path):** inject/override via environment; mutations happen by replacement (copy, mutate, re-inject).

```swift
import Cosmos
import SwiftUI

@main
struct MyApp: App {
    @State private var configuration = CosmosConfiguration.default
    @State private var theme = CosmosTheme.default

    var body: some Scene {
        WindowGroup {
            ContentView()
                .cosmosConfiguration(configuration)
                .cosmosTheme(theme)
        }
    }
}
```

Subtree overrides read the current theme, mutate a copy, and re-inject — applies to descendants only:

```swift
VStack {
    CosmosButton("Save")   { save() }
    CosmosButton("Cancel") { dismiss() }
}
.cosmosButtonStyle(.glass)
.cosmosControlSize(.large)
.cosmosTextStyle(.headline)
.cosmosPadding(.large)
```

Behavior contract overrides go through `CosmosConfiguration`:

```swift
.environment(\.cosmosConfiguration, .default
    .withEnable(.init(isEnabled: false))
    .withTracking(.init(isEnabled: true)))
```

**(b) Runtime-mutable theming (live theme switching):** wrap `CosmosTheme` in `CosmosThemeObservable` — an `@Observable @MainActor` holder injected through `.environment(_:)` and read with `@Environment(CosmosThemeObservable.self)`:

```swift
@main
struct MyApp: App {
    @State private var theme = CosmosThemeObservable()

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environment(theme)   // not .cosmosTheme(_:); inject the observable
        }
    }
}

struct ContentView: View {
    @Environment(CosmosThemeObservable.self) private var theme

    var body: some View {
        CosmosButton("Toggle style") {
            theme.theme = theme.theme.withButtonStyle(.glass)
        }
    }
}
```

Where the root lives: at the `App`'s top `WindowGroup` content (the whole view tree), so every descendant atom inherits the contracts. No per-feature provider is required.

## 4. Architectural implications for structuring an app

- **One `import Cosmos`, one target.** Base (config + theme + tokens) and the full component library ship together; no need to split packages. Consume atoms directly in feature views.
- **Global contracts, not per-component state.** Behavior and appearance live in two env values; atoms have content-only initializers and read the rest from the environment. Feature views should **not** thread theme structs through view inits — they read `@Environment(\.cosmosTheme)` / use `.cosmos*` modifiers, which keeps call sites lean and lets a subtree override propagate to all descendants.
- **Root injection point is the app's `WindowGroup` content.** Put `.cosmosConfiguration(configuration)` and `.cosmosTheme(theme)` (or `.environment(themeObservable)`) on the root view. Feature modules stay agnostic of how the root is configured.
- **Two distinct concerns to keep separate in app code:**
  - `CosmosConfiguration` = behavior (a11y, localization, logging, errors, loading, enablement, haptics, motion policy, tracking) — think app-level policy.
  - `CosmosTheme` = visual tokens + component-family selectors — think design language. Apps can pin `theme.version` to keep an older look on a newer OS.
- **Mutate by replacement, not by reference.** Both values are `Sendable` structs. For static config, keep them in `@State` at the root and re-inject. For live switching (e.g. user-toggled theme/glass/style), use `CosmosThemeObservable` (`@Observable @MainActor`) — this is the Swift-6-safe mutation path; avoid hand-rolling an `@Observable` wrapper.
- **Feature views consume tokens via selectors, not raw points.** Use `.cosmosPadding(.large)`, `.cosmosTextStyle(.headline)`, `.cosmosButtonStyle(.glass)`, `.cosmosControlSize(.large)` rather than reading `CosmosSpacingTokens.large` / raw `Color` values. Selectors stay on `CosmosTheme` so atoms pick a default look without exposing raw points to feature code.
- **No `CosmosProvider` indirection layer needed.** If the app wants a single seam (e.g. for theming A/B tests or a build-time design-language pin), put a thin wrapper at the app root that constructs `CosmosTheme`/`CosmosConfiguration` and injects them — but the package itself does not prescribe one.
- **Platform gating is the package's job, not the app's.** Atoms guard platform-absent APIs with `#if os()` (Slider/Stepper/TextEditor absent on tvOS/watchOS, Menu on watchOS, etc.); feature code can use the same `Cosmos*` atom across all five platforms without `#if` branches.
- **Companion packages in the same ecosystem:** `byescaleira/nebula` ("clean-room Swift foundation/architecture library") and `byescaleira/prism` ("modular Swift package — foundation, networking, architecture, adaptive UI, media, on-device intelligence"). `byescaleira/ios-spec` is a local Ollama model described as "iOS engineering specialist (Cosmos + Nebula patterns)" — useful signal that the intended app architecture pairs **Nebula for foundation/networking** with **Cosmos for UI**, both consumed as SPM products at the app target.

### Key install + bootstrap snippet (copy-paste)

```swift
// Package.swift
.package(url: "https://github.com/byescaleira/cosmos.git", from: "0.2.0")
// .product(name: "Cosmos", package: "cosmos")

// App root
import Cosmos
import SwiftUI

@main
struct MyApp: App {
    @State private var theme = CosmosThemeObservable()       // or @State CosmosTheme.default

    var body: some Scene {
        WindowGroup {
            RootView()
                .environment(theme)                          // runtime-mutable path
                // static path: .cosmosTheme(.default).cosmosConfiguration(.default)
        }
    }
}

// Feature view
struct WelcomeView: View {
    var body: some View {
        VStack(spacing: 16) {
            CosmosText("Welcome to Cosmos")
            CosmosButton("Continue") { /* … */ }
                .cosmosButtonStyle(.glass)
                .cosmosControlSize(.large)
                .cosmosAccessibilityIdentifier("continue")
            CosmosDivider()
        }
        .cosmosPadding(.large)
    }
}
```

Sources: https://github.com/byescaleira/cosmos · https://github.com/byescaleira/nebula · https://github.com/byescaleira/prism