# 0004. Five platforms, with Apple TV read-only

- **Status:** Accepted
- **Date:** 2026-10-20
- **Change:** none (recorded in the SPDD migration, [`TBL-001`](../../spdd/prompt/TBL-001-202610291905-[Docs]-process-spdd-migration.md); history in [decisions.md](../decisions.md))

## Context

Tably runs on iPhone, iPad, Mac, Apple TV and Vision Pro with the same code. On Apple TV, the remote makes forms and editing poor.

## Decision

- Use one package and one app target for the five platforms; the tvOS deviations follow the visionOS branch when the gap is the same.
- On Apple TV the app only consumes content: feed, posts, comments, profiles, Fontes and Listen. Rating, commenting, publishing, editing, creating an account and forms stay on iPhone, iPad and Mac (user's guideline, 2026-10-22).
- The account gets onto the TV through the iPhone or iPad, over DeviceDiscoveryUI's encrypted local connection, with no server of ours; signing out on the TV only deletes its token.

## Consequences

- Every new feature decides what shows on the TV before the code.
- Canvas: TBL-016 (platforms) and TBL-005 (account).

## Alternatives considered

- **Separate target for the TV:** duplicates code and drifts apart.
