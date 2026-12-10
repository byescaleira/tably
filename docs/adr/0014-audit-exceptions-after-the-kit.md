# 0014. Audit exceptions after the kit

- **Status:** Accepted ("go ahead and generate everything", 2026-10-29)
- **Date:** 2026-10-29
- **Change:** [`TBL-018`](../../spdd/prompt/TBL-018-202610292000-[Refactor]-design-kit-adoption-bricolage-os26.md)

## Context

With the byescaleira-kit (ADR 0011) and Bricolage (ADR 0012), four of the five exceptions in [ADR 0010](0010-audit-exceptions.md) lost their reason. Two legitimate uses remain outside the rules.

## Decision

| Rule | Where | Why |
| --- | --- | --- |
| `literal-color` | `TablyDesignSystem/` | Tably's design system is the only place with the values of its own colors (reading themes) |
| `display-font` | `Markdown(Style\|Text\|Source).swift`, `ComposeEditor.swift`, `MarkdownEditorStateTests.swift` | Code and markdown syntax are monospaced by nature; the rule targets numbers and highlight titles |
| `progress-bar` | `FeatureListen/PlayerScreen.swift` | The player's controls and bar wait for the player redesign (user's request) |

`foreign-localization`, `circular-progress` and the broad `display-font` of `TablyKit/Sources/` are removed. The segmented `Picker`s of Feed, Profile and Library stay without an exception and go away in phase C.

## Consequences

- A new rounded font in any file is blocked again.
- ADR 0010 becomes "Superseded by 0014".

## Alternatives considered

- **Change the code font so as not to trigger the rule:** it would hide the reason instead of recording it.
