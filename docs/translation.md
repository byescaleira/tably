# Translating posts and comments (step 6.6) (history)

Frozen on 2026-10-29; the current truth is in [`spdd/prompt/TBL-004-202610291903-[Codify]-feed-and-reading-posts-comments-translation.md`](../spdd/prompt/TBL-004-202610291903-[Codify]-feed-and-reading-posts-comments-translation.md).

TabNews writes almost everything in Portuguese and Tably aims at the international market, with English as the primary language. Step 6.6 lets you read a post or comment in the app's language with Apple's **Translation** framework, with no server and no cost. The decisions are in [decisions.md](decisions.md); what is left to do, in [backlog.md](backlog.md).

## Principles

- **Free and on the device** (user's decision on 2026-10-22). The framework translates on the device itself, with no API key, and the text does not leave it. The languages are downloaded by the system, which asks for authorization the first time.
- **Translation in place, not in a separate sheet.** The post stays in the app's markdown reader; one tap shows the translation and another goes back to the original.
- **Only what is people's text.** Paragraphs, headings, list items, quotes and table cells are translated; code blocks and snippets, links (the address) and usernames stay as they are.
- **Where the framework exists.** iPhone, iPad and Mac. In Xcode 27 it is unavailable on Apple TV and Vision Pro, so the button does not appear there.

## Where it lives

| Target | What lives in it |
| --- | --- |
| `TablyMarkdown` | `MarkdownDocument.translatableTexts` and `translated(_:)`: the translatable pieces and the document put back together with the translations, without touching code and links (pure, tested) |
| `FeatureContent` | `ContentModel` with the translation state per target (post or comment: original, translating, translated, error), the detected language and the app's; the `ContentTranslator` protocol and the `SessionTranslator` on top of `TranslationSession` (iPhone, iPad and Mac only); `TranslationControl` in the post header and under each translated comment; Translate/See original in each comment's menu |

## Mechanics and rules

| Situation | What the person sees |
| --- | --- |
| Post in a language different from the app's | A "Traduzir" button in the post header (and "Traduzir" in each comment's context menu) |
| Post in the same language as the app | No button |
| Translating | The body stays visible with the design system's loading indicator; the button shows the progress |
| Translated | The translated body, a "Traduzido do português" chip and "Ver original" |
| Language not downloaded yet | The system asks to download (Apple's sheet); declining goes back to the original |
| Unsupported language pair or failure | "Não foi possível traduzir este post." with "Tentar de novo" |

- **Detection:** the source language comes from `NLLanguageRecognizer` over the post text; below a minimum confidence, it assumes Portuguese (TabNews's language).
- **Batch:** the pieces of a post go in a single `translate(batch:)`; comments translate one at a time, on demand.
- **Cache:** the translation stays in memory while the screen is open; it is not saved.
- **Accessibility:** the chip and the button are read by VoiceOver; the translated text keeps the structure (headings stay headings).

## Construction

1. **`TablyMarkdown`:** `TranslatableSegments` (list of the pieces with the path in the document) and the rebuild; tests with a code post, table, list and link.
2. **Adapter:** `Translator` protocol in the domain/`FeatureCore`, implementation with `TranslationSession` (via `.translationTask` in the view, which hands the session to the model), and the fake translator in the tests.
3. **Feature:** states and texts in `ContentModel`, button and chip on the screen, comments menu.
4. **Texts:** new keys in the 10 languages.
5. **Verification:** in the iPhone simulator and on the Mac (the simulator downloads the languages like the device), in dark and at AX3.

## How it ended up (2026-10-22)

- **Pieces:** each paragraph, heading, item, quote and cell becomes pieces of running text; code, math, keys, images, notes and line breaks separate the pieces and stay as they are; a link's text is translated and the address stays. **Bold, italic, strikethrough and highlight inside a sentence merge into the sentence** so the translation comes out whole, so the translated version loses that emphasis (the original is one tap away).
- **Session:** the view keeps the `TranslationSession.Configuration` and calls `.translationTask`; each request from the model (`translationRequest`) creates or invalidates the configuration, and the action hands the session to the model. The model only asks for a session when the queue was idle, runs one execution at a time and, in the same session, empties the queue while the language pair is the same, each target in a batch (`translations(from:)`); the translation only counts if the source text did not change until the response arrived, and a target left without a language leaves the queue.
- **Failures:** the system warns when the device does not translate or the language is missing; the app shows "Não foi possível traduzir" with "Tentar de novo". Cancelling goes back to the original without an error.
- **Reloading** the post or the comments with new text discards the old translation.
- **Flag:** the `translation` flag (on by default, remote through CloudKit and with a switch in the developer Settings) hides the button, the comments menu and the mention in the footer when off.
- **Debug:** `-tably.developer.sampleTranslation YES` swaps the translator for one that uppercases everything, to see and test the translated layout in the simulator; with the value `fail` it always fails, for the error state.

## What stays with you

- Check the quality of the translation of real technical posts (code, English terms) on your device. **The simulator does not translate** (the framework answers that the device is not supported) and the Mac app requires macOS 27, which this Mac does not have yet; the real translation was only seen through the error path.
