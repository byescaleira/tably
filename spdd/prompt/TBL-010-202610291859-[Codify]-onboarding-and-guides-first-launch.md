# Primeira abertura, onboarding e guias do Tably (Codify)

## Requirements

Quem abre o Tably pela primeira vez precisa entender em menos de um minuto o que é o TabNews, que dá para ler sem conta e o que são tabcoins e tabcash, sem pedir permissão nem conta. Depois disso, cada parte do app tem um guia curto no hub de Ajustes, os estados vazios convidam a agir, os erros dizem o que houve e como sair, e três dicas ensinam a curtir, qualificar e ouvir, no máximo uma por dia. Este canvas registra o código de 2026-10-29 como ele é: a splash com carregamento real, o onboarding de quatro passos, o catálogo de 10 guias com progresso, o hub, as dicas do TipKit e os componentes de estado vazio e de erro. Fora do escopo: o conteúdo dos guias de outras capacidades (os textos de cada página moram aqui só como catálogo) e o paywall (TBL-013).

Definição de pronto:

- **Given** o `LaunchProgress` com as três etapas `database`, `session` e `library` sem nenhuma concluída **When** `database` e `session` terminam **Then** `fraction` vale 2/3 e `isComplete` é falso; **When** `library` termina **Then** `isComplete` é verdadeiro e `dismiss()` marca `isDismissed`. O status mostra "Preparing your data", "Checking your account" e "Loading your library", na ordem da primeira etapa pendente (`LaunchProgressTests.completesWhenEveryStepFinishes`).
- **Given** as cargas ainda não terminaram **When** passam 8 s **Then** a splash some mesmo assim; **Given** as três terminaram **When** passam 600 ms **Then** a splash some com fade de 0,4 s (`MainScreen`, sem teste unitário: lacuna).
- **Given** o banco não abre **When** o app inicia **Then** aparece `LaunchFailureScreen` com a animação `trouble`, o título "Couldn't open Tably", a mensagem do erro e "Try Again", que tenta de novo (`TablyApp`, sem teste: lacuna).
- **Given** `tably.onboarding.done` ausente nos `UserDefaults` **When** `offer(isLaunchDismissed: false)` roda **Then** `isPresented` continua falso; **When** `offer(isLaunchDismissed: true)` roda **Then** `isPresented` é verdadeiro; **When** `finish(signIn: false)` roda e um novo `OnboardingModel` com os mesmos `UserDefaults` recebe `offer(isLaunchDismissed: true)` **Then** o onboarding não abre de novo (`OnboardingModelTests.opensOnceAfterTheSplash`).
- **Given** `show()` **When** a pessoa avança e volta **Then** os passos são `welcome`, `tabcoins`, `tabcash` e `ready`, `back()` no `welcome` não faz nada, `canGoBack` é falso só no `welcome`, e `primary()` no `ready` conclui (`isDone` verdadeiro, `isPresented` falso, sem pedido de entrada) (`OnboardingModelTests.walksTheStepsAndBack`).
- **Given** cada passo **When** a tela mostra o texto **Then** os títulos são "Welcome to Tably", "Tabcoins", "Tabcash" e "You're Ready", os botões principais são "Get Started", "Continue", "Continue" e "Start Reading", e o passo `tabcash` diz "Rating someone else's post or comment costs you 2 tabcoins and earns you 1 tabcash. The author gains or loses 1 tabcoin." (`OnboardingModelTests.walksTheStepsAndBack` confere "Start Reading"; os demais textos vêm do código).
- **Given** o passo `ready` sem conta e `canSignIn` verdadeiro **When** a tela monta o botão secundário **Then** ele é "Sign In" e, ao tocar, `finish(signIn: true)` fecha o onboarding, `takeSignInRequest()` devolve verdadeiro uma vez e falso na seguinte, e o `OnboardingPresentation` leva a pessoa à aba Ajustes com a entrada aberta. **Given** conta já salva ou `canSignIn` falso **Then** o secundário não existe (`OnboardingModelTests.signInIsOfferedOnlyAtTheEndWithoutAnAccount` e `showingAgainStartsFromTheWelcome`).
- **Given** a Apple TV (`canSignIn` falso) sem conta **When** o passo `ready` aparece **Then** o texto é "Start reading now. Rating, commenting and publishing happen on iPhone, iPad and Mac." e difere do texto com conta ("You're signed in, so you can rate, comment and publish.") e do texto com entrada ("Sign in to rate, comment and publish, or start reading now. You can sign in anytime from Settings.") (`OnboardingModelTests.theTVPromisesOnlyReading`).
- **Given** nenhuma flag ligada e fora da Apple TV **When** `GuideProgress.overview` roda **Then** `total` é 9 (os 10 guias menos "Listen to Posts", que exige a flag `voices`), `doneCount` é 0 e `next` é `tour`; **When** `complete(.tour)` roda duas vezes **Then** `doneCount` é 1, `next` é `tabcoins`, `remainingMinutes` cai 2 e um `GuideProgress` novo com os mesmos `UserDefaults` lê o `tour` como feito, na chave `tably.guides.done` (`GuideProgressTests.completingAGuideMovesNextAndIsKept`).
- **Given** a Apple TV **When** os guias disponíveis são calculados **Then** "Write a Post", "Rate and Comment", "Read in Your Language" e "Listen to Posts" ficam de fora, restam 6 guias, a categoria "Joining In" só tem "Hide and Block" e, com todos feitos, `isComplete` é verdadeiro, `next` é nulo e `fraction` vale 1 (`GuideProgressTests.listenNeedsProAndVoicesAndTheTVReadsOnly` e `everyGuideDoneHasNoNext`).
- **Given** `listen` concluído com a flag `voices` desligada **When** o resumo é calculado **Then** `doneCount` continua 0 e o guia não está na lista (`GuideProgressTests.hiddenGuidesDontCount`).
- **Given** qualquer guia do catálogo **When** `pages` é lido **Then** há ao menos uma página, nenhuma página tem mais de 3 passos e `minutes` é maior que 0; toda categoria tem guias (`GuidePagesTests.everyGuideHasShortPages` e `everyCategoryHasGuides`).
- **Given** o hub em Ajustes › Guides sem nenhum guia feito **When** a pessoa toca "Start · 2 min" no cartão "Next for You" e conclui o tour com "Continue" e "Done" **Then** o hub passa de "0 of" para "1 of" guias feitos e o próximo vira "Tabcoins and Tabcash"; "Skip" fecha sem contar (`GuideTests.testFinishingTheTourCountsInTheHub`, interface; o "Skip" não tem teste).
- **Given** todos os guias feitos **When** o hub abre **Then** o cartão mostra a animação `done`, "Every guide done" e "Come back whenever you want a refresher." (sem teste: lacuna).
- **Given** `TablyError.offline` **When** `FailureStateView` escolhe a animação **Then** é `offline`; **Given** `serverUnavailable` ou nenhum erro **Then** é `trouble` (`GuideProgressTests.offlineFailuresShowTheOfflineAnimation`).
- **Given** o `postOpened` doado 2, 3 e 4 vezes **When** o post é aberto **Then** aparecem, uma por vez, "Like to Keep It" (popover do coração), "Rate with Tabcoins" (só com conta, com "Learn More" para o guia `tabcoins`) e "Listen to This Post" (popover dos fones), no máximo uma por dia; **Given** `-tably.tips.hidden YES` **Then** nenhuma aparece (TipKit não roda em teste de unidade: lacuna, coberta só pela verificação visual).
- **Given** a primeira abertura no iPhone **When** a pessoa passa pelos quatro passos **Then** ela vê "Welcome to Tably", "Tabcoins", "Tabcash" e "You're Ready" com o botão "Sign In" presente, e "Start Reading" fecha o onboarding (`OnboardingTests.testTheWelcomeExplainsTabcoinsAndTabcash`, interface).

## Entities

```mermaid
classDiagram
  class LaunchProgress {
    Set~Step~ finished
    Bool isDismissed
    Double fraction
    Bool isComplete
    LocalizedStringKey status
    finish(Step)
    dismiss()
  }
  class OnboardingStep {
    welcome
    tabcoins
    tabcash
    ready
    TablyAnimation animation
  }
  class OnboardingModel {
    OnboardingStep step
    Bool isDone
    Bool isPresented
    Bool canGoBack
    Bool isLast
    offer(isLaunchDismissed)
    show()
    advance()
    back()
    primary()
    finish(signIn)
    takeSignInRequest() Bool
    message(isSignedIn) String
    secondaryTitle(isSignedIn, canSignIn) String
  }
  class Guide {
    tour
    tabcoins
    library
    translate
    listen
    participate
    publish
    safety
    appearance
    privacy
    String title
    String subtitle
    Int minutes
    GuideCategory category
    TablyAnimation animation
    isAvailable(flags, isTV) Bool
  }
  class GuideCategory {
    start
    reading
    joiningIn
    personalize
    data
  }
  class GuideProgress {
    Set~Guide~ done
    complete(Guide)
    isDone(Guide) Bool
    overview(flags, isTV) GuideOverview
  }
  class GuideOverview {
    Guide[] guides
    Set~Guide~ done
    Int total
    Int doneCount
    Double fraction
    Guide next
    Int remainingMinutes
    String progressTitle
    String remainingText
  }
  class TutorialPage {
    TablyAnimation animation
    title
    message
    GuideStep[] steps
  }
  class TablyTips {
    Event postOpened
    configure(cloudContainer)
    record(event)
    showAllOnNextLaunch()
  }
  class LikeTip
  class RateTip
  class ListenTip
  class FailureStateView
  class AnimatedEmptyStateView
  class EmptyStateView
  class EmptySectionView
  class FailureRow
  OnboardingModel --> OnboardingStep
  GuideProgress --> GuideOverview
  GuideOverview --> Guide
  Guide --> GuideCategory
  Guide --> TutorialPage : pages
  LikeTip ..> TablyTips : postOpened 2
  RateTip ..> TablyTips : postOpened 3
  ListenTip ..> TablyTips : postOpened 4
  FailureStateView --> AnimatedEmptyStateView
  LaunchProgress ..> OnboardingModel : isDismissed libera offer
```

- **`LaunchProgress`:** `@MainActor @Observable` em `AppShell`. Três etapas, `fraction` por contagem e `status` da primeira pendente.
- **`OnboardingStep` e `OnboardingModel`:** `FeatureCore`. Os `UserDefaults` guardam só `tably.onboarding.done`. O model decide quando abrir, o que o botão principal faz e que texto mostrar, com `canSignIn` falso na Apple TV.
- **`Guide`, `GuideCategory`, `GuideProgress` e `GuideOverview`:** `FeatureCore`. `Guide` é o catálogo (título, subtítulo, símbolo, animação, categoria, minutos e disponibilidade); `GuideProgress` guarda os concluídos; `GuideOverview` calcula contagens, minutos restantes, próximo e os textos do hub.
- **`TutorialPage`:** `FeatureGuides`, interna ao target. É a página de um guia: animação, título, mensagem e até 3 `GuideStep`.
- **`TablyTips`, `LikeTip`, `RateTip` e `ListenTip`:** o evento e a configuração do TipKit moram no `FeatureCore`; as três dicas, no `FeatureContent`.
- **`FailureStateView`, `FailureRow`, `AnimatedEmptyStateView`, `EmptyStateView` e `EmptySectionView`:** `FeatureCore/EmptyState`. Estado de erro em tela cheia, linha de erro com nova tentativa, estado vazio com animação, vazio com exemplo preenchido e seção vazia com animação.
- Nenhuma entidade do `TablyDomain` ou do `TablyData` muda; nada vai para o SwiftData nem para o iCloud (o TipKit usa o container do iCloud no aparelho, e o resto fica nos `UserDefaults`).

## Approach

1. **Estratégia da solução:** o estado e as regras ficam em models `@MainActor @Observable` do `FeatureCore` (`OnboardingModel`, `GuideProgress`), as telas em `FeatureGuides` e `AppShell`, e o hub em `FeatureSettings`. A `MainScreen` sobrepõe a `SplashScreen` enquanto `LaunchProgress.isDismissed` é falso e só então o `OnboardingPresentation` oferece o onboarding. Os guias são abertos pelo ambiente `showGuide`, que a `MainScreen` fornece, então nenhuma feature importa `FeatureGuides`. As dicas usam o evento `postOpened`, doado pelo `ContentModel` uma vez por post aberto.
2. **Decisões** (histórico em `docs/decisions.md`, "24/10/2026: fase 9 (guias e primeira abertura), feita de uma vez"):
   - A splash espera as cargas reais (banco, sessão salva, Biblioteca) e não o feed nem a conta da rede, porque o Início já mostra o carregamento de cada seção. Teto de 8 s; depois da última carga, 600 ms e fade de 0,4 s.
   - O onboarding mora no `FeatureGuides` (tela) e no `FeatureCore` (model), sem target próprio, porque a `MainScreen` e o Desenvolvedor precisam do model. Abre uma vez por aparelho e não pede permissão nem conta.
   - Tabcoins e tabcash seguem o código oficial do TabNews (`balance.rateContent`): quem qualifica gasta 2 tabcoins, ganha 1 tabcash, e o autor ganha ou perde 1 tabcoin. Nenhum texto promete tabcoins por publicar.
   - O progresso dos guias fica nos `UserDefaults` (`tably.guides.done`). O Tably não tem XP: concluir só alimenta o hub. Guia que depende de flag ou de participar some do hub e não entra na conta.
   - Apple TV só lê (ADR 0004, decisões de 20/10/2026 e 22/10/2026): "Rate and Comment", "Write a Post", "Read in Your Language" e "Listen to Posts" ficam fora da TV, o texto do passo final não promete participar e "Sign In" não existe. O código mostra os quatro passos também na TV; a nota "Fora desta fase" de `onboarding.md` falava em três.
   - Erros em tela cheia usam Lottie (`offline` sem conexão, `trouble` nos outros casos); erros dentro de lista usam `FailureRow`. O vazio em tela cheia continua com o exemplo preenchido, para os dois estados não se confundirem.
   - TipKit com três dicas, `displayFrequency(.daily)`, estado no iCloud no aparelho (`iCloud.tably`) e nenhum no simulador; os testes de interface passam `-tably.tips.hidden YES`.
   - A identidade azul céu (ADR 0009, 2026-10-24) vem do `appTint` (barras, cartões, miniaturas); o check de guia concluído usa `Color.retroOlive`.
3. **Tratamento de erros:** banco que não abre mostra `LaunchFailureScreen` com nova tentativa; carga que não termina em 8 s libera a splash mesmo assim; erro de rede em tela cheia vira `FailureStateView` ("Try Again"); erro dentro de lista vira `FailureRow` com `RetryButton`; `OnboardingModel.back()` no primeiro passo e `advance()` no último não fazem nada; `TablyTips.record` não faz nada se `configure` não rodou.
4. **Riscos:**
   - O onboarding não fecha arrastando (`interactiveDismissDisabled`); uma altura medida errada deixaria o botão principal fora da tela. A `GuideSheet` mede o conteúdo e vira `.large` nos tamanhos de acessibilidade, mas só a verificação visual cobre isso.
   - O TipKit não roda em teste de unidade; as regras das dicas só se confirmam no aparelho, com "Show All Tips on Next Launch" (Debug).
   - Texto de guia duplica nomes de menus e botões de outras áreas; uma mudança lá deixa o guia velho sem aviso (já acontece com a Busca, abaixo).
5. **Known divergences:**
   - **Fonte arredondada:** `.fontDesign(.rounded)` em `GuideSheet`, `GuideLink` (`FeatureCore/Guide`), `SplashScreen` (3 usos), `LaunchFailureScreen` e `GuidesHubScreen`, contra a regra 5 da constituição. Coberta pela exceção `display-font` do ADR 0010 até a fase B.
   - **Cópias de peças do byescaleira-kit:** `GuideAction`, `GuideList`, `GuidePage`, `GuideSheet`, `GuideSteps` e `EmptyStateView` (iguais às do `ByescaleiraUI`), `ModelHost`, `ProgressBar`, `Examples` e `FlowLayout`, que a splash, o hub e os estados usam. Saem na fase B.
   - **Hub no lugar errado e com lógica na view:** `GuidesHubScreen` mora no `FeatureSettings` (o `FeatureGuides` só tem o onboarding e os tutoriais), não tem model próprio, monta um `GuideOverview` de reserva dentro do `body` e formata "\(guide.minutes) min" na view, contra a regra 3.
   - **Texto de tour velho:** o passo "Search" do tour diz "Coming soon: posts and people from TabNews.", mas a aba mostra o Trending (TBL-012). O `GuideTests` só confere "Keep What's Yours".
   - **Spec e código em conflito, vale o código:** `onboarding.md` diz que "Listen to Posts" exige as flags `pro` e `voices`; o código lê só `voices` (`GuideProgressTests.listenNeedsProAndVoicesAndTheTVReadsOnly` liga as duas e não prova a independência do `pro`). A spec cita `FailureTextTests` e `GuideCatalogTests`, que não existem: a animação de falha está em `GuideProgressTests` e o catálogo em `GuidePagesTests`.
   - **Lacunas sem teste:** tempos da splash (8 s, 600 ms, fade de 0,4 s), `OnboardingPresentation.closed()` (ir para Ajustes e abrir a entrada), "Skip" e "Done" do `TutorialScreen`, regras do TipKit, `LaunchFailureScreen`, `EmptySectionView`, `FailureRow`, os textos de `GuideOverview` (`progressTitle`, `remainingText`, `countText`) e o cartão de "Every guide done". O teste de interface `OnboardingTests` não reabre o app para provar que o onboarding não volta; isso só é provado no model.

## Structure

Targets e arquivos reais (dependências: `FeatureGuides` → `TablyDomain`, `TablyDesignSystem`, `FeatureCore`; nenhuma feature importa outra):

- **`TablyKit/Sources/FeatureCore`**
  - `Onboarding/OnboardingModel.swift` (`OnboardingStep`, `OnboardingModel`).
  - `Guide/Guide.swift` (catálogo, `ShowGuideAction`, ambiente `showGuide`), `GuideCategory.swift`, `GuideProgress.swift` (`GuideProgress`, `GuideOverview`), `GuideSheet.swift`, `GuidePage.swift`, `GuideSteps.swift` (`GuideStep`, `GuideSteps`, `GuideLink`), `GuideList.swift`, `GuideAction.swift`.
  - `Tips/TablyTips.swift`.
  - `EmptyState/AnimatedEmptyStateView.swift`, `EmptyStateView.swift`, `EmptySectionView.swift`, `FailureStateView.swift` (`FailureStateView`, `FailureRow`, `TablyError.animation`).
  - `Components/TablyAnimation.swift` e `RetryButton.swift` (usados pelos estados).
- **`TablyKit/Sources/FeatureGuides`**
  - `OnboardingScreen.swift`, `GuideScreen.swift`.
  - `Tutorial/Tutorial.swift` (`TutorialPage`, `Guide.pages`), `TutorialScreen.swift`, `Tutorial+Start.swift`, `Tutorial+Reading.swift`, `Tutorial+Joining.swift`, `Tutorial+Data.swift`.
- **`TablyKit/Sources/FeatureSettings`:** `GuidesHubScreen.swift`, `WelcomeDebugSection.swift` (Debug: "Show Welcome", "Show All Tips on Next Launch") e a linha "Guides" em `SettingsScreen.swift`, ligada à flag `guides`.
- **`TablyKit/Sources/FeatureContent`:** `ContentTips.swift` (`LikeTip`, `RateTip`, `ListenTip`, `RateTipView`), `popoverTip` em `ContentScreen.swift` e `ContentListen.swift`, e a doação em `ContentModel+Library.swift`.
- **`TablyKit/Sources/AppShell`:** `SplashScreen.swift` (`LaunchProgress`, `SplashScreen`, `LaunchFailureScreen`), `MainScreen.swift` (sobreposição, tempos e `showGuide`), `OnboardingPresentation.swift`, `TablyWindow.swift` (cria `OnboardingModel` e `GuideProgress`).
- **App:** `Tably/Tably/TablyApp.swift` (`TablyTips.configure`, `LaunchFailureScreen`, `launch.finish(.database)`).
- **Testes:** `Tests/FeatureCoreTests/OnboardingModelTests.swift` e `GuideProgressTests.swift`, `Tests/FeatureGuidesTests/GuidePagesTests.swift`, `Tests/AppShellTests/LaunchProgressTests.swift`, `Tests/FeatureCoreTests/AnimationCatalogTests.swift`; interface em `Tably/TablyUITests/OnboardingTests.swift` e `GuideTests.swift`.

## Operations

Das folhas para cima. O código já existe; cada passo descreve o que o arquivo faz e como se verifica.

1. **Animação por erro (`TablyError.animation`, em `FailureStateView.swift`):** devolve `offline` para `TablyError.offline` e `trouble` para o resto. Verificação: `scripts/test.sh --affected` (`GuideProgressTests.offlineFailuresShowTheOfflineAnimation`).
2. **Catálogo (`Guide`, `GuideCategory`):** 10 guias com título, subtítulo, símbolo, animação, categoria e minutos (1 ou 2); `isAvailable(flags:isTV:)` esconde "Read in Your Language" fora da flag `translation` ou na TV, "Listen to Posts" sem a flag `voices` ou na TV, e "Rate and Comment" e "Write a Post" na TV. Verificação: `GuideProgressTests`, `GuidePagesTests`.
3. **Progresso (`GuideProgress`, `GuideOverview`):** `complete` grava os ids ordenados em `tably.guides.done` só na primeira vez; `overview` filtra os disponíveis; o resumo expõe `total`, `doneCount`, `fraction`, `next`, `remainingMinutes`, `categories`, `doneCount(in:)` e os textos ("\(n) of \(total) guides done", "About \(n) min left", "Start · \(n) min", "Next for You"). Depende de: 2. Verificação: `GuideProgressTests`.
4. **Onboarding (`OnboardingModel`):** `offer` só abre com a splash dispensada, o onboarding não feito e nada aberto; `show` volta ao `welcome`; `primary` avança ou conclui; `finish(signIn:)` grava `tably.onboarding.done` e guarda o pedido de entrada; `takeSignInRequest` consome o pedido. Textos de título, mensagem e botões saem do model. Verificação: `OnboardingModelTests`.
5. **Peças de guia (`GuideSheet`, `GuidePage`, `GuideSteps`, `GuideLink`, `GuideList`, `GuideAction`):** folha com barra de cápsulas "Step N of M", página com título (cabeçalho), mensagem e animação, lista de passos com `SymbolBadge`, botão principal e secundário, altura medida e `.large` nos tamanhos de acessibilidade, Reduzir movimento só em fade. Depende de: `TablyDesignSystem`. Verificação: `scripts/build.sh Debug ios` e verificação visual (sem teste de unidade).
6. **Estados vazio e de erro:** `AnimatedEmptyStateView` (animação, título, descrição, ações), `FailureStateView` (sobre o anterior, com "Try Again"), `FailureRow` (título opcional, mensagem, `RetryButton`), `EmptyStateView` (exemplo preenchido) e `EmptySectionView` (animação, título e frase opcional). Depende de: 1. Verificação: `scripts/build.sh Debug ios`.
7. **Dicas (`TablyTips`):** `configure(cloudContainer:)` respeita `tably.tips.hidden` (esconde todas) e `tably.tips.showAll` (zera o armazém e mostra todas na próxima abertura), define `displayFrequency(.daily)` e o container do iCloud quando existe; `record` doa o evento se configurado. Verificação: visual no aparelho; lacuna de teste.
8. **Tutoriais (`FeatureGuides`):** `Guide.pages` devolve as páginas de cada guia, com até 3 passos; `TutorialScreen` usa a `GuideSheet` com "Continue", "Skip" (fora da última página) e "Done", e só "Done" chama `GuideProgress.complete`. `OnboardingScreen` monta a folha do onboarding sem fechar arrastando. Depende de: 3, 4, 5. Verificação: `GuidePagesTests`, `GuideTests`, `OnboardingTests`.
9. **Hub (`GuidesHubScreen`):** cartão de progresso com `ProgressBar` e minutos restantes, cartão "Next for You" com "Start · N min" (ou a animação `done` com tudo concluído) e uma seção por categoria com "feitos de total" e o cartão de cada guia (miniatura parada, título, subtítulo, duração, check oliva ou seta). Depende de: 3. Verificação: `GuideTests`.
10. **Abertura (`AppShell`):** `LaunchProgress` conta as etapas; `MainScreen` sobrepõe a `SplashScreen`, conclui `session` e `library` pelos `onChange`, e dispensa a splash após 8 s ou 600 ms; `TablyApp` conclui `database`; `OnboardingPresentation` oferece o onboarding quando `isDismissed` vira verdadeiro e, ao fechar com pedido de entrada, abre Ajustes e a folha de entrada (fora da TV). Depende de: 4. Verificação: `LaunchProgressTests`, `OnboardingTests`.
11. **Dicas no post (`FeatureContent`):** `LikeTip` com regra `postOpened` ≥ 2, `RateTip` com `isSignedIn` e `postOpened` ≥ 3 (ação "Learn More" abre o guia `tabcoins`), `ListenTip` com `postOpened` ≥ 4, fora da Apple TV; `recordOpen` doa o evento uma vez por post. Depende de: 7. Verificação: visual; lacuna de teste.
12. **Textos:** todas as chaves novas no `Localizable.xcstrings`, nos 10 idiomas `translated`. Verificação: `scripts/strings.sh`.

## Norms

- **Constituição, regra 3 (arquitetura):** models `@MainActor @Observable` injetados por `@Environment(Tipo.self)`; features não se importam, os guias abrem pelo ambiente `showGuide` e a navegação pela `Route`; views curtas com uma subview por seção.
- **Regra 4 (código):** zero comentários, zero warnings, Swift Testing para lógica nova (`OnboardingModel`, `GuideProgress`, `LaunchProgress`), tokens do `TablyDesignSystem` (`.spaceXL`, `.radiusM`, `.emptyAnimationWidth`) em vez de números soltos.
- **Regra 5 (design):** barras só com `ProgressBar` (um `Gauge` `.linearCapacity`), nunca anel nem `ProgressView(value:)`; confirmações e guias na `GuideSheet` (título e texto em cima, animação, até 3 linhas); Reduzir movimento respeitado (fade no lugar de deslizar, animações pausadas no fim); Lottie gerada por `scripts/animations.py`; layout adaptativo (a folha vira centro no iPad e lateral no iPhone deitado); a Apple TV só lê.
- **Regra 6 (textos):** inglês como língua primária e inglês no código; `Text("Key")` nas telas e `String(appLocalized:)` nos models; 10 idiomas (en, pt-BR, es, de, fr, it, ja, ko, zh-Hans, ru) todos `translated`; plurais por variação; guias sem glifos (▲▼, ···) no texto: "the up or down arrow" e "the More menu".
- **Acessibilidade:** o VoiceOver ouve "Step N of M", o título da página é cabeçalho e o foco volta ao topo a cada página; a animação é oculta; os alvos têm no mínimo 44 pt; o check de concluído lê "Done".
- **Regra 7 (verificação):** `scripts/test.sh --affected` e `scripts/build.sh Debug ios` antes de cada commit; interface só pelo sim-monitor.
- **Regra 11 (fiscalização):** a exceção `display-font` do ADR 0010 cobre a fonte arredondada até a fase B; nenhuma exceção nova para esta área.

## Safeguards

- **Funcional:**
  - O onboarding abre no máximo uma vez por aparelho, só depois de `LaunchProgress.isDismissed`, e nunca por cima da própria folha (`isPresented`).
  - O botão principal do onboarding está sempre alcançável: a folha não fecha arrastando e rola em qualquer tamanho de texto.
  - Um guia só conta como feito ao tocar "Done" na última página; "Skip" não conta; guia indisponível por flag ou plataforma nunca entra em `total`, `doneCount` nem `remainingMinutes`.
  - A splash some em no máximo 8 s mesmo que uma carga trave.
  - O número 2 tabcoins e 1 tabcash do texto do onboarding não pode divergir do código oficial do TabNews; nenhum texto promete tabcoins por publicar.
  - No máximo uma dica por dia (`displayFrequency(.daily)`).
- **Desempenho:** o hub calcula o resumo sobre 10 guias, sem rede; a splash não espera feed nem conta da rede; a dica de abertura é doada uma vez por post, sem segurar a carga dos comentários; Lottie das miniaturas do hub é parada (`isStill`).
- **Segurança e privacidade:**
  - Nenhum dado da pessoa sai do aparelho por esta área: progresso dos guias e `onboarding.done` ficam nos `UserDefaults`; o estado do TipKit usa o iCloud da própria pessoa quando há container.
  - O onboarding não pede permissão (nem notificação) nem conta.
  - Nenhum identificador, e-mail ou token aparece em texto de guia, em log ou em teste.
- **Integração e compatibilidade:**
  - Chaves de `UserDefaults` que a versão publicada lê: `tably.onboarding.done`, `tably.guides.done` (ids estáveis `tour`, `tabcoins`, `library`, `translate`, `listen`, `participate`, `publish`, `safety`, `appearance`, `privacy`), `tably.tips.hidden`, `tably.tips.showAll` e o evento `tably.tips.postOpened`. Renomear qualquer um **QUEBRA** quem já concluiu: o onboarding reabriria e o progresso zeraria.
  - Chaves de texto: as dos passos e dos botões do onboarding, os 10 títulos e subtítulos de guia, as páginas de tutorial, "Next for You", "Every guide done", "Opening Tably", "Couldn't open Tably" e as três dicas. Mudar o texto-fonte em inglês invalida a tradução já feita.
  - A flag `guides` (padrão ligado) esconde a linha "Guides" de Ajustes; as flags `voices` e `translation` controlam a disponibilidade dos dois guias; os argumentos de teste `-tably.onboarding.done NO`, `-tably.guides.done "<array/>"` e `-tably.tips.hidden YES` seguem valendo para a suíte de interface.
  - Não há deep link próprio para guias ou onboarding.
- **Fora do escopo:** guia interativo com o saldo real da pessoa; sincronizar o progresso pelo iCloud; XP ou gamificação; permissão de notificações; o desenho do onboarding específico da Apple TV; corrigir qualquer divergência listada em Approach.
