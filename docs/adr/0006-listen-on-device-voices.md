# 0006. Listen with a voice generated on the device

- **Status:** Accepted
- **Date:** 2026-10-23
- **Change:** none (recorded in the SPDD migration, [`TBL-001`](../../spdd/prompt/TBL-001-202610291905-[Docs]-process-spdd-migration.md); history in [decisions.md](../decisions.md))

## Context

Listening to the post as a podcast is Pro. System voices sound robotic, and training voices on a server needs a GPU and hours.

## Decision

- Generate the voice on the device with Pocket TTS (MIT, CC-BY-4.0 weights), which clones a voice from 5 to 20 s of audio without training.
- The person creates their own voice in the app, by recording or importing audio, with mandatory consent and no shortcut; created voices are private.
- Models per language through Apple's Background Assets; ready-made voices in the public CloudKit. Nothing on the VPS (user's decision, 2026-10-23).

## Consequences

- Nothing of the text or the voice leaves the person's device or iCloud.
- The player and its progress bar wait for the controls redesign (ADR 0010).
- Canvas: TBL-008.

## Alternatives considered

- **Piper trained on the VPS:** GPU, hours per voice and a server to maintain.
- **System voices:** quality below what the subscription is worth.
