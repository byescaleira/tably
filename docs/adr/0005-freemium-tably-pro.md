# 0005. Freemium with Tably Pro

- **Status:** Accepted
- **Date:** 2026-10-24
- **Change:** none (recorded in the SPDD migration, [`TBL-001`](../../spdd/prompt/TBL-001-202610291905-[Docs]-process-spdd-migration.md); history in [decisions.md](../decisions.md))

## Context

The brief defined Tably as freemium. Everyday use (reading, taking part, widgets, Siri) cannot be paid.

## Decision

- Free forever: reading, account, taking part, widgets, App Intents, Siri, Shortcuts, translation and reply alerts.
- Tably Pro: Monthly R$ 14.90 and Annual R$ 99.90, 7 days free for anyone who never subscribed, Annual at tier 1, no lifetime option (user's decision, 2026-10-24). Includes: offline saves and iCloud sync, exclusive themes and icons, filters, Fontes beyond 3, Listen and Foundation Models.
- A single rule for "is Pro" (`StoreState`/`ProRule`), the `ProAccess` gate in the environment and the `pro` flag as the gate's switch.
- When Pro is lost nothing disappears: what is exclusive goes back to the default without erasing the choice.

## Consequences

- Prices per country and the products stay in App Store Connect, with the user.
- Canvas: TBL-013.

## Alternatives considered

- **Paid app:** pushes the TabNews community away.
- **Lifetime:** one-time revenue that does not sustain maintenance.
