# Sources (history)

Frozen on 2026-10-29; the current truth is in [`spdd/prompt/TBL-011-202610291901-[Codify]-sources-rss-and-atom.md`](../spdd/prompt/TBL-011-202610291901-[Codify]-sources-rss-and-atom.md).

Tably's other sources of information: RSS and Atom feeds that the person adds, separate from TabNews and complementary to it. TabNews remains the main part; sources are the supporting base. Decisions are kept in [decisions.md](decisions.md); what is left over, in [backlog.md](backlog.md).

## User's decisions (2026-10-24)

- **Place:** the Feed tab switches between **TabNews** and **Sources** through the title menu (the segmented control was refused by the user on 2026-10-24). TabNews is the default. Home gets a small section, "From Your Sources". There is no new tab, because the bar already has 4 tabs and Search.
- **Reading:** the article opens in Tably's reader, with the same look as the posts, and has a button to open the website. When the feed only brings a summary, the screen shows the summary and the button.
- **Plan:** free up to 3 sources, no limit in Tably Pro. While the store of phase 11 does not exist, Pro is the `pro` flag. In Pro, the list of sources also syncs through iCloud, like the Library.
- **Adding:**
  - paste the address of the site or of the feed (the app finds the site's RSS by itself);
  - choose from a short list of technology suggestions, in Portuguese and in English;
  - import an OPML file from another reader.
- **Search:** the Search tab becomes the highlighted tab, separate on the right of the bar, where the You tab used to be.

## What the person sees

| Place | Content |
| --- | --- |
| Feed › Sources | The articles from all sources, newest to oldest. Each row shows the source name, the time, the title and the summary in two lines. In the bar are the `+` to add a source and "Manage Sources". Pull down to refresh (⌘R on Mac). With no sources, an empty state with an example and "Add Source" |
| Add source (sheet) | Field "Website or feed address" and the "Add" button. Below, "Suggestions" with the suggested sources, each added with one tap, and "Import OPML". At the free limit, the footer says "Free includes 3 sources. Tably Pro has no limit." and the button is disabled |
| Manage sources | The list of sources (name, address, number of articles), with remove by swipe and menu. Also "Add Source" and "Import OPML" |
| Article | Title, source, author and date; the content in markdown (the feed's HTML is converted); "Open Website". Without content, the summary and "Open Website" |
| Home | "From Your Sources" with the 3 newest articles and "See All", which opens Feed › Sources. The section only appears when there are sources |
| Apple TV | Reads the sources and the articles (synced through iCloud in Pro), without adding or removing |

## Architecture

- **Domain (`TablyDomain/Sources`):**
  - `Source`: `id`, `title`, `feedURL`, `siteURL`, `addedAt`;
  - `SourceArticle`: `id`, `sourceID`, `title`, `link`, `author`, `publishedAt`, `summary`, `content` (markdown);
  - `SourceStore`, to list, add and remove sources;
  - `SourceReader`, to fetch a feed and discover a site's feed;
  - `MemorySourceStore` and `MemorySourceReader`, for the tests.
- **Data (`TablyData/Sources`):**
  - `FeedParser`: RSS 2.0 and Atom with `XMLParser`, accepting `content:encoded`, `dc:creator` and the several date forms;
  - `FeedDiscovery`: reads the `<link rel="alternate" type="application/rss+xml|atom+xml">` from the HTML;
  - `HTMLMarkdown`: converts the content's HTML to Tably's markdown (paragraphs, headings, emphasis, links, lists, quotes, code and images), drops scripts and styles and decodes the entities;
  - `NetworkSourceReader`, with `URLSession`;
  - `SourceEntity` in the Library (synced in Pro);
  - the articles are cached in the `CacheStore`, to read without a network.
- **Feature (`FeatureSources`):** `SourcesModel` (articles together, refresh, remove, limit), `AddSourceModel` (address, discovery, suggestions, OPML) and the screens. The route `.article(SourceArticle)` carries the whole article (the feed has no address to fetch an article on its own) and opens the reader, including in the wide column of iPad and Mac.
- **Feed:** the `AppShell` builds the title menu (`FeedKind`, `toolbarTitleMenu`; on TV, a menu button at the top) of the Feed tab and switches between the TabNews screen and the Sources one. The choice is remembered.

## Suggestions

| Source | Language | Feed |
| --- | --- | --- |
| Tecnoblog | pt-BR | https://tecnoblog.net/feed/ |
| Canaltech | pt-BR | https://canaltech.com.br/rss/ |
| Diolinux | pt-BR | https://diolinux.com.br/feed |
| InfoQ Brasil | pt-BR | https://www.infoq.com/br/feed |
| Swift.org Blog | en | https://www.swift.org/atom.xml |
| Apple Developer News | en | https://developer.apple.com/news/rss/news.rss |
| GitHub Blog | en | https://github.blog/feed/ |
| Hacker News | en | https://hnrss.org/frontpage |

The suggestions are public addresses checked on 2026-10-24. The names are the titles of the feeds themselves, and Tably does not say it has a partnership with any of them.

## Tests

- **Swift Testing:**
  - `FeedParserTests` (RSS, Atom, dates, `content:encoded`, malformed feed);
  - `FeedDiscoveryTests`;
  - `HTMLMarkdownTests`;
  - `SourcesModelTests` (merge and sort, free limit, Pro with no limit, remove, offline with cache);
  - `AddSourceModelTests` (invalid address, site without a feed, duplicate, OPML);
  - `NavigationTests` (the article route opens beside).
- **Interface:** `SourcesTests` (add a suggestion, see the articles, open an article and go back), with screenshots in light and in dark AX3.
