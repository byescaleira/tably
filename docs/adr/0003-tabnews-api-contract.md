# 0003. TabNews API contract from the official code

- **Status:** Accepted
- **Date:** 2026-10-20
- **Change:** none (recorded in the SPDD migration, [`TBL-001`](../../spdd/prompt/TBL-001-202610291905-[Docs]-process-spdd-migration.md); history in [decisions.md](../decisions.md))

## Context

Tably is an unofficial client. There is no TabNews test server and no formal API documentation; the real behavior is in TabNews's open source code.

## Decision

- Use the official TabNews code (commit `11aa57b`) as the contract: 34 typed routes in `TablyAPI`, no dependencies, with `TabNewsTransport` as the only protocol and responses recorded as fixtures in the tests.
- Session through the `session_id` cookie, kept in the Keychain by the data layer; the client does not keep the session and the `URLSession` automatic cookies are turned off.
- "Session expired" is the 401 that clears the cookie (`TabNewsError.sessionExpired`), never the error message.
- Tolerant (optional) response attributes and enums with `.unknown` for new values.

## Consequences

- A change in TabNews only shows up in production: the contract is reviewed against the official code when something breaks.
- Capability canvas: TBL-002.

## Alternatives considered

- **Scraping the site:** fragile and against expected use.
- **Own intermediate server:** cost, and the person's data passing through us.
