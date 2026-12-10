# 0008. Create the account on the TabNews site

- **Status:** Accepted
- **Date:** 2026-10-24
- **Change:** none (recorded in the SPDD migration, [`TBL-001`](../../spdd/prompt/TBL-001-202610291905-[Docs]-process-spdd-migration.md); history in [decisions.md](../decisions.md))

## Context

TabNews put `POST /api/v1/users` behind Cloudflare's managed challenge; the app's request never gets through.

## Decision

- Creating an account is a guide that opens `https://www.tabnews.com.br/cadastro` in a Safari sheet (on the Mac, in the default browser), with the three steps and the terms notice.
- Signing in, activating and recovering the password stay native; no sign-up on Apple TV.

## Consequences

- The native sign-up path left `TablyAPI`.
- Canvas: TBL-005.

## Alternatives considered

- **Solve the challenge in the app:** against the purpose of the challenge, and fragile.
