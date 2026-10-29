# Atualização obrigatória, flags remotas e painel de admin (como está hoje)

## Requirements

Quem opera o Tably precisa corrigir um problema sério ou tirar uma versão velha de circulação sem publicar outra versão, e ligar ou desligar partes do app com segurança. Para isso o app lê duas coisas do banco público do CloudKit, sem login: a política de versões por plataforma (`AppRelease`) e as flags remotas (`FeatureFlag`). Com a política, ele decide sozinho se está em dia, se recomenda atualizar ou se bloqueia o app inteiro. Com as flags, ele liga ou desliga recursos por grupo de lançamento. Quem edita as duas é o painel `admin/` (Node 22), que só escreve nesses registros; o app só lê.

Este canvas registra o código como ele é. Cobre `TablyDomain/Update` e `TablyDomain/Flags`, `FeatureCore/Update` (`AppUpdateModel`, `UpdateHoldModel`, textos) e `FeatureCore/Flags` (`FeatureFlag`, `FeatureFlags`), a leitura no `TablyData/Services` (`CloudKitAppReleaseSource`, `CloudKitFlagSource`), as telas do `AppShell/Update` (bloqueio e recomendação), a montagem no `TablyApp`, e o serviço `admin/` com seus testes. O guia vivo é `docs/force-update.md` (comportamento) e `docs/admin.md` (operação); a ponte que o painel também controla está no canvas TBL-017.

Definição de pronto:

- **Given** versões em texto **When** `AppVersion` compara **Then** `1.10.0` é maior que `1.9.2`, `2.0` que `1.99.99`, `1.0.1` que `1.0`, `10` que `9.9.9` e `1.2.10` que `1.2.9`; `1.0`, `1.0.0` e `1` são iguais e têm o mesmo hash; ficam recusados `""`, `1.`, `.1`, `1..2`, `1.2.3.4`, `a.b`, `1.-2`, `1.2b`, algarismos de largura total e `1 .2`; no JSON a versão é uma string (`AppReleaseTests.comparesNumerically`, `trailingZerosAreEqual`, `rejectsMalformedVersions`, `versionCodesAsAString`).
- **Given** a política com mínima `1.0.0` build 60 e recomendada `1.2.0` build 70 **When** `AppRelease.state(for:)` avalia **Then** `0.9` build 99 e `1.5` build 59 são `UpdateState.required` (versão **ou** build abaixo da mínima), `1.0` build 60 é `.recommended`, `1.1.9` build 80 e `1.2` build 69 são `.recommended`, `1.2.0` build 70 e `1.10` build 90 são `.current`, e `recommendationID` é "1.2.0 (70)" (`AppReleaseTests.blocksBelowTheMinimumVersionOrBuild`, `recommendsBelowTheRecommendedVersionOrBuild`).
- **Given** o `Info.plist` sem build ou com versão "—" **When** `InstalledApp(info:)` lê **Then** devolve `nil`, e `nil` nunca bloqueia: o estado é `.current`; com `CFBundleShortVersionString` "1.0" e `CFBundleVersion` "66" a descrição é "1.0 (66)" (`AppReleaseTests.readsTheInstalledAppFromTheBundleInfo`, `cacheEnforcesOnlyInReleaseAndSimulatesOnlyInDebug`).
- **Given** o cache `AppReleaseCache` com política e simulação `.recommended` **When** `state(for:enforces:)` roda **Then** com `enforces` verdadeiro vale a política (`.required` para a versão `0.9` build 10), com `enforces` falso vale só a simulação (`.recommended`, ou `.current` sem simulação), e `remoteState` ignora a simulação (`AppReleaseTests.cacheEnforcesOnlyInReleaseAndSimulatesOnlyInDebug`).
- **Given** a última política gravada em `app-release.json` **When** o app reabre, ou o arquivo está corrompido **Then** a política volta igual, e um arquivo ilegível vira um cache vazio (`.current`) (`AppReleaseTests.storeKeepsTheLastPolicyOnDisk`). As plataformas são `ios`, `macos`, `tvos` e `visionos`, os mesmos nomes dos registros do CloudKit (`platformsMatchCloudKitRecordNames`).
- **Given** o registro `AppRelease` do CloudKit **When** `CloudKitAppReleaseSource.release(from:)` lê **Then** lê `minimumVersion` "1.0.0" build 60 e `recommendedVersion` "1.10.0" build 80; uma recomendada abaixo da mínima sobe para a mínima ("1.1.0"/10 com mínima "1.2.0"/90 vira "1.2.0"/90); build ausente vale 0; versão ilegível ("one") ou tipo de registro errado (`FeatureFlag`) dão `nil` (`AppReleaseRecordTests.readsTheFields`, `recommendedNeverFallsBelowTheMinimum`, `missingBuildsCountAsZero`, `rejectsBrokenRecords`). Registro com campos inválidos vira `TablyError.onFetch` e registro inexistente (`unknownItem`) vira "sem política"; as duas pontas do `fetch` não têm teste, porque dependem do `CKDatabase`.
- **Given** a política com mínima `1.1.0` e o app em `1.0` build 66 na plataforma `.visionos` **When** `AppUpdateModel.refresh()` lê **Then** `isRequired` é verdadeiro e a fonte foi chamada com `[.visionos]` (`AppUpdateModelTests.blocksAfterReadingARequiredPolicy`).
- **Given** o app bloqueado e o aparelho sem rede **When** o app reabre e lê de novo **Then** continua bloqueado pelo cache; **Given** a política removida do CloudKit **When** a leitura devolve `nil` **Then** o estado volta a `.current` (`AppUpdateModelTests.offlineKeepsTheCachedBlock`, `aMissingRecordClearsThePolicy`). A falha de leitura nunca apaga a política guardada.
- **Given** o intervalo de leitura **When** o app volta ao primeiro plano **Then** só lê de novo depois de 15 minutos (`AppUpdateModel.interval`), ou de 1 minuto (`blockedInterval`) enquanto está bloqueado; `refresh(force: true)` ignora o intervalo (`AppUpdateModelTests.waitsBetweenReads`).
- **Given** a política com recomendada `1.1.0` e o app em `1.0` **When** o aviso é oferecido **Then** aparece uma vez por versão recomendada: dispensar sem ter aparecido não registra; depois de aparecer e dispensar, `isRecommendationDue` fica falso, inclusive numa nova abertura; com a recomendada `1.2.0` o aviso volta (`AppUpdateModelTests.recommendationShowsOncePerRecommendedVersion`).
- **Given** uma build Debug (`enforces` falso) com a política mínima `9.0.0` **When** o app lê **Then** o estado é `.current` e `remoteState` é `.required`; `simulate(.required)` bloqueia e é gravada no cache, `simulate(.recommended)` oferece o aviso, `simulate(nil)` volta a `.current`; uma build que impõe a política ignora `simulate`; o argumento `-tably.developer.update required` só simula quando `enforces` é falso (`AppUpdateModelTests.developmentBuildsOnlySimulate`, `theDeveloperArgumentSimulatesOnlyInDevelopmentBuilds`, `aStaleSimulatedDismissalIsIgnored`).
- **Given** a mínima `1.1.0` e a recomendada `1.2.0` **When** o texto é montado **Then** o título do bloqueio é "Update Tably" e a mensagem é "Version 1.0 is no longer supported. Update to 1.1.0 or later."; quando a versão está igual e só a build falha, os números ganham a build ("1.0 (66)", "1.0.0 (70)", "1.0.0 (80)"); a recomendação cita só a versão, sem parênteses, e tem o título "A new Tably is available"; sem política em cache valem os textos genéricos "This version is no longer supported. Update to keep reading TabNews in Tably." e "Update for the latest fixes and improvements. It only takes a moment." (`AppUpdateModelTests.textsCiteTheVersions`).
- **Given** `TablyAppStoreID` "1234567890" **When** `AppUpdateModel.storeURL(info:)` roda **Then** devolve `https://apps.apple.com/app/id1234567890`; chave vazia ou ausente dá `nil` e a tela de bloqueio fica sem o botão "Update" (`AppUpdateModelTests.storeLinkUsesTheAppStoreID`; a ausência do botão não tem teste).
- **Given** duas conexões ("sharing" e "web") entregues ao `UpdateHoldModel` **When** a abertura está livre **Then** as duas começam, na ordem `start sharing`, `start web`; **When** a abertura está bloqueada **Then** nada começa; **When** o bloqueio chega com o app aberto **Then** elas param e, quando sai, recomeçam; **When** a rede cai com o bloqueio ativo **Then** segue parado; **When** o estado vira no meio de uma transição **Then** o model termina no estado atual (`["start web", "stop web", "start web"]`) (`UpdateHoldModelTests`, oito testes).
- **Given** nenhuma flag remota **When** `FeatureFlags.isOn` responde **Then** devolve `defaultValue` de cada `FeatureFlag` (`guides`, `translation` e `proGate` ligadas, `voices` desligada); uma substituição de Debug vence e pode ser limpa; um registro remoto com `rollout` 0 desliga e com 100 liga; o grupo de lançamento (`bucket`) fica entre 0 e 99 e não muda entre aberturas (`FeatureFlagsTests`, quatro testes). Em Release, `isOn(.pro)` devolve sempre verdadeiro e as substituições nunca são lidas; isso não tem teste porque a suíte roda em Debug.
- **Given** o formulário de versões do painel com `env=production`, `platform=ios`, mínima `1.0.0` build 66 e recomendada `1.1.0` build 70 **When** o admin grava **Then** o registro `AppRelease` com `recordName` "ios" ganha `platform`, `minimumVersion`, `minimumBuild`, `recommendedVersion` e `recommendedBuild` (strings e inteiros de 64 bits) só em Production, o ambiente Development fica vazio, e a página mostra "Remoto: mínima 1.0.0 (66), recomendada 1.1.0 (70)"; uma recomendada `0.9.0` dá `error=recommended_below_minimum&field=recommendedVersion`, a mínima `1.0` dá `invalid_version`, build `abc` dá `invalid_build`, plataforma `android` dá `unknown_platform` e ambiente `staging` dá `error=env`; "Remover política" apaga o registro (`admin/test/app.test.mjs › versions screen…`, `versions.test.mjs`, `cloudkit.test.mjs › app releases…`).
- **Given** o formulário de flags com `name=guides`, `isOn=on` e `rollout=40` em Production **When** o admin grava **Then** o registro `FeatureFlag` "guides" tem `isOn` 1 e `rollout` 40 só em Production; `rollout` 101 dá `invalid_rollout`; `name=nope` dá `unknown_flag`; "voltar ao padrão" apaga o registro; as ações entram no registro de auditoria (`admin/test/app.test.mjs › flags screen reads and writes CloudKit per environment`). O catálogo do painel hoje tem uma flag só, `guides`, com o título "Guias".
- **Given** o painel sem conta configurada **When** sobe **Then** imprime um código de configuração de uso único (16 caracteres em 4 grupos, válido 30 minutos); a senha tem 14 caracteres ou mais; entrar exige senha **e** passkey com verificação do usuário; cinco falhas do mesmo IP em 15 minutos bloqueiam o IP por 15 minutos (resposta 429); o cookie `tably_admin` sai com `HttpOnly; Secure; SameSite=Strict; Path=/admin; Max-Age=43200` e é renovado a cada uso; escrita sem `Origin: https://tably.byescaleira.com` recebe 403 (`admin/test/app.test.mjs`, testes `setup code…`, `sign in needs both…`, `five failures…`, `session cookie flags…`, `writes without the site origin…`).
- **Given** um pedido ao CloudKit **When** o admin assina **Then** a mensagem é `data ISO-8601 sem milissegundos:SHA-256 do corpo em base64:subcaminho`; uma chave errada devolve `AUTHENTICATION_FAILED`, falta de chave devolve `NOT_CONFIGURED` e um ambiente diferente de `development` e `production` devolve `BAD_ENVIRONMENT` (`admin/test/cloudkit.test.mjs`).

## Entities

```mermaid
classDiagram
  class UpdateState {
    current
    recommended
    required
  }
  class AppPlatform {
    ios
    macos
    tvos
    visionos
    current AppPlatform
  }
  class AppVersion {
    Int[] components
    1 a 3 partes
  }
  class InstalledApp {
    AppVersion version
    Int build
  }
  class AppRelease {
    AppVersion minimumVersion
    Int minimumBuild
    AppVersion recommendedVersion
    Int recommendedBuild
    state(InstalledApp) UpdateState
    recommendationID String
  }
  class AppReleaseCache {
    AppRelease? release
    Date? fetchedAt
    UpdateState? simulated
  }
  class AppReleaseStore {
    app-release.json
    enforces Bool
    blocks Bool
  }
  class AppReleaseSource {
    fetch(AppPlatform) AppRelease?
  }
  class CloudKitAppReleaseSource {
    recordType AppRelease
  }
  class AppUpdateModel {
    interval 900 s
    blockedInterval 60 s
    state UpdateState
    isRequired Bool
    isRecommendationDue Bool
    refresh(force)
    simulate(UpdateState?)
  }
  class UpdateHoldModel {
    Bool isHolding
    attach(Connection[])
    apply()
  }
  class Connection {
    start()
    stop()
  }
  class FeatureFlag {
    guides
    translation
    proGate
    voices
    defaultValue Bool
  }
  class FeatureFlags {
    Int bucket
    isOn(FeatureFlag) Bool
    override(FeatureFlag, Bool?)
    refresh()
  }
  class RemoteFlag {
    Bool isOn
    Int rollout
  }
  class RemoteFlagSource {
    fetch() map
  }
  class CloudKitFlagSource {
    recordType FeatureFlag
  }
  InstalledApp --> AppVersion
  AppRelease --> AppVersion
  AppRelease ..> UpdateState
  AppReleaseCache --> AppRelease
  AppReleaseCache --> UpdateState
  AppReleaseStore --> AppReleaseCache
  CloudKitAppReleaseSource ..|> AppReleaseSource
  AppUpdateModel --> AppReleaseStore
  AppUpdateModel --> AppReleaseSource
  AppUpdateModel --> AppPlatform
  UpdateHoldModel --> AppUpdateModel
  UpdateHoldModel "1" --> "*" Connection
  FeatureFlags --> RemoteFlagSource
  CloudKitFlagSource ..|> RemoteFlagSource
  FeatureFlags --> FeatureFlag
  FeatureFlags --> RemoteFlag
```

- **`AppVersion`:** de 1 a 3 números separados por ponto; a comparação completa com zeros e a igualdade ignoram zeros finais.
- **`InstalledApp`:** versão e build do `Bundle.main`; `nil` quando não dá para ler.
- **`AppRelease`:** a política de uma plataforma; `state(for:)` é a regra dos três estados.
- **`AppReleaseCache` e `AppReleaseStore`:** o que está em `app-release.json`, com política, instante da leitura e simulação; o arquivo mora na pasta `tably` do App Group `group.com.byescaleira` e, sem o grupo, no Application Support. `AppReleaseStore.enforces` é verdadeiro em Release e falso em Debug.
- **`AppUpdateModel`:** `@MainActor @Observable`; decide o estado efetivo, controla o intervalo de leitura, o aviso uma vez por versão e a simulação.
- **`UpdateHoldModel`:** `@MainActor @Observable`; liga e desliga uma lista de conexões quando o bloqueio chega ou sai. Hoje a lista entregue ao `attach` é vazia.
- **`FeatureFlag` e `FeatureFlags`:** o catálogo é fechado em 4 casos; o `rawValue` do portão do Pro é `proGate`, que é o nome do registro remoto. `isOn` segue substituição de Debug, depois registro remoto (`isOn && bucket < rollout`), depois o padrão.
- **`RemoteFlag`:** `isOn` e `rollout` (limitado a 0...100).
- **Admin (`admin/src`):** `createApp` (rotas, autenticação, auditoria), `createCloudKit` (assina e fala com a API web do CloudKit), `FLAGS`, `PLATFORMS`, `parseFlagForm`, `parseReleaseForm`, `createBridge` (cliente da porta de controle da ponte, ver TBL-017).

## Approach

1. **Estratégia da solução:** a política e as flags vivem no **banco público do CloudKit** (container `iCloud.tably`); a carga de leitura é da Apple e o Tably não tem servidor de dados. O app lê sem login e guarda a última política em arquivo, para o bloqueio resistir ao modo avião. O painel `admin/` é a única forma de escrever, com uma chave server-to-server por ambiente. As decisões de bloqueio ficam em tipos puros do `TablyDomain` (`AppVersion`, `AppRelease`), o estado e o relógio no `AppUpdateModel`, a entrega da tela no `AppShell`.
2. **Decisões** (datas em `docs/decisions.md`):
   - **Política por plataforma, com `tvos` próprio** (20/10/2026, Apple TV como quinta plataforma; ADR 0004): a Apple TV tem versão própria no App Store Connect.
   - **Sem "Export Data" na tela de bloqueio** (20/10/2026 para a Apple TV e 21/10/2026 para todas, saída do template): a tela só tem "Update" (e "Stop Simulating" na simulação). Volta com os salvos do Pro, no backlog (fase 11).
   - **Portão do Pro por flag `proGate`** (24/10/2026, fase 11; ADR 0005): em Release a flag é ignorada e o portão fica sempre ligado; as substituições e a simulação só existem em Debug, porque o cache das flags e as preferências podem ser editados e o banco público aceita registros de qualquer usuário.
   - **Tradução atrás da flag `translation`**, ligada por padrão (22/10/2026), e **Ouvir atrás da flag `voices`**, desligada por padrão e de operação (22/10/2026; ADR 0006 e 0007).
   - **Admin como serviço separado** (Node 22, uma dependência com versão fixa, `package-lock.json`), com senha e passkey, sessão em memória e registro de ações sem dados de usuários.
3. **Tratamento de erros:**
   - Falha de leitura da política ou das flags é silenciosa: o app guarda o que tinha e tenta de novo no próximo intervalo. A flag usa o valor remoto guardado em `tably.flags.remote` e, sem ele, o padrão.
   - Registro de política inválido conta como falha de leitura (`TablyError.onFetch`), nunca como "sem política". O `unknownItem` é o único erro que vira "sem política".
   - Sem rede vale o cache; enquanto bloqueado, o app tenta de novo a cada minuto.
   - No admin, erro do CloudKit volta ao formulário com `?error=<código>`; ponte fora do ar mostra "não alcançável"; toda escrita fora do `Origin` do site recebe 403.
4. **Riscos:**
   - Um registro errado em Production bloqueia todo mundo → o formulário exige `recommended >= minimum` e confirma a gravação em Production; remover o registro solta o bloqueio em até 1 minuto.
   - Deploy do esquema do CloudKit para Production é irreversível e é do usuário → sem ele, a loja lê `.current` e as flags caem nos padrões.
   - O App Group `group.com.byescaleira` é compartilhado entre apps da byescaleira → o arquivo fica na subpasta `tably`.
5. **Known divergences** (do playbook `byescaleira-sdd` e dos guias vivos; nada foi corrigido):
   - **Catálogo do admin diferente do app.** `admin/src/flags.mjs` só conhece `guides`; o app tem `guides`, `translation`, `proGate` e `voices`. O painel recusa nomes que não conhece, então `translation`, `proGate` e `voices` não podem ser controladas remotamente. `docs/admin.md` e `admin/README.md` dizem que o catálogo tem `guides` e `web`, e citam a flag `web` como alavanca de carga; não existe `FeatureFlag.web`. Pede ação.
   - **Tela de bloqueio sem "Export Data".** O exemplo do playbook e `docs/force-update.md` pedem "Update" e "Export Data"; a exceção está em `decisions.md` (20 e 21/10/2026) e o retorno no backlog (P1, fase 11). Pede ação (voltar ou ADR).
   - **"Update" some sem `TablyAppStoreID`.** Com a chave vazia a tela de bloqueio fica sem nenhum botão. Hoje a chave está preenchida no `Info.plist`; nenhum teste ou guarda cobre o caso. Pede ação.
   - **Flags só são lidas uma vez por abertura.** `TablyBootstrap.prepare` chama `flags.refresh()` uma vez; não há leitura ao voltar ao primeiro plano nem intervalo, e o erro é engolido. Pede avaliação.
   - **Lacunas sem teste.** `CloudKitFlagSource.fetch`, `CloudKitAppReleaseSource.fetch` (incluindo `unknownItem`), a troca de tela por `update.isRequired` no `TablyRootView`, `UpdateRequiredScreen`, `UpdateRecommendation` (atraso de 600 ms e as condições `isFree`), a janela de Ajustes do Mac sendo trocada pela tela de bloqueio, o ramo Release de `FeatureFlags.isOn(.pro)`, e a ordem do `TablyBootstrap.prepare` (`hold.attach([])`). Pede ação.
   - **`clientIP` diferente entre ponte e admin.** A ponte usa o primeiro valor de `X-Forwarded-For`, o admin usa o último. Atrás do Caddy da VPS só um dos dois reflete o cliente; precisa ser conferido (limites por IP e bloqueio de login dependem disso). Pede conferência.
   - **Siri e Atalhos citados no guia, mas sem intents.** `docs/force-update.md` descreve intents lendo `AppReleaseStore.shared.blocks`; o app não tem App Intents (ver TBL-016), e o `pendingURL` do `TablyServices` não tem quem o preencha. Só registro.
   - **Testes do admin acoplados à ponte.** `npm test` usa `../bridge/server.mjs` como ponte real. Só registro.

## Structure

- **`TablyDomain/Update`:** `AppVersion.swift`, `AppRelease.swift` (`UpdateState`, `AppPlatform`, `InstalledApp`, `AppRelease`, `AppReleaseSource`), `AppReleaseStore.swift` (`AppReleaseCache`, `AppReleaseStore`).
- **`TablyDomain/Flags`:** `RemoteFlag.swift` (`RemoteFlag`, `RemoteFlagSource`).
- **`TablyData/Services`:** `CloudKitAppReleaseSource.swift`, `CloudKitFlagSource.swift`; o container vem de `TablyDatabase.cloudContainer` ("iCloud.tably").
- **`FeatureCore/Update`:** `AppUpdateModel.swift`, `AppUpdateModel+Text.swift`, `UpdateHoldModel.swift`.
- **`FeatureCore/Flags`:** `FeatureFlag.swift`, `FeatureFlags.swift` (inclui o `\.featureFlags` do ambiente e `View.featureFlags(_:)`).
- **`AppShell/Update`:** `UpdateRequiredScreen.swift` (bloqueio, público porque o app também a usa na janela do Mac), `UpdateRecommendation.swift` (modificador e folha de recomendação).
- **App:** `Tably/Tably/TablyApp.swift` (`TablyBootstrap`: no simulador `FeatureFlags()` e `AppUpdateModel()` sem fonte; nos aparelhos `CloudKitFlagSource()` e `CloudKitAppReleaseSource()`; `TablyRootView` troca o app pela tela de bloqueio; `TablySettingsWindow` faz o mesmo no Mac), `Tably/Tably/Tably.entitlements` (App Group `group.com.byescaleira` e container `iCloud.tably`), `Tably/Tably/Info.plist` (`TablyAppStoreID`).
- **Admin (`admin/`):** `src/main.mjs` (configuração por ambiente), `app.mjs`, `auth.mjs`, `cloudkit.mjs`, `versions.mjs`, `flags.mjs`, `bridge.mjs`, `audit.mjs`, `views.mjs`, `public/admin.css` e `admin.js`, `Dockerfile`, `compose.yaml`, `README.md`, `package.json` e `package-lock.json`.
- **Testes:** `TablyKit/Tests/TablyDomainTests/AppReleaseTests.swift`, `TablyDataTests/AppReleaseRecordTests.swift`, `FeatureCoreTests/AppUpdateModelTests.swift`, `UpdateHoldModelTests.swift`, `FeatureFlagsTests.swift`; `admin/test/app.test.mjs`, `cloudkit.test.mjs`, `versions.test.mjs` e `helpers.mjs`.
- **Guias vivos:** `docs/force-update.md`, `docs/admin.md`, `docs/validation.md#atualização-obrigatória`.

## Operations

Das folhas para cima:

1. **Versões e política (`TablyDomain/Update`):** `AppVersion`, `InstalledApp`, `AppRelease.state(for:)`, `recommendationID`. Verificação: `AppReleaseTests`.
2. **Cache em disco (`AppReleaseCache`, `AppReleaseStore`):** `read()` devolve cache vazio se o arquivo falta ou está corrompido; `write` cria a pasta e grava de forma atômica, com datas ISO-8601 e chaves ordenadas; `state(for:enforces:)` e `blocks`. Depende de: 1. Verificação: `AppReleaseTests.storeKeepsTheLastPolicyOnDisk`.
3. **Leitura no CloudKit (`CloudKitAppReleaseSource`, `CloudKitFlagSource`):** a política é lida por `CKDatabase.record(for:)` com o `recordName` igual à plataforma, sem consulta; as flags por `CKQuery` do tipo `FeatureFlag` com `TRUEPREDICATE` e limite de 200. Depende de: 1. Verificação: `AppReleaseRecordTests`; a leitura de flag não tem teste.
4. **Flags (`FeatureFlag`, `FeatureFlags`):** catálogo fechado, `isOn` na ordem Release-pro, substituição, remoto com rollout, padrão; o `bucket` vem de um hash do tipo FNV-1a do `installID` gravado em `tably.flags.installID`, módulo 100; `refresh()` troca o mapa remoto e o grava em `tably.flags.remote`. Verificação: `FeatureFlagsTests`.
5. **Modelo de atualização (`AppUpdateModel`, `+Text`):** lê o cache, aplica a simulação do argumento `tably.developer.update` só quando `enforces` é falso, controla o intervalo de 15 e de 1 minuto, o aviso uma vez por versão (`tably.update.dismissedRecommendation`), os textos e `storeURL`. Depende de: 1 a 3. Verificação: `AppUpdateModelTests`.
6. **Conexões presas (`UpdateHoldModel`):** `attach` entrega a lista uma vez e chama `apply`; `apply` itera até `isHolding == update.isRequired`, parando ou iniciando cada conexão na ordem. Depende de: 5. Verificação: `UpdateHoldModelTests`.
7. **Telas (`AppShell/Update`):** `UpdateRequiredScreen` (animação `launch` em loop, "Update" se há `appStoreURL`, "Stop Simulating" se simula) e `UpdateRecommendation` (folha "A new Tably is available" com "Update" e "Not Now", oferecida 600 ms depois de a abertura estar livre, sem guia, folha ou onboarding). Depende de: 5. Verificação: build das plataformas; sem teste.
8. **Composição (`TablyApp`):** `TablyBootstrap.prepare` abre a loja, lê a política (esperando se já bloqueia, sem esperar se não), abre o banco, dispara `flags.refresh()` e entrega `hold.attach([])`; `TablyRootView` troca o app pela tela de bloqueio com fade de 0,2 s, relê ao voltar ao primeiro plano e chama `hold.apply()` quando `isRequired` muda. Depende de: 4 a 7. Verificação: roteiro manual de `docs/validation.md`.
9. **Admin: núcleo (`versions.mjs`, `flags.mjs`, `cloudkit.mjs`):** `parseVersion` (x.y.z, números sem zero à esquerda), `parseReleaseForm`, `parseFlagForm`, `signRequest` e as operações `records/query`, `records/lookup` e `records/modify` (`forceReplace` e `forceDelete`). Verificação: `node --test admin/test/*.mjs` (`versions.test.mjs`, `cloudkit.test.mjs`).
10. **Admin: segurança e telas (`auth.mjs`, `audit.mjs`, `app.mjs`, `views.mjs`):** código de configuração, senha com scrypt, passkey, limitador, sessões em memória, desafios, rotas `/admin/overview`, `/flags`, `/versions`, `/bridge`, `/audit`, `/health`, cabeçalhos de segurança e registro de ações. Depende de: 9. Verificação: `admin/test/app.test.mjs`.
11. **Admin: execução (`main.mjs`, `Dockerfile`, `compose.yaml`):** container `tably-admin` em `127.0.0.1:3120`, `read_only`, `cap_drop: ALL`, `no-new-privileges`, limite de 256 MB, usuário `node`, `secrets/` e `data/` como únicos volumes graváveis, rede externa `tably-control` para falar com a ponte. Verificação: roteiro de `admin/README.md`.

## Norms

- **Regra 3 (arquitetura):** regra de decisão em tipos puros do `TablyDomain`; `@MainActor @Observable` para `AppUpdateModel`, `UpdateHoldModel` e `FeatureFlags`; injeção por `@Environment(Tipo.self)`; tela só mostra.
- **Regra 4 (código):** zero comentários, zero warnings, Swift Testing para lógica nova, relógio injetado (`now`) e fontes falsas nos testes.
- **Regra 6 (textos):** "Update Tably", "A new Tably is available", "Update", "Not Now" e "Stop Simulating" em inglês, com 10 idiomas no catálogo; sem texto livre vindo do servidor: título e mensagem são fixos e só os números vêm do registro.
- **Regra 9 (aprovação humana):** Deploy do esquema do CloudKit para Production, publicação do admin na VPS e alteração de política em Production são do usuário, pedido a cada vez.
- **Regra 11 (fiscalização):** nenhuma exceção da auditoria cobre estas áreas.
- **Admin e servidor (skill `backend`):** Node 22 sem framework, `node:http`, uma dependência com versão fixa e `package-lock.json`, configuração que falha fechada (sem chave, `NOT_CONFIGURED`), logs sem segredo, testes com `node --test`, container endurecido.
- **Segredos:** `secrets/cloudkit.pem`, `secrets/auth.json` e o `.env` (com `BRIDGE_ADMIN_TOKEN` e os identificadores das chaves) nunca entram no repositório nem em log; os arquivos de segredo têm modo 600.

## Safeguards

- **Funcional:**
  - O app nunca bloqueia se não consegue ler a própria versão e build (`InstalledApp` nulo é `.current`).
  - Uma recomendada abaixo da mínima nunca existe: o app a sobe para a mínima, e o painel a recusa.
  - Falha de leitura nunca apaga a política guardada; só um registro inexistente (`unknownItem`) a limpa.
  - Build Release sempre impõe a política; só Debug simula e só Debug aceita substituição de flag.
  - Em Release `FeatureFlags.isOn(.pro)` é sempre verdadeiro, o que mantém o portão do Pro ligado mesmo que um registro `proGate` ou `pro` diga o contrário.
  - O aviso de recomendação aparece no máximo uma vez por valor de `recommendationID`.
- **Desempenho:** leitura da política no máximo a cada 900 s (60 s bloqueado); uma consulta de flags por abertura com `resultsLimit` 200; chamadas do admin ao CloudKit com limite de 10 s e à ponte com 5 s; o admin cabe em 256 MB; a abertura bloqueada espera a leitura, a livre não espera.
- **Segurança e privacidade:**
  - O app não envia dado da pessoa: só lê dois tipos públicos do CloudKit.
  - O cache `app-release.json` guarda políticas de versão, nada pessoal.
  - O admin exige senha (mínimo de 14 caracteres, scrypt com N = 2^15) e passkey; cinco erros por IP em 15 minutos bloqueiam por 15 minutos; sessão de 12 horas em memória, cookie `HttpOnly; Secure; SameSite=Strict; Path=/admin`; toda escrita confere `Origin`; CSP sem script inline, `frame-ancestors 'none'`, `Cache-Control: no-store`.
  - O código de configuração vale 30 minutos e uma vez; desafios de WebAuthn vivem 5 minutos (cadastro) e 2 minutos (entrada).
  - O registro de ações (`data/audit.log`, modo 600) guarda o que mudou e o IP de quem operou, nunca dados de usuários do app nem segredos.
  - A chave server-to-server do CloudKit só existe na VPS; a porta interna da ponte só na rede Docker `tably-control`.
- **Integração e compatibilidade:**
  - Esquema do CloudKit (banco público, `iCloud.tably`): `AppRelease` com `recordName` igual à plataforma e os campos `platform`, `minimumVersion`, `minimumBuild`, `recommendedVersion`, `recommendedBuild`; `FeatureFlag` com `recordName` igual ao nome e os campos `name`, `isOn` (0 ou 1), `rollout` (0 a 100). Renomear campo ou tipo **QUEBRA** a versão publicada (ela deixa de ler a política e volta aos padrões); só se acrescenta.
  - Nomes de flag lidos pelo app: `guides`, `translation`, `proGate`, `voices`; renomear uma é **QUEBRA**.
  - Chaves de `UserDefaults`: `tably.flags.installID`, `tably.flags.remote`, `tably.flags.overrides` (só Debug), `tably.update.dismissedRecommendation`, `tably.developer.update` (só Debug).
  - Arquivo `app-release.json` no App Group `group.com.byescaleira`, pasta `tably`, lido também por futuros widgets e intents.
  - Rotas do admin: `/admin`, `/admin/setup`, `/admin/login`, `/admin/overview`, `/admin/flags`, `/admin/versions`, `/admin/bridge`, `/admin/audit`, `/admin/logout` e `/admin/health`; o Caddy só encaminha `/admin*`.
  - Chaves de texto da tela de bloqueio já traduzidas nos 10 idiomas não mudam.
- **Fora do escopo:** corrigir as divergências acima; acrescentar `translation`, `proGate` e `voices` ao catálogo do admin; leitura periódica de flags; "Export Data"; botão de fallback sem `TablyAppStoreID`; App Intents; mudar o contrato do CloudKit; novo tipo de registro; publicar o painel ou fazer Deploy do esquema.
