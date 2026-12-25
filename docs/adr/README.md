# Architecture decisions (ADRs)

Each decision that shapes Tably beyond a single change gets a short record here: the context, what was decided, the consequences and the alternatives. The decisions from before the ADRs are in [decisions.md](../decisions.md), as history.

## When to write

- Architecture, targets and dependencies between them; a new external dependency.
- Data: schema, migration, CloudKit, backup, what leaves the device.
- Platform, minimum version, system integration, monetization.
- Lint or audit exception (`.byescaleira-sdd.json › allow`).
- Any rule that goes against the [constitution](../constitution.md) or the `byescaleira-sdd` skill (the constitution changes in the same commit).

## How to write

1. Copy [0000-template.md](0000-template.md) to `NNNN-<titulo-em-kebab-case>.md`, with the next free four-digit number and the title in English.
2. Fill it in English, short: one decision per ADR.
3. Status: **Proposed** while it waits for the user; **Accepted** with the ok; **Superseded by NNNN** when another ADR replaces it.
4. Add the line to the index below, in the same commit.

## Index

| ADR | Title | Status |
| --- | --- | --- |
| [0001](0001-record-architecture-decisions.md) | Record decisions in ADRs | Accepted |
| [0002](0002-own-markdown-reader.md) | Own markdown reader, no dependency | Accepted |
| [0003](0003-tabnews-api-contract.md) | TabNews API contract from the official code | Accepted |
| [0004](0004-five-platforms-tv-reads-only.md) | Five platforms, with Apple TV read-only | Accepted |
| [0005](0005-freemium-tably-pro.md) | Freemium with Tably Pro | Accepted |
| [0006](0006-listen-on-device-voices.md) | Listen with a voice generated on the device | Accepted |
| [0007](0007-translation-framework.md) | Translation through Apple's Translation framework | Accepted |
| [0008](0008-sign-up-on-tabnews-site.md) | Create the account on the TabNews site | Accepted |
| [0009](0009-sky-blue-identity.md) | Sky blue as Tably's color | Accepted |
| [0010](0010-audit-exceptions.md) | Audit exceptions | Superseded by 0014 |
| [0011](0011-byescaleira-kit.md) | Design, components and language come from the byescaleira-kit | Accepted |
| [0012](0012-bricolage-emphasis-font.md) | Bricolage Grotesque for emphasis, SF Pro for body | Accepted |
| [0013](0013-os-26-minimum.md) | Minimum system 26 with what belongs to 27 behind `#available` | Accepted |
| [0014](0014-audit-exceptions-after-the-kit.md) | Audit exceptions after the kit | Accepted |
| [0015](0015-result-first-and-every-merge-with-an-ok.md) | The user sees the result before the deep validation, and decides every merge | Accepted |
