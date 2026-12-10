# Dashboard and five tabs (phase 7b) (history)

Frozen on 2026-10-29; the current truth is in [`spdd/prompt/TBL-007-202610291901-[Codify]-home-and-library-dashboard.md`](../spdd/prompt/TBL-007-202610291901-[Codify]-home-and-library-dashboard.md).

Phase 7b of the [roadmap.md](roadmap.md): Home becomes a personal dashboard, the feed gets its own tab, and the tabs become **Home · Feed · Publish · Library · You**, with You highlighted and Settings inside it. On 2026-10-24, at the user's request, the tabs became **Home · Feed · Library · Settings · Search**: Publish left the bar for a button in the Home and Feed bars, You was renamed Settings and Search took the role of the system search (section "Tabs"). The app now remembers what the person read, liked and rated, all on the device. The Pro extras (taste profile, iCloud and summaries) come in the last step, behind a flag. It uses the feed from [feed.md](feed.md), the account from [account.md](account.md) and participation from [participate.md](participate.md). The decisions are in [decisions.md](decisions.md); what is left to do, in [backlog.md](backlog.md).

## Principles

- **The history belongs to the person and stays on the device.** Read, liked, rated and the balance of each day stay in a local database. Nothing goes to a server of ours. Sync between devices goes through the person's private iCloud, and only in Pro.
- **Liking is free and is not rating.** Liking keeps the post in the Library and does not count for TabNews. Rating remains the site's action, with tabcoins.
- **The dashboard shows only what exists.** Each Home card appears when it has data. Without an account or history, the dashboard starts with the highlights of the day, never with an empty card.
- **The app only knows what it saw.** The TabNews API does not list reads, ratings or the balance history. The app records what happens in it, since installation, and says so where the person might expect more.
- **Apple TV only reads.** On TV there are Home, Feed, Library, Settings and Search. There is no write button, and liking stays in the post menu, because it is a local mark, not participation.

## Tabs

| Tab | `AppSection` | Icon | What it shows |
| --- | --- | --- | --- |
| Home | `.home` | `house` | The dashboard (below), with the write button in the bar |
| Feed | `.feed` | `newspaper` | Today's feed: plain list with the new row (author and time on top, title, source, ▲ tabcoins and comments), Relevant/Recent in a bar menu and the write button beside it |
| Library | `.library` | `books.vertical` | Liked, Read and Rated |
| Settings | `.settings` | `gearshape` | What You used to be: account card (with the name's initial), Settings and Account |
| Search | `.search` | `magnifyingglass` | For now, an empty state with the `search` animation saying that search is coming, with no field and no fake result. It uses `TabRole.search`; on the iPhone 17 with iOS 27 it appears as the last tab of the same capsule |

- **Write:** the `square.and.pencil` button (`WriteMenu`, in `FeatureCore`) sits in the Home and Feed bar. Tapping opens New post the usual way (terms, then account, `navigation.present(.compose(.newPost), isSignedIn:)`); tap and hold opens the menu with New post and **Drafts**, which pushes the writing desk (`Route.drafts`, the former `PublishScreen`) onto the current tab, or beside it on iPad and Mac. VoiceOver has the "Drafts" action on the same button.
- **Settings without highlight** (decision of 2026-10-24): Search has the system search role, and a second special role would split the bar into groups; Settings stays like the other tabs, with `gearshape`, and the account initial stays in the card at the top.
- **iPad and Mac:** adaptable sidebar (`.sidebarAdaptable`), in the same order. On Mac, the Settings window (⌘,) still exists, besides the tab.
- **Apple TV:** the same five tabs, without the write button.
- **Deep links:** `tably://home`, `tably://feed`, `tably://library`, `tably://settings` (and `tably://account`, which remains valid) and `tably://search`. `tably://publish` opens Drafts over Home (on Apple TV, Home).

## Mechanics and rules

### Library database (step 7b.2)

The database is its own local SwiftData store, `TablyLibrary`, separate from the cache (`TablyCache`), because clearing the cache must not erase the history. From the start, the design is CloudKit compatible: every attribute is optional or has a default value, there is no `@Attribute(.unique)` and relationships are optional. That way, step 7b.5 only turns sync on.

| Model | Fields | Rule |
| --- | --- | --- |
| `ReadEntity` | `key` (`usuario/slug`), `payload` (the `Publication` as JSON), `openedAt`, `progress` (0 to 1) | One per post: opening again updates `openedAt`. Keeps up to 500 records and prunes the oldest |
| `LikeEntity` | `key`, `payload`, `likedAt` | One per post: liking again does not duplicate, unliking deletes |
| `VoteEntity` | `key`, `owner` (account id), `direction`, `payload`, `votedAt` | One row per rating accepted by TabNews. A refused rating does not enter |
| `BalanceEntity` (7b.4) | `owner`, `day` (start of the day), `tabcoins`, `tabcash` | One per account per day: the latest reading of the day replaces the previous one. Keeps the 90 most recent records (90 days on which the app opened) |

- **Read:** the post counts as opened when the load succeeds (`ContentModel.start`); comments opened alone do not count. `progress` is the fraction of the body that has passed the bottom of the screen (what appears on opening already counts), saved at most every 2 s and on leaving, and never goes backward. From 0.9 the post counts as read to the end.
- **Continue reading:** posts opened in the last 7 days with `progress` between 0.1 and 0.9, from the most recent to the oldest. When opened again, the post scrolls to the point where the bottom of the screen was.
- **Balance:** `SessionModel` saves the day's balance every time the account loads: when opening the app, when Home returns after 10 min (which reloads the account together with the feed) and after an accepted rating.
- **Per account:** `VoteEntry` and `BalanceEntry` carry the account id (`person.id`), because each account has its own. `ReadEntry` and `LikeEntry` belong to the device.
- **Delete:** the Library has **Clear History** in Read, with a confirmation guide, and **Remove** on each row (swipe, context menu and VoiceOver), without a guide, because taking a post out of the list is local and is redone by opening or liking again. Signing out erases nothing.

### Liking (step 7b.2)

- **Where:**
  - **on the post:** heart button in the bar (`heart`), in its own group before Share;
  - **in the feed and the Library:** in the row's context menu, and in the Library also by swiping.
- **Response:** the heart uses `symbolEffect(.bounce)` (the system respects Reduce Motion) and a light haptic; in the bar the symbol is always `heart` (bar without `.fill`), and when liked it takes the `.negative` color. In the context menu, unliking uses `heart.slash`.
- **Without an account:** it works, because it is local.
- **On TV:** only in the post menu.
- **Accessibility:** the labels are "Like" and "Unlike"; when liked, the value is "In Your Library" ("Liked" is already the name of the scope, and in Portuguese they would be different words).

### Library (step 7b.2)

- **Liked · Read · Rated** in a bar menu, like the Feed order (on tvOS, a segmented control at the top), kept in `UserDefaults` (`tably.library.scope`); Clear History is in the same menu, under Read. The list is plain, like the Feed.
- Each row is the feed's `PublicationRow`, with the date of the action in place of the post date ("Liked 2 days ago"). In Read, a thin bar shows `progress`; in Rated, ▲ or ▼.
- **Rated** only appears with an account and says in the footer: "Only ratings made in Tably appear here."
- **Offline:** everything opens from the cache. A post that left the cache opens over the network, and without a network it shows the unavailable post state that already exists.
- **Empty states:** one per scope, with an example, as the recipe asks. Liked, for example: "Posts you like stay here", with an example row and the heart.

### Publish (step 7b.3), today Drafts

Since 2026-10-24 this screen is no longer a tab: it is the route `Route.drafts`, called "Drafts", opened by the write button menu (Home and Feed), by `tably://publish` and by the "See Drafts" of the saved draft guide (which does not push a second copy if one is already on top, `TablyNavigation.openDrafts()`). The content is the same:

- **Hero:** a "Write for TabNews" card with the **New post** button (primary), which opens the editor (`Route.compose(.newPost)`) after asking for the account. It leaves the Feed bar and the Activity section of You (which ceases to exist) and now lives here.
- **On the device:** the account's local drafts (new posts, replies and edits), from the most recent to the oldest. Each row shows the title or the start of the text, the type ("Post", "Reply to @someone", "Edit") and "Saved 5 min ago". Tapping reopens the editor on the same target; swiping discards, with a guide.
  - To list them, `LocalDraft` now stores the key and the target (`key`, `target: ComposeTarget?`), and `DraftStore` gets `localDrafts()`. Only drafts with the current account's key appear (or, without an account, those written without an account); those saved before 7b.3 have no key or owner and stay out until they are opened through the post itself and saved again.
- **On TabNews:** the list that was `DraftsScreen` becomes the "On TabNews" section of this screen, with the same deletion by guide. The saved draft guide leads to this screen ("See Drafts"); the `tabNewsDrafts` route remains for the developer link.
- **Without an account:** the card says publishing needs an account (the button opens Sign In and continues to the editor), and the drafts written without an account stay visible.
- **Tips:** the card footer reminds that TabNews uses Markdown and the title limit (255).

### You (step 7b.1), today Settings

- **Name and icon:** since 2026-10-24 the tab is called Settings and uses `gearshape`, without highlight. The account card keeps the name's initial in the symbol `<letra>.circle.fill` (ASCII letters and digits), because TabNews has no profile photo; without an account, `person.crop.circle`.
- **Content, from top to bottom:**
  1. **Account card:** photo, name, tabcoins and tabcash. Tapping opens the own profile (`PersonScreen` with `isOwnProfile`, already with the balance footer right below the hero, by the user's decision). Without an account, the invitation to sign in or create an account.
  2. ~~Activity~~: it existed in 7b.1 (New post and Drafts on TabNews) and left in 7b.3, when both went to the Publish tab. The posts and comments are in the profile, which the card opens.
  3. **Settings:** the same sections as today (General, Help and, in Debug, Developer), through `SettingsSections`.
  4. **Account** (with an account): Edit Profile, Sign Out and Delete Account, as in the current menu, which ceases to exist.
- **Mac:** the Settings window shows only the Settings, as today.

### Home dashboard (steps 7b.1 and 7b.4)

The dashboard is a tab with several independent sections, so it uses `AdaptiveList` (two columns on iPad and Mac). The sections, in order:

| Section | Appears when | Content | Step |
| --- | --- | --- | --- |
| Balance hero | With an account | Tabcoins in `.amountHero`, tabcash below, chip "+12 this week" (green; red when it falls) with the change against the record from 7 days ago, or against the first day when there is not yet a week (only with 2 or more records) | 7b.1 (value) and 7b.4 (change) |
| Continue reading | There are posts in progress | Up to 3 posts, with the progress bar | 7b.2 |
| Highlights of the day | Whenever the feed loads | The first 3 of Relevant published in the last 24 h; with none, the first 3 of Relevant. "See All" opens the Feed tab | 7b.1 |
| Balance evolution | With an account and 3 or more days recorded in the last 14 | Bars of tabcoins per day over the last 14 days (Swift Charts `BarMark`; no ring; at accessibility sizes, one date per week on the axis), with the footer "Tably records your balance each day you open the app." | 7b.4 |
| Your ratings | With an account and at least 1 recorded rating | The last 3, with "Rated up/down …" in place of the time, and "See All" to Library › Rated | 7b.4 |
| Liked | At least 1 liked | The last 3, with "See All" to Library › Liked | 7b.4 |
| For You (Pro) | `pro` flag on and at least 5 taste signals | Up to 5 posts from the current feed ordered by the taste profile, with a reason chip | 7b.5 |

- **Without an account and without history:** only the Highlights of the day and a card inviting to sign in ("Sign in to see your tabcoins here").
- **Refresh:** pulling to refresh reloads the highlights and the account. Returning to the tab after 10 min does too.
- **Loading:** the cards use `.loading(true)` with the same drawing as the content.

### Pro behind the flag (step 7b.5)

There is no store until phase 11, so all of this stays behind the local and remote flag `pro` (`FeatureFlag.pro`, "Tably Pro Preview", off by default; turned on in Settings › Developer). When the store arrives, the flag will apply together with the subscription.

- **Taste profile (`TasteProfile`, in the domain):** points per author and per title term.
  - The weights of each signal are: like +3, read to the end +2, open +1, rate ▲ +2 and ▼ −2. The term gets half the weight.
  - The points lose half their value every 30 days.
  - The terms are the nouns of the title, extracted with `NLTagger` (`.lexicalClass`), in lowercase and with 3 letters or more; on screen they appear with a capital initial.
  - It only suggests with 5 signals or more. "For You" reorders the posts that Home already brought (the Relevant highlights), with no new call, removing those already liked and read, and shows up to 5. The row says the reason in place of the time: "An author you like" or "About Swift".
  - The profile is calculated on the spot from the Library, so it stays on the device. **Reset Taste Profile** (Settings › Tably Pro Preview, with a guide) saves the reset date, and earlier signals stop counting; the Library does not change.
- **iCloud:** with the flag on **when the app opens**, `TablyLibrary` uses `cloudKitDatabase: .private("iCloud.tably")`; if the container does not open, it stays local. On the simulator it is always local, because the test build does not have the iCloud capability and CloudKit crashes the app (the same reason as the remote flags). Read, liked, rated and the balance sync across the person's devices.
- **Summaries:** the **Summarize** button sits on the post, below Translate, with the same `TextActionLabel`.
  - It uses Foundation Models on the device (`LanguageModelSession` with `@Generable`), asking for up to 3 short points in the app's language, without the code blocks and with at most 6,000 characters.
  - It only appears with the flag on and `SystemLanguageModel.default.availability` at `.available`; in the other cases, nothing appears.
  - The summary becomes a card with the points and the notice "Made on this device by Apple Intelligence. It can make mistakes."; a failure shows Try Again. It does not leave the device and lives only while the post is open.
  - It does not exist on TV.
- **Debug:** the sample dashboard (`tably://developer/home-sample`) turns on "For You" with a sample feed, and `-tably.developer.sampleSummary YES` swaps the model for a sample summary, to check the drawing in the simulator.

## Construction

1. **Domain** (`TablyDomain`):
   - `LibraryStore` (protocol) with read, like, rate and balance, plus `MemoryLibraryStore` for tests;
   - `ReadingProgress` (the rules of 0.1 to 0.9 and of 7 days);
   - `BalanceTrend` (the 7-day change and the 14-day bars);
   - `TasteProfile` (weights and half-life).

   Tests: `ReadingProgressTests`, `BalanceTrendTests` and `TasteProfileTests`.
2. **Data** (`TablyData`): the `LibraryDatabase` with SwiftData (`TablyLibrary`) and the four models. Tests with an in-memory database: pruning, one record per post and per day, and per account.
3. **Navigation** (`FeatureCore`):
   - `AppSection` with five cases and `role` (`.search` on Search; until 2026-10-24, `.prominent` on You);
   - `LibraryScope` and `LibraryState.requestedScope` so "See All" opens the Library in the right scope;
   - `navigation.selectedSection` to switch tabs.

   Tests: `AppSectionTests`, `DeepLinkTests`.
4. **Features:**
   - `FeatureHome` (new): `HomeModel`/`HomeScreen`, with the dashboard;
   - `FeatureLibrary` (new): `LibraryModel`/`LibraryScreen`;
   - `FeatureCompose`: `PublishModel`/`PublishScreen`, the writing desk;
   - `FeatureAccount`: You;
   - `FeatureContent`: like, progress and summary;
   - `FeatureFeed`: like in the row menu.

   The texts stay in the `+Text.swift` files; each model's tests use fake sources.
5. **Integrations:** `FeatureFlag.pro` and the balance capture in `SessionModel`. Swift Charts and Foundation Models are imported only in the targets that use them.
6. **Texts:** English keys in the catalog, with the 9 translations. The fixed terms are "Library" (Biblioteca), "Like" (Curtir), "Publish" (Publicar) and "You" (Você); since 2026-10-24 the tab is "Settings" (Ajustes), and "You" remained only as the name of the account card when there is no username yet.
7. **UI tests** (iPhone, light and dark+AX3):
   - the five tabs and You highlighted;
   - liking and finding it in the Library;
   - continue reading;
   - the writing desk;
   - the dashboard with and without an account.

   To have history and balance without a real account, there is the developer link `tably://developer/home-sample` (dashboard with an account, an 11-day balance, sample ratings and liked posts). The Library is tested through the real flow (open, like, read).

## Steps

| Step | Delivery |
| --- | --- |
| 7b.1 | New tabs (Home, Feed and You highlighted; the Settings tab leaves), You with account, activity and Settings, the balance footer below the hero and Home with the balance hero and the Highlights of the day |
| 7b.2 | The `TablyLibrary` database, read and progress, continue reading, like and the Library tab |
| 7b.3 | The Publish tab: New post, device drafts with target and drafts on TabNews |
| 7b.4 | The full dashboard: balance of each day, change, bar evolution, your ratings and liked |
| 7b.5 | Pro behind the `pro` flag: taste profile and "For You", sync through iCloud and summaries with Foundation Models |

## What stays with you

- **CloudKit Console (before 7b.5 leaves the flag):** check the `iCloud.tably` container (created by Xcode on 2026-10-22) and publish to Production the schema that SwiftData creates in Development.
- **Device:** check the summaries on the iPhone with Apple Intelligence on; the simulator and the Mac here do not run the model.
