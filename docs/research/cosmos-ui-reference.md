# Cosmos UI — conversion reference for tably

Derived from the checked-out Cosmos source at
`Packages/*/.build/checkouts/cosmos/Sources/Cosmos/`. Use this when converting any
feature's `UI/*.swift` from plain SwiftUI to Cosmos atoms.

## Root injection (already done in `TablyApp.swift`)

```swift
RootView(container: container)
    .environment(\.cosmosConfiguration, .default)
    .environment(\.cosmosTheme, .default)
```

Atoms read `@Environment(\.cosmosConfiguration)` / `@Environment(\.cosmosTheme)`.
There is **no** `.cosmosConfiguration(_:)` View modifier — injection is via
`.environment(\.…, .default)`. To read the theme in a view for token values
(secondary color, etc.): `@Environment(\.cosmosTheme) private var theme`.

## Atoms and their public inits (the ones tably uses)

### Text / labels / icon / divider / progress

- `CosmosText(_ key: String)` — localized key. `CosmosText(verbatim: String)` —
  non-localized. Reads `theme.textStyle` (default `.body`). Set a style with
  `.cosmosTextStyle(.headline)` etc.
- `CosmosTextStyle` cases: `largeTitle, title, title2, title3, headline,
  subheadline, body, callout, caption, caption2, footnote`.
- `CosmosLabel(_ titleKey: String, systemImage: String)` /
  `CosmosLabel(verbatim: String, systemImage: String)` /
  `CosmosLabel { title } icon: { icon }` (custom). Wraps `Label`.
- `CosmosIcon(systemName: String)` / `CosmosIcon(systemName:variableValue:)` /
  `CosmosIcon { Image(...) }` (apply `.resizable` etc. inside). Foreground =
  `theme.colors.primary`; size follows `theme.textStyle` (`.cosmosTextStyle(.largeTitle)`).
- `CosmosDivider()` — wraps `Divider`, decorative.
- `CosmosProgress()` indeterminate spinner. `CosmosProgress(value:total:)` determinate.
  `CosmosProgress { label }`. Style via `.cosmosProgressStyle(...)`.

### Button

- `CosmosButton(action: { … }) { label }` /
  `CosmosButton("key", action: { … })` (localized title).
- **No `role:` parameter.** Map destructive → `.cosmosButtonStyle(.danger)`,
  cancel → `.cosmosButtonStyle(.secondary)` (or `.ghost`).
- `CosmosButtonStyle`: `primary, secondary, danger, ghost, glass`.
- Per-instance: `.cosmosButtonStyle(_)`, `.cosmosControlSize(_)`
  (`small, medium, large`).
- The atom auto-disables when `configuration.loading.isLoading` / readOnly /
  disabled. For an explicit disabled state, gate the action or use
  `.cosmosLoading(true)` / `.cosmosEnabled(false)`.

### Card (plain View, works all 5 platforms)

- `CosmosCard { header } body: { body } footer: { footer }` (header & footer
  default to `EmptyView()`). Single trailing closure binds to `body`:
  `CosmosCard { bodyContent }`.
- Token-driven surface/border/radius/shadow; do NOT add `.background`/`.border`
  on it.

### List / scroll view / section

- `CosmosList { rows }` / `CosmosList(_ data) { row }` (data: Identifiable) /
  `CosmosList(_ data, id: \.id) { row }`. Wraps `List`; `.refreshable`,
  `.listRowSeparator`, `.overlay` etc. still apply. Style: `.cosmosListStyle(_)`
  (`automatic, plain, grouped, inset, insetGrouped, …`).
- `CosmosScrollView { content }` / `CosmosScrollView(.vertical) { … }`. Wraps
  `ScrollView`; `.refreshable` works. No built-in `ScrollViewReader` — wrap in
  `ScrollViewReader { proxy in … }` if you need `scrollTo`.
- `CosmosSection { content } header: { … } footer: { … }` /
  `CosmosSection("key") { content }` / `CosmosSection(verbatim: "x") { content }` /
  collapsible `CosmosSection("key", isExpanded: $b) { content }`. Wraps native
  `Section` — works inside `Form`/`List`.

### Form controls

- `CosmosTextField(text:, prompt:, axis:, label:)` /
  `CosmosTextField("key", text:, prompt:, axis:)` /
  `CosmosTextField(verbatim: "x", text:, prompt:, axis:)` /
  `CosmosTextField(text:, prompt:, axis:, onSubmit:, label:)`. `axis: .vertical`
  gives a multiline field. Style: `.cosmosTextFieldStyle(_)`
  (`automatic, plain, bordered, cosmos`).
- `CosmosSecureField("key", text:, prompt:)` /
  `CosmosSecureField(verbatim: "x", text:, prompt:)`.
- `CosmosToggle("key", isOn:)` / `CosmosToggle(verbatim: "x", isOn:)` /
  `CosmosToggle(isOn:) { label }`. Style: `.cosmosToggleStyle(_)`
  (`automatic, switch, button`).
- `CosmosPicker("key", selection:) { options }` /
  `CosmosPicker(verbatim: "x", selection:) { options }` /
  `CosmosPicker(selection:) { options } label: { … }`. Style:
  `.cosmosPickerStyle(_)`. **Segmented**: `.cosmosPickerStyle(.segmented)`.
  (`automatic, menu, segmented, wheel, inline, palette, navigationLink,
  radioGroup, tabs`.)
- `CosmosTextEditor(text:)` — **iOS/macOS/visionOS only** (guarded
  `#if !os(tvOS) && !os(watchOS)`); wrap usage in the same guard if a feature
  must build on tvOS/watchOS. Style: `.cosmosTextEditorStyle(_)`
  (`automatic, plain, roundedBorder`).

### Tab view (app root)

- `CosmosTabView(selection: $sel) { Tab(...) }` (selectable) /
  `CosmosTabView { Tab(...) }` (non-selectable). Uses modern `Tab`/`TabSection`
  content builder (`@TabContentBuilder`). Style: `.cosmosTabViewStyle(_)`.
- `Tab("title", systemImage: "x") { content }` and
  `Tab("title", systemImage: "x", role: CosmosTabRole.search.nativeRole()) { … }`.
  `CosmosTabRole`: `.none, .search, .prominent` (`.prominent` degrades to nil
  below OS 27).

### Async image / link

- `CosmosAsyncImage(url:) { image in image.resizable().scaledToFill() }` —
  default Cosmos placeholder + failure/retry slots.
- `CosmosLink("key", destination: URL)` / `CosmosLink(verbatim: "x", destination:)` /
  `CosmosLink(destination:) { label }`.

## Things Cosmos does NOT wrap — keep native

`NavigationStack`, `NavigationLink`, `Form`, `ContentUnavailableView` (we
prefer a composed Cosmos empty/error state: `CosmosIcon` + `CosmosText` +
`CosmosButton`, see `FeatureFeed/UI/FeedView.swift` `failureState`),
`LabeledContent` (no Cosmos atom — keep native in Form rows, or build a
`CosmosText` key + `CosmosText` value row), `Spacer`, `LazyVStack`, `.overlay`,
`.task`, `.refreshable`, `.navigationTitle`, `.tabItem` (only when NOT using
`CosmosTabView` — with `CosmosTabView` use `Tab(...)`).

## Color / spacing / padding tokens

- `theme.colors`: `primary, secondary, accent, background, surface, success,
  warning, error, outline`. Apply via `.foregroundStyle(theme.colors.secondary)`.
- `CosmosSpacingTokens`: `.none(0), .xs(4), .small(8), .medium(12), .large(16),
  .xl(24), .xxl(32)` (CGFloats).
- `.cosmosPadding(_:)` takes `CosmosPadding` (`none, xs, small, medium, large,
  xl, xxl`) — token-driven padding.

## Conversion invariants (tably)

1. **Behavior parity.** Convert UI atoms only; do NOT change view-model APIs,
   reducer state, or add/remove features. Same `.task`/`.refreshable`/load-more
   triggers, same disabled conditions.
2. **Feature isolation.** `import TablyDomain` + `import Cosmos` only. Never
   `import Nebula`/`TablyNetworking`/`URLSession`. `NebulaError` reaches
   features via `@_exported import Nebula` in `TablyDomain`.
3. **No inline color/font/metric literals.** Colors → `theme.colors.*`,
   typography → `CosmosText` + `.cosmosTextStyle(_)`, padding →
   `.cosmosPadding(_)` / `CosmosSpacingTokens.*`.
4. **Loading/error/empty states** composed from Cosmos atoms
   (`CosmosProgress` / `CosmosIcon`+`CosmosText`+`CosmosButton`), not
   `ContentUnavailableView`. Error text = `viewModel.state.error?.message`.
5. **`tvOS`/`watchOS` build guard** around `CosmosTextEditor` usage:
   `#if !os(tvOS) && !os(watchOS) … #endif` (features target all 5 platforms).
6. **Public API of views unchanged** — same `init(viewModel:)` (and the extra
   `init(viewModel:, isEditing:)` / `init(viewModel:, username:, slug:)` /
   `init(viewModel:, parentId:)` inits where they exist) so the app composition
   root keeps compiling.

## Canonical template

`Packages/FeatureFeed/Sources/FeatureFeed/UI/FeedView.swift` +
`FeedRow.swift` — the reference conversion. Mirror its structure:
`@Environment(\.cosmosTheme)`, `CosmosScrollView` + `LazyVStack` of
`CosmosCard` rows for lists; `CosmosProgress` for loading; a composed
`failureState` for errors; `.cosmosTextStyle(_)` for hierarchy;
`.foregroundStyle(theme.colors.secondary)` for metadata.