# Community safety (phase 8) (history)

Frozen on 2026-10-29; the current truth is in [`spdd/prompt/TBL-009-202610291908-[Codify]-safety-hide-block-terms.md`](../spdd/prompt/TBL-009-202610291908-[Codify]-safety-hide-block-terms.md).

Phase 8 of the [roadmap.md](roadmap.md) gives the person control over what they see from TabNews: hiding a post, blocking a person and accepting the terms before participating. It also fixes About, which still has template texts and lacks the unofficial client notice. The decisions are in [decisions.md](decisions.md).

## Principles

- **Everything on the device and free.** Hiding and blocking change nothing on TabNews: only what Tably shows. With Pro, they sync through iCloud together with the Library.
- **No reporting** (the user's decision on 2026-10-23): the TabNews API has no report route for those who do not moderate, and Tably does not create a channel of its own. The risk in Apple's review (guideline 1.2 asks for reporting) is recorded; if the review asks for it, the answer is to add the channel later.
- **Undoing is always possible:** Settings lists the hidden posts and the blocked people, with "Show Again" and "Unblock".
- **Apple TV only consumes:** there is no hide or block there, but the blocks and hidden items synced in Pro also apply on TV.

## Hiding a post

- **Where:** in the long-press menu of any post row (`PublicationLink`) and in the post's "More" menu, which now also exists for other people's posts.
- **Effect:** the post disappears from the Feed, Home, the Library and the person's profile. Opened by link, it appears with a "You hid this post" notice and the "Show Again" button.
- **No confirmation:** hiding is immediate and is undone in Settings or in the notice itself.

## Blocking a person

- **Where:** in the post row menu ("Block @person"), in the post menu, in each comment's menu and in the person's profile bar.
- **Confirmation:** a guide (`GuideSheet`) says what happens, with "Block" and "Cancel".
- **Effect:**
  - their posts disappear from all lists;
  - their comments become a collapsed row "Comment from a blocked person", without text, and other people's replies stay in the tree;
  - their profile shows a notice with "Unblock" in place of the posts;
  - Listen skips their comments.
- Blocking your own account does not exist.

## Terms before participating

- **When:** the first time the person rates, comments, replies or publishes, a guide appears before the action.
- **Content:** title "Before You Join In"; the text says TabNews does not tolerate abusive content and that, by participating, the person follows the TabNews terms of use; a link to the terms; buttons "Agree" and "Cancel".
- **Stored:** the acceptance is kept in the device settings and does not appear again. Canceling undoes the pending action.

## About

- **Unofficial client notice:** "Tably is an independent app. It isn't made by or affiliated with TabNews.", in the About hero and in the footer of the Settings tab.
- **Fixed texts:** "Private by design" and "No servers of its own and no account to create", which came from the template, leave. True values come in: reading without an account, data on the device and in the person's iCloud, voices generated on the device.
- **Credits:** Pocket TTS, by Kyutai (CC-BY-4.0 weights), and FluidAudio (Apache-2.0).
- **Links:** the addresses in `Info.plist` (support, help, privacy, terms, site) stay with you; without them, the rows do not appear.

## Construction

1. **Domain and data:** `HiddenRecord` and `BlockRecord` in `LibraryStore`, with new entities in the Library database (synced in Pro) and the in-memory version for tests. `LibraryState` keeps the hidden keys and the blocked names to filter without querying the database.
2. **Filters:** `FeedModel`, `PersonModel`, `HomeModel` and `LibraryModel` receive the `LibraryState` and filter; `ContentModel` marks comments from blocked people and the Listen script skips them.
3. **Interface:** menus and the block guide; the "Content" section in Settings with "Hidden Posts" and "Blocked People".
4. **Terms:** `ParticipationTerms` in `FeatureCore`, consulted by voting, replying and publishing.
5. **Texts:** English keys with the 9 translations.

## Steps

| Step | Delivery |
| --- | --- |
| 8.1 | Hiding posts and blocking people: data synced in Pro, filters in all lists and in comments, menus, block guide and the lists in Settings |
| 8.2 | Terms before participating: guide on the first rating, comment, reply or publication |
| 8.3 | About: unofficial client notice, true texts and the credits to Kyutai and FluidAudio |

## What stays with you

- The support, help, privacy, terms and site addresses in `Info.plist`.
- Deciding, if Apple's review asks, how to add reporting.
