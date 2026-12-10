# Architecture

Tably follows the standard architecture of Rafael's apps (skill `byescaleira-sdd`, `references/architecture.md`): a thin Xcode project that opens the database and hands the window to the `TablyKit` package, with one target per feature. Features do not import each other; they navigate by asking `Route` for a `AppShell`. `@MainActor @Observable` models reach the screens through the `Environment`.

## Repository

```text
tably/
├── Tably.xcworkspace          projeto + pacote; scheme compartilhado TablyKitTests
├── Tably/
│   ├── Tably.xcodeproj        target Tably (pasta sincronizada); scheme Production
│   └── Tably/                 TablyApp.swift, Info.plist, entitlements, Assets, TablyIcon.icon, Localizable.xcstrings
├── TablyKit/                  Package.swift, Sources/<Target>, Tests/<Target>Tests
├── scripts/                     verify, build, lint, format, test, strings, icons, animations, simulator, kit-access
├── ci_scripts/                  Xcode Cloud
├── spdd/                        análises, canvases e revisões (SPDD)
└── docs/                        este arquivo, design-system, constituição, ADRs, backlog, roadmap
```

## Targets

| Target | Responsibility | Depends on |
| --- | --- | --- |
| `TablyDomain` | Entities (`Publication`, `PublicationReference`, `CommentNode`, `Person`, `Account`, `Capability`, `TabcoinTotals`), values (`Page`, `FeedQuery`, `VoteDirection`), drafts (`ComposeTarget`, `LocalDraft`, `SentDraft`, the `DraftStore` protocol and `MemoryDraftStore`; `PublicationDraft`, `ProfileChanges`), repository protocols (`PublicationRepository`, `PersonRepository`, `AccountRepository`), `TablyError`, `RemoteFlag`; re-exports `ByescaleiraFoundation` (`AppLanguage`, `LanguageSetting`, `String(appLocalized:)`, `YearMonth`) | byescaleira-kit |
| `TablyAPI` | TabNews API client with no UI: `TabNewsClient`, `Endpoint`, `TabNewsTransport`/`URLSessionTransport`, `TabNewsError`/`TabNewsProblem`, `PageInfo`, `SessionCookie` (spec in `api.md`) | nothing |
| `TablyMarkdown` | Markdown reader with no UI: `MarkdownParser.parse(_:)` returns a `MarkdownDocument` (blocks, spans, lists, tables, footnotes) in the markdown TabNews shows (spec in `markdown.md`); for the editor, `MarkdownHighlighter.spans(in:)` (the spans of the source text, in UTF-8 positions) and `MarkdownShortcut` (the shortcuts that insert the syntax) | nothing |
| `TablyData` | `TablyDatabase` (drafts in `FileDraftStore`, in Application Support; access to TabNews: `TabNewsGateway`, `SessionStore` with the token in the Keychain, and the offline cache `CacheStore` in its own local SwiftData database), repositories (`CachedPublicationRepository` over `TabNewsPublicationRepository`, `TabNewsPersonRepository`, `TabNewsAccountRepository`), `CloudKitFlagSource` and `CloudKitAppReleaseSource` in the public `iCloud.tably` database, and the Biblioteca `LibraryDatabase` (SwiftData database `TablyLibrary`: read, liked, rated and daily balance), which syncs through private iCloud only with the `pro` flag and only on the device, and Listen: `PocketSpeechEngine` (Pocket TTS through FluidAudio, one model per language in `Application Support/Voices`, outside the backup) and `BundledVoiceStore` (the default voice inside the app) | Domain, TablyAPI |
| `TablyDesignSystem` | Re-exports `ByescaleiraDesign`, `ByescaleiraAccessibility` and `ByescaleiraPlatform` from the byescaleira-kit and keeps only Tably's tokens and pieces ([design-system.md](design-system.md)) | byescaleira-kit |
| `TablyResource` | Icon preview and embedded Lottie animations (`TablyResourceAnimation`) | nothing |
| `FeatureCore` | `SessionModel` (which records the day's balance when loading the account), `LibraryState` (the shared Biblioteca state: liked, progress, requested scope), `VoiceLibrary` (voices, each language's model, downloads and the voice chosen per language), navigation (`Route`, `AppSection` with five tabs and Busca in `.search`, `TablyNavigation`, `\.open`, `\.close`, the write button `WriteMenu`), `FeatureFlag`/`FeatureFlags`, the publication row (`PublicationRow`, `PublicationLink`), `EmptySectionView`, `RetryButton`, `PublicationSummary`, `TabNewsLink`, markdown reader (`MarkdownView`) and the style of the source markdown in the editor (`MarkdownSource`), editor (`EditorStatus`, `editorLifecycle`, `MarkdownEditorState`), `TablyAnimationView` | Domain, DesignSystem, Resource, `ByescaleiraUI` and `ByescaleiraAnimation` (re-exports `ByescaleiraUI`: guides, empty state, editor, `errorAlert`, retro colors) |
| `FeatureHome` | The Início dashboard (`HomeModel`/`HomeScreen`: balance and change, keep reading, highlights, bar evolution, ratings, liked and, in Pro, "Para você") | Domain, DesignSystem, FeatureCore, Swift Charts |
| `FeatureFeed` | The Feed tab (Relevantes and Recentes) and the public profile (`FeedModel`, `PersonModel`) | Domain, DesignSystem, TablyMarkdown, FeatureCore |
| `FeatureLibrary` | The Biblioteca tab (`LibraryModel`/`LibraryScreen`: liked, read and rated) | Domain, DesignSystem, FeatureCore |
| `FeatureListen` | Listening to posts: the voices screen (`VoicesModel`/`VoicesScreen`: download the language's model, on-device generated preview, choose, remove the download); the player arrives in 7c.4b | Domain, DesignSystem, FeatureCore |
| `FeatureContent` | The post, with header, markdown body and the comment tree (`ContentModel`), rating (`ContentModel+Votes`, `VoteControl`), reply, edit and delete what is yours (`+Replies`, `+Ownership`) and translate (`+Translation`) | Domain, DesignSystem, TablyMarkdown, FeatureCore |
| `FeatureCompose` | The write sheet (`ComposeModel`/`ComposeScreen`: reply, new post, edit, markdown that formats while the person types, Markdown shortcuts, local draft per account and draft on TabNews), the list of drafts on TabNews (`DraftsModel`/`DraftsScreen`) and the Rascunhos screen (`PublishModel`/`PublishScreen`, route `drafts`) | Domain, DesignSystem, TablyMarkdown, FeatureCore |
| `FeatureAccount` | The TabNews account at the top of the Ajustes tab: invitation, sign in, sign out, the guide to create an account on the TabNews site, activate by pasting the e-mail link, recover the password, edit the profile and request deletion (`AccountModel`, `SignInModel`, `SignUpModel`, `ActivationModel`, `RecoveryModel`, `ProfileEditorModel`); the own profile is the `PersonScreen`, composed by `AppShell` | Domain, DesignSystem, TablyMarkdown, FeatureCore |
| `FeatureGuides` | `GuideScreen` and tutorial pages | Domain, DesignSystem, FeatureCore |
| `FeatureSearch` | The Busca tab (`SearchScreen`), for now the "Search Is Coming" empty state | Domain, DesignSystem, FeatureCore |
| `FeatureSettings` | Ajustes: Aparência (theme, accent color), Idioma, Guias, Sobre, Desenvolvedor (flags) | Domain, DesignSystem, Resource, FeatureCore |
| `AppShell` | `TablyWindow`, `MainScreen`, `SectionStack`, `SectionScreen`, `RouteScreen`, `InspectorScreen`, `SplashScreen`/`LaunchProgress`, `DeepLinks`, `TablyServices` | all features |

The template's `Item` example was removed in phase 5 (2026-10-21): Início is the TabNews feed and there is no user data kept on the device beyond the offline cache and the session.

## Platforms

iOS, iPadOS, macOS, tvOS and visionOS 27 with the same code (`SUPPORTED_PLATFORMS` with `appletvos appletvsimulator`, `TARGETED_DEVICE_FAMILY = "1,2,3,7"`). tvOS does not come from the template; its deviations are only where the API does not exist on Apple TV:

| Where | On tvOS |
| --- | --- |
| `ShapeStyle+Grouped`, `FixedToolbarSpacer`, `DismissKeyboardOnScroll`, `WhatsNewScreen` | Same branch as visionOS: system background, no fixed spacer, no keyboard on scroll, title without subtitle |
| `RowActions` | No swipe; the same actions are already in the context menu every row has (press and hold) |
| `GuideSheet` | No `presentationDetents` and with the system sheet background, as on visionOS |
| `routeInspector`, `InspectorScreen` | Sheet in place of the inspector, as on visionOS |
| `MonthPicker` | Only the year buttons, without the drag gesture |
| `UpdateRequiredScreen`, Sobre | No sharing; "Rate Tably" only with the store link |
| `AppPlatform` | Case `tvos`, with its own version policy in CloudKit and in the admin |
| Icon | `TablyTVIcon.brandassets` (layered icon and Top Shelf) and `TablyVisionIcon.solidimagestack` (back, middle and front) generated from `TablyIcon.icon` by `scripts/tv-icons.swift`, called at the end of `scripts/icons.sh`; `ASSETCATALOG_COMPILER_APPICON_NAME[sdk=appletv*] = TablyTVIcon` and `[sdk=xros*]`/`[sdk=xrsimulator*] = TablyVisionIcon` |

## Links

| Link | Opens |
| --- | --- |
| `tably://home` | Início |
| `tably://feed` | Feed |
| `tably://publish` | Rascunhos over Início (on Apple TV, Início) |
| `tably://search` | Busca |
| `tably://library` | Biblioteca |
| `tably://account` | Ajustes tab |
| `tably://account/sign-in` | Sign-in sheet |
| `tably://account/sign-up` | Guide to create an account on the TabNews site (on the TV, Ajustes) |
| `tably://account/recovery` | Password recovery sheet |
| `tably://<usuário>` | Public profile |
| `tably://<usuário>/<slug>` | Post or comment |
| `tably://settings` | Ajustes tab |

## Recipe: new feature

Follow `references/architecture.md › Receita: adicionar uma feature` of the `byescaleira-sdd` skill: domain, data, target `Feature<Nome>` with model and screens, `Package.swift`, `Route`/`AppSection`, flag if not ready, tests and `TestableReference` in the `TablyKitTests` scheme, texts in the 10 languages, `docs/decisions.md`.

## byescaleira-kit

`TablyKit` depends on the `byescaleira` package (private repository `byescaleira/byescaleira-kit`) by version (`from: "0.6.0"`, since 2026-10-29) ([ADR 0011](adr/0011-byescaleira-kit.md)). The scripts load `scripts/kit-access.sh`, which passes the `byescaleira` account `gh` only in the command's environment (the machine's `~/.netrc` belongs to another account) and uses `-scmProvider system` in `xcodebuild`. Xcode Cloud needs access to the kit's repository in App Store Connect. Updating the kit means changing the revision or version in `TablyKit/Package.swift`, resolving (`xcodebuild -resolvePackageDependencies`) and running `scripts/verify.sh --full`.
