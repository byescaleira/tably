# 0002. Own markdown reader, no dependency

- **Status:** Accepted
- **Date:** 2026-10-20
- **Change:** none (recorded in the SPDD migration, [`TBL-001`](../../spdd/prompt/TBL-001-202610291905-[Docs]-process-spdd-migration.md); history in [decisions.md](../decisions.md))

## Context

TabNews is written in GFM, with tables, code blocks, images and footnotes. Apple's `AttributedString(markdown:)` does not draw tables, code blocks or images, and the app's previous version depended on Markly.

## Decision

- Use our own `TablyMarkdown`: a GFM parser in an engine with no UI, tested with real TabNews posts, and the SwiftUI rendering by the design system, which receives the block tree and knows nothing about markdown (user's decision, 2026-10-20).
- No external markdown dependency; the editor (`MarkdownEditorState`) uses the same engine.

## Consequences

- The reader follows the app's design system and accessibility (Dynamic Type, VoiceOver, focus on TV).
- Every new GFM feature is Tably's work, with a test.
- Capability canvas: TBL-003.

## Alternatives considered

- **Markly or another library:** brings its own visual identity and one more dependency.
- **Apple's native markdown:** does not draw tables, code or images.
