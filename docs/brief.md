# Tably brief

One page with the problem, the audience, the promise, the store name and the alternatives. The decisions that come from here live in [decisions.md](decisions.md); the TabNews API contract is in [research/tabnews-api.md](research/tabnews-api.md).

## Problem

"I want to read and take part in TabNews without opening the browser." On a phone, TabNews is a website: no reply notification, no offline reading, no widget, and voting or commenting requires logging in on the browser each time.

## Audience

People who already read TabNews (devs and tech people who speak Portuguese) and want to follow along, rate with TabCoins, comment and publish with the fluidity of a native app, on any Apple device. Left out are those who want an aggregator of several sources (Hacker News, Reddit, generic RSS) and those who want to moderate the site: the moderation panel stays on the web.

## Positioning

"TabNews with the fluidity of a native app, on all your Apple devices."
- Everything the account does on the site works in the app: read, rate, comment, publish, edit and delete content, and edit the profile. None of it sits behind Pro.
- Unofficial and transparent client: it talks only to TabNews's public API, says so in the app and in the store, and sends nothing of what the person does to any other server.
- Native on iPhone, iPad, Mac, Apple TV and Apple Vision Pro.

## Store name

Approved by the user on 2026-10-20. Still subject to registration in App Store Connect, because the name must be free; since "TabNews" is a third party's trademark, the alternative without the brand is "Tably: Tech News Community" (26), in case review rejects it:

| Language | Name (≤ 30) | Subtitle (≤ 30) |
| --- | --- | --- |
| en-US | Tably: Reader for TabNews (25) | Read, vote and post on TabNews (30) |
| pt-BR | Tably: Leitor do TabNews (24) | Leia e comente no TabNews (25) |

## Competitors

| Alternative | What it does well | Where Tably wins |
| --- | --- | --- |
| Site tabnews.com.br in Safari | Complete, official, always up to date | Login kept in the Keychain, offline reading, widgets, Shortcuts, native Mac, Apple TV and Vision Pro |
| RSS reader (feed `/api/v1/contents/rss`) | Simple, alongside the other sources | Threaded comments, TabCoins, publishing and profile |
| TabNews Reader (App Store) | Native reading app | Full participation (vote, comment, publish) and all Apple platforms |
| Axolote (community client) | Native, already passed Apple's review | Mac, Apple TV and Vision Pro, plus the design and accessibility standard of byescaleira-sdd |

## Business and platforms

Freemium with Tably Pro, by the user's decision (2026-10-20). The free tier includes everything the site does. Pro keeps what only the app offers:

- themes and icons;
- offline reading and saved content, synced through iCloud;
- filters and reply alerts;
- on-device intelligence with Foundation Models (summaries of posts and discussions, for example), without sending the text to any server.

Widgets, App Intents, Siri and Shortcuts stay entirely in the free tier (user's decision on 2026-10-20), as the byescaleira-sdd rule requires.

Prices and plans are left for the store phase. 1.0 ships on iPhone, iPad, Mac, Apple TV and Apple Vision Pro, also by the user's decision.

## App Store requirements for third-party content

TabNews is user-generated content, so review (guideline 1.2) requires reporting content, blocking users and having a way to delete the account. The API has no route to delete an account (to confirm in `tabnews-api.md`), so the app offers local blocking and hiding and an account deletion request by e-mail to TabNews, as Axolote did.
