# Tably no byescaleira-kit, com a Bricolage e o mínimo 26

## Requirements

O design system do Tably era uma cópia do template do `apple-sdd`, divergindo das outras cópias. O Tably passa a usar o pacote `byescaleira` (byescaleira-kit) para tokens, paleta, fonte, componentes, guias, estado vazio, animação e idioma, e fica só com o que é dele. A ênfase passa a ser a Bricolage Grotesque e o corpo a SF Pro, sem `.rounded`. O mínimo de sistema cai para 26, com o que é do 27 atrás de `#available`, e a versão passa a `1.0.0`. É a fase B da [análise TBL-001](../analysis/TBL-001-202610291841-[Analysis]-workspace-and-kit-adoption.md); o Desenvolvedor, os `Picker` segmentados e o resto do playbook ficam para a fase C, e a mídia da loja para a fase D.

Definição de pronto:

- **Given** o `TablyKit/Package.swift` **When** o pacote resolve **Then** ele depende de `https://github.com/byescaleira/byescaleira-kit.git` por revisão da `development` do kit (até a `0.6.0`), não depende mais do `lottie-spm` direto, e as plataformas são `.iOS("26.0")`, `.macOS("26.0")`, `.tvOS("26.0")` e `.visionOS("26.0")`.
- **Given** as 57 cópias do template no `TablyDesignSystem`, no `FeatureCore` e no `TablyDomain` (lista em Structure) **When** a fase termina **Then** nenhuma existe no Tably, e as features compilam sem mudar os `import`, pela reexportação.
- **Given** a cor de destaque salva `2477B8` **When** o app abre **Then** `RetroColor(hex: "2477B8") == .sky` e a cor é `#2477B8` no claro e `#5AB0EA` no escuro (`RetroColorTests` no kit; `TokenTests.skyPassesTextContrastWithWhiteInLight`).
- **Given** qualquer arquivo em `TablyKit/Sources` **When** a auditoria roda **Then** não há `.fontDesign(.rounded)` nem `design: .rounded`, e as únicas exceções são as do ADR 0014.
- **Given** um post com `# Title` e texto comum **When** o editor colore o markdown **Then** o título usa `.emphasis(.title, weight: .bold)` e o corpo `.system(.body, weight: .regular)` (`MarkdownEditorStateTests`).
- **Given** as telas com título grande (Home, Library, Search, Settings e as páginas empilhadas) **When** abrem no iPhone **Then** o título é a Bricolage por `emphasisTitle(_:)`; a aba Feed mantém o menu do título ("TabNews" e as Fontes).
- **Given** o app no iOS 26 **When** a aba Busca aparece **Then** o papel da aba é `.search`; no 27 é `.prominent` (`AppSectionTests.searchClosesTheTabsAsTheProminentTab`).
- **Given** o projeto **When** `scripts/build.sh Debug` roda **Then** iOS, macOS, tvOS e visionOS compilam sem aviso de código, com `IPHONEOS_DEPLOYMENT_TARGET`, `MACOSX_DEPLOYMENT_TARGET`, `TVOS_DEPLOYMENT_TARGET` e `XROS_DEPLOYMENT_TARGET` em `26.0` e `MARKETING_VERSION = 1.0.0`.
- **Given** a máquina com o `~/.netrc` de outra conta **When** qualquer script de build ou teste roda **Then** o kit privado é baixado pela conta `byescaleira` do `gh` (`scripts/kit-access.sh`), sem mexer no `.netrc`.
- **Given** a suíte `TablyKitTests` **When** `scripts/test.sh` roda no simulador **Then** todos os testes passam, sem os testes das peças que foram para o kit.

## Entities

```mermaid
classDiagram
  class ByescaleiraKit {
    ByescaleiraDesign
    ByescaleiraAccessibility
    ByescaleiraPlatform
    ByescaleiraUI
    ByescaleiraAnimation
    ByescaleiraFoundation
  }
  class TablyDesignSystem {
    tablySky
    sectionAction
    tamanhos do Tably
    temas de leitura
    Confetti
  }
  class FeatureCore {
    TablyAnimationView
    TablyAppearance.install()
  }
  class TablyDomain {
    entidades do TabNews
  }
  TablyDesignSystem --> ByescaleiraKit : reexporta Design, Accessibility, Platform
  FeatureCore --> ByescaleiraKit : reexporta UI, usa Animation
  TablyDomain --> ByescaleiraKit : reexporta Foundation
```

- **`TablyDesignSystem`:** fica só com `TablyTokens.swift`, `Color+Reading.swift`, `Font+Title.swift`, `Confetti.swift` e `Exports.swift`.
- **`TablyAnimationView`:** a mesma API pública (`init(_:loops:isStill:)`) sobre o `PaletteAnimationView`.
- **Dados:** nenhum schema, chave de `UserDefaults`, deep link ou rota muda.

## Approach

1. **Estratégia da solução:** o caminho do Fiscal no mesmo dia (`kit-adoption`, ADR 0010 do Fiscal).
   - As cópias saem e a reexportação mantém os `import` das features.
   - Cada diferença de API entre a cópia e o kit vai para o kit quando é genérica (PRs #16, #17 e #19 do kit), e fica no Tably quando é só do Tably (`TablyTokens.swift`).
   - Depois vêm a fonte, o mínimo 26 e a versão.
2. **Decisões:**
   - **Dependência por revisão:** até a tag `0.6.0`, que precisa do ok do usuário. ADR [0011](../../docs/adr/0011-byescaleira-kit.md).
   - **Sky do Tably no kit:** `RetroColor.sky` passou a ser `#2477B8`/`#5AB0EA`. Sem isso, a cor salva de todo usuário viraria "Custom". O hex antigo `#6F9BC4` continua lido como Sky.
   - **Títulos por `emphasisTitle`:** em todas as telas, menos a aba Feed (menu do título) e a prévia de markdown. ADR [0012](../../docs/adr/0012-bricolage-emphasis-font.md).
   - **Markdown:** títulos de `.largeTitle` a `.title3` na Bricolage e o resto na SF Pro (`Font.TextStyle.isTitle`), seguindo a memória "markdown segue o design system". Código continua monoespaçado.
   - **Mínimo 26:** seis APIs do 27 ganham alternativa. ADR [0013](../../docs/adr/0013-os-26-minimum.md).
   - **Exceções da auditoria:** ADR [0014](../../docs/adr/0014-audit-exceptions-after-the-kit.md) substitui o 0010.
   - **`scripts/verify.sh`:** a escada `--quick` e `--full` que a regra 7 da constituição cita, achado da revisão TBL-001.
   - **Padrões de `defaults.md`:** sistema mínimo 26, versão `1.0.0` e ênfase em Bricolage.
3. **Tratamento de erros:**
   - **Sem acesso ao kit:** `scripts/kit-access.sh` não faz nada se a conta `byescaleira` não estiver no `gh`, e o `xcodebuild` falha ao resolver, com a mensagem do Git.
   - **Fonte que não registrou:** o `Font.custom` cai na fonte do sistema, sem erro.
4. **Riscos:**
   - **Mudança visual em todas as telas:** fonte, tons do laranja, mostarda e oliva mais escuros no claro, e o novo título grande. Mitigação: capturas no simulador e revisão de design e de acessibilidade.
   - **Caminhos do 26 sem runtime:** só foram compilados.
   - **Mini player vazio no iOS 26.0:** limitação da API sem `isEnabled`.
   - **Tap do microfone no 26:** o `installTap` recebe um bloco não `Sendable`, que herdaria o `MainActor` e travaria na thread de áudio. Mitigação: `VoiceAudio.tap(_:)` `nonisolated`, testado em `VoiceAudioTests.theTapRunsOffTheMainActor`.

## Structure

- **`TablyKit/Package.swift`:** o kit no lugar do `lottie-spm`, mínimo 26 e as dependências do kit no `TablyDomain`, no `TablyDesignSystem` e no `FeatureCore`.
- **`TablyDesignSystem`:** sai tudo de `Tokens/`, `Layout/`, `Modifiers/`, `Components/` e `Styles/`, menos `Confetti` e `Color+Reading`. Entram `Exports.swift`, `Tokens/TablyTokens.swift` e `Styles/Font+Title.swift`.
- **`FeatureCore`:** saem `Colors/` (menos `ProStyle.swift`, que é do Tably), `Components/` (meses, `ProgressButton`), `EmptyState/EmptyStateView`, `Editor/EditorActions`, `Guide/` (as cinco peças genéricas), `Modifiers/ErrorAlert`, `Navigation/CloseAction` e `Composition/ModelHost`. Entram `Exports.swift` e `Composition/TablyAppearance.swift`. Mudam `TablyAnimation.swift`, `Listen/SpeechAudioOutput.swift`, `Listen/NowPlaying.swift` e `Navigation/AppSection.swift`.
- **`TablyDomain`:** saem `Localization/`, `Values/YearMonth.swift` e `Values/TablyCalendar.swift`; entra `Exports.swift`.
- **Features e `AppShell`:**
  - `.fontDesign(.rounded)` sai e `emphasisTitle` entra nas telas.
  - Mudam também `FeatureStore/PaywallScreen.swift` (código de oferta), `FeatureListen/Creation/VoiceAudio.swift`, `AppShell/ListenAccessory.swift` e `FeatureSearch/TrendingScreen.swift`.
- **Testes:**
  - Saem `YearMonthTests` e `MonthCalendarTests`.
  - `TablyDesignSystemTests/TokenTests` passa a testar só os tokens do Tably.
  - Mudam `MarkdownEditorStateTests` e `AppSectionTests`.
- **App:** `Tably/Tably/TablyApp.swift` chama `TablyAppearance.install()`, e `Tably.xcodeproj` passa a 26.0 e `1.0.0`.
- **Scripts:** `kit-access.sh` e `verify.sh` novos; `build`, `test`, `store-test`, `ui-test` e `device` carregam o acesso ao kit; `strings.sh` ignora o `byescaleira.build`.
- **Configuração e docs:**
  - `.byescaleira-sdd.json` com as exceções do ADR 0014.
  - Em `docs/`: `design-system.md`, `architecture.md` e os ADRs 0011 a 0014.
  - Na raiz: `AGENTS.md` e `CHANGELOG.md`.

## Operations

1. **Kit:**
   - PRs no byescaleira-kit para as lacunas genéricas: #16 (Sky), #17 (`FlowLayout(alignment:)`) e #19 (textos do model nos guias, estado vazio e `ProgressButton`, `GuideSheet(isDismissible:)`, cabeçalho do `GuidePage`).
   - O #18 (Desenvolvedor, KIT-011) entra junto, para a fase C.
   - Verificação: `scripts/verify.sh --quick ios tvos` no kit.
2. **Acesso e pacote:**
   - `scripts/kit-access.sh` e a dependência por revisão no `Package.swift`, com o mínimo 26.
   - Verificação: `swift package resolve` e `xcodebuild -resolvePackageDependencies`.
3. **Cópias fora:**
   - Apagar as 57 cópias e criar as reexportações e os tokens do Tably.
   - `TablyAnimationView` sobre o `PaletteAnimationView`.
   - Verificação: `swift build` no Mac.
4. **Mínimo 26:**
   - `#available` nas seis APIs do ADR 0013.
   - O projeto em 26.0 e `1.0.0`.
   - Verificação: `scripts/build.sh Debug` nas quatro plataformas.
5. **Fonte:**
   - Tirar `.fontDesign(.rounded)` e `design: .rounded`.
   - `emphasisTitle` nas telas, Bricolage nos títulos do markdown e na nuvem do Em alta, e `TablyAppearance.install()`.
   - Verificação: `bin/audit --all` sem `display-font` fora do ADR 0014.
6. **Testes:**
   - Tirar os testes das peças do kit.
   - Ajustar `MarkdownEditorStateTests` e `AppSectionTests`.
   - Verificação: `scripts/test.sh`.
7. **Scripts e catálogo:**
   - `verify.sh`: `--quick` compila uma plataforma e roda `test.sh --affected`; `--full` roda lint, as quatro plataformas, a suíte inteira, os testes da ponte, o `site-i18n.py check`, os testes do admin quando houver `node_modules` e o `scripts/audit.sh`, como o `verify.sh` do template.
   - O `strings.sh` passa a ignorar o kit. A chave "System" fica `manual` no catálogo, porque o `AppLanguage` do kit a lê do catálogo do app.
   - Verificação: catálogo sem chave nova sem tradução.
8. **Documentos:**
   - ADRs 0011 a 0014, `design-system.md`, `architecture.md`, `AGENTS.md`, `CHANGELOG.md`, `spdd/README.md` e o roadmap.
9. **Fechamento:**
   - `scripts/verify.sh --full`.
   - Capturas no simulador em claro, escuro e AX.
   - `spdd-code-review` com design, acessibilidade e código, e o PR mergeado.

## Norms

- **Regra 3:** features não se importam; a reexportação mantém o grafo de dependências.
- **Regra 4:** zero comentários, zero avisos de código, tokens em vez de números soltos, e Swift Testing para o que é lógica do Tably.
- **Regra 5:** ênfase em Bricolage e corpo em SF Pro, nunca `.fontDesign(.rounded)`; barras pelo `ProgressBar`; Reduzir movimento respeitado, que o `PaletteAnimationView` também lê do modo econômico.
- **Regra 6:** nenhuma chave de texto nova sem os 10 idiomas; os textos das peças do kit vêm do catálogo do kit.
- **Regra 9:** a tag e a versão do kit só com o ok do usuário.
- **Regra 13:** mínimo 26, com tudo do 27 atrás de `#available`.
- **ADR 0011:** peça genérica vai para o kit, nunca numa cópia no Tably.

## Safeguards

- **Funcional:** nenhuma tela perde função, nenhum texto visível muda de conteúdo, e a cor salva de destaque continua valendo.
- **Desempenho:** a fonte é registrada uma vez por processo, e a animação é carregada uma vez por nome, no cache do kit.
- **Segurança e privacidade:**
  - O `kit-access.sh` nunca grava o token: ele só existe no ambiente do comando.
  - Nada sai do aparelho de novo.
  - O rótulo "Data Not Collected" continua valendo.
- **Integração e compatibilidade:** sem mudança de schema do SwiftData nem do CloudKit, e as chaves `tably.*` de `UserDefaults`, os deep links, os IDs da loja e as chaves de texto já traduzidas continuam. O Xcode Cloud precisa de acesso ao kit; sem ele, o archive falha.
- **Fora do escopo:**
  - Desenvolvedor, `Picker` segmentado, Ajustes na ordem do playbook, `LiteMode` na raiz e receitas de tela do kit (fase C).
  - Mídia da loja (fase D).
  - Os controles e a barra do player.
  - Tag do kit.
  - Mudanças no Cashly e no Fiscal.
