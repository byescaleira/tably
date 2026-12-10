# Markdown reader (`TablyMarkdown`) (history)

Frozen on 2026-10-29; the current truth is in [`spdd/prompt/TBL-003-202610291859-[Codify]-markdown-reader-and-editor.md`](../spdd/prompt/TBL-003-202610291859-[Codify]-markdown-reader-and-editor.md).

Tably's own markdown reader: it turns the text of a TabNews post or comment into a tree of blocks and spans, and draws that tree in SwiftUI. It is the user's decision to have no external dependency ([decisions.md](decisions.md), 2026-10-20); the rest of the plan is in [roadmap.md](roadmap.md).

## Principles

- **The markdown is TabNews's, not a dialect of our own.** The site (`@tabnews/ui`, checked in the official code) shows posts with ByteMD and six plugins: `gfm` (tables, tasks, strikethrough, autolinks, footnotes), `breaks` (every line break counts as a break), `gemoji` (`:rocket:` becomes 🚀), `math` with its own inline formula rule (`strictInlineMathPlugin`), `highlight` (syntax highlighting) and `mermaid` (diagrams), and it passes the HTML through the default sanitizer, which leaves a few simple tags. The reader follows CommonMark with those same extensions.
- **A parser without interface, drawing without a parser.** `TablyMarkdown` only produces the tree and does not import SwiftUI; the screen receives the tree and knows nothing about syntax. Each side is tested on its own.
- **It never breaks, it never drops text.** Malformed markdown becomes plain text. Of the HTML tags, only the simple ones the site's sanitizer accepts are interpreted; the others disappear and the text inside stays. Nothing is executed.
- **It follows the app's design system.** Typography, spacing, radii, opacities and colors come from the `TablyDesignSystem` tokens (with the screens' `.fontDesign(.rounded)`), and blocks such as code, quote and table reuse the surfaces and components that already exist; no loose numbers (user request on 2026-10-21).
- **Reading is the main thing.** Dynamic Type from the smallest to the largest accessibility size, selectable text where the system allows it, and code and table with their own horizontal scroll instead of wrapping the line.
- **Long-post performance.** The TabNews body reaches 20,000 characters; the parse runs off the main actor and the block list is lazy.
- **Hostile input ends fast.** Nesting (quotes, lists, `<details>`, tags and emphasis) stops at 32 levels and the rest becomes text; sequences of more than 32 markers (`*`, `_`) or of more than 2 `~` are text, as in cmark-gfm; link and footnote labels have at most 999 characters and parentheses in the destination, 32 levels, as in CommonMark; the patterns are compiled once per document; and the content of `<script>`, `<style>`, `<iframe>`, `<textarea>`, `<noscript>` and `<template>` never appears. Any 20,000-character input ends in under 2 seconds (tests in `RobustnessTests`).

## Where it lives

| Target | What lives in it |
| --- | --- |
| `TablyMarkdown` | `MarkdownDocument`, `MarkdownBlock`, `MarkdownInline`, `MarkdownList`, `MarkdownTable`, `MarkdownParser` (blocks and spans), link definitions and footnotes, the syntax highlighting (`CodeHighlighter`) and, for the editor, `MarkdownHighlighter`/`MarkdownSpan` and `MarkdownShortcut` |
| `TablyMarkdownTests` | One file per construct (headings, lists, quotes, code, tables, spans, links, notes), with cases in the format of TabNews posts |
| `FeatureCore/Markdown` | `MarkdownView` and one view per block, the conversion of spans into `AttributedString`, link opening and `MarkdownSource` (the source-text attributes in the editor) |
| `FeatureSettings` | A reader preview in the Developer menu (Debug only), to check on the device before the post screen exists |

`TablyMarkdown` depends on nothing; `FeatureCore` now depends on it.

## Mechanics and rules

### Blocks

| Construct | Rule |
| --- | --- |
| Heading | `#` to `######` followed by a space (ATX) and the underline with `===` or `---` (Setext); trailing `#` are removed |
| Paragraph | Consecutive lines up to a blank line or the start of another block |
| Code | Fences of three or more `` ` `` ou `~` with an optional language; a 4-space indent is also code |
| Quote | `>` at the start of the line, with lazy paragraph continuation and quotes inside quotes |
| List | `-`, `+`, `*` or a number with `.` or `)`; items nested by indentation; `[ ]` and `[x]` at the start of the item become a task; list tight or loose depending on the blank lines |
| Table | Header line with `|` followed by the alignment line (`---`, `:--`, `:-:`, `--:`) with the same number of columns |
| Rule | `***`, `---` or `___` (three or more) |
| HTML | A block that starts with a tag or comment, up to the next blank line; `<details>`/`<summary>` becomes a collapsible block, the other tags disappear and the text stays |
| Formula | `$$` on its own line opens and closes a formula block (TeX) |
| Diagram | Code block with the `mermaid` language |
| Footnote | `[^rótulo]: texto` defines the note; the reference `[^rótulo]` in the text points to it |
| Link definition | `[rótulo]: destino "título"` disappears from the text and serves the links `[texto][rótulo]` |

### Spans

| Construct | Rule |
| --- | --- |
| Emphasis and bold | `*` and `_` by the CommonMark delimiter rules (`_` does not open in the middle of a word) |
| Strikethrough | `~~texto~~` |
| Code | Backticks in any number, with the same number to close |
| Link | `[texto](destino "título")`, `[texto][rótulo]`, `[rótulo]` and `<https://...>`; bare `www.` and `http(s)://` in the text become a link |
| Image | `![alt](origem)`; without loading, it shows the alternative text |
| Break | Every line break inside the paragraph counts as a break (the site's `breaks` plugin) |
| Formula | `$...$` and `$$...$$` inside the text, by the TabNews rule: it is not a formula if the content starts or ends with a space ("R$ 3 e R$ 5"), nor if the `$` is attached to a letter and the content starts with a digit and has a letter ("R$3 e R$5") |
| Emoji | `:nome:` with one of the 1,913 gemoji names becomes the emoji; an unknown name stays as text. The table lives in `TablyMarkdown/Resources/gemoji.json`, with GitHub's MIT license beside it, and is generated by `scripts/gemoji.py` from the `db/emoji.json` of the `github/gemoji` repository |
| Inline HTML | `<br>`, `<b>`/`<strong>`, `<i>`/`<em>`, `<s>`/`<del>`, `<code>`/`<kbd>`, `<sub>`, `<sup>`, `<mark>`, `<a href>` and `<img>` are interpreted (subscript and superscript become `.lowered` and `.raised`); the others disappear and the text stays. A tag alone on the line is an HTML block, as in CommonMark |
| Escapes and entities | `\*` and the like; `&amp;`, `&lt;`, `&gt;`, `&quot;`, `&#39;` and numeric entities |

Only `http`, `https` and `mailto` open; other schemes (such as `javascript:`) stay as text.

### Drawing

- **Typography:** each span declares its own font design, and the reader's text does not inherit the screen's `.fontDesign` (`.fontDesign(nil)`). Plain text in rounded SF (the design system), italic in the default SF (the rounded one has no italic), code, key and formula in monospaced. Bold by weight. Sizes by text style: headings from `.titleLarge` (level 1) to `.subheadline` semibold (5 and 6, the 6 in secondary), body in `.body`, table in `.subheadline`.
- **Content blocks:** code, formula and table on the design system's `contentSurface` (radius `.radiusM`, margin `.spaceM`), with their own horizontal scroll; label in uppercase secondary `.chipLabel` with the language, "Formula" or "Diagram" (`mermaid`).
- **Quote:** secondary text with a capsule bar in `appTint` (width `.space2XS`), indent `.spaceL`.
- **Lists:** `•` marker in `appTint`, number in secondary semibold with tabular figures, task as `checkmark.square.fill` in `appTint` or secondary `square` (read-only, with the label "Done" or "To Do" for VoiceOver); `.spaceXS` spacing in the tight list and `.spaceM` in the loose one.
- **Spans:** link in `appTint` (only `http`, `https` and `mailto`), code and key with a `.subtleFill` background, highlight in `.warning` at `.opacityTint`, superscript and subscript in `caption` shifted `.space2XS`, note as a superscript `[n]`.
- **Table:** each cell up to a third of the reading column (`.readableColumn / 3`) and wraps the line, so three-column tables fit on the iPhone; the alignment of each column comes from the alignment line.
- **Code with color:** `CodeHighlighter` (in `TablyMarkdown`) separates keyword, type, string, number and comment in Swift, JavaScript/TypeScript, Python, Java, Kotlin, C#, Go, Rust, C/C++, PHP, Ruby, shell, YAML/Dockerfile, SQL, JSON, CSS and HTML/XML; the colors come from the design system palette (`CodeToken.Kind.color`: denim, plum, teal, brown and secondary), all with a contrast of at least 4:1 on the code surface in light and dark. An unknown language stays uncolored.
- **`<details>`:** a collapsible card with a tertiary chevron that turns when opened, a 44 pt touch row (no animation with Reduce Motion), the title of the `<summary>` (or "Details") and the markdown inside; VoiceOver says "Expanded" or "Collapsed". Other HTML blocks become their own content: known tags interpreted, the rest disappears.
- **Long post:** the top-level block list is lazy (`LazyVStack`), and the parse of 20 thousand characters takes well under 2 s (test).
- **Image:** alone in the paragraph it becomes an image loaded on demand, at the column width, with radius `.radiusM` and the alternative text as the label; in the middle of the text the alternative text appears in italic.
- **Notes:** at the end, after a rule, with the title "Notes" and the number of each note.
- **Selection:** selectable text outside Apple TV.
- **Apple TV:** a reading column of 1100 pt (about 70 letters per line at the TV body size), code and table wrap the line instead of scrolling sideways (the screen is wide), each top-level block and the footnotes (except `<details>`, whose button already gets focus) get focus so the remote can scroll the page (verified by `MarkdownRemoteTests` in the Apple TV simulator), and routes enter the stack instead of opening beside it (tvOS has no inspector). Links appear but do not open, because Apple TV has no browser.
- **VoiceOver:** headings with the header trait; each list item is an element, and the task says "Done" or "To Do" as its value; each table row is an element read as "header: value", and the header row has the header trait; the image uses the alternative text.
- **Preview:** Settings › Developer › Markdown Preview (Debug only), or `tably://developer/markdown`, also through the `-tably.developer.openURL` argument.

### Source text in the editor (2026-10-24)

The editor in the write sheet does not use the tree: it needs to know **where** each construct is in the text the person types. `MarkdownHighlighter.spans(in:)` returns a list of `MarkdownSpan` (kind and range in UTF-8 positions), line by line:

- **Blocks:** code fences (with the `CodeHighlighter` colors by language, until the fence closes or the text ends), ATX headings, rules (`---`, `***`, `___` and the `===` underline), quotes (with what comes inside, including lists and headings, up to 32 levels), list items and tasks. It uses the same block rules as the reader (`BlockSyntax`).
- **Spans, in this order:** code between backticks (what is inside is not read), links and images (`[texto](destino)`, `![alt](origem)`), bare `http(s)://` addresses, bold (`**`, `__`), strikethrough (`~~`), italic (`*`, `_`, which neither opens nor closes in the middle of a word).
- **It is not the full parser:** there are no link definitions, notes, tables, HTML or fine delimiter rules. It serves to draw while the person writes; what goes to TabNews is always the raw text.
- **Fast and safe:** each line is scanned in bytes, with the search for the next `]`/`)` precomputed and without repeating searches that already failed; 20,000 hostile characters end in milliseconds (tests in `SourceHighlightTests`).
- `MarkdownShortcut` holds the editor shortcuts (heading, bold, italic, link, list, quote and code block) and applies each one to a text and a selection, returning the new text and the next selection (`ShortcutTests`).

## Construction

- `MarkdownParser.parse(_:)` is pure and `Sendable`; the screen's model calls it off the main actor and keeps the `MarkdownDocument`.
- Tests in Swift Testing, with the expected tree written out in full for each case.
- Visual check through the Developer menu preview, in the simulator and on the device.

## What stays with you

- Check the reader preview on the iPhone when I ask (script in the stage 4.3 report).

## Stages

| Stage | Delivery |
| --- | --- |
| 4.1 | Blocks: the tree, the block parser (headings, paragraphs, code, quotes, lists, tasks, tables, rules, HTML, formulas, link definitions and notes) and tests — done on 2026-10-21 |
| 4.2 | Spans: emphasis, bold, strikethrough, code, links (all kinds), images, breaks, escapes, entities, note references, inline formulas by the TabNews rule, emoji and inline HTML, and tests — done on 2026-10-21 |
| 4.3 | Drawing in SwiftUI in `FeatureCore`, preview in the Developer menu, critique and design review, visual check in the simulator — done on 2026-10-21 |
| 4.4 | Syntax highlighting in code blocks, collapsible `<details>`, per-platform adjustments (Apple TV, Mac, Vision Pro), accessibility and long-post performance — done on 2026-10-21 |
