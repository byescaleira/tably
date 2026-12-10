# 0012. Bricolage Grotesque for emphasis, SF Pro for body

- **Status:** Accepted ("go ahead and generate everything", 2026-10-29)
- **Date:** 2026-10-29
- **Change:** [`TBL-018`](../../spdd/prompt/TBL-018-202610292000-[Refactor]-design-kit-adoption-bricolage-os26.md)

## Context

Tably used `.fontDesign(.rounded)` at the root of each screen since phase 1, so almost all text came out in SF Pro Rounded. The workspace switched the emphasis of all apps to Bricolage Grotesque (Fiscal's ADR 0009), and the `display-font` audit forbids rounded SF. Tably had a temporary exception until this alignment (ADR 0010).

## Decision

- Use **Bricolage Grotesque** only for emphasis: large screen titles through `emphasisTitle(_:)`, section titles through `sectionTitle()`, main buttons through `primaryButton()`, the words of the Em alta cloud through `.emphasis(fixed:weight:)` and the markdown headings (`.largeTitle` to `.title3`) through `.emphasis(_:weight:)`.
- Use **SF Pro** for everything else, including the markdown body. Never `.fontDesign(.rounded)`.
- The font comes from `ByescaleiraDesign` and is registered once, at launch, by `TablyAppearance.install()`.
- **Exceptions:** the Feed tab keeps `navigationTitle`, because the title opens the menu that switches between TabNews and Fontes (`toolbarTitleMenu`), which a custom title would hide; so does the Developer's markdown preview. Code and markdown syntax stay monospaced (ADR 0014).

## Consequences

- The emphasis is clear: only what matters changes font, and the body is more readable.
- The store media (screenshots and key art) must be redone with Bricolage before the 1.0 submission (phase D).
- `MarkdownEditorStateTests` now expects Bricolage in headings and SF Pro in the body.
- ADR 0010 no longer applies to `display-font` in `TablyKit/Sources/`.

## Alternatives considered

- **Keep rounded SF:** goes against the rule of every app in the workspace.
- **Bricolage across the whole app:** it is a display font and tires the eye in long text, like a TabNews post.
