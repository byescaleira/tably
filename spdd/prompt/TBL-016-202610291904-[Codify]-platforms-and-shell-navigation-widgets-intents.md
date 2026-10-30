# Plataformas, casca do app e navegação (como está hoje)

## Requirements

A pessoa usa o Tably em iPhone, iPad, Mac, Apple TV e Vision Pro com o mesmo código, e em cada um espera que o app se comporte como os apps do sistema: abas no iPhone, lista e leitura lado a lado em tela larga, menus e atalhos no Mac, leitura de longe com o controle remoto na Apple TV. Ela também espera que um link `tably://...` abra o lugar certo e que um endereço do TabNews dentro do app abra o post ou o perfil no próprio Tably. A casca (`AppShell`) junta as features sem que elas se importem, e a navegação (`Route`, `AppSection`, `TablyNavigation`, `TablyDestination`) é o único canal entre elas.

Este canvas registra o código como ele é. Cobre `TablyKit/Sources/AppShell` (janela, abas, pilhas, divisão em duas colunas, links, folhas de conta e de Pro, splash, menus do Mac), `FeatureCore/Navigation` (rotas, abas, destino, ações de fechar e atualizar, ligação com endereços do TabNews), o app `Tably/` (`TablyApp`, `Info.plist`, entitlements, alvos e plataformas do projeto) e os testes de interface de layout. **O app não tem widgets nem App Intents**: nenhum alvo de widget existe no projeto, o catálogo `AppShortcuts.xcstrings` está vazio e nenhum código importa `WidgetKit` ou `AppIntents`. Eles estão nos planos (fase 12, ADR 0005) e, quando existirem, ganham canvas próprio. O leitor paginado da Apple TV (paginação e progresso) está descrito no canvas TBL-004; aqui entra a parte de plataforma dele.

Definição de pronto:

- **Given** o link `tably://settings`, `tably://feed`, `tably://library`, `tably://search` ou `tably://home` **When** `DeepLink(url:)` interpreta **Then** abre a aba de mesmo nome (`.section(.settings)` etc.); `tably://account` também abre Ajustes; `tably://account/sign-in` abre a folha `.signIn` e `tably://account/recovery` a folha `.recovery(email: nil)`, ambas em Ajustes; `tably://account/sign-up` abre `.signUp` em Ajustes (na Apple TV, só a aba); `tably://publish` abre `.drafts` sobre o Início (na Apple TV, só o Início) (`DeepLinkTests.opensTheRightPlace`; a ramificação da Apple TV não é exercida pelos testes).
- **Given** `tably://filipe/como-aprendi-swift` **When** o link é lido **Then** abre o post `PublicationReference(username: "filipe", slug: "como-aprendi-swift")` no Início; `tably://unknown` abre o perfil `unknown`; `tably://recentes` (nome reservado do TabNews) e `tably://items/new` abrem o Início (`DeepLinkTests.opensTheRightPlace`). Os nomes `account`, `home`, `feed`, `publish`, `library`, `items`, `settings`, `search` e `developer` nunca viram perfil.
- **Given** um endereço com outro esquema **When** `DeepLink.handles` pergunta **Then** só `tably` é tratado (`DeepLinkTests.ignoresOtherSchemes`). Em Debug, `tably://developer/markdown` abre `.markdownPreview` e `tably://developer/profile-editor` abre `.profileEditorPreview` em Ajustes, e um destino de desenvolvedor desconhecido cai no Início (`DeepLinkTests.opensTheMarkdownPreviewInDevelopment`).
- **Given** `https://www.tabnews.com.br/filipe/como-aprendi-swift` **When** `TabNewsLink.route(for:)` lê **Then** devolve o post; `https://tabnews.com.br/filipe`, `/filipe/conteudos/2` e `/filipe/comentarios` devolvem o perfil `filipe`; a página inicial, `/recentes`, `/recentes/pagina/2`, `/publicar`, `/rss`, `/rss.xml`, `/favicon.ico`, o nome curto `ab`, `https://github.com/...` e `mailto:...` devolvem `nil` e ficam com o sistema (`TabNewsLinkTests`).
- **Given** a janela com 800 pt de largura **When** a pessoa abre um perfil no Feed **Then** o caminho do Feed ganha `.person(username: "filipe")` e a coluna de leitura fica vazia; **Given** 1.200 pt **When** abre um post no Feed **Then** `reading[.feed]` guarda a rota e a lista fica ao lado; abrir de dentro da leitura (`fromReading: true`) empilha na coluna; abrir outro post da lista troca a leitura (novo `id`) e zera a pilha da coluna (`NavigationTests.pushesInCompactWidth`, `listsReadInTheWideColumnAndOpeningAgainSwapsThePost`). Na Apple TV nunca há coluna de leitura (`opensRoutesBeside` falso).
- **Given** um post lido ao lado e a janela que encolhe para 700 pt **When** `fit(width:)` roda **Then** a leitura e a pilha da coluna vão para a pilha da aba (`[post, perfil]`); a janela que alarga para 1.200 pt faz o caminho inverso (`NavigationTests.narrowingTheWindowMovesTheReadingIntoTheStack`, `wideningTheWindowMovesTheStackIntoTheReading`). O limite é a largura de 960 pt (`readableColumn` 560 mais `inspectorIdeal` 400, fora da Apple TV).
- **Given** o tamanho de texto de acessibilidade **When** a janela tem 1.200 pt **Then** a divisão não acontece e o post fica na pilha; voltando ao tamanho normal a divisão volta (`NavigationTests.accessibilitySizesKeepOneColumn`). O Início, os Ajustes e a Busca empilham mesmo em tela larga (`dashboardsPushEvenWhenWide`).
- **Given** a coluna de leitura com um post e um perfil empilhado **When** a pessoa fecha **Then** o primeiro fechar volta ao post, o segundo esvazia a coluna e ela mostra "Choose a Post" ("Posts you pick in the list open here.") (`NavigationTests.closingTheReadingColumnStepsBackThenEmpties`; o texto da coluna vazia é conferido em `FeedLayoutTests.testAWideWindowReadsBesideTheList`, em janela de 960 pt ou mais).
- **Given** o Feed aberto num iPad deitado **When** a janela passa de retrato para paisagem **Then** a linha do feed continua inteira dentro da janela (`FeedLayoutTests.testTheFeedFitsTheReadingColumnInLandscape`).
- **Given** `tably://publish` ou o botão "New Post" aberto duas vezes na aba atual **When** `openDrafts()` roda **Then** a rota `.drafts` entra uma só vez (na pilha ou na coluna de leitura, conforme a largura) (`NavigationTests.draftsOpenOnceInTheCurrentTab`).
- **Given** a pessoa sem conta e os termos aceitos **When** `present(.compose(.newPost), isSignedIn: false)` roda **Then** abre `.signIn`, e depois de entrar a folha de escrever abre; se a folha de entrar é dispensada sem conta, nada abre e a rota pendente é limpa; **Given** os termos não aceitos **Then** os termos vêm antes de entrar e antes de escrever, uma vez só (`NavigationTests.aRouteThatNeedsAnAccountWaitsForSignIn`, `composingAsksForTheTermsOnce`, `theTermsComeBeforeSigningIn`).
- **Given** o Feed com "TabNews" ou "Sources" escolhido **When** o app reabre **Then** lembra a escolha em `tably.feed.kind`, e `showSources()` seleciona a aba Feed com "Sources" (`NavigationTests.theFeedRemembersTabNewsOrSourcesAndHomeOpensSources`).
- **Given** o comando "Refresh" (⌘R) **When** a aba atual é a Biblioteca **Then** nada acontece; no Feed, dois comandos somam 2 no contador do Feed e 0 no do Início; só Início e Feed atualizam (`NavigationTests.refreshGoesOnlyToTabsThatLoadFromTabNews`, `AppSection.refreshes`).
- **Given** as abas ⌘1 a ⌘5 **When** `selectTab(at:)` recebe 1 **Then** seleciona a segunda aba (`AppSection.tabs[1]`), e o índice 99 não muda nada (`NavigationTests.numberedShortcutsPickTheTabsInOrder`). As abas, em ordem, são Home, Feed, Library, Settings e Search; a Busca é a aba de papel `.prominent` e os Ajustes usam `gearshape` (`AppSectionTests.searchClosesTheTabsAsTheProminentTab`).
- **Given** a abertura do app **When** o banco, a sessão e a Biblioteca terminam **Then** `LaunchProgress.fraction` passa de 0 a 2/3 e a 1, `isComplete` fica verdadeiro e `dismiss()` tira a splash; a splash mostra "Preparing your data", "Checking your account" e "Loading your library" (`LaunchProgressTests.completesWhenEveryStepFinishes`). O código dispensa a splash 600 ms depois de completa ou 8 s depois do começo, o que vier primeiro.
- **Given** o argumento de abertura `-tably.developer.openURL tably://feed` em Debug **When** o app abre **Then** o link é consumido e apagado de `UserDefaults` (usado por `LaunchTests`, `FeedLayoutTests` e quase toda a suíte de interface).
- **Given** o Mac **When** a janela abre **Then** tem 1.200 por 800 pt de tamanho padrão e 720 por 560 pt de mínimo; o menu File ganha "New Post" (⌘N) e, fora do Vision Pro, "New Window" (⇧⌘N); o menu View ganha "Refresh" (⌘R) e as abas Home, Feed, Library, Settings e Search com ⌘1 a ⌘5; "New Post" passa pelos termos e pela conta como o botão da barra (`TablyCommands`, sem teste de unidade). A cena `Settings` (⌘,) mostra os Ajustes sem as seções da conta.
- **Given** a Apple TV com o controle remoto **When** a pessoa abre um post **Then** vê o texto em duas páginas lado a lado; → vira a página, o indicador mostra "Pages 3–4 of N" e, na última, select abre "Comments" e Menu volta à mesma página; com o VoiceOver ligado o post vira leitura contínua (`ReaderRemoteTests.testTheRemoteTurnsThePagesAndReachesTheComments`; `ReaderPaginationTests` cobre a paginação).
- **Given** a Apple TV **When** a pessoa vê Início, Feed, Biblioteca, Ajustes ou Busca **Then** não existem o botão de escrever, as folhas de entrar e de criar conta (a rota `.signUp` mostra a tela de entrar), o resumo com Apple Intelligence nem o miniplayer; a conta entra pelo iPhone (ADR 0004). Sem teste automatizado fora do tvOS.

## Entities

```mermaid
classDiagram
  class AppSection {
    home
    feed
    library
    settings
    search
    readsBeside Bool
    refreshes Bool
    role TabRole?
  }
  class Route {
    publication(PublicationReference)
    person(username)
    signIn
    signUp
    recovery(email)
    editProfile
    compose(ComposeTarget)
    drafts
    tabNewsDrafts
    voices
    sources
    article(SourceArticle)
    topic(TopicReference)
    isSheet Bool
  }
  class TablyNavigation {
    AppSection selectedSection
    paths map
    reading map
    readingPaths map
    Bool readsBeside
    FeedKind feedKind
    Guide? guide
    Sheet? sheet
    fit(width)
    fit(isAccessibilitySize)
    open(Route, AppSection, fromReading)
    openDrafts()
    close(AppSection, reading)
    present(Route, isSignedIn)
    refreshSelected()
    selectTab(Int)
  }
  class TablyDestination {
    callAsFunction(Route, AppSection)
  }
  class CloseAction
  class FeedKind {
    tabNews
    sources
  }
  class TabNewsLink {
    hosts
    reservedPaths
    route(URL) Route?
  }
  class DeepLink {
    section(AppSection)
    route(Route, AppSection)
    init(URL)
    handles(URL) Bool
  }
  class TablyWindow {
    SessionModel session
    TablyNavigation navigation
    LibraryState library
    VoiceLibrary voices
    ListenPlayer player
    OnboardingModel onboarding
    GuideProgress guides
    SourceLibrary sources
    TrendingState trending
    SavedLibrary saved
  }
  class LaunchProgress {
    Step finished
    fraction Double
    isComplete Bool
    isDismissed Bool
  }
  class TablyServices {
    URL? pendingURL
    database(syncsLibrary)
  }
  class TablyCommands
  TablyNavigation --> AppSection
  TablyNavigation --> Route
  TablyNavigation --> FeedKind
  TablyDestination ..> Route
  DeepLink --> AppSection
  DeepLink --> Route
  DeepLink ..> TabNewsLink
  TablyWindow --> TablyNavigation
  TablyCommands ..> TablyNavigation : FocusedValue
```

- **`AppSection`:** as 5 abas; `readsBeside` verdadeiro para Feed e Biblioteca, `refreshes` para Início e Feed, `role` `.prominent` só na Busca.
- **`Route`:** o destino de qualquer tela; `Hashable` e `Sendable`, com casos de desenvolvimento só em Debug; `isSheet` marca entrar, criar conta, recuperar e escrever.
- **`TablyNavigation`:** `@MainActor @Observable`, um por janela; guarda a aba, a pilha de cada aba, a coluna de leitura de cada aba, a folha, o guia, o paywall e a escolha do Feed.
- **`TablyDestination` e `CloseAction`:** o `open` e o `close` do ambiente; a coluna de leitura injeta os próprios.
- **`DeepLink`:** a interpretação de `tably://`, em `AppShell`, sem UI.
- **`TablyWindow`:** o conjunto de estados de uma janela; `TablyWindowEnvironment` o injeta e dispara `saved.load()` e `library.load()`.
- **`TablyServices`:** abre o banco uma vez por processo; `pendingURL` existe para widgets ou intents entregarem um link, mas nada o preenche hoje.

## Approach

1. **Estratégia da solução:** uma árvore de navegação sem importação cruzada. Cada feature recebe `\.open` e `\.close` do ambiente e fala em `Route`; só o `AppShell` conhece todas as features e traduz `Route` em tela (`RouteScreen`). A mesma árvore adapta-se por plataforma: `TabView` com `.sidebarAdaptable` para as abas (barra no iPhone, barra lateral no iPad, no Mac e no Vision Pro); `NavigationStack` por aba, ou `NavigationSplitView` com lista e leitura a partir de 960 pt nas abas Feed e Biblioteca; menus e atalhos no Mac; leitor de duas páginas na Apple TV. O estado de navegação mora no `TablyNavigation`, não nas views, e é testado sem tela.
2. **Decisões** (datas em `docs/decisions.md`):
   - **Cinco plataformas com um só alvo** (20/10/2026, ADR 0004): `SUPPORTED_PLATFORMS` com `appletvos`, `iphoneos`, `macosx` e `xros` mais os simuladores, `TARGETED_DEVICE_FAMILY = "1,2,3,7"`. A Apple TV só lê: sem escrever, qualificar, editar nem criar conta; a sessão vem do iPhone (22/10/2026).
   - **Duas colunas só nas abas de lista** (24/10/2026, fase 10): Feed e Biblioteca; Início, Ajustes e Busca empilham. O painel lateral `.inspector` saiu. A leitura fica presa à aba. Nos tamanhos de acessibilidade, uma coluna só.
   - **Abas** (24/10/2026): Início, Feed, Biblioteca, Ajustes e Busca; `.publish` saiu, `.account` virou `.settings` e entrou `.search`; `tably://account` continua abrindo a aba e `tably://publish` abre Rascunhos sobre o Início.
   - **Mac** (24/10/2026): janela 1.200 por 800 pt (mínimo 720 por 560), menus por `FocusedValue`, Refresh como contador por aba, atalhos também no iPad com teclado.
   - **Apple TV** (24/10/2026): post em duas páginas, nada encolhe, título grande da barra fora do leitor, colunas dos painéis em 560 pt, botão "Refresh" ao lado do seletor do Feed; sem deslizar (menu de contexto), sem compartilhar, sem `ShareLink`.
   - **Links só pelo esquema `tably`** (sem links universais): `site.md` registra que não há `apple-app-site-association` nem `applinks:`; um link `https` do TabNews dentro do app é desviado por `OpenURLAction` para a rota (22/10/2026).
   - **Widgets e Siri no grátis** (20/10/2026, ADR 0005), mas ainda não implementados (backlog P2, fase 12).
3. **Tratamento de erros:** link desconhecido nunca falha: cai no Início. Rota que precisa de conta guarda `routeAfterSignIn` e abre depois do login; se a folha de entrar fecha sem conta, a rota é descartada. Abrir o banco que falha mostra `LaunchFailureScreen`, com "Couldn't open Tably", a descrição do erro e o botão "Try Again" (a tela não tem teste). Rotas de desenvolvimento só existem em Debug.
4. **Riscos:**
   - Mudar entre uma coluna e duas recria a lista (o feed recarrega) → registrado no backlog.
   - Cada janela nova monta o próprio `TablyWindow`, com sessão, Biblioteca e player próprios; curtidas, ocultos e bloqueios não se sincronizam entre janelas → backlog.
   - A conferência visual do Vision Pro é só por build; não há simulador de visionOS nesta máquina.
5. **Known divergences** (do playbook `byescaleira-sdd`, da constituição e das specs; nada foi corrigido):
   - **Sem widgets e sem App Intents.** O produto `TablyWidgetKit` do `Package.swift` (`TablyDomain` e `TablyDesignSystem`) não tem consumidor; o projeto não tem alvo de widget; `AppShortcuts.xcstrings` tem `strings` vazio; `.byescaleira-sdd.json` lista `Tably/TablyWidgets/Localizable.xcstrings`, que não existe; `TablyServices.pendingURL` nunca é preenchido; `docs/force-update.md` descreve intents que não existem. Pede ação (fase 12, novo canvas e ADR).
   - **Sistema mínimo 27, não 26.** Todas as plataformas têm `IPHONEOS_DEPLOYMENT_TARGET`, `MACOSX_DEPLOYMENT_TARGET`, `TVOS_DEPLOYMENT_TARGET` e `XROS_DEPLOYMENT_TARGET` em 27.0 e o `Package.swift` pede `.iOS("27.0")`; a regra 13 pede mínimo 26 com `#available` para o 27, e o código não tem nenhum `#available`. `MARKETING_VERSION` é `1.0`, não `1.0.0`. Pede decisão do usuário (versão fica fora de TBL-001).
   - **Adaptação por plataforma feita à mão.** São 193 diretivas `#if os(...)` em 96 arquivos do `TablyKit/Sources`, a largura de corte vem de `TablyNavigation.fit(width:)` e de tokens `readableColumn`, e não do `ByescaleiraPlatform` (`PlatformFamily`, `PlatformProfile`, `LayoutContext`, `FoldAwareArrangement`) do byescaleira-kit. Pede ação (fase B).
   - **LiteMode não lido na raiz.** Nem `TablyApp` nem `MainScreen` leem ou injetam `liteMode`; a splash, o fade da tela de bloqueio (0,2 s) e as animações usam só Reduzir movimento onde usam. Pede ação.
   - **Fonte arredondada na casca.** `SectionStack` (placeholder da coluna), `SplashScreen` (três usos) e `UpdateRequiredScreen` usam `.fontDesign(.rounded)`; exceção `display-font` do ADR 0010 até a fase B.
   - **Lógica em views.** `DeepLinks.handle` (escolhe entre aba, rota, folha e `openDrafts`, com ramos de tvOS e do `tv-sign-in` de Debug) e o atraso da splash (600 ms ou 8 s) em `MainScreen`, o atraso da oferta do Pro em `ProPresentation.offer()` e a montagem dos models em `RouteScreen` e `SectionScreen` ficam em `View`/`ViewModifier`. A constituição manda lógica no model. Pede ação.
   - **Teste de link não cobre a Apple TV.** `DeepLinkTests.opensTheRightPlace` espera o resultado das plataformas com escrita (`tably://publish` abre `.drafts`; `tably://account/sign-up` abre `.signUp`); na Apple TV o código devolve só a aba, então o teste falharia se rodasse no tvOS. Pede ação.
   - **Outras lacunas sem teste.** `DeepLinks` (o modificador, inclusive o consumo de `tably.developer.openURL`), `TablyCommands`, `SectionStack` e a divisão em colunas na tela (só UI test), `MainScreen`, `TablyWindow` e a montagem do `TablyBootstrap`; destinos de desenvolvedor além de `markdown` e `profile-editor`. Pede ação.
   - **Specs e guias desatualizados em relação ao código.** `docs/platforms.md` (congelada) lista as abas "Home, Feed, Publish, Library, You" com ⌘1 a ⌘5, chama o leitor de `PagedReader` e não menciona "New Window"; no código as abas são Home, Feed, Library, Settings e Search, o leitor é `PageReader` (em `FeatureContent`) com `ContentPages`, e existe "New Window" (⇧⌘N). `docs/architecture.md` ainda cita `InspectorScreen` e `routeInspector`, que saíram na fase 10. O canvas vale.
   - **Fora da fase 10 por decisão, ainda abertos:** o player na barra do Mac e o ornamento no Vision Pro (esperam o redesenho dos controles), o Ouvir na Apple TV (bloqueado pelo FluidAudio) e várias janelas sincronizando curtidas, ocultos e bloqueios. Pede ação (backlog).
   - **Sem links universais.** Só o esquema `tably`; o `Tably.entitlements` não tem `associated-domains`. Só registro.

## Structure

Targets e regra de dependência: o `AppShell` depende de todas as features e de `TablyData`; as features dependem só de `TablyDomain`, `TablyDesignSystem`, `FeatureCore` e, conforme o caso, `TablyMarkdown`, `TablyResource` e `FeatureStore`. A navegação (`Route`, `TablyNavigation`) vive no `FeatureCore` justamente para as features usarem sem importar o `AppShell`.

- **`TablyKit/Sources/FeatureCore/Navigation/`:** `AppSection.swift`, `Route.swift`, `TablyNavigation.swift`, `TablyDestination.swift`, `FeedKind.swift`, `EnvironmentValues+Navigation.swift` (`\.open`, `\.close`, `\.navigationSection`, `\.opensRoutes`, `\.readingRoute`), `CloseAction.swift`, `RefreshCommand.swift` (`refreshCommand` e os `FocusedValues`), `TabNewsLink.swift`, `WriteMenu.swift`.
- **`TablyKit/Sources/AppShell/`:**
  - Janela e abas: `TablyWindow.swift` (também `TablyScene.main`), `MainScreen.swift`, `SectionStack.swift` (pilha, divisão, coluna de leitura, `ReadingPlaceholder`), `SectionScreen.swift` (`SectionModels` e `SectionScreen`), `RouteScreen.swift`, `FeedSwitch.swift`.
  - Links e menus: `DeepLink.swift`, `DeepLinks.swift`, `TablyCommands.swift`.
  - Folhas e portões: `SessionSheets.swift`, `OnboardingPresentation.swift`, `ProPresentation.swift`, `ProGate.swift`, `ListenAccessory.swift`.
  - Abertura e serviços: `SplashScreen.swift` (`LaunchProgress`, `SplashScreen`, `LaunchFailureScreen`), `TablyServices.swift`.
  - Atualização: `Update/` (ver TBL-015).
- **`Tably/Tably/`:** `TablyApp.swift`, `Info.plist` (esquema `tably`, serviço `tably-session`, `UIBackgroundModes` `audio` e `remote-notification`), `Tably.entitlements` (App Group, iCloud, push), `PrivacyInfo.xcprivacy` (sem rastreio, sem dado coletado, `UserDefaults` com o motivo `CA92.1`), `Localizable.xcstrings`, `AppShortcuts.xcstrings` (vazio), `InfoPlist.xcstrings`, os ícones `TablyIcon*.icon`.
- **`Tably/Tably.xcodeproj`:** alvos `Tably`, `TablyUITests` (5 plataformas) e `TablyStoreTests` (só iPhone e iPad); esquemas `Production`, `Sandbox`, `TablyUITests` e `TablyStoreTests`; `ENABLE_DEBUG_DYLIB = NO` no app.
- **Testes:** `TablyKit/Tests/AppShellTests/` (`DeepLinkTests`, `LaunchProgressTests`), `FeatureCoreTests/NavigationTests.swift`, `AppSectionTests.swift`, `TabNewsLinkTests.swift`, `ReaderPaginationTests.swift`; `Tably/TablyUITests/` (`LaunchTests`, `FeedLayoutTests`, `ReaderRemoteTests` e o auxiliar `XCUIApplication+Tably.swift`).

## Operations

Das folhas para cima:

1. **Abas e rotas (`AppSection`, `Route`, `FeedKind`):** valores puros. Verificação: `AppSectionTests`.
2. **Endereços do TabNews (`TabNewsLink`):** só `https` ou `http` nos hosts `tabnews.com.br` e `www.tabnews.com.br`; o primeiro segmento tem de ser um nome de usuário válido e não reservado (`api`, `cadastro`, `interface`, `login`, `moderacao`, `museu`, `pagina`, `perfil`, `publicar`, `recentes`, `rss`, `status`, `termos-de-uso`); com um segundo segmento que não seja `conteudos`, `comentarios` ou `classificados`, é um post, senão o perfil. Verificação: `TabNewsLinkTests`.
3. **Estado de navegação (`TablyNavigation`):** `open`, `close`, `closeReading`, `openDrafts`, `present` com conta e termos, `sheetClosed`, `fit(width:)` e `fit(isAccessibilitySize:)` (movem pilhas para a leitura e de volta), contador de atualização, escolha do Feed gravada em `tably.feed.kind`. Depende de: 1 e 2. Verificação: `NavigationTests`.
4. **Links do esquema (`DeepLink`):** `init(url:)`, `handles`, `reserved`; ramos de Debug dentro de `#if DEBUG`; ramos da Apple TV dentro de `#if os(tvOS)`. Depende de: 1 e 2. Verificação: `DeepLinkTests`.
5. **Aplicação dos links (`DeepLinks`):** `onOpenURL`, `pendingURL` e o argumento de Debug; escolhe entre `selectedSection`, `openDrafts()`, `present` (folha, fora da Apple TV) e `open`. Depende de: 3 e 4. Verificação: UI tests com `-tably.developer.openURL`.
6. **Pilhas e colunas (`SectionStack`, `SectionModels`, `SectionScreen`, `RouteScreen`, `FeedSwitch`):** os models de cada aba ficam no `SectionModels`, acima da forma (pilha, colunas ou dobra, TBL-021), para trocar de forma sem recriar o model; uma `NavigationStack` por aba, ou `NavigationSplitView` com a coluna da lista (320 a 480 pt, ideal 380) e a coluna de leitura (`Close` com Esc, placeholder "Choose a Post", aviso ao VoiceOver quando a leitura muda); `RouteScreen` cria o model de cada rota e passa as dependências. Depende de: 3. Verificação: `FeedLayoutTests`.
7. **Janela e abas (`TablyWindow`, `MainScreen`):** monta os estados de uma janela, aplica `TabView` com `.sidebarAdaptable`, liga `fit(width:)` à geometria, injeta `\.open` e `\.openURL` (endereço do TabNews vira rota, o resto fica com o sistema), dispensa a splash e encadeia os modificadores `DeepLinks`, `SessionSheets`, `OnboardingPresentation`, `ProPresentation` e `UpdateRecommendation`. Depende de: 5 e 6. Verificação: `LaunchTests`.
8. **Folhas e portões (`SessionSheets`, `OnboardingPresentation`, `ProPresentation`, `ProGate`, `ListenAccessory`):** folha de conta e de expiração, transferência de sessão (só iOS), tour de entrada, paywall e gerência de assinatura (sheet do sistema no iOS e no Vision Pro, URL no Mac), miniplayer (rodapé de abas no iPhone, rodapé da barra lateral no Mac e no Vision Pro, nenhum na Apple TV). Verificação: `ProTests`, `ListenTests`.
9. **Menus do Mac (`TablyCommands`):** File › "New Post" (⌘N) e "New Window" (⇧⌘N); View › "Refresh" (⌘R) e as cinco abas (⌘1 a ⌘5); desabilitados sem janela ativa. Só fora da Apple TV. Verificação: build das plataformas; os métodos chamados têm teste em `NavigationTests`.
10. **App (`TablyApp`):** `WindowGroup` com tamanho do Mac, `TablyBootstrap` (flags, atualização, loja, banco), `SettingsModel`, a cena `Settings`, a cena de comandos. Depende de: 7 e 9. Verificação: `scripts/build.sh Debug` nas quatro plataformas e `LaunchTests`.
11. **Leitor da Apple TV (parte de plataforma):** `ContentScreen` escolhe `ContentPages` na Apple TV (leitura contínua com o VoiceOver ligado); `PageReader` e `ReaderPagination` calculam as páginas; ← e → viram, select na última abre os comentários. Detalhe da paginação no canvas TBL-004. Verificação: `ReaderRemoteTests`, `ReaderPaginationTests`.

## Norms

- **Regra 3 (arquitetura):** features não se importam; navegação por `Route`; estado em `@MainActor @Observable`; injeção por `@Environment(Tipo.self)`; views curtas. A casca é a única que conhece todas as features.
- **Regra 5 (design):** a Apple TV só consome conteúdo; layout adaptativo com o mesmo código em iPhone retrato e paisagem, iPad, Mac, Apple TV e Vision Pro; Reduzir movimento respeitado; confirmações como `GuideSheet`.
- **Regra 6 (textos):** nomes de menu, abas e placeholders em inglês, com 10 idiomas no catálogo único; `Text("Chave")` nas telas.
- **Regra 7 (verificação):** build das quatro plataformas pelo `scripts/build.sh`, testes pelo `scripts/test.sh`, simulador só pelo sim-monitor; nunca dizer que verificou o que só compila (o Vision Pro é só build).
- **Regra 8 e 9:** nenhum commit direto na `development`; publicar na loja ou mudar entitlements e capacidades só com o ok do usuário.
- **Código:** zero comentários e zero warnings; código de Debug dentro de `#if DEBUG`; ramos de plataforma com `#if os(...)` e o mesmo comportamento onde a API existir.
- **Links:** só `tably` e os hosts do TabNews; nome reservado nunca vira perfil.

## Safeguards

- **Funcional:**
  - `AppSection.tabs` tem exatamente 5 itens, na ordem Home, Feed, Library, Settings, Search, e a Busca é a última, com papel `.prominent`.
  - A divisão em duas colunas só acontece com largura de 960 pt ou mais, sem tamanho de acessibilidade, fora da Apple TV, e só nas abas Feed e Biblioteca.
  - Um link desconhecido ou de outro esquema nunca derruba o app nem abre a aba errada: cai no Início ou é ignorado.
  - Na Apple TV, o código nunca apresenta folha de entrar, de criar conta ou de escrever.
  - `tably://developer/...` e `tably.developer.*` só existem em Debug.
  - Escrever sem conta nunca abre a folha de escrever antes de entrar; sem termos aceitos, nunca abre antes dos termos.
- **Desempenho:** a splash some em até 8 s mesmo que uma carga trave (600 ms depois de completa); o `fit(width:)` só refaz a estrutura quando o corte de 960 pt é cruzado; a lista fica com 320 a 480 pt. Nenhum limite medido por teste.
- **Segurança e privacidade:**
  - O app registra só o esquema `tably` (`CFBundleURLSchemes`); links de entrada não carregam credencial nem dado de conta, e `tably://account/...` só abre telas que pedem a ação da pessoa.
  - `PrivacyInfo.xcprivacy` declara sem rastreio, sem domínios de rastreio, sem dado coletado e o uso de `UserDefaults` (motivo `CA92.1`); o rótulo da loja segue "dados não coletados" enquanto nada sair do aparelho além do que vai ao TabNews por ação da pessoa.
  - Entitlements: App Group `group.com.byescaleira`, iCloud (CloudKit e documentos) no container `iCloud.tably`, `aps-environment` e a chave de kvstore; qualquer mudança é decisão do usuário.
  - O serviço Bonjour `tably-session` do `Info.plist` só serve ao pareamento da Apple TV (TBL-005); o texto de uso fica em inglês.
- **Integração e compatibilidade:**
  - Links que a versão publicada atende e que não mudam: `tably://home`, `feed`, `publish`, `search`, `library`, `account`, `account/sign-in`, `account/sign-up`, `account/recovery`, `settings`, `<usuário>` e `<usuário>/<slug>`; renomear ou tirar um é **QUEBRA**.
  - Argumentos e chaves usados por testes e por Debug: `-tably.developer.openURL`, `-tably.developer.store.plan`, `-tably.terms.accepted`, `-tably.onboarding.done`, `-tably.tips.hidden`, `-tably.paywall.offers`, `-tably.flags.overrides`, `-tably.feed.kind`, `-tably.settings.tint`, `-AppleLanguages`.
  - Chave de `UserDefaults` da navegação: `tably.feed.kind` (`tabNews` ou `sources`).
  - Identificadores de cena: `TablyScene.main` ("main").
  - Textos já traduzidos nos 10 idiomas (por exemplo "Choose a Post", "Posts you pick in the list open here.", "New Post", "New Window", "Refresh", "Opening Tably") não mudam de chave.
  - O projeto continua com `SUPPORTED_PLATFORMS` das cinco plataformas e `TARGETED_DEVICE_FAMILY = "1,2,3,7"`.
- **Fora do escopo:** corrigir as divergências acima; criar o alvo de widgets, App Intents, atalhos ou Siri; links universais e `associated-domains`; subir o mínimo de sistema para 26 ou trocar a versão para `1.0.0`; o player na barra do Mac, o ornamento do Vision Pro, o Ouvir na Apple TV; sincronizar estado entre janelas; trocar a fonte; usar o `ByescaleiraPlatform`.
