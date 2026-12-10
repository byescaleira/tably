# Guides and first launch (history)

Frozen on 2026-10-29; the current truth is in [`spdd/prompt/TBL-010-202610291859-[Codify]-onboarding-and-guides-first-launch.md`](../spdd/prompt/TBL-010-202610291859-[Codify]-onboarding-and-guides-first-launch.md).

Phase 9 of [roadmap.md](roadmap.md): the launch with real loading, the onboarding that explains TabNews, tabcoins and tabcash to newcomers, the Tably guides in the Settings hub, the empty and error states with Lottie and the TipKit tips. It follows `onboarding-and-guides.md` from apple-sdd. Decisions live in [decisions.md](decisions.md); what is left, in [backlog.md](backlog.md).

## Goal

Whoever opens Tably for the first time understands in under a minute what TabNews is, that it can be read without an account and what tabcoins and tabcash are. After that, each part of the app has a short guide in the hub, the empty states invite action and the errors say what happened and how to get out.

## Stages

| Stage | Delivery |
| --- | --- |
| 9.1 | **Launch and onboarding:** the splash waits for the real loads; the onboarding opens after it, once |
| 9.2 | **Tably guides:** the catalog, the pages, the progress and the hub with "x of y" and "Next for you" |
| 9.3 | **Empty and error states:** error with Lottie (offline and failure), empty with an example or an animated section with an invitation |
| 9.4 | **Tips (TipKit):** like, listen and rate, at most one per day |
| 9.5 | **What's new and animations:** the 1.0 note with what the app does today and the new animations |

## 9.1 Launch and onboarding

### Splash

`LaunchProgress` gains one stage per real load:

| Stage | Status | Ends when |
| --- | --- | --- |
| `database` | "Preparing your data" | The database opens (`TablyWindow` ready) |
| `session` | "Checking your account" | The saved session is read (`SessionModel.isRestored`) |
| `library` | "Loading your library" | Liked, read, hidden and blocks load (`LibraryState.isReady`) |

The network account (balance, profile) and the feed do not hold the splash: Home already shows the loading of each section. The rest does not change: 0.6 s after everything, 0.4 s fade, and 8 s at most.

The database opening error swaps the system `ContentUnavailableView` for the `AnimatedEmptyStateView` with the `trouble` animation and the "Try Again" button.

### Onboarding

- **When:** on the first launch, only after the splash goes away (`launch.isDismissed`), once per device (`tably.onboarding.done` in `UserDefaults`). In Debug, Settings › Developer › "Show Welcome" reopens it.
- **Where:** `OnboardingScreen` in `FeatureGuides`, presented by `MainScreen` in a `GuideSheet` with `.interactiveDismissDisabled()`. The state (`OnboardingModel`) lives in `FeatureCore`, because `MainScreen` decides when to open and Settings reopens.
- **No permissions and no mandatory account:** reading asks for nothing.

| Step | Animation | Title | Text | Buttons |
| --- | --- | --- | --- | --- |
| `welcome` | `launch` | "Welcome to Tably" | "Read TabNews, the community for tech and programming, right away. No account needed." | "Get Started" |
| `tabcoins` | `tabcoins` | "Tabcoins" | "Every post and comment has tabcoins, the score the community gives it. Yours grow when people rate what you publish." | "Continue", back |
| `tabcash` | `tabcash` | "Tabcash" | "Rating someone else's post or comment costs you 2 tabcoins and earns you 1 tabcash. The author gains or loses 1 tabcoin." | "Continue", back |
| `ready` | `done` | "You're Ready" | "Sign in to rate, comment and publish, or start reading now. You can sign in anytime from Settings." | "Start Reading"; secondary "Sign In" (outside Apple TV and only without an account), back |

On Apple TV, without an account, the text becomes "Start reading now. Rating, commenting and publishing happen on iPhone, iPad and Mac." "Sign In" closes the onboarding, takes you to the Settings tab and opens sign-in. With an account already saved, the last step says "You're signed in, so you can rate, comment and publish." and only has "Start Reading". The tabcoins and tabcash values come from the official code (`balance.rateContent`, already recorded in phase 7).

## 9.2 Tably guides

### Catalog

The ids are stable: `tour`, `appearance` and `privacy` stay, with the pages rewritten.

| Guide | Category | Title | Subtitle | Animation | Min | Where it appears |
| --- | --- | --- | --- | --- | --- | --- |
| `tour` | Start Here | "Meet Tably" | "The five tabs and what each one does" | `launch` | 2 | All |
| `tabcoins` | Start Here | "Tabcoins and Tabcash" | "How the community scores posts" | `tabcoins` | 2 | All |
| `library` | Reading | "Your Library" | "Liked, read and rated posts, even offline" | `posts` | 1 | All |
| `translate` | Reading | "Read in Your Language" | "Translate posts and comments on device" | `conversation` | 1 | Outside Apple TV, with the `translation` flag |
| `listen` | Reading | "Listen to Posts" | "Hear posts and comments with a voice" | `voices` | 2 | Outside Apple TV, with the `pro` and `voices` flags |
| `participate` | Joining In | "Rate and Comment" | "Join the conversation on TabNews" | `account` | 2 | Outside Apple TV |
| `publish` | Joining In | "Write a Post" | "Drafts on this device, then TabNews" | `editor` | 2 | Outside Apple TV |
| `safety` | Joining In | "Hide and Block" | "Keep out what you don't want to see" | `block` | 1 | All |
| `appearance` | Personalize | "Make It Yours" | "Theme, accent color and language" | `editor` | 1 | All |
| `privacy` | Data and Privacy | "Privacy" | "Where your data lives" | `privacy` | 1 | All |

- `Guide.isAvailable(flags:)` decides what appears; the hub and the "next" only count the available ones.
- **Pages** in `Tutorial+Start`, `Tutorial+Reading`, `Tutorial+Joining` and `Tutorial+Data`, each with a title, text and up to ~3 lines of `GuideSteps`, with Tably's phrases (the tab names, "Hide Post", "Block @username", "Read Comments").

### Progress

- **`GuideProgress`** (`FeatureCore`, `@MainActor @Observable`) keeps the completed ids in `tably.guides.done` and exposes `isDone`, `complete`, `doneCount`, `total`, `fraction`, `remainingMinutes`, `next` and `doneCount(in:)`, always over the available guides.
- **Completing** is tapping "Done" on the last page. "Skip" does not count.
- Tably has no XP: completion only feeds the hub.

### Hub (Settings › Guides)

1. **Progress:** "3 of 10 guides done", the minutes left and a linear bar. Never a percentage.
2. **Next for you:** the animation, the title and the subtitle of the next incomplete guide and the "Start · 2 min" button. With everything complete, the `done` animation, "Every guide done" and "Come back whenever you want a refresher."
3. **One section per category** with "done/total", and each guide's card with a still thumbnail, title, subtitle, duration and an olive check when complete (VoiceOver: "Done").

## 9.3 Empty and error states

- **Full-screen error** (Feed, post, profile, editor, launch): `FailureStateView`, over the `AnimatedEmptyStateView`, with the `offline` animation when the cause is `TablyError.offline` and `trouble` in the other cases, title, the error message and "Try Again". The full-screen empty state keeps the filled-in example.
- **Error inside a list** (Home sections, account, comments, feed and profile footer): `FailureRow`, a single component, with title, message and `RetryButton`, in place of the repeated `VStack`s.
- **Empty sections** (`EmptySectionView`) gain an optional sentence that invites action:

| Place | Today | After |
| --- | --- | --- |
| Comments | "No comments yet" | + "Be the first to share what you think." |
| Drafts › On TabNews | Just a text | Section with the `posts` animation, "Nothing on TabNews yet" and "Posts you publish show up here." |
| Home › Highlights empty | Just the header | Section with the `posts` animation and "No highlights right now" |
| Home without an account | Invitation row | + the "What Are Tabcoins?" button, which opens the `tabcoins` guide |

## 9.4 Tips (TipKit)

- **`TablyTips`** (`FeatureCore`) with the `postOpened` event (donated by `ContentModel` when the post opens), `configure(cloudContainer:)` in the app's `init` (`iCloud.tably` on the device, `nil` in the simulator), `.displayFrequency(.daily)` and "Show All Tips on Next Launch" in Settings › Developer. The UI tests pass `-tably.tips.hidden YES`, which hides them all.
- **Tips** (in `FeatureContent`, outside Apple TV):

| Tip | Where | Rule | Goes away when |
| --- | --- | --- | --- |
| `LikeTip`: "Like to Keep It" / "Liked posts stay in Library, ready to read offline." | Popover on the bar's heart | `postOpened` ≥ 2 | The person likes |
| `RateTip`: "Rate with Tabcoins" / "Rate up or down to tell the community what helps. Each rating costs you 2 tabcoins." + "Learn More" (`tabcoins` guide) | Below the post actions | `postOpened` ≥ 3 and with an account | The person rates |
| `ListenTip`: "Listen to This Post" / "Hear the post and its comments while you do something else." | Popover on the headphones | `postOpened` ≥ 4 | The person taps Listen |

## 9.5 What's new and animations

- **What's new in 1.0** with what exists today: reading TabNews, the account and joining in (tabcoins and tabcash), Home, Library, translating, hiding and blocking, guides and ten languages. Listen comes in when the flag goes away (phase 11).
- **New animations** in `scripts/animations.py`: `tabcoins` (▲ and ▼ with the score going up), `tabcash` (the exchange of 2 tabcoins for 1 tabcash), `offline` (cloud and cut wi-fi), `trouble` (warning with the try-again arrow) and `block` (the raised hand, also on the block sheet, a phase 8 backlog item). `widgets` and `backup`, unused template leftovers, go away.

## Tests

- Swift Testing: `LaunchProgressTests` (stages and statuses), `OnboardingModelTests` (steps, back, finish, saved account), `GuideProgressTests` (available by flag and platform, next, count, minutes), `GuideCatalogTests` (every guide has a page, title and animation) and `FailureTextTests` (offline and failure). TipKit does not run in a unit test: the tips stay in the visual check.
- UI: `OnboardingTests` (opens the first time, goes through the four steps and does not come back on the second launch) and `GuidesTests` (hub with progress, finishing a guide changes "x of y"), with light and dark captures at AX3.

## Outside this phase

- An interactive guide with the person's numbers (the real balance in the tabcoins guide).
- Syncing the guide progress through iCloud.
- Apple TV: the onboarding shows the first three steps and "Start Reading"; the TV design comes in phase 10.
