# Decisions

History frozen on 2026-10-29; new decisions go to [docs/adr/](adr/README.md).

Record of the decisions that shape the code, in order. Each entry says what was decided and why; the implementation detail is in the code and in the git history.

## 2026-10-20: Tably created

- **Structure of the `apple-sdd` template.** Thin Xcode project with a synchronized folder, a `TablyKit` package with one target per feature (`FeatureHome`, `FeatureGuides`, `FeatureSettings`), `FeatureCore` for the shared parts and `AppShell` as the only point that knows all of them. It is the shape of Cashly, so every new app comes out the same.
- **iOS, iPadOS, macOS and visionOS 27** with the same code, Swift 6 and `ENABLE_DEBUG_DYLIB = NO` (App Intents register in Debug).
- **Data in SwiftData with CloudKit** in the `iCloud.tably` container, turned off in the simulator; App Group `group.com.byescaleira`.
- **Complete design system** copied from Cashly, with tokens required by the lint; no circular rings, toolbar without `.fill`, `.fontDesign(.rounded)`.
- **Ten languages** (en, pt-BR, es, de, fr, it, ja, ko, zh-Hans, ru) in a single catalog, all translated.
- **`Item` as a vertical example** (domain, data, Home, editor and tests) to show the full path; it is replaced by the first real entity.
- **No widget, subscription or onboarding at the start.** They come in when the product asks for them, following the skill's references (`platform-integrations.md`, `monetization.md`, `onboarding-and-guides.md`).
- **Store-ready from the start.** Forced update (`AppRelease` in the CloudKit public database, `AppUpdateModel`, `UpdateHoldModel`, a block screen with Update and Export Data, `app-release.json` cache; see `force-update.md`), what's new in Settings › About (`ReleaseNote`, `WhatsNewScreen`), showcase mode `-tably.developer.showcase YES` in Debug only, the CloudKit schema initializer (`-TablyInitializeCloudSchema`, device only) and the "New Item" shortcut with the phrases in `AppShortcuts.xcstrings`.
- **Store prepared, no subscription code.** `Tably.storekit` with the "Tably Pro" group (monthly and yearly, yearly at level 1, 7 days free) tied to the `Production` scheme; `Sandbox` scheme without it; a `TablyStoreTests` target hosted by the app, with the `StoreKit` plan, checking the catalog (`scripts/store-test.sh`). `FeatureStore` comes in following `monetization.md`.
- **UI tests in XCTest** in the `TablyUITests` target (`nonisolated` isolation, the only place without Swift Testing), with one launch test; `scripts/ui-test.sh`.
- **`scripts/audit.sh` skips** while the package does not have the `TablyAudit` executable (recipe in `tooling-and-ci.md`).
- **Audit exceptions (`.apple-sdd.json › allow`).** `literal-color` applies in `TablyDesignSystem`, where the colors are defined, and in `TablyDesignSystemTests`, which tests `Color(hex:)` with color strings; `foreign-localization` applies in `TablyDomain/Localization`, which implements `String(appLocalized:)`.

## 2026-10-20: Tably restarted on apple-sdd

- **The previous code was archived on the `legacy/v0` branch (tag `legacy-v0`), and the app restarted from the template in the same folder**, by the user's decision. The previous version was a layered client over Nebula and Cosmos. The illustrations, the Development/Production icons and the `SignupScreen` stayed in that commit and can come back when there is a screen for them. The illustration system remains in the `worktree-doodle-illustrations` worktree.
- **Pure apple-sdd, without Nebula or Cosmos**, by the user's decision. Network, Keychain and design live in `TablyKit`, following the Cashly pattern, so that `bin/audit` and the `design-reviewer` apply without exceptions.
- **1.0 ships on iPhone, iPad, Mac, Apple TV and Apple Vision Pro**, by the user's decision. The template covers iOS, macOS and visionOS, so tvOS comes in as a new platform in `TablyKit` and in the project. This is recorded here because no Cashly app has tvOS yet.
- **Freemium with Tably Pro**, by the user's decision. Everything the account does on the site stays free; Pro only carries what the app adds (see `brief.md`).
- **There is no local TabNews environment; the official code is the contract**, by the user's decision. The map `docs/research/tabnews-api.md` was checked route by route against `filipedeschamps/tabnews.com.br` at commit `11aa57b` (2026-10-19): there are 26 handlers and 34 combinations of method and path. The network layer tests use responses recorded from that contract, not a server.
- **Review requirements for third-party content from the spec onward.** Reporting, blocking and hiding stay local, and account deletion becomes an e-mail request, because the API has no route for it (`DELETE /users/[username]` is a moderator ban).

## 2026-10-20: brief approved

- **Brief approved by the user, with no changes to audience or positioning.**
- **Store name "Tably: Reader for TabNews" (en-US) and "Tably: Leitor do TabNews" (pt-BR)**, by the user's decision. If the review rejects the "TabNews" brand, the alternative is "Tably: Tech News Community".
- **Tably Pro**, by the user's decision: themes and icons, widgets, offline reading and saved items synced through iCloud, filters and reply alerts, on-device intelligence with Foundation Models and App Intents with Siri and Apple Intelligence. Everything the site does stays free. Prices are left for the store phase.

## 2026-10-20: Apple TV as the fifth platform (phase 1)

- **tvOS 27 comes into the same package and the same app target**, with no separate target, like the Mac and visionOS. The template did not have tvOS; it was added to `Package.swift`, to the four project configuration blocks and to `scripts/build.sh`, which now builds iOS, macOS, tvOS and visionOS by default.
- **The tvOS deviations follow the visionOS branch whenever the gap is the same** (system background, no inspector, no keyboard while scrolling), so as not to open a third path. The table is in `architecture.md › Plataformas`.
- **No swiping on Apple TV.** The remote has no row swipe gesture, and every row with an action already has the same actions in the context menu (press and hold), so swiping goes away without losing anything. A second stacked `contextMenu` would hide the first.
- **No "Export Data" on the Apple TV forced update screen**, by the user's decision ("you can remove export data from Apple TV"). tvOS has no `fileExporter` and nowhere to save a file. Tably's data stays in the TabNews account and in the person's iCloud and remains exportable from iPhone, iPad or Mac. It is the only exception to the `force-update.md` rule, and iCloud sync on Apple TV depends on entitlements that are still to be checked (backlog, P2).
- **No sharing on Apple TV.** The system has no `ShareLink` there, so the About section that invites sharing goes away.
- **The Apple TV icon is generated from the layers of `TablyIcon.icon`.** The Icon Composer `ictool` does not export for tvOS, so `scripts/tv-icons.swift` draws the background and each group of the `.icon` as separate layers (which give depth on focus) and the Top Shelf images. Changing the icon is still a single step: `scripts/icons.sh`.
- **`AppPlatform` gained `tvos`.** Apple TV has its own version in App Store Connect, so the forced update needs its own policy; the admin lists Apple TV along with the others.

## 2026-10-20: own markdown reader

- **Tably will have its own markdown reader, `TablyMarkdown`, with no external dependency**, by the user's decision ("we'll have to build our most modern markdown reader"). Apple's `AttributedString(markdown:)` does not draw tables, code blocks or images, and the Markly of the previous version was left out to keep Lottie as the only dependency.
- **Parser in an engine without UI, rendering in the design system.** The GFM parser produces a block tree tested in Swift Testing with real TabNews posts as cases. The SwiftUI rendering receives that tree and knows nothing about markdown, the same way the Cashly analyses separate engine and screen.
- **Its own phase in the roadmap (phase 4), before "Read".** The following phases were renumbered.

## 2026-10-20: app icon

- **Orange glass folder with the tab at the top and a cream serif T in the center**, version chosen by the user "for now" between two proposals (the other had a glass pocket in front covering the base of the T). It replaces the template's star, which the user found bad. The tab refers to the TabNews tabs; the T comes from New York, the system serif, converted to outlines, so the icon does not depend on an installed font.
- **Same language as Cashly:** cream background (dark at night in dark mode), a glass piece in the app's color and a cream symbol, with the template's colors. Apple TV gets the same layers through `scripts/tv-icons.swift`.

## 2026-10-20: widgets and Siri in the free tier

- **Widgets, App Intents, Siri and Shortcuts stay entirely in the free tier**, by the user's decision ("Widget and Siri are all in free"). This revises the Pro scope recorded in "2026-10-20: brief approved" and goes back to following the apple-sdd rule that everyday use is never paid. Tably Pro keeps themes and icons, offline reading and saved items through iCloud, filters and reply alerts, and Foundation Models.

## 2026-10-20: API client transport (step 2.1)

- **`TablyAPI` is a target with no dependencies, and `TabNewsTransport` is the only protocol**, because it is what injects the network in the tests. No test server: the tests' `StubTransport` returns responses built from the recorded contract fixtures.
- **The client does not keep a session.** `send(_:session:)` receives the token and returns the cookie change (`SessionCookie.set` or `.cleared`); the automatic `URLSession` cookies are turned off. The Keychain will belong to the data layer, so that login has a single owner.
- **"Session expired" is the 401 that clears the cookie.** TabNews also returns 401 for a wrong password at login; only the 401 for an invalid session sends `Set-Cookie: session_id=invalid`, so that signal is what separates the two (`TabNewsError.sessionExpired`), not the message.
- **Cancellation is still cancellation.** `URLError.cancelled` becomes `CancellationError`, so the models follow the `catch is CancellationError {}` pattern without treating cancellation as a network error.
- **Dates with and without milliseconds.** TabNews sends `toJSON()` with milliseconds and `Z`, but `/status` uses `formatISO` without a fraction and with a time zone; the decoder accepts both.
- **The engine tests run in the simulator, like the rest.** `swift test` on the Mac does not load the suite (`TablyDataTests` asks for a CloudKit symbol the host does not have), so the manual's rule applies.

## 2026-10-21: content routes (step 2.2)

- **The routes are `TabNewsRoutes` functions that return a typed `Endpoint`**, one per combination of method and path, so each one is tested without a network (exact path, method, query and body) and the data layer only chooses the function.
- **Deleting is editing.** `deleteContent` sends `PATCH` with `{"status":"deleted"}`, because TabNews has no content `DELETE`; and `updateContent` rejects an empty body before it leaves the device, since the server would answer 400.
- **Response enums fall to `.unknown`** through the `FallbackDecodable` protocol, and the TabNews database already has a type the API does not show (`pitch`); a new value cannot bring the feed down.
- **Raw routes ask for the exact type** (`image/png` for the thumbnail, XML for the RSS). The generic `*/*` also tripped the audit, which reads `/*` as a comment.

## 2026-10-21: session and users (step 2.3)

- **Permissions become the `UserFeature` enum, with the 28 from `models/user-features.js`** and `.unknown` for any new one, because the screens will decide by what the account can do (publish, comment, moderate), and the contract said 31 by mistake (fixed).
- **Editing the profile does not send a password.** TabNews discards the password in `PATCH /users` ("TEMPORARY" in the code); changing the password goes through recovery. The body only has name, e-mail, description and notifications, and an empty one is rejected before it leaves.
- **Recovery receives `.email` or `.username`, never both**, because the server makes the name win when both arrive and the name requires moderator permission.

## 2026-10-21: the rest of the API (step 2.4) and end of phase 2

- **The 34 TabNews routes are in `TablyAPI`, including the moderation and administration ones** (vote graph, user list, ban, migrations and firewall), because the roadmap asks for the complete client; the screens that use them are left for when there is a request, and nothing in the app calls them without the right permission (`UserFeature`).
- **Fields with no fixed shape stay tolerant.** The `metadata` of the events becomes `JSONValue` and the ids of the vote graph become `FlexibleValue` (text or number), instead of types that would break with the next TabNews change.
- **`/swr` is the server clock (`ClockPayload`).** It only returns `{ timestamp }` in milliseconds and is used to measure the clock difference; it has nothing to do with caching.
- **The 503 status of `/status` does not carry the body**, because the client treats every non-2xx as an error; to know whether TabNews is down, the code is enough.
- **Phase 2 code review: one public type per file.** The files that joined responses and requests (`SystemPayloads`, `ContentRequests` and others) were split, one type per file, as apple-sdd requires; the internal bodies stay next to the route or the type that uses them.
- **Erasing the source link is explicit.** `ContentUpdateBody(removesSourceUrl: true)` sends `"source_url": null`, because `nil` in the other fields means "do not change" and drops out of the body. Creating content also accepts `slug` and `type` (ad).

## 2026-10-21: phase 3 plan

- **The template's `Item` leaves in phase 5, not in 3.** It is used by the Home screen and by the example editor; removing it now would need a temporary screen only to be thrown away when the feed replaces Home.
- **Cache in a local database separate from the synced database.** What comes from TabNews is public and recoverable, so it does not go to the person's iCloud; the synced database is kept for what is theirs (saved items and blocks, in phases 8 and 11).
- **Server validation shows up with the server's message.** The known cases (no network, session expired, wrong password, account not activated, no permission, not found, too many attempts, server down) have their own text in the 10 languages; the rest of the 400 and 422 validations show the TabNews text, in Portuguese, because there is no way to predict each rule.
- **Session only on this device.** The token stays in the Keychain without iCloud Keychain, like a site session in each browser; signing out on one device does not drop the others.
- **The entity is `Publication`, not `Content`.** A `Content` type in the domain shadows SwiftUI's `Content` (the parameter of `ViewModifier.body(content:)` and of generic views) in every screen that imports `TablyDomain`; `WhatsNewScreen` stopped compiling. "Publication" is what TabNews calls a post and a comment; the API names (`ContentPayload`) stay as they are on the server.

## 2026-10-21: TabNews domain (step 3.1)

- **Entities with `var` properties and a short `init`** (`Publication(id:reference:status:kind:)`), because the publication has 14 fields and the lint limits functions to 7 parameters; the conversion in phase 3.2 fills in the rest.
- **`Account.can(_:)` answers "no" to everything when the account is banned (`nuked`)**, even if some permission is left, so that no screen offers an action the server will refuse.
- **`PublicationDraft` repeats the TabNews rules** (title required on a post and up to 255, body up to 20,000, link only `http` or `https` up to 2,000), so the editor warns before sending; the server is still the one that decides.
- **Seven new errors with text in the 10 languages** (no internet, session ended, wrong e-mail or password, account not activated, no permission, too many attempts, TabNews down) and `.rejected` for the server's validation message.

## 2026-10-21: conversion, errors and repositories (step 3.2)

- **One gateway concentrates sending.** `TabNewsGateway` takes the token, sends through `TabNewsClient`, stores the renewed cookie, forgets the session when it expires and translates the error; the repositories only choose the route and convert. The session comes in through an internal protocol (`SessionAccess`), which the `SessionStore` of step 3.3 implements.
- **An invalid draft does not leave the device.** `publish` and `edit` check `PublicationDraft.isValid` before building the request and return `TablyError.onSave`.
- **Explicit feed scope.** Posts, comments or everything become `with_root` and `with_children` always filled in, because the general feed and a person's feed have different defaults in TabNews.
- **`TablyData` tests use `@testable import`** to test conversion, errors and repositories, which are internal to the target; the rest of the app only sees the protocols.

## 2026-10-21: session and account (step 3.3)

- **`SessionStore` owns the login.** An `actor` that reads and writes the token through a `CredentialStore`: in the app, the Keychain (`KeychainCredentialStore`, this device only); in the tests and the in-memory database, an in-memory vault. The in-memory database never touches the Keychain.
- **Signing out always signs out.** Even with no internet or with a server error, the local login is erased; only cancellation interrupts, and even then it clears first.
- **The login state is a stream** (`sessionStates()`), which starts with the current state and only notifies when it changes, so phase 6 can react to signing in, signing out and an expired session without querying the Keychain on every screen.
- **The TabNews repositories come into the `Repositories` package**, assembled by `TablyDatabase` with the same gateway and the same session for all of them. The `Repositories` fields became `var` so a test can swap just one repository.

## 2026-10-21: offline cache (step 3.4) and end of phase 3

- **The cache is its own database, not a setting of the app's database.** This revises the "separate local database" of the plan: a separate `ModelContainer` ("TablyCache", without CloudKit) keeps the cache entities out of the schema that `-TablyInitializeCloudSchema` sends to CloudKit, out of the migration plan and out of the person's data export.
- **Only the lack of internet falls back to the cache.** A 404 or a server error goes up even with a stored copy, so the screen does not show as current something TabNews took down.
- **The cache list says when it is from** (`Page.source = .cache(data)`); publication and comments come back without a mark, and the phase 5 screen shows the no-internet notice from the network state itself.
- **`Publication` and `CommentNode` became `Codable`** so the cache stores the domain directly as JSON, without a second model.
- **Phase 3 code review.** The token expiry by date now announces the sign-out in the state stream; expiry only erases the token that was sent in the request (without dropping a newer login); failing to read the account right after signing in undoes the login; the Keychain uses `kSecUseDataProtectionKeychain` so "this device only" holds on the Mac; a corrupted cache is recreated instead of keeping the app from opening; editing writes the new version to the cache; and the comment trees have their own limit (100), separate from the feed pages (50).

## 2026-10-21: phase 4 plan, the markdown reader

- **The reader follows the markdown TabNews shows, checked in the official code (`@tabnews/ui`).** ByteMD with `gfm`, `breaks`, `gemoji`, `math` (with TabNews's own rule for inline formulas), `highlight` and `mermaid`, and HTML through the default sanitizer. The most important one for the reader is `breaks`: every line break counts as a break, unlike pure CommonMark; without it, posts written line by line would become a single run-on paragraph.
- **Formulas and diagrams appear as source code, for now.** Drawing TeX and mermaid natively is a separate project; until then, the formula appears in a monospaced font and the diagram as code with the label "Diagram", without hiding anything the person wrote.
- **The rendering lives in `FeatureCore`, not in the design system.** The design system does not depend on any target, and the reader will be used by post reading and by the editor preview (two features).
- **Post body in the default system font.** The rounded one stays on the app's screens and titles; long reading text gets tiring in it.

## 2026-10-21: markdown blocks (step 4.1)

- **Line-by-line block parser, with recursive containers.** Quote, list item and footnote cut their own lines (removing `>` or the indent) and call the parser again; leaf blocks (code, heading, table, formula, HTML) read directly. It is simpler than the CommonMark open-container algorithm and covers what TabNews posts use.
- **Spans stay raw until step 4.2.** Each paragraph, heading and cell keeps a single `.text` with the original text; 4.2 resolves the spans in a second pass, after all the document's link definitions are known (they can come after the use).
- **A table starts at the last line of the paragraph.** As in GFM, the header row is the last one of the paragraph in progress when the alignment row with the same number of columns appears; the rest of the paragraph stays before the table.
- **HTML only opens a block with a block tag or with a single tag alone on the line.** `<details>` becomes a block; `<kbd>Ctrl</kbd> + C` at the start of the line stays a paragraph, for the inline HTML of 4.2.

## 2026-10-21: the reader follows the design system

- **The markdown rendering follows the app's design system**, at the user's request ("the markdown has to follow our design system"): typography, spacing, radius, opacity and color tokens from `TablyDesignSystem`, `.fontDesign(.rounded)` as on the other screens and the existing surfaces and components in the blocks. This revises "Post body in the default system font" from "2026-10-21: phase 4 plan".

## 2026-10-21: markdown spans (step 4.2)

- **Emoji table from gemoji as a resource, with the license next to it.** With the user's ok, `db/emoji.json` from `github/gemoji` (MIT license) was downloaded once and reduced by `scripts/gemoji.py` to a `{nome: emoji}` map of 1,913 names (42 KB, without GitHub's own emojis). It is not a dependency: it is a versioned data file, loaded once.
- **Emphasis by the CommonMark delimiter rules** (opening and closing sides, `_` that does not open in the middle of a word, rule of multiples of 3), so `snake_case` and `2 * 3` do not become italic.
- **Paired HTML tags before emphasis.** `<b>` up to the matching `</b>` becomes bold with the emphasis resolved inside; an unknown tag and a comment disappear and the text stays, as the site's sanitizer does.
- **A bare address becomes a link only outside links and code**, with trailing punctuation and the unpaired parenthesis cut off, as in GFM.

## 2026-10-21: markdown drawing (step 4.3)

- **Each span declares its own font, and the reader's text does not inherit the screen's design.** The screen's `.fontDesign(.rounded)` swaps the design of any font to rounded, and the rounded SF has no italic: in the first version, italic and inline code came out the same as plain text (seen in the simulator). Now plain text is explicitly rounded, italic uses the standard SF, and code, key and formula use monospaced.
- **Table cell up to one third of the reading column.** Without a limit, a long cell pushed the other columns off the iPhone screen with no sign that they existed; with half the column, the third column was still left out.
- **Verification link in Debug only: `tably://developer/markdown`.** Navigating by tapping in the simulator lost taps during the splash; the link, together with the `-tably.developer.openURL` argument, opens the preview directly, as apple-sdd asks for verifying screens on the device.
- **An HTML block appears as monospaced text for now.** The collapsible `<details>` and the block's tags are left for step 4.4.

## 2026-10-21: reader polish (step 4.4) and end of phase 4

- **Own syntax highlighting, simple and by language family.** A character reader separates keyword, type (name with an initial capital), string, number and comment, with word tables per language; no full grammar, because the goal is to read code in a post, not to edit it. The colors come from the design system palette, never new colors.
- **`<details>` becomes its own block (`MarkdownBlock.details`).** The parser reads up to the matching `</details>`, even with blank lines in between (the content inside is markdown), and the other HTML blocks go through the span reader, as the site's sanitizer does.
- **On Apple TV, code and tables wrap lines and routes go on the stack.** Horizontal scrolling has no way to receive focus with the remote, and the screen is wide enough; and the route opened in a narrow sheet, because the wide TV tried to open "beside" without having an inspector.
- **No comment markers in the source code.** The apple-sdd audit reads `//` and `/*` in any text as a comment, so the highlighting builds those markers character by character and the preview sample does not use `//`.
- **Limits against hostile input, found in the code review.** A post's content comes from anyone, so the reader cannot hang: nesting stops at 32 levels (the rest becomes text, nothing disappears), markers repeated too many times are text, emphasis follows the CommonMark algorithm with a lower search bound and with the original sequence length in the rule of 3 (no quadratic cost), brackets use a stack of openings and a label of up to 999 characters, HTML tags are read once and paired with a stack, and a bare e-mail is only searched for when there is an `@`. Swift regexes are recompiled every time the literal is evaluated and `Regex` is not `Sendable`, so the patterns live in a struct created once per document in `ParseContext`, instead of `static let`.
- **The content of `<script>`, `<style>`, `<iframe>`, `<textarea>`, `<noscript>` and `<template>` disappears along with the tag.** The site's sanitizer removes those elements entirely; showing the text inside would display code or CSS in the middle of the post. The HTML block of those tags goes up to the closing tag, even with blank lines, and a `</details>` inside a code block does not close the card.
- **Code colors only from the palette, chosen by contrast.** Semantic colors (`.positive`, `.warning`) would give a sense of "right" or "attention" to text and numbers; mustard and olive were below 4:1 in light mode on the code surface (design review finding). What remained was denim (keyword), plum (type), teal (string), brown (number) and the secondary (comment), in `CodeToken.Kind.color`.
- **Tertiary `<details>` chevron and a 44 pt touch row**, like the rows that open on the other screens; on Apple TV the card does not receive the block's focus, because its button already does.
- **Reading column of 1100 pt on Apple TV (560 pt on the other platforms).** With 560 pt, the TV body fit about 35 letters per line on a 1920 pt screen (user request on 2026-10-21); 1100 pt gives about 70. The `.readableColumn` token changes per platform, so the other screens with `readableWidth()` also benefit. Watch out for the incremental build: the default value of the `readableWidth()` argument is evaluated in the calling module, and changing only the token does not recompile the callers; those files had to be touched.
- **On Apple TV, the post will become two pages side by side, not two scrolled columns.** The user suggested two columns like the app's screens; `AdaptiveList` alternates independent sections between columns, which in a post becomes zigzag reading, and scrolled newspaper columns force you to go down the first and back to the top to read the second. The user chose pages side by side turned by the remote, which keep the reading order; it comes in phase 10.

## 2026-10-21: phase 5 plan (reading TabNews)

- **Phase 5 in five steps, spec in `docs/feed.md`.** Feed, post, comments, profile and the template exit, each testable on its own and with a stop for the user's ok.
- **Feed and profile in `FeatureFeed`, post and comments in `FeatureContent`.** The profile is a list of publications with the same row as the feed; the post and the tree share the same model and the same scroll.
- **The order and the numbers are the site's, with no filter of our own.** Relevant is `strategy=relevant` and Recent is `strategy=new`; filters and alerts stay in Pro (phase 11).
- **Work in a worktree (`.claude/worktrees/feed`).** Another of the user's sessions was on `feature/app-icon` with uncommitted changes in the main checkout; phase 5 branches from `development` in a worktree so as not to touch them.

## 2026-10-21: feed (step 5.1)

- **Critique of the previous screen:** Home was the template example (a list of "items" with a count hero and a + button), with no relation to TabNews; whoever opened the app read nothing.
- **The feed is a `List` with `readableWidth()`, not `AdaptiveList` (user decision, from the design review).** The feed is a continuous single-section list; in the columns of `AdaptiveList` (iPad, landscape) it would occupy only the first column and leave the other empty. It becomes a rule: a continuous list tab uses `List` + `readableWidth()` (recorded in `design-system.md`).
- **The row repeats the site: "5 tabcoins · 12 comments · author · 3 h ago".** Whoever uses the site recognizes it at once; the source domain goes on its own line with the link symbol, as in Hacker News readers (Hack, Octal), because it says where the link comes from before opening it. The summary lives in `FeatureCore` (`PublicationSummary`) so the profile and the post can reuse it.
- **Relevant and Recent in a segmented control at the top of the list**, kept between launches; the title stays "Home". The end of Relevant (a finite 7-day pool) offers "See recent" instead of looking empty.
- **Plural with a `zero` variation in Portuguese.** In CLDR, 0 is singular in Portuguese and came out as "0 comentário"; the `zero` variation fixes it to "0 comentários". In French, 0 in the singular is right ("0 commentaire") and stays without `zero`.
- **Title with no line limit at the accessibility sizes.** With 3 lines, a post's title became an ellipsis at the largest Dynamic Type.
- **In step 5.1 the row does not open the post yet.** The post route arrives in 5.2; there is no temporary screen.
- **Design review of 5.1.** Changing the order clears the list and shows the example rows (before, the posts of the previous order stayed under the new segment); refreshing with the list on screen and failing shows the reason and "Try again" in the footer, without erasing the list or locking pagination; an empty feed and a failure of the first page use the `EmptyStateView` with an example and the control stays above, so you are never stuck in an order with no way out ("See recent" when Relevant is empty); the control vibrates (`sensoryFeedback(.selection)`); VoiceOver reads the row in parts separated by commas and "Loading publications" during the load. The `EmptyStateView` gained the init with ready text (`StringProtocol`) for the texts that come from the model.
- **The empty state example is filled in** ("How I learned Swift in 30 days", with `github.com`, "12 tabcoins · 4 comments"), not the gray skeleton of the load, which made the failure look like loading (second design review).

## 2026-10-21: post (step 5.2)

- **No "open in browser" (user decision).** TabNews is already a site and the app exists so as not to depend on it; the post has only "Share" with the TabNews address. The post's source (`source_url`), which is from another site, opens in the browser.
- **The post is a page (`ScrollView` + `readableWidth()`), with the large title in the header and the bar title only after scrolling.** With the title in the bar from the start, the same text appeared twice at the top; the bar now shows it when the header leaves the screen, as in Apple News.
- **Header: title, author, absolute and relative date, "12 tabcoins · 4 comments" and the "Edited" chip when the edit came more than 1 minute after publication**; the source is a link in the accent color with the domain.
- **Body with the phase 4 `MarkdownView`, with the parse off the main actor.** While loading, header and example rows with `.redacted`; a deleted, unpublished or 404 post shows "This publication is not available", without "Try again" (it would not help); a network error shows the reason and "Try again".
- **Deep link `tably://<usuário>/<slug>`, with `items`, `settings` and `developer` reserved** so as not to confuse it with a user of those names.
- **The feed rows open the post with `open(.publication)`**: on the stack on iPhone and Apple TV, beside the feed on iPad and Mac when it fits.
- **Design review of 5.2.** The post title goes back to the rounded font (`.fontDesign(nil)` only makes sense in the body, because of italic and code); the source is its own element for VoiceOver, with a 44 pt target and the external-link arrow `arrow.up.right` (on Apple TV, without the arrow and in secondary, because it does not open); "12 tabcoins · 4 comments" and the "Edited" chip stack at large Dynamic Type (`AdaptiveStack`); the load uses the design system's `.loading`; Share goes in a separate group from the side panel's Close (`FixedToolbarSpacer`); an unavailable post offers "Back"; and texts, sharing and the empty state action come from the model. The bar title only waits for scrolling on iPhone and iPad; on Mac, Vision Pro and Apple TV it always appears, because there it is also the window title.
- **Verification of 5.2 by UI test (`ContentTests`).** On iPhone, VoiceOver reads the header in a single focus ("title, author, date, how long ago, tabcoins, comments") and the source in the next focus, as a link ("Source: domain", 44 pt tall); the post looks good in landscape; a nonexistent post shows "This publication is not available" and "Back" returns to the feed. During the load, the header is a single "Loading publication" element (`children: .ignore`), because with `.combine` the example rows appeared loose. Reserved TabNews users (such as `tabnews`) answer 400 instead of 404 and fall into "Could not load".

## 2026-10-21: comments (step 5.3)

- **The tree becomes a flattened list in the model (`commentRows`), drawn lazily in the same scroll as the post.** The post and the comments share a `LazyVStack`; each comment has author, how long ago, tabcoins and the body in markdown (parsing all bodies off the main actor, at once).
- **One indent level per reply up to 4 (2 at accessibility sizes); deeper, it stays at the last indent with "Replying to @author".** It is what Reddit and Apollo do on iPhone: beyond 4 levels the text becomes a column too narrow to read.
- **Conversation lines drawn as the row's background, not with `fixedSize`.** With `fixedSize` and nested lazy lists, collapsing a comment erased the body of the next comment (seen in the simulator).
- **Tapping the header collapses the comment and the replies**, with the arrow rotating and "N replies hidden"; VoiceOver says "Collapsed" or "Expanded". A removed comment with replies becomes the "Comment removed" row and keeps the replies.
- **Comments load after the body and a failure does not bring the post down**: the reason and "Try again" appear in place of the list. With no comments, "No comments yet".
- **A comment opened directly has the title "Comment by author" and the "See the whole discussion" button**, which opens the root post (`root(of:)`); the author is not repeated on the line below.
- **Design review of 5.3.** The section title is "Comments", without a number (the count is already in the post header, and the rule is not to repeat a number on the screen), in `sectionTitle()`, with the footer "Tap the author to collapse or open the conversation"; "No comments yet" only appears after loading and with no comments; the load shows three example comments with `.loading` and a single "Loading comments" for VoiceOver; VoiceOver also reads "Replying to @author" and "N replies hidden"; the arrow follows the recipe (`chevron.forward` rotating 90° when open); "Try again" and "See the whole discussion" have 44 pt, and the latter shows progress and the reason when the root does not load. The empty section has no Lottie animation: it is a line of text on a reading screen, not an empty state that teaches how to create something (my decision, to be confirmed with the user). The contrast of the conversation line (`.quaternary`) in dark mode was not checked; the indent alone already marks the hierarchy.

## 2026-10-21: profile and TabNews links (step 5.4)

- **The profile is a continuous list (`List` + `readableWidth()`, the feed's exception)**: header with "Member since", tabcoins and tabcash, the bio in markdown, and the "Publications" and "Comments" control with the same row and pagination as the feed. The profile rows do not repeat the person's name.
- **A comment in the profile list uses the start of the text as the title** (up to 140 characters, on a single line), because a comment has no title and "Untitled" said nothing.
- **A post's author is a button that opens the profile.** In comments, tapping the header already collapses the conversation, so the profile stays in the context menu ("View profile of author") and in a VoiceOver action; the feed rows also have that menu.
- **TabNews links inside the app open in the app.** `TabNewsLink` recognizes `tabnews.com.br/<usuário>` (profile, including `/conteudos` and `/comentarios`) and `tabnews.com.br/<usuário>/<slug>` (post), and ignores the site's pages (`recentes`, `publicar`, `login` and others); an `OpenURLAction` at the app root sends those addresses to the navigation and the rest to the system. The deep link `tably://<usuário>` opens the profile.
- **A nonexistent user shows "Profile not found" with "Back"; a network failure shows the reason and "Try again"**; a failure only in the list keeps the header and the bio.
- **User decisions in the 5.4 review.** (1) The profile has a hero: a "MEMBER SINCE 2022" chip in the accent color, "9 tabcoins" in `.amountHero` and "11,388 tabcash" in the caption; the chip shows only the year so as not to be cut at accessibility sizes, and the number includes the word because the catalog does not accept a plural without the number. (2) The list exception applies to every continuous list screen, tab or route (`design-system.md`). (3) Empty sections get an animation: `conversation` (bubbles, comments) and `posts` (page, profile with no publications), generated by `scripts/animations.py` and shown by the `EmptySectionView` component `FeatureCore` with the `.emptyAnimationWidth` token (260). (4) Japanese and Chinese use プロフィール and 个人资料 for a person's profile.
- **Design review of 5.4.** The profile's "Try again" goes back to showing the load; texts and actions (load label by scope, empty state action, pull to refresh, `start()` and `reload()`) stayed in the model; `RetryButton` moved up to `FeatureCore` (44 pt) and is used in the feed, the profile and the comments; the feed's "View profile" menu gained the same VoiceOver action; the post header is read as title, author button and details, without repeating the title; the start of a comment comes from the already interpreted markdown (`MarkdownDocument.plainText`), computed once per page; "This profile does not exist" follows the terminology; the comments footer explains the long press.
- **Segmented controls with `.controlSize(.large)` (user request on 2026-10-21).** The default control was too thin at the top of the feed and the profile.
- **`Chip` wraps to up to two lines at accessibility sizes (confirmed by the user).** With a single line, "MEMBER SINCE 2026" became "MEMBER SI…" at the largest Dynamic Type.
- **Verification of the new animations.** `conversation` seen in the app (Comments tab of a profile with no comments) in light, in dark, with another accent color (the bubble follows the color) and with Reduce Motion (opens straight on the last frame, complete); `posts` seen in the generator preview and also in the app, briefly tied to the Comments tab of the same profile (swap undone before the commit, because we did not find a profile with no publications on TabNews): in light, in dark with the plum color and with Reduce Motion, complete. The profile hero only shows what the API brings (no date, no chip; no numbers, no number), with example values only during the load.

## 2026-10-21: template exit (step 5.5) and end of phase 5

- **The `Item` example left entirely:** `FeatureHome`, the item editor, `ItemRepository`, `SwiftDataItemRepository`, the entity and the SwiftData schema, the `TablyStore`, the CloudKit schema initializer, the showcase mode that seeded items, the "New Item" shortcut and the text keys only they used.
- **No synced SwiftData database until phase 11.** Without `Item`, the iCloud database would be empty; `TablyDatabase` now only has the session in the Keychain, the offline cache (which stays in its own local SwiftData) and the TabNews access. Pro's saved items bring back the synced database, with a new schema, without migrating `Item`.
- **"Export Data" leaves until there is the person's data on the device (user decision).** Posts, comments and profile stay in the TabNews account; the forced update screen only has "Update". It is an exception to the apple-sdd `force-update.md` rule, recorded in the backlog to come back in phase 11.
- **Texts that promised iCloud and export were rewritten (design review of 5.5).** The forced update screen only asks to update; the privacy guide says the app reads TabNews directly, with no server of its own, ads or tracking, and that opened posts stay available to read without a network (the Keychain login goes into the text along with the account, in phase 6); the "Your iCloud" row left About; the first version's note talks about what the app does; the Settings theme preview shows posts in place of the template's items.
- **Phase 5 code review.** Pagination no longer gets stuck when the list reloads or the scope changes in the middle of a page; going back to the feed, the profile or the post does not reload anything (only pull to refresh or 10 minutes idle on the feed); a reload that fails keeps what is on screen and shows the error in the footer; every load has a request counter and checks cancellation after the parse; `home` and `items` are reserved in the deep link again; and TabNews links only become a profile with a valid name (letters and numbers, 3 to 30), as the server requires.
- **Left for later (backlog):** a paginator common to the feed and the profile, the cached date formatter, UI tests with recorded data instead of the real TabNews, the public site still with the template text and the unused `CloudDocuments` in the entitlements.

## 2026-10-21: newsstand icon

- **The folder became a newsstand**, by the user's decision. The glass folder with the tab still represents the TabNews tabs; inside it, a glass awning with light stripes, the newsstand's dark background, two newspaper sheets and a glass shelf represent the news. This replaces the serif T of 2026-10-20. The image was generated in ChatGPT from an open prompt and faithfully redrawn in flat shapes, in an orange more vivid than the `AccentColor` (`DC5E1A`, `E5702A` in dark mode), by the user's decision, who asked for fidelity to the image and approved the result, so that the glass, the dark version and the tinted version are left to Icon Composer. The folder has the same margin as the Cashly card, by the user's decision: 824 pt on a 1024 canvas (100 pt on each side), with the corners taken from the Cashly card outline, which is the icon mask inset. The upper right corner of the body is the same corner as the card, lowered together with the tab, and for that reason it is not concentric with the mask; it is an accepted exception, because the tab is the concept itself, as it already was in the 2026-10-20 folder.
- **The layers come from a generator**, `scripts/app-icon.py <saída.icon> <cor clara> <cor escura>`. It writes the SVGs and the `icon.json` in four groups (awning, newspaper, newsstand and folder). The awning and the folder use the variation's color, and the newsstand background and the shelf use tones derived from it; the sheets are cream, with the print in beige. So a color variation is a single call. After generating, run `scripts/icons.sh`.
- **On Apple TV, one plane per group.** The tvOS stack accepts at most five layers, so `tv-icons.swift` joins the layers of each group into a single plane: background, folder, newsstand, newspaper and awning.

## 2026-10-21: phase 6 plan (account)

- **Phase 6 in five steps, spec in `docs/account.md`.** Sign in and out, create account and activate, recover the password, own profile and editing, and Apple TV, each with a stop for the user's ok.
- **The account lives in its own tab, "You", between Home and Settings (user decision).** Without an account, an invitation with Sign In and Create Account; with an account, the own profile with Edit and Sign Out. It is the natural home for publishing and for replies in phases 7 to 9.
- **The e-mail links end in the app by pasting the link (user decision).** The `tabnews.com.br` domain is not ours, so the app does not capture the activation, new password and e-mail change links; the `PasteButton` pastes without a permission alert and the app finishes through the API. Opening the link in the browser still works through the site.
- **On Apple TV, sign in through the iPhone app, as TV apps do (user decision).** DeviceDiscoveryUI pairs the TV with the iPhone's Tably over an encrypted local connection, with no server of ours, and the iPhone sends the session. The TV uses the same session as the iPhone, so signing out on the TV only erases its token. Creating an account and recovering the password stay on iPhone, iPad or Mac.
- **Deleting the account is an e-mail request to TabNews**, as it already was in the brief: the API has no route for the person to delete their own account.
- **Phase 6 branches from `feature/feed`**, because phase 5 has not yet entered `development` (the main checkout is on it and the merge is the user's). When phase 5 enters, `feature/account` keeps fitting without conflict.

## 2026-10-21: sign in and out (step 6.1)

- **`SessionModel` becomes the single source of the account.** It follows `sessionStates()` of the `SessionStore`, loads the account on sign-in, reloads the feed only when the state changes (not on launch with a stored session) and marks the session as expired when it disappears without the person having asked to sign out.
- **Sign in opens in a global sheet (`TablyNavigation.present(.signIn)`), not on the tab's stack.** Phase 7 will ask to sign in from the feed and the post; the sheet lives at the app root and serves any tab. On iPad and Mac it opens centered, at form width.
- **Signing out and an expired session are guides (`GuideSheet`), not alerts**, as apple-sdd asks for confirmations. "Sign In" in the expired session notice opens the sign-in sheet only after the notice closes, so as not to stack sheets.
- **The error stays below the fields, in red, and is announced to VoiceOver**; the e-mail and password typed stay. During sending the fields lock and the button becomes progress.
- **The You tab stays hidden on Apple TV until step 6.5**, when the TV gets sign-in through the iPhone; showing a form with the remote now would be thrown away later.
- **New `account` animation** (person, rating arrow, comment bubble and pencil), generated by `scripts/animations.py`, used in the invitation, in the sign-in header and in the sign-out and expired-session guides.
- **`scripts/strings.sh` does not work in this worktree.** It read `stringsdata` from old builds (with `FeatureHome`) and marked keys in use as stale; the new keys come in through the translations script, as in phase 5.
- **The You tab invitation uses the animation, as a recorded exception (user decision, design review of 6.1).** The apple-sdd recipe asks for a filled example in a full-screen empty state; the user kept the animation from the preview they chose. It became the `AnimatedEmptyStateView` component in `FeatureCore` (exception in `design-system.md`), to also serve the sign-in requests of phase 7.
- **Design review of 6.1.** While the account loads, the tab shows the own-profile skeleton (the `PersonScreen` with an example `PersonModel` that fetches nothing) instead of a loose indicator; the failure uses the `EmptyStateView` with the hero example ("MEMBER SINCE 2022", "128 tabcoins") and "Try again"; the sign-in button only swaps the label for the progress and is read as "Signing in" (`ProgressButton`, promoted to `FeatureCore` for steps 6.2 and 6.3); the sheet uses `.presentationSizing(.form)`; the form dismisses the keyboard on scroll and locks Cancel during sending; the "Sign In" title left the bar, because the header "Your TabNews account" already plays the title role and the button repeated the word; the header title wraps to several lines at accessibility sizes (it was cut at AX3).
- **Verification:** login with a wrong password against the real TabNews on iPhone 17 and iPad Air 11" (UI test `AccountTests`; the password stays in the field, even though the XCTest captures hide the dots). On iPad the sheet opens centered at form width. The `account` animation was seen in light, in dark with the plum color (the person follows the accent color), with Reduce Motion (opens on the last frame, complete) and, with the form, at the largest accessibility size. Not seen: iPhone in landscape and the Mac (build only). The path with an account (own profile, sign out, a real expired session) depends on a TabNews account, which stays with the user (`account.md`).

## 2026-10-22: create account and activate (step 6.2)

- **Create account opens in the same global sign-in sheet** (`Route.signUp`), with username (a counter of 30, letters and numbers checked while typing), e-mail and new password (`.newPassword`, which lets the system suggest a strong password) and the notice with the link to TabNews's terms of use. The You tab invitation and the sign-in screen gained "Create Account".
- **The paste-the-link step is a screen stacked in the sheet** (`ActivationScreen`), opened after creating the account, when sign-in answers "account not activated" and through the "I have an activation link" button. Stacking allows going back to fix a mistyped e-mail. The `PasteButton` pastes without the permission alert and already activates; the field also accepts typing.
- **`EmailLink` (domain) recognizes the three links in the TabNews e-mail** (`/cadastro/ativar/`, `/cadastro/recuperar/`, `/perfil/confirmar-email/`, with or without `www`) and the bare code; the activation screen rejects the other types before calling TabNews. The e-mail change path was checked in the TabNews code (`models/email-confirmation.js`).
- **Activated, signed in.** With the e-mail and password from the previous screen in memory, the app activates and signs in on its own; without them (link pasted later), it shows "Account activated. Sign in to continue." and goes back to sign-in. "I activated in the browser" only signs in, for whoever opened the link in Safari. An expired link offers "Send another link", which asks to sign in again: TabNews resends the activation while the account is still not active.
- **Two new errors in the domain, read from the TabNews response by the field key:** `usernameUnavailable` (400 with `key: username`, which covers a name in use and a reserved name) stays below the username; `linkExpired` (400 or 404 with `key: token_id`) stays below the link. The responses were checked in the TabNews code (`models/user.js`, `models/activation.js`) and became fixtures.
- **`AccountRules.isUsername` became the single rule for the name**, also used by `TabNewsLink`.
- **Design review of 6.2.** An expired link with no e-mail and password on the screen (whoever opened it through "I have an activation link") says "Sign in again and we will send another by e-mail" and offers "Sign In", which goes back to the sign-in screen, instead of asking for another link without giving the way; the username counter is read by VoiceOver ("Characters used: 5 of 30"); the link field became a single line, so Return sends (at the largest text size it shows the start of the code, which is enough for a pasted link); the instruction under the title uses `Color.secondary`, because the secondary added to the section header style came out too light.
- **Verification:** UI tests on iPhone against the real TabNews, in light and also in dark with the plum color at the largest accessibility size (the accent color enters the test through `TEST_RUNNER_TABLY_TINT`, and the tests scroll to the field before tapping): create account checks the name and turns the button on, without sending, so as not to create a real account; the activation link rejects any text, shows "expired" for an invented code and "Sign In" goes back to the sign-in screen. At AX3, titles, instructions and errors wrap to several lines and the counter goes below the field. Not seen: iPad and Mac (build only). Creating an account and activating for real depend on a user e-mail.

## 2026-10-22: recover the password (step 6.3)

- **Three screens stacked in the recovery sheet** (`Route.recovery(email:)`): the e-mail (already filled in with what the person typed in Sign In, through "Forgot password?"), the pasted link (`EmailLink`, only the new-password type or the code) and the new password (`.newPassword`). "I already have a link" skips the request.
- **When changed, it signs in on its own.** TabNews ends all sessions when the password changes; the app signs in again with the e-mail and the new password. Without an e-mail (link pasted directly) or if the sign-in fails, it shows "Password changed. Sign in with the new password." and the Sign In button.
- **The answer to the request is always the same**, because of TabNews's enumeration protection: "If there is an account with that e-mail, the link arrives shortly and is valid for 15 minutes".
- **An expired link goes back to the link screen** with the reason and "Send another link", and Continue stays disabled until a different link is pasted, so as not to take you to the new password again only to fail.
- **"Send another link" appears whenever the link has expired (design review of 6.3).** With the e-mail, it asks again; without it ("I already have a link", deep link or e-mail still invalid), it goes back to the e-mail screen with focus on the field and the text "Type your e-mail and we will send another", so it does not end in a dead end.
- **The paste-link field became a component (`LinkPasteField`)**, used in activation and in recovery, along with the notice footer (`NoticeFooter`).
- **Stacked screens receive the model explicitly** (`.environment(model)` on the `navigationDestination`): the destination inherits the stack's environment, not that of the screen that declares it, and without this the app hung when opening the link step (seen in the UI test).
- **Verification:** UI test on iPhone against the real TabNews, in light and in dark with the plum color at the largest accessibility size, with a sample e-mail (TabNews answers the same and sends nothing) and an invented code (TabNews rejects it as expired): e-mail, link, new password, "expired" and "Send another link". No real password was changed. Really changing the password depends on a user account. iPad and Mac by build only.

## 2026-10-22: own profile, editing and deletion (step 6.4)

- **Edit profile opens as a route of the You tab** (`Route.editProfile`), on the stack on iPhone and alongside on iPad and Mac, like the post. It is a form with sections: username (counter and the `tabnews.com.br/<nome>` address in the footer), bio in markdown (up to 5000 characters, counter read by VoiceOver and the preview with the post's `MarkdownView`, built off the main actor 300 ms after typing stops), and email and "Notificações por e-mail".
- **Save sends only what changed** (`ProfileChanges`), with the email compared ignoring case and the bio without trailing spaces, as TabNews stores them. A name already in use shows under the name field; the rest, in the email footer.
- **Changing the email asks for the confirmation link** on the stacked screen "Confirme seu novo e-mail" (`PATCH /email-confirmation`), with the same `LinkPasteField`; the other changes are already saved before. An expired link offers "Enviar outro link", which repeats the change request. An email already in use on confirmation becomes the new error `emailUnavailable` (400 with `key: email`).
- **The password is not changed through the editor** (TabNews discards the field): "Trocar senha" opens recovery with the account's email.
- **Leaving the editor with changes asks first** in a guide "Descartar as alterações?", with Descartar and Continuar editando; the back button is hidden while there are changes and Cancelar appears in its place.
- **The own profile rebuilds itself when the account changes** (`.id` by the account's person), to show the new bio and name without pulling to refresh.
- **Delete account is a guide that writes to TabNews** (store guideline 5.1.1(v)): it explains that TabNews does not let apps delete accounts and opens Mail to `contato@tabnews.com.br` with subject and body in Portuguese (it is for the TabNews team) and the username; without Mail configured, the text itself shows the address. The address still needs to be confirmed with the TabNews team (`account.md`).
- **Design review of 6.4.** In the own-profile bar, the menu (`ellipsis`) and "Editar perfil" (`pencil`) sit in separate groups divided by `FixedToolbarSpacer`, with the main action alone at the end; the editor's Save is the prominent `checkmark` of the recipe (the `ProgressButton` gained the symbol option, and VoiceOver still reads "Salvar"); the email footer and the preview delay moved out of the view into the model (`emailSectionFooter`, `previewBio()`); the text of the delete guide was shortened to fit in 3 lines on iPhone, with the address in the text itself.
- **The guides (`GuideSheet`) scroll at accessibility sizes.** With the largest Dynamic Type, the measured height went past the screen and the end of the guide (the buttons) was cut off; now, at those sizes, the guide opens at full height (`.large`) inside a `ScrollView`. It applies to all the app's guides (sign out, expired session, discard, deletion, recommended update). The apple-sdd reference asks to split into pages; the user chose to scroll only at those sizes, and the exception is in `design-system.md`.
- **Development route `tably://developer/profile-editor`** (Debug only) opens the editor with a sample account (`Account.sample`, name `tablyreader`), to check the screen and test the interface without a TabNews account; saving there fails, because there is no session.
- **Development routes `tably://developer/email-confirmation` and `tably://developer/delete-account`** (Debug only) show the new-email confirmation and the delete guide with the sample account, to check both screens without an account.
- **Visual check:** editor, email confirmation and delete guide seen in light and dark with the plum color at the largest accessibility size (the counter moves below the name, the footers wrap onto several lines, the guides scroll down to the buttons); at normal size the delete guide takes 3 lines.
- **Verification:** editor tests with the fake repository (only what changed, name in use, long bio, preview, email change with link, expired link and resend, email in use, discard, deletion by email) and an interface test on iPhone through the development route (invalid name, Save only with a valid change, discard guide). Actually saving and confirming the email depend on a user's account. iPad and Mac by build only.

## 2026-10-22: Apple TV signs in through the iPhone (step 6.5) and end of phase 6

- **The session goes from the iPhone to the Apple TV through the encrypted local connection of DeviceDiscoveryUI, with no server of ours** (the user's decision). The `tably-session` service is in the `Info.plist` (`NSApplicationServices`: the TV browses, the iPhone and iPad advertise). The contract lives in the domain (`SessionTransfer`, with the opaque connection point `SessionTransferEndpoint`, so the domain does not depend on the Network framework) and the connection in `TablyData` (`NetworkSessionTransfer`): the message is a short JSON (`SessionTransferMessage`, up to 4 KB) with the token and its expiry, or the refusal.
- **On the iPhone, the app listens from launch** (Apple asks for the listener to be ready before the TV connects) and asks in a guide "Entrar na Apple TV?" with the account name; without a session, it answers on its own that there is no account, and a second request while the first is open is refused. Nothing leaves the iPhone without the person tapping Entrar.
- **On the TV, the You tab appears** with its own invitation: "Entre com o app Tably no seu iPhone ou iPad", without Create account (the text says that is done on the iPhone, iPad or Mac) and with the button "Entrar com o iPhone", which opens the system device picker full screen. The TV stores the token in the Keychain and checks it with `GET /user`; if it is not valid, it deletes it and shows the reason. Refusal, iPhone without an account and network failure have their own errors (`pairingDeclined`, `pairingSignedOut`, `pairingFailed`).
- **Before opening the picker, the TV asks the system whether it does the pairing** (`devicePickerSupports`): without support (Apple TV HD, simulator), it shows "Entrar com o iPhone precisa de uma Apple TV 4K" under the button, instead of opening a screen that covered the invitation.
- **The TV uses the same session as the iPhone, so signing out on the TV only deletes its own token** (`signOut` without `DELETE /sessions` on tvOS), and the sign-out guide says the iPhone stays connected. On the TV only the profile and Sair remain; editing and deleting the account stay on iPhone, iPad and Mac. It holds as a rule for the next phases: **on Apple TV the focus is consuming content, not editing** (the user's guideline on 2026-10-22), so rating, commenting, publishing and editing (phase 7) do not go on the TV; it reads the feed, posts, comments and profiles.
- **The description of empty states with animation wraps onto several lines** (vertical `fixedSize` in `AnimatedEmptyStateView`): on the TV it was cut off when the error line appeared.
- **The service usage text in the `Info.plist` stays in English (the user's decision, design review of 6.5)**: it lives inside a list of `NSApplicationServices`, which the `Info.plist` catalog does not reach, so it ships in one language only; between Portuguese (TabNews's audience) and English, the user chose English, and set the general rule: **English is always the primary language, aiming at the international market** (also recorded in the apple-sdd, `localization.md`). The exception is in `design-system.md`.
- **Development route `tably://developer/tv-sign-in`** (Debug only) shows the iPhone guide without needing a TV.
- **Verification:** tests of the message, of the request on the iPhone (one at a time, refusal without an account) and of the pairing on the TV with the fake repository; an interface test on Apple TV through the remote (invitation, focus on "Entrar com o iPhone", Apple TV 4K notice in the simulator) and on iPhone through the development route (guide and Cancelar). Real pairing only happens on an Apple TV 4K with the iPhone nearby, which stays with the user. iPad, Mac and Vision Pro checked by build; the You tab on iPad was already seen in 6.1.

## 2026-10-22: translating posts with the Translation framework (plan of step 6.6)

- **Posts and comments can be read in the app's language, for free** (the user's decision): Apple's Translation framework translates on the device, with no key or server. It fits with English as the primary language: people who do not read Portuguese use Tably from the start.
- **Translation in place, in the app's markdown reader**, with "Ver original"; code, links and names stay intact. The system's ready-made sheet (`translationPresentation`) was dropped because it takes the post out of the layout.
- **iPhone, iPad and Mac only**: in Xcode 27 the framework is unavailable on Apple TV and Vision Pro.
- **It enters as step 6.6**, right after the account, so the following phases are not renumbered; spec in `translation.md`.
- **Correction in the roadmap:** phase 10 said "read and rate" on Apple TV; with the TV-only-for-consuming guideline, it became "read only".

## 2026-10-22: code review of phase 6

- **Pairing with a real deadline:** the connection read on the TV cancels the `NWConnection` when the task is cancelled (`withTaskCancellationHandler`), so the 30 s timeout and a connection failure end the wait; before, the task group waited for the read forever.
- **The TV checks before announcing:** the received token is written silently (`SessionStore.stage`), checked with `GET /user` and only then announced (`publish`). If the check fails, it is removed without triggering the expired-session guide; without a network, the error is "offline".
- **On the iPhone, the request goes away when the TV gives up:** `SessionTransfer.events()` now sends `requested` and `withdrawn`; the request leaves when the TV's connection closes, after 30 s or when it is answered (which also closes the guide in the other iPad windows). A listener that fails is discarded and recreated on the next listen.
- **Without a session on the iPhone, the TV hears "sign in on the iPhone first"** instead of "cancelled on the iPhone": the actor decides, by the stored session.
- **The TV never shows the password form:** the expired-session guide and the deep links to sign in, create account and recover only lead to the You tab.
- **"Already in use" only when TabNews says so:** a taken email or username requires `ALREADY_EXISTS` (or, for the reserved name, `any.invalid`); other format refusals show the server's message.
- **The name of the `tably-session` service lives in `SessionTransferEndpoint.service`** (the `Info.plist` repeats the text because it does not read code).

## 2026-10-22: step 6.6, translating posts and comments

- **Highlights inside a sentence disappear in translation:** bold, italic, strikethrough and highlighter join the surrounding text so the translator receives the whole sentence; translating piece by piece would break the word order. Code, links, math and line breaks still separate the pieces. Translation with `AttributedString` and `skipsTranslation` (iOS 26.4) can keep the highlights, but it depends on the framework preserving custom attributes, which can only be checked on a device; it stays in the backlog.
- **The translator lives in `FeatureContent`**, not in `FeatureCore` as the spec planned: only the post and comments use it, and the `TranslationSession` only exists on iPhone, iPad and Mac.
- **A comment is translated through the menu (touch and hold) and the VoiceOver actions**, so as not to put a button on every comment; the comments footer now says "ver o perfil ou traduzir" where translation exists.
- **Source language:** `NLLanguageRecognizer` over the first 2,000 characters; below 60% confidence, Portuguese.
- **One session at a time (code review):** the model only requests a session when the queue was idle; the run drains the queue while the language pair is the same and ignores a second simultaneous run. The translation keeps the source text and is only valid if it has not changed by the time the answer arrives.
- **Style exception: `SessionTranslator` is `@unchecked Sendable` without a lock.** The Xcode 27 SDK's `TranslationSession` is a class without `Sendable` and the `translations(from:)` method leaves the caller's actor; with the protocol `@MainActor` or with `nonisolated(nonsending)` the compiler refuses ("sending self.session risks causing data races"). The session is never shared: it lives only inside the `.translationTask` action, which awaits the model to the end, and one run at a time is guaranteed by the model.
- **Comments footer:** it talks about translating only when some comment can be translated; on Mac it says "Click" and "Control-click" (design review).


## 2026-10-22: translation turned on behind a flag and voice without the system voices

- **Translation stays on, behind the `translation` flag** (the user's decision; on by default, it can be turned off through the remote CloudKit flag if the check on a real iPhone, still in the backlog as P1, shows a problem).
- **Spoken reading does not use the system voices** (`AVSpeechSynthesizer`): the user found the quality poor. The voice phase starts from downloadable neural voices.
- **Voices of real people without authorization stay out**, even under another name or in a comic tone (image and voice rights, App Store 5.2); the remote voice flag is an operations flag and stays on in the version sent for review (App Store 2.3.1).
- **Listen phase after phase 7, numbered 7b** (the user's decision): the number avoids renumbering the following phases, already cited in other docs. **All voices in Pro**; the voices come from own recordings with written authorization and from original comic characters (without imitating real people), downloaded from the CDN on the user's VPS.

## 2026-10-22: plan of phase 7 (participate)

- **Four steps** (the user's decision): 7.1 rate; 7.2 comment and reply; 7.3 publish; 7.4 edit, delete and balance. Spec in `participate.md`.
- **Rate in the post header and on each comment, always visible**, as on the site (the user's decision); the balance changes at once and goes back if the API refuses.
- **Comment in a sheet with editor and preview** in the app's reader (the user's decision), the same sheet for publishing and editing, in a new target `FeatureCompose`.
- **Drafts in both places** (the user's decision): autosaved on the device and "Salvar como rascunho" on TabNews. Since TabNews does not return drafts on any read route (contract `11aa57b`), the app keeps the list of drafts it sent itself; drafts created on the site do not appear in the app.
- **A comment always with `status: published`:** the API default for `POST /contents` is draft.

## 2026-10-22: step 7.1, rate

- **The rating errors come from the official codes** (`OWN_CONTENT`, `RATE_CONTENT:NOT_ENOUGH`, `SERIALIZATION_FAILURE`, read in the TabNews code); the 72 h limit has no code, and only the rate route returns that 400, so the repository translates it into `voteLimit`.
- **The balance leaves the details text when the arrows appear**, so it is not read twice; the vote control carries the balance as the arrows' value in VoiceOver.
- **Glass capsule on the post, compact on the comment (design review):** on the post the arrows and the balance sit in a capsule with the system glass (`surface(in: .capsule, interactive: true)`), which aligns the control to the margin; on the comment the control sits to the right of the author, without a background, and the error appears at full width under the header. A single term per language, aligned with "qualificar" ("Rate Up"/"Rate Down"), and lowercase "tabcoins" in the errors too.
- **Without an account, the vote waits only for the Entrar that the arrow opened:** if the sheet closes without an account, the pending vote is discarded.
- **Without an account, the arrow asks to sign in and the rating happens on returning with an account.**

## 2026-10-22: dashboard and five tabs (plan, phase 7b)

- **Five tabs** (the user's decision): Home (dashboard), Feed, Publish, Library and You; Settings leaves the bar and goes into You. The phase comes right after 7, as 7b; Listen becomes 7c.
- **You is the highlighted tab** (the user's decision). In the iOS 26 `TabView` only the search tab gets the separate place in the bar, so the highlight of You needs its own design (for example the photo or initial of the account as the icon); it is left for the phase spec.
- **Publish is a screen, not an action**: the HIG advises against a tab that only fires an action, so the tab shows the writing desk (new post and drafts) instead of opening the editor directly.
- **Liking is free and local; dashboard with extras in Pro** (the user's decision): likes, reads and the basic dashboard stay on the device; the taste profile, iCloud sync and summaries with Foundation Models go in Pro.
- **What the person rated comes from the app itself**: the TabNews API does not list someone's ratings, so the app records the ones it makes (since 7.1); those made on the site do not appear.
- **No server search**: the API has no search route; if search returns, it searches what the app already has.

## 2026-10-22: step 7.2, comment and reply

- **Draft in a file, not in the cache:** the `FileDraftStore` writes a protected JSON per target in Application Support; the `TablyCache` can be erased when clearing the cache and would take the text with it.
- **Cancel does not ask:** the draft is already saved; whoever wants to delete uses **Descartar rascunho**, which confirms in a guide.
- **Comment sits under the Comments title**, in the same text-button family as Translate; replying to a comment is in the menu and the VoiceOver actions, like Translate.
- **The published comment reaches the screen through `SessionModel.lastPublished`:** the sheet and the post do not know each other (routes), so the post observes the session's last publication, inserts the comment under the right parent and scrolls to it.
- **Developer link `tably://developer/compose-reply`** opens the reply sheet without an account, to test and check the design.
- **Design review of 7.2:** the footer with the error and the counter became `FeatureCore` components (`FieldFooter`, which notifies VoiceOver, and `CharacterCounter`, with `numericText`), also used in the profile editor; Translate and Comment use the same `TextActionLabel`; the post button is "Add a Comment" (verb) and the field is "Comment" (noun); "Descartar" uses the same verb in every key of each language (in Russian it stopped being equal to Cancel).
- **Scrolling to the new comment uses `.smooth`**, the default curve (the case is not in the apple-sdd curve table).
- **Cancel on the sheets uses `.tint(Color.primary)`**, as bar buttons require: fixed on the reply sheet and on the sign in, create account, recover password and edit profile sheets.

## 2026-10-22: step 7.3, publish

- **Preview below on iPad and Mac too:** the spec planned the preview alongside on iPad and Mac, but the sheet has form size, too narrow for two columns; it stayed below the text, as in the reply.
- **The same sheet to comment, publish and edit a draft:** the `ComposeModel` gained a title and a source when the target is not a reply, and the buttons Publicar and Salvar como rascunho no TabNews.
- **Drafts on TabNews stay in the You tab menu** until phase 7b creates the Publish tab.
- **Sign in and continue became navigation's job:** `TablyNavigation.present(_:isSignedIn:)` keeps the route and opens it when the sign-in sheet closes with an account (closing without an account discards it); the post and the comments keep their own pending request.
- **The published post opens by itself:** `SessionSheets` observes the session's last publication and opens posts (not comments) in the current tab.
- **Developer links:** `tably://developer/compose-post` and `tably://developer/drafts`.

## 2026-10-22: step 7.4, edit, delete and balance

- **The notice after saving to TabNews is a guide** (the user's decision: notify and give a shortcut): the design system has no temporary notice and the apple-sdd says confirmations are guides.
- **Edit fetches the current text from TabNews** before opening the fields (with loading), instead of trusting what the screen has, and notifies the screen through `SessionModel.lastEdited`, separate from `lastPublished` so as not to open the post again.
- **Deleting a comment replaces it with "Comentário removido"**, the same node TabNews returns for deleted comments, so the replies stay in place.
- **The balance on the own profile is explained by the official code** (`balance.rateContent`: whoever rates spends 2 tabcoins and earns 1 tabcash; the author gains or loses 1 tabcoin).
- **Debug paths** to see what needs an account: `-tably.developer.previewOwner <usuário>` (treats that author's content as yours), `tably://developer/compose-edit`, `tably://developer/draft-saved` and `tably://developer/own-profile`.

## 2026-10-22: reviews of phase 7

- **Drafts separated by account:** the local draft key carries the id of whoever is connected (fixed when the sheet opens, waiting for the account to load), and the list of drafts on TabNews only shows those of the current account; on a shared device, one account does not see another's text.
- **After sending, the draft does not come back:** a "sent" mark is set right after TabNews's response, before any other wait, and autosave respects it.
- **Replying without an account uses navigation**, like New post: the sign-in sheet opens and the editor only appears when it closes with an account (before, the editor could be closed along with the sign-in sheet).
- **Edit knows whether it is a comment before loading** (`ComposeTarget.edit(_:isComment:)`); if the original cannot be fetched, the sheet shows the error with Try again and does not allow saving.
- **Discard in an edit goes back to the published text**, and a text equal to the published one deletes the local draft.
- **"Limite de 72 horas" only for the 400 without code and without field** (`TablyError.badRequest`), which only the rate route returns; other refusals show the server's message.
- **A delete that fails leaves the guide open with the reason**, on the post, on comments and in the draft list.
- **The saved-draft guide** follows the recipe: Concluído is the main button, Ver rascunhos is the secondary, and the list only opens after the sheet closes.
- **Try again in an edit returns the local draft** over the original, as when opening the sheet; a send that fails writes the text to the device at once.

## 2026-10-22: design review for the merge of phases 5 to 7

- **A single merge of `feature/participate`** (the user's decision): it contains `feed`, `account` and `translation`; the reviewer evaluated the whole diff against `development`.
- **Fixed terms:** "publicação" in Portuguese and 帖子 in Chinese for post; "tabcoins" always lowercase, in the 10 languages; "qualificar" in Portuguese and 评价 in Chinese for giving tabcoins.
- **Delete post and delete comment have their own texts**, so the sentence agrees with the gender of each word in Portuguese, French and Russian.
- **The guide "Conheça o Tably" talks about the three tabs** (Home, You and Settings).
- **The You tab replaces the user menu** in the tabs (exception in `design-system.md`).

## 2026-10-22: spec of phase 7b ([dashboard.md](dashboard.md))

- **You uses `TabRole.prominent`** (the user's decision): iOS 27 added the `prominent` role to `TabRole`, which gives the tab the separate place in the bar; the app already targets iOS 27, so there is no own design. With an account, the icon is the photo or the initial.
- **The three Pro extras in the last step** (the user's decision): taste profile, iCloud and summaries with Foundation Models go in 7b.5, behind the `pro` flag until the phase 11 store.
- **Five steps** (the user's decision): each brings its tab (Home and You in 7b.1, Library in 7b.2, Publish in 7b.3), so no tab appears empty.
- **Balance footer right below the hero** on the own profile (the user's decision), next to the number it explains.
- **Own database for the Library:** `TablyLibrary`, separate from `TablyCache`, because clearing the cache must not erase the history; designed CloudKit-compatible from the start (optional attributes, no `unique`), so 7b.5 only turns sync on.
- **New post lives in the Publish tab:** it leaves the feed bar and the You menu; the You menu ceases to exist and becomes the tab's sections.

## 2026-10-22: step 7b.1, tabs and You

- **Three tabs for now:** Home, Feed and You (`TabRole.prominent`); the Settings tab left, and the Settings sections live inside You (`SettingsScreen(title:top:bottom:)`); on Mac the Settings window stays. Library and Publish arrive in their own steps.
- **The You icon is the initial:** TabNews has no profile photo; the symbol `<letra>.circle.fill` shows the initial of the name.
- **Feed as a plain list with a new row and order in the bar** (the user's request after seeing the app on the device): author with the initial, time, title, source and metrics with icon; Relevant and Recent in a bar menu.
- **The publication row went to `FeatureCore`** (`PublicationRow`, `PublicationLink`), because Home and, in 7b.2, the Library also use it; features do not import each other.
- **Balance footer right below the hero** on the own profile, next to the number.
- **`tably://settings` opens You**; `tably://feed` opens the Feed.

## 2026-10-22: step 7b.2, Library

- **The record keeps the whole publication:** each read, liked and rated item carries the `Publication` in JSON, so the Library row opens like the feed's, even offline.
- **Shared state in `FeatureCore`:** the `LibraryState` (created in `TablyWindow`) knows what is liked and notifies the screens through a revision counter; the post, the feed, Home and the Library do not know each other.
- **Progress by the screen's foot, without an anchor:** the fraction of the body that has passed the screen's foot is enough to continue where it stopped; progress only goes up.
- **Removing a row does not ask for confirmation;** clearing the whole history does.
- **Library scope in a bar menu**, like the Feed order (the user's request for the Feed, extended to the Library).

## 2026-10-22: step 7b.3, Publish

- **The draft keeps owner and target:** the key (with the account id) and the `ComposeTarget` go in the draft's own file, so the Publish tab can list and reopen each one in the right editor; drafts without a key (earlier ones) do not appear so they do not leak between accounts.
- **New post only in Publish:** it left the Feed bar (which also solves the bar order pointed out in the 7b.1 review) and the Activity section of You, which ceased to exist.
- **Drafts on TabNews inside the tab:** the list became the "On TabNews" section; the saved-draft guide leads to the Publish tab.
- **Apple TV without Publish:** the tab disappears on tvOS (the TV only reads).

## 2026-10-22: step 7b.4, Home dashboard

- **Each day's balance is recorded when the account loads** (`SessionModel.loadAccount`), one record per account per day, 90 days; the change compares with the record from 7 days ago (or with the first, while there is not a week yet).
- **Evolution in bars with Swift Charts**, only from 3 days recorded in the last 14; at accessibility sizes the axis shows one date per week and fewer value marks.
- **"See All" leads to the right Library scope:** Home requests the scope through `LibraryState.requestedScope` and changes tab; the scope (`LibraryScope`) went to `FeatureCore`.
- **Sample dashboard in Debug** (`tably://developer/home-sample`), to check the design with an account without a real account.
- **`tably://publish` on Apple TV opens Home**, since the tab does not exist there.

## 2026-10-22: step 7b.5, Pro behind the flag

- **Flag `pro` ("Tably Pro Preview")** off by default, until the phase 11 store.
- **Taste profile calculated on the spot from the Library**, without storing anything new; restarting only records the date from which signals count.
- **"Para você" only reorders what Home already fetched**, with no new call and without repeating what the person already liked or read.
- **iCloud only on the device and decided when the app opens:** in the simulator CloudKit without the capability brings the app down; turning the flag on asks to reopen Tably.
- **Summaries through Foundation Models with `@Generable`**, up to 3 points in the app's language, without code; the notice that it may be wrong stays on the card itself.

## 2026-10-23: code review of phase 7b

- **Resuming reading waits for the real post:** the body is only measured when the real document is on the screen (the loading skeleton has height and fired the measure early), and the scroll to where the person stopped happens when there is a measure and pending progress at the same time. Progress is also saved when going to the background.
- **Progress written at once:** `LibraryStore.recordRead` reads and writes inside the same actor, keeping the highest progress and the `openedAt` of the last opening; the Library is only notified when the post enters or leaves "continue reading".
- **Day balance on every trigger:** returning to Home after 10 min reloads the account, and an accepted rating too; the dashboard follows the new balance.
- **Duplicates from another device:** reading the database keeps the newest record per post (and per day, in the balance) and deletes the leftovers when writing; removing a like really removes it, instead of toggling.
- **Taste profile:** only nouns and names, with an empty-word list in Portuguese and English ("Como", "Por que"…), calculated off the main thread; "Para você" does not repeat the highlights right below.
- **Draft without an owner:** with a session open and the account still not loaded, the draft goes to a key that no account lists, instead of the key of someone without an account.

## 2026-10-23: spec of phase 7c ([listen.md](listen.md))

- **Piper with sherpa-onnx on the device** (the user's decision): light voices trained from VoiceStudio/OmniVoice, which serve only to create the voice and generate the training set; OmniVoice does not run on the iPhone and does not produce a voice file of its own (it clones on the fly from a reference audio).
- **Portuguese and English from launch** (the user's decision), with the voice chosen per language and the translated version read when it is the one on screen.
- **5 voices or more at launch** (the user's decision), with at least 2 per language, between authorized own recordings and original characters.
- **Generating the audio on the VPS was dropped:** it would need a GPU on the server, synthesis of each post and the text leaving the device.
- **Voices produced on a Windows PC** (the user's request: the Mac here has no memory): VoiceStudio runs on Windows with CUDA and Piper training on WSL2; the scripts are pure Python, and without an NVIDIA card the training goes to a rented cloud GPU.
- **Chatterbox generates the training set** (the user's decision): Chatterbox Multilingual is MIT and clones the reference in pt and en. The OmniVoice weights are CC-BY-NC, so it and VoiceStudio stay for tests only. The Piper base is `en_US-ljspeech-medium`, in the public domain, because the pt-BR bases come from `lessac`, which has an uncertain data license.
- **espeak-ng in the app and Tably as GPL** (the user's decision): sherpa-onnx 2.0 (2026-10-23) removed espeak-ng for being GPL. Without it, Piper would need a pronunciation dictionary, and words outside it (usernames, new terms) would come out badly.
  - The app is pinned to sherpa-onnx 1.13.8 with espeak embedded, which obliges Tably's code to be published as GPL.
  - Alternatives dropped:
    - Piper with a dictionary: fails on words outside it.
    - Supertonic 3: does not allow own voices.
- **The development Mac does not run voice models** (the user's request: no space): production stays on the Windows notebook (WSL2) and a rented GPU; the scripts are pure Python.

## 2026-10-23: step 7c.2 (catalog, download and voices screen)

- **Voices state in the window:** the `VoiceLibrary` (`FeatureCore`) lives in the window, like the `LibraryState`.
  - It keeps the catalog, the installed voices, the downloads in progress and the voice chosen per language, the latter in `UserDefaults`.
  - So the download continues when the person leaves the screen, and the post (7c.3) will know whether there is a voice for the language.
- **Foreground download in this step:** `URLSession` with resume by `Range` and `sha256`; the background session, which continues with the app closed, goes to 7c.4, together with background playback.
- **Own zip reader:** espeak-ng-data comes in zip, and iOS does not open zip without a library. The `ZipArchive` reads the central directory and decompresses with Compression, refusing paths that leave the folder, without adding a dependency.
- **Apple TV in Caches:** tvOS does not keep files in Application Support; if the system deletes it, the voice shows up again to download.
- **Voice row:** listen and the action always in the same columns, and the downloaded voice shows the chosen mark in place of the action. At accessibility sizes, the row stacks and the type icon leaves.
- **Delete without a destructive role on the swipe:** the swipe button does not use `role: .destructive`, because the `List` then expects the row to disappear, and the deleted voice stays in the list as available (the app closed with "Invalid number of items").
- **`voices` animation** (headphones, wave and quote) generated by `scripts/animations.py`, for the delete guide and, in 7c.3, for Listen.

## 2026-10-23: phase 7c changes to Pocket TTS ([listen.md](listen.md))

- **The person creates their own voice in the app** (the user's request): they can record or use any audio to take the voice, and the ready-made voices come from the VPS.
- **Pocket TTS on the device in place of Piper** (the user's decision):
  - It clones from 5 to 20 s, with no training, in real time on the CPU, in Portuguese and English.
  - The code is MIT and the weights are CC-BY-4.0.
  - The hours of training, the GPU, the Windows notebook and the MCP go away.
  - The MCP with Piper training was dropped: it asked for a GPU, hours and an installation on each system.
- **Everything in the app, no MCP** (the user's decision): record or import, trim the excerpt, confirm consent, name and listen.
- **Models in Apple's Background Assets and the 5 voices in public CloudKit** (the user's decision): Apple hosts the packs per language for free, and the ready-made voices are small files that are published without a new build.
- **Mandatory consent and voices created private:** the Pocket TTS license forbids cloning a voice without consent. The confirmation is a step with no shortcut, and the voices are not shared.
- **The decisions of the same day about these stop holding:**
  - Piper with sherpa-onnx;
  - Chatterbox as generator;
  - the LJSpeech base;
  - embedded espeak with Tably as GPL (Pocket TTS does not use espeak);
  - the catalog on the VPS.
- **Plan B:** if the technical test of 7c.3 fails Portuguese (Portugal accent, speed or memory on the iPhone), the Piper plan returns. That is why the 7c.1 tools stay until 7c.4.

## 2026-10-23: step 7c.3 (technical test of Pocket TTS)

- **FluidAudio 0.17.7 to run Pocket TTS:** it is Apache-2.0, runs on Core ML, has the Portuguese and English packs with cloning and accepts its own models folder. It is pinned to the version and only in `TablyData`.
- **Portuguese on the 24-layer model, with int8 and without the Neural Engine:** the user found the voice cloned on it good, and the 12-layer ones hardly natural.
  - The Neural Engine does not compile this model.
  - On the default path, the app went over 2 GB of memory and was terminated. With int8 on CPU and GPU it sits at 961 MB and at 1.7 to 1.9× real time on the iPhone 17 Pro.
- **The default voice is Rafael's** (the user's decision): cloned from 17.5 s recorded by him. Sending your own audio counts as consent.
- **Free solutions only** (the user's decision): cloud voice (OpenAI, ElevenLabs) was dropped.
- **Dropped for quality:**
  - Supertonic 3: no naturalness, even on the best voice (M3).
  - Chatterbox Multilingual: 2.2 GB and below real time.
- **On this Mac, the GPU path fails in Core ML** (error "E5RT" on macOS 26 with M1 Pro). On the iPhone, CPU and GPU worked.
- **The Voice Lab left after the measurements:** it was a developer screen outside the design standard, and the measurements stayed in the spec. The 7c.4 voices screen replaces its use.

## 2026-10-23: step 7c.4a (default voice and model download)

- **The default voice goes inside the app, and the model does not:** the two voice files add up to 1 MB; the models, from 433 MB to 1.56 GB per language, are downloaded when the person asks (the user's request: the app cannot ship with more than 2 GB).
- **Download through FluidAudio itself:** to disk, with resume and progress, into `Application Support/Voices`, outside the backup. After the download, the app deletes the sample voices from the pack.
- **The state is per language:** each voice's row shows the state of its language's model. "Remove Download" deletes the model; the voice stays in the list and downloads again when the person listens.
- **The preview is generated on the device:** there is no preview file to host, and the preview already is the voice the person will hear.
- **The VPS catalog, the zip reader, the download transport and the Piper tools left:** they were left unused with Pocket TTS.
- **The app deletes the `fluidaudio` folder from the technical test:** the models downloaded in development builds stayed there, with about 2.4 GB.
- **The default voice is called Tabby** (the user's decision): an original character with Rafael's voice, without his name. The idea of a character that recalled Filipe Deschamps was left out because it would give the impression of being his voice, or an endorsement.

## 2026-10-23: step 7c.4b (listen to the post)

- **Streaming in a single session:** generating sentence by sentence repeated the voice processing on each call, and short sentences stalled the audio (the user's report). Now the post goes in one `PocketTtsSession` and the audio plays in `AVAudioEngine` as it arrives.
- **CPU instead of CPU and GPU:** with the screen locked iOS denies the GPU and the reading failed. The speed on CPU only still needs to be measured on the device.
- **Stop ends everything** (the user's request): accessory, audio session and Now Playing disappear together.
- **Player footer redesigned** (the user's critique: "everything mini, badly distributed"): large controls and options in three columns, in a full-width glass panel.
- **Interruptions through the new iOS 27 notification** (`didBecomeInactiveNotification`); the old one became obsolete.

## 2026-10-23: post header and confetti

- **Critique before the redesign** (done at the user's request):
  - everything was stacked on the left and the right half was empty;
  - Translate and Summarize each took a whole line;
  - the tabcoins were a small gray capsule;
  - the author was just text.
- **The new header** uses the width in two lines of capsules, and the author becomes a line with an avatar.
- **The total of comments left the metadata line and became an action:** it leads to the discussion.
- **Confetti when giving a tabcoin** (the user's request; later, also at his request, it went from rain across the screen to a burst coming out of the ▲ button): it appears on the tap, together with the optimistic total, and does not wait for the server's response. Only on the up vote. The haptic is light and not success, because the vote can still be refused.

## 2026-10-23: plan of step 7c.5 (create your own voice)

- **Cloning on the device through FluidAudio:** `PocketTtsManager.cloneVoice(from:)` runs the Mimi encoder of the language's pack (about 28 MB, downloaded the first time). Nothing leaves the device.
- **Excerpt of up to 10 s, not 20:** the encoder has a fixed 10 s input; the rest would be cut. The app suggests the best 10 s and accepts from 5 s.
- **One voice serves all downloaded languages:** the excerpt is kept and each language generates its own voice file. So the person hears English posts in their own voice, and a language downloaded later gets the voice without re-recording.
- **Sync the excerpt, not the voice file:** the file depends on the model and the language; the excerpt is the source. Each device generates its own.
- **In three sub-steps** (engine and list, creation, sync), with a stop for the ok between them.

## 2026-10-23: step 7c.5a (engine and list of created voices)

- **Created voices live inside each language, not in a section of their own:** the choice is per language, so the voice appears where it is chosen. It has the microphone icon, "Your voice" and only "Ready", without the size, which belongs to the language's model.
- **Rename with a text-field alert and delete with a guide:** deleting removes the voice from all languages and, if it was in use, the language goes back to the first voice in the list.
- **Generation for new languages runs in a queue, one at a time,** after loading the screen and when a download ends. If an attempt fails, the queue continues with the others and tries again on the next opening.
- **Creating and failing does not leave a half voice:** if the cloning of a language fails, the voice is deleted and the error returns to the screen.
- **Interface test with a fixed choice** (`-tably.voices.chosen <dict/>`), so as not to depend on what was left saved in the simulator.

## 2026-10-23: profile and comment row in the new layout

- **Critique before the redesign:**
  - the profile used an `insetGrouped` list, with the bio and the publications in cards;
  - the centered hero (chip "MEMBER SINCE", huge tabcoins and small tabcash) took about 400 pt before any content and had no avatar;
  - the scope selector sat in the section header, outside the Feed and Library standard;
  - on the comment, the author came in `rowTitle`, with votes to the right of the header, and replying was hidden in the context menu.
- **Profile:**
  - moves to a plain list, with the header on the left (avatar, tabcoins, tabcash and "Member since");
  - the scope goes to the bar menu;
  - the publications get a section title with the scope, so it is clear what is in the list.
- **Comment:**
  - the byline follows that of the `PublicationRow`;
  - votes and Reply sit on a line below the text.
  - The help text ("Touch and hold to reply…") stayed as it was, because replying also remains in the menu.
- **The `VoteControl` did not change:** the row uses the compact mode as before, just in another place.

## 2026-10-23: step 7c.5b (create the voice)

- **The flow is a six-step guide** (`GuideSheet`), like the app's other confirmations:
  1. source: record, Files or Photos;
  2. read aloud, with the bar level meter and up to 15 s;
  3. excerpt as a waveform;
  4. consent;
  5. name;
  6. done, with the preview.
- **The entry is a "Create Your Voice" row** right below the hero of the voices screen. It is off without a downloaded language or with 10 voices, and the footer says why.
- **The excerpt is chosen automatically:** the 10 s with the most speech. The person drags the highlight and listens before continuing. The warnings (low, clipping, too many pauses) guide but do not block.
- **Consent is a switch:** without ticking it, it does not continue (Pocket TTS license).
- **Importing without SDK 27 deprecated APIs:** `AVAudioFile` reads the audio; a video first goes through `AVAssetExportSession` to M4A. Both are converted to 24 kHz mono, up to 120 s. Recording uses the new `installAudioTap`.
- **None of this exists on Apple TV:** the TV is consume-only, with no microphone or file picker.
- **Name up to 30 characters,** when creating and when renaming.
- **`-tably.developer.sampleRecording`** (DEBUG only): swaps the microphone for a synthetic recording, so the interface test can go through the flow in the simulator.
- **Post header adjustments at AX** (findings from the profile fork and the AX3 check):
  - the avatar leaves;
  - date and "Edited" stack;
  - the capsules show only the text;
  - the compact vote arrows touch the text without losing the 44 pt target.

## 2026-10-23: step 7c.5c (voices in the Pro iCloud)

- **The voices go in the Library database (SwiftData with private CloudKit), and not in a separate container:** two stores mirroring the same CloudKit zone can fight over the changes. The new entity is `VoiceEntity` (id, name, date and the excerpt with `externalStorage`, about 1 MB).
- **It syncs only the excerpt and the name:** each device generates the voice files for the languages it has, which also survives a change of model version.
- **Reconciliation happens when the voices load, one operation at a time** (the store is an `actor` with a queue), reading the device before iCloud:
  - a voice that only exists in iCloud is restored, up to the limit of 10;
  - a voice that is not in iCloud goes up, and is never deleted;
  - only a **removal mark** (`VoiceEntity.removed`, written on deletion, with the excerpt cleared) deletes the voice on the other devices.
  - So a save that failed, a swapped iCloud account or the mirror cleared by CloudKit never delete the person's voice (blocker from the code review).
  - The name follows iCloud's. Listening to the remote-change notification (`NSPersistentStoreRemoteChange`) stays in the backlog, as in the Library.
- **The Library database keeps the voices without Pro too** (without a cloud mirror): the removal mark is recorded, and a voice deleted without Pro does not return when Pro turns on.
- **The cloned voice file is generated in a temporary location and only enters if the voice still exists;** folders without `voice.json` are cleaned when listing. Deleting a voice during cloning leaves no leftovers.
- **The listing does not load the excerpts** (`propertiesToFetch`); the excerpt is only read to restore.
- **The text changed from "never leaves your devices" to "stays only with you",** in the guide, in the consent and in the microphone permission: with Pro, the excerpt goes to the person's private iCloud.
- **Registered exception (the user's decision):** the player footer and the mini player stop growing at xxxLarge. They are transport controls, and the tab bar accessory has a fixed height; the text read in the player scrolls and scales without limit.
- **Per-platform keys in the catalog stay as `manual`:** the extraction only reads the iOS build and marked the tvOS and macOS phrases as old, which are still in use.
- **On Apple TV, the menu of the created voice does not offer Rename or Delete,** because the TV is consume-only.

## 2026-10-23: step 7c.6 (comments and translation in Listen)

- **The comments enter the script after the post:** "N comentários." and, for each one, "fulano comentou." or "fulano respondeu." before the text, in tree order. The collapsed and the removed stay out, up to 50 comments; the language of each is detected from its own text.
- **The person chooses:** the "Read Comments" button in the player footer, on by default and remembered. Changing it in the middle of a reading takes effect at once; turning it off inside the comments ends the reading at the end of the post.
- **The translated version was already read:** the script uses the displayed title and text, and the translated comments too.
- **Apple TV:** it continues through AirPlay from the iPhone; the engine on tvOS remains in the backlog.
- **The player controls will be redesigned by the user** (request on 2026-10-23); the comments button went into the current footer and follows the redesign.

## 2026-10-23: 7c.7 postponed and plan of phase 8

- **Step 7c.7 stays for launch (phase 14)** (the user's decision): the Background Assets packs must be generated on a machine with disk (the work Mac does not download models) and sent to App Store Connect, and the ready-made voices depend on authorized recordings. The download through Hugging Face continues.
- **No reporting** (the user's decision): the TabNews API has no report route for someone who does not moderate, and Tably does not create its own channel. Guideline 1.2 asks for reporting; the risk of review demanding it is recorded, and the answer would be to add the channel later.
- **Terms accepted once before participating** (the user's decision): a guide on the first rating, comment, reply or publication.
- **Hide and block live in the Library database:** they are free, stay on the device and sync in Pro like the rest of the Library.

## 2026-10-23: phase 8 (community safety), done all at once

- **Done entirely at once** (the user's request), with verification and review at the end.
- **Hide and block have their own protocol (`SafetyStore`),** implemented by the Library database (`HiddenEntity`, `BlockEntity`) and synced in Pro. The `LibraryState` keeps the keys and names in memory to filter without querying the database; names compared ignoring case.
- **The filters live in the models** (`FeedModel.shownPublications`, `PersonModel`, `HomeModel`, `LibraryModel`, `ContentModel.commentRows`), and the raw count remains for pagination.
- **The hide and block menus live in `PublicationLink`,** the row used by all lists, and in the post's and each comment's menus. The own account and Apple TV do not offer these actions.
- **The block guide and the terms guide live in the window** (`blockGuides()`, `termsGuides()`), because the action is born inside a list row. The terms' pending action only runs when the guide finishes closing, so as not to compete for presentation with the next sheet.
- **The terms are checked in `TablyNavigation.present`** for any `.compose` (comment, reply, edit, publish and drafts) and in the `ContentModel` vote. The interface tests accept the terms through the argument `-tably.terms.accepted`.
- **About lost the template texts** ("Private by design", "No servers…", "No ads, no tracking"): TabNews shows sponsored posts and there is a third-party account and server. True values went in, the unofficial client notice and the credits of TabNews, Kyutai (CC BY 4.0) and FluidAudio.
- **Corrections from the phase 8 code review:**
  - the infinite scroll of the Feed and profile measures the distance in the visible list; if a new page brings nothing visible, it fetches up to 3 more; if the first comes back entirely filtered, it already fetches the next; and the empty state decides by the visible list (before, blocking someone with several posts at the end of the page stalled the scroll);
  - the terms are asked before sign-in, so there are not two sheets competing for the screen;
  - "Para você" on Home filters at once what was hidden or blocked;
  - a late `finish()` no longer discards a new terms request;
  - the comparison with the own account ignores case;
  - blocking across several iPad and Mac windows follows the likes pattern: it takes effect in the other window when the app reopens (stays in the backlog together with the remote-change notification).

## 2026-10-24: phase 9 (guides and first launch), done all at once

- **Done entirely at once** (the user's request), with verification and reviews at the end. The spec is in [onboarding.md](onboarding.md).
- **The splash waits for the real loads:**
  - the database;
  - the saved session (`SessionModel.isRestored`);
  - the Library (`LibraryState.isReady`).

  The network account and the feed do not hold up the opening, because Home already shows each section's loading.
- **Onboarding lives in `FeatureGuides`** (the screen) and in `FeatureCore` (the `OnboardingModel`), without a `FeatureOnboarding` target of its own. It has four steps without a form, and the `MainScreen` and Developer need the model. It opens once per device, after the splash, and "Sign In" leads to the You tab.
- **Tabcoins and tabcash explained by the official code** (`balance.rateContent`): whoever rates spends 2 tabcoins and earns 1 tabcash, and the author gains or loses 1 tabcoin. No text promises tabcoins for publishing; they grow when people rate.
- **The guides' progress stays in `UserDefaults`** (`GuideProgress`, `tably.guides.done`). Tably has no XP, so completing only feeds the hub. Guides that depend on a flag (Listen) or on participating (outside Apple TV) disappear from the hub and do not count.
- **The tour talks about the five tabs** and the template text left ("Three Tabs", Settings as a tab).
- **Full-screen errors with Lottie** (`FailureStateView`): the `offline` animation without a connection and `trouble` in other cases. The empty state continues with the filled example, and so the two states stop being confused in the Feed. The errors inside lists use a single component (`FailureRow`).
- **TipKit with three tips on the post** (like, rate and listen), at most one per day and with state in iCloud on the device. The interface tests hide the tips (`-tably.tips.hidden`) and skip the onboarding (`-tably.onboarding.done`).
- **New animations:**
  - `tabcoins`, `tabcash`, `offline`, `trouble` and `block`; `block` also goes into the block guide and the hidden and blocked lists;
  - `widgets` and `backup` left, because they were unused template leftovers. `backup` comes back through the generator's history if the phase 11 backup needs it.
- **1.0 news with what the app does today.** Listen stays out while the flag does not leave.
- **The tour opening changed from "Tably reads TabNews for you"** to "Tably brings TabNews to your Apple devices", because the old sentence was confused with Listen.
- **Race-free vote test:** `theFirstVoteWaitsForTheTerms` now waits for the balance, and not only for the API call.
- **Corrections from the phase 9 reviews:**
  - the guide sheet respects Reduce Motion (page change only in fade, without animating the capsules) and scrolls at any text size, with the measured height, so the onboarding's main button (which does not close by dragging) never leaves the screen;
  - VoiceOver hears "Step N of M", the page title is a heading and the focus returns to the top on each page;
  - the guides do not use glyphs (▲▼, ···) in the text: "the up or down arrow" and "the More menu";
  - the post-opening tip is donated once per post, without holding up the comments load;
  - the hub uses only font tokens; the rule for the onboarding's main button and the Apple TV text ("Start reading now…", without promising participation) live in the model;
  - the update recommendation also waits for the sign-in sheet opened by the onboarding;
  - the `launch` animation gained the newspaper inside the square, which looked like an empty icon.

## 2026-10-24: phase 10 (layout per platform), done all at once

- **Done at once** (the user's request, "pode seguir"). The spec is in [platforms.md](platforms.md).
- **Two columns only in the tabs that are lists (Feed and Library):** the tab becomes a `NavigationSplitView` from 960 pt.
  - The list takes 320 to 480 pt (ideal 380).
  - The post takes the wide column, with "Choose a Post" when empty.
  - Home, Publish and You keep pushing on the stack, because the Home dashboard would be squeezed.
  - The 400 pt side panel (`.inspector`, sheet on visionOS) left: the post was narrow and the feed wide, the opposite of reading.
- **Reading is tied to the tab** (`reading`, `readingPath`): changing tabs does not close the other tab's post.
  - Opening from the list swaps the post.
  - Opening from inside the column (profile, another post) stacks in it, because the column injects its own `open`.
  - On narrowing below 960 pt, the reading goes to the tab's stack.
  - Changing structure recreates the list screen (the feed reloads), and this is recorded in the backlog.
- **Mac:**
  - default window of 1200 × 800 and minimum of 720 × 560;
  - menus New Post (⌘N), New Window (⇧⌘N), Refresh (⌘R) and the tabs (⌘1…), reading the active window through `focusedSceneValue`;
  - Refresh is a per-tab counter in `TablyNavigation`, which Home and the Feed observe (`refreshCommand`);
  - the shortcuts also apply on iPad with a keyboard.
- **Apple TV:**
  - the post is read in two pages side by side (`ContentPages`): ← and → turn them, select advances and, on the last, opens the comments (Menu goes back to the pages);
  - the page starts with its own header (title, author, date, tabcoins, source), without buttons;
  - the large bar title left the reader;
  - reading progress is the current page over the total.
- **The pagination rule changed during implementation:** shrinking a large block down to 60% left a long paragraph unreadable on the TV, and TabNews posts tend to have huge paragraphs. Now nothing shrinks:
  - the large block starts in the remaining space and continues in slices of whole lines;
  - the line height is measured on the screen, comparing a one-line text with a two-line one;
  - the headings move down together with the next block.
- **Feed on the TV** gained the Refresh button next to the selector, and the panel columns go to 560 pt (`.groupedColumn`) so as not to break words.
- **tvOS interface tests** compile again: `openSection` used `tap()`, which does not exist on tvOS.
- **Corrections from the phase 10 reviews:**
  - on the TV with VoiceOver, the post goes back to continuous reading (the paginated reader exists because of the remote, and a single button hid the text);
  - "Select to read the comments" opens only the comments list, without saving scroll progress, and Menu goes back to the same page (the `PageReader` lives above the two screens);
  - widening the window moves the stacked post of the Feed or Library into the reading column, and narrowing does the reverse;
  - at accessibility sizes, iPad and Mac stay in a single column;
  - the open row gains a bar in the accent color, besides the background, and VoiceOver is notified when the reading column changes;
  - Close sits in its own bar group and responds to Esc;
  - pagination left the view for the `PageReader` (tested), the reader shows a focus mark, the footer is hidden from VoiceOver and the turn respects Reduce Motion;
  - code blocks are sliced by the line height of the monospaced font (`MarkdownStyle.codeFont`);
  - New Window does not appear on Vision Pro.


## 2026-10-24: new tabs, writing from the bar and a live-markdown editor

User request: Publish becomes a bar button on Home and Feed; the tabs become Home, Feed, Library, Settings and Search; You becomes Settings; the new post editor has no preview, the text renders as the person types, and the last section carries Markdown tips and shortcuts. Specs in [dashboard.md](dashboard.md) (tabs) and [participate.md](participate.md) (editor).

- **`AppSection` changes cases:** `.publish` goes away, `.account` becomes `.settings` and `.search` comes in. `tably://account` still opens the tab (now Settings) and `tably://publish` opens Drafts over Home.
- **Settings without highlight and with `gearshape`:** Search uses the system search role (`TabRole.search`), which is the last tab; two special roles would split the bar into groups. The account initial stays on the card at the top of the tab. On the iPhone 17 with iOS 27 Search appeared inside the same capsule, as the last tab, and not apart; the role is still right for when search has a field.
- **Search is an honest placeholder:** the new `search` animation and "Search Is Coming", with no field and no results; the `FeatureSearch` target already exists to receive the real search.
- **Writing is a menu with a primary action (`WriteMenu`, in `FeatureCore`):** a tap opens New Post through the same path of terms and account; a tap and hold shows New Post and Drafts. The writing desk became the route `Route.drafts` ("Drafts"), pushed on the current tab or placed beside it on iPad and Mac, without duplicating when it is already on top (`openDrafts()`). On Apple TV the button does not exist.
- **Editor: the raw text is the source.** Showing formatted markdown and hiding the marks would make the cursor jump and make it impossible to edit a `**` without seeing it; the marks stay visible in secondary and the content gets the reader's styling. What goes to TabNews is the raw `body`, identical to what was typed (only `\r\n` becomes `\n`).
- **The highlighting is its own scanner, not the `MarkdownParser`:** the parser returns a tree without positions in the text, and restyling on every keystroke needs ranges. `MarkdownHighlighter` reuses the reader's block rules and scans spans in bytes, linear even with hostile input.
- **The editor state lives in `FeatureCore` (`MarkdownEditorState`):** `AttributedTextSelection` and the fonts are SwiftUI types, and the feature models do not import SwiftUI.
- **Shortcuts work for post, reply and edit:** it is the same sheet. Italic uses `*` (works in the middle of a word); the link leaves `https://` selected to paste over; with no cursor set, the shortcut goes to the end of the text.
- **New tokens `.editorHeight` (220) and `.editorMaxHeight` (480):** the field grows with the text up to 480 pt and then scrolls inside, so the counter, the limit warning and the shortcuts stay one scroll away in a 20,000-character post (without the cap, the long-post test could not find the warning and the cell drew the whole text).
- **Tour and guides rewritten:** "Read Today" (Home, Feed and, outside TV, the pencil) and "Keep What's Yours" (Library, Settings and Search); the publishing guide talks about the pencil and live markdown, without the preview.

## 2026-10-24: phase 10 integrated with the new tabs

- **The two columns apply to the new tabs:** Feed and Library split from 960 pt; Home, Settings and Search stack.
- **Drafts opened by the pencil** on the Feed go into the reading column when the screen splits, and onto the stack when it does not (`openDrafts` over `reading`).
- **The `openSection` helper in the UI tests** now accepts the title inside any bar, because on iPad the split tab has no bar with the tab's name.

## 2026-10-24: Sources and Search as the highlighted tab

- **Search is the highlighted tab** (user request). It uses the `.prominent` role, which sets it apart on the right of the bar, as the You tab was. The `.search` role alone, created in a `ForEach`, left the tab inside the bar on iOS 27.
- **Sources live in the Feed** (user decisions in [sources.md](sources.md)):
  - TabNews and Sources switch through the tab title menu (`toolbarTitleMenu`): the title shows "TabNews" or "Sources" with the arrow, as in Photos and Files. The choice lives in `TablyNavigation.feedKind` and is remembered. The segmented control of the first version is gone (the user did not like it, and it got small at large Dynamic Type). On Apple TV, which has no such menu, a menu button sits at the top of the tab;
  - "See All" on Home goes straight to Feed › Sources (`showSources()`).
- **The sources state belongs to the window** (`SourceLibrary` in `FeatureCore`, like `LibraryState`), because Feed and Home read the same sources. The screens live in `FeatureSources`.
- **Network and cache:**
  - `NetworkSourceReader` downloads RSS and Atom with `URLSession`. It discovers the feed through the site's `<link rel="alternate">` or through common paths (`/feed`, `/rss`, `/atom.xml`…).
  - The last download of each source is kept in the `CacheStore` (list `source`, up to 60), to read without network.
  - Sources live in the Library (`SourceEntity`) and sync on Pro.
- **The feed HTML becomes markdown** (`HTMLMarkdown`), so the article uses the same reader as the posts. Scripts, styles and iframes are discarded. When the feed only brings a summary, the article shows the summary and "Open Website".
- **Free limit of 3 sources** (user decision: "free up to N"; the number 3 is the example he gave). Pro, still the `pro` flag, has no limit. OPML imports up to the limit and says how many were left out.
- **Suggestions** are 8 public technology feeds (4 in Portuguese, 4 in English), verified on 2026-10-24, without suggesting a partnership.
- **Apple TV** reads sources and articles, but does not add or remove.

## 2026-10-24: Sources revisions

- **A cancelled refresh is not a failure.** Leaving the screen in the middle of the refresh cancelled the downloads, and the app showed "Couldn't load your sources" for 15 minutes. Now the reader returns `CancellationError`, the result is discarded and the next opening tries again. The new source already enters the cache when it is discovered.
- **An article appears once**, even when two feeds of the same site carry the same link. The lists use `key` (source + id) as identity, and the joined list is computed when the sources or feeds change, not on every draw.
- **`http://` feeds are read over `https://`** (no ATS exception). "Open Website" and Share only accept http and https.
- **Parser:** the `<source>` of aggregator entries does not replace the entry's title and id; Atom content `type="xhtml"` is kept; a self-closing `<script/>` does not hide the rest of the article; the HTML text is escaped before becoming markdown.
- **Discovery:** when the page does not declare the feed, the common paths are tried at the same time, and the first in the list that answers wins. OPML imports in batches of 4, respecting the limit, and stops when the sheet closes.
- **The source identity** only lowercases the host; path and query keep their capitals.
- **Accessibility:** "Loading articles" during loading; the suggestion's Add button is large and neutral (contrast), the progress says "Adding <source>" and VoiceOver announces when the source enters; Home's "See All" says which section it belongs to and has a 44 pt target; the + disabled at the limit explains why; on TV the empty state says to add on iPhone, iPad or Mac.
- **Manage disappears while there are no sources**, because the empty state already offers Add Source. The selected row bar is the same as the posts' (`SelectedRow`).

## 2026-10-24: Trending (topic cloud)

- **Search becomes "Trending"** (user decisions in [topics.md](topics.md)): a cloud of the most relevant topics, with size proportional to relevance, over the TabNews posts and the Sources articles, in 24 hours, 7 days (default) or 30 days. Tapping a topic lists its posts and articles. Text search stays in the backlog.
- **Topics are computed on the device**, because TabNews has no tags or search: NaturalLanguage separates nouns, names and acronyms from the titles (and from the article summaries), and relevance adds up the weight of each post (`1 + ln(1 + tabcoins) + 0,5 · ln(1 + comentários)`). A term needs 2 items, and up to 40 are kept.
- **The collection does not go through the Feed page cache** (`FeedQuery.isCached = false`): 30 days reach 20 pages of 100 posts and would evict the cache the person uses without network. Each period keeps its posts in its own entry (`topics`).
- **Cloud with the largest in the center:** in order of relevance the cloud looked like a list in bands. Now the terms alternate before and after the largest, and VoiceOver still reads by relevance. The scale uses relevance raised to 0.75, because the square root left the sizes too similar.
- **`FlowLayout` gained center alignment** and shrinks an item wider than the line.
- **The tab stays "Search", with the magnifying glass** (the user asked for the cloud "in the Search tab"). The screen is called Trending, and text search, when it comes from the backlog, goes into that same tab. The design and accessibility reviews pointed out the difference between the name and the content; it is recorded as provisional.
- **Cloud reviews:**
  - the words of lowest relevance use the primary color, not the secondary, for contrast;
  - each word is at least 44 × 44 pt;
  - at accessibility sizes the cloud stays in order of relevance, because, from the center, the most relevant ones fell off the first screen;
  - the period menu is read as "Period, 7 Days".
  - The color level and the font weight stay in the model.
  - Sources refresh together with the TabNews collection, not before it.
  - A single `NLTagger` serves the whole ranking.
  - Expressions only match whole words.
  - The refresh interval is 15 minutes for 24 hours, 30 minutes for 7 days and 1 hour for 30 days.

## 2026-10-24: phase 11, Tably Pro

- **Plans (user decision):** Monthly R$ 14.90 and Annual R$ 99.90, with 7 days free for those who never subscribed. Annual sits at level 1 of the group, and there is no lifetime plan and no standalone store. Reply alerts are free and come in phase 12.
- **The `pro` flag changed meaning:** it was "Tably Pro Preview", off by default; now it is the gate switch, on by default. When off, everyone is Pro (tests and emergency in review). The UI tests that used the flag now use the simulation (`-tably.developer.store.plan pro`).
- **One rule for "is Pro":** `StoreState` joins the group state (`Product.SubscriptionInfo.status`) and the transactions. The byescaleira-sdd reference applies:
  - grace period is Pro;
  - billing retry is not Pro ("On Hold");
  - a late renewal counts for 1 more day;
  - refund and upgrade are handled.
  `ProRule` uses the same rule outside the window, to decide at launch whether the Library syncs through iCloud.
- **`FeatureStore` was written from the reference, not copied from Cashly.** Cashly's code did not have the group state, the plan switch or `ProRule`.
- **`ProAccess` gate** in the environment:
  - mounted in `MainScreen` and in the Mac Settings window (`StandaloneProAccess`);
  - the models that need to know receive a closure that reads the `StoreModel` and the flag (`ProGate`), so they never keep a stale value.
- **Own paywall** with the `pro` animation, the Free × Pro table (the Listen row only appears with the `voices` flag), the trial timeline, the plans and the footer with Restore, Redeem Code, Terms and Privacy.
- **Automatic offer at most every 7 days**, after onboarding and outside "On Hold". The UI tests turn the offer off with `-tably.paywall.offers NO`.
- **Settings › Tably Pro** shows the seven subscription situations, the plan switch in a sheet (`PlanSwitchScreen`, never a `confirmationDialog`), Manage Subscription, Restore and the For You taste profile (which left the "Tably Pro Preview" section).
- **Saved and offline reading:**
  - each saved item becomes its own folder in Application Support (`Saved/<hash>/post.json` and `images/`), written in a temporary folder and moved at the end, so it is never half done;
  - the `OfflinePublicationRepository` wraps the post repository and returns the saved item when the network drops;
  - `MarkdownImage` uses the downloaded file when it exists.
  The saved item's record (`SavedEntity`) syncs through iCloud on Pro. When the app opens, the saved items that arrived from another device or were waiting for the network are downloaded.
- **When Pro is lost nothing disappears:** saved items stay readable, Sources beyond 3 are still read, and the filters are kept, but stop applying. Exclusive icon, color and reading theme go back to the default without erasing the choice: the icon really goes back, and the color and theme are computed (`effectiveTint`, `effectiveReadingTheme`). So whoever subscribes again finds everything as they left it.
- **Pro icons:** Midnight, Forest, Wine and Gold, generated by `scripts/app-icon.py` with the same illustration and another color. The icon choice only appears where the system allows it (iPhone, iPad and Vision Pro).
- **Reading themes** (Sepia, Paper and Night) apply to the post and to the Sources article. Each one fixes the reading color scheme (light or dark), without changing the rest of the app.
- **Filters:**
  - muted terms (`MutedEntity`, synced on Pro) by whole word, ignoring case and accents;
  - one switch per place: Feed, Home (highlights and suggestions, not the person's Library), Trending and Sources;
  - the Feed says how many posts the filters hid;
  - tapping and holding a Trending topic offers "Mute".
- **Phase 11 reviews:**
  - **Flag:** gained the `proGate` key, so an old remote `pro` record does not unlock Pro.
  - **Store version:** the gate is always on. The flag overrides and the store simulation only exist in Debug, because the flag cache and the preferences can be edited on the Mac or in a backup, and the public database accepts records from any user. The emergency switch only works in development.
  - **Saved images:**
    - only `https` and nothing on the local network (private IP, `.local`, host without a dot);
    - up to 50 per post and up to 10 MB each, only `image/*`;
    - ephemeral session without expensive network or Low Data Mode;
    - if one fails for lack of network, the saved item stays "Waiting for a connection" and tries again.
  - **Saved files:**
    - the names use SHA-256, and the offline reading checks that the post in the file is the one requested;
    - the `Saved` folder stays out of the backup, and the temporary folders of an interrupted write are erased on launch;
    - a saved item removed on another device deletes the files here.
  - **`Tably.storekit`:** leaves the Release build.
  - **Accessibility:**
    - at accessibility sizes, the paywall table stacks each row, and the purchase bar goes inside the scroll;
    - the legal links wrap and are 44 pt;
    - the plan switch scrolls and opens full screen;
    - the Pro colors have a light version for dark mode;
    - the reading themes have their own secondary (contrast);
    - the theme names wrap;
    - a filter needs at least 2 letters.
  - **Icons in the bar:** Save and Like stay outlined, because the bar rule is no `.fill`. The state goes in the label and the value for VoiceOver.
  - **For launch:** fill in `TablyTermsURL` and `TablyPrivacyURL` (required by guideline 3.1.2), mention in the privacy policy the iCloud sync of Saved and Filters and the download of third-party images, and check in Production that the `_icloud` role cannot create `FeatureFlag` or `AppRelease`.

## 2026-10-24: sky blue identity

- **Sky blue is Tably's color** (user decision). Each byescaleira product has its own color from the same retro palette, and Cashly is orange. The rule entered the byescaleira-workspace.
- **Token `tablySky`:** `#2477B8` in light, where white text on buttons is at about 4.8:1, and `#5AB0EA` in dark. The "Sky" swatch in the picker became that color, and it is the default highlight (`RetroColor.default`), the system `AccentColor` and the color of the Classic icon (`scripts/app-icon.py Tably/Tably/TablyIcon.icon 2477B8 5AB0EA`).
- **Pro stays mustard**, and the Pro colors (Gold, Midnight, Forest, Wine) stay the same.

## 2026-10-24: progress bars with Gauge

- **A progress bar is `Gauge` with `.linearCapacity`**, not `ProgressView` (user request). The design system's `ProgressBar` replaced the bars of the empty-state example, of the `SegmentedBar`, of the reading row, of the splash, of the Guides, of the voice download and of the theme preview. On Apple TV, which has no `Gauge`, it uses `ProgressView`. The player bar waits for the controls redesign. The rule entered the byescaleira-workspace.
- **Exception in the audit:** the byescaleira-sdd `circular-progress` rule still treats every `Gauge` as a ring. `ProgressBar.swift` only uses `.linearCapacity`, which is a bar, and so it went into `.apple-sdd.json › allow` until the workspace audit learns the new rule.

## 2026-10-24: phase 11 re-review

- **50 MB cap per saved post.** Each image still goes up to 10 MB, but the sum for one post stops at the cap (`SavedImages.maxTotalBytes`), so a post with 50 large images does not leave the app out of memory (security review). The ones past the cap keep their original address.
- **Images only by domain name.** Literal addresses (IPv6, IPv4 in any form, such as `127.1` or `0x7f.0.0.1`) are refused outright; a TLD is never a number.
- **Orphans also when returning to the app.** `refresh()` deletes the files of a saved item removed on another device, like `load()`.
- **Unmute with a 44 pt touch target.** The frame and the `contentShape` went inside the button label, where they enlarge the tappable area.

## 2026-10-24: archive on Xcode Cloud

- **Resource folders without the name `Resources`.** `TablyMarkdown` and `TablyData` copied a `Resources` folder into the package bundle. On iOS, tvOS and visionOS the bundle is shallow, and a `Resources` folder at the root makes `codesign` refuse the format ("bundle format unrecognized"); on macOS the bundle is deep and it passed. The folders became `Emoji` and `Voices`. Local builds do not sign (`CODE_SIGNING_ALLOWED=NO`), which is why the error only showed up on Xcode Cloud; to check, `codesign --sign -` on the generated bundle.
- **`tablyWindow` becomes a `ViewModifier`.** As a public function with `some View` and two `.task {}`, the macOS Release specialized the type in the app and asked for the opaque descriptor of `View.task(name:priority:file:line:_:)`, which the SwiftUI of the SDK 27 beta does not export; the archive failed at link. With `TablyWindowEnvironment`, the opaque type stays inside the package.
- **Own icon on visionOS.** The visionOS upload failed with ITMS-90970 (missing `CFBundleIcons.CFBundlePrimaryIcon`): the Icon Composer `.icon` does not generate an icon for visionOS. `scripts/tv-icons.swift` now also draws `TablyVisionIcon.solidimagestack`, in three layers of 1024 × 1024: the background, the first three groups together and the awning in front, with the art at 85% because of the circular crop.

## 2026-10-24: creating an account through the TabNews site

- **TabNews put `POST /api/v1/users` behind the Cloudflare managed challenge.** The route answers 403 with the "Just a moment..." page instead of JSON, and the site shows the "verify you are human" box on sign-up. Signing in (`POST /sessions`) and password recovery (`/recovery`) still answer JSON. The app's request would never get through, and creating an account failed.
- **Creating an account became a guide that opens `https://www.tabnews.com.br/cadastro` inside the app.** The Safari sheet (`onOpenURL(prefersInApp: true)`, from SDK 26+) solves the challenge as a browser would; on the Mac it opens the default browser. The guide explains the three steps (sign up on the site, activation link from the e-mail, sign in here with the same e-mail and password), keeps the terms of use notice, with the link on its own 44 pt line (the accessibility review asked for it, because a link inside the sentence only shows up in the rotor and the Mac keyboard does not always reach it), and has Sign In as the second button. It is still possible to create the account without leaving the app, as the notes for the Apple review say.
- **No sign-up on Apple TV:** the TV has no browser; the create-account deep link goes to Settings and the sign-in screen does not offer Create Account.
- **The native path is gone:** `TabNewsRoutes.createUser`, `NewUserBody`, `AccountRepository.signUp`, the `user-created` fixtures and their tests. Activation stays: whoever signs in with an account not yet activated lands on the step of pasting the link, and `EmailLink` recognizes `/cadastro/ativar/`.
- **`GuideStep` gained a `verbatim` init** for the steps with text coming from the model (`String(appLocalized:)`).

## Rounded font until alignment with the workspace (2026-10-29)

- **Context:** the new byescaleira-workspace audit (`display-font`) asks for Bricolage Grotesque in highlights and forbids the rounded SF. All of Tably uses `.fontDesign(.rounded)` since phase 1, and the Trending cloud uses `design: .rounded` in the proportional size.
- **Decision:** temporary exception in `.apple-sdd.json › allow › display-font` for `TablyKit/Sources/`. The user asked to align the project with the new workspace only after the workspace is finished; changing the font on one screen would leave the app with two typefaces.
- **Exit:** at the alignment with the workspace, the app's font changes all at once and this exception goes away.
