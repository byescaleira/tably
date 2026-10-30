# Tably Pro: assinatura, portão e paywall (Codify)

## Requirements

O Tably é gratuito para o que o site do TabNews faz: ler, qualificar, comentar, publicar, ocultar e bloquear, traduzir, a nuvem Em alta, widgets e Siri. O Tably Pro é a assinatura que paga o que só o app oferece: posts salvos para ler offline, a Biblioteca no iCloud, filtros de palavras e temas, Fontes além de 3, temas e ícones exclusivos, Ouvir e o resumo com a inteligência do sistema. A pessoa vê o que ganha numa tabela Grátis × Pro, assina o plano Anual ou o Mensal com 7 dias grátis se nunca assinou, gerencia tudo em Ajustes › Tably Pro e, se perder o Pro, não perde nada do que já tinha. Este canvas registra o código de 2026-10-29 como ele é: o domínio da assinatura, o `StoreModel`, o paywall, o portão `ProAccess` e os pontos onde ele bloqueia. Fora do escopo: o conteúdo de cada recurso Pro (Salvos em TBL-007, Ouvir em TBL-008, Fontes em TBL-011, Em alta em TBL-012, Aparência e Filtros em TBL-014) e a configuração dos produtos no App Store Connect, que fica com o usuário.

Definição de pronto:

- **Given** os dois produtos da loja (Mensal a R$ 14,90 e Anual a R$ 99,90, os dois com 7 dias grátis) e ninguém assinando **When** o `StoreModel` carrega **Then** os planos aparecem com o Anual primeiro, o selo de economia do Anual é 44%, `trialDays` vale 7, o botão diz "Start 7-day free trial" e `canSubscribe` é verdadeiro (`StoreModelTests.plansLoadWithTheAnnualFirstAndItsSaving`).
- **Given** o plano Anual selecionado **When** a pessoa assina e a loja devolve uma transação de teste grátis que acaba em 7 dias **Then** a assinatura vale (`.trial` com a data de término), a transação é finalizada, um lembrete com id `trial` é agendado para 2 dias antes do fim e `canSubscribe` fica falso (`StoreModelTests.aTrialPurchaseUnlocksProAndRemindsTwoDaysBefore`).
- **Given** a compra fica pendente (Ask to Buy) **When** a pessoa assina **Then** `subscribe()` devolve falso, `isPending` fica verdadeiro e o texto é "Waiting for approval from your family organizer."; **Given** a pessoa cancela a folha da Apple **Then** o direito continua `.none` (`StoreModelTests.pendingAndCancelledPurchasesKeepTheFreePlan`).
- **Given** a assinatura em carência (`inGracePeriod`) **When** o estado é lido **Then** o Pro continua e aparece o aviso "Update Payment Method"; **Given** a assinatura em nova tentativa de cobrança (`inBillingRetry`) **Then** o Pro cai, `isOnHold` é verdadeiro, o plano se chama "On Hold", `canSubscribe` é falso e o teste grátis não é oferecido (`StoreModelTests.graceKeepsProAndBillingRetryPutsItOnHold`).
- **Given** uma assinatura que renova e venceu há meio dia **When** o estado é lido **Then** o Pro continua por mais 1 dia (`ProSubscription.renewalTolerance` de 86 400 s); **Given** a mesma assinatura sem renovação **Then** o Pro acaba e o direito é `.expired` com a data do fim (`StoreModelTests.aLateRenewalKeepsProForADay`).
- **Given** o plano Mensal ativo **When** a pessoa abre a troca de plano **Then** o destino é o Anual, é um upgrade ("Switch to Annual"), e vale na hora; **Given** o Anual ativo **Then** o destino é o Mensal, não é upgrade ("Switch to Monthly") e vale na renovação; **Given** o Anual com o Mensal já agendado **Then** não há troca e o detalhe começa com "Switches to Monthly" (`StoreModelTests.monthlyCanUpgradeAndAnnualCanDowngradeOnRenewal`).
- **Given** um teste grátis, ou uma assinatura com a renovação desligada **When** a pessoa procura trocar de plano **Then** não há troca; a renovação desligada fora do teste mostra o aviso "Keep Tably Pro after <data>." e desligar a renovação no teste cancela o lembrete (`StoreModelTests.aTrialOrRenewalOffCannotSwitchAndTheTrialReminderLeaves`).
- **Given** uma transação reembolsada (revogada ontem) **When** o estado é lido **Then** o direito é `.expired` com a data da revogação; **Given** a assinatura revogada **Then** o plano se chama "Expired" e `canSubscribe` é verdadeiro (`StoreModelTests.refundsAndExpiryEndPro`).
- **Given** uma assinatura ativa por 100 dias numa conta da Apple **When** a pessoa toca "Restore" **Then** o app sincroniza com a loja e o direito vira `.active` com o fim em 100 dias (`StoreModelTests.restoreSyncsAndReadsTheState`).
- **Given** o paywall nunca oferecido **When** `isPaywallOfferDue()` roda **Then** é verdadeiro; **When** `markPaywallOffered()` roda **Then** é falso até 7 dias depois; **Given** uma assinatura ativa **Then** nunca é devida (`StoreModelTests.theOfferShowsAtMostOnceAWeekAndNeverToPro`). A oferta automática só aparece depois da splash, do onboarding e de a loja responder, e nunca por cima de uma folha ou de um guia (`ProPresentation.offer`, sem teste: lacuna).
- **Given** o `ProRule.isPro` fora da janela **When** há carência **Then** é verdadeiro; **When** a flag do portão está desligada **Then** é verdadeiro para todos; **When** está ligada e não há assinatura **Then** é falso (`StoreModelTests.theRuleOutsideTheWindowMatches`).
- **Given** a simulação da loja (só em Debug) **When** a pessoa escolhe `pro`, `billingRetry`, `gracePeriod`, `renewalOff`, `downgradeScheduled`, `free` ou `real` **Then** o direito, a troca de plano, "On Hold" e os avisos se comportam como no estado real correspondente; `real` desliga a simulação (`StoreModelTests.everySimulatedPlanMatchesTheRealRules`).
- **Given** uma cor ou um tema de leitura Pro escolhido e o Pro perdido **When** o app aplica o estilo **Then** a cor volta à padrão e o tema volta ao "Standard" sem apagar a escolha, e volta a valer quando o Pro volta; as cores gratuitas nunca mudam; só o ícone Classic é gratuito, e só o tema Standard (`ProStyleTests`).
- **Given** o catálogo local `Tably.storekit` **When** o alvo hospedado `TablyStoreTests` carrega os produtos **Then** os dois planos estão no mesmo grupo, o Mensal é por mês e o Anual por ano, o Anual está num nível acima do Mensal e os dois têm 1 semana grátis (`CatalogTests.proPlansShareTheGroupWithAWeekFreeAndYearlyOnTop`); assinar o Anual começa o teste grátis, restaurar lê a assinatura atual, e o Mensal sobe para o Anual na hora (`SubscriptionTests`).
- **Given** a pessoa sem Pro **When** abre Biblioteca › Saved e toca "See Tably Pro" **Then** o paywall mostra "pro.subscribe" e os planos anual e mensal; **Given** a simulação `pro` **When** a pessoa abre Ajustes **Then** a linha "Tably Pro" mostra o plano, e a tela traz a troca de plano com "Not Now" (`ProTests.testTheSavedInviteOpensThePaywall` e `testSettingsShowTheProPlanAndTheReadingThemes`, interface).
- **Given** a pessoa sem Pro **When** toca um controle Pro (Salvar, Ouvir, a 4ª fonte, silenciar um tema, um filtro, um ícone, uma cor ou um tema de leitura) **Then** o paywall abre e o VoiceOver lê "Requires Tably Pro"; **Given** a assinatura em "On Hold" **Then** o mesmo toque abre o gerenciamento de assinaturas da Apple, não o paywall (`ProAccess.perform` e `TablyNavigation.presentPro`, sem teste: lacuna).
- **Given** o paywall aberto **When** a pessoa vê a tabela **Then** as linhas são "Read, vote, comment and publish", "Hide, block and translate", "Trending topics", "RSS sources" (Grátis "Up to 3", Pro "Unlimited"), "Saved posts to read offline", "Library in iCloud" (Grátis "This device"), "Mute words and topics" e "Exclusive icons and reading themes", mais "Listen to posts" só com a flag `voices` ligada (sem teste: lacuna).

## Entities

```mermaid
classDiagram
  class ShopItem {
    proMonthly tably.pro.monthly
    proYearly tably.pro.yearly
    Int planLevel
  }
  class ShopCatalog {
    plans proYearly proMonthly
  }
  class Entitlement {
    none
    trial expires
    active expires
    expired date
    Bool isActive
  }
  class ProSubscription {
    State state
    ShopItem plan
    Bool willRenew
    ShopItem renewalPlan
    Date expirationDate
    Date gracePeriodEnd
    Bool isFreeTrial
    renewalTolerance 86400
    accessEnds Date
    grantsPro(at) Bool
    scheduledPlan ShopItem
    entitlement(at) Entitlement
  }
  class StoreState {
    Entitlement entitlement
    ProSubscription subscription
    load(from client, now) StoreState
  }
  class ProRule {
    isPro(isEnforced, client) Bool
  }
  class StoreClient {
    products(for ids)
    purchase(id) StorePurchase
    subscriptionStatuses()
    currentEntitlements()
    sync()
  }
  class StoreKitClient
  class StoreModel {
    products
    selectedPlan
    entitlement
    subscription
    isOnHold
    plans PaywallPlan[]
    planSwitch PlanSwitch
    start()
    refresh()
    subscribe() Bool
    buy(ShopItem) Bool
    switchPlan() Bool
    restore() Bool
    isPaywallOfferDue() Bool
  }
  class PaywallPlan {
    ShopItem item
    Int savingPercent
  }
  class PlanSwitch {
    ShopItem target
    Bool isUpgrade
  }
  class SimulatedPlan {
    real
    free
    trial
    pro
    renewalOff
    downgradeScheduled
    gracePeriod
    billingRetry
  }
  class ProAccess {
    Entitlement entitlement
    Bool isEnforced
    Bool isOnHold
    Bool isPro
    perform(action)
    present()
  }
  class ProShowcase {
    library
    sources
    filters
    appearance
  }
  class ProPitch {
    saved
    offline
    sync
    sources
    filters
    icons
    themes
    listen
  }
  StoreKitClient ..|> StoreClient
  StoreModel --> StoreClient
  StoreModel --> StoreState
  StoreState --> Entitlement
  StoreState --> ProSubscription
  ProSubscription --> ShopItem
  ShopCatalog --> ShopItem
  StoreModel --> PaywallPlan
  StoreModel --> PlanSwitch
  StoreModel --> SimulatedPlan : Debug
  ProRule ..> StoreState
  ProAccess --> Entitlement
  ProShowcase --> ProPitch
```

- **`ShopItem`, `ShopCatalog`, `Entitlement`, `PurchaseResult` e `ProSubscription`:** `TablyDomain/Store/Entitlement.swift`. O grupo de assinatura "Tably Pro" tem dois produtos: `tably.pro.yearly` (nível 1) e `tably.pro.monthly` (nível 2).
- **`StoreState`, `ProRule`, `StoreClient`, `StoreKitClient`, `StoreProduct`, `StoreTransaction`, `StoreModel`, `PaywallPlan`, `PlanSwitch`, `SimulatedPlan` e `StoreSimulation`:** `FeatureStore`. `StoreState.load` junta o estado do grupo (`Product.SubscriptionInfo.status`) com as transações; `ProRule` usa a mesma regra fora da janela, na abertura do app, para decidir se a Biblioteca sincroniza pelo iCloud.
- **`ProAccess`, `ProOnly`, `ProShowcase`, `ProPitch`, `ProShowcaseSection` e `ProPitchRow`:** `FeatureCore/Store`. O `ProAccess` entra no ambiente (`\.pro`); o padrão do ambiente é "sem direito e sem portão" (`isEnforced` falso), então as telas de teste e prévia veem tudo liberado.
- **`TrialReminder`:** interno ao `FeatureStore`; o lembrete diz "Your Tably Pro trial ends in 2 days".
- **`PaywallFeature`:** as 9 linhas da tabela do paywall, em `PaywallComparison.swift`.
- Nenhuma entidade do SwiftData ou do iCloud é criada por esta área; o direito vem sempre da loja da Apple. O que o Pro sincroniza (Biblioteca, salvos, fontes, filtros, vozes) é de outras áreas.

## Approach

1. **Estratégia da solução:** uma regra só para "é Pro" (`StoreState`), um cliente de loja atrás de um protocolo (`StoreClient`, com `StoreKitClient` na produção e `FakeStoreClient` nos testes), um `StoreModel` por app, criado no `TablyBootstrap` e iniciado antes do banco, e um portão `ProAccess` no ambiente. O `AppShell` monta o portão na `MainScreen` (`ProPresentation`, com `ProGate`) e na janela de Ajustes do Mac (`StandaloneProAccess`); os models que precisam saber recebem um closure que lê o `StoreModel` e a flag, para nunca guardar um valor velho. O paywall abre como folha a partir de `TablyNavigation.isShowingPaywall`.
2. **Decisões** (histórico em `docs/decisions.md`, "24/10/2026: fase 11, Tably Pro" e "24/10/2026: re-revisão da fase 11"; ADR 0005, 2026-10-24):
   - **Freemium** (ADR 0005, brief de 20/10/2026): Mensal R$ 14,90 e Anual R$ 99,90, 7 dias grátis para quem nunca assinou, Anual no nível 1, sem plano vitalício e sem Loja avulsa. Os preços por país e os produtos ficam no App Store Connect, com o usuário. Widgets e Siri são grátis (decisão de 20/10/2026) e os alertas de respostas também (decisão de 24/10/2026).
   - **Apple TV só lê** (ADR 0004): o Pro é lido na TV; o paywall e a assinatura existem no código também na TV, que assina pela loja da Apple.
   - **Paywall próprio, sem `SubscriptionStoreView`**: herói com a animação `pro`, tabela Grátis × Pro, linha do tempo do teste (só se elegível), cartões de plano com o Anual pré-selecionado e o selo "Best value", e rodapé com Restore, Redeem Code, Terms e Privacy. A troca de plano é uma folha (`PlanSwitchScreen`), nunca um `confirmationDialog`.
   - **A flag `pro` virou o interruptor do portão** e tem a chave `proGate`, para um registro remoto `pro` antigo não liberar o Pro. Na versão da loja o portão fica sempre ligado (`FeatureFlags.isOn(.pro)` devolve verdadeiro fora do Debug), e as substituições de flag e a simulação da loja só existem em Debug.
   - **Só transações verificadas** (`VerificationResult.verified`); não há servidor, recibo próprio nem telemetria.
   - **Ao perder o Pro nada some:** os salvos continuam legíveis, as fontes além de 3 continuam lidas, os filtros ficam guardados mas param de valer, o ícone volta ao padrão e a cor e o tema de leitura são calculados (`effectiveTint`, `effectiveReadingTheme`).
   - **Oferta automática** no máximo a cada 7 dias, depois do onboarding, sem Pro e fora de "On Hold"; os testes de interface a desligam com `-tably.paywall.offers NO`.
   - **Identidade:** o Pro é mostarda (`Color.retroMustard`) e as cores Pro (Gold, Midnight, Forest, Wine) são independentes do azul céu (ADR 0009, 2026-10-24).
   - O `FeatureStore` foi escrito a partir da referência do byescaleira-sdd (`monetization.md`) e não copiado do Cashly, que não tinha o estado do grupo, a troca de plano nem o `ProRule`.
3. **Tratamento de erros:**
   - Falha ao carregar produtos ou comprar vira `TablyError.persistence(<descrição do sistema>)` num alerta (`errorAlert`) do paywall; compra cancelada não é erro.
   - Compra pendente mostra o aviso de aprovação e libera quando a transação chega por `Transaction.updates`.
   - Restaurar sem nenhuma compra mostra o alerta "No purchases to restore on this Apple Account." (título "Restore Purchases").
   - Transação sem verificação é ignorada.
   - Sem produtos carregados, o botão de assinar fica desligado (`selected == nil`).
   - Em "On Hold" o portão leva ao gerenciamento de assinaturas e o paywall não oferece nova assinatura.
4. **Riscos:**
   - O `StoreKitClient` só roda de verdade nos testes hospedados e no sandbox; os testes do pacote usam o `FakeStoreClient` e não pegam divergência com a loja. O roteiro do sandbox está em [`docs/subscription-sandbox.md`](../../docs/subscription-sandbox.md).
   - O `Tably.storekit` e os produtos do App Store Connect precisam mudar juntos (preço ou nome); só o sandbox acusa a diferença.
   - A decisão de sincronizar a Biblioteca pelo iCloud é tomada uma vez, na abertura (`TablyBootstrap.prepare`, pelo `ProRule`); o código do app não a refaz ao assinar ou ao perder o Pro.
   - `TablyStoreTests` não entra em `scripts/test.sh`; roda por `scripts/store-test.sh`.
5. **Known divergences:**
   - **Fonte arredondada:** `.fontDesign(.rounded)` em `PaywallScreen` e `PlanSwitchScreen`, contra a regra 5 da constituição; coberta pela exceção `display-font` do ADR 0010 até a fase B.
   - **Feature importa feature:** o target `FeatureSettings` depende do `FeatureStore` no `Package.swift` (para o `StoreModel`, a troca de plano e a simulação), contra a regra 3 (features não se importam). O `ProAccess` no `FeatureCore` existe para evitar isso, mas a tela de Ajustes › Tably Pro ainda usa o model da loja.
   - **Cópias de peças do byescaleira-kit:** `Chip`, `SymbolBadge`, `SelectionMark`, `FlowLayout`, `ProgressBar` e `ModelHost`, usados pelo paywall e pelos cartões Pro. Saem na fase B.
   - **Lógica e conteúdo na view:** `PaywallFeature` (títulos e valores da tabela) mora em `PaywallComparison.swift`; `PaywallTimeline` calcula "Day \(days - 2)" e o chip do herói monta "\(days) days free, cancel anytime" na view; o identificador de acessibilidade do cartão de plano e o rótulo do chip na `PlanSwitchScreen` ramificam por `ShopItem` dentro do `body`.
   - **Pitch fora de sincronia com a flag:** "Included" em Ajustes › Tably Pro lista `ProPitch.allCases`, inclusive "Listen to posts", mesmo com a flag `voices` desligada, enquanto a tabela do paywall esconde a linha de Ouvir nesse caso.
   - **Número duplicado:** a linha "RSS sources" da tabela escreve `Up to 3` como literal (`String(appLocalized: "Up to \(3)")`) em vez de ler `SourceLibrary.freeLimit` (TBL-011); o limite e a tabela podem se separar.
   - **Texto do paywall incompleto:** o subtítulo do herói e a nota sob a tabela falam em "saved posts offline, iCloud, filters and themes" e omitem "Unlimited sources" e "Listen to posts", que a tabela e o ADR 0005 listam.
   - **Botões de gerenciar sem efeito na TV:** "Manage Subscription", "Turn On Renewal" e "Update Payment Method" ligam `isManagingSubscription`, mas o `ProPresentation` só trata iOS, visionOS e macOS; na Apple TV o toque não faz nada. Também `StoreModel.isManagingSubscription` é público e não é usado.
   - **Spec e código em conflito, vale o código:** `pro.md` descreve a flag como `pro` e um interruptor de emergência na revisão; o código usa a chave `proGate` e, na versão da loja, o portão não desliga. A spec cita testes de Salvos, Filtros e Temas e ícones que pertencem a outras áreas (TBL-007, TBL-014); aqui só `ProStyleTests` cobre o estilo Pro.
   - **Lacunas sem teste:** `ProAccess` (`isPro`, `perform`, `requirement`, `actionTitle`), `ProGate`, `TablyNavigation.presentPro`, `PaywallFeature`, `PaywallPlan` (títulos e preços), o texto de cobrança (`billingText`), `ProPresentation.offer`, `StoreKitClient` fora do alvo hospedado, a regra do portão em Release (`#if !DEBUG`), o resumo Pro (`RouteScreen.summarizer`), e a tela Ajustes › Tably Pro além da interface. `SubscriptionTests.monthlyUpgradesToAnnualRightAway` só afirma o upgrade dentro de um `if let`, então pode passar sem afirmar nada.

## Structure

Targets e arquivos reais (dependências: `FeatureStore` → `TablyDomain`, `TablyDesignSystem`, `TablyResource`, `FeatureCore`):

- **`TablyKit/Sources/TablyDomain/Store`:** `Entitlement.swift`.
- **`TablyKit/Sources/FeatureStore`**
  - `StoreClient.swift` (`StoreProduct`, `StoreTransaction`, `StorePurchase`, `StoreClient`), `StoreKitClient.swift`, `StoreState.swift` (`StoreState`, `ProRule`).
  - `StoreModel.swift`, `StoreModel+Plans.swift` (`PaywallPlan`, oferta, textos de cobrança), `StoreModel+Subscription.swift` (`PlanSwitch`, `planTitle`, `planDetail`, avisos), `StoreModel+Simulation.swift` e `StoreSimulation.swift` (Debug).
  - `PaywallScreen.swift` (`PaywallScreen`, `StorePolicy`), `PaywallComparison.swift` (`PaywallFeature`), `PaywallPlans.swift` (`PaywallTimeline`, `PaywallPlans`).
- **`TablyKit/Sources/FeatureCore`:** `Store/ProAccess.swift` (`ProAccess`, `ProOnly`, ambiente `\.pro`), `Store/ProShowcase.swift` (`ProShowcase`, `ProPitch`, `ProShowcaseSection`, `ProPitchRow`), `Flags/FeatureFlag.swift` e `FeatureFlags.swift` (a chave `proGate`), `Navigation/TablyNavigation.swift` (`isShowingPaywall`, `isManagingSubscription`, `presentPro`), `Colors/ProStyle.swift` (`ProColor`, `ReadingTheme`), `Icons/AppIcon.swift`, `Notifications/NotificationScheduling.swift`.
- **`TablyKit/Sources/FeatureSettings`:** `ProSettings.swift` (`ProSettingsSection`, `ProSettingsScreen`, `PlanSwitchScreen`, `TasteSection`), `ProAppearanceSections.swift` (ícones, cores e marca Pro), `ThemeSection.swift`, `StoreDeveloperSection.swift` (Debug), `SettingsModel.swift` (`isProActive`, `effectiveTint`, `effectiveReadingTheme`, `dropProStyle`), `FiltersScreen.swift` (convite e portão).
- **`TablyKit/Sources/AppShell`:** `ProGate.swift`, `ProPresentation.swift` (`ProPresentation`, `StandaloneProAccess`), `RouteScreen.swift` e `SectionScreen.swift` (closures de Pro no `SectionModels`).
- **App:** `Tably/Tably/TablyApp.swift` (`StoreModel`, `ProRule.isPro` para o iCloud), `Tably/Tably/Tably.storekit` (catálogo local, excluído do Release), `Info.plist` (`TablyTermsURL`, `TablyPrivacyURL`).
- **Testes:** `Tests/FeatureStoreTests/StoreModelTests.swift` e `FakeStoreClient.swift`, `Tests/FeatureSettingsTests/ProStyleTests.swift`; hospedados em `Tably/TablyStoreTests` (`CatalogTests.swift`, `SubscriptionTests.swift`, `StoreKitFixture.swift`) e interface em `Tably/TablyUITests/ProTests.swift`. O guia de validação é [`docs/subscription-sandbox.md`](../../docs/subscription-sandbox.md).

## Operations

Das folhas para cima. O código já existe; cada passo descreve o que o arquivo faz e como se verifica.

1. **Domínio da assinatura (`Entitlement`, `ProSubscription`, `ShopItem`, `ShopCatalog`):** `accessEnds` soma 1 dia à data de vencimento só quando a renovação está ligada, usa o fim da carência em `inGracePeriod` e nada nos outros estados; `grantsPro(at:)` vale para `subscribed` e `inGracePeriod` antes de `accessEnds`; `scheduledPlan` só existe com renovação ligada e plano diferente; `entitlement(at:)` devolve `.trial`, `.active`, `.expired` ou `.none`. Verificação: `scripts/test.sh --affected` (`StoreModelTests`).
2. **Regra de "é Pro" (`StoreState.load`, `ProRule`):** pega o estado do grupo (o que concede o Pro ou o que vence por último); sem estado, olha as transações ativas não revogadas e não trocadas de plano; sem nenhuma, procura a última transação vencida ou revogada para devolver `.expired`; `ProRule.isPro` devolve verdadeiro se o portão não é imposto e respeita a simulação de Debug. Depende de: 1. Verificação: `StoreModelTests.theRuleOutsideTheWindowMatches`, `refundsAndExpiryEndPro`.
3. **Cliente de loja (`StoreClient`, `StoreKitClient`):** produtos, elegibilidade à oferta, compra (no visionOS com confirmação na cena), direitos atuais, última transação, estados do grupo, transações em aberto, finalizar e sincronizar; só transações verificadas passam. Depende de: 1. Verificação: `TablyStoreTests` por `scripts/store-test.sh` (`CatalogTests`, `SubscriptionTests`).
4. **Modelo da loja (`StoreModel`):** `start` carrega produtos, atualiza o estado, trata transações pendentes e escuta `Transaction.updates` e `Status.updates`; `refresh` agenda a próxima verificação para o fim do acesso (se dentro de 60 dias) e ao voltar ao primeiro plano; `buy` é o caminho único de compra (`subscribe` e `switchPlan` passam por ele); `restore` sincroniza e relê; o lembrete de fim de teste é agendado 2 dias antes e pede a permissão de notificação só nesse momento; `isPaywallOfferDue` e `markPaywallOffered` guardam a data em `tably.paywall.lastOffer`. Depende de: 2, 3. Verificação: `StoreModelTests`.
5. **Textos e planos (`StoreModel+Plans`, `StoreModel+Subscription`):** `plans` com a economia (`Save 44%`), `trialDays`, `subscribeTitle` ("Start 7-day free trial" ou "Subscribe"), `billingText` ("Then <preço>. Cancel anytime."), `planTitle` ("Not Subscribed", "Free Trial", "Active", "Expired", "On Hold"), `planDetail` (as sete situações), `paymentNotice`, `renewalNotice` e `planSwitch` ("Switch to Annual", "Switch to Monthly", com preço e data). Depende de: 4. Verificação: `StoreModelTests`.
6. **Simulação (Debug):** `SimulatedPlan` e `StoreSimulation` montam uma assinatura de teste com vencimentos fixos (teste em 3 dias, Pro em 30, rebaixa em 200, carência em 13, nova tentativa há 3 dias); lidas dos `UserDefaults` só em Debug (`tably.developer.store.plan` e `.expires`). Depende de: 5. Verificação: `StoreModelTests.everySimulatedPlanMatchesTheRealRules`.
7. **Portão (`ProAccess`, `ProGate`, `ProOnly`, `ProShowcaseSection`):** `isPro` é verdadeiro se o portão não é imposto ou o direito está ativo; `perform` executa ou abre o paywall; `requirement` e `lockedValue` marcam o controle; `actionTitle` é "Update Payment Method" em espera e "See Tably Pro" nos outros casos; `ProGate` liga a flag `proGate` ao `StoreModel`. Depende de: 4. Verificação: `scripts/build.sh Debug ios`; sem teste de unidade.
8. **Paywall (`PaywallScreen`, `PaywallComparison`, `PaywallPlans`):** herói com a animação `pro`, tabela de 8 linhas (9 com Ouvir), linha do tempo do teste, cartões dos planos, barra de compra com restaurar, código de oferta (iOS e visionOS), Terms e Privacy lidos do `Info.plist`; nos tamanhos de acessibilidade a tabela empilha e a barra entra na rolagem. Depende de: 5, 7. Verificação: `ProTests` (interface).
9. **Ajustes › Tably Pro (`ProSettings`):** linha na raiz com o plano, aviso de pagamento, tela com plano, detalhe, aviso de renovação, troca de plano, "Included" (`ProPitch.allCases`), gerenciar, "Restore Purchases" e, só com Pro, "Reset Taste Profile". Depende de: 5, 7. Verificação: `ProTests.testSettingsShowTheProPlanAndTheReadingThemes`.
10. **Apresentação (`ProPresentation`):** monta a folha do paywall, a folha de gerenciamento da Apple (iOS e visionOS) ou a página de assinaturas (macOS), faz `refresh` ao voltar ao primeiro plano, aplica `isProActive` e `filtersEnabled` e devolve o ícone ao padrão quando o Pro acaba, e oferece o paywall a cada 7 dias. Depende de: 7, 8. Verificação: `ProStyleTests` e `scripts/build.sh Debug ios`.
11. **Pontos de bloqueio nas outras áreas:** Salvar (`ContentScreen`), Ouvir (`ContentListen`), a 4ª fonte (`SourcesScreen`, `ManageSourcesScreen`, `AddSourceScreen`), silenciar tema (`TrendingScreen`), filtros (`FiltersScreen`), ícones, cores e temas (`ProAppearanceSections`), o convite da Biblioteca (`LibraryScreen`) e o resumo do post (`RouteScreen`). Depende de: 7. Verificação: `ProTests` (interface).
12. **Textos:** chaves no `Localizable.xcstrings`, nos 10 idiomas `translated`, e os nomes e descrições dos produtos no App Store Connect (com o usuário). Verificação: `scripts/strings.sh`.

## Norms

- **Constituição, regra 3 (arquitetura):** o portão fica no `FeatureCore` (`ProAccess`) e as features leem `\.pro`; models `@MainActor @Observable`; a lógica de assinatura mora no `StoreModel` e no domínio, não nas views. (Divergência registrada em Approach: `FeatureSettings` ainda importa `FeatureStore`.)
- **Regra 4 (código):** zero comentários, zero warnings, Swift Testing com `FakeStoreClient` e `MemoryNotifications`, tokens do design system.
- **Regra 5 (design):** paywall e Ajustes em tela própria, sem `SubscriptionStoreView`; confirmação de troca numa folha (`PlanSwitchScreen`); sem anel nem `ProgressView(value:)`; toolbar sem `.fill`; layout adaptativo (a tabela e a barra de compra mudam nos tamanhos de acessibilidade); Reduzir movimento respeitado; cor mostarda para o Pro, sem identidade nova.
- **Regra 6 (textos):** inglês no código e `Text("Key")` nas telas, `String(appLocalized:)` nos models, 10 idiomas `translated`; preços e períodos vêm sempre do StoreKit (`displayPrice`), nunca de literais.
- **Acessibilidade:** o VoiceOver lê "Requires Tably Pro" nos controles bloqueados e "<recurso>: Free, <valor>; Pro, <valor>" em cada linha da tabela; os links legais têm 44 pt; os cartões de plano marcam o selecionado.
- **Regra 7 (verificação):** `scripts/test.sh --affected`, `scripts/build.sh Debug ios` e, quando mexer na loja, `scripts/store-test.sh` e o roteiro do sandbox.
- **Regra 9 (aprovação humana):** produtos, preços e envio ao App Store Connect só com o ok do usuário.
- **Regra 11 (fiscalização):** a exceção `display-font` do ADR 0010 cobre a fonte arredondada; nenhuma exceção nova.

## Safeguards

- **Funcional:**
  - O Pro vale em `subscribed` e `inGracePeriod`; nunca em `inBillingRetry`, `expired` ou `revoked`; reembolso e revogação tiram o Pro.
  - Uma assinatura que renova vale por 1 dia a mais que a data de vencimento (86 400 s) e nada a mais sem renovação.
  - O teste grátis só é oferecido a quem nunca assinou (elegibilidade da loja) e nunca em "On Hold" nem com assinatura existente.
  - Upgrade Mensal → Anual vale na hora; downgrade Anual → Mensal vale na renovação; teste grátis e renovação desligada não trocam de plano.
  - Existe um único caminho de compra (`buy`); o plano Anual vem pré-selecionado e fica primeiro.
  - A oferta automática do paywall aparece no máximo a cada 7 dias e nunca por cima de uma folha, de um guia, do onboarding ou da splash.
  - Ao perder o Pro nada se apaga: ícone, cor e tema voltam ao padrão, os filtros param de valer, as fontes além de 3 continuam lidas e os salvos continuam legíveis.
  - Na versão da loja o portão não desliga: `FeatureFlags.isOn(.pro)` é verdadeiro fora do Debug e a simulação não existe.
- **Desempenho:** o estado da loja é relido ao voltar ao primeiro plano, no fim do acesso (se dentro de 60 dias) e a cada mudança de status; nenhuma chamada à loja bloqueia a abertura (`StoreModel.start` roda em `Task`); a decisão de sincronizar a Biblioteca usa `ProRule` uma vez na abertura.
- **Segurança e privacidade:**
  - Só transações verificadas pela Apple contam; o app não tem servidor, recibo nem rastreio de compra, e nada de compra ou de identificador da loja é gravado em log ou enviado.
  - A permissão de notificação só é pedida quando a pessoa compra um teste grátis e o sistema ainda não decidiu; o texto não leva dado pessoal.
  - O `Tably.storekit` fica fora do build Release (`EXCLUDED_SOURCE_FILE_NAMES`) e as chaves de API do App Store Connect (`scripts/sandbox-tester.py`) nunca vão para o repositório.
  - As substituições de flag e a simulação da loja existem só em Debug, porque o cache das flags e as preferências podem ser editados fora do app.
  - O rótulo de privacidade continua "Data Not Collected": a compra é da Apple, e a sincronização do Pro vai para o iCloud da própria pessoa.
- **Integração e compatibilidade:**
  - IDs de produto da loja: `tably.pro.monthly` e `tably.pro.yearly`, no grupo "Tably Pro" (Anual no nível 1, Mensal no 2), os dois com oferta de 1 semana grátis; mudar um ID, o nível ou o grupo **QUEBRA** quem já assina. O `Tably.storekit` e o App Store Connect mudam juntos.
  - Chaves de `UserDefaults`: `tably.paywall.lastOffer`, `tably.paywall.offers` (`NO` desliga a oferta) e, só em Debug, `tably.developer.store.plan` e `tably.developer.store.expires`. A flag remota do portão é `proGate`; um registro `pro` antigo não vale.
  - Estilo Pro guardado: `tably.settings.tint` e `tably.settings.readingTheme` seguem salvos ao perder o Pro e voltam a valer ao assinar de novo.
  - Chaves de texto: "Tably Pro", "Start 7-day free trial", "Subscribe", "Best value", "Save \(n)%", "Requires Tably Pro", "See Tably Pro", "Update Payment Method", "Switch to Annual", "Switch to Monthly", "Restore", "Redeem Code", os nomes dos planos ("Annual", "Monthly"), as linhas da tabela e o lembrete "Your Tably Pro trial ends in 2 days"; mudar o texto-fonte invalida a tradução já feita.
  - Links legais: `TablyTermsURL` e `TablyPrivacyURL` no `Info.plist`; a diretriz 3.1.2 da App Store exige os dois no paywall (não aparecem na Apple TV).
  - Deep links: não há link para o paywall; os pontos de entrada são os controles Pro e Ajustes › Tably Pro.
  - Argumentos de teste em uso na suíte de interface: `-tably.developer.store.plan pro|free` e `-tably.paywall.offers NO`.
- **Fora do escopo:** plano vitalício, Loja avulsa, compras dentro do app além da assinatura, ofertas promocionais ou de recuperação, compartilhamento em família como recurso, validação de recibo própria, telemetria de conversão, mudar preços ou produtos, o resumo com Foundation Models além do portão, e corrigir qualquer divergência listada em Approach.
