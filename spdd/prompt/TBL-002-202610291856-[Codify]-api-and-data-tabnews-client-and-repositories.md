# Cliente do TabNews, domínio e repositórios (como está hoje)

## Requirements

O app precisa falar com o TabNews sem que nenhuma tela conheça HTTP, cookie ou formato de resposta. O `TablyAPI` monta o pedido, manda pela rede e entende a resposta e o erro. O `TablyDomain` define o que o app sabe (publicações, comentários, pessoas, conta, erros) e os protocolos de repositório. O `TablyData` implementa esses protocolos sobre o cliente, guarda o login no Keychain e mantém um cache para ler sem internet. Quem usa lê o feed, abre posts, entra, vota, publica e edita; quando algo falha, vê um texto claro nos 10 idiomas, e sem internet continua lendo o que já abriu.

Este canvas registra o código como ele é. Cobre o `TablyAPI` inteiro, o `TablyDomain` do TabNews (entidades, valores, rascunhos, erros e protocolos) e a parte do `TablyData` que fala com o TabNews: conversão, falhas, gateway, repositórios, sessão, Keychain, cache e a montagem em `TablyDatabase`. Ficam em outros canvases: as telas (TBL-004 e TBL-005), as regras de conta e o pareamento da Apple TV (TBL-005), o editor e os rascunhos em tela (TBL-006), Biblioteca, Salvos e leitura offline (TBL-007), voz e Ouvir (TBL-008), segurança (TBL-009), Fontes (TBL-011), Em alta (TBL-012), Pro (TBL-013), atualização obrigatória e flags (TBL-015).

Definição de pronto:

- **Given** o servidor de produção `https://www.tabnews.com.br/api/v1` e o endpoint `GET /contents/<usuário>` com `strategy=new` e `page=2` **When** o cliente monta o pedido **Then** a URL é `https://www.tabnews.com.br/api/v1/contents/<usuário>?strategy=new&page=2`, o método é `GET`, o `Accept` é `application/json` e não há `Content-Type` nem corpo (`TabNewsRequestTests.buildsTheURLFromTheBasePathSegmentsAndQuery`, `readsWithoutABodyOrContentType`).
- **Given** um segmento de caminho vindo de terceiros, `a slug/with?marks` **When** o pedido é montado **Then** cada segmento é codificado e a URL termina em `a%20slug%2Fwith%3Fmarks` (`TabNewsRequestTests.encodesEachPathSegment`).
- **Given** uma escrita com corpo **When** o pedido é montado **Then** o `Content-Type` é `application/json` e o corpo usa chaves em snake_case, como `{"parent_id":"abc","title":"Olá"}`; quando há sessão, o único sinal é `Cookie: session_id=token`, sem `Authorization`, e `httpShouldHandleCookies` é falso (`TabNewsRequestTests.writesJSONWithSnakeCaseKeysAndTheJSONContentType`, `sendsTheSessionOnlyAsTheCookieHeader`).
- **Given** uma resposta 2xx com datas com milissegundos e sem eles **When** o cliente decodifica **Then** as duas formas viram `Date` e campo ausente vira `nil` (`TabNewsResponseTests.decodesSnakeCaseKeysAndBothDateFormats`, `missingFieldsDecodeAsNil`).
- **Given** os cabeçalhos `X-Pagination-Total-Rows: 254` e `Link` com `first`, `prev`, `next` e `last` nas páginas 1, 2, 4 e 9 **When** o cliente lê a página **Then** `PageInfo(totalRows: 254, first: 1, previous: 2, next: 4, last: 9)` e `hasMore` verdadeiro; na última página não há `next` e `hasMore` é falso; sem nenhum dos cabeçalhos a resposta não tem `PageInfo`, e o nome do cabeçalho vale em qualquer caixa (`PageInfoTests.readsEveryLinkAndTheTotal`, `theLastPageHasNoNext`, `readsTheHeadersInAnyCase`, `noPaginationHeadersMeansNoPage`).
- **Given** `Set-Cookie: session_id=<token>; Max-Age=2592000` **When** a resposta chega **Then** `SessionCookie.set` com validade de agora mais 2.592.000 s; com `session_id=invalid; Max-Age=-1` o resultado é `.cleared`; outros cookies ou nenhum cookie dão `nil` (`SessionCookieTests`).
- **Given** um 400 com o envelope `ValidationError` e `key` "slug" **When** o cliente falha **Then** `TabNewsError.server` com status 400, `name`, `key`, `type` "string.min" e `errorLocationCode` "MODEL:VALIDATOR:FINAL_SCHEMA" (`TabNewsResponseTests.turnsTheErrorEnvelopeIntoAServerError`).
- **Given** um 401 que apaga o cookie `session_id` **When** o cliente falha **Then** `isSessionExpired` é verdadeiro; **Given** um 401 de senha errada (`CONTROLLER:SESSIONS:POST_HANDLER:DATA_MISMATCH`) sem cookie apagado **Then** continua `server`, e não é sessão expirada (`TabNewsResponseTests.flagsTheExpiredSessionWhenTheCookieIsCleared`, `aWrongPasswordIsNotAnExpiredSession`).
- **Given** um 502 com corpo vazio, HTML ou `{}` **When** o cliente falha **Then** o erro é `.status(502)` (`TabNewsResponseTests.keepsOnlyTheStatusWithoutAReadableEnvelope`).
- **Given** falha de rede com `notConnectedToInternet` ou `timedOut` **When** o cliente falha **Then** `TabNewsError.transport` com o mesmo código; `URLError.cancelled` vira `CancellationError`; qualquer outra falha do transporte e resposta que não é HTTP viram `.invalidResponse` (`TabNewsResponseTests.keepsTheNetworkFailureCode`, `turnsACancelledRequestIntoCancellation`, `anyOtherTransportFailureIsAnInvalidResponse`, `rejectsAResponseThatIsNotHTTP`).
- **Given** um JSON 2xx em que `children_deep_count` vem como texto **When** o cliente decodifica **Then** `TabNewsError.decoding` com detalhe começando em `childrenDeepCount` (`TabNewsResponseTests.reportsTheFieldThatFailedToDecode`).
- **Given** uma edição de conteúdo ou de perfil sem nenhum campo **When** a rota é montada **Then** `TabNewsError.invalidRequest`, sem pedido; excluir manda `PATCH` com `{"status":"deleted"}`; apagar o link de origem manda `"source_url": null` (`ContentRoutesTests.refusesAnEmptyEdit`, `deletesByPatchingTheStatus`, `removesTheSourceLinkWithAnExplicitNull`, `UserRoutesTests.refusesAnEmptyProfileEdit`).
- **Given** o feed padrão `FeedQuery()` **When** `TabNewsPublicationRepository.feed` lê **Then** a query enviada é `strategy=relevant&with_root=true&with_children=false&page=1&per_page=30`, e uma resposta com total 42 e `rel="next"` na página 2 vira `Page` com 2 itens, `nextPage` 2, `totalCount` 42 (`TabNewsPublicationRepositoryTests.readsTheFeedPageWithItsTotals`, `TabNewsConversionTests.asksForTheRightKindOfPublication`).
- **Given** o payload do post "Como aprendi Swift em 30 dias" **When** é convertido **Then** `Publication` com status `.published`, tipo `.content`, `TabcoinTotals(balance: 12, credit: 14, debit: -2)` e `commentCount` 3; sem `id`, `slug` ou `owner_username` o item é descartado e nunca chega à tela (`TabNewsConversionTests.convertsAPublishedPost`, `dropsAPublicationWithoutIdSlugOrOwner`).
- **Given** a árvore de comentários com um comentário do meio não publicado **When** é convertida **Then** o nó vira `.hidden(id:replies:)` e as respostas ficam; `visibleCount` das duas raízes é 2 e 1 (`TabNewsConversionTests.keepsHiddenCommentsSoTheirRepliesStay`, `TabNewsPublicationRepositoryTests.readsThePublicationAndItsComments`).
- **Given** um pai que não está publicado, sem dono e sem slug **When** `parent(of:)` lê **Then** `TablyError.missingRecord` (`TabNewsPublicationRepositoryTests.aStrippedParentIsMissing`).
- **Given** uma pessoa logada e um voto para baixo **When** `vote(_:_:)` roda **Then** o corpo é `{"transaction_type":"debit"}`, o cookie vai junto e o resultado é `TabcoinTotals(balance: 13, credit: 15, debit: -2)` (`TabNewsPublicationRepositoryTests.votesWithTheSessionAndReturnsTheNewTotals`).
- **Given** o voto recusado **When** o servidor responde 400 sem chave e sem local **Then** `TablyError.voteLimit` ("You've rated this too many times. Try again in 72 hours."); com 422 `RATE_CONTENT:NOT_ENOUGH` é `.notEnoughTabcoins` ("You don't have enough tabcoins to rate this."); com 422 `TABCOINS:OWN_CONTENT` é `.ownContent` ("You can't rate your own content."); e um 400 de validação com chave mantém a mensagem do servidor em `.rejected` (`TabNewsPublicationRepositoryTests.aRefusedVoteSaysWhy`, `aVoteRefusedForAnotherReasonKeepsTheServerMessage`).
- **Given** um rascunho sem título, `PublicationDraft(body: "Sem título")` **When** `publish` roda **Then** `TablyError.onSave` e nenhum pedido sai do aparelho (`TabNewsPublicationRepositoryTests.anInvalidDraftNeverLeavesTheDevice`).
- **Given** rascunhos com título de 255 caracteres e corpo de 20.000 **When** são validados **Then** são válidos; com 256 e 20.001 os problemas são `.titleTooLong` e `.bodyTooLong`; link de origem só `http` ou `https` (`ftp://exemplo.com`, `exemplo.com` e `javascript:alert(1)` não valem) (`PublicationDraftTests.limitsTheTitleAndTheBody`, `acceptsOnlyWebAddressesAsTheSource`).
- **Given** um post com título e corpo com espaços nas pontas **When** vira corpo de envio **Then** vai aparado, e um comentário nunca leva título; ao editar sem link, `removesSourceUrl` é verdadeiro (`TabNewsConversionTests.sendsATrimmedPostAndACommentWithoutTitle`, `editingWithoutALinkRemovesTheOldOne`).
- **Given** erros do TabNews **When** `TabNewsFailure.map` traduz **Then** `notConnectedToInternet`, `timedOut` e `networkConnectionLost` viram `.offline`; `secureConnectionFailed` vira `.onFetch` (ou `.onSave` ao escrever); `DATA_MISMATCH` vira `.invalidCredentials`; `USER_NOT_ACTIVATED` vira `.accountNotActivated`; 403 `.notAllowed`, 404 `.missingRecord`, 429 `.tooManyRequests`, 500, 502 e 503 `.serverUnavailable`; `error-validation` vira `.rejected("\"slug\" deve conter no mínimo 1 caractere.")`; slug repetido `.titleInUse`; ganhos negativos `.publishingBlocked`; nome ou e-mail em uso `.usernameUnavailable` e `.emailUnavailable`; token vencido `.linkExpired` (`TabNewsFailureTests`).
- **Given** o login `signedOut` e um `Set-Cookie` novo **When** `SessionStore.apply` roda **Then** o token é guardado e o estado vira `.signedIn`; um token com validade 1 s no passado é apagado e conta como sem login; um token sem validade permanece; `.cleared` e `expire(token:)` com o mesmo token voltam a `.signedOut`; `expire(token: "old")` com o token "new" guardado não derruba o login novo; o fluxo `states()` só avisa mudança real, e um token de 60 s que vence 61 s depois avisa `.signedOut` (`SessionStoreTests`).
- **Given** uma conta sem token **When** `currentAccount()` roda **Then** devolve `nil` sem fazer pedido; com o cookie apagado em `GET /user` devolve `nil` e o estado vira `.signedOut` (`TabNewsAccountRepositoryTests.noTokenMeansNoAccountAndNoRequest`, `anExpiredSessionMeansNoAccount`).
- **Given** o login pedido **When** `POST /sessions` responde com cookie **Then** o cookie vira o token e o repositório lê `GET /user` com ele; sem cookie, usa o `token` do corpo (96 caracteres); se ler a conta falhar com 502 o login é desfeito (`TablyError.serverUnavailable`, estado `.signedOut`); senha errada deixa `.signedOut` com `.invalidCredentials` (`TabNewsAccountRepositoryTests.signingInKeepsTheCookieAndReadsTheAccount`, `signingInWithoutACookieUsesTheReturnedToken`, `aFailedAccountReadUndoesTheSignIn`, `aWrongPasswordKeepsItSignedOut`).
- **Given** sair, mesmo sem internet **When** `signOut()` roda **Then** o login local é apagado sempre; redefinir a senha também o apaga (`TabNewsAccountRepositoryTests.signingOutEndsTheSessionHereAndOnTheServer`, `signingOutOfflineStillSignsOutHere`, `resettingThePasswordEndsTheLocalSession`).
- **Given** a edição de perfil com biografia e notificações **When** `updateProfile` roda **Then** lê a conta atual, manda `PATCH` para o nome dela com `{"description":"Novo texto","notifications":false}` e devolve a conta atualizada (`TabNewsAccountRepositoryTests.editsTheProfileOfTheCurrentAccount`).
- **Given** um feed lido com sucesso e depois sem internet **When** `CachedPublicationRepository.feed` roda **Then** devolve a última página com `nextPage` 2, `totalCount` 40 e `source` `.cache(data)`; a página 2 nunca sai da cópia da 1 e falha com `.offline`; sem cópia continua `.offline`; qualquer outro erro, como `.missingRecord`, sobe mesmo com cópia (`CachedPublicationRepositoryTests`).
- **Given** 501 publicações gravadas **When** o cache limita **Then** ficam 500 e a mais antiga sai; as páginas de lista passam de seu limite de 50 sem tocar nos comentários; um arquivo de cache corrompido é apagado e recriado (`CacheStoreTests.keepsAtMostFiveHundredPublications`, `dropsTheOldestFeedPagesPastTheirLimit`, `aCorruptedCacheFileIsReplaced`).
- **Given** uma publicação editada ou excluída **When** o repositório com cache a processa **Then** editar grava a versão nova para leitura offline e excluir esquece a cópia (`CachedPublicationRepositoryTests.editingKeepsTheNewVersionForOfflineReading`, `deletingForgetsTheCachedCopy`).
- **Given** o `TablyDatabase` em memória **When** `repositories` é pedido **Then** `publications` é um `OfflinePublicationRepository` cuja base é o `CachedPublicationRepository` (`CachedPublicationRepositoryTests.theAppDatabaseReadsThroughTheCache`).
- **Given** uma conta com `post`, `comment` e `nuked` **When** `can(_:)` é consultado **Then** responde não para toda `Capability`; só `updateContent` traz `edit` e `vote`, e `updateOthersContent`, `banUser` ou `reviewFirewall` trazem `moderate` (`AccountTests.aNukedAccountCanDoNothing`, `TabNewsConversionTests.translatesFeaturesIntoCapabilities`, `moderationAndBansBecomeCapabilities`).

## Entities

```mermaid
classDiagram
  class TabNewsClient {
    +TabNewsServer server
    +send(endpoint, session) TabNewsResponse
    +request(endpoint, session) URLRequest
  }
  class Endpoint~Value~ {
    +HTTPMethod method
    +String[] path
    +URLQueryItem[] query
    +Data body
    +String accept
  }
  class TabNewsResponse~Value~ {
    +Value value
    +Int status
    +PageInfo page
    +SessionCookie session
  }
  class PageInfo {
    +Int totalRows
    +Int first
    +Int previous
    +Int next
    +Int last
  }
  class SessionCookie {
    <<enum>>
    set(token, expiresAt)
    cleared
  }
  class TabNewsError {
    <<enum>>
    invalidRequest
    invalidResponse
    transport(code)
    status(Int)
    server(status, problem)
    sessionExpired(problem)
    decoding(String)
  }
  class TabNewsProblem {
    +String name
    +String message
    +String key
    +String type
    +String errorLocationCode
  }
  class ContentPayload
  class UserPayload
  class TabNewsGateway {
    +read(endpoint) TabNewsResponse
    +write(endpoint) TabNewsResponse
  }
  class SessionStore {
    <<actor>>
    +token() String
    +apply(cookie)
    +expire(token)
    +states() SessionState stream
  }
  class StoredSession {
    +String token
    +Date expiresAt
  }
  class CredentialStore {
    <<protocol>>
    read()
    write(session)
    delete()
  }
  class PublicationRepository {
    <<protocol>>
  }
  class AccountRepository {
    <<protocol>>
  }
  class PersonRepository {
    <<protocol>>
  }
  class CachedPublicationRepository
  class CacheStore {
    <<actor>>
  }
  class Publication {
    +String id
    +PublicationReference reference
    +Status status
    +Kind kind
    +TabcoinTotals tabcoins
    +Int commentCount
  }
  class CommentNode {
    <<enum>>
    comment(Publication, replies)
    hidden(id, replies)
  }
  class Person {
    +String id
    +String username
    +String bio
  }
  class Account {
    +Person person
    +Bool notifications
    +Set~Capability~ capabilities
    +can(capability) Bool
  }
  class FeedQuery {
    +Order order
    +Scope scope
    +Int page
    +Int pageSize
    +Bool isCached
  }
  class Page~Item~ {
    +Item[] items
    +Int nextPage
    +Int totalCount
    +Source source
  }
  class PublicationDraft {
    +String title
    +String body
    +String sourceURL
    +Status status
    +Problem[] problems
  }
  class TablyError {
    <<enum>>
  }
  TabNewsClient --> Endpoint
  TabNewsClient --> TabNewsResponse
  TabNewsResponse --> PageInfo
  TabNewsResponse --> SessionCookie
  TabNewsClient ..> TabNewsError
  TabNewsError --> TabNewsProblem
  TabNewsGateway --> TabNewsClient
  TabNewsGateway --> SessionStore
  SessionStore --> CredentialStore
  CredentialStore --> StoredSession
  TabNewsGateway ..> ContentPayload
  TabNewsGateway ..> UserPayload
  CachedPublicationRepository ..|> PublicationRepository
  CachedPublicationRepository --> CacheStore
  PublicationRepository --> Page
  PublicationRepository --> FeedQuery
  PublicationRepository --> PublicationDraft
  Page --> Publication
  CommentNode --> Publication
  AccountRepository --> Account
  Account --> Person
  PersonRepository --> Person
  PublicationRepository ..> TablyError
```

- **`TabNewsClient`, `Endpoint`, `TabNewsResponse`:** o cliente é um `struct` sem estado de login; recebe o token a cada `send(_:session:)` e devolve valor, status, `PageInfo?` e `SessionCookie?`. O `Endpoint` carrega método, caminho por segmentos, query, corpo, `Accept` e o decodificador. O servidor é `TabNewsServer.production` (`https`, `www.tabnews.com.br`, `/api/v1`) e pode ser trocado nos testes.
- **Payloads (`ContentPayload`, `UserPayload`, `SessionPayload`, `TabcoinsPayload`, `TokenPayload`, `AdPayload`, `StatusPayload`, `VotesGraphPayload`, `ClockPayload`, `AnalyticsPayload`, `MigrationPayload`, `FirewallEventPayload`, `EventPayload`):** todo campo é opcional. `ContentStatus`, `ContentKind`, `UserFeature` (28 permissões) e `EventKind` caem em `.unknown` pelo `FallbackDecodable`. `JSONValue` e `FlexibleValue` absorvem campos sem forma fixa.
- **Corpos e consultas (`NewContentBody`, `ContentUpdateBody`, `UserUpdateBody`, `ContentListQuery`, `PageQuery`, `SponsoredQuery`, `RecoveryTarget`, `FirewallReview`, `TabcoinsTransaction`):** só vão no corpo os campos preenchidos; `ContentUpdateBody.removesSourceUrl` é o único jeito de mandar `null`.
- **`TabNewsError` e `TabNewsProblem`:** o erro do cliente, decidido por status, `key` e `errorLocationCode`, nunca pela mensagem.
- **`TabNewsGateway`:** lê o token, manda, guarda o cookie renovado, esquece a sessão expirada e traduz o erro para `TablyError`. A sessão entra pelo protocolo interno `SessionAccess`.
- **`SessionStore`, `CredentialStore`, `StoredSession`:** o `actor` é o único dono do login. `KeychainCredentialStore` e `MemoryCredentialStore` implementam o cofre.
- **`Publication`, `PublicationReference`, `TabcoinTotals`, `CommentNode`:** `Publication` guarda `status` (`draft`, `published`, `deleted`, `firewall`, `unknown`) e `kind` (`content`, `ad`, `unknown`); `acceptsActions` só vale para publicada e de tipo conhecido. Os três são `Codable` para o cache guardar o domínio direto.
- **`Person`, `Account`, `Capability`:** `Capability` tem `post`, `comment`, `edit`, `vote`, `editProfile`, `moderate` e `nuked`; `Account.can(_:)` responde não para tudo quando há `nuked`.
- **`FeedQuery`, `Page`:** `FeedQuery` limita página a no mínimo 1 e tamanho a 1...100 (padrão 30); `Page.source` é `.network` ou `.cache(Date)`.
- **`PublicationDraft`, `ComposeTarget`, `LocalDraft`, `SentDraft`, `ProfileChanges`:** `PublicationDraft` repete as regras do TabNews para validar antes de enviar; os outros são dados do editor e do perfil.
- **`TablyError`:** 31 casos, com texto por `String(appLocalized:)`; `.rejected` e `.badRequest` carregam a mensagem do servidor.
- **`Repositories`, `RepositoryProvider`:** `Repositories` agrega os 15 repositórios do app; `TablyDatabase` o monta.

## Approach

1. **Estratégia da solução:** três camadas. O `TablyAPI` é o motor sem dependências e o único que importa `URLSession`; o `TablyDomain` define entidades e protocolos; o `TablyData` implementa os protocolos sobre o cliente. As features só enxergam os protocolos de `Repositories`. Cada rota do TabNews é uma função estática de `TabNewsRoutes` que devolve um `Endpoint` tipado, testada sem rede por um `StubTransport` com fixtures gravadas do código oficial (commit `11aa57b`).
2. **Decisões** (datas em `docs/decisions.md`):
   - **Contrato pelo código oficial, sessão por cookie, cliente não oficial** (20 e 21/10/2026; ADR 0003): não há servidor de teste, então o contrato é o código do TabNews. O cliente não guarda sessão e desliga os cookies automáticos (`httpShouldHandleCookies = false`, sessão efêmera sem `HTTPCookieStorage`).
   - **"Sessão expirada" é o 401 que apaga o cookie** (20/10/2026): o 401 de senha errada não apaga cookie, então a mensagem nunca decide.
   - **Cancelamento continua cancelamento** (20/10/2026): `URLError.cancelled` vira `CancellationError`, para os models usarem `catch is CancellationError`.
   - **Datas com e sem milissegundos** (20/10/2026): o decodificador aceita as duas formas.
   - **Todo campo opcional, enum desconhecido vira `.unknown`** (21/10/2026): o TabNews omite campos por rota; quem decide o obrigatório é a conversão.
   - **Excluir é editar** (21/10/2026): `deleteContent` manda `PATCH` com `status: "deleted"`; `updateContent` recusa corpo vazio.
   - **As rotas de moderação e administração estão no cliente** (21/10/2026), mas nenhuma tela as chama (ver Known divergences).
   - **Criar conta pelo site** (24/10/2026; ADR 0008): saíram `TabNewsRoutes.createUser`, `NewUserBody` e `AccountRepository.signUp`; a ativação continua.
   - **Entidade `Publication`, não `Content`** (21/10/2026): evita sombrear o `Content` do SwiftUI.
   - **Domínio decide o obrigatório** (21/10/2026): item sem `id`, `slug` ou dono é descartado.
   - **Um gateway concentra o envio** (21/10/2026): token, cookie renovado, expiração e tradução do erro num lugar só.
   - **Escopo do feed explícito** (21/10/2026): posts, comentários ou tudo viram `with_root` e `with_children` sempre preenchidos.
   - **`SessionStore` é o dono do login** (21/10/2026): Keychain só neste aparelho; sair sempre sai; o estado é um fluxo (`sessionStates()`).
   - **Cache em banco próprio, fora do iCloud** (21/10/2026): "TablyCache", sem CloudKit; só a falta de internet cai para o cache.
   - **Rascunho inválido não sai do aparelho** (21/10/2026): `publish` e `edit` conferem `isValid` e devolvem `.onSave`.
3. **Tratamento de erros:** o cliente devolve `TabNewsError`; o `TabNewsFailure` o traduz para `TablyError` com `writing` escolhendo entre `.onFetch` e `.onSave`. Cancelamento e `TablyError` passam sem mudança. O 400 sem chave e sem local, só com mensagem, vira `.badRequest(mensagem)` e o voto o converte em `.voteLimit`; as outras validações de 400 e 422 mostram a mensagem do servidor em `.rejected`. A leitura da conta logo depois de entrar desfaz o login se falhar. Falhas de gravação do cache são ignoradas (`try?`), e um cache que não abre é recriado ou fica em memória.
4. **Riscos:**
   - O TabNews muda sem aviso (campos, rotas, desafio do Cloudflare no cadastro) → campos opcionais, `.unknown` e erro pelo código.
   - Sessão derrubada por pedido antigo → `expire(token:)` só apaga o token que foi enviado.
   - Lista em cache mostra versão anterior após editar offline → editar grava a publicação, mas não reescreve as listas guardadas.
   - Contrato sem servidor de teste → testes com fixtures gravadas do código oficial.
5. **Known divergences** (do playbook `byescaleira-sdd`; nada foi corrigido):
   - **Texto do servidor sem tradução:** `TablyError.rejected` e `.badRequest` mostram a mensagem do TabNews em português nos 10 idiomas (decisão de 21/10/2026), em desacordo com a regra de catálogo único traduzido.
   - **Código sem chamador:** `sponsored`, `status`, `votesGraph`, `clock`, `analytics`, `users`, `banUser`, `pendingMigrations`, `runMigrations`, `firewallEvent`, `reviewFirewall` e `rss` não são usados por nenhum ponto do app; só os testes os exercitam.
   - **Sem teste:** `KeychainCredentialStore`, `URLSessionTransport`, `MemoryCredentialStore` direto, `TablyDatabase.open` além da verificação da cadeia do cache, o texto de `TablyError.titleInUse`, `.publishingBlocked`, `.badRequest` e `.pairing*` no `TablyErrorTests`, e os limites do `CacheStore` para os tipos `source` (60) e `topics` (3), que só aparecem aqui como código.
   - **Efeito colateral em leitura:** a propriedade `SessionStore.currentToken` apaga o token vencido e anuncia mudança dentro de um getter.
   - **Alvo largo:** o `TablyDomain` e o `TablyData` reúnem, além do TabNews, Biblioteca, Fontes, voz, Em alta, Pro e atualização (cobertos pelos outros canvases), e `Repositories` tem 15 campos.
   - **Exceção de auditoria:** `TablyDomain/Localization` (`AppLanguage`, `LanguageSetting`) veio do template e é a exceção `foreign-localization` do ADR 0010, com saída planejada na fase B.
   - **Spec congelada defasada:** `docs/api.md` fala em 34 combinações de método e caminho, mas `TabNewsRoutes` tem 32 funções (`POST /users` saiu em 24/10/2026), e `docs/data.md` descreve três limites de cache, mas `CacheStore.ListKind` tem quatro tipos de lista (`page`, `comments`, `source`, `topics`).

## Structure

Targets e dependências: `TablyAPI` não depende de nenhum outro; `TablyDomain` não depende de `TablyAPI` nem de `TablyData`; `TablyData` depende de `TablyAPI` e `TablyDomain`. Nenhuma feature importa `TablyAPI` nem `TablyData` (o `Package.swift` não os lista nas dependências delas); só o `AppShell` importa `TablyData`, e `TablyServices` abre `TablyDatabase.open(syncsLibrary:)` e injeta `Repositories`.

- `TablyKit/Sources/TablyAPI`, motor e transporte: `TabNewsClient`, `TabNewsServer`, `Endpoint`, `HTTPMethod`, `TabNewsTransport`, `URLSessionTransport`, `TabNewsCoding`, `TabNewsResponse`, `TabNewsError`, `TabNewsProblem`, `PageInfo`, `SessionCookie`, `FallbackDecodable`, `FlexibleValue`, `JSONValue`.
- `TablyKit/Sources/TablyAPI`, rotas: `TabNewsRoutes`, `TabNewsRoutes+Contents`, `TabNewsRoutes+Users`, `TabNewsRoutes+System`.
- `TablyKit/Sources/TablyAPI`, respostas e corpos: `ContentPayload`, `ContentStatus`, `ContentKind`, `UserPayload`, `UserFeature`, `SessionPayload`, `TokenPayload`, `TabcoinsPayload`, `TabcoinsTransaction`, `AdPayload`, `StatusPayload`, `VotesGraphPayload`, `ClockPayload`, `AnalyticsPayload`, `AnalyticsSeries`, `MigrationPayload`, `FirewallEventPayload`, `EventPayload`, `EventKind`, `FirewallReview`, `NewContentBody`, `ContentUpdateBody`, `UserUpdateBody`, `RecoveryTarget`, `ContentListQuery`, `PageQuery`, `SponsoredQuery`.
- `TablyKit/Sources/TablyDomain`: `Entities/` (`Publication`, `PublicationReference`, `CommentNode`, `Person`, `Account`, `Capability`, `TabcoinTotals`), `Values/` (`FeedQuery`, `Page`, `SessionState`, `VoteDirection`, `AccountRules`, `EmailLink`, `TablyCalendar`, `YearMonth`), `Drafts/` (`PublicationDraft`, `ComposeTarget`, `LocalDraft`, `SentDraft`, `ProfileChanges`), `Repositories/` (`PublicationRepository`, `PersonRepository`, `AccountRepository`, `DraftStore` com `MemoryDraftStore`, `Repositories`, `RepositoryProvider`) e `TablyError.swift`.
- `TablyKit/Sources/TablyData/TabNews`: `TabNewsConversion`, `TabNewsFailure`, `TabNewsGateway`, `TabNewsPublicationRepository`, `TabNewsPersonRepository`, `TabNewsAccountRepository`, `SessionStore`, `SessionAccess`, `CredentialStore` (com `StoredSession`), `KeychainCredentialStore`, `MemoryCredentialStore`.
- `TablyKit/Sources/TablyData/Cache`: `CacheStore`, `CachedPublicationEntity`, `CachedListEntity`, `CachedPublicationRepository` (com `CachedPage` e `CacheKey`).
- `TablyKit/Sources/TablyData/Drafts/FileDraftStore.swift` e `TablyKit/Sources/TablyData/TablyDatabase.swift`.
- Testes: `TablyKit/Tests/TablyAPITests` (um arquivo por assunto, `StubTransport`, 25 fixtures JSON), `TablyKit/Tests/TablyDataTests` (`TabNewsConversionTests`, `TabNewsFailureTests`, `TabNewsPublicationRepositoryTests`, `TabNewsAccountRepositoryTests`, `SessionStoreTests`, `CacheStoreTests`, `CachedPublicationRepositoryTests`, `FileDraftStoreTests`, com `TabNewsDoubles` e `CacheDoubles`) e `TablyKit/Tests/TablyDomainTests` (`PublicationTests`, `PublicationDraftTests`, `FeedQueryTests`, `AccountTests`, `AccountRulesTests`, `EmailLinkTests`, `TablyErrorTests`).

## Operations

1. **Domínio (`TablyDomain`):** entidades `Publication`, `CommentNode`, `Person`, `Account`; valores `FeedQuery` (página mínima 1, tamanho 1...100, padrão 30), `Page`, `SessionState`; `PublicationDraft` com `problems` e `isValid`; os protocolos `PublicationRepository`, `PersonRepository`, `AccountRepository`; `TablyError` com `errorDescription`. Verificação: `scripts/test.sh --affected` (`PublicationTests`, `PublicationDraftTests`, `FeedQueryTests`, `AccountTests`, `TablyErrorTests`).
2. **Transporte e codificação (`TablyAPI`):** `TabNewsCoding` (snake_case, datas ISO-8601 com e sem fração), `TabNewsServer.url` (codifica cada segmento), `Endpoint`, `URLSessionTransport` (sessão efêmera, sem cookies, 30 s), `PageInfo` (cabeçalhos `X-Pagination-Total-Rows` e `Link`), `SessionCookie` (`Set-Cookie` com `Max-Age`). Verificação: `scripts/test.sh --affected` (`TabNewsRequestTests`, `PageInfoTests`, `SessionCookieTests`).
3. **Cliente (`TablyAPI`):** `TabNewsClient.send(_:session:)` monta o pedido, carrega, verifica cancelamento, separa 2xx de não 2xx, lê o envelope `TabNewsProblem`, separa `sessionExpired` de `server` e `status`, e decodifica com o caminho do campo em `decoding`. Depende de: 2. Verificação: `scripts/test.sh --affected` (`TabNewsResponseTests`).
4. **Rotas e payloads (`TablyAPI`):** `TabNewsRoutes+Contents`, `+Users`, `+System`, os payloads, os corpos e `FallbackDecodable`. Recusam corpo vazio em `updateContent` e `updateUser`. Depende de: 3. Verificação: `scripts/test.sh --affected` (`ContentRoutesTests`, `UserRoutesTests`, `SystemRoutesTests`, `ContentPayloadTests`, `UserPayloadTests`, `SystemPayloadTests`, `ModerationPayloadTests`).
5. **Conversão e falhas (`TablyData`):** `TabNewsConversion` (payload para domínio, `Capability`, consulta do feed, corpos de envio) e `TabNewsFailure.map(_:writing:)`. Depende de: 1 e 4. Verificação: `scripts/test.sh --affected` (`TabNewsConversionTests`, `TabNewsFailureTests`).
6. **Sessão (`TablyData`):** `CredentialStore`, `KeychainCredentialStore` (serviço `com.byescaleira.tably.session`, conta `session_id`, `kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly`, `kSecAttrSynchronizable` falso, `kSecUseDataProtectionKeychain`), `MemoryCredentialStore` e o `actor SessionStore` (`token()`, `storedSession()`, `apply`, `expire(token:)`, `store`, `stage`, `publish`, `clear`, `states()`). Depende de: 1. Verificação: `scripts/test.sh --affected` (`SessionStoreTests`).
7. **Gateway e repositórios (`TablyData`):** `TabNewsGateway` (`read` e `write`), `TabNewsPublicationRepository`, `TabNewsPersonRepository`, `TabNewsAccountRepository` (entrar, sair, ativar, confirmar e-mail, pedir e redefinir senha, editar perfil; no tvOS `signOut` só apaga o login local). Depende de: 5 e 6. Verificação: `scripts/test.sh --affected` (`TabNewsPublicationRepositoryTests`, `TabNewsAccountRepositoryTests`).
8. **Cache (`TablyData`):** `CacheStore` (`@ModelActor`, schema `CachedPublicationEntity` e `CachedListEntity`, limites 500 publicações e, por tipo de lista, 50 páginas, 100 comentários, 60 fontes e 3 temas), `CachedPublicationRepository` e `CacheKey` (`feed.relevant.posts.1.30`, `contents.<usuário>.<ordem>.<escopo>.<página>.<tamanho>`, `comments.<usuário>/<slug>`). Depende de: 7. Verificação: `scripts/test.sh --affected` (`CacheStoreTests`, `CachedPublicationRepositoryTests`).
9. **Integração (`TablyData`):** `TablyDatabase.open(inMemory:syncsLibrary:)` escolhe o cofre (Keychain ou memória), abre o cache e monta `repositories` com o mesmo gateway e a mesma sessão; `publications` é `OfflinePublicationRepository` sobre `CachedPublicationRepository` sobre `TabNewsPublicationRepository`. Depende de: 6, 7 e 8. Verificação: `scripts/test.sh --affected` (`CachedPublicationRepositoryTests.theAppDatabaseReadsThroughTheCache`).

## Norms

- **Regra 1:** nomes de tipos, chaves de texto e commits em inglês; prosa e este canvas em pt-BR.
- **Regra 3:** features não importam `TablyAPI` nem `TablyData`; pedem protocolos de `Repositories` (e o `TablyDomain` não depende deles). Um tipo público por arquivo.
- **Regra 4:** zero comentários, zero warnings, tokens em vez de números soltos; Swift Testing (`@Test`, `#expect`, `#require`) em todo teste, sem rede e sem Keychain (transporte falso e cofre em memória).
- **Regra 6:** `TablyError.errorDescription` usa `String(appLocalized:)` com chaves em inglês e catálogo de 10 idiomas todos `translated`; o inglês é a língua primária.
- **Segurança de sessão:** o token só existe no Keychain deste aparelho, sem iCloud Keychain, e nunca em log, `UserDefaults` ou cache.
- **Erro pelo código:** decidir por `status_code`, `key` e `error_location_code`, nunca pela mensagem.
- **Cancelamento:** `CancellationError` sobe sem virar `TablyError`.
- **Regra 7:** `scripts/test.sh --affected` durante o trabalho; a suíte inteira só no fim da fase.
- **Regra 10:** o `.byescaleira-sdd.json` e os ADRs valem; a exceção de `foreign-localization` fica coberta pelo ADR 0010.
- **TV só lendo (ADR 0004):** `signOut` no tvOS não faz pedido; a Apple TV não cria conta nem escreve no TabNews.

## Safeguards

- **Funcional:**
  - `per_page` fica entre 1 e 100 (padrão 30) e `page` nunca abaixo de 1.
  - Rascunho inválido (título vazio em post, título acima de 255, corpo acima de 20.000, link de origem que não seja `http` ou `https` com até 2.000 caracteres) nunca gera pedido.
  - Edição de conteúdo ou perfil sem campo nunca gera pedido.
  - Item sem `id`, `slug` ou dono nunca chega à tela.
  - Conta `nuked` não pode nenhuma `Capability`.
  - Sair apaga o login local mesmo sem internet.
  - Erro que não é "sem internet" nunca cai para o cache.
- **Desempenho:**
  - O tempo limite de cada pedido é 30 s.
  - O cache guarda no máximo 500 publicações, 50 páginas de feed, 100 árvores de comentários, 60 leituras de fontes e 3 listas de temas.
  - O app nunca deixa de abrir por causa do cache: arquivo que não abre é recriado, e se nem assim abrir o cache fica em memória.
- **Segurança e privacidade:**
  - O cliente nunca envia cookie automático nem guarda `HTTPCookieStorage`; o único sinal de sessão é `Cookie: session_id=<token>`.
  - Nenhum token, senha ou e-mail vai para log nem para o cache; o cache guarda só conteúdo público do TabNews.
  - O Keychain usa `kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly` e `kSecAttrSynchronizable` falso, e o banco de cache não usa CloudKit.
  - Token vencido pela validade guardada não é enviado e é apagado.
  - Os arquivos de rascunho gravam com `completeFileProtection`.
- **Integração e compatibilidade:**
  - A versão publicada lê o Keychain (serviço `com.byescaleira.tably.session`, conta `session_id`), o banco de cache "TablyCache", o container `iCloud.tably` (`TablyDatabase.cloudContainer`), os rascunhos em `Application Support/Drafts/` (arquivos com nome SHA-256 da chave e `sent.json`) e as chaves de depuração `tably.developer.emptySources` e `tably.developer.sampleVoices` (só em `DEBUG`).
  - Rotas lidas: `https://www.tabnews.com.br/api/v1` com `contents`, `contents/<usuário>`, `contents/<usuário>/<slug>` (e `children`, `parent`, `root`, `thumbnail`, `tabcoins`), `sessions`, `user`, `users/<usuário>`, `activation`, `email-confirmation` e `recovery`. Mudar o caminho, a ordem da query ou o nome de uma chave do corpo quebra o TabNews em produção.
  - As chaves de `CacheKey` e as entidades `CachedPublicationEntity` e `CachedListEntity` mudam só com migração do cache (que pode ser apagado sem perda).
  - Não há **QUEBRA** neste canvas, porque ele descreve o código existente.
- **Fora do escopo:**
  - Corrigir qualquer divergência listada.
  - Telas, models de feature, editor, pareamento da Apple TV, Biblioteca, Fontes, voz, Em alta e Pro.
  - Servidor de teste, nova dependência de rede, cache de imagem, sincronização do cache com o iCloud ou escrita offline.
  - Rotas novas do TabNews ou criação de conta pela API (ADR 0008).
