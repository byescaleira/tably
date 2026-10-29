# Início, Biblioteca e histórico da pessoa

## Requirements

Quem usa o Tably quer abrir o app e ver o que importa agora: os destaques do dia, o saldo de tabcoins, o que estava lendo e o que guardou. O app lembra o que a pessoa leu, curtiu, qualificou e salvou, tudo no aparelho, e mostra isso no Início (um painel de seções independentes) e na Biblioteca (uma lista por escopo). Este canvas registra como isso funciona no código de 2026-10-29, sem propor mudança.

O que a pessoa recebe:

- **Início** com o saldo (tabcoins, tabcash e a variação da semana), "Continue Reading", "For You", "Today's Highlights", "From Your Sources", a evolução de 14 dias, "Your Ratings" e "Liked". Cada seção só aparece quando tem dado.
- **Biblioteca** com os escopos "Saved", "Liked", "Read" e "Rated", escolhidos num menu da barra (controle segmentado na Apple TV), com a data da ação em cada linha, remover por linha e "Clear History" em "Read".
- **Histórico no aparelho:** lidos (com a fração lida), curtidos, qualificações feitas no Tably e o saldo de cada dia. Nada vai para servidor do Tably; no Tably Pro o banco sincroniza pelo iCloud privado da pessoa.
- **Salvar para ler sem conexão** (Pro): o post é baixado com os comentários e as imagens.
- **Ocultar e bloquear** filtram o Início e a Biblioteca; as regras são do `TBL-009`. Silenciar palavras (Pro) filtra o Feed, o Início, Em alta e as Fontes, e não a Biblioteca.

Fora deste canvas: o Feed (`TBL-004`), a barra de abas e a navegação (`TBL-016`), as Fontes que alimentam "From Your Sources" (`TBL-011`), a loja do Pro (`TBL-013`), o botão de escrever (`TBL-006`) e as vozes guardadas no mesmo banco (`TBL-008`).

Definição de pronto:

- **Given** o feed Relevantes com `old` (30 h), um anúncio (1 h), `a` (2 h), `b` (5 h), `c` (23 h) e `d` (12 h) **When** o Início carrega **Then** os destaques são `["a", "b", "c"]` (só posts publicados nas últimas 24 h, sem anúncio e sem comentário, no máximo 3), e antes de carregar há 3 marcadores de carga. Cobre: `HomeModelTests.highlightsAreTheTopPostsOfTheLastDay`.
- **Given** quatro posts de 48 h **When** o Início carrega **Then** os destaques são os 3 primeiros de Relevantes (`["x", "y", "z"]`). Cobre: `HomeModelTests.withoutPostsFromTodayTheTopOfRelevantShows`.
- **Given** o TabNews inalcançável **When** o Início carrega **Then** `failure == .offline`, o título é "No connection", não há destaques e a linha de falha oferece tentar de novo. Cobre: `HomeModelTests.aFailedLoadOffersAnotherTry`.
- **Given** o Início aberto **When** a pessoa volta em menos de 10 minutos **Then** o feed não recarrega (1 requisição); em 599 s a conta não recarrega e em 601 s recarrega uma vez (`staleInterval` de 600 s). Cobre: `HomeModelTests.comingBackSoonDoesNotReload` e `comingBackAfterTenMinutesReloadsTheAccount`.
- **Given** a pessoa sem conta **When** o Início abre **Then** `isSignedIn` é falso, não há saldo (o texto de saldo seria "0 tabcoins") e a tela mostra o convite "Your tabcoins live here" com "Sign In". Cobre: `HomeModelTests.withoutAnAccountTheBalanceIsNotShown`.
- **Given** a conta com saldos de 10, 14 e 20 tabcoins nos três últimos dias, uma qualificação ▼ e um curtido **When** o painel carrega a Biblioteca **Then** `weekChange == 10` com o chip "+10 this week", as barras são `[10, 14, 20]`, há 1 qualificação e 1 curtido com a atividade preenchida, e "See All" em "Your Ratings" pede o escopo `.rated`. Cobre: `HomeModelTests.theDashboardShowsTheWeekRatingsAndLikes`.
- **Given** o saldo de 7 dias atrás 100 e o de hoje 112 **When** a variação é calculada **Then** é 12; sem uma semana de histórico (50 e depois 47) compara com o primeiro dia e dá −3; com um só registro não há variação. Cobre: `BalanceTrendTests.theWeekChangeComparesWithAWeekAgo` e `withoutAWeekOfHistoryItComparesWithTheFirstDay`.
- **Given** só 2 dias registrados **When** as barras são pedidas **Then** a lista é vazia; com registros de 20, 13, 5 e 0 dias atrás (1, 2, 3 e 4 tabcoins) as barras são `[2, 3, 4]` (últimos 14 dias, a partir de 3 dias). Cobre: `BalanceTrendTests.barsShowTheLastTwoWeeksOnceThereAreThreeDays`.
- **Given** a conta carregada **When** o `SessionModel` grava o saldo **Then** há 1 registro do dia (`BalanceTrend.day(of: now)`) e carregar de novo no mesmo dia continua com 1. Cobre: `SessionBalanceTests.loadingTheAccountRecordsTodaysBalance`.
- **Given** o `MemoryLibraryStore` **When** 95 dias de saldo são gravados, e 2 gravações no mesmo dia **Then** fica 1 por dia e no máximo 90 dias (`BalanceTrend.keptDays`). Cobre: `BalanceTrendTests.theMemoryStoreKeepsOneRecordPerDayAndNinetyDays` e `LibraryDatabaseTests.balancesKeepOnePerDayForEachAccount`, `balancesKeepNinetyDaysAndReadsKeepTheBestProgress`.
- **Given** leituras `barely` (0,05, 1 dia), `middle` (0,5, 2 dias), `finished` (0,95), `old` (0,4, 8 dias) e `recent` (0,3, 12 h) **When** "Continue Reading" é calculado **Then** é `["recent", "middle"]`: abertos nos últimos 7 dias com progresso de 0,1 até menos de 0,9, do mais recente ao mais antigo. Cobre: `ReadingProgressTests.continuingIsWhatWasStartedThisWeekAndNotFinished`.
- **Given** o corpo com topo em 400, altura 1.000 e tela de 800 **When** o post abre **Then** o progresso já é 0,4; reabrir em 0,6 rola 200 pt, o progresso fica entre 0 e 1 e nunca volta para trás. Cobre: `ReadingProgressTests.whatShowsOnOpeningAlreadyCounts`, `progressStopsAtTheEdges`, `reopeningScrollsTheStoppingPointToTheBottomOfTheScreen`, `recordingAReadKeepsTheBestProgress`.
- **Given** um post aberto, progresso 0,3 salvo e outro de 0,5 em seguida **When** passam menos de 2 s **Then** vale o 0,3; depois de 2 s um 0,2 não reduz, e `force` grava 0,6. Reabrir com 0,4 oferece voltar a 0,4 e com 0,95 não oferece. Cobre: `LibraryStateTests.progressIsSavedAtMostEveryTwoSecondsAndNeverGoesBack` e `openingAPostAgainOffersWhereItStopped`.
- **Given** um comentário aberto **When** o histórico registra **Then** nada é gravado. Cobre: `LibraryStateTests.commentsAreNotRecordedAsReads`.
- **Given** curtir "a" **When** a pessoa toca no coração **Then** `isLiked` fica verdadeiro, `revision == 1` e o curtido sobrevive a um novo `LibraryState`; descurtir apaga. Cobre: `LibraryStateTests.likingTogglesAndSurvivesARestart`.
- **Given** qualificações da conta "1" **When** a conta "2" abre a Biblioteca **Then** só vê as dela (`votes(owner:)`). Cobre: `LibraryStateTests.votesAreRecordedForTheAccount` e `LibraryDatabaseTests.votesBelongToTheirAccount`.
- **Given** 5 curtidos do autor "filipe" de 30 h atrás e o feed com `a`, `b`, `c` e `new`, todos de "filipe" **When** o Pro está desligado **Then** não há sugestões; com o Pro ligado, "For You" traz só `["new"]` (os 3 destaques e os curtidos ficam de fora) com o motivo "An author you like", e depois do `TasteProfile.resetKey` as sugestões somem. Cobre: `HomeModelTests.forYouRanksTodaysFeedWhenProIsOn`.
- **Given** 4 sinais **When** o perfil de gosto é montado **Then** `isReady` é falso; com 5, é verdadeiro. Um curtir de 30 dias pesa metade de um novo, ▼ subtrai, as palavras de abertura ("como", "por") não contam, o ranking é `["y", "x"]` com os motivos `.author("ana")` e `.topic("swift")`, e um reinício ignora o que veio antes. Cobre: `TasteProfileTests`.
- **Given** um curtido de `a` 60 s atrás **When** a Biblioteca abre em "Liked" **Then** a linha traz "Liked <idade>" no lugar do tempo do post e sem barra de progresso. Cobre: `LibraryModelTests.showsTheLikedPostsWithWhenTheyWereLiked`.
- **Given** um post lido com progresso 0,4 **When** a pessoa escolhe "Read" **Then** a linha traz `progress == 0.4`, o escopo fica gravado em `tably.library.scope` como `read`, e "Clear History" abre o guia e, confirmado, esvazia a lista. Cobre: `LibraryModelTests.readPostsCarryTheirProgressAndCanBeCleared`.
- **Given** um curtido na Biblioteca **When** a pessoa o remove **Then** o post deixa de estar curtido e a lista fica vazia. Cobre: `LibraryModelTests.removingALikedPostUnlikesIt`.
- **Given** a pessoa sem conta e o escopo gravado `rated` **When** a Biblioteca abre **Then** os escopos são `[.liked, .read]`, o escopo mostrado é "Liked" e o estado vazio diz "Posts you like stay here". Cobre: `LibraryModelTests.ratedNeedsAnAccount`.
- **Given** "See All" no Início pedindo `.read` **When** a Biblioteca abre **Then** o escopo vira "Read" e o pedido é limpo. Cobre: `LibraryModelTests.aScopeAskedFromHomeOpensIt`.
- **Given** um post com uma imagem em markdown no corpo e outra em `<img>` num comentário **When** a pessoa Pro salva **Then** o status vira `.downloaded`, o post guardado tem 1 comentário e 2 imagens, e as duas imagens foram baixadas. Cobre: `SavedLibraryTests.savingDownloadsThePostCommentsAndImages`.
- **Given** 4 imagens de 20 MB cada **When** o post é salvo **Then** só 2 são guardadas (o teto total é 50 MB). Cobre: `SavedLibraryTests.imagesStopAtTheTotalLimitOfAPost`.
- **Given** a pessoa offline **When** salva um post **Then** o status é `.waiting` ("Waiting for a connection"); ao voltar a rede, `downloadMissing()` o baixa. Imagens que falham por falta de rede também deixam `.waiting`. Cobre: `SavedLibraryTests.offlineSavingWaitsAndRetries` e `imagesThatMissTheNetworkKeepTheSavedPostWaiting`.
- **Given** um registro salvo vindo do iCloud **When** a biblioteca carrega **Then** o post é baixado; remover apaga o registro e os arquivos e o status some. Cobre: `SavedLibraryTests.aSyncedRecordDownloadsOnLoadAndRemovingDeletesFiles`.
- **Given** endereços de imagem relativos, `http`, IP privado (`192.168.0.1`, `127.1`, `0x7f.0.0.1`, `[::1]`), `.local` e hosts sem ponto **When** as imagens são extraídas **Then** só as `https` públicas passam, sem repetição (`["https://x.com/1.png", "https://x.com/2.jpg"]`). Cobre: `SavedLibraryTests.imagesComeFromMarkdownAndHTMLOnce`.
- **Given** o `FileOfflineStore` **When** um post é escrito **Then** é lido igual, listado em `downloaded()`, com tamanho maior que zero, e reescrever troca o download anterior e apaga as imagens antigas; sem rede, o `OfflinePublicationRepository` entrega o post e os comentários salvos. Cobre: `OfflineStoreTests`.
- **Given** o `LibraryDatabase` **When** o mesmo post é aberto duas vezes **Then** fica 1 leitura com o último progresso; passando de 500 leituras (`ReadingProgress.readLimit`) as mais antigas saem; curtidos não repetem. Cobre: `LibraryDatabaseTests.keepsOneReadPerPostWithTheLatestProgress`, `dropsTheOldestReadsPastTheLimit`, `likesDoNotRepeat`.
- **Given** o termo silenciado "crypto" **When** o Pro liga os filtros **Then** os posts "Crypto now" e "Why crypto" saem do Feed e do Início (`mutedCount == 2`), "crypto" não casa com parte de palavra, e desligar o Feed volta os 3 posts no Feed mas não no Início. Termos repetidos, vazios ou com 1 letra são recusados. Cobre: `FilterTests`.
- **Given** a Biblioteca em "Read" ou "Saved" **When** a lista não está vazia **Then** o menu mostra "Clear History" ou "Remove All Saved" e cada um abre um guia antes de apagar. Cobre: o roteiro manual `scripts/ui-test.sh`; sem teste unitário do guia.

## Entities

```mermaid
classDiagram
  class HomeModel {
    Publication[] publications
    Phase phase
    ReadingRecord[] continuing
    BalanceTrend trend
    VoteRecord[] votes
    LikeRecord[] likes
    TasteProfile? profile
    Suggestion[] suggestions
    highlightCount 3
    staleInterval 600
    highlightWindow 86400
  }
  class LibraryModel {
    LibraryScope scope
    Item[] items
    scopes()
    load()
    remove()
  }
  class LibraryState {
    Set~String~ likedKeys
    Set~String~ hiddenKeys
    Set~String~ blockedUsernames
    MutedTerm[] mutedTerms
    Int revision
    LibraryScope? requestedScope
    recordOpen()
    recordProgress()
    recordVote()
  }
  class SavedLibrary {
    SavedRecord[] records
    SavedStatus[] statuses
    Int64 size
    save()
    download()
  }
  class LibraryScope {
    saved
    liked
    read
    rated
  }
  class LibraryStore {
    <<protocol>>
    reads()
    likes()
    votes(owner)
    balances(owner)
  }
  class ReadingRecord
  class LikeRecord
  class VoteRecord
  class BalanceRecord
  class BalanceTrend {
    keptDays 90
    chartDays 14
    weekChange()
    bars()
  }
  class ReadingProgress {
    started 0.1
    finished 0.9
    window 7 dias
    readLimit 500
  }
  class ReadingLayout
  class TasteProfile {
    minimumSignals 5
    shownCount 5
    halfLife 30 dias
    ranked()
  }
  class SavedRecord
  class OfflinePost
  class LibraryDatabase
  class FileOfflineStore
  HomeModel --> LibraryState
  HomeModel --> BalanceTrend
  HomeModel --> TasteProfile
  LibraryModel --> LibraryState
  LibraryModel --> SavedLibrary
  LibraryModel --> LibraryScope
  LibraryState --> LibraryStore
  LibraryStore <|.. LibraryDatabase
  LibraryStore --> ReadingRecord
  LibraryStore --> LikeRecord
  LibraryStore --> VoteRecord
  LibraryStore --> BalanceRecord
  BalanceTrend --> BalanceRecord
  SavedLibrary --> SavedRecord
  SavedLibrary --> OfflinePost
  FileOfflineStore --> OfflinePost
```

- **`HomeModel`:** estado do painel; carrega os destaques de Relevantes e, pelo `LibraryState`, o histórico da pessoa; os textos ficam em `HomeModel+Text`.
- **`LibraryModel`:** lista por escopo, com `Item` (post, data, progresso, direção do voto, status do download).
- **`LibraryState`:** o estado compartilhado da janela. Guarda as chaves dos curtidos, os ocultos e os bloqueados (`TBL-009`), os termos silenciados e a revisão que faz as telas recarregarem; grava lidos, progresso e qualificações no `LibraryStore`.
- **`SavedLibrary`:** os posts salvos e o estado do download de cada um (`downloading`, `downloaded`, `waiting`, `failed`).
- **`LibraryScope`:** `saved`, `liked`, `read` e `rated`.
- **`LibraryStore`:** protocolo do banco local, com `LibraryDatabase` (SwiftData) e `MemoryLibraryStore`.
- **`BalanceTrend`, `ReadingProgress`, `ReadingLayout`, `TasteProfile`:** regras puras do domínio, sem interface.
- **`SavedRecord` e `OfflinePost`:** o que é sincronizado (o registro) e o que fica só no aparelho (o post com comentários e imagens).

## Approach

1. **Estratégia da solução:** um banco SwiftData local próprio, o `TablyLibrary`, separado do cache (`TablyCache`), porque limpar o cache não pode apagar o histórico. O `LibraryState` é o ponto único de escrita e leitura do histórico e expõe uma `revision` que as telas observam para recarregar. O Início é uma `AdaptiveList` de seções independentes, cada uma só quando há dado; a Biblioteca é uma lista plain com um escopo por vez. As regras de cálculo (variação, barras, continuar lendo, perfil de gosto) ficam no `TablyDomain` e são testadas sem interface.
2. **Decisões:**
   - **Banco da Biblioteca e histórico no aparelho** (`docs/decisions.md`, 22/10/2026, etapas 7b.2 e 7b.4): lidos, curtidos, qualificados e saldo ficam num banco local; o modelo é compatível com CloudKit desde o início (todo atributo com valor padrão, sem `@Attribute(.unique)`, sem relações).
   - **Curtir é grátis e não é qualificar** (22/10/2026): curtir guarda o post na Biblioteca e não conta para o TabNews.
   - **O painel mostra só o que existe** (22/10/2026): sem conta e sem histórico, o painel começa pelos destaques e por um convite.
   - **Abas novas: Início, Feed, Biblioteca, Ajustes e Busca** (pedido do usuário, 24/10/2026): "Publicar" saiu da barra e virou o botão de escrever (`TBL-006`).
   - **Sincronização pelo iCloud privado só no Pro** (22/10/2026, fase 11 em 24/10/2026): com o Pro ativo no lançamento e fora do simulador, `LibraryDatabase.open(syncs: true)` usa `cloudKitDatabase: .private("iCloud.tably")`; se o container não abrir, o app continua local. ADR 0005 (freemium com o Tably Pro).
   - **Salvar para ler sem conexão é Pro** (24/10/2026): o registro (`SavedEntity`) sincroniza e o download (post, comentários e imagens) fica só em cada aparelho, em `Application Support/Saved`, fora do backup. ADR 0005.
   - **Perfil de gosto no aparelho** (22/10/2026): calculado na hora a partir da Biblioteca, com pesos curtir +3, ler até o fim +2, abrir +1, ▲ +2 e ▼ −2, o termo com metade do peso e meia-vida de 30 dias; "For You" só com 5 sinais, no Pro, e **Reset Taste Profile** grava `tably.taste.resetAt`.
   - **Posts completos em JSON:** lidos, curtidos e qualificações guardam a `Publication` inteira em JSON (`payload`), para a Biblioteca abrir offline pelo cache sem nova rede.
   - **Pro e a flag `pro`:** o app é Pro quando a flag remota `pro` está desligada (sem cobrança) ou há assinatura ativa (`ProGate.isPro`); é essa regra que liga "For You", os filtros e o salvar.
3. **Tratamento de erros:**
   - **Falha ao carregar os destaques:** `HomeModel.failure` mostra "No connection" (offline) ou "Couldn't load TabNews", com tentar de novo; se já havia posts, eles continuam.
   - **Falha no banco:** as gravações usam `try?`; um erro do SwiftData vira ausência de dado, sem mensagem.
   - **Salvar:** offline vira `.waiting` e o app retenta ao voltar à tela ativa; outro erro vira `.failed` ("Couldn't download") e retenta no próximo `downloadMissing()`.
   - **Imagem grande ou inválida:** é descartada sem avisar; uma imagem que falha por rede mantém o post como `.waiting`.
4. **Riscos:**
   - **Crescimento do banco** → limites de 500 leituras e 90 dias de saldo por conta, no `LibraryDatabase`.
   - **Duplicatas após a sincronização** → `newestPerKey` e a remoção dos extras ao ler e ao gravar curtidos, leituras e saldo.
   - **Custo do perfil de gosto** → calculado em `Task.detached(priority: .utility)`.
   - **Pro desligado no meio do uso** → "For You" e os filtros param de valer (`isProOn` falso, `filtersEnabled` falso), os salvos continuam legíveis e nada é apagado (24/10/2026).
5. **Known divergences** (o que diverge do playbook `byescaleira-sdd`; nada foi corrigido):
   - **`.fontDesign(.rounded)`** em `HomeScreen` e `LibraryScreen`; o playbook pede Bricolage nas ênfases e SF Pro no corpo. A exceção `display-font` do `.byescaleira-sdd.json` cobre a fonte até a fase B.
   - **Controle segmentado na Apple TV:** `LibraryScopeSection` usa `Picker` com `.pickerStyle(.segmented)` no tvOS (a auditoria `segmented-picker` aponta a Biblioteca). A correção é da fase C da migração.
   - **Gráfico próprio:** a evolução do saldo usa `Charts` direto (`BarMark` com `appTint`) e o token `.chartHeight`, sem passar pelos tokens e pela paleta de gráfico do `ByescaleiraCharts`.
   - **Cópias de peças que existem no byescaleira-kit:** `AdaptiveList`, `AdaptiveRow`, `AdaptiveStack`, `Chip`, `SymbolBadge`, `EmptyStateView`, `GuideSheet`, `GuideAction`, `GuidePage`, `Loading`, `RowActions`, `AmountLine` e `ModelHost`. Saem na fase B.
   - **`LibraryState` concentra responsabilidades:** histórico (lidos, curtidos, qualificações), segurança (ocultos e bloqueados), filtros de palavras e pedidos de navegação (`requestedScope`, `pendingBlock`) no mesmo tipo `@Observable`, em quatro arquivos; o playbook pede lógica por model de feature.
   - **Lógica e formatação na view:** `HomeBalanceSection` escolhe a cor do chip da semana (`isWeekChangeFlat`, `isWeekChangeNegative`) e `HomeHighlightsSection` decide qual estado desenhar e qual linha esconde do VoiceOver; `LibraryItemsSection` define a fonte do rodapé.
   - **Sem teste:** `HomeScreen`, `LibraryScreen`, `LibraryToolbar`, os guias de limpar e remover; `LibraryModel` nos escopos `saved` e `rated` (itens, atividade e `savedRevision`), `removeAllSaved`, `applyRequestedScope` com valor igual; `HomeModel.shownContinuing`, a variação negativa e "No change this week", `isLoadingBalance` e `refresh`; `LibraryState.setFilter` e `tably.filters.placesOff`; o caminho `syncs: true` do `LibraryDatabase` e a compatibilidade do esquema com CloudKit; `SavedLibrary.download` (a sessão efêmera, sem rede cara ou limitada) e `FileOfflineStore` com proteção de arquivo e exclusão do backup (o `post.json` não pede proteção explícita, ao contrário das imagens).
   - **Spec congelada desatualizada:** a `docs/dashboard.md` fala de três escopos ("Qualificados") e de "Para você" atrás da flag `pro`; o código tem quatro escopos (`Saved`, `Liked`, `Read`, `Rated`), a seção "From Your Sources" e "For You" no Pro. Vale o código.

## Structure

Targets e arquivos reais, em `TablyKit/Sources` e `TablyKit/Tests`:

- **`TablyDomain`:** `Library/BalanceTrend.swift` (com `BalanceRecord`), `LibraryRecords.swift` (`ReadingRecord`, `LikeRecord`, `VoteRecord`, `ReadingLayout`, `ReadingProgress`), `TasteProfile.swift`, `Saved.swift` (`SavedRecord`, `OfflinePost`, `SavedStore`, `OfflineStore`, `SavedImages`, stores em memória), `Filters.swift` (`FilterPlace`, `MutedTerm`, `TextFilter`); `Values/VoteDirection.swift`; `Repositories/LibraryStore` (protocolo e `MemoryLibraryStore`).
- **`TablyData`:** `Library/LibraryDatabase.swift` e as extensões `+Saved`, `+Safety`, `+Sources`, `+Voices`, `+Filters`; `LibraryEntities.swift` (`ReadEntity`, `LikeEntity`, `VoteEntity`, `BalanceEntity`, `SavedEntity`, `MutedEntity` e os de outras áreas); `FileOfflineStore.swift`; `OfflinePublicationRepository.swift`; `TablyDatabase.swift` (`cloudContainer`, `open(syncsLibrary:)`).
- **`FeatureCore`:** `Library/LibraryState.swift`, `LibraryState+Filters.swift`, `LibraryState+Safety.swift`, `SavedLibrary.swift`, `BlockGuide.swift`; `Session/SessionModel.swift` (grava o saldo do dia); `Navigation/AppSection.swift`; `Store/ProAccess.swift` e `ProShowcase.swift`; `Publications/PublicationRow.swift`, `PublicationLink.swift`, `PublicationSummary.swift`.
- **`FeatureHome`:** `HomeModel.swift`, `HomeModel+Library.swift`, `HomeModel+Text.swift`, `HomeScreen.swift`, `HomePreviewScreen.swift` (só em Debug).
- **`FeatureLibrary`:** `LibraryModel.swift`, `LibraryModel+Text.swift`, `LibraryScreen.swift`.
- **`FeatureContent`:** `ContentModel+Library.swift` (abrir, progresso, curtir, salvar) e a barra do post em `ContentScreen.swift`.
- **`AppShell`:** `SectionScreen.swift` monta o `HomeModel` e o `LibraryModel`; `TablyWindow.swift` cria o `LibraryState` e o `SavedLibrary`; `ProGate.swift` e `ProPresentation.swift` (liga `filtersEnabled` e atualiza os salvos ao voltar para a tela ativa); `DeepLink.swift` (`tably://home`, `tably://library`).
- **`Tably` (app):** `TablyApp.swift` decide `syncsLibrary()` (Pro e fora do simulador).
- **Testes:** `FeatureHomeTests/HomeModelTests`, `FeatureLibraryTests/LibraryModelTests`, `FeatureCoreTests` (`LibraryStateTests`, `SavedLibraryTests`, `FilterTests`, `LibrarySafetyTests`, `SessionBalanceTests`, `AppSectionTests`), `TablyDomainTests` (`ReadingProgressTests`, `BalanceTrendTests`, `TasteProfileTests`), `TablyDataTests` (`LibraryDatabaseTests`, `OfflineStoreTests`), `AppShellTests/DeepLinkTests`.

## Operations

1. **Regras puras do histórico:** `ReadingProgress` (0,1 a 0,9, 7 dias, 500 leituras), `ReadingLayout.progress` e `restoreOffset(for:)`, `BalanceTrend.weekChange` e `bars` (7 e 14 dias, mínimos de 2 e 3 registros), `TasteProfile` (pesos, meia-vida, 5 sinais, até 5 sugestões, `NLTagger` para os substantivos do título). Verificação: `ReadingProgressTests`, `BalanceTrendTests`, `TasteProfileTests`.
2. **Banco local:** `LibraryDatabase` (ator `@ModelActor`) guarda um registro por post, poda as leituras além de 500 e o saldo além de 90 dias por conta, remove duplicatas e filtra as qualificações por `owner`; `open(inMemory:syncs:)` escolhe a configuração privada do CloudKit ou a local. Depende de: 1. Verificação: `LibraryDatabaseTests`.
3. **Estado compartilhado:** `LibraryState.recordOpen`, `recordProgress` (no máximo a cada 2 s, nunca para trás, ignora comentário), `toggleLike`, `recordVote`, `removeLike`, `removeRead`, `clearReads`, `removeVotes`, e `revision` para recarregar. Depende de: 2. Verificação: `LibraryStateTests`.
4. **Salvos:** `SavedLibrary.save` grava o registro e baixa o post, os comentários e até 50 imagens `https` públicas (10 MB cada, 50 MB por post); `load` baixa o que falta e apaga arquivos órfãos; `refresh` roda ao voltar para a tela ativa. `FileOfflineStore` escreve cada salvo numa pasta temporária `.staging-<uuid>` e a move no lugar, para nunca ficar pela metade. Depende de: 2. Verificação: `SavedLibraryTests` e `OfflineStoreTests`.
5. **Saldo do dia:** o `SessionModel` grava um `BalanceRecord` toda vez que a conta carrega. Depende de: 2. Verificação: `SessionBalanceTests`.
6. **Início:** `HomeModel.load` busca Relevantes (publicados, sem anúncio nem comentário), `highlights` aplica a janela de 24 h e o filtro de ocultos e silenciados, `loadLibrary` lê histórico, qualificações, saldo e perfil, `shownContinuing`, `shownVotes`, `shownLikes` e `shownSuggestions` limitam a 3 e filtram, `start` recarrega depois de 10 min. Depende de: 3 e 5. Verificação: `HomeModelTests`.
7. **Biblioteca:** `LibraryModel.load` monta os itens do escopo mostrado (sem conta, `rated` cai em `liked`; sem `SavedLibrary`, `saved` não existe), `remove` age no escopo, `confirmClear` e `clearReads` limpam o histórico, `applyRequestedScope` atende o "See All" do Início, e o escopo fica em `tably.library.scope`. Depende de: 3 e 4. Verificação: `LibraryModelTests`.
8. **Filtro de palavras:** `TextFilter.matches` compara palavras inteiras sem caixa nem acento; `LibraryState.mute`, `unmute` e `setFilter(_:isOn:)`; só filtra com `filtersEnabled` (ligado pelo Pro). Depende de: 3. Verificação: `FilterTests`.
9. **Telas:** `HomeScreen` (`AdaptiveList`, Swift Charts, `refreshable`, `refreshCommand`, recarrega ao voltar à cena ativa) e `LibraryScreen` (lista plain, menu da barra, deslizar para remover, estados vazios com exemplo e `ProShowcaseSection` em "Saved" sem Pro). Depende de: 6 e 7. Verificação: `scripts/build.sh Debug` e `scripts/ui-test.sh` (sem teste unitário).

## Norms

- **Arquitetura:** `HomeModel` e `LibraryModel` são `@MainActor @Observable`, criados no `AppShell` por `ModelHost` e lidos por `@Environment`; lógica, cálculo e formatação nos models (`+Text`) e no domínio; as features `FeatureHome` e `FeatureLibrary` não se importam: o "See All" passa por `LibraryState.requestedScope` e `navigation.selectedSection`.
- **Código:** zero comentários, zero warnings, Swift Testing para a lógica; tokens do `TablyDesignSystem` (`.chartHeight`, `.rowHeight`, `.amountHero`).
- **Textos:** chaves em inglês no catálogo de 10 idiomas; datas e números com `.locale(.app)`; termos fixos "Library", "Like" e "Liked".
- **Design:** sem anéis (a evolução do saldo é um gráfico de barras e o progresso de leitura é uma barra); barras de ferramentas sem `.fill` (o coração é sempre `heart`); estados vazios com exemplo; confirmação por `GuideSheet`; Reduzir movimento respeitado.
- **Pro:** o Início e a Biblioteca mostram o `ProShowcaseSection` em vez de bloquear; o histórico é sempre grátis.
- **Apple TV só lê:** na TV há Início, Feed, Biblioteca, Ajustes e Busca, sem o botão de escrever; curtir fica no menu do post e o escopo da Biblioteca é um controle segmentado no topo.
- **Verificação:** `scripts/test.sh --affected` por commit; capturas no iPhone físico quando houver.

## Safeguards

- **Funcional:**
  - O Início mostra no máximo 3 destaques, 3 continuar lendo, 3 qualificações e 3 curtidos; "For You" mostra até 5.
  - "Continue Reading" só traz posts abertos nos últimos 7 dias com progresso de 0,1 até menos de 0,9; progresso nunca diminui.
  - O saldo de cada dia é uma leitura por conta (a mais recente do dia substitui a anterior); a variação da semana só existe com 2 ou mais registros, e as barras com 3 ou mais nos últimos 14 dias.
  - Qualificações são por conta; leituras, curtidos e salvos são do aparelho.
  - Comentário aberto não vira "lido".
  - "Rated" não existe sem conta.
  - "Remove" por linha não pede confirmação; "Clear History" e "Remove All Saved" pedem.
  - Sair da conta não apaga a Biblioteca.
- **Desempenho:**
  - 500 leituras e 90 dias de saldo por conta, no máximo.
  - O progresso de leitura grava no máximo a cada 2 s.
  - O Início recarrega o feed e a conta no máximo a cada 10 min ao voltar à tela, ou ao puxar para atualizar.
  - O perfil de gosto roda fora da fila principal (`.utility`).
  - Cada post salvo baixa até 50 imagens, de até 10 MB cada e 50 MB no total; a sessão de download dá 20 s por requisição e 60 s no total e não usa rede cara nem limitada.
- **Segurança e privacidade:**
  - O histórico, os curtidos, o saldo e os salvos ficam no aparelho; nada vai a servidor do Tably. A única saída é a sincronização pelo iCloud privado da própria pessoa, só no Pro e fora do simulador.
  - Só o registro dos salvos sincroniza; os arquivos baixados ficam em `Application Support/Saved`, excluídos do backup do iCloud; as imagens são gravadas com `.completeFileProtectionUntilFirstUserAuthentication` e o `post.json` com a proteção padrão do sistema.
  - Só imagens `https` de host público são baixadas: relativas, `http`, IP (`192.168.0.1`, `127.1`, `0x7f.0.0.1`, `[::1]`), `.local` e hosts sem ponto são recusados.
  - O perfil de gosto é calculado na hora, no aparelho, e nunca enviado; **Reset Taste Profile** só muda a data de corte.
  - O código desta área não escreve logs.
- **Integração e compatibilidade:**
  - Esquema SwiftData `TablyLibrary` (container `iCloud.tably`, banco privado): `ReadEntity`, `LikeEntity`, `VoteEntity`, `BalanceEntity`, `VoiceEntity`, `HiddenEntity`, `BlockEntity`, `SourceEntity`, `SavedEntity`, `MutedEntity`. Todo atributo tem valor padrão, sem `@Attribute(.unique)` e sem relações; mudar isso **QUEBRA** a sincronização entre aparelhos e exige migração e publicar o esquema em Production no CloudKit Console, passo do usuário.
  - Chaves de `UserDefaults`: `tably.library.scope` (`saved`, `liked`, `read` ou `rated`), `tably.filters.placesOff` (lista de `FilterPlace`) e `tably.taste.resetAt` (data). Renomear apaga a escolha da pessoa.
  - Deep links `tably://home` e `tably://library`; `tably://developer/home-sample` em Debug.
  - Chaves de texto em inglês, como "Today's Highlights", "Continue Reading", "Your Ratings", "Liked", "Clear History" e "Only ratings made in Tably appear here."; renomear sem o `scripts/strings.sh` deixa as traduções órfãs.
  - A `Publication` é guardada em JSON: mudar o `Codable` dela precisa continuar lendo os registros antigos.
- **Fora do escopo:**
  - Estatísticas de leitura, metas, notificações do painel e compartilhar a Biblioteca.
  - Histórico do saldo do TabNews anterior à instalação: a API não o fornece.
  - Sincronizar fora do iCloud, exportar ou importar a Biblioteca.
  - Qualificações feitas no site aparecerem em "Rated".
  - Salvar na Apple TV e gerenciar os salvos por pasta ou etiqueta.
