# Em alta: nuvem de temas na aba Search (Codify)

## Requirements

O TabNews não tem tags nem busca na API, então quem abre o Tably não vê o que a comunidade está discutindo. A aba Search mostra a tela "Trending": uma nuvem de palavras com os temas mais relevantes do momento, em tamanho proporcional à relevância, montada no aparelho a partir dos posts do TabNews e dos artigos das Fontes que a pessoa segue. Tocar num tema abre a lista dos posts e artigos dele. Um menu na barra troca o período entre "24 Hours", "7 Days" (padrão) e "30 Days", e a escolha fica lembrada. Os temas conhecidos ganham um SF Symbol antes da palavra. Este canvas registra o código de 2026-10-29 como ele é. Fora do escopo: a busca por texto (continua no backlog), o leitor de posts e artigos (TBL-004, TBL-011), os filtros e o Pro (TBL-013) e a Biblioteca (TBL-007).

Definição de pronto:

- **Given** o título "Como criei uma API com IA para o Linux" **When** os termos são extraídos **Then** saem `api`, `ia` e `linux`, e nenhum de `como`, `criei`, `uma`, `com`, `para`, `o` (`TopicTests.titlesKeepNamesAndAcronymsAndDropCommonWords`).
- **Given** "Construindo um projeto Open Source com Claude Code" **When** os termos são extraídos **Then** saem `opensource` e `claudecode` como um termo só, e não saem `open` nem `construindo` (`TopicTests.knownPhrasesStayTogetherAndGerundsLeave`); **Given** "Devs code review e backends" **Then** `vscode` e `backend` não saem, porque as expressões só casam em palavra inteira (`TopicTests.phrasesMatchOnlyWholeWords`).
- **Given** "Segurança" e "seguranca" **When** a chave é calculada **Then** as duas são iguais e "IA" vira `ia` (`TopicTests.keysIgnoreCaseAndAccents`).
- **Given** um post com 0 tabcoins e 0 comentários **When** o peso é calculado **Then** vale 1; com 20 tabcoins e 5 comentários o peso é maior que 1; com 400 tabcoins e 5 comentários é menor que o dobro do anterior; e tabcoins negativos contam como 0 (`TopicTests.weightGrowsSlowlyWithTabcoinsAndComments`).
- **Given** três documentos ("swift linux" de peso 3, "swift rust" de peso 1, "linux swift swift" de peso 1) **When** o ranking roda **Then** os temas são `swift` (relevância 5, em 3 itens) e `linux`, nesta ordem, `linux` casa os itens 1 e 3 e `rust` fica de fora por aparecer em 1 item só (`TopicTests.topicsNeedTwoItemsAndSortByRelevance`).
- **Given** "Containers", "container" e "container" em 3 documentos **When** o ranking roda **Then** sai um tema só, `container`, com título "container" e 3 itens (`TopicTests.pluralsJoinTheirSingularAndTheCommonFormIsShown`).
- **Given** 2 documentos com 60 termos distintos cada **When** o ranking roda **Then** saem no máximo 40 temas (`TopicRanking.limit`) (`TopicTests.atMostFortyTopics`).
- **Given** três temas de relevância 10, 1,5625 e 1 e o intervalo de 1 a 2 **When** a escala é calculada **Then** valem 2, 1,125 (com folga de 0,0001) e 1, porque a relevância normalizada é elevada a 0,75 (`TopicTests.sizeGrowsFasterAtTheTop`).
- **Given** o período de 24 horas e um feed com posts de 1 h (10 tabcoins), 5 h, 20 h e 30 h na página 1 e 2, e de 40 h na página 3 **When** a nuvem carrega **Then** o app pede só as páginas 1 e 2, nenhuma pelo cache de páginas do Feed, 3 posts entram, o primeiro tema é `swift` e os itens do tema vêm "post:1" e "post:2" (`TrendingTests.collectsPagesUntilThePeriodStartsAndRanksTopics`).
- **Given** o artigo "Kubernetes" de uma fonte seguida e o post "Kubernetes" **When** a nuvem de 7 dias carrega **Then** `articleCount` é 1 e o tema `kubernetes` tem 2 itens (`TrendingTests.sourcesArticlesJoinTheTopics`).
- **Given** o cache de 7 dias com 2 posts "Swift" e a rede caída **When** a nuvem carrega **Then** o tema `swift` aparece e não há falha; **Given** o período de 24 horas sem cache **Then** a falha é `offline` (`TrendingTests.offlineShowsTheSavedTopicsAndFailsOnlyWithout`).
- **Given** um aparelho sem escolha anterior **When** o model abre **Then** o período é `week`; **When** a pessoa escolhe `month` **Then** um novo model lê `month` (chave `tably.trending.period`); o tema "IA" com 4 itens vira o rótulo "IA, in 4 posts" e a referência `TopicReference(key: "ia", title: "IA", period: .month)` (`TrendingTests.thePeriodIsRememberedAndOpensTheTopic`).
- **Given** a nuvem **When** a cor e o peso são escolhidos **Then** os 5 primeiros temas (`highlightedCount`) ficam na cor do app e os outros em primário, escalas acima de 1,8 pesam 3 (negrito), acima de 1,3 pesam 2 (seminegrito) e o resto 1, e o maior tema fica no centro da ordem de exibição; nos tamanhos de acessibilidade a ordem é a da relevância (`TrendingTests.theTopTopicsAreHighlightedAndBiggerOnesHeavier`).
- **Given** as chaves `ia`, `machinelearning`, `google`, `apple`, `github`, `swift`, `python`, `opensource`, `web`, `bancodedados`, `seguranca`, `aws`, `docker`, `servidor`, `linux` e `android` **When** o símbolo é buscado **Then** saem `sparkles`, `brain`, `building.2`, `apple.logo`, `arrow.triangle.branch`, `swift`, `chevron.left.forwardslash.chevron.right` (duas vezes), `globe`, `cylinder.split.1x2`, `lock.shield`, `cloud`, `shippingbox`, `server.rack`, `terminal` e `iphone` (`TopicSymbolTests.mapsEachCategory`); "Segurança", "Next.js", "Banco de Dados", "Open-AI" e "C#" têm símbolo depois de normalizados, e "carreira", "meta", "app", "pix" e "" não têm (`normalizesTheKeyBeforeLookingUp` e `leavesUnknownAndAmbiguousTopicsWithoutSymbol`); cada chave aparece uma vez, já normalizada, e todo símbolo existe no sistema (`listsEachKeyOnceAndAlreadyNormalized` e `usesOnlySymbolsTheSystemHas`).
- **Given** a rede caída e nenhum cache do período **When** a nuvem abre **Then** a tela mostra "No connection", a mensagem do erro e "Try Again"; **Given** outro erro **Then** o título é "Couldn't load the trends"; **Given** poucos posts no período **Then** a tela mostra "No Trends Yet" e "Too few posts in this period. Try a longer one." (textos de `TrendingModel`, sem teste: lacuna).
- **Given** a nuvem carregada **When** a pessoa lê o rodapé **Then** ele diz "From N posts and M articles in the last 7 days." (ou "24 hours" e "30 days"), com " Saved <idade>." quando veio do cache (sem teste: lacuna).
- **Given** a Busca com a nuvem do período "7 Days" **When** a pessoa toca o menu "Period: 7 Days", escolhe "30 Days", toca num tema e abre o primeiro post **Then** a barra de navegação mostra o título do tema e a lista tem ao menos uma linha (`TrendingTests.testTheCloudOpensATopicAndItsPosts`, interface; depende do TabNews real).
- **Given** um tema aberto que saiu da nuvem do período **When** a lista abre **Then** a tela mostra "Nothing Here Now" e "This topic is no longer among the trends of this period."; **Given** a tela do tema com itens **Then** o cabeçalho diz "N posts · 7 Days" com o símbolo do tema (`TopicModel`, sem teste: lacuna).
- **Given** a pessoa com Pro e um tema na nuvem **When** toca e segura o tema e escolhe "Mute “IA”" **Then** o título do tema entra nos termos silenciados (mínimo de 2 letras) e some do Feed, do Início, do Em alta e das Fontes quando o lugar está ligado; **Given** a pessoa sem Pro **Then** a ação abre o paywall (`TrendingModel.mute`, `pro.perform`, sem teste: lacuna).

## Entities

```mermaid
classDiagram
  class TopicPeriod {
    day
    week
    month
    TimeInterval interval
    TimeInterval refreshInterval
    Int pageLimit
  }
  class Topic {
    String key
    String title
    Double relevance
    Int count
  }
  class TopicReference {
    String key
    String title
    TopicPeriod period
  }
  class TopicDocument {
    String id
    String text
    Double weight
  }
  class TopicExtractor {
    terms(in String) Term[]
    key(of String) String
  }
  class TopicRanking {
    limit 40
    minimumItems 2
    weight(tabcoins, comments) Double
    rank(documents) Result
    scale(of, in, range) Double
  }
  class TopicCache {
    publications(for period)
    save(publications, for period)
  }
  class TrendingState {
    pageSize 100
    snapshots
    failures
    loading
    load(period)
    refreshIfStale(period)
    failure(period) TablyError
  }
  class TrendingSnapshot {
    Topic[] topics
    Int postCount
    Int articleCount
    Date savedAt
    items(of key) TrendingItem[]
  }
  class TrendingItem {
    publication
    article
  }
  class TrendingModel {
    scaleRange 1.0 to 2.8
    accessibilityScaleRange 1.0 to 1.6
    highlightedCount 5
    TopicPeriod period
    arranged(isAccessibilitySize) Topic[]
    tier(of Topic) Tier
    mute(Topic)
  }
  class TopicModel {
    TopicReference topic
    TrendingItem[] items
    String header
  }
  class TopicSymbol {
    symbol(for key) String
  }
  TrendingState --> TopicCache
  TrendingState --> TrendingSnapshot
  TrendingSnapshot --> Topic
  TrendingSnapshot --> TrendingItem
  TrendingState ..> TopicRanking
  TopicRanking ..> TopicExtractor
  TopicRanking --> TopicDocument
  TrendingModel --> TrendingState
  TopicModel --> TrendingState
  TopicModel --> TopicReference
  TopicReference --> TopicPeriod
  TrendingModel ..> TopicSymbol
  TopicModel ..> TopicSymbol
```

- **`TopicPeriod`, `Topic`, `TopicReference`, `TopicDocument`, `TopicExtractor`, `TopicRanking`, `TopicCache` e `MemoryTopicCache`:** `TablyDomain/Topics`, puros e testáveis. `Topic.key` é o termo sem caixa nem acento; `Topic.title` é a forma mais frequente. O intervalo de atualização é 900 s para `day`, 1 800 s para `week` e 3 600 s para `month`; o limite de páginas é 3, 10 e 20.
- **`TrendingState`, `TrendingSnapshot`, `TrendingItem` e `TopicSymbol`:** `FeatureCore/Topics`. O estado é da janela (criado em `TablyWindow`) e é lido por `FeatureSearch` e pelo `AppShell`.
- **`TrendingModel` e `TopicModel`:** `FeatureSearch`, `@MainActor @Observable`, um por tela.
- **`CachedTopicCache`:** `TablyData/Cache`, grava os posts coletados de cada período no `CacheStore` (tipo `topics`, até 3 entradas, chave `topics.<período>`). Nenhum `@Model` novo e nenhum campo novo no SwiftData ou no iCloud.
- **`Route.topic(TopicReference)`:** `FeatureCore/Navigation`, abre ao lado na coluna larga, como os posts.

## Approach

1. **Estratégia da solução:** o domínio extrai termos e ranqueia, a `TrendingState` coleta os posts do TabNews pelo `PublicationRepository.feed(FeedQuery)` que já existe (sem rota nova), junta os artigos das Fontes (`SourceLibrary.articles`) e guarda um instantâneo por período; os models da busca só leem esse estado. A coleta e o ranking acontecem em segundo plano (`Task.detached`), e a nuvem mostra primeiro o cache do período, se houver, e troca pelo resultado novo quando ele chega.
2. **Decisões** (histórico em `docs/decisions.md`, "24/10/2026: Em alta (nuvem de temas)" e o pedido do usuário de 24/10/2026; ícones dos temas em 29/10/2026, `topics.md`):
   - **Os temas saem no aparelho**, porque o TabNews não tem tags nem busca: o `NLTagger` do NaturalLanguage separa substantivos, nomes próprios e siglas dos títulos (e do resumo dos artigos), e a relevância soma o peso de cada post: `1 + ln(1 + tabcoins positivos) + 0,5 · ln(1 + comentários)`; o artigo pesa 1; um termo conta uma vez por item; ficam até 40 temas, e cada um precisa de ao menos 2 itens.
   - **A coleta não passa pelo cache de páginas do Feed** (`FeedQuery.isCached = false`): 30 dias chegam a 20 páginas de 100 posts e expulsariam o cache que a pessoa usa sem rede. Cada período guarda os seus posts numa entrada própria.
   - **Nuvem com os maiores no centro:** em ordem de relevância a nuvem parecia uma lista em faixas; os termos alternam antes e depois do maior, e o VoiceOver segue a relevância (`accessibilitySortPriority`). A escala usa a relevância elevada a 0,75 porque a raiz deixava os tamanhos parecidos. Nos tamanhos de acessibilidade a escala vai de 1× a 1,6× e a ordem é a da relevância, para os mais relevantes não caírem fora da primeira tela.
   - **A aba continua "Search", com a lupa e o papel `.prominent`** (o usuário pediu a nuvem "na aba Busca"), e a tela se chama Trending. A diferença entre o nome da aba e o conteúdo ficou registrada como provisória até a busca por texto vir do backlog.
   - **Ícones dos temas** (29/10/2026): um dicionário curado de chaves para SF Symbols, em 15 categorias (IA, aprendizado de máquina, empresas, Apple, git, Swift, linguagens e código, web, bancos de dados, segurança, nuvem, containers, servidores, terminal e mobile). Palavras ambíguas ficam de fora ("meta", "app"). O ícone é decorativo e some nos tamanhos de acessibilidade.
   - **Apple TV só lê** (ADR 0004): lê a nuvem e o tema, com foco nos botões; o menu de período vira botão no topo do conteúdo; "Mute" não existe na TV.
   - **Identidade azul céu** (ADR 0009, 2026-10-24): os 5 primeiros temas usam o `appTint`; a cor nunca é o único sinal.
   - ADR próprio: não precisa; o método de extração é detalhe de implementação coberto pelos testes.
3. **Tratamento de erros:**
   - Falha na coleta só aparece quando o período não tem instantâneo (`failure(_:)` devolve nada se há cache ou resultado antigo); com cache, a nuvem mostra os temas salvos e o rodapé diz "Saved <idade>".
   - Cancelamento (a pessoa trocou de período ou saiu) é silencioso: não registra falha nem troca o instantâneo.
   - Falha que não é `TablyError` vira `onFetch`.
   - A atualização das Fontes roda junto da coleta do TabNews e não segura a nuvem: seu erro é ignorado.
   - Tema que saiu da nuvem abre "Nothing Here Now".
4. **Riscos:**
   - O `NLTagger` nem sempre classifica o português: a lista de stopwords, verbos comuns de título, terminações de gerúndio e formas verbais cobre o resto, e os testes cobrem só alguns casos. Palavras novas de uso comum aparecem como tema até entrarem na lista.
   - Trinta dias custam até 20 requisições de 100 posts ao TabNews; o intervalo de 3 600 s para esse período limita a repetição.
   - O teste de interface depende do TabNews real e de espera de até 120 s.
   - Uma lista curada de ícones fica velha: um tema novo e popular aparece sem ícone até alguém acrescentá-lo.
5. **Known divergences:**
   - **Fonte arredondada:** `.fontDesign(.rounded)` em `TrendingScreen` e `TopicScreen` e `design: .rounded` no `TopicWord` (`.system(size:weight:design:)`), contra a regra 5 da constituição; coberta pela exceção `display-font` do ADR 0010 até a fase B.
   - **Cópias de peças do byescaleira-kit:** `FlowLayout` (a cópia ganhou alinhamento ao centro, que o kit talvez não tenha) e `AnimatedEmptyStateView` (o kit só tem `EmptyStateView`). Saem na fase B; o alinhamento ao centro precisa ir para o kit antes.
   - **Nome da aba e conteúdo:** a aba se chama "Search" e mostra o Trending; não há busca por texto (item de backlog; as revisões de design e acessibilidade de 24/10/2026 apontaram a diferença).
   - **Amostras em português no código:** `TrendingModel.examples` (a nuvem de carregamento) usa "Swift", "IA", "Linux", "Carreira", "Python", "Open Source", "Segurança", "Go" e "Web" fora do catálogo de textos, contra a regra 6; o texto fica oculto pela máscara de carregamento, mas existe.
   - **Lógica na view:** `TopicWord` converte o peso numérico em `Font.Weight`, escolhe a cor e monta o tamanho da fonte (`baseSize * scale`); o model devolve o número e a faixa.
   - **Spec e código em conflito, vale o código:** `topics.md` diz que a atualização acontece "após 15 minutos"; o código usa 900 s, 1 800 s e 3 600 s por período (as decisões de 24/10/2026 registram os três). A spec cita `TopicTests` (extração e ranking) e `TrendingTests` (estado e modelo) como se fossem de um target só; `TopicTests` mora em `TablyDomainTests` e `TrendingTests` em `FeatureSearchTests`. A spec diz que o `TrendingModel` coleta e ordena; quem faz isso é a `TrendingState` do `FeatureCore`.
   - **Lacunas sem teste:** `TopicModel` (filtro de ocultos e silenciados, cabeçalho, símbolo), os textos do `TrendingModel` (rodapé, falha, vazio), `refreshIfStale` dentro e fora do intervalo, o cancelamento de `TrendingState.load`, `CachedTopicCache`, o silenciar pelo menu de contexto, o filtro do lugar Em alta, a rota `.topic` ao lado (nenhum teste de `NavigationTests` a cobre), a ordem do `NLTagger` em português real e a Apple TV. O teste de interface depende do TabNews real.

## Structure

Targets e arquivos reais (dependências: `FeatureSearch` → `TablyDomain`, `TablyDesignSystem`, `FeatureCore`; nenhuma feature importa outra):

- **`TablyKit/Sources/TablyDomain/Topics`:** `Topic.swift` (`TopicPeriod`, `Topic`, `TopicReference`, `TopicDocument`, `TopicCache`, `MemoryTopicCache`), `TopicExtractor.swift`, `TopicRanking.swift`.
- **`TablyKit/Sources/TablyData/Cache`:** `CachedTopicCache.swift`, `CacheStore.swift` (tipo `topics`, limite 3).
- **`TablyKit/Sources/FeatureCore`:** `Topics/TrendingState.swift` (`TrendingItem`, `TrendingSnapshot`, `TrendingState`), `Topics/TopicSymbol.swift`, `Navigation/Route.swift` (`.topic`), `Navigation/AppSection.swift` (`search`, papel `.prominent`), `Sources/SourceLibrary.swift` (os artigos).
- **`TablyKit/Sources/FeatureSearch`:** `TrendingModel.swift`, `TrendingScreen.swift` (`TrendingScreen`, `PeriodMenu`, `TopicCloud`, `TopicWord`, `TopicLabel`), `TopicModel.swift`, `TopicScreen.swift`.
- **`TablyKit/Sources/AppShell`:** `SectionScreen.swift` (`SectionModels` cria o `TrendingModel`, desde a TBL-021), `RouteScreen.swift` (`.topic`), `TablyWindow.swift` (`TrendingState`).
- **`TablyKit/Sources/TablyDesignSystem/Layout`:** `FlowLayout.swift`.
- **Testes:** `Tests/TablyDomainTests/TopicTests.swift`, `Tests/FeatureSearchTests/TrendingTests.swift`, `Tests/FeatureCoreTests/TopicSymbolTests.swift`; interface em `Tably/TablyUITests/TrendingTests.swift`.

## Operations

Das folhas para cima. O código já existe; cada passo descreve o que o arquivo faz e como se verifica.

1. **Extração (`TopicExtractor`):** troca as expressões conhecidas (22, como "open source", "claude code", "banco de dados") por um termo só, em palavra inteira, depois percorre o texto com um `NLTagger` (classes léxicas e tipos de nome) e fica com substantivos, nomes próprios e siglas de até 6 letras em maiúsculas; descarta stopwords em pt e en, números, uma letra só, termos de 2 letras que não são sigla e formas verbais comuns (gerúndios e terminações como "ando", "endo", "aram"). Verificação: `scripts/test.sh --affected` (`TopicTests`).
2. **Ranking (`TopicRanking`):** `weight(tabcoins:comments:)`; `rank` soma o peso por termo (uma vez por documento), junta plural ao singular quando as duas formas existem (chaves com mais de 4 letras terminadas em "s"), exige 2 itens, ordena por relevância e depois pela chave, corta em 40 e devolve os itens de cada tema; `scale` normaliza a relevância, eleva a 0,75 e mapeia para o intervalo. Depende de: 1. Verificação: `TopicTests`.
3. **Cache de períodos (`TopicCache`, `CachedTopicCache`):** grava e lê os posts coletados de cada período e a data. Verificação: sem teste direto (`MemoryTopicCache` serve os testes).
4. **Estado (`TrendingState`):** `load(_:)` mostra o cache primeiro, atualiza as Fontes e coleta os posts raiz por `order: .new`, 100 por página, sem cache de páginas, até passar do começo do período ou do limite de páginas; sem repetir id e só com data dentro do período; monta documentos (título dos posts com o peso; título e resumo dos artigos com peso 1), ranqueia em segundo plano e guarda o instantâneo; `refreshIfStale` respeita o intervalo do período. Depende de: 2, 3. Verificação: `TrendingTests`.
5. **Símbolos (`TopicSymbol`):** normaliza a chave (sem caixa, acento, espaço, hífen e ponto; mantém `#` e `+`) e procura no dicionário de 15 categorias. Verificação: `TopicSymbolTests`.
6. **Models (`TrendingModel`, `TopicModel`):** o primeiro guarda o período em `tably.trending.period`, aplica os silenciados do lugar Em alta, calcula escala (1 a 2,8; 1 a 1,6 em acessibilidade), camada de cor (5 primeiros), peso de fonte, ordem da nuvem, rótulo "<tema>, in N posts", textos de rodapé, vazio e falha, e silencia um tema; o segundo lista os itens do tema (posts e artigos, por peso e depois por data), esconde ocultos, bloqueados e silenciados, e monta o cabeçalho. Depende de: 4, 5. Verificação: `TrendingTests`.
7. **Telas:** `TrendingScreen` (nuvem em `FlowLayout` centralizado, carregando com `.loading`, vazio, falha, rodapé, atualizar ao puxar e com ⌘R, menu "Period"), `TopicWord` (botão de no mínimo 44 pt, menu de contexto "Mute" fora da TV, rótulo e entrada de voz com o título), `TopicScreen` (lista de `PublicationLink` e `SourceArticleLink` com o cabeçalho), `TopicLabel` (símbolo decorativo antes da palavra). Depende de: 6. Verificação: `TrendingTests` (interface) e `scripts/build.sh Debug ios`.
8. **Integração:** `SectionModels` cria o `TrendingModel`; `RouteScreen` abre `.topic`; a aba Search usa o papel `.prominent`; `tably://search` abre a aba. Depende de: 7. Verificação: `DeepLinkTests` e `scripts/build.sh Debug ios`.
9. **Textos:** chaves no `Localizable.xcstrings`, nos 10 idiomas `translated`. Verificação: `scripts/strings.sh`.

## Norms

- **Constituição, regra 3 (arquitetura):** o estado coletado mora no `FeatureCore` (`TrendingState`), o `FeatureSearch` não importa outra feature, navegação pela `Route`, models `@MainActor @Observable` por `@Environment(Tipo.self)`; lógica pura no `TablyDomain`, sem `NLTagger` na view.
- **Regra 4 (código):** zero comentários, zero warnings, Swift Testing, `PagedFeed` e `MemoryTopicCache` nos testes, tokens do design system (`.topicBase`, `.rowHeight`).
- **Regra 5 (design):** barras e progresso só como `ProgressBar`; nada de anel; toolbar sem `.fill` (o menu de período usa o símbolo `calendar`); Reduzir movimento respeitado (sem cascata na entrada da nuvem); layout adaptativo (a busca empilha as telas, como o Início e os Ajustes, inclusive no iPad e no Mac); a Apple TV só lê.
- **Regra 6 (textos):** inglês no código, `Text("Key")` nas telas e `String(appLocalized:)` nos models, 10 idiomas `translated`, plurais por variação ("\(count) posts", "\(count) articles").
- **Acessibilidade:** cada termo é um botão "IA, in 23 posts" na ordem da relevância; a cor nunca é o único sinal; o símbolo é decorativo e oculto; cada palavra tem pelo menos 44 × 44 pt; as palavras de menor relevância usam a cor primária (contraste); o menu de período é lido como "Period: 7 Days"; durante a carga a nuvem é lida como "Loading trends".
- **Regra 7 (verificação):** `scripts/test.sh --affected` e `scripts/build.sh Debug ios` antes de cada commit.
- **Regra 11 (fiscalização):** a exceção `display-font` do ADR 0010 cobre a fonte arredondada; nenhuma exceção nova.

## Safeguards

- **Funcional:**
  - A nuvem mostra no máximo 40 temas, e todo tema aparece em ao menos 2 itens.
  - A coleta nunca passa de 3 páginas em 24 horas, 10 em 7 dias e 20 em 30 dias, e só conta posts dentro do período.
  - A coleta nunca usa nem expulsa o cache de páginas do Feed.
  - Um termo conta no máximo uma vez por post ou artigo, e o artigo pesa 1.
  - A escala fica entre 1× e 2,8× do tamanho base (1× a 1,6× nos tamanhos de acessibilidade); o tema mais relevante sempre tem a maior escala.
  - Um tema fora do dicionário de ícones fica sem ícone; palavras ambíguas ("meta", "app") nunca ganham ícone.
  - Termos silenciados e posts ocultos ou de pessoas bloqueadas nunca aparecem na lista do tema quando o lugar Em alta está ligado.
- **Desempenho:**
  - Extração e ranking rodam fora da thread principal, com um único `NLTagger` por ranking.
  - A coleta de 30 dias custa até 20 requisições de 100 posts; novas coletas só depois de 900 s (24 horas), 1 800 s (7 dias) ou 3 600 s (30 dias).
  - O cache guarda os posts de cada período (até 3 entradas) e a nuvem abre com ele, sem rede.
  - A nuvem tem no máximo 40 botões; com carregamento mostra 9 amostras mascaradas.
- **Segurança e privacidade:**
  - Os temas são calculados no aparelho a partir de conteúdo público do TabNews e das Fontes que a pessoa escolheu; nenhum texto, tema ou termo silenciado sai do aparelho.
  - O período escolhido fica só nos `UserDefaults`; os posts coletados ficam no cache local; nada disso entra em log nem em relatório de erro.
  - A coleta usa as rotas públicas já existentes do TabNews, sem sessão da pessoa.
- **Integração e compatibilidade:**
  - Chaves de `UserDefaults`: `tably.trending.period` (`day`, `week` ou `month`); renomear um valor de `TopicPeriod` **QUEBRA** a escolha lembrada. Em testes de interface, `-tably.trending.period week` fixa o período.
  - Cache: tipo `topics`, até 3 entradas, chave `topics.<período>`; a entrada é uma lista de `Publication` em JSON, então mudar `Publication` sem valor padrão invalida o cache antigo.
  - Rota: `Route.topic(TopicReference)` leva a `TopicReference` (`key`, `title`, `period`, `Codable`); o deep link `tably://search` abre a aba, e não há link por tema.
  - Chaves de texto: "Trending", "Period", "24 Hours", "7 Days", "30 Days", "Period: \(título)", "\(título), in \(posts)", "\(n) posts", "\(n) articles", "No Trends Yet", "Nothing Here Now", "Couldn't load the trends", "Mute “\(título)”" e o rodapé "From … in the last …". O argumento de acessibilidade usa o título do tema como entrada de voz. Mudar o texto-fonte invalida a tradução já feita.
  - A aba continua com o título "Search" e a lupa, e o Em alta lê as Fontes que a pessoa segue (TBL-011) e os termos silenciados do Pro (TBL-013).
- **Fora do escopo:** busca por texto; tags do TabNews; notificações de tema; fixar ou seguir um tema; compartilhar a nuvem; temas em outros idiomas além de pt e en; atualização automática em segundo plano; corrigir qualquer divergência listada em Approach.
