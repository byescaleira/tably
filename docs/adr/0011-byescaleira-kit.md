# 0011. Design, components and language come from the byescaleira-kit

- **Status:** Accepted ("go ahead and generate everything", 2026-10-29)
- **Date:** 2026-10-29
- **Change:** [`TBL-018`](../../spdd/prompt/TBL-018-202610292000-[Refactor]-design-kit-adoption-bricolage-os26.md)

## Context

`TablyDesignSystem` and part of `FeatureCore` and `TablyDomain` were copies of the `apple-sdd` template, and each app drifted in its own copy. The `byescaleira` Swift package (private repository `byescaleira/byescaleira-kit`) became the code reference for the design, platform and accessibility guidelines, and Fiscal already adopted it ([user's request](../../spdd/analysis/TBL-001-202610291841-[Analysis]-workspace-and-kit-adoption.md): "you can align the project, together with the byescaleira-kit SPM").

## Decision

- `TablyKit` depends on the kit: `ByescaleiraDesign`, `ByescaleiraAccessibility` and `ByescaleiraPlatform` re-exported by `TablyDesignSystem`; `ByescaleiraUI` by `FeatureCore` (and `ByescaleiraAnimation` used by `TablyAnimationView`); `ByescaleiraFoundation` by `TablyDomain`. Lottie now comes from the kit.
- Until kit version `0.6.0` exists (tag with the user's ok), the dependency is by revision of the kit's `development`; afterwards, `from: "0.6.0"`.
- Only what belongs to Tably stays in Tably: `tablySky`, the reading themes, its own sizes, the confetti and the animation names. A new generic piece or a fix to a kit piece goes to the kit. The gaps found during adoption already went to the kit: Tably's Sky in `RetroColor` (#16), the `FlowLayout` alignment (#17) and the texts coming from the model, the guides' `isDismissible` and the `GuidePage` header (#19).
- The scripts load `scripts/kit-access.sh`, which passes the `byescaleira` account `gh` only in the command's environment and uses `-scmProvider system` in `xcodebuild`.

## Consequences

- Component fixes reach Tably through a new kit revision or version, without copying code.
- Whoever clones Tably without access to the kit cannot build; Xcode Cloud needs access to `byescaleira/byescaleira-kit` (a user step in App Store Connect).
- The tests of the pieces that went to the kit leave Tably and now live there.
- The text keys of the kit's pieces leave Tably's catalog as obsolete; the kit brings its own translations.

## Alternatives considered

- **Keep the copies:** it is what made the apps drift, and the new audit blocks the font.
- **Kit copied as a subfolder:** builds without access, but drifts again.
