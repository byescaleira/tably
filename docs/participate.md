# Joining TabNews (phase 7) (history)

Frozen on 2026-10-29; the current truth is in [`spdd/prompt/TBL-006-202610291857-[Codify]-participate-qualify-comment-publish.md`](../spdd/prompt/TBL-006-202610291857-[Codify]-participate-qualify-comment-publish.md).

Phase 7 of [roadmap.md](roadmap.md): rating with TabCoins, commenting and replying, publishing, editing and deleting what is yours, and seeing the TabCoins and TabCash balance. It uses the `PublicationRepository` from [data.md](data.md) (vote, publish, edit and delete have existed since phase 3) and the account from [account.md](account.md). Decisions are in [decisions.md](decisions.md); what is left to do, in [backlog.md](backlog.md).

## Principles

- **Everything free, as on the site.** Rating, commenting, publishing, editing and deleting are never behind Pro (brief).
- **Joining in asks for an account at the right time.** Without an account, the action opens the invitation to sign in (Sign In sheet) and, when you come back with an account, the action continues where it stopped.
- **Nothing that was written is lost.** The text being edited is saved by itself on the device; a network error or a TabNews refusal keeps the text and says the reason under the right field.
- **Apple TV only reads** (user guideline): no button from this phase appears on tvOS.
- **The app shows what TabNews decides.** Limits and balances come from the API answers; the app does not guess rules the server may change, it only anticipates the ones in the contract (below).

## Where it lives

| Target | What lives in it |
| --- | --- |
| `TablyDomain` | `PublicationDraft`, `VoteDirection`, `TabcoinTotals` (ready); `ComposeTarget` (new: new post, reply to a content, edit of a content of yours) and the size rules from the contract |
| `TablyData` | Repository ready; `FileDraftStore` (new, stage 7.2): local drafts per target in files in Application Support; the list of drafts sent to TabNews comes in 7.3 |
| `FeatureContent` | Rating in the header of the post and of each comment; Reply; Edit and Delete in the menu of what is yours |
| `FeatureCompose` (new) | `ComposeModel` and the editor sheet (title, source link, markdown body that takes shape while the person types, and the Markdown shortcuts at the end), used for post, comment and edit |
| `FeatureCore` | `Route.compose(ComposeTarget)` and the action that asks for the account before joining in |
| `AppShell` | Write button (`WriteMenu`, from `FeatureCore`, in the Home and Feed bars), the opening of the published post and the developer routes (`tably://developer/compose-post`, `compose-reply`, `compose-edit`, `drafts`, `draft-saved`, `own-profile`) |

## Mechanics and rules

### Rating (stage 7.1, done on 2026-10-22)

- **Where:** on the post, ▲ and ▼ arrows beside the TabCoins balance in the header; on each comment, compact arrows in its header, always visible, as on the site (user decision).
- **Route:** `POST /contents/[username]/[slug]/tabcoins` with `transaction_type: credit|debit`; the response brings the new totals (`tabcoins`, `tabcoins_credit`, `tabcoins_debit`), which replace the ones on screen.
- **Optimistic with a rollback:** the balance changes at once (+1/−1) and goes back to the previous value if the API refuses, with the reason on a line below.
- **Contract limit:** up to 3 ratings per person per content in 72 h, credit and debit added together; the 4th returns 400 without a code (only the rate route returns this 400, so the repository translates it into `voteLimit`: "You have rated this content too many times. Try again in 72 hours."). There is no undo.
- **Refusals with a code** (official TabNews code): `TABCOINS:OWN_CONTENT` becomes `ownContent`, `RATE_CONTENT:NOT_ENOUGH` becomes `notEnoughTabcoins` ("You don't have enough tabcoins to rate.") and `TABCOINS:SERIALIZATION_FAILURE` becomes `tooManyRequests`. Your own content does not show the arrows.
- **Drawing:** on the post, the arrows and the balance ("▲ 5 tabcoins ▼") sit in a system glass capsule (`surface`), below the date and the comments; on comments, a compact "▲ 3 ▼" to the right of the author, dropping to the line below at accessibility sizes. Each arrow has a 44 pt touch target. With the arrows on screen, the balance leaves the details text of the post and of the comment so it does not appear twice; on Apple TV it stays in the text.
- **Accessibility:** the arrows are "Rate positively" and "Rate negatively", with the balance as the value; actions also in VoiceOver.

| Situation | What the person sees |
| --- | --- |
| Without an account | Tapping opens Sign In; when you come back with an account, the rating happens |
| Your own content | Just the balance, without arrows |
| Sending | Arrows off, balance already updated |
| Refusal (limit, balance, network) | The balance goes back and the error line explains |

### Commenting and replying (stage 7.2, done on 2026-10-22)

- **Reply** on the post (below the body) and on each comment (menu and VoiceOver action) opens the editor sheet; on iPad and Mac at form size (user decision).
- **Route:** `POST /contents` with `parent_id` and `body`, always with `status: published` (the API default is draft).
- **Body:** 1 to 20,000 characters; the counter appears near the limit.
- **After sending:** the sheet closes, the comment enters the tree in the right place (the parent is expanded) and the screen scrolls to it; the post's total comments goes up at once.
- **Where it is:** **Comment** right below the Comments title; **Reply** in the tap-and-hold menu and in the VoiceOver actions of each comment (the comments footer says "tap and hold to reply, see the profile or translate"; on the Mac, Control-click). Without an account, both ask to sign in and the sheet opens when you come back with an account.
- **Sheet:** "Replying to @author", the markdown field, which formats itself while the person types, the footer "The draft stays on this device until you send it." and **Discard Draft** (with a guide) when there is a saved draft. **Cancel** closes without asking, because the text is already saved.
- **Local draft:** saved by itself at each pause (0.6 s without typing) and on closing, in a protected file in Application Support (not in `TablyCache`, which can be erased when clearing the cache); it goes away on sending or discarding.

### Publishing (stage 7.3, done on 2026-10-22)

- **New post** on the write button of the Home and Feed bars opens the same sheet as the reply, with a title (1 to 255), an optional source (http/https, up to 2,000, with the error under the field) and markdown text (1 to 20,000) that formats itself while the person types ("Editor" section). Without an account, the bar asks to sign in and opens the sheet when you come back with an account.
- **TabNews refusals** (official code): a title that starts the same as another post of yours (`CHECK_FOR_CONTENT_UNIQUENESS:ALREADY_EXISTS`, field `slug`) and a block for recent badly rated posts (`NEGATIVE_USER_EARNINGS`), each with its own text.
- **Route:** `POST /contents` without `parent_id`, `status: published`. After publishing, the post opens.
- **Drafts, both kinds (user decision):**
  - **On the device:** the text being edited is saved by itself (at each pause and on closing) per target (new post, reply to X, edit of Y) and comes back on reopening; **Discard** asks first.
  - **On TabNews:** **Save as Draft on TabNews** sends with `status: draft`. TabNews does not return drafts through any read route, so the app keeps the list of drafts it sent itself (slug and a copy of the text) and shows them in **Drafts on TabNews**, today on the Drafts screen (menu of the write button). Tapping one opens the sheet with the text; **Publish** does a `PATCH` with `status: published` and opens the post; **Update Draft on TabNews** saves without publishing; **Delete Draft** (swipe, menu or VoiceOver) confirms in a guide and does a `PATCH` with `status: deleted`. Drafts created on the site do not appear in the app (the list footer explains), and the empty list shows an example and **New Post**.
- **After publishing**, the sheet closes and the post opens in the tab the person was on.

### Editor with live markdown (2026-10-24)

User request: the sheet no longer has a preview; the text renders while the person types, and the last section brings Markdown tips and shortcuts.

- **The raw markdown is still the source.** The field is a `TextEditor` with `AttributedString` (iOS, iPadOS, macOS and visionOS 26 or later); the characters are exactly what goes to TabNews (`ComposeModel.body`), and only the attributes change. The marks (`#`, `**`, `` ` ``, `>`, `-`, `[ ](…)`) ficam visíveis em secundário, para editar sem surpresa; o conteúdo ganha o desenho: títulos de `.title` a `.subheadline`, negrito, itálico (SF padrão, porque a arredondada não tem itálico), tachado, código e blocos de código em monoespaçada sobre `.subtleFill`, citação em secundário, link na cor de destaque e código com as cores do `CodeHighlighter` colors.
- **Where it lives:** `MarkdownHighlighter` (in `TablyMarkdown`, without interface) returns the spans in UTF-8 positions of the text, line by line, reusing the reader's block rules; `MarkdownSource` (in `FeatureCore`) turns the spans into attributes with the design system tokens; `MarkdownEditorState` (in `FeatureCore`) keeps the styled text and the selection, so `ComposeModel` does not import SwiftUI.
- **On every keystroke** the whole text is restyled in place, without swapping characters, so the cursor does not jump. A 20,000-character post restyles in under 0.5 s in the test; hostile text ends in under 2 s, as in the reader. `\r\n` breaks become `\n`.
- **Shortcuts (last section, "Markdown Shortcuts"):** Heading (`## ` at the start of the line), Bold (`**`), Italic (`*`, which also works in the middle of a word), Link (`[texto](https://)`, with the address selected to paste over), List (`- `), Quote (`> `) and Code Block (fences on their own lines). Tapping puts the syntax where the cursor is (or at the end, if the person has not yet tapped the text), around the selection when there is one, and returns focus to the field. The line ones apply to all selected lines. The footer reminds that a blank line starts a paragraph and that TabNews keeps every line break. The logic is pure (`MarkdownShortcut.applied(to:selection:)`, tested in `TablyMarkdownTests`).
- **On Apple TV** the sheet does not open; the code keeps the simple `TextField`, because `TextEditor` does not exist on tvOS.

### Editing, deleting and balance (stage 7.4, done on 2026-10-22)

- **Edit** and **Delete** in the "…" menu of the bar of your own post and in the tap-and-hold menu (and in the VoiceOver actions) of your own comment. Edit opens the same sheet with the current text, fetched from TabNews ("Edit Post"/"Edit Comment", **Save** button with ✓, without the TabNews draft option); saving does a `PATCH` with `status: published` and the screen shows the new text at once.
- **Delete** asks for confirmation in a guide ("Delete this post?"/"Delete this comment?", "It will be deleted from TabNews for everyone. This cannot be undone."), which stays open with progress until it finishes and shows the reason if it fails; it does a `PATCH` with `status: deleted` (there is no `DELETE`). A deleted post closes the screen; a deleted comment becomes "Comment removed" with the replies kept, and the total goes down by one.
- A published item does not go back to draft (the contract refuses).
- **Balance:** the profile hero already shows tabcoins and tabcash; on your own profile, a footer explains where they come from (official code `balance.rateContent`): "Tabcoins come from the ratings your content receives. Rating someone else's content costs 2 tabcoins and earns 1 tabcash."
- **After saving a new post as a draft on TabNews** (user decision): a guide "Draft saved on TabNews" says where it ended up, with **View Drafts** (closes the sheet and opens the list) and **Done**, and a success vibration. Updating a draft that came from the list only closes the sheet.

## Construction

1. **Domain:** `ComposeTarget`, size rules (`PublicationRules`) and link validation; tests in `TablyDomainTests`.
2. **Data:** `FileDraftStore` in Application Support (local and sent drafts, separated by account); mapping of the new errors (rating limit, balance, duplicate slug) in `TabNewsFailure`, with fixtures; tests in `TablyDataTests`.
3. **Feature:** `ContentModel+Votes` (optimistic state per content) in `FeatureContent`; `ComposeModel` in `FeatureCompose` with the logic, the counters, the autosave and the texts; the views only draw. Tests with a fake repository.
4. **Navigation:** `Route.compose`, the global sheet (`TablyNavigation.present`) and the account request before joining in.
5. **Texts:** English keys with the 9 translations.
6. **Verification:** iPhone simulator (light, dark, AX3) and iPad; flows with a real account only with the user's account (below).

## What stays with you

- A TabNews account to check rating, commenting, publishing, editing and deleting for real (I cannot create the test account). Suggestion: publish and delete on a test post.
