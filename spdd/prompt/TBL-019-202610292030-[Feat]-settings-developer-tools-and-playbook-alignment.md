# Developer completo e alinhamento ao playbook

## Requirements

A seção Developer do Tably tinha só flags com interruptor de duas vias, a loja simulada, as boas-vindas e a prévia de markdown. Ela passa a ter o que o Rafael pediu para todo o workspace: flags com três estados e "Restore Defaults", registro de eventos e diagnóstico, todos com as peças genéricas do byescaleira-kit (KIT-011, PR #18). Também ganha "Delete Preferences", da receita de `settings-structure.md`. Junto saem as divergências do playbook que a auditoria barra ou que não pedem decisão:
- os três `Picker` segmentados da Apple TV viram pílulas;
- o modo econômico passa a ser lido na raiz;
- o catálogo de flags do admin passa a ter as quatro flags do app;
- o tour deixa de prometer a busca que não existe;
- o paywall passa a ler o limite de Fontes.

É a fase C da [análise TBL-001](../analysis/TBL-001-202610291841-[Analysis]-workspace-and-kit-adoption.md).

Definição de pronto:

- **Given** um build Debug **When** a pessoa abre Settings › "Developer" **Then** a página mostra, nesta ordem: as flags (`guides`, `translation`, `proGate`, `voices`) com padrão, ligado ou desligado e "Restore Defaults"; "Store"; as boas-vindas e as dicas; "Markdown Preview"; o registro de eventos; o diagnóstico; "Delete Preferences".
- **Given** a flag `voices` com escolha "On" no Developer **When** o app consulta `FeatureFlags.isOn(.voices)` **Then** o valor é `true` e a chave `tably.flags.overrides` guarda `["voices": true]` (`FeatureFlagsTests.overridesLiveInTheSharedTablyKey`, `DeveloperModelTests.choosingOnTurnsTheFlagOnForTheApp`).
- **Given** a flag remota carregada **When** o `refresh()` termina **Then** o registro ganha "Remote flags loaded 1" na categoria `flags`; numa falha, "Remote flags failed Test 7" (domínio e código) como erro, com os valores salvos mantidos; um cancelamento não registra nada (`FeatureFlagsTests.logsTheRemoteFlagsItLoaded`, `logsAFailureAndKeepsTheSavedValues`, `aCancelledRefreshLogsNothing`).
- **Given** as chaves `tably.feed.order` e `tably.flags.installID` gravadas **When** a pessoa confirma "Delete Preferences" no guia **Then** a primeira some, a segunda fica, e o rodapé diz "1 preference deleted. Quit and open Tably again to start fresh." (`DeveloperModelTests.deletesTheTablyPreferences`).
- **Given** a Apple TV no Feed, no Perfil ou na Biblioteca **When** a tela abre **Then** a ordem ou o escopo aparecem como pílulas `ChoicePills`, e a auditoria `bin/audit --all` passa sem `segmented-picker`.
- **Given** o app aberto **When** Reduzir movimento ou o modo econômico do sistema estão ligados **Then** o ambiente `\.liteMode` chega a todas as telas pela raiz (`.readsLiteMode()` no `AppearanceModifier`).
- **Given** o painel admin **When** alguém salva uma flag **Then** ele aceita `guides`, `translation`, `proGate` e `voices` (`admin/test/app.test.mjs`, "the flag catalog mirrors every FeatureFlag of the app").
- **Given** o tour da primeira abertura **When** a pessoa vê o passo "Search" **Then** o texto é "The topics trending on TabNews and in your sources."
- **Given** o paywall **When** mostra a linha das Fontes **Then** o grátis diz "Up to 3", lido de `SourceLibrary.freeLimit`.

## Entities

```mermaid
classDiagram
  class DeveloperModel {
    DeveloperFlagsModel flags
    DeveloperLogModel log
    DeveloperDiagnosticsModel diagnostics
    Int deletedPreferences
    Bool isConfirmingDelete
    deletePreferences()
  }
  class FeatureFlags {
    FlagOverrides overrides
    remoteValue(key) Bool?
    definitions [FlagDefinition]
  }
  class FlagOverrides
  class EventLog
  DeveloperModel --> FeatureFlags
  FeatureFlags --> FlagOverrides : tably.flags.overrides
  DeveloperModel --> EventLog : shared
```

- **`FeatureFlags`:** os overrides passam a ser um `FlagOverrides(prefix: "tably")`, na mesma chave `tably.flags.overrides` de antes. Assim os argumentos dos testes de interface (`-tably.flags.overrides`) continuam valendo.
- **`DeveloperModel`:** é novo, interno e só em `#if DEBUG`, no `FeatureSettings`, e guarda as ações da página. Lê as chaves do domínio persistente do app (`persistentDomain(forName:)`), para contar só o que some de verdade, e recebe o `EventLog` injetado, como o `FeatureFlags`. A prévia, as boas-vindas e a loja simulada continuam do Tably.

## Approach

1. **Estratégia da solução:** a página monta as seções genéricas do kit, conforme o "Como um app monta a página Developer" do KIT-011. A regra de produto fica no Tably: os overrides só valem em Debug, e `proGate` nunca desliga na loja.
2. **Decisões:**
   - **Delete Preferences:** apaga as chaves `tably.*` do domínio persistente, menos `tably.flags.installID`, para o grupo de liberação não mudar, e limpa os overrides pelo `FlagOverrides` para a tela atualizar. O rodapé das flags volta a mostrar o grupo de liberação. A confirmação é um `GuideSheet`, como pedem as confirmações do playbook.
   - **Pílulas no kit:** `ChoicePills` (PR #20 do kit), porque a peça é genérica (ADR 0011).
   - **Registro de eventos:** só no carregamento das flags, nesta fase; outros eventos entram quando houver uso. Isso evita texto livre e dado pessoal no registro.
   - **Admin:** o catálogo espelha o `FeatureFlag`. A menção à flag `web` sai do `docs/admin.md`, porque o Tably na Web não existe (backlog P1, TBL-017).
   - **ADR:** não precisa; a decisão de pôr as peças no kit é da análise TBL-001.
3. **Tratamento de erros:** a falha das flags remotas fica no registro como erro (domínio e código), e o app segue com os valores salvos.
4. **Riscos:**
   - **Ajustes fora da ordem do playbook:** Content e Voices, e a falta de Notifications e iCloud, ficam como estão. É decisão do usuário (TBL-014) e vai para o backlog.
   - **Apagar preferências derruba o aceite dos termos (`tably.terms.accepted`):** é esperado num botão de desenvolvimento; o guia diz o que volta ao início.

## Structure

- **`FeatureCore`:**
  - `Flags/FeatureFlags.swift`: `FlagOverrides`, `remoteValue(_:)`, `definitions` e o registro de eventos.
  - `Sources/SourceLibrary.swift`: `freeLimit` vira `nonisolated`.
- **`FeatureSettings`:**
  - novos: `Developer/DeveloperModel.swift` e `Developer/DeveloperPage.swift`;
  - sai: `FlagsSection.swift`;
  - muda: `SettingsScreen.swift`;
  - `View+TablySettings.swift` passa a ler o modo econômico.
- **Telas da Apple TV:**
  - `FeatureFeed/FeedScreen.swift` e `FeatureFeed/PersonScreen.swift`;
  - `FeatureLibrary/LibraryScreen.swift`.
- **Textos:**
  - `FeatureGuides/Tutorial/Tutorial+Start.swift`;
  - `FeatureStore/PaywallComparison.swift`.
- **Admin:** `admin/src/flags.mjs`, `admin/README.md` e `admin/test/app.test.mjs`; `docs/admin.md`.
- **Testes:** `FeatureFlagsTests` e `GuideProgressTests` (overrides isolados por suíte); `DeveloperModelTests`, novo.
- **Catálogo:** `Localizable.xcstrings` com os textos novos nos 10 idiomas e um plural.
- **Pacote:** `TablyKit/Package.swift` na revisão `096be0d` do kit.

## Operations

1. **Kit:**
   - `ChoicePills` no byescaleira-kit (PR #20).
   - Revisão `096be0d` no `Package.swift`.
   - Verificação: `scripts/verify.sh --quick ios tvos macos` no kit.
2. **Flags:** `FeatureFlags` sobre o `FlagOverrides`, com `remoteValue` e `definitions`, e o registro do carregamento. Verificação: `FeatureFlagsTests`.
3. **Developer:**
   - `DeveloperModel` e `DeveloperPage`, com flags, loja, boas-vindas, prévia, registro, diagnóstico e "Delete Preferences" num guia.
   - Sai o `FlagsSection`.
   - Verificação: `DeveloperModelTests`.
4. **Pílulas:** os três `Picker` segmentados viram `ChoicePills`. Verificação: `bin/audit --all`.
5. **Raiz:** `.readsLiteMode()` no `AppearanceModifier`. Verificação: build.
6. **Textos e admin:**
   - O tour, o paywall, o catálogo de flags do admin e o `docs/admin.md`.
   - Os textos novos nos 10 idiomas.
   - Verificação: `scripts/strings.sh` sem chave sem tradução, e `node --test` do admin quando houver `node_modules`.
7. **Fechamento:**
   - `scripts/verify.sh --full`.
   - Capturas do Developer.
   - Revisão de spec, design, acessibilidade e código, e o PR mergeado.

## Norms

- **Regra 3:** ações no `DeveloperModel`, nunca na view.
- **Regra 4:** zero comentários, zero avisos e Swift Testing para o `DeveloperModel` e os overrides.
- **Regra 5:**
  - confirmação por `GuideSheet`;
  - pílulas no lugar de `Picker` segmentado;
  - Reduzir movimento e modo econômico lidos.
- **Regra 6:** os textos novos nos 10 idiomas, com o plural de "preferences deleted".
- **Regra 9:** `Delete Preferences` só existe em Debug.
- **`settings-structure.md`:** Developer só em `#if DEBUG`, com as ações no model.
- **`analytics-and-intelligence.md`:** o registro não recebe dado pessoal (`LogMessage` só aceita literal e valores seguros).

## Safeguards

- **Funcional:**
  - Em Release nada muda: overrides ignorados, Developer ausente e `proGate` sempre ligado na loja.
  - Os testes de interface que passam `-tably.flags.overrides` continuam funcionando.
- **Desempenho:** o registro guarda no máximo 500 entradas (padrão do kit).
- **Segurança e privacidade:**
  - Nenhum dado da pessoa no registro nem no diagnóstico.
  - O diagnóstico só sai do aparelho quando a pessoa copia ou compartilha, em Debug.
- **Integração e compatibilidade:**
  - A chave `tably.flags.overrides` e o formato do dicionário não mudam.
  - O catálogo do admin aceita as quatro flags que o app já lê do CloudKit público.
  - Nenhum schema, deep link ou ID da loja muda.
- **Fora do escopo:**
  - Reordenar os Ajustes conforme o playbook (TBL-014, decisão do usuário).
  - Notificações, iCloud e backup.
  - Ponte do Tably na Web.
  - Widgets e App Intents.
  - Os controles e a barra do player.
  - Mídia da loja (fase D).
