# Layout per platform (history)

Frozen on 2026-10-29; the current truth is in [`spdd/prompt/TBL-016-202610291904-[Codify]-platforms-and-shell-navigation-widgets-intents.md`](../spdd/prompt/TBL-016-202610291904-[Codify]-platforms-and-shell-navigation-widgets-intents.md).

Phase 10 of [roadmap.md](roadmap.md). Each platform gets its own design:
- iPad, Mac and Vision Pro read in two columns;
- the Mac gets menus and shortcuts;
- Apple TV reads the post in two pages turned by the remote.

It follows `adaptive-layout.md` from apple-sdd. Decisions live in [decisions.md](decisions.md); open items, in [backlog.md](backlog.md).

## Goal

On a large screen, reading is the main task. The post gets the wide column, and the list sits beside it to pick the next one. On TV, the text is read from far away, like an open book, without scrolling.

## Stages

| Stage | Delivery |
| --- | --- |
| 10.1 | **Two columns on iPad, Mac and Vision Pro:** Feed and Library with the list on the left and the post in the wide column; the 400 pt side panel goes away |
| 10.2 | **Mac:** window size, menus and shortcuts (refresh, new post, tabs) |
| 10.3 | **Apple TV:** reader in two pages turned by the remote, refresh the feed and Settings without breaking words |
| 10.4 | **Vision Pro and final check:** build, adjustments that show up and captures of iPad, Mac and TV |

## 10.1 Two columns

- **When:** with a window of 960 pt or more (`TablyNavigation.fit(width:)`, which already exists), on iPad, Mac and Vision Pro. Below that, and on the iPhone, routes push onto the stack as today.
- **Where:** only on the tabs that are post lists, Feed and Library (`AppSection.readsBeside`).
  - Home is a panel in columns (`AdaptiveList`) and would be squeezed into a narrow column, so it, Publish and You push the route onto the stack on the wide screen too. The page sits in the central 560 pt column.
- **How:** the tab becomes a `NavigationSplitView`.
  - **List column:** the tab's screen, with a width of 320 to 440 pt (ideal 380).
  - **Reading column:** its own `NavigationStack` with the chosen route. Without a route, it shows "Choose a post" with the `posts` animation.
  - **Opening from the list** swaps the post in the reading column. **Opening from inside the reading** (the author's profile, a link to another post) pushes onto the column itself, which has a back button. "Close" (xmark) clears the column.
- **The side panel (`.inspector` and the visionOS sheet) goes away.** The state is now called `reading` and `readingPath`, and stays tied to the tab: switching tabs does not close the other tab's reading.
- **A window that shrinks below 960 pt with a post open:** the reading goes to the tab's stack (the post and what was stacked on it), so the place is not lost.
- **The selected row** is marked in the list (`isSelected` in `PublicationLink`, selection background), and VoiceOver says "Selected".

## 10.2 Mac

- **Window:** minimum size of 720 × 560 and default of 1200 × 800 (`defaultSize`, `windowResizability(.contentMinSize)`).
- **Menus** (`TablyCommands`, reading the active window through `FocusedValue`):

| Menu | Item | Shortcut |
| --- | --- | --- |
| File | New Post | ⌘N |
| View | Refresh | ⌘R |
| View | Home, Feed, Publish, Library, You | ⌘1 to ⌘5 |

- **Refresh** reloads the active tab (Feed, Home, Library), through the same path as pull to refresh.
- **New Post** goes through the terms and the account, like the Publish button.

## 10.3 Apple TV

- **Reader in two pages** (`PagedReader`, tvOS only):
  - the screen shows two pages side by side, like an open book;
  - ← and → on the remote turn the pages (`onMoveCommand`), and the indicator below says "Pages 3–4 of 12";
  - the first page starts with the post header (title, author, date and tabcoins); then come the markdown blocks, each whole on one page.
- **Pagination** (`ReaderPagination`, testable, in `FeatureCore`):
  - each block is measured at the page width and goes on the current page if it fits;
  - if it does not fit, it opens a new page;
  - a heading never stays alone at the foot of the page: it moves down together with the next block;
  - a block larger than a whole page (a long paragraph, code) starts in the space that is left, if at least 3 lines fit, and continues on the following pages, cut in whole lines (the line height is measured on screen). Nothing shrinks: small text is not read from far away, and the markdown images are inline.
- **Comments:** on the last page, select opens the comments list (scrolling with focus), and Menu goes back to the same page.
- **VoiceOver:** with it on, the TV shows the post in continuous reading, because the paged reader depends on the remote.
- **Reading progress:** the current page divided by the total, saved as today in the Library. On reopening, it goes back to the page.
- **The bar's large title leaves the TV reader,** because it sat on top of the text when scrolling.
- **Feed:** gains the "Refresh" button beside the order selector.
- **Settings and panels:** the minimum column of `AdaptiveList` goes to 560 pt on TV, so words do not break ("Ap-pear-ance").

## 10.4 Vision Pro and check

- Vision Pro inherits the two columns from 10.1. There is no visionOS simulator on this machine (no disk for the runtime), so the verification is the build without warnings. The visual check waits for a device or a runtime.
- **Captures:**
  - iPad 13" landscape and portrait, iPad 11" portrait;
  - Mac in a wide window and a narrow one;
  - Apple TV in the feed, in the reader and in the comments;
  - iPhone without change.

## Tests

- **Swift Testing:**
  - `NavigationTests`: opening from the list swaps the reading; opening from inside stacks; Close clears; shrinking the window moves the reading to the stack; tabs that do not read beside push.
  - `ReaderPaginationTests`: blocks that fit, page break, block larger than the page, minimum scale, single-block page and progress.
  - `TablyCommands` with no logic of its own: the commands call `TablyNavigation` methods that are already tested.
- **UI:**
  - `FeedLayoutTests` on iPad: the list and the post side by side, and another post swaps the column.
  - `ReaderRemoteTests` on TV: → turns the page, the indicator changes, and the last page leads to the comments.

## Outside this phase

- The player on the Mac (toolbar) and the ornament on Vision Pro: they depend on the controls redesign the user is going to do.
- Listen on TV (blocked by FluidAudio, in the backlog).
- Several windows on iPad and Mac syncing likes, hidden and blocks (backlog).
