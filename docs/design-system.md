# Design system

Since 2026-10-29 the Tably design system comes from the `byescaleira` package (byescaleira-kit, [ADR 0011](adr/0011-byescaleira-kit.md)): tokens, retro palette, Bricolage Grotesque for emphasis, components, guides, empty state and tinted animation. `TablyDesignSystem` re-exports `ByescaleiraDesign`, `ByescaleiraAccessibility` and `ByescaleiraPlatform`; `FeatureCore` re-exports `ByescaleiraUI`; `TablyDomain` re-exports `ByescaleiraFoundation`. The features use only the tokens; a loose number for spacing, radius, opacity or font in the features, in `AppShell` and in the app target is a lint error (`design_token_*` in `.swiftlint.yml`). The full values, components and rules are in the kit (its `docs/components.md` and `KIT-*` canvases) and in the `byescaleira-sdd` skill, except where this page says otherwise.

A new generic piece or a fix to a kit piece goes to the kit, in a PR there, and not in a copy here.

## Tably only

| Group | File | What |
| --- | --- | --- |
| Color | `TablyDesignSystem/Tokens/TablyTokens.swift` | `Color.tablySky` (`#2477B8` in light, `#5AB0EA` in dark), Tably's color ([ADR 0009](adr/0009-sky-blue-identity.md)); the kit's `RetroColor.sky` has the same value |
| Color | `TablyDesignSystem/Styles/Color+Reading.swift` | Colors of the Sepia, Paper and Night reading themes (Pro) |
| Size | `TablyDesignSystem/Tokens/TablyTokens.swift` | `.playControl` 72, `.chartHeight` 180, `.editorHeight` 220, `.editorMaxHeight` 480, `.topicBase` 17 (word of the Trending cloud), `.paywallColumn` 72, `.iconChoice` 60, `.emptyAnimationWidth` 260, `.listColumn` 380, `.groupedColumn` 320 (560 on Apple TV) |
| Typography | `TablyDesignSystem/Tokens/TablyTokens.swift` | `.sectionAction` (subheadline semibold) |
| Typography | `TablyDesignSystem/Styles/Font+Title.swift` | `Font.TextStyle.isTitle`: in markdown, titles from `.largeTitle` to `.title3` go in Bricolage and the rest in SF Pro |
| Component | `TablyDesignSystem/Components/Confetti.swift` | Rating confetti |
| Animation | `FeatureCore/Components/TablyAnimation.swift` | `TablyAnimationView`, the names of Tably's animations over the kit's `PaletteAnimationView` |

## Font

- **Emphasis in Bricolage Grotesque, body in SF Pro** ([ADR 0012](adr/0012-bricolage-emphasis-font.md)). Large screen titles through `emphasisTitle(_:)`, section titles through `sectionTitle()`, main buttons through `primaryButton()`, the Trending cloud through `.emphasis(fixed:weight:)` and the markdown titles through `.emphasis(_:weight:)`. The font is registered once, at launch, by `TablyAppearance.install()`.
- **Exceptions:** the Feed tab keeps `navigationTitle`, because the title opens the menu that switches between TabNews and Sources (`toolbarTitleMenu`); so does the Developer markdown preview. Code and markdown syntax use a monospaced font ([ADR 0014](adr/0014-audit-exceptions-after-the-kit.md)).

## Exceptions to the recipes

- **A continuous list screen uses `List` + `readableWidth()`, not `AdaptiveList`** (the user's decision on 2026-10-21, widened the same day, `decisions.md`). It applies to every screen whose main content is a paginated list, tab or route, such as the feed and the profile: in the `AdaptiveList` columns the second column would be empty. Dashboard tabs with several independent sections stay on `AdaptiveList`.
- **`Chip` wraps to up to two lines at accessibility sizes** (the user's decision on 2026-10-21): recipe A1 of the playbook (today `byescaleira-sdd`) fixes one line, but the text was cut at the largest Dynamic Type; at normal sizes it stays one line.
- **The sign-in invitation uses an animation, not an example** (the user's decision on 2026-10-21): the full-screen empty state "account missing" (You tab without an account and, in phase 7, the requests to sign in) uses `AnimatedEmptyStateView` from `FeatureCore`, with the `account` animation, title, text and the primary button. Recipe 10.1 asks for a filled example; here the person has nothing to show yet, and the animation tells what the account enables. The other full-screen empty states keep an example (`EmptyStateView`).
- **Guides scroll at accessibility sizes** (the user's decision on 2026-10-22): at normal sizes `GuideSheet` still measures its own height, with at most about 3 lines of text per page; at accessibility sizes it opens at full height (`.large`) inside a `ScrollView`, instead of splitting each guide into more pages. The playbook reference (today `byescaleira-sdd`) asks to split into pages; scrolling only at those sizes solves all the guides without changing the text of each one.
- **Apple TV pairing usage text only in English** (the user's decision on 2026-10-22): `NSApplicationServiceUsageDescription` sits inside a list in `NSApplicationServices` in `Info.plist`, which `InfoPlist.xcstrings` does not reach; the text ships in one language only, "Sign in to TabNews on Apple TV with the Tably app on your iPhone or iPad.", and the user chose English. The other pairing texts (invitation, button, iPhone guide, errors) are in the 10 languages.
- **Feed in a plain list** (the user's decision on 2026-10-22): the feed is a continuous scroll without several sections, so it uses `.listStyle(.plain)`, with the new `PublicationRow` row (author and time, title, source, ▲ tabcoins and comments). Relevant and Recent left the segmented control for a bar menu (on tvOS, which has no such menu, the control stays at the top of the list). Home stays grouped; the profile moved to a plain list in the review of 2026-10-23 (section "Profile and comment row").
- **The Settings tab replaces the user menu** (the user's decision in phase 6, confirmed on 2026-10-22; the tab was called You until 2026-10-24): recipe 2 asks for the `UserMenu` on the left in the tabs; in Tably the account lives at the top of the Settings tab (profile, posts and sign-out), so the tabs do not carry that menu.
- **Writing is a bar button, not a tab** (the user's request on 2026-10-24): `WriteMenu` (`square.and.pencil`, without `.fill`) in the Home and Feed bars, with tap for New post and tap and hold for Drafts. In the Feed it sits after the order menu, separated by `FixedToolbarSpacer`.
- **The editor shows formatted markdown with the marks visible** (the user's request on 2026-10-24): no separate preview; the source text gets the reader's drawing (same fonts per level, monospaced, `.subtleFill`, code colors), and the marks stay secondary (spec in `participate.md`).
- **Own terms in Japanese and Chinese for a person's "profile"** (the user's decision on 2026-10-21): プロフィール and 个人资料, as in social networks; the playbook table (today `byescaleira-sdd`) (プロファイル, 档案) comes from finance profiles.

## Rows with download

Used on the voices screen (phase 7c) and in any list of items that are downloaded:
- **Fixed columns on the right:** while the item is not on the device, the column shows the action: download, stop or try again. When it is ready, the preview (play/stop, or the progress indicator while the preview is generated) and the `SelectionMark` appear.
- **Chosen:** the state chip ("In Use") sits beside the name.
- **Status on the third line:** how much is left to download, or "Ready" with the size on the device; during the download, the bar and the percentage with `numericText`; the error in `.negative`.
- **Removing the download:** by swiping, without a destructive role because the row stays in the list, and by the context menu. Both open a guide that shows the space freed.
- **Accessibility sizes:** the row stacks (`AdaptiveRow`) and the type icon leaves.

## Post header

The user's request on 2026-10-23 ("it is not using the space well"):
- **Author as a row:** initial avatar (`InitialSymbol`, hierarchical in the accent color), name and date with the "Edited" chip beside it; the whole row opens the profile.
- **Action bar in glass capsules** that share the width: tabcoins (vote) and comments (scrolls to the discussion) on one line; Translate and Summarize on the other, only while the action is available. At AX, each line stacks (`ViewThatFits`).
- **States after the action** (translated, summary, failures) appear below the bar, as before.
- **Source** sits on a light line below the author.

## Profile and comment row

The user's request on 2026-10-23 (the profile and the comments in the new layout of the Feed and the Library):
- **Profile in a plain list:** the first section brings the header, the bio without a card and, on the own profile, the note about tabcoins.
  - The header has the initial avatar (`InitialSymbol`, hierarchical in the accent color), tabcoins in `amountRow`, tabcash and "Member since" in secondary. At AX, it stacks (`AdaptiveRow`).
  - The posts use `PublicationLink`/`PublicationRow`, under the section title with the scope ("Posts" or "Comments").
- **Scope in the bar menu:** like the Feed order and the Library scope, with symbols (`doc.text`, `bubble.left`). On Apple TV, segmented at the top of the list.
- **Comment row like the news one:**
  - small byline with the initial avatar, author in semibold and "· age"; the collapse chevron sits on the right;
  - the text comes below;
  - at the bottom, the compact votes and a visible **Reply** (before, only in the context menu).
  - At AX, author and age stack without the dot (`ViewThatFits`).
  - Tapping the byline still collapses, and the context menu keeps profile, translate, reply, edit and delete.

## Confetti

An explosion that comes out of the button (the user's request on 2026-10-23): the button marks the origin with `.confettiSource(id)` and the screen draws on top with `.confetti(trigger:from:)`, so the papers pass over the glass capsules and the text. About 70 papers (rectangles and dots of the retro palette) fan out upward, lose speed in the air, fall with gravity, spin and vanish in 1.8 s. `Canvas` with a `TimelineView` paused outside the explosion; no touch and hidden from VoiceOver; with Reduce Motion it does not appear. Used when giving a tabcoin (upvote, on the post and on comments), with a light haptic (not a success one, because it appears before the server's response).

## Colors

- Retro palette of the visual system (`Color.retroMustard`, `.retroOrange`, `.retroRust`, `.retroOlive`, `.retroTeal`, `.retroDenim`, `.retroPlum`, `.retroBrown`, `.retroCream`), with a dark variant.
- Semantic: `.positive`, `.negative`, `.warning`, `.info`, `.companion`, `.disabled`.
- Accent color chosen by the person: `RetroColor` (26 colors) in `FeatureCore`, applied as `.tint` and `\.appTint`.

## Progress bars

- **Every progress bar is a `Gauge` with `.gaugeStyle(.linearCapacity)`**, never `ProgressView(value:)` (the user's rule, 2026-10-24). The component is `ProgressBar(value:color:)` from `TablyDesignSystem`, and the screens do not build the `Gauge` by hand.
- **Apple TV has no `Gauge`**, and there the same component uses `ProgressView(value:)`.
- **`ProgressView()` without a value** stays as the loading indicator (spinner), and progress rings stay forbidden.
- **The player bar (`PlayerScreen`) is left for the redesign of the controls**, which is with the user.

## Animations

Lottie generated by `scripts/animations.py` (without background, layers named by the palette), embedded in `TablyResourceAnimation.swift` and played by `TablyAnimationView(_:loops:isStill:)`. `voices` (headphones, wave and quote) is the Listen one. Preview in `scripts/animations-preview.html`.
