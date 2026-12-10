# Trending: topic cloud (history)

Frozen on 2026-10-29; the current truth is in [`spdd/prompt/TBL-012-202610291903-[Codify]-topics-and-search-trending.md`](../spdd/prompt/TBL-012-202610291903-[Codify]-topics-and-search-trending.md).

User's request on 2026-10-24: "um pool de palavras sobre os temas mais relevantes com tamanhos proporcionais à relevância".

## User's decisions (2026-10-24)

- **Place:** the Search tab, which today is a "coming soon" notice. The cloud becomes its screen, with the title "Trending".
- **Base:** TabNews posts and articles from the Sources the person follows.
- **Tap:** opens the list of the topic's posts and articles, sorted by relevance. Search stacks the screens, like Home and Settings, including on iPad and Mac.
- **Period:** a menu in the bar with 24 hours, 7 days (default) and 30 days. The choice is remembered.

## How the topics come out

TabNews has no tags, and the API has no search. So the app builds the topics on the device:

1. **Collection:**
   - **TabNews posts:** fetches the root posts by `strategy=new`, 100 per page, until it passes the start of the period. The limit is 3 pages for 24 hours, 10 for 7 days and 20 for 30 days. These pages do not enter the Feed's page cache (`FeedQuery.isCached = false`), so they do not push out what the person has read. The posts of each period go in their own `CacheStore` entry (`topics`, up to 3), read without a network.
   - **Sources articles:** uses the ones in the period that `SourceLibrary` already has.
2. **Terms:**
   - **From where:** from the title of each post or article, plus the summary of the articles.
   - **What becomes a term:** `NLTagger` (NaturalLanguage, pt and en) splits the words, and the nouns, proper names and acronyms stay.
   - **What goes out:** stopwords in pt and en, numbers, one-letter words, common title verbs ("como", "fiz", "criei"…) and common gerunds and verb forms in Portuguese, because `NLTagger` does not always classify Portuguese.
   - **Expressions:** a short list of known expressions ("open source", "Claude Code", "banco de dados"…) becomes a single term, in any spelling.
   - **Grouping:** the forms are merged ignoring case and accents. The displayed form is the most frequent ("IA", "Swift", "PHP").
3. **Relevance of a term:**
   - **Weight of each post:** `1 + ln(1 + tabcoins positivos) + 0,5 · ln(1 + comentários)`, so that a highly voted post weighs more without swallowing the others.
   - **Weight of each article:** 1.
   - **Term:** sums the weights of the posts and articles where it appears. Each term counts once per post.
   - **Cut:** the 40 most relevant terms stay, as long as they appear in at least 2 items.
4. **Size:**
   - **Scale:** proportional to the normalized relevance raised to 0.75, between 1× and 2.8× of the base size, and the base size follows Dynamic Type. The square root made the sizes too similar.
   - **Accessibility sizes:** the scale goes from 1× to 1.6×, so it does not overflow the width.

## Screens

- **Trending** (Search tab):
  - **Cloud:** the terms in a centered flow (the design system's `FlowLayout`, which gained center alignment), each one a button. The largest go in the middle and the smallest at the edges, alternating before and after. VoiceOver reads by relevance (`accessibilitySortPriority`).
  - **Colors:** the first 5 in the app color, the rest in primary and secondary. The reading order is the relevance order, and color is never the only signal.
  - **Footer:** explains where the topics come from ("From N posts and M articles in the last 7 days").
  - **Bar:** the period menu (`calendar`).
  - **Loading:** a sample cloud with `.loading`.
  - **Offline:** uses the cache. Without a cache, shows the `FailureStateView`.
- **Topic** (route `.topic(Topic)`):
  - **List:** posts (`PublicationLink`) and articles (`SourceArticleLink`) together, by weight and then by date.
  - **Title and header:** the title is the term; the header says how many items and the period.
- **Topic icons (2026-10-29):** known topics get an SF Symbol before the word, in the same color and size as it, in the cloud and in the header of the topic list. A curated dictionary groups the keys by category:
  - AI (`sparkles`), machine learning (`brain`);
  - companies (`building.2`), with Apple in `apple.logo` (the only logo that SF Symbols offers);
  - git (`arrow.triangle.branch`);
  - languages, code and open source (`chevron.left.forwardslash.chevron.right`), with Swift in `swift`;
  - web (`globe`);
  - databases (`cylinder.split.1x2`);
  - security (`lock.shield`);
  - cloud (`cloud`), containers (`shippingbox`), servers (`server.rack`), Linux and terminal (`terminal`);
  - mobile (`iphone`).

  A topic outside the dictionary has no icon. Ambiguous words stay out to avoid mistakes, such as "meta" (which in Portuguese means goal) and "app" (which can be web or mobile). The icon is decorative: VoiceOver still reads "IA, 23 posts".
- **Apple TV:** reads the cloud and the topic, with focus on the buttons.
- **VoiceOver:** each term is a button "IA, 23 posts", in relevance order. There is also the heading rotor.
- **Reduce Motion:** no cascade when the cloud enters.

## Architecture

- **`TablyDomain/Topics`:**
  - `Topic` (term, key, relevance, count);
  - `TopicPeriod` (`day`, `week`, `month`);
  - `TopicExtractor` (NaturalLanguage, pure and testable);
  - `TopicRanking` (weights and cut).
- **`FeatureSearch`:**
  - `TrendingModel`: collects, extracts, sorts and keeps per period during the session, refreshing after 15 minutes;
  - `TopicModel` and the screens.
- **`FeatureCore/Topics/TopicSymbol`:** the key-to-SF-Symbol dictionary, which normalizes the key (no capitals, accents, spaces, hyphens or dots) before looking it up.
- **`Route.topic(Topic)`:** opens beside in the wide column, like the posts.
- **TabNews collection:** uses `PublicationRepository.feed(FeedQuery)`, which already exists, with no new route.

## Tests

- `TopicTests` (extraction and ranking): stopwords, acronyms, accents, expressions only as a whole word, simple plural, weights, cut at 2 items, top 40, size scale.
- `TopicSymbolTests`: categories, key normalization, topic without an icon and all symbols existing on the system.
- `TrendingTests` (state and model):
  - collection up to the start of the period and the page limit;
  - merges the Sources;
  - remembered period;
  - failure with and without cache.
- **Interface test:** open Search, see the cloud, change the period, tap a term and open a post.
