# Backlog

What is missing, by priority. Finished items leave this file; the reasons for decisions are kept in the [ADRs](adr/README.md) (history in [decisions.md](decisions.md)).

## Before distribution

- **[P1] App Store Connect, what is missing.** The app has existed since 2026-10-24 (Apple ID 6826722117, SKU `tably`, iOS, macOS, tvOS and visionOS).
  - **Done on 2026-10-24:**
    - name and subtitle in the 10 languages;
    - categories News and Social Networking;
    - free in 174 countries, without mainland China, where a news app needs a license;
    - version 1.0 texts in the 10 languages, copyright, contact and review notes;
    - subscription group "Tably Pro" (22511723) with `tably.pro.yearly` (level 1, R$ 99.90) and `tably.pro.monthly` (level 2, R$ 14.90), both with 7 free days and name and description in the 10 languages.
  - **Done on 2026-10-25 (at the user's request):**
    - content rights: the app accesses third-party content and may use it. The authors hold the rights (TabNews terms), and Tably shows the public content through the official API, with author and link;
    - age rating 13+ (16+ in Brazil, 15+ in Korea): user content and social feed yes, rare profanity, the rest no;
    - privacy published as "Data Not Collected", with the URL and the Apple TV text in the 10 languages;
    - iPhone (6) and iPad 13" (4) screenshots and the review screenshot of the two subscriptions, from `docs/app-store/media/`.
  - **Missing:**
    1. the password of the review test account (iOS, macOS, visionOS), which the user types;
    2. Mac, Apple TV and Vision Pro screenshots; without them, those platforms stay in preparation and 1.0 ships on iPhone and iPad;
    3. the optional accessibility labels, after checking VoiceOver and large text on the device;
    4. choose the Xcode Cloud build and "Add for Review" with the subscriptions, with the user's "yes" at that moment.
- **Store names.** "Tably" alone was taken. As in Cashly, the name is `Tably` + a benefit per language, in `docs/app-store/metadata.json`; the name on the icon stays "Tably". No "TabNews" in the name, to avoid using a third party's brand.
  - "Tably : Actualités Tech" (fr) and "Tably: Tech-News lesen" (de) came back as "already used" and became "Tably : Lecteur d'actus tech" and "Tably: Tech-Nachrichten".
  - When a language is added, App Store Connect fills in the English name, which already belongs to this app, and reports "already used" on the next save. Add one language at a time and reload the page after each one.

- **[P2] Post next to the feed on iPad.** On iPad the post opens in the side panel (about 390 pt) and the feed gets the rest of the screen, the opposite of what reading needs; in phase 10 the post should get the wide column (or the feed becomes a sidebar).
- **[P2] Post on Mac, Vision Pro and Apple TV.** In step 5.2 the post was seen on iPhone (portrait, landscape, light, dark and large Dynamic Type) and on iPad; on Mac, on Vision Pro (where the route opens as a sheet, with Close and Share) and on Apple TV (source without an arrow, as secondary) it only compiles, as does the always-visible bar title on those platforms. The comments (5.3) and the profile (5.4) were also seen only on iPhone; a TabNews link inside a post opening in the app was covered by a unit test (`TabNewsLinkTests`), but not tapped in the simulator, because no post at hand had that link; on Apple TV the header of each comment is a button and gets focus, but the body does not, so scrolling through long comments still needs checking. Phase 10.
- **[P2] Feed on Mac, Vision Pro and Apple TV.** In step 5.1 the feed was seen on iPhone (portrait and landscape) and on iPad; on Mac and Vision Pro it only compiles. On Mac and Apple TV there is no pull to refresh, so an already loaded list is only renewed when returning to the app after 10 minutes; a "Refresh" (button or ⌘R) is missing on those platforms. Phase 10.
- **[P2] Reader in side-by-side pages on Apple TV.** The user chose on 2026-10-21: on TV the post becomes two pages like an open book, with the remote turning the page (left/right), to use the width without breaking the reading order. It needs to measure and paginate the blocks (a block larger than the page, such as long code or an image, needs its own rule). Phase 10; until then, a single column of 1100 pt.
- **[P2] Apple TV Settings.** The Settings list breaks words ("Ap-pear-ance") in the 320 pt columns with the TV fonts; it goes into phase 10 (layout per platform). In the reader, the text blocks receive remote focus with no visible highlight (only the page scrolls) and the large navigation title stays on top of the text when scrolling; the `<details>` card, scrolling to the end and opening with the center button were verified on 2026-10-21 (`MarkdownRemoteTests`).

- **[P1] About texts.** "Private by design" and "No servers of its own and no account to create" came from the template and are false for a TabNews client (there is an account and a third-party server). Rewrite together with phase 8, with the unofficial client notice.
- **[P2] Entitlements on tvOS.** Check on the first signed build for Apple TV whether `CloudDocuments` (iCloud Drive) and `aps-environment` are accepted; if not, split the entitlements file by SDK.

- **[P1] Export data comes back with the saved posts (phase 11).** It was removed in step 5.5 together with `Item`, by the user's decision, because there was no personal data on the device. The Pro saved posts bring back the **Export Data** request in Settings and on the forced update screen (`force-update.md`), and the SwiftData database synced through iCloud comes back with them.
- **[P2] Contrast of dark accent colors in dark mode.** Colors such as plum (`85506F`) come close to 2.2:1 over the dark rows in row buttons, footer links and prominent buttons (design review of 6.2). A light variant of each color in dark mode would fix all screens.
- **[P2] Change the password through the editor without flashing the session guide.** Recovering the password ends the session (TabNews ends all of them) and Tably signs back in by itself; in the meantime `SessionModel` marks the session as expired and the guide may try to open over the recovery sheet. Mark this exit as requested before calling `resetPassword` (code review of phase 6).
- **[P2] Cancelable profile preview.** `ProfileEditorModel.renderPreview` uses `Task.detached`, which keeps running on every keystroke even when the result is no longer useful; replace it with a stored task canceled on each edit.
- **[P1] Translation on a real device.** The simulator does not translate and the Mac here does not run macOS 27; check on the iPhone the first translation (language download request), refusing the download (it should go back to the original; if the framework returns an error other than cancellation, today "Não foi possível traduzir" appears), a long post with code, and the quality on technical posts.
- **[P2] Keep bold and links in the translation.** Test `TranslationSession.translate(_: AttributedString)` with `skipsTranslation` on the code to translate the whole sentence without losing the highlights (decision of step 6.6).
- **[P2] Very long paragraph in the editor at AX3.** With a single paragraph of 20,000 characters (the sample `tably://developer/compose-long`) and Dynamic Type AX3, the field is blank in the simulator, even when scrolling and with the CPU idle; at the default size it appears at once, and at AX3 ordinary text appears and is formatted normally. It happened with the old `TextField` and continues with the `TextEditor` of 2026-10-24 (which already has a maximum height). Check on the device and with normal paragraphs; if it repeats, it comes from TextKit with a giant paragraph.
- **[P2] Owner of sent drafts by id.** The list of drafts on TabNews filters by the username in the reference; changing the name in the profile editor hides the drafts sent before. Store the account id in `SentDraft` (code review of phase 7).
- **[P2] Editor without a loaded account.** If the account does not load when the sheet opens, the local draft key is left without an owner (`/post`), the same for any account in that situation; show the account error or try again before fixing the key (code review of phase 7).
- **[P2] Own text for editing without the original.** The sheet uses the generic missing-record message ("Refresh the list"), which does not fit editing (design review of 7.4).
- **[P1] Pro on the device.** Check on the iPhone with the `pro` flag: Library sync between two devices (publish the CloudKit schema to Production before leaving the flag, including the `VoiceEntity` of the created voices (7c.5c) and the `HiddenEntity` and `BlockEntity` of phase 8), summaries with Apple Intelligence on, on long posts and in Portuguese, and "For You" after a few days of use.
- **[P2] Library on iCloud, before leaving the flag.** Store the balance day as local calendar text (`yyyy-MM-dd`), so different time zones do not become different days; listen to `NSPersistentStoreRemoteChange` to reload the likes and notify the screens when a change arrives from another device (code review of phase 7b).
- **[P2] Shared pager.** `FeedModel` and `PersonModel` repeat phases, `loadMore`, `loadMoreIfNeeded` and the request counter; a `PublicationPager` `@MainActor @Observable` that receives the page function would remove the repetition (code review of phase 5).
- **[P2] Dates formatted once.** `PublicationSummary.age` creates a `RelativeDateTimeFormatter` per call and the comment rows redo the dates on every draw; store the text on load or use a cached formatter.
- **[P2] UI tests without the real TabNews.** `ContentTests` depends on posts that exist today; a `-tably.developer.fixtures` argument with recorded responses would make the suite stable without a network (Xcode Cloud).
- **[P1] Public site with the template text.** `site/index.html` still talks about items and iCloud; redo it with the feed, the post and the profile before launch.
- **[P2] `CloudDocuments` in the entitlements.** Unused since 5.5; check and remove together with the iCloud setup of phase 11.
- **[P2] Shortcuts and App Intents (phase 12).** The template's "New Item" shortcut left in 5.5; `AppShortcuts.xcstrings` is empty, waiting for Tably's intents.
- **[P2] Alternate Tably Pro icons.** Today the newsstand varies only by color (`scripts/app-icon.py <saída> <clara> <escura>`); varying the shelf content needs a new parameter in the generator. In the themes and icons phase, the collections still need to be chosen, the `case` entries added to `AppIcon` (today only `standard`) and the switch wired through `AppIconSwitching`; `ASSETCATALOG_COMPILER_INCLUDE_ALL_APPICON_ASSETS = YES` is already in the project.
- **[P1] About links.** Fill in `TablyAppStoreID`, `TablySupportEmail`, `TablyHelpURL`, `TablyPrivacyURL`, `TablyTermsURL` and `TablyWebsiteURL` in `Info.plist`.
- **[P2] Container and App Group.** Create `iCloud.tably` and check `group.com.byescaleira` in the Apple portal before the first signed build.

- **[P1] The 5 ready-made Listen voices.** Record 10 to 20 clean seconds from each person who authorized it, keep the authorizations and create the `Voice` records in the public CloudKit in 7c.4.
- **[P1] Pocket TTS Portuguese.** Confirm in the technical test (7c.3) that the Portuguese model sounds Brazilian; if it sounds European, evaluate fine-tuning Pocket TTS with Brazilian speech or plan B with Piper.
- **[P2] Translated voice style.** The catalog brings the style in English ("Calm") and the screen shows it as it came. A map of known styles to text catalog keys, or names per language in the CloudKit `Voice` record, would solve it.
- **[P2] Voices in the Mac Settings window.** The Voices row only appears in the You tab, where there is route navigation; the Mac Settings window (⌘,) does not show it.

- **[P2] Post header capsules at AX.** In dark mode with AX3, the "1 comment" capsule breaks the number and the word onto loose lines, with the large icon on the left; it is worth stacking icon and text or limiting the text size in the capsules (seen when checking the comments on 2026-10-23).
- **[P1] Lean download of the 24-layer model.** FluidAudio downloads the whole folder (1.9 GB), with the 27 sample voices (658 MB) and the fp16 weights that we do not use. Downloading only the files of the int8 path would bring the download close to 700 MB.
- **[P1] Memory on older iPhones.** 961 MB was measured on an iPhone 17 Pro. Measure on a device with 6 GB of RAM and, if it does not fit, use the 12-layer model on those devices.
- **[P2] Kyutai credit in About.** The Pocket TTS weights are CC-BY-4.0 and require attribution.
- **[P1] Listen on Apple TV.** FluidAudio 0.17.7 does not compile for tvOS: its speech recognition uses tvOS 18 APIs declaring tvOS 17. It was left out of the TV (`condition: .when(platforms:)` and `SilentSpeechEngine`) until a fixed version, or until 7c.6 takes the iPhone audio to the TV through AirPlay.
- **[P2] Blocking at the end of the list.** Blocking the author of the last rows of the Feed or the profile does not trigger the next page, because the remaining rows have already passed the trigger; load more when the visible list shrinks within the prefetch distance (code review of phase 8).
- **[P2] More than 3 filtered pages in a row.** After the skipped-page limit, the list may stay blank with more pages available; show the load-more footer in that case (code review of phase 8).
- **[P2] Hide and block across windows.** On iPad and Mac with several windows, a block applies in the others when the app is reopened, like the likes; listening to the database change would solve both.
- **[P2] Tips on the device.** TipKit does not run in unit tests and the UI tests hide the tips; check on the iPhone, with "Show All Tips on Next Launch", the heart and headphones popover and the tip to rate below the post actions (phase 9).
- **[P2] Guide progress on iCloud.** Today it stays in each device's `UserDefaults`; it could go to `NSUbiquitousKeyValueStore` together with the Settings (phase 9).
- **[P2] Guides in the Mac Settings window.** The window (⌘,) has no session or `showGuide`, so it hides the Guides row, as already happens with Voices (phase 9).
- **[P2] Code diagrams on TV.** In the paginated reader, code blocks wrap lines (phase 5 decision for the TV) and break ASCII drawings; reducing the block font until it fits the page width would solve it (phase 10).
- **[P2] List recreated when the column count changes.** Rotating the 11" iPad or resizing the window between one and two columns recreates the Feed or Library screen and reloads the list; moving the list model out of the structure would keep the position (phase 10).
- **[P1] Mac and Vision Pro on screen.** Phase 10 only compiled the Mac (menus, shortcuts, window) and visionOS (two columns); check on an open Mac and on a Vision Pro or visionOS runtime (phase 10).
- **[P2] TV paginated reader without VoiceOver.** For Voice Control and Switch Control, expose the "Next page" and "Previous page" actions on the reader button (accessibility review of phase 10).
- **[P2] Comments footer on TV.** The text talks about tapping and holding; on TV, replace it with a remote control text (accessibility review of phase 10).
- **[P2] Secondary text contrast on the selected row.** Check 4.5:1 of the domain and the counters over the background of the open row, in light, in dark and with Increase Contrast (accessibility review of phase 10).

- **[P1] Real search.** The Search tab is a placeholder; the TabNews API has no search route, so the source still needs to be decided (local search in the cache and the Library, or an index of our own) before adding the `.searchable` field.
- **[P2] Editor with composition keyboards (Japanese, Chinese, Korean) and text not yet committed.** The editor restyles the text on every change; check on the device that composition (marked text) is not interrupted. In the simulator only the English keyboard was used, and once a typed word appeared without style (not yet delivered to the model) and was lost when a shortcut rewrote the text; it did not repeat in the following attempts. If it repeats, apply the shortcut through the editor's own text instead of the model's text.
- **[P2] Markdown shortcuts next to the keyboard.** Today they sit in the last section of the sheet; a bar above the keyboard (`ToolbarItemGroup(placement: .keyboard)`) would keep the shortcuts at hand in long texts.
- **[P2] Highlighting of tables, notes and HTML in the editor.** `MarkdownHighlighter` covers headings, emphasis, code, links, lists and quotes; tables, footnotes, `<details>` and formulas appear as plain text while writing.
- **[P1] CloudKit schema with `SourceEntity`.** Publish to Production together with the other Library entities before Pro leaves the flag (Sources).
- **[P2] Sources at the free limit lead to Pro.** When the phase 11 store exists, the limit footer becomes a button to the paywall (Sources).
- **[P2] Like and listen to articles from sources.** The article reader does not yet like, keep progress or read aloud; connect it to the Library and to Listen (Sources).
- **[P2] Background refresh of sources.** Today the sources refresh when opening the Feed or Home (every 15 minutes); phase 12 may fetch in the background and notify of new articles (Sources).


## Divergences from the `[Codify]` canvases (2026-10-29)

Found in the migration to SPDD ([TBL-001](../spdd/README.md)); each item is in "Known divergences" of the cited canvas. Those about the rounded font, template copies and minimal system leave in phase B; those about Settings, Developer, `LiteMode` and the segmented `Picker`, in phase C.

- **[P1] Tably Bridge on the Web without a product (TBL-017).** `bridge/`, the admin "Bridge" screen, the vector and `docs/web.md` support a Tably on the Web that does not exist; decide to build it (with an ADR and a privacy label) or remove it.
- **[P1] Widgets and App Intents (TBL-016).** They do not exist: the `TablyWidgetKit` product has no consumer, nothing fills `TablyServices.pendingURL` and the `TablyWidgets` catalog of `.byescaleira-sdd.json` does not exist (phase 12).
- **[P2] `FeatureSettings` depends on `FeatureStore` (TBL-013).** It breaks rule 3 of the constitution; move what is needed to `FeatureCore`.
- **[P2] Pro: texts and Apple TV (TBL-013).** "Included" lists "Listen to posts" with the `voices` flag off; "Manage Subscription", "Turn On Renewal" and "Update Payment Method" have no action on Apple TV; `SubscriptionTests.monthlyUpgradesToAnnualRightAway` only asserts inside an `if let`.
- **[P2] Sources on Home (TBL-011).** "From Your Sources" does not apply the muted terms of the Sources place.
- **[P2] Trending (TBL-012).** `TrendingModel.examples` with Portuguese words outside the catalog.
- **[P2] Logic in views.** `GuidesHubScreen` without a model (TBL-010); `PublicationLink.canModerate` and `canLike` (TBL-004, TBL-009); `TopicWord` (TBL-012); `VoteButtons` (TBL-006); `PlayerLine` (TBL-008); `DeepLinks.handle` and the splash and offer delays (TBL-016).
- **[P2] Wide models.** `ContentModel` (12 files), `SessionModel` (session, account, balance, pairing, publishing), `LibraryState` (history, security, filters, navigation), `ListenPlayer` with `NowPlaying` (TBL-004, TBL-005, TBL-007, TBL-008).
- **[P2] Listen (TBL-008).** Consent for the user's own voice only holds for the session (decide whether it is recorded); only `pt-BR` and `en` have a voice.
- **[P2] API (TBL-002).** 12 routes without a caller in `TabNewsRoutes`; `SessionStore.currentToken` changes state inside a getter; server messages in Portuguese without translation.
- **[P2] Missing tests.** `KeychainCredentialStore`, `URLSessionTransport`, `TablyDatabase.open` (TBL-002); the 0.6 s autosave and the 18,000 limit (TBL-006); `SourcesModel`, `ManageSourcesModel`, `ArticleModel` (TBL-011); `TopicModel` (TBL-012); `ProAccess` and `ProGate` (TBL-013); the whole Developer (TBL-014); remote sources in CloudKit (TBL-015); `DeepLinks` and `DeepLinkTests` on tvOS (TBL-016); `OPTIONS`, 405 and the 16 KiB limit of the bridge (TBL-017).
- **[P2] Saved (TBL-007).** The saved posts' `post.json` does not ask for explicit file protection (the images do); the balance chart uses Swift Charts directly, without `ByescaleiraCharts`.
- **[P3] `clientIP` (TBL-015, TBL-017).** The bridge uses the first `X-Forwarded-For` and the admin the last; check behind Caddy.
- **[P3] Markdown (TBL-003).** Dead `.html` case in `MarkdownBlockView`; Mermaid and TeX appear as code.
- **[P2] Sky blue contrast (TBL-018).** `#2477B8` gives 4.77:1 over white and 4.27:1 over the light grouped gray; where the accent becomes text over the grouped background (the highlighted word in Trending), check on the device and, if needed, darken the light one in the kit.
- **[P2] iOS 26 paths without a runtime (TBL-018).** Run the suite and record a voice on a 26 simulator when the runtime exists; on 26.0 the mini player may leave the capsule empty in the tab bar.
- **[P2] Settings in the playbook order (TBL-014).** Notifications and iCloud/Data and Backup are missing, and Content and Voices stay outside the groups of `settings-structure.md` (the user's decision); review when notifications arrive.
- **[P3] Scrolling when the shape changes (TBL-021).** Folding, unfolding or rotating while folded keeps the section's model, but the root scroll goes back to the top, because the container changes; keep the position per section.
- **[P3] Settings page when unfolding (TBL-021).** The page open on the other side closes when the screen is unfolded (limitation accepted in the canvas).
- **[P2] Kit pills (TBL-019).** The selected pill of `ChoicePills` is distinguished only by color; add a second signal in the kit (symbol or weight). Check on Apple TV the pill height in the empty Library (`maxHeight: .rowHeight * 2`).
- **[P3] Developer headers (TBL-019).** The kit sections use `sectionTitle()` (Bricolage, black) and the Tably ones (Store) the system gray header; align them when Developer gets its next change.
- **[P2] Search header and art on App Store Connect (TBL-020).** The iPhone 6.9", 6.3" and iPad 13" screenshots were replaced through the API on 2026-10-30; the header and search art have no API route and go through Claude in Chrome, if App Store Connect asks.
