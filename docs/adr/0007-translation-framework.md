# 0007. Translation through Apple's Translation framework

- **Status:** Accepted
- **Date:** 2026-10-22
- **Change:** none (recorded in the SPDD migration, [`TBL-001`](../../spdd/prompt/TBL-001-202610291905-[Docs]-process-spdd-migration.md); history in [decisions.md](../decisions.md))

## Context

English is the app's primary language, but the TabNews content is in Portuguese.

## Decision

- Translate posts and comments on the device with the Translation framework, free, in place, in the markdown reader, with "Ver original"; code, links and names stay intact.
- Only iPhone, iPad and Mac: the framework does not exist on Apple TV and Vision Pro.

## Consequences

- No key, no server and no cost; the text does not leave the device.
- Canvas: TBL-004.

## Alternatives considered

- **Ready-made system sheet (`translationPresentation`):** takes the post out of the layout.
- **Paid translation API:** cost, and text leaving the device.
