# Reading TabNews (`FeatureFeed`, `FeatureContent`) (history)

Frozen on 2026-10-29; the current truth is in [`spdd/prompt/TBL-004-202610291903-[Codify]-feed-and-reading-posts-comments-translation.md`](../spdd/prompt/TBL-004-202610291903-[Codify]-feed-and-reading-posts-comments-translation.md).

Phase 5 of the [roadmap.md](roadmap.md): the feed with Relevant and Recent, post reading with the [markdown.md](markdown.md) reader, the comment tree and the public profile. Everything uses only the repositories from [data.md](data.md) and nothing depends on an account; rating, commenting and publishing are left for phases 6 and 7. The decisions are in [decisions.md](decisions.md) and the pending items in [backlog.md](backlog.md).

## Principles

- **The app shows the same as the site.** The lists, the order and the numbers come from the TabNews API with no filtering or reordering of our own: Relevant is the site's order (`strategy=relevant`), Recent is `strategy=new`. This way, whoever switches between the app and the site is not surprised.
- **Read first, without an account.** Opening the app shows the feed right away, without asking for login; the profile, the post and the comments are public.
- **Works without internet.** With the network down, the feed and the posts already seen come from the cache (`CachedPublicationRepository`), and the screen says it is a copy and from when (`Page.Source.cache(Date)`), instead of showing an error.
- **A feed row says whether it is worth opening.** Title, author, how long ago, TabCoins and comments, and the source domain when the post has a link; no body preview, which the API feed does not even bring.
- **Comments in a tree that is readable on iPhone.** The indent stops at a limit and the conversation stays readable at any depth; a whole branch collapses with one tap.
- **Same code on the five platforms.** iPhone on a stack; iPad and Mac open the post beside the feed when it fits (a rule that already exists in `TablyNavigation`); Apple TV and Vision Pro work with focus and gaze. Each platform's own design is for phase 10.

## Where it lives

| Target | What lives in it |
| --- | --- |
| `FeatureFeed` (new) | `FeedModel` and `FeedScreen` (the feed tab, which replaces Home), `PublicationRow` (the row reused in the profile) and `PersonModel`/`PersonScreen` (public profile) |
| `FeatureContent` (new) | `ContentModel` and `ContentScreen` (the post), `ContentComments` and `CommentRow` (the tree) and the conversion of dates, counts and domain into text |
| `FeatureCore/Navigation` | `Route.publication(PublicationReference)` and `Route.person(username:)`, and the deep links `tably://<usuário>/<slug>` and `tably://<usuário>` |
| `AppShell` | The feed tab in place of Home and the new routes in `RouteScreen` |
| Left in 5.5 | `FeatureHome`, `Item`, `ItemRepository`, `SwiftDataItemRepository`, the item editor and the items' `ShowcaseData` |

`FeatureFeed` and `FeatureContent` depend on `TablyDomain`, `TablyDesignSystem`, `TablyMarkdown` and `FeatureCore`; they do not import each other (the feed opens the post through `Route`).

## Mechanics and rules

### Feed

| Rule | Value |
| --- | --- |
| Orders | "Relevant" (`relevant`, default) and "Recent" (`new`), in a control at the top; the choice is kept between launches |
| Scope | Only publications (`posts`), like the site's home page |
| Page | 30 items (`FeedQuery.defaultPageSize`); the next one loads when 5 rows are left to the end; `Page.nextPage == nil` ends it |
| Relevant ends | The Relevant pool is finite (posts with TabCoins from the last 7 days); at the end the footer "You have seen everything" appears with a button to Recent |
| Refresh | Pull to refresh reloads page 1 and replaces the list; returning to the app after 10 minutes also reloads |
| Repeats | An id that is already in the list does not enter again (the Relevant order changes between one page and another) |
| Row | Title in up to 3 lines; the source domain (`github.com`) with the link symbol when there is a `sourceURL`; below, "5 tabcoins · 12 comments · author · 3 h ago", in the site's order; sponsored content (`kind == .ad`) with the "Sponsored" chip above the title (`PublicationSummary`, in `FeatureCore`) |
| No network | List from the cache with the chip "Offline · updated 3 h ago"; with no cache, the empty state "No connection" with "Try again" |
| Error | Empty state with the reason from `TablyError` and "Try again"; an error loading the next page becomes a footer with "Try again", without erasing what is already on screen |
| First load | Example rows with `.redacted(reason: .placeholder)`, no loose spinner |

### Post

| Rule | Value |
| --- | --- |
| Header | Title; author (opens the profile); absolute and relative publication date; TabCoins; comments; and "Edited" when `updatedAt` is more than 1 minute after `publishedAt` |
| Source | When there is a `sourceURL`, a "Source" row with the domain that opens the link |
| Body | `MarkdownView`, with the parse off the main actor (`MarkdownParser.parse` is `Sendable`); an empty body draws nothing |
| Actions | Share the link `https://www.tabnews.com.br/<usuário>/<slug>`; no "open in browser", because TabNews is already a site and the app exists so it is not needed (user decision on 2026-10-21); on Apple TV there is no sharing |
| Status | A deleted or unpublished post shows the empty state "This publication is not available" with "Back"; 404 likewise |
| Comment opened directly | A link to a comment opens the comment with a "See the whole discussion" button, which opens the root post (`root(of:)`) |

### Comments

| Rule | Value |
| --- | --- |
| Source | `comments(of:)` brings the whole tree at once (`/children`); it loads after the body, without holding up the post |
| Order | The site's (the API already delivers it sorted) |
| Row | Author, how long ago, TabCoins and the body in markdown |
| Indent | One indent level per reply up to depth 4 (2 on iPhone with accessibility Dynamic Type); deeper, it stays at the last indent with "replying to @author" |
| Collapse | Tapping the author collapses the comment and the replies, showing "N replies hidden"; tapping again opens it |
| Hidden | `CommentNode.hidden` (deleted, but with replies) becomes the "Comment removed" row, keeping the replies |
| Count | The section title is just "Comments" (the count stays in the post header, decision of 5.3); with no comments, "No comments yet" |
| Many | The tree is drawn lazily (`LazyVStack`), for posts with hundreds of comments |

### Profile

| Rule | Value |
| --- | --- |
| Header | User, "Member since", TabCoins and TabCash when the API brings them, and the bio in markdown |
| List | The person's publications (`contents(of:)`, `new`), with the same row and pagination as the feed, without repeating the person's name; "Publications" and "Comments" control (`scope`); a comment uses the start of the text as its title |
| Does not exist | 404 shows the empty state "Profile not found" |

### Navigation and links

- The feed opens the post through `Route.publication(reference)`; the author opens `Route.person(username:)`. On iPad and Mac the post opens beside the feed when the width allows (a `TablyNavigation` rule); on iPhone and Apple TV, on the stack.
- Deep links: `tably://<usuário>/<slug>` opens the post and `tably://<usuário>` opens the profile. Links to TabNews itself inside a post (`https://www.tabnews.com.br/<usuário>/<slug>`) open in the app; the rest goes to the browser.

## Construction

- `@MainActor @Observable` models with the logic, the texts and the counts; the views only draw. Relative dates and numbers go through the app's locale (`Locale.app`).
- Tests in Swift Testing with fake repositories (no network): pagination, repeats, end of Relevant, cache, errors, tree indent, collapse, header texts, TabNews links.
- Visual verification with real data from the site in the simulator (reading is public), through the deep links, and on Apple TV the remote's path in a UI test.

## What stays with you

- Check on iPhone, at the end of each step, the feed and a long post with comments (script in the report).

## Steps

| Step | Delivery |
| --- | --- |
| 5.1 | `FeatureFeed`: the feed tab in place of Home, Relevant and Recent, pagination, refresh, offline cache, load, empty and error states — done on 2026-10-21 |
| 5.2 | `FeatureContent`: the post with header, source, markdown body and share, `Route.publication` and the post deep link — done on 2026-10-21 |
| 5.3 | Comments in a tree in the post: indent with a limit, collapse, removed comment, count, comment opened directly — done on 2026-10-21 |
| 5.4 | Public profile with publications and comments, `Route.person` and the profile deep link, TabNews links inside the post opening in the app — done on 2026-10-21 |
| 5.5 | Template exit: `FeatureHome`, `Item` and the item editor removed, no synced SwiftData database until phase 11 (only the local cache), docs and UI tests updated — done on 2026-10-21 |
