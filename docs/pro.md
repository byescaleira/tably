# Phase 11: Tably Pro (history)

Frozen on 2026-10-29; the current truth is in [`spdd/prompt/TBL-013-202610291906-[Codify]-pro-subscription-and-paywall.md`](../spdd/prompt/TBL-013-202610291906-[Codify]-pro-subscription-and-paywall.md).

Tably is freemium (brief, 2026-10-20). Everything the TabNews site does stays free in the app: reading, rating, commenting, publishing, editing, the profile, hiding and blocking, translating, Sources up to 3, the Trending cloud, widgets and Shortcuts. Pro keeps what only the app offers. This phase swaps the preview flag (`pro`, "Tably Pro Preview") for a real subscription, following `monetization.md` from byescaleira-sdd and the Cashly code.

## User decisions (2026-10-24)

- **Plans:** Monthly R$ 14.90 and Annual R$ 99.90, both with 7 days free for those who never subscribed, and other countries at Apple's automatic equivalent. Annual sits at level 1 of the group and Monthly at 2, as already in `Tably.storekit`. There is no lifetime plan.
- **Reply alerts are free.** They go to phase 12, with the notifications. Pro keeps the filters.
- **Only the subscription, no standalone store.** The extra themes and icons stay inside Pro.
- **Offline reading on Pro:** saved posts stay downloaded with the comments and the images, in a Saved list in the Library, synced through iCloud. Today's automatic cache (feed and opened posts) stays free.

## Free × Pro

| Free forever | Tably Pro |
| --- | --- |
| Read, rate, comment, publish, edit and delete, profile | **Saved and offline reading:** save posts, downloaded with comments and images, synced through iCloud |
| Hide posts and block people, terms | **Filters:** mute words and topics in the Feed, in Home and in Trending |
| Translate posts and comments | **Unlimited Sources** (free goes up to 3) |
| Sources up to 3, Trending, Library on the device | **Library on iCloud:** liked, read, rated, Sources and filters on all devices |
| Widgets, Shortcuts, Siri, reply notifications (phase 12) | **Exclusive themes and icons** |
| Automatic cache to read what was already opened without network | **Listen** with the voices, while the remote `voices` flag is on |

- **The paywall table shows exactly what the gate blocks.** The summary with Foundation Models (phase 13) only enters the paywall when it exists.
- **When Pro is lost, nothing disappears.** Saved items stay in the list, and the ones already downloaded stay readable; saving new ones asks for Pro. Sources beyond 3 are still read, and adding new ones asks for Pro. The filters stop applying, but are kept. The exclusive icon and theme go back to the default. The iCloud sync stops, and the data stays on the device.

## Stages

### 11.1 Store and gate

- **Domain** (`TablyDomain/Store`): `Entitlement`, `ProSubscription` (with `renewalTolerance`, `grantsPro`, `scheduledPlan`), `ShopItem` with only the two plans (`tably.pro.monthly`, `tably.pro.yearly`) and `planLevel`, `StoreState` and `ProRule`.
- **`FeatureStore`** ported from Cashly:
  - `StoreClient` with `StoreKitClient` (only verified transactions, visionOS with `purchase(confirmIn:)`);
  - `StoreModel` with `start()`, `refresh()` scheduled for the end of access and on returning to the foreground, and a single purchase path (`buy(_:)`, `subscribe()`, `switchPlan()`, `restoreQuietly()`);
  - a reminder 2 days before the trial ends;
  - simulation in the developer menu (Real, Free, Trial, Pro, Renewal Off, Downgrade Scheduled, Grace Period, Billing Retry), Debug only.
- **Gate** (`FeatureCore/Store`): `ProAccess` in the environment (`\.pro`, with `isPro`, `isOnHold`, `perform`, `present`), `ProOnly`, `ProShowcaseSection` and `ProPitch`. It is mounted in the window with the `StoreModel` and the remote `pro` flag.
- **The `pro` flag changes meaning:** it stops being "Tably Pro Preview" (off by default) and becomes the gate switch (on by default). When off, everyone is Pro, which serves for tests and as an emergency in review. The seven places that read the flag today now read `ProAccess`: Sources, Listen, Guides, Home "For you", Settings and the summary.
- **Library sync through iCloud** follows the gate. `LibraryDatabase` already opens with the container when it is Pro; the decision now comes from `ProRule` at launch.

### 11.2 Paywall and Settings › Tably Pro

- **`PaywallScreen`**, without `SubscriptionStoreView`:
  - hero with the `pro` animation (new, generated in `scripts/animations.py`), "Tably Pro" and a sentence on what Pro adds;
  - Free × Pro table with the rows above;
  - trial timeline, only for those who are eligible;
  - plan cards, with Annual first and preselected, and the "Best value" badge with the saving against 12 monthly payments;
  - "Start 7-day free trial" or "Subscribe" button;
  - footer with Restore, Redeem Code, Terms and Privacy.
- **Settings › Tably Pro** shows the seven situations from the reference (subscribed, renewal off, scheduled downgrade, trial, grace, retry, expired), plan switch in a `PlanSwitchScreen` and Manage Subscription. The "Tably Pro Preview" section goes away.
- **Where the paywall appears:**
  - automatic offer at most every 7 days, after onboarding, without Pro and outside "On Hold";
  - one `ProShowcaseSection` per screen:
    - Library: Saved and iCloud;
    - Sources: at the limit of 3;
    - Settings › Filters;
    - Appearance: themes and icons;
  - the Pro buttons (Save, Listen, Add the 4th source) call `pro.perform` and tell VoiceOver "Requires Tably Pro".
- **Tests:** `FakeStoreClient` in the package tests (`FeatureStoreTests`) and the hosted `TablyStoreTests` (`scripts/store-test.sh`) with purchase, trial, plan switch and restore over `Tably.storekit`.

### 11.3 Saved and offline reading

- **Save** (`bookmark`) on the post and in the row menu, through `pro.perform`. It lives in `SavedEntity` in the `LibraryDatabase`, with key `username/slug`, and syncs through iCloud on Pro.
- **Download:** the full post, the comment tree and the markdown images go to a folder of their own in Application Support (`Saved/<chave>/`), which is not a cache and is not erased by the system. There is a progress indicator and a retry when the network comes back. On another device, the synced saved item downloads by itself.
- **Library › Saved** is the first list in the Library menu, with the state "Downloaded", "Downloading…", "Waiting for a connection" or "Couldn't download" on each row. Removing deletes the files. Without Pro, the list shows the invitation (`ProShowcaseSection(.library)`).
- **Reading:** without network, the saved post opens from disk, with the comments and the images. With network, it opens from the network like any post. The file is downloaded again when the copy failed or was left without images for lack of network, on returning to the app.
- **Size:** the Saved footer says how much the downloads take up, and the Library menu has "Remove All Saved", which deletes the saved items and the files (confirmed in a guide).

### 11.4 Themes and icons

- **Icons:** a "Pro" collection of alternative icons (generated in `scripts/app-icon.py`, in the style of the current icon) in the Settings › Appearance picker, with the "Pro" chip. Without Pro, tapping opens the paywall. When Pro is lost, the icon goes back to the default.
- **Themes:** exclusive highlight colors and reading themes in the Appearance picker (`ThemeSection`), with the "Pro" chip. The reader theme changes the background and the text of the post: Sepia, Paper and Night. When Pro is lost, it goes back to the default.

### 11.5 Filters

- **Mute words and topics:** a list of terms, typed or coming from Trending (tap and hold a topic › "Mute"), which hides from the Feed, Home, Trending and Sources the posts and articles whose title contains them. The comparison ignores case and accents and uses whole words.
- **Settings › Filters** has the list, add and remove, and one switch per place (Feed, Home, Trending, Sources).
- **The filters live in `LibraryState`**, together with hide and block (which stay free), and sync through iCloud on Pro.
- **Transparency:** the Feed footer says "N posts hidden by your filters" and leads to the list.

## Outside this phase

- **Reply alerts:** free, in phase 12.
- **Summaries with Foundation Models:** phase 13.
- **App Store Connect:** products, prices, short texts and review captures stay with the user, at launch (phase 14).

## Tests

- `ProSubscriptionTests` and `StoreModelTests` with the `FakeStoreClient`: purchase, pending, cancelled, trial → active → expired, grace, retry, renewal off, plan switch, refund, restore, offer every 7 days and simulation.
- `TablyStoreTests` (hosted): catalog, subscribe with trial, upgrade and downgrade, restore.
- Saved: save and remove, download with comments and images, open offline, losing Pro keeps the downloaded ones, synced one downloads.
- Filters: whole word, accents, each place, count of hidden items.
- Themes and icons: the gate, the return to the default when Pro is lost.
- UI tests: the paywall from the 4th source, save and read offline, a filter hiding a post, and the theme switch, in light and dark AX3.
