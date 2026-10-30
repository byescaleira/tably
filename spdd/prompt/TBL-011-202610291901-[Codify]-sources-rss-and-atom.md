# Fontes RSS e Atom ao lado do TabNews (Codify)

## Requirements

Quem lê o TabNews também segue blogs, newsletters e sites que não estão nele. As Fontes deixam a pessoa colar o endereço de um site ou de um feed (o app acha o RSS ou o Atom sozinho), escolher uma de 8 sugestões ou importar um arquivo OPML de outro leitor, e ler os artigos de todas as fontes juntas, do mais novo ao mais antigo, no mesmo leitor dos posts. O TabNews continua sendo a parte principal: as Fontes são a base de apoio, ficam na aba Feed, trocam com o TabNews pelo menu do título e entram no Início e no Em alta. É grátis até 3 fontes; o Tably Pro não tem limite. Este canvas registra o código de 2026-10-29 como ele é. Fora do escopo: o leitor de markdown em si (TBL-003), o paywall (TBL-013), o Em alta (TBL-012) e o sincronismo do banco pelo iCloud (TBL-002).

Definição de pronto:

- **Given** o site `https://blog.example.com` cujo feed descoberto é `https://blog.example.com/feed` (título "Blog", artigos de -100 s e -300 s) e outro feed "News" (artigo de -200 s) **When** a pessoa adiciona o site e depois o feed do News **Then** a fonte criada tem o feed descoberto e o título "Blog", a lista junta os artigos do mais novo ao mais antigo como "Blog 0", "News 0", "Blog 1" e `latest(1)` devolve só "Blog 0" (`SourceLibraryTests.addsASourceFoundFromItsSiteAndMergesArticlesByDate`).
- **Given** o feed `https://blog.example.com/feed` já na lista **When** a pessoa adiciona `http://www.blog.example.com/feed/` **Then** o erro é `sourceExists`, "This source is already in your list."; **When** adiciona um endereço sem feed (`https://empty.example.com`) **Then** o erro é `noFeedFound`, "This address has no RSS or Atom feed. Try the feed's own address." (`SourceLibraryTests.refusesDuplicatesAndAddressesWithoutAFeed`).
- **Given** 3 fontes na lista (`SourceLibrary.freeLimit`) **When** `canAdd(isPro:)` roda **Then** é falso sem Pro e verdadeiro com Pro (`SourceLibraryTests.freeHasALimitAndProDoesNot`). Na interface, o `+` do limite abre o paywall com o valor "Requires Tably Pro", e a folha de adicionar diz "Free includes 3 sources. Tably Pro has no limit." com o campo e os botões desligados (`AddSourceModel.limitText`, sem teste: lacuna).
- **Given** o texto digitado " tecnoblog.net " **When** o app monta o endereço **Then** vira `https://tecnoblog.net`; "not a site" e "localhost" não viram endereço (`SourceLibraryTests.addressesBecomeURLs`).
- **Given** o campo "Website or feed address" com "blog.example.com" e um feed legível **When** a pessoa toca "Add" **Then** a fonte entra, o campo esvazia e `didAdd` fica verdadeiro; **Given** "nothing.example.com" sem feed **Then** `error` é `noFeedFound` e `didAdd` continua falso (`AddSourceModelTests.submittingAnAddressAddsTheSourceAndClearsTheField` e `aSiteWithoutAFeedShowsTheError`).
- **Given** a lista de "Suggestions" (8 feeds: Tecnoblog, Canaltech, Diolinux e InfoQ Brasil em pt-BR; Swift.org Blog, Apple Developer News, GitHub Blog e Hacker News em inglês) **When** a pessoa toca "Add" na primeira **Then** ela vira "added" (check e "… added" para o VoiceOver) e não pode ser adicionada de novo (`AddSourceModelTests.suggestionsAddWithOneTapAndShowAsAdded`; a lista de 8 não tem teste).
- **Given** um arquivo OPML com 5 feeds e nenhuma fonte, sem Pro **When** a pessoa toca "Import OPML" **Then** entram 3 fontes, o resultado é "3 sources added. 2 left out." e `canAddMore` fica falso; **Given** um OPML sem nenhum `outline` com `xmlUrl` **Then** o erro é `noFeedFound` (`AddSourceModelTests.opmlImportsUpToTheFreeLimit` e `anOPMLWithoutFeedsIsAnError`).
- **Given** uma fonte com feed em cache e a rede caída (`offline`) **When** a lista atualiza **Then** os artigos do cache continuam (1 artigo) e não há falha; **When** a pessoa remove a fonte **Then** os artigos somem e a lista fica vazia (`SourceLibraryTests.refreshKeepsTheCacheWhenOfflineAndRemovingForgetsTheSource`).
- **Given** todas as fontes falharam e não há nenhum artigo **When** a lista atualiza **Then** `failure` é `offline` e a tela mostra "No connection" com "Try Again" (`SourceLibraryTests.everySourceFailingWithoutArticlesIsAFailure`; os textos da tela não têm teste).
- **Given** a atualização cancelada (a pessoa saiu da tela) **When** `refreshIfStale` roda duas vezes **Then** não há falha registrada e o leitor é chamado 2 vezes, porque o cancelamento não conta como atualizado (`SourceLibraryTests.aCancelledRefreshIsNotAFailureAndRunsAgain`).
- **Given** dois feeds do mesmo site com o mesmo artigo (mesmo link) **When** a lista junta **Then** o artigo aparece uma vez (`SourceLibraryTests.theSameArticleFromTwoFeedsShowsOnce`).
- **Given** `https://WWW.Example.com/Feed/` **When** a identidade da fonte é calculada **Then** vale `example.com/Feed` (host em minúsculas e sem `www.`, caminho com a caixa original e sem barra final) e `http://example.com/feed?x=1` vale `example.com/feed?x=1` (`SourceLibraryTests.sourceIdentityKeepsThePathCase`).
- **Given** um feed RSS com `content:encoded`, `dc:creator` e `pubDate` de 23 Oct 2026 10:00 +0000 **When** é lido **Then** o título da fonte é "Example Blog", o artigo "Hello & welcome" tem id "post-1", autor "Ana", resumo "A short summary .", data 1 792 749 600 e conteúdo "## Intro" seguido de "Body with [a link](https://blog.example.com/x)." (`FeedParserTests.readsAnRSSFeedWithContentAndAuthors`).
- **Given** um feed Atom com `<author><name>` **When** é lido **Then** o autor é "The Swift Team", o link é o `href` da entrada e, sem conteúdo, o conteúdo recebe o resumo "What changed." (`FeedParserTests.readsAnAtomFeed`); um `<source>` dentro da entrada de agregador não troca o título nem o id da entrada (`anAtomSourceDoesNotReplaceTheEntry`); conteúdo `type="xhtml"` vira "One **bold** word." (`xhtmlContentKeepsItsMarkup`).
- **Given** uma página HTML ou um feed truncado **When** é lido como feed **Then** HTML não é feed (`nil`) e o feed quebrado devolve nenhum artigo (`FeedParserTests.htmlIsNotAFeed` e `aBrokenFeedIsNotAFeed`).
- **Given** a página `https://site.example.com/post` com `<link rel="alternate" type="application/rss+xml" href="/feed.xml">` **When** o app procura o feed **Then** acha `https://site.example.com/feed.xml`; **Given** nenhum `<link>` **Then** tenta, a partir da raiz do site e nesta ordem, `feed`, `rss`, `feed.xml`, `rss.xml`, `atom.xml` e `index.xml` (`FeedParserTests.discoversFeedLinksInAPage` e `commonFeedPathsComeFromTheSiteRootInOrder`).
- **Given** um feed `http://site.example.com/feed` **When** o app baixa **Then** pede `https://site.example.com/feed` (`FeedParserTests.plainHTTPFeedsAreReadOverHTTPS`).
- **Given** HTML com parágrafo, lista, bloco de código, citação, imagem e `<script>` **When** vira markdown **Then** saem "One — *two*", "- a" e "- b", o bloco entre cercas, "> quote", "![A](https://img.example.com/a.png)" e nada do script; texto como `5 * 3 <tag> and_name #1` sai com escapes (`FeedParserTests.htmlBecomesMarkdown` e `htmlTextIsEscapedAndSelfClosingScriptsSkipNothing`).
- **Given** datas como "Fri, 23 Oct 2026 10:00:00 GMT", "2026-10-20T12:00:00.123Z" e "2026-10-20" **When** o app lê **Then** todas viram data e "someday" vira nada (`FeedParserTests.datesInTheUsualFeedFormats`).
- **Given** o Feed no iPad largo **When** a pessoa abre um artigo **Then** ele abre ao lado da lista (`NavigationTests.anArticleFromASourceReadsBesideTheList`); **Given** a pessoa escolheu "Sources" no menu do título **When** o app abre de novo **Then** o Feed volta em Fontes, e o "See All" do Início leva direto a Feed › Fontes (`NavigationTests.theFeedRemembersTabNewsOrSourcesAndHomeOpensSources`).
- **Given** a lista de fontes vazia (`-tably.developer.emptySources YES`) **When** a pessoa toca "Add Swift.org Blog" **Then** aparece "Swift.org Blog added", e depois de "Done" o artigo aparece na lista e abre com a barra "Swift.org"; **Given** o Feed em TabNews **When** a pessoa toca o título e escolhe "Sources" **Then** a tela mostra "Add Source" e o título passa a "Sources" (`SourcesTests.testAddingASuggestionShowsItsArticles` e `testTheTitleMenuSwitchesBetweenTabNewsAndSources`, interface).
- **Given** um artigo cujo feed só traz resumo **When** a pessoa o abre **Then** a tela mostra o resumo, o aviso "This source shares only a summary. The full article is on the website." e "Open Website"; o link só é aceito com `http` ou `https` (`ArticleModel`, sem teste: lacuna).
- **Given** a Apple TV **When** a pessoa abre Fontes **Then** lê a lista e os artigos, o vazio diz "Add sources on iPhone, iPad or Mac." e não há `+`, "Manage Sources" nem importar (sem teste: lacuna).

## Entities

```mermaid
classDiagram
  class Source {
    String title
    URL feedURL
    URL siteURL
    Date addedAt
    String id
    id(of URL) String
  }
  class SourceArticle {
    String id
    String sourceID
    String sourceTitle
    String title
    URL link
    String author
    Date publishedAt
    String summary
    String content
    String key
  }
  class SourceFeed {
    String title
    URL siteURL
    SourceArticle[] articles
    Date fetchedAt
  }
  class SourceSuggestion {
    String title
    URL feedURL
    String language
  }
  class OPML {
    feedURLs(in Data) URL[]
  }
  class SourceStore {
    sources() Source[]
    saveSource(Source)
    removeSource(String)
  }
  class SourceReader {
    feed(of Source) SourceFeed
    cachedFeed(of Source) SourceFeed
    discover(URL) feedURL and SourceFeed
  }
  class SourceLibrary {
    freeLimit 3
    staleInterval 900
    articleLimit 200
    Source[] sources
    SourceArticle[] articles
    TablyError[] failures
    load()
    refresh()
    refreshIfStale()
    add(URL) Source
    remove(Source)
    canAdd(isPro) Bool
    url(from String) URL
  }
  class SourcesModel
  class AddSourceModel
  class ManageSourcesModel
  class ArticleModel
  class FeedKind {
    tabNews
    sources
  }
  class FeedParser
  class FeedDiscovery
  class HTMLMarkdown
  class NetworkSourceReader
  class SourceEntity {
    String key
    Data payload
    Date addedAt
  }
  SourceFeed --> SourceArticle
  SourceLibrary --> SourceStore
  SourceLibrary --> SourceReader
  SourceLibrary --> Source
  SourcesModel --> SourceLibrary
  AddSourceModel --> SourceLibrary
  AddSourceModel --> SourceSuggestion
  AddSourceModel ..> OPML
  ManageSourcesModel --> SourceLibrary
  ArticleModel --> SourceArticle
  NetworkSourceReader ..|> SourceReader
  NetworkSourceReader --> FeedParser
  NetworkSourceReader --> FeedDiscovery
  FeedParser --> HTMLMarkdown
  SourceEntity ..> Source : payload JSON
```

- **`Source`, `SourceArticle`, `SourceFeed`, `SourceSuggestion`, `SourceStore`, `SourceReader`, `OPML`, `MemorySourceStore` e `MemorySourceReader`:** `TablyDomain/Sources`. `Source.id` é derivado do endereço do feed (host sem `www.`, sem esquema, caminho e query com a caixa original, sem barra final); `SourceArticle.key` é `sourceID#id` e é a identidade nas listas.
- **`SourceLibrary`:** `FeatureCore/Sources`, `@MainActor @Observable`, estado da janela. Junta os artigos de todas as fontes (sem repetir chave nem link, ordenados por data, no máximo 200), guarda uma falha por fonte e decide `canAdd`.
- **`SourcesModel`, `AddSourceModel`, `ManageSourcesModel` e `ArticleModel`:** `FeatureSources`. Os dois últimos moram em `ArticleModel.swift`.
- **`FeedParser`, `FeedDiscovery`, `HTMLMarkdown`, `HTMLEntities` e `NetworkSourceReader`:** `TablyData/Sources`, internos ao target.
- **`SourceEntity`:** `@Model` da Biblioteca (`key`, `payload` JSON do `Source`, `addedAt`, todos com valor padrão). O esquema não muda. O último feed de cada fonte fica no `CacheStore` (tipo `source`, até 60 entradas, chave `source.<id>`).
- **`FeedKind`:** `FeatureCore/Navigation`, lembrado em `tably.feed.kind`.

## Approach

1. **Estratégia da solução:** o domínio define o contrato (`SourceStore`, `SourceReader`) e a `SourceLibrary` do `FeatureCore` concentra a regra (junção, limite, falhas, atualização) para o Feed, o Início e o Em alta lerem o mesmo estado, criado uma vez por janela em `TablyWindow`. O `TablyData` implementa o contrato com `URLSession`, `XMLParser` e um conversor de HTML para o markdown do Tably. As telas do `FeatureSources` só leem a biblioteca por três models finos. O `AppShell` monta o menu do título (`FeedKind`, `toolbarTitleMenu`; na TV, um botão de menu no topo) e as rotas `.sources` e `.article(SourceArticle)`, que leva o artigo inteiro porque o feed não tem endereço para buscar um artigo sozinho.
2. **Decisões** (histórico em `docs/decisions.md`, "24/10/2026: Fontes e a Busca em destaque" e "24/10/2026: revisões de Fontes"; decisões do usuário de 24/10/2026):
   - **Lugar:** Fontes ficam no Feed, trocando com o TabNews pelo menu do título; o controle segmentado da primeira versão saiu porque o usuário não gostou e ele ficava pequeno no Dynamic Type grande. Não há aba nova.
   - **Limite grátis de 3** (o número 3 foi o exemplo dado pelo usuário em "grátis até N"), sem limite no Pro; o OPML importa até o limite e diz quantas ficaram de fora. Escopo do Pro no ADR 0005 (2026-10-24).
   - **Apple TV só lê** (ADR 0004): lê fontes e artigos, não adiciona nem remove.
   - **Feeds `http://` são lidos por `https://`**, sem exceção de ATS; "Open Website" e Compartilhar só aceitam http e https; links `javascript:` são descartados na conversão.
   - **Refresh cancelado não é falha:** o leitor devolve `CancellationError`, o resultado é descartado e a próxima abertura tenta de novo; a fonte nova entra no cache ao ser descoberta.
   - **Um artigo aparece uma vez**, mesmo com dois feeds do mesmo site; a lista junta é recalculada quando fontes ou feeds mudam, não a cada desenho.
   - **Descoberta:** tenta ler o próprio endereço como feed; se não for, procura `<link rel="alternate">` no HTML; sem link, tenta os caminhos comuns ao mesmo tempo e vence o primeiro da lista que responder. O OPML importa em lotes de 4, respeitando o limite.
   - **Sugestões** são 8 endereços públicos verificados em 24/10/2026, sem sugerir parceria.
   - **Identidade azul céu** (ADR 0009, 2026-10-24): o ícone de rádio e os destaques usam o `appTint`; o check de "added" usa `Color.retroOlive`.
   - ADR próprio: não precisa; a regra de Fontes grátis até 3 está no ADR 0005.
3. **Tratamento de erros:**
   - Rede caída (`notConnectedToInternet`, `networkConnectionLost` ou `timedOut`) vira `offline`; ao atualizar, o leitor devolve o feed em cache quando existe.
   - Resposta fora de 200 a 299, XML ilegível ou erro desconhecido vira `unreadableFeed`, "Couldn't read this feed. Check the address and try again."
   - Sem feed no endereço: `noFeedFound`. Fonte repetida: `sourceExists`.
   - Falha só vira tela de erro quando todas as fontes falharam e não há artigo; falha parcial aparece em "Manage Sources" como "host · Couldn't update".
   - Arquivo OPML ilegível ou sem feeds: `noFeedFound`. Erros de adicionar aparecem num alerta (`errorAlert`).
   - O VoiceOver anuncia "<fonte> added" ou o resultado da importação.
4. **Riscos:**
   - Feeds malformados ou gigantes: o parser aceita um feed truncado se leu entradas, resume em 280 caracteres e a lista guarda no máximo 200 artigos; sem teste de carga.
   - Os 8 endereços sugeridos podem mudar ou sumir; nenhum teste os valida.
   - HTML arbitrário de terceiros vira markdown e imagens remotas: scripts, estilos, `head`, `iframe` e `noscript` são descartados, mas o que o leitor de markdown baixa de imagens é decisão do TBL-003.
5. **Known divergences:**
   - **Fonte arredondada:** `.fontDesign(.rounded)` em `SourcesScreen`, `AddSourceScreen`, `ManageSourcesScreen` e `ArticleScreen`, contra a regra 5 da constituição; coberta pela exceção `display-font` do ADR 0010 até a fase B.
   - **Cópias de peças do byescaleira-kit** usadas aqui: `EmptyStateView` (vazio com exemplo), `ModelHost`, `FlowLayout` do design system e as peças de linha (`IconRow`, `SymbolBadge`). Saem na fase B.
   - **Lógica na view:** `SourcesEmptyState` decide em `canAdd` por plataforma e `SourcesToolbar` e `ManageSourcesScreen` decidem entre `sources.add()` e `pro.present()` dentro do `body`; `ArticleWebsite` ramifica por `os(tvOS)`.
   - **Nomes e arquivos fora do padrão:** `ManageSourcesModel` mora em `ArticleModel.swift`; `FeedDiscovery` mora em `NetworkSourceReader.swift`; `FeedDate` e `String.trimmed` moram em `FeedParser.swift`.
   - **Spec e código em conflito, vale o código:** `sources.md` cita `SourcesModelTests`, `FeedDiscoveryTests` e `HTMLMarkdownTests`, que não existem: a regra de junção, limite e atualização está em `SourceLibraryTests`, e a descoberta e o HTML estão em `FeedParserTests`. A spec diz que `SourcesModel` junta e ordena os artigos; quem faz isso é a `SourceLibrary`.
   - **Silenciados não valem no Início:** `SourcesModel.articles` filtra pelos termos silenciados do lugar Fontes, mas a seção "From Your Sources" do Início usa `SourceLibrary.latest(3)` sem filtro. Sem teste e sem decisão registrada.
   - **Lacunas sem teste:** `SourcesModel` (filtro de silenciados, vazio, falha, carregando), `ManageSourcesModel` (texto "host · N articles" e "Couldn't update", remover), `ArticleModel` (byline, filtro de esquema do link, documento nulo), `NetworkSourceReader.feed`, `discover` e `get` (só `secure` e `FeedDiscovery` têm teste), `LibraryDatabase+Sources` (remoção de entidades duplicadas), o limite de 60 entradas do cache de fontes, `OPML.feedURLs` direto (só via `AddSourceModel`), `AddSourceModel.importFile` e `cancel`, a seção do Início, os 8 endereços sugeridos e o comportamento na Apple TV.

## Structure

Targets e arquivos reais (dependências: `FeatureSources` → `TablyDomain`, `TablyDesignSystem`, `TablyMarkdown`, `FeatureCore`; `TablyData` → `TablyDomain`, `TablyAPI`):

- **`TablyKit/Sources/TablyDomain/Sources`:** `Source.swift` (`Source`, `SourceArticle`, `SourceFeed`, `SourceStore`, `SourceReader`, `MemorySourceStore`, `MemorySourceReader`) e `OPML.swift` (`OPML`, `SourceSuggestion`). Erros em `TablyError.swift` (`noFeedFound`, `unreadableFeed`, `sourceExists`).
- **`TablyKit/Sources/TablyData`**
  - `Sources/FeedParser.swift` (`FeedParser`, `FeedEntry`, `FeedDate`), `HTMLMarkdown.swift` (`HTMLMarkdown`, `HTMLEntities`), `NetworkSourceReader.swift` (`FeedDiscovery`, `NetworkSourceReader`).
  - `Library/LibraryDatabase+Sources.swift` (o `LibraryDatabase` implementa `SourceStore`) e `Library/LibraryEntities.swift` (`SourceEntity`).
  - `Cache/CacheStore.swift` (tipo `source`, limite 60) e `TablyDatabase.swift` (monta o leitor e a fonte de dados; `-tably.developer.emptySources` em Debug).
- **`TablyKit/Sources/FeatureCore`:** `Sources/SourceLibrary.swift`, `Sources/SourceArticleRow.swift` (`SourceArticleSummary`, `SourceArticleRow`, `SourceArticleLink`), `Navigation/FeedKind.swift`, `Navigation/TablyNavigation.swift` (`feedKind`, `showSources()`), `Navigation/Route.swift` (`.sources`, `.article`), `Store/ProAccess.swift` e `ProShowcase.swift` (o portão, `ProShowcase.sources`).
- **`TablyKit/Sources/FeatureSources`:** `SourcesModel.swift`, `SourcesScreen.swift`, `AddSourceModel.swift`, `AddSourceScreen.swift`, `ManageSourcesScreen.swift`, `ArticleModel.swift` (`ArticleModel`, `ManageSourcesModel`), `ArticleScreen.swift`.
- **`TablyKit/Sources/AppShell`:** `FeedSwitch.swift` (menu do título) e `SectionScreen.swift` (`SectionModels` cria o `SourcesModel`, acima da forma da seção, desde a TBL-021), `RouteScreen.swift` (`.sources`, `.article`), `TablyWindow.swift` (`SourceLibrary`), `ProGate.swift`.
- **`TablyKit/Sources/FeatureHome`:** `HomeScreen.swift` (`HomeSourcesSection`), `HomeModel.swift` (`sourcesCount` = 3) e `HomeModel+Text.swift` ("From Your Sources").
- **Testes:** `Tests/FeatureSourcesTests/SourceLibraryTests.swift` e `AddSourceModelTests.swift`, `Tests/TablyDataTests/FeedParserTests.swift`, `Tests/FeatureCoreTests/NavigationTests.swift`; interface em `Tably/TablyUITests/SourcesTests.swift`.

## Operations

Das folhas para cima. O código já existe; cada passo descreve o que o arquivo faz e como se verifica.

1. **Identidade e contrato (`Source`, `SourceArticle`, `SourceFeed`, `SourceStore`, `SourceReader`):** `Source.id(of:)` normaliza o endereço; `SourceArticle.key` junta fonte e id; `MemorySourceStore` e `MemorySourceReader` servem os testes. Verificação: `scripts/test.sh --affected` (`SourceLibraryTests.sourceIdentityKeepsThePathCase`).
2. **OPML e sugestões (`OPML.feedURLs`, `SourceSuggestion.all`):** lê os `outline` com `xmlUrl` (também `xmlurl`) que começam com `http`, sem repetir fonte; a lista tem 8 sugestões, com idioma `pt-BR` ou `en`. Verificação: `AddSourceModelTests.opmlImportsUpToTheFreeLimit`.
3. **Conversão de HTML (`HTMLMarkdown`, `HTMLEntities`):** converte parágrafos, títulos, ênfase, links, listas, citações, código, imagens e linhas horizontais em markdown, escapa o texto, resolve endereços relativos e descarta scripts, estilos, `head`, `iframe`, `noscript` e links `javascript:`. Verificação: `FeedParserTests.htmlBecomesMarkdown`.
4. **Leitura do feed (`FeedParser.parse`, `FeedDate.parse`):** lê RSS 2.0 e Atom com `XMLParser`, aceita `content:encoded`, `dc:creator`, `<author><name>`, XHTML embutido e várias datas; o título cai para o host se vazio; o resumo corta em 280 caracteres; entradas sem id (`guid`/`id`/link/título) ou sem título são ignoradas. Depende de: 3. Verificação: `FeedParserTests`.
5. **Descoberta e download (`FeedDiscovery`, `NetworkSourceReader`):** `get` pede com `Accept` de feed e HTML, tempo limite de 20 s, `http` vira `https`, status fora de 2xx é `unreadableFeed` e queda de rede é `offline`; `feed(of:)` baixa, grava no `CacheStore` e, offline, devolve o cache; `discover` tenta o endereço, depois os `<link>` e depois os caminhos comuns em paralelo. Depende de: 4. Verificação: `FeedParserTests.discoversFeedLinksInAPage`, `commonFeedPathsComeFromTheSiteRootInOrder` e `plainHTTPFeedsAreReadOverHTTPS`; o resto sem teste.
6. **Armazenamento (`LibraryDatabase+Sources`, `SourceEntity`):** lista ordenada por `addedAt` sem chaves repetidas; salvar apaga entidades extras da mesma chave e atualiza o `payload`; remover apaga por chave. No Pro, a Biblioteca sincroniza pelo iCloud, e as fontes vão junto. Verificação: sem teste direto.
7. **Biblioteca de fontes (`SourceLibrary`):** `load` lê as fontes e os caches; `refresh` baixa todas em paralelo, grava feed ou falha por fonte e ignora cancelados; `refreshIfStale` espera 900 s; `add` recusa repetida, descobre, recusa de novo pelo feed achado e salva; `remove` limpa feed e falha; `articles` junta, deduplica por chave e link, ordena e corta em 200. Depende de: 1. Verificação: `SourceLibraryTests`.
8. **Models da feature:** `SourcesModel` (artigos filtrados pelos silenciados do lugar Fontes, estados vazio, carregando e falha, `canAdd`, exemplos de carregamento), `AddSourceModel` (endereço, `submit`, sugestões, importação em lotes de 4 respeitando o limite, anúncios) e `ManageSourcesModel`, `ArticleModel` (documento markdown, byline, link seguro). Depende de: 7. Verificação: `AddSourceModelTests`.
9. **Telas:** `SourcesScreen` (vazio com exemplo, falha, lista, atualizar ao puxar e com ⌘R, `+` e "Manage Sources" na barra), `AddSourceScreen` (campo, sugestões, importar, convite do Pro no limite), `ManageSourcesScreen` (remover por deslizar, menu e ação de acessibilidade), `ArticleScreen` (cabeçalho, markdown ou resumo, "Open Website", compartilhar). Depende de: 8. Verificação: `SourcesTests` (interface) e `scripts/build.sh Debug ios`.
10. **Integração:** `SectionModels` cria o `SourcesModel` e `FeedSwitch` troca TabNews e Fontes pelo `FeedKind`; `RouteScreen` abre `.sources` e `.article`; o Início mostra "From Your Sources" com os 3 mais novos e "See All"; o Em alta lê `SourceLibrary.articles` (TBL-012). Depende de: 9. Verificação: `NavigationTests`.
11. **Textos:** chaves no `Localizable.xcstrings`, nos 10 idiomas `translated`. Verificação: `scripts/strings.sh`.

## Norms

- **Constituição, regra 3 (arquitetura):** o estado compartilhado mora no `FeatureCore` (`SourceLibrary`) e o `FeatureSources` não importa outra feature; navegação pela `Route`; models `@MainActor @Observable` por `@Environment(Tipo.self)`; o `ModelHost` cria o model da tela.
- **Regra 4 (código):** zero comentários, zero warnings, Swift Testing para a lógica; as classes de teste usam reader e store em memória; tokens do `TablyDesignSystem`.
- **Regra 5 (design):** Feed com menu no título (sem controle segmentado), toolbar sem `.fill` (`list.bullet` e `plus`), barras só com `ProgressBar`, estados vazio e de erro com animação (`FailureStateView`), layout adaptativo (artigo ao lado no iPad e no Mac), Reduzir movimento respeitado, Apple TV só lê.
- **Regra 6 (textos):** textos em inglês no código, `Text("Key")` nas telas e `String(appLocalized:)` nos models, 10 idiomas `translated`, plurais por variação ("\(count) articles"). Os nomes das sugestões são os títulos dos próprios feeds.
- **Acessibilidade:** "Loading articles" durante a carga; o botão "Add" da sugestão é grande e neutro (contraste) e o progresso diz "Adding <fonte>"; o VoiceOver anuncia a fonte adicionada; o `+` desligado no limite explica "Requires Tably Pro"; alvos de 44 pt.
- **Regra 7 (verificação):** `scripts/test.sh --affected` e `scripts/build.sh Debug ios` antes de cada commit.
- **Regra 11 (fiscalização):** a exceção `display-font` do ADR 0010 cobre a fonte arredondada; nenhuma exceção nova.

## Safeguards

- **Funcional:**
  - Sem Pro, a lista nunca passa de 3 fontes (`SourceLibrary.freeLimit`), nem por sugestão nem por OPML; o OPML para quando a folha fecha e conta as que ficaram de fora.
  - Uma fonte nunca entra duas vezes: a identidade ignora `www.`, esquema, caixa do host e barra final, e a checagem olha o endereço digitado e o feed descoberto.
  - Um artigo nunca aparece duas vezes na lista, e a lista tem no máximo 200 artigos.
  - Atualização cancelada nunca vira falha nem marca a lista como atualizada.
  - Ao perder o Pro, as fontes além de 3 continuam sendo lidas; só adicionar novas pede o Pro.
  - Remover uma fonte apaga a fonte e o feed dela da memória e do armazenamento da Biblioteca.
- **Desempenho:**
  - Tempo limite de 20 s por pedido; atualização em paralelo; descoberta em paralelo; importação em lotes de 4.
  - A lista só atualiza sozinha depois de 900 s; o resumo de cada artigo tem no máximo 280 caracteres.
  - O cache guarda o último feed de cada fonte, até 60 entradas, para ler sem rede.
  - A lista junta é recalculada só quando fontes ou feeds mudam, não a cada desenho.
- **Segurança e privacidade:**
  - A lista de fontes e os feeds baixados ficam no aparelho e, no Pro, no iCloud da própria pessoa; nada passa por servidor do Tably e o rótulo de privacidade continua "Data Not Collected".
  - O app só baixa o endereço que a pessoa adicionou (ou o descoberto a partir dele) e as imagens do artigo que o leitor renderiza; nunca envia dado da pessoa nesses pedidos.
  - Nenhum feed é lido por `http` puro; "Open Website" e Compartilhar só aceitam `http` e `https`; links `javascript:` e conteúdo de `script`, `style`, `iframe` e `noscript` nunca chegam ao markdown.
  - O texto do HTML é escapado antes de virar markdown.
  - As sugestões não dizem que há parceria com nenhum feed.
- **Integração e compatibilidade:**
  - Chaves de `UserDefaults`: `tably.feed.kind` (`tabNews` ou `sources`) e, só em Debug, `tably.developer.emptySources`. Renomear o valor de `FeedKind` **QUEBRA** a escolha lembrada.
  - Dados: `SourceEntity` (`key`, `payload` JSON do `Source`, `addedAt`) na Biblioteca sincronizada; o `payload` é o `Source` codificado, então campo novo em `Source` precisa de valor padrão para versões antigas lerem. O cache usa a chave `source.<id>` no tipo `source`.
  - Deep links: não há link próprio para Fontes; `tably://feed` abre o Feed na escolha lembrada.
  - Chaves de texto: "Sources", "Add Source", "Manage Sources", "Website or feed address", "Add", "Suggestions", "Import OPML", "Open Website", "From Your Sources", "See All", "Free includes \(n) sources. Tably Pro has no limit." e os erros de `TablyError`; mudar o texto-fonte invalida a tradução já feita.
  - Rotas: `Route.sources` e `Route.article(SourceArticle)` abrem ao lado na coluna larga.
  - Os 8 endereços sugeridos são contrato com terceiros; trocar um exige verificar o feed.
- **Fora do escopo:** busca dentro das fontes; marcar artigo como lido; notificações de artigo novo; pastas ou categorias de fontes; exportar OPML; autenticação em feeds; adicionar ou remover fonte na Apple TV; corrigir qualquer divergência listada em Approach.
