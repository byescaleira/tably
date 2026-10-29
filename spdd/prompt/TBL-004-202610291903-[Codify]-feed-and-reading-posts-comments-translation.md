# Feed, leitura de posts e comentários, e tradução (como está hoje)

## Requirements

Quem abre o Tably quer ler o TabNews na hora, sem conta e sem internet quando já abriu o conteúdo antes. O feed mostra as publicações na mesma ordem do site, cada linha diz se vale abrir, o post abre num leitor de markdown com a árvore de comentários legível no iPhone e o perfil público lista o que a pessoa escreveu. Quando o texto está em outro idioma, um toque traduz no aparelho, no lugar, e outro volta ao original. Na Apple TV o post vira duas páginas lado a lado viradas pelo controle.

Este canvas registra o código como ele é. Cobre o `FeatureFeed` (feed e perfil público), o `FeatureContent` (post, comentários, tradução e leitor em páginas), o `FeatureCore/Publications` (a linha, o link e o resumo de uma publicação) e o `FeatureCore/Reader` (paginação do leitor da Apple TV). O `ContentModel` também hospeda extensões de outras capacidades, descritas só pela fronteira: qualificar, responder, editar e excluir (TBL-006), salvar, curtir e progresso de leitura (TBL-007), ouvir (TBL-008), ocultar e bloquear (TBL-009) e resumir (TBL-013). O motor da API e o cache estão no TBL-002, o leitor de markdown no TBL-003, os links `tabnews.com.br` e as rotas no TBL-016.

Definição de pronto:

- **Given** o feed com a ordem `relevant` e a página 1 com os ids "a" e "b" e `nextPage` 2 **When** `FeedModel.load()` roda **Then** `publications` é `["a", "b"]`, `nextPage` é 2 e a fase é `loaded`; antes de carregar `isLoading` é verdadeiro (`FeedModelTests.loadsTheFirstPageOfTheChosenOrder`).
- **Given** a página 2 com os ids "b", "c" e "c" **When** `loadMore()` roda **Then** a lista fica `["a", "b", "c"]` sem repetir, `hasReachedEnd` e `suggestsRecent` são verdadeiros (`FeedModelTests.appendsTheNextPageWithoutRepeats`).
- **Given** uma página de 10 itens **When** `loadMoreIfNeeded(after:)` recebe o item 3 **Then** nada carrega; com o item 5 (a 5 linhas do fim, `prefetchDistance`) a próxima página entra e a lista passa a ter 11 itens (`FeedModelTests.prefetchesOnlyNearTheEnd`).
- **Given** a página 2 que falha com `TablyError.offline` **When** `loadMore()` roda **Then** a lista continua `["a"]`, `moreError` é `.offline` e `failure` é `nil`; **Given** a primeira página que falha com `.offline` **Then** `failure` é `.offline` e o título é "No connection" (`FeedModelTests.aFailedNextPageKeepsTheListAndOffersRetry`, `aFailedFirstPageShowsTheReason`).
- **Given** uma atualização que falha com `.serverUnavailable` com a lista já na tela **When** `load()` roda **Then** a lista fica, `refreshError` é `.serverUnavailable`, o rodapé mostra o erro, `showsEmptyState` é falso e a paginação não dispara (`FeedModelTests.aFailedRefreshKeepsTheListAndOffersRetry`).
- **Given** uma página vinda do cache com 3 h de idade **When** o feed carrega **Then** `offlineText` mostra "Offline · updated <idade>" (`FeedModelTests.aCachedPageSaysItIsOffline`).
- **Given** o feed carregado **When** passam 60 s **Then** `refreshIfStale()` não pede nada; depois de `staleInterval` (600 s) pede de novo (`FeedModelTests.refreshesOnlyAfterTenMinutes`).
- **Given** a ordem trocada para Recent **When** o feed é recriado com os mesmos `UserDefaults` **Then** a ordem `new` volta (chave `tably.feed.order`); trocar a ordem limpa a lista e volta a `isLoading` (`FeedModelTests.remembersTheOrderAndLoadsIt`, `changingTheOrderClearsTheOldList`).
- **Given** o feed carregado na geração 0 **When** a tela volta com a mesma geração **Then** nenhuma página é pedida de novo e as páginas carregadas ficam; com a geração 1 (conta mudou) recarrega só a primeira (`FeedModelTests.comingBackKeepsTheLoadedPages`).
- **Given** o feed Relevant vazio **When** a tela mostra o estado vazio **Then** a ação é "See Recent" e leva à ordem `new`; **Given** uma falha **Then** a ação é "Try Again" e há 2 linhas de exemplo, a primeira com o domínio `github.com` (`FeedModelTests.anEmptyRelevantFeedOffersRecent`, `aFailureOffersTryAgain`).
- **Given** posts ocultos pela pessoa e um autor bloqueado **When** o feed filtra **Then** `shownPublications` os deixa de fora e `publications` mantém tudo; se o fim da lista é todo de um autor bloqueado ou uma página inteira é filtrada, o feed carrega as páginas seguintes (até `skippedPagesLimit` de 3) (`FeedSafetyTests`).
- **Given** o perfil de uma pessoa com 120 tabcoins e 45 tabcash **When** `PersonModel` carrega **Then** `tabcoinsText` é "120 tabcoins", `tabcashText` é "45 tabcash", `authorSymbol` é "f.circle.fill" e as publicações são `["a", "b"]`; um perfil sem esses números não mostra herói (`PersonModelTests.loadsTheProfileAndThePosts`, `theHeroOnlyShowsWhatTheAPIBrings`).
- **Given** o escopo trocado para Comments **When** a lista recarrega vazia **Then** o rótulo de carga é "Loading comments", o vazio é "No comments yet" e a animação é `.conversation`; um comentário "Ótima **ideia**!" aparece com o título "Ótima ideia!" (`PersonModelTests.switchingToCommentsReloadsTheList`, `commentsInTheListUseTheirText`).
- **Given** um usuário que não existe **When** o perfil carrega **Then** o título é "Profile not found" com a ação "Back"; uma falha de rede mostra o motivo com "Try Again" (`PersonModelTests.anUnknownUserIsNotFound`, `aFailedProfileOffersRetry`).
- **Given** o perfil de outra pessoa **When** a pessoa bloqueia e depois desbloqueia **Then** `isBlocked` acompanha e o texto cita "@filipe"; no perfil próprio `canBlock` é falso (`PersonModelTests.aBlockedPersonCanBeUnblockedFromTheProfile`).
- **Given** a publicação com 12 tabcoins, 4 comentários, autor "filipe" e publicada há 2 h **When** `PublicationSummary` monta os detalhes **Then** são 4 partes: "12 tabcoins", "4 comments", "filipe" e a idade; na linha de perfil, 3 partes sem o autor (`PublicationSummaryTests.detailsFollowTheSiteOrder`, `aProfileRowLeavesTheAuthorOut`).
- **Given** a fonte `https://www.GitHub.com/a/b` **When** o resumo extrai o domínio **Then** é `github.com`; sem título o título é "Untitled"; um comentário usa o começo do texto como título, com até 140 caracteres mais "…" (141 no total); uma data futura lê como agora; conteúdo `.ad` ganha "Sponsored" no rótulo de acessibilidade (`PublicationSummaryTests`).
- **Given** o post "Como aprendi Swift" com corpo em markdown **When** `ContentModel.load()` roda **Then** `title` é "Como aprendi Swift", `hasBody` é verdadeiro e o primeiro bloco é um título de nível 1 "Olá"; antes de carregar o cabeçalho mostra o título de exemplo "How I learned Swift in 30 days" (`ContentModelTests.loadsThePostAndParsesTheBody`).
- **Given** um post excluído ou um 404 **When** o post carrega **Then** `isUnavailable` é verdadeiro, o título é "This post isn't available", a ação é "Back" e `shareURL` é `nil`; uma falha de rede mostra o motivo com "Try Again" (`ContentModelTests.aDeletedOrMissingPostIsUnavailable`, `aFailureOffersRetry`).
- **Given** um post com `updatedAt` 30 s depois de `publishedAt` **When** o cabeçalho monta **Then** não há texto de edição; com 600 s depois mostra "Edited" (`ContentModelTests.marksEditsAfterOneMinute`).
- **Given** o post carregado **When** a tela compartilha **Then** o endereço é `https://www.tabnews.com.br/filipe/como-aprendi-swift`, e antes de carregar é `nil`; a fonte `https://www.github.com/apple/swift` mostra "Source: github.com" (`ContentModelTests.sharesTheTabNewsAddressOnceLoaded`, `describesTheHeader`).
- **Given** um comentário aberto direto **When** o título monta **Then** é "Comment by filipe" e `discussionRoot()` devolve o post raiz; se a busca falha, `discussionErrorText` mostra o motivo (`CommentTreeTests.aCommentPointsToTheWholeDiscussion`, `aMissingDiscussionSaysWhy`).
- **Given** os comentários a (com resposta b) e c **When** `commentRows(maximumIndent: 4)` monta **Then** os ids são `["a", "b", "c"]` com profundidades `[0, 1, 0]` e `commentCount` 3 (`CommentTreeTests.flattensTheTreeInOrderWithIndent`).
- **Given** uma cadeia de 7 respostas **When** a profundidade máxima é 4 **Then** as profundidades são `[0, 1, 2, 3, 4, 4, 4]` e a linha mais funda diz "Replying to @u6"; nos tamanhos de acessibilidade o máximo é 2 (`CommentTreeTests.deepRepliesStopIndentingAndSayWhoTheyAnswer`).
- **Given** o comentário "c2" de uma cadeia de 4 **When** a pessoa o recolhe **Then** sobram `["c1", "c2"]`, com "2 replies hidden"; recolher de novo reabre (`CommentTreeTests.collapsingHidesTheRepliesAndCountsThem`).
- **Given** um nó `.hidden` com uma resposta **When** as linhas montam **Then** a primeira é "Comment removed" com o símbolo `person.crop.circle.badge.xmark`, sem detalhes, e a resposta continua (`commentCount` 1) (`CommentTreeTests.aRemovedCommentKeepsItsReplies`).
- **Given** nenhum comentário **When** a lista carrega **Then** o texto é "No comments yet"; durante a carga não afirma que não há comentários; uma falha de comentários mantém o post (`CommentTreeTests.noCommentsSaysSo`, `commentsStartLoadingWithoutClaimingThereAreNone`, `failedCommentsKeepThePost`).
- **Given** o app em inglês e um post em português **When** a pessoa toca em traduzir **Then** o estado vai a `translating`, o par é de `pt` para `en`, o título vira "COMO APRENDI SWIFT" (tradutor falso em maiúsculas) e o primeiro bloco do corpo vira o título "OLÁ"; `showOriginal` volta ao original; pedir de novo reaproveita a tradução sem nova sessão (`translationRequest` continua 1) (`ContentTranslationTests.thePostTranslatesInPlaceAndBack`).
- **Given** o app em português ou uma plataforma sem o framework **When** `canTranslate` é consultado **Then** é falso e `translate` não muda o estado; com a flag `translation` desligada o original volta e nada é oferecido (`ContentTranslationTests.nothingToOfferInTheSameLanguageOrWithoutTheFramework`, `turningTheFlagOffShowsTheOriginalAgain`, `theFlagTurnsTranslationOff`).
- **Given** uma falha do tradutor **When** a fila roda **Then** o estado é `failed` e o original continua na tela; cancelar volta a `original` sem erro; tentar de novo traduz (`ContentTranslationTests.aFailureOffersAnotherTryAndACancelGoesBack`).
- **Given** o post e um comentário pedindo tradução **When** a fila roda **Then** os dois traduzem numa única sessão (`translationRequest` 1) e um segundo `translatePending` durante a primeira execução é ignorado (uma só chamada ao tradutor) (`ContentTranslationTests.aCommentJoinsTheQueueWithoutAnotherSession`, `aSecondRunIsIgnoredWhileTheFirstIsTranslating`).
- **Given** o texto do post editado enquanto a tradução anterior corre **When** a resposta chega **Then** a tradução antiga não é misturada e o estado volta a `original`; recarregar com texto novo descarta a tradução (`ContentTranslationTests.aTranslationOfOldTextIsNotMixedIntoNewText`, `aReloadWithNewTextDropsTheOldTranslation`).
- **Given** um texto "1234 !!" **When** o idioma é detectado **Then** é `nil`; um parágrafo em inglês dá `en` e um em português dá `pt`; abaixo de 0,6 de confiança o idioma assumido é `pt` (`ContentTranslationTests.theLanguageComesFromTheText`).
- **Given** blocos de 300, 300 e 300 num espaço de página de 700 e espaçamento 20 **When** `ReaderPagination.pages` divide **Then** as páginas são `[[0, 1], [2]]`; um bloco de 2.000 depois de um de 100 numa página de 800 começa no espaço que sobra (660) e continua em fatias de 780; um título de 60 que não cabe com o texto vai junto para a página seguinte; 5 páginas formam 3 pares (`ReaderPaginationTests`).
- **Given** o leitor da Apple TV com 1.700 de largura **When** `PageReader` mede **Then** cada coluna tem `(1700 - gap) / 2`, não pagina enquanto falta medida e vira para a frente e para trás dentro dos pares; o indicador diz "Pages 1–2 of 3" e "Page 3 of 3" (`PageReaderTests`, `ContentPagesTests.theIndicatorNamesTheSpreadAndTheHintTheNextStep`).

## Entities

```mermaid
classDiagram
  class FeedModel {
    <<MainActor Observable>>
    +Phase phase
    +Publication[] publications
    +Order order
    +Int nextPage
    +TablyError moreError
    +TablyError refreshError
    +load()
    +loadMore()
    +refreshIfStale()
    +start(generation)
  }
  class PersonModel {
    <<MainActor Observable>>
    +String username
    +Person person
    +MarkdownDocument bio
    +Scope scope
    +Publication[] publications
    +load()
    +loadPublications()
    +loadMore()
  }
  class PublicationSummary {
    +String title
    +String details
    +String domain
    +Bool isSponsored
    +String age
    +String accessibilityLabel
  }
  class ContentModel {
    <<MainActor Observable>>
    +PublicationReference reference
    +Publication publication
    +MarkdownDocument document
    +Phase phase
    +CommentNode[] comments
    +Set collapsed
    +load()
    +loadComments()
    +commentRows(maximumIndent) CommentRow[]
    +translate(target)
  }
  class CommentRow {
    +String id
    +Int depth
    +String author
    +String replyingTo
    +Bool isCollapsed
    +Int hiddenReplies
    +Bool isRemoved
  }
  class TranslationTarget {
    <<enum>>
    post
    comment(id)
  }
  class TranslationState {
    <<enum>>
    original
    translating
    translated
    failed
  }
  class ContentTranslator {
    <<protocol>>
    +translate(texts) String[]
  }
  class LanguageDetector {
    +language(text) Language
  }
  class ReaderItem {
    <<enum>>
    header
    block(Int)
    footnotes
  }
  class PageReader {
    <<MainActor Observable>>
    +CGSize size
    +Int spread
    +pages ReaderPage[]
    +advance() Step
    +goBack() Step
  }
  class ReaderPagination {
    <<enum>>
    +pages(heights, pageHeight, spacing, lineHeight) ReaderPage[]
  }
  class ReaderPage {
    +Int[] items
    +ReaderSlice slice
  }
  class Repositories
  class Publication
  class CommentNode
  FeedModel --> Repositories
  PersonModel --> Repositories
  ContentModel --> Repositories
  FeedModel --> Publication
  FeedModel ..> PublicationSummary
  PersonModel ..> PublicationSummary
  ContentModel --> CommentNode
  ContentModel --> CommentRow
  ContentModel --> TranslationTarget
  ContentModel --> TranslationState
  ContentModel ..> ContentTranslator
  ContentModel ..> LanguageDetector
  ContentModel --> ReaderItem
  PageReader --> ContentModel
  PageReader --> ReaderPagination
  ReaderPagination --> ReaderPage
```

- **`FeedModel`:** o estado do feed. Só `relevant` e `new` são oferecidos (`orders`); guarda a ordem em `UserDefaults` (`tably.feed.order`), pagina por `nextPage`, filtra o que a pessoa ocultou ou bloqueou pelo `LibraryState` e expõe todos os textos da tela.
- **`PersonModel`:** o perfil público de `username`, com a bio já em `MarkdownDocument`, a lista de publicações com escopo `posts` ou `comments` e a mesma paginação do feed.
- **`PublicationSummary`:** valor puro que formata título, domínio sem `www.`, idade relativa e a linha "N tabcoins · N comments · autor · idade" a partir de uma `Publication`. Também serve à Biblioteca (com `activity` e `progress`).
- **`ContentModel`:** o model do post e da árvore de comentários, com a tradução, o leitor em páginas e as extensões das outras capacidades. `CommentRow` é a linha achatada de um comentário.
- **`TranslationTarget`, `TranslationState`, `ContentTranslator`, `LanguageDetector`, `TranslationLanguages`:** o domínio da tradução no `FeatureContent`; `ContentTranslator` é o único protocolo e deixa o framework fora do model.
- **`ReaderItem`, `PageReader`, `ReaderPagination`, `ReaderPage`, `ReaderSlice`:** o leitor em duas páginas da Apple TV; `ReaderPagination` é puro e `PageReader` guarda as medidas, o par atual e o progresso.

## Approach

1. **Estratégia da solução:** um model `@MainActor @Observable` por tela com a lógica, os textos e as contagens, e views que só desenham. O feed e o perfil usam só `Repositories` (nunca a API) e leem pelo `CachedPublicationRepository`, que cai no cache só quando está offline (TBL-002). O post e os comentários dividem um model e uma rolagem. O parse do markdown corre fora da main actor por `Task.detached`. A tradução é uma fila no model que entrega os textos a um `ContentTranslator`; a view guarda a `TranslationSession` e a passa ao model.
2. **Decisões** (datas em `docs/decisions.md`):
   - **O app mostra o mesmo que o site** (21/10/2026): Relevant é `strategy=relevant` e Recent é `strategy=new`, sem filtro nem reordenação próprios; filtros são do Pro.
   - **Ler primeiro, sem conta** (21/10/2026): o feed abre sem login.
   - **Feed e perfil são `List` com `readableWidth()`** (21/10/2026): lista contínua não usa `AdaptiveList`.
   - **Linha do feed** (21/10/2026): título, domínio da fonte numa linha própria com o símbolo de link, "N tabcoins · N comments · autor · idade", e o chip "Sponsored" para anúncio.
   - **Página de 30, prefetch a 5 linhas do fim e repetidos descartados por id** (21/10/2026); as páginas esvaziadas por ocultar ou bloquear são puladas até 3 vezes (fase 8, 23/10/2026).
   - **Atualizar** (21/10/2026): puxar para atualizar recarrega a página 1; voltar com a mesma geração não recarrega; 10 minutos parado recarrega.
   - **Sem "abrir no navegador"** (21/10/2026, decisão da pessoa): o post só compartilha o endereço `https://www.tabnews.com.br/<usuário>/<slug>`; a fonte do post abre no navegador.
   - **Árvore achatada no model** (21/10/2026): `commentRows` entrega linhas com profundidade; recuo até 4 (2 em tamanhos de acessibilidade); mais fundo, "Replying to @autor"; tocar no autor recolhe.
   - **Perfil** (21/10/2026): comentário na lista usa o começo do texto (até 140 caracteres); seletor de escopo; a TV não tem o menu da barra e usa o seletor segmentado (pedido de `.controlSize(.large)` em 21/10/2026).
   - **Tradução pelo framework Translation, no aparelho, grátis** (22/10/2026; ADR 0007), ligada atrás da flag `translation` (22/10/2026); disponível só no iPhone, iPad e Mac.
   - **Apple TV em duas páginas lado a lado** (24/10/2026; ADR 0004): ← e → viram, select avança e, na última, abre os comentários; o VoiceOver ligado usa a rolagem comum.
3. **Tratamento de erros:** todo `catch` separa `CancellationError` (silencioso) de `TablyError`. Cada carga tem um contador de pedido que descarta resposta velha. Primeira carga que falha mostra o estado vazio com o motivo e "Try Again"; atualização ou página que falha com lista na tela mantém a lista e mostra o erro no rodapé. Post excluído ou 404 mostra "This post isn't available" sem "Try Again". Comentários que falham não derrubam o post. A tradução que falha vira `failed` e o original continua.
4. **Riscos:**
   - A ordem Relevant muda entre páginas e repete itens → descarte por id.
   - Página inteira filtrada deixa a lista vazia → carrega as próximas até 3 vezes; depois disso a lista pode ficar em branco com mais páginas.
   - Tradução de texto antigo no texto novo → a resposta só vale se o texto de origem não mudou.
   - Aparelho sem suporte à tradução ou idioma não baixado → erro do sistema vira `failed` com nova tentativa; o simulador não traduz.
5. **Known divergences** (do playbook `byescaleira-sdd`; nada foi corrigido):
   - **Fonte arredondada:** `FeedScreen`, `PersonScreen` e `ContentScreen` aplicam `.fontDesign(.rounded)`, em desacordo com a ênfase em Bricolage Grotesque; é a exceção `display-font` do ADR 0010, com saída na fase B.
   - **Picker segmentado:** na Apple TV, `FeedOrderPicker` e o seletor de escopo do `PersonScreen` usam `.pickerStyle(.segmented)`; o `bin/audit --all` os aponta (`segmented-picker`, correção na fase C).
   - **Lógica fora do model:** `PublicationLink` calcula `canLike`, `canModerate` e `isReading` na view e lê `LibraryState` e `SessionModel` do ambiente; `ContentScreen` e `ContentSummary` leem `UserDefaults.standard` para chaves de depuração; `LanguageDetector` e `SessionTranslator` (`@unchecked Sendable`) ficam no alvo de feature.
   - **Model grande:** o `ContentModel` soma, em 13 arquivos, leitura, comentários, tradução, voto, resposta, edição, segurança, biblioteca, ouvir, resumo e páginas.
   - **Paginação duplicada:** `FeedModel` e `PersonModel` repetem a lógica de carga, página, repetidos e filtradas (já no backlog como "paginador comum").
   - **Formatador de data por chamada:** `PublicationSummary.age` cria um `RelativeDateTimeFormatter` a cada chamada (já no backlog).
   - **Peças locais do design system:** `PublicationRow`, `SelectedRow` e `SelectedRowBackground` vivem no `FeatureCore`, não no design system nem no byescaleira-kit.
   - **Sem teste:** `FeedScreen`, `PersonScreen`, `ContentScreen`, `ContentPages`, `ContentComments`, `TranslationControl`, `ContentTranslationHost` e `SessionTranslator` não têm teste unitário; a tradução real só foi vista pelo caminho de erro, porque o simulador não traduz; o leitor da Apple TV tem `ReaderRemoteTests` (XCUITest, fora do `scripts/test.sh --affected`); mudar de escopo no `PersonModel` com a lista cheia não tem teste do rodapé.
   - **Specs congeladas defasadas:** `docs/feed.md` e `docs/translation.md` citam textos em português ("Relevantes", "Recentes", "Você viu tudo", "Traduzido do português", "Ver original") que no app são "Relevant", "Recent", "You've seen every relevant post from the last days.", "Translated from <idioma>" e "See Original", e descrevem `TranslatableSegments` e `Translator`, que no código são `translatableTexts` e `ContentTranslator`.

## Structure

`FeatureFeed` e `FeatureContent` dependem de `TablyDomain`, `TablyDesignSystem`, `TablyMarkdown` e `FeatureCore`; não se importam (o feed abre o post por `Route`). `FeatureCore/Publications` e `FeatureCore/Reader` são compartilhados.

- `TablyKit/Sources/FeatureFeed`: `FeedModel`, `FeedModel+Text`, `FeedScreen`, `PersonModel`, `PersonModel+Text`, `PersonScreen`.
- `TablyKit/Sources/FeatureContent`, post: `ContentModel`, `ContentModel+Text`, `ContentScreen`, `ContentHeader`, `ContentTips`.
- `TablyKit/Sources/FeatureContent`, comentários: `ContentModel+Comments`, `ContentComments`, `CommentRow`.
- `TablyKit/Sources/FeatureContent`, tradução: `ContentModel+Translation`, `ContentTranslation`, `ContentTranslationHost`, `TranslationControl`.
- `TablyKit/Sources/FeatureContent`, leitor em páginas: `ContentModel+Pages`, `ContentPages`, `PageReader`.
- `TablyKit/Sources/FeatureContent`, extensões de outras capacidades: `ContentModel+Votes`, `VoteControl`, `ContentModel+Replies`, `ContentModel+Ownership`, `ContentModel+Safety`, `ContentModel+Library`, `ContentModel+Listen`, `ContentListen`, `ContentModel+Summary`, `ContentSummary`, `SummaryControl`.
- `TablyKit/Sources/FeatureCore/Publications`: `PublicationSummary`, `PublicationRow`, `PublicationLink`.
- `TablyKit/Sources/FeatureCore/Reader`: `ReaderPagination` (com `ReaderPage` e `ReaderSlice`).
- Testes: `TablyKit/Tests/FeatureFeedTests` (`FeedModelTests`, `FeedSafetyTests`, `PersonModelTests`, `StubFeed`), `TablyKit/Tests/FeatureContentTests` (`ContentModelTests`, `CommentTreeTests`, `ContentTranslationTests`, `ContentPagesTests`, `PageReaderTests`, `StubContent` e os testes das extensões), `TablyKit/Tests/FeatureCoreTests` (`PublicationSummaryTests`, `ReaderPaginationTests`, `TabNewsLinkTests`) e, em `Tably/TablyUITests`, `ContentTests`, `FeedLayoutTests` e `ReaderRemoteTests`.

## Operations

1. **Resumo de publicação (`FeatureCore/Publications`):** `PublicationSummary` (título, domínio, idade relativa, detalhes, rótulo de acessibilidade, excerto de comentário). Verificação: `scripts/test.sh --affected` (`PublicationSummaryTests`).
2. **Paginação do leitor (`FeatureCore/Reader`):** `ReaderPagination.pages`, `sliceStep`, `spreadCount`, `progress`, `spread(for:spreads:)`. Verificação: `scripts/test.sh --affected` (`ReaderPaginationTests`).
3. **Feed (`FeatureFeed`):** `FeedModel` (fases, páginas, repetidos, filtro, ordem guardada, atualização por tempo e por geração) e `FeedModel+Text`. Depende de: 1 e do `CachedPublicationRepository` (TBL-002). Verificação: `scripts/test.sh --affected` (`FeedModelTests`, `FeedSafetyTests`).
4. **Perfil (`FeatureFeed`):** `PersonModel` e `PersonModel+Text` (perfil, bio em markdown, escopo, lista paginada, bloqueio). Depende de: 1 e 3. Verificação: `scripts/test.sh --affected` (`PersonModelTests`).
5. **Post (`FeatureContent`):** `ContentModel.load`, `start`, `shareURL`, `isEdited`, `discussionRoot` e os textos de `ContentModel+Text`. Depende de: 1. Verificação: `scripts/test.sh --affected` (`ContentModelTests`).
6. **Comentários (`FeatureContent`):** `loadComments`, `commentRows`, `toggle`, `CommentRow` e `ContentModel+Comments` (recuo, recolher, removido, rodapé por plataforma). Depende de: 5. Verificação: `scripts/test.sh --affected` (`CommentTreeTests`).
7. **Tradução (`FeatureContent`):** `LanguageDetector`, a fila em `ContentModel+Translation` (`translate`, `showOriginal`, `translatePending`, `displayedTitle`, `displayedDocument`) e `SessionTranslator` (só iPhone, iPad e Mac). Depende de: 5 e 6, e do `translatableTexts` do TBL-003. Verificação: `scripts/test.sh --affected` (`ContentTranslationTests`).
8. **Leitor em páginas (`FeatureContent`):** `ReaderItem`, `ContentModel+Pages`, `PageReader`. Depende de: 2 e 5. Verificação: `scripts/test.sh --affected` (`ContentPagesTests`, `PageReaderTests`).
9. **Telas (`FeatureFeed`, `FeatureContent`, `FeatureCore/Publications`):** `FeedScreen`, `PersonScreen`, `ContentScreen`, `ContentHeader`, `ContentComments`, `ContentPages`, `TranslationControl`, `PublicationRow`, `PublicationLink`, com `MarkdownView` e `MarkdownPart` (TBL-003). Depende de: 3 a 8. Verificação: `scripts/build.sh Debug ios` e `scripts/build.sh Debug tvos`; `scripts/ui-test.sh` com `ContentTests`, `FeedLayoutTests` e `ReaderRemoteTests` pelo sim-monitor.
10. **Integração:** as rotas `Route.publication` e `Route.person` e o `RouteScreen` do `AppShell` (que injeta o `isTranslationOn` da flag `translation`), a aba do feed e os deep links `tably://<usuário>/<slug>` e `tably://<usuário>` (TBL-016). Depende de: 9. Verificação: `scripts/build.sh Debug ios`.

## Norms

- **Regra 1:** nomes de tipos, chaves de texto e commits em inglês; este canvas em pt-BR.
- **Regra 3:** `FeatureFeed` e `FeatureContent` não se importam (navegação por `Route`); models `@MainActor @Observable` injetados por `@Environment(Tipo.self)`; `@Bindable var feed = feed` dentro do `body`; lógica, formatação e textos só no model; um tipo público por arquivo.
- **Regra 4:** zero comentários e zero warnings; tokens do design system; Swift Testing para toda lógica, com repositórios falsos e `now` injetado, sem rede.
- **Regra 5:** componentes do app, sem anel nem progresso circular; `ProgressView` só indeterminado; Reduzir movimento respeitado; layout adaptativo (iPhone, iPad, Mac, Vision Pro e Apple TV); a Apple TV só lê (sem escrever nem participar).
- **Regra 6:** textos em inglês no código e no catálogo de 10 idiomas, com `String(appLocalized:)` nos models e plurais por variação; datas e números pelo `Locale.app`.
- **Concorrência:** carga com contador de pedido e checagem de `CancellationError`; parse de markdown fora da main actor.
- **Privacidade:** a tradução roda no aparelho e o texto não sai dele; o conteúdo lido é público.
- **Regra 7:** `scripts/test.sh --affected` durante o trabalho; o UI test da Apple TV só pelo sim-monitor.

## Safeguards

- **Funcional:**
  - O feed nunca mostra duas vezes o mesmo id.
  - A ordem e os números vêm da API sem reordenação nem filtro próprio, exceto o que a pessoa ocultou ou bloqueou.
  - Uma resposta velha nunca sobrescreve uma mais nova (contador de pedido).
  - Uma falha de atualização ou de próxima página nunca apaga a lista na tela.
  - Um post excluído, não publicado ou 404 nunca oferece "Try Again".
  - Nenhuma tradução de texto antigo entra em texto novo, e código, endereços e nomes não são traduzidos.
  - O recuo dos comentários nunca passa de 4 níveis (2 em tamanhos de acessibilidade).
  - A Apple TV não oferece tradução, compartilhar nem escrita.
- **Desempenho:**
  - Página de 30 itens (`FeedQuery.defaultPageSize`), prefetch a 5 linhas do fim, no máximo 3 páginas puladas por carga.
  - O feed só recarrega sozinho depois de 600 s.
  - O parse do corpo e dos comentários corre fora da main actor, e a lista de blocos é preguiçosa (TBL-003).
  - A paginação do leitor é puro cálculo sobre alturas medidas.
- **Segurança e privacidade:**
  - O app só lê conteúdo público no feed, no post e no perfil; o token só entra pelo gateway (TBL-002).
  - Nada do texto lido ou traduzido vai para log nem para fora do aparelho.
  - Links externos do post abrem pelo sistema; só `http`, `https` e `mailto` são links (TBL-003).
- **Integração e compatibilidade:**
  - A versão publicada lê a chave de `UserDefaults` `tably.feed.order` (valores `relevant` e `new`), os deep links `tably://<usuário>/<slug>` e `tably://<usuário>` (com `home`, `feed`, `library`, `search`, `publish`, `settings`, `account` e `developer` reservados), os endereços `https://tabnews.com.br/<usuário>` e `https://tabnews.com.br/<usuário>/<slug>` abertos no app, a flag remota `translation` e as chaves de texto citadas ("Relevant", "Recent", "No connection", "Couldn't load TabNews", "See Recent", "Try Again", "Back", "Edited", "Comments", "No comments yet", "Comment removed", "Replying to @…", "Translate", "See Original", "Translating…", "Translated from …", "Couldn't translate this post.", "Profile not found", "This post isn't available", "Untitled", "Sponsored").
  - As chaves de depuração `tably.developer.sampleTranslation`, `tably.developer.sampleVoteError` e `tably.developer.sampleCelebration` só existem em `DEBUG`.
  - O feed usa o `Page.source` e o `FeedQuery` do domínio (TBL-002); mudá-los quebra o cache.
  - Não há **QUEBRA** neste canvas, porque ele descreve o código existente.
- **Fora do escopo:**
  - Corrigir qualquer divergência listada.
  - Qualificar, responder, editar e excluir (TBL-006), salvar e ler offline (TBL-007), ouvir (TBL-008), ocultar e bloquear (TBL-009), resumir (TBL-013) e a navegação (TBL-016).
  - Filtros e alertas do feed, "abrir no navegador", servidor de tradução, tradução gravada em disco ou tradução na Apple TV e no Vision Pro.
  - Novas dependências.
