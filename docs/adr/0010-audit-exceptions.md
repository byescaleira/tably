# 0010. Audit exceptions

- **Status:** Superseded by [0014](0014-audit-exceptions-after-the-kit.md)
- **Date:** 2026-10-29
- **Change:** [`TBL-001`](../../spdd/prompt/TBL-001-202610291905-[Docs]-process-spdd-migration.md)

## Context

The audit of the `byescaleira-workspace` plugin (`bin/audit`, configured in `.byescaleira-sdd.json`) blocks playbook rules. Some Tably violations are legitimate or have a way out marked in a later phase of the workspace alignment.

## Decision

| Rule | Where | Why | Until when |
| --- | --- | --- | --- |
| `literal-color` | `TablyDesignSystem`, `TablyDesignSystemTests` | The design system defines colors with literal values | Phase B: the template copies move to the byescaleira-kit |
| `foreign-localization` | `TablyDomain/Localization` | Copy of the template's `AppLanguage` | Phase B: it comes from `ByescaleiraFoundation` |
| `circular-progress` | `TablyDesignSystem/Components/ProgressBar.swift` | The rule treats every `Gauge` as a ring, and the bar only uses `.linearCapacity` (2026-10-24) | Phase B: `ProgressBar` becomes the kit's |
| `display-font` | `TablyKit/Sources/` | The whole app uses rounded SF; changing one screen would leave two typefaces (2026-10-29) | Phase B: Bricolage goes into the whole app |
| `progress-bar` | `FeatureListen/PlayerScreen.swift` | The player's controls and bar wait for the player redesign (user's request) | Player redesign (backlog) |

The segmented `Picker`s of Feed, Profile and Library are **not** an exception: they are known divergences from the canvases and go away in phase C.

## Consequences

- Each phase that ends an exception removes the key from `.byescaleira-sdd.json` in the same commit and marks the line here in a new ADR that supersedes this one.
- While `display-font` holds, a new rounded font in `TablyKit/Sources/` passes without warning: the design review checks it by hand.

## Alternatives considered

- **Fix everything in phase A:** phase A is documentation only; the fixes depend on the kit and the player redesign.
- **Turn the rules off:** it would hide new violations outside these folders.
