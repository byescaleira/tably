# Ajustes: aparência, idioma, Sobre e Desenvolvedor (como está hoje)

## Requirements

A pessoa precisa de um lugar único para ajustar como o Tably parece e fala, saber o que o app é e de onde vem, e chegar às áreas que ficam fora das abas (conta, conteúdo escondido, Tably Pro, guias, vozes). Os Ajustes são a quarta aba (`AppSection.settings`, símbolo `gearshape`) e, no Mac, a cena `Settings` do sistema. As preferências moram num `SettingsModel` por processo, gravadas no `UserDefaults` com o prefixo `tably.settings.`. Quem desenvolve ganha, só em builds Debug, a linha "Developer" com simulação da loja, flags remotas e atalhos de depuração.

Este canvas registra o código como ele é. Cobre o target `FeatureSettings` inteiro: a tela principal e suas linhas, Aparência (tema, cor de destaque, cores Pro, tema de leitura, ícone do app), Idioma, Sobre (inclui "What's New"), a seção Developer, e a composição que monta tudo (`tablySettings`, a aba no `AppShell` e a janela do Mac). Ficam em outros canvases o que os Ajustes apenas hospedam: a conta (`AccountTopSections`, `AccountBottomSections`, TBL-005), a página "Tably Pro" e o portão (TBL-013), os ocultos, bloqueados e filtros (TBL-009), o hub de guias (TBL-010), as vozes (TBL-008) e a atualização obrigatória (TBL-015).

Definição de pronto:

- **Given** um aparelho sem nenhuma preferência gravada **When** o `SettingsModel` abre **Then** `appearance` é `.system`, `language` é `.system` e o nome da cor de destaque é o de `RetroColor.default` ("Sky"), o azul céu da marca (`SettingsModelTests.startsWithTheSystemLookAndTheDefaultTint`).
- **Given** a pessoa escolhe `Appearance.dark`, a cor `RetroColor.teal` e `AppLanguage.portuguese` **When** o model muda **Then** `LanguageSetting.language` vira `.portuguese` na hora e um novo `SettingsModel` sobre os mesmos defaults lê `.dark`, o hex do teal e `.portuguese` (`SettingsModelTests.persistsTheChoices`). O código grava `tably.settings.appearance` ("dark"), `tably.settings.tint`, `tably.settings.language` ("pt-BR") e `AppleLanguages` com `["pt-BR"]`; escolher "System" apaga `AppleLanguages`. A escrita de `AppleLanguages` não tem teste direto.
- **Given** a página de Idioma **When** abre **Then** um `Picker` embutido lista "System" e os 10 idiomas pelo nome nativo ("English", "Português (Brasil)", "Español (España)", "Deutsch (Deutschland)", "Français (France)", "Italiano", "日本語", "한국어", "简体中文", "Русский"), e o rodapé diz "Tably changes language right away. System texts, such as the keyboard and date pickers, follow the next time the app opens." (`AppLanguageTests.offersTheTenLanguages` e `keepsTheChosenCode` cobrem os 10 e os códigos; o rodapé não tem teste).
- **Given** o tema "Automatic" **When** a página Appearance abre **Then** a seção Theme mostra três prévias lado a lado, "Automatic", "Light" e "Dark", e o rodapé "Tably follows the light and dark setting of your device."; com "Light" ou "Dark" o rodapé é "Tably keeps this look whatever your device uses." Tocar aplica o tema nas janelas (`overrideUserInterfaceStyle` nos aparelhos com UIKit, `NSApp.appearance` no Mac). Nada disso tem teste de unidade; `LaunchTests.testLaunchShowsTheTabsAndSettingsHoldTheAccount` só confere que a linha "Appearance" existe nos Ajustes.
- **Given** a cor de destaque escolhida entre as 26 de `RetroColor` **When** a pessoa toca **Then** `tint` guarda o hex, o cabeçalho "Accent Color" mostra o nome ("Teal") e o rodapé diz "The accent color appears on buttons, tabs, selections and charts." (`SettingsModelTests.persistsTheChoices` cobre o hex).
- **Given** o estado `isProActive` falso e as escolhas `ProColor.midnight` e `ReadingTheme.sepia` **When** `effectiveTint` e `effectiveReadingTheme` são lidos **Then** valem `RetroColor.default.hex` e `.standard`, mas `readingTheme` continua `.sepia`; ao voltar a `isProActive` verdadeiro, o `.sepia` volta a valer (`ProStyleTests.proColorsAndReadingThemesFallBackWithoutPro`). Cores gratuitas e o tema `.standard` nunca mudam (`freeColorsAndTheStandardThemeNeverChange`).
- **Given** o catálogo de ícones **When** a pessoa vê a seção "App Icon" **Then** só `AppIcon.standard` ("Classic") é gratuito, e `AppIcon(assetName: "TablyIconForest")` é `.forest`, `AppIcon(assetName: nil)` é `.standard`; só `ReadingTheme.standard` é gratuito (`ProStyleTests.onlyTheClassicIconIsFree`). A seção só aparece onde `UIApplication.supportsAlternateIcons` é verdadeiro (iOS e visionOS); no Mac e na Apple TV não existe.
- **Given** o dicionário do `Info.plist` com `CFBundleShortVersionString` "1.2", `CFBundleVersion` "7", `TablyPrivacyURL` preenchido e `TablyHelpURL` vazio **When** `AppInfo` lê **Then** `version` é "1.2 (7)" e os links do Sobre são só `[.privacy]` (`SettingsModelTests.readsVersionAndLinksFromTheInfoDictionary`). Sem a versão curta, o número é "—". A ordem dos links, quando existem, é "Website", "Help Center", "Contact Us", "Privacy Policy", "Terms of Use"; só a privacidade tem teste.
- **Given** a página "About Tably" **When** abre **Then** mostra o ícone atual, "Tably", "Version 1.2 (7)" e "An independent app. It isn't made by or affiliated with TabNews."; a seção "What Tably Stands For" com "Read without an account", "Your library stays yours", "Voices made on device" (só com a flag `voices` ligada) e "No tracking"; o convite "Know someone who'd like Tably?" com "Share Tably with a friend" (não existe na Apple TV); "Rate Tably", "What's New" e os links do `Info.plist`; e "Credits" (TabNews, Pocket TTS by Kyutai, FluidAudio, Lottie by Airbnb). Sem `TablyAppStoreID` o compartilhamento envia só o texto "I'm using Tably. Take a look." Nada disso tem teste de unidade.
- **Given** as versões "1.0", "1.2" e "1.10" e a versão instalada "1.2.5" **When** `Release.featured(for:)` escolhe **Then** destaca "1.2"; com "1.10" destaca "1.10"; com "0.9" cai na mais antiga, "1.0"; e `Release.earlier(than: "1.10")` devolve `["1.2", "1.0"]`, enquanto `earlier(than: "1.0")` é vazio (`ReleaseTests.featuresTheNewestReleaseNotAfterTheInstalledVersion`, `listsEarlierReleasesNewestFirst`). Hoje existe uma única release, "1.0" ("The first version of Tably."), com 7 notas ("Read TabNews", "Join In", "Home and Library", "Translate", "Hide and Block", "Guides", "Ten Languages"), todas com símbolo e `id` único (`ReleaseTests.everyReleaseHasNotesWithSymbols`).
- **Given** a pessoa pede "Reset Taste Profile" **When** `confirmTasteReset()` roda **Then** `isConfirmingTasteReset` fica verdadeiro, o guia mostra "Reset Your Taste Profile?" ("For You starts over from what you do from now on. Your Library stays.") com "Reset" e "Cancel", e `resetTaste(at:)` grava a data em `TasteProfile.resetKey` e fecha o guia (`SettingsModelTests.resettingTheTasteProfileRemembersWhen`).
- **Given** uma publicação oculta e uma pessoa bloqueada **When** `SafetyListModel` carrega **Then** a lista oculta mostra o título do post, "Blocked People" mostra "@ana" com o símbolo "a.circle.fill", e `showAgain` e `unblock` esvaziam a lista e devolvem a visibilidade (`SafetyListModelTests.hiddenPostsListAndShowAgain`, `blockedPeopleListAndUnblock`).
- **Given** a flag `voices` desligada **When** os Ajustes abrem **Then** a linha "Voices" não existe; ligada, ela aparece e abre a tela de vozes (`VoicesTests.testSettingsOpenVoicesOnlyWithTheFlag`).
- **Given** uma build Debug com `FeatureFlags` no ambiente **When** os Ajustes abrem **Then** a linha "Developer" (símbolo `hammer`) abre uma página com a simulação da loja, um interruptor por flag ("Guides", "Translation", "Tably Pro Gate", "Voices"), "Restore Defaults" e o rodapé "This device's rollout group: n. Only shown in development builds."; numa build Release a linha não existe e `FeatureFlags.override` não faz nada. A seção Developer não tem teste de unidade; `FeatureFlagsTests.overrideWinsAndCanBeCleared` cobre o mecanismo por baixo.
- **Given** o ícone do app não pode ser trocado (a chamada do sistema falha) **When** `setIcon(_:)` roda **Then** `appIcon` não muda; trocar para o ícone que já está ativo não chama o sistema. Sem teste: `AppIconSwitcher` depende de `UIApplication`.

## Entities

```mermaid
classDiagram
  class SettingsModel {
    Appearance appearance
    String tint
    AppLanguage language
    AppIcon appIcon
    ReadingTheme readingTheme
    Bool isProActive
    Bool isConfirmingTasteReset
    AppInfo info
    effectiveTint String
    effectiveReadingTheme ReadingTheme
    locale Locale
    setIcon(AppIcon)
    dropProStyle()
    confirmTasteReset()
    resetTaste(Date)
  }
  class Appearance {
    system
    light
    dark
  }
  class AppLanguage {
    system
    en pt-BR es de fr it ja ko zh-Hans ru
    nativeName String
  }
  class LanguageSetting {
    AppLanguage language
    Locale locale
    Bundle bundle
  }
  class AppIcon {
    standard midnight forest wine gold
    isPro Bool
    assetName String?
  }
  class ReadingTheme {
    standard sepia paper night
    isPro Bool
  }
  class AppInfo {
    String version
    String number
    URL? appStoreURL
    URL? reviewURL
    links AboutLink[]
  }
  class AboutLink {
    Kind kind
    URL url
  }
  class AboutModel {
    URL? tabNewsURL
    URL? pocketURL
    URL? fluidAudioURL
    URL? lottieURL
    shareMessage String
  }
  class Release {
    String version
    String headline
    ReleaseNote[] notes
  }
  class ReleaseNote {
    String symbol
    RetroColor color
    String title
    String detail
  }
  class ThemeSample {
    String title
    String caption
    String headline
    Row[] rows
  }
  class SafetyListModel {
    Kind kind
    HiddenRecord[] hidden
    BlockRecord[] blocked
  }
  class FeatureFlags {
    isOn(FeatureFlag)
    override(FeatureFlag, Bool?)
    Int bucket
  }
  class StoreModel
  SettingsModel --> Appearance
  SettingsModel --> AppLanguage
  SettingsModel --> AppIcon
  SettingsModel --> ReadingTheme
  SettingsModel --> AppInfo
  SettingsModel --> LanguageSetting : grava o idioma
  AppInfo "1" --> "*" AboutLink
  Release "1" --> "*" ReleaseNote
  SettingsModel ..> Release : featuredRelease, earlierReleases
  SettingsModel ..> ThemeSample : themeSample
  SafetyListModel ..> SettingsModel : mora no mesmo target
  FeatureFlags ..> SettingsModel : Developer lê e grava
  StoreModel ..> SettingsModel : Developer simula o plano
```

- **`SettingsModel`:** `@MainActor @Observable`, um por processo, criado no `init` do `TablyApp` e injetado na janela principal e na cena `Settings` do Mac por `.tablySettings(settings)`. Cada preferência (`appearance`, `tint`, `language`, `readingTheme`) tem `didSet` que grava no `UserDefaults`. `appIcon` é `private(set)` e muda por `setIcon(_:)`. `isProActive` nasce verdadeiro e quem o ajusta é o `ProPresentation` do `AppShell`, depois que a loja foi lida.
- **`Appearance`:** `system`, `light`, `dark`, com `title` ("Automatic", "Light", "Dark"). `Appearance+Window` aplica o tema e a cor de destaque nas janelas.
- **`AppLanguage` e `LanguageSetting`:** vivem no `TablyDomain/Localization`; o `SettingsModel` só escolhe o idioma, grava `AppleLanguages` e atualiza o `LanguageSetting.shared`, de onde `String(appLocalized:)` e `Locale.app` leem.
- **`AppIcon` e `ReadingTheme`:** vêm do `FeatureCore` (`Icons`, `Colors/ProStyle`). `AppIcon` tem 5 casos e `ReadingTheme` 4; `isPro` é "tudo menos o primeiro".
- **`AppInfo` e `AboutLink`:** `AppInfo` lê uma vez o `Info.plist` (`AppInfo.main`) e produz versão, URLs e a lista de links. `AboutLink` tem título, símbolo SF e URL por tipo (`website`, `help`, `contact`, `privacy`, `terms`).
- **`AboutModel`:** só endereços fixos de crédito e a mensagem de compartilhamento.
- **`Release` e `ReleaseNote`:** o histórico de novidades, ordenado por comparação numérica de versão.
- **`ThemeSample`:** os dados da prévia de tema (um painel "Home" de exemplo com "128" tabcoins e duas linhas de post).

## Approach

1. **Estratégia da solução:** um único `SettingsModel` guarda só preferências do aparelho e as expõe por propriedades observáveis; as telas são subviews curtas por seção que leem o model pelo `@Environment`. A tela principal (`SettingsScreen<Top, Bottom>`) recebe dois pontos de encaixe, `top` e `bottom`, para o `AppShell` pôr as seções da conta sem o `FeatureSettings` importar o `FeatureAccount`. Cada linha é um `SettingsRow` (ícone em quadrado tingido, título, valor atual) que abre uma `SettingsPage`; páginas internas usam `IconRow`, `Picker` embutido e rodapés que explicam. O estilo Pro é guardado sempre, mas só vale quando `isProActive` (os `effective*` fazem a ponte), para a pessoa não perder a escolha ao perder o plano.
2. **Decisões** (datas em `docs/decisions.md`):
   - **Ajustes é a quarta aba e o Mac usa a cena `Settings`** (24/10/2026, abas novas). A janela do Mac mostra `SettingsScreen()` sem os encaixes da conta e é trocada pela tela de atualização obrigatória quando a política bloqueia.
   - **Sem compartilhar na Apple TV** (20/10/2026, Apple TV como quinta plataforma; ADR 0004): o sistema não tem `ShareLink` lá, então a seção "Share" some no tvOS e "Rate Tably" só aparece com o link da loja. O ícone alternativo só existe onde o sistema aceita (`supportsAlternateIcons`), o que deixa de fora o Mac e a Apple TV.
   - **O estilo Pro** (cores, ícones, temas de leitura) é do Tably Pro (24/10/2026, fase 11; ADR 0005); gratuitos: cores `RetroColor`, ícone "Classic", tema "Standard".
   - **A prévia de tema mostra posts, não itens do template** (21/10/2026, saída do template) e a linha "Seu iCloud" saiu do Sobre.
   - **Identidade azul céu** (24/10/2026; ADR 0009): `RetroColor.default` é `.sky`.
   - **Inglês é a língua primária e há 10 idiomas** (22/10/2026), com troca de idioma dentro do app (`AppleLanguages` mais `LanguageSetting`).
   - **Fonte arredondada até a adequação ao workspace** (29/10/2026; ADR 0010): os Ajustes usam `.fontDesign(.rounded)`.
3. **Tratamento de erros:** nada nos Ajustes mostra erro ao usuário. `AppIconSwitcher.set` devolve falso se o sistema recusa, e o model simplesmente não muda o ícone. `AppInfo` troca valor vazio por `nil`, e uma linha cujo valor é `nil` não aparece. Idioma ou aparência gravados com valor desconhecido caem em `.system`.
4. **Riscos:**
   - O idioma troca na hora para os textos do app, mas os do sistema só na próxima abertura → o rodapé avisa.
   - `MainScreen` refaz a árvore com `.id(locale.identifier)` quando o idioma muda, o que reconstrói as telas → o estado de navegação vive no `TablyNavigation`, fora das views.
   - `isProActive` verdadeiro por padrão mostra o estilo Pro por instantes antes de a loja ser lida → `ProPresentation` só ajusta depois de `store.hasRefreshed`.
5. **Known divergences** (do playbook `byescaleira-sdd`, `settings-structure.md`, da constituição e de `design-principles`; nada foi corrigido):
   - **Fonte arredondada.** `SettingsScreen`, `WhatsNewScreen`, `SafetyListScreen`, `GuidesHubScreen` e `PlanSwitchScreen` usam `.fontDesign(.rounded)` (43 usos no repositório), e nenhum título usa Bricolage Grotesque. A exceção `display-font` está no ADR 0010 até a fase B. Pede ação (fase B).
   - **Ordem e itens diferentes do playbook.**
     - Grupos reais: Pro, `top` (conta), General (Appearance, Language), Content (Hidden Posts, Blocked People, Filters), Help (Guides, About Tably), Voices solta, `bottom` (conta) e Developer. O playbook pede Pro, Plan and Purchases, Shop, General (Appearance, Language, Currency, Notifications, Privacy, Widgets, Journey), Data (iCloud, Data and Backup, integrações), Help e Developer.
     - O ponto de encaixe chama-se `top`/`bottom`, não `extra`.
     - Não existem Currency, Widgets, Journey, Plan and Purchases e Shop (o Tably não tem moeda, widgets ainda, jornada nem loja avulsa). Só registro.
     - Não existem Notifications (alertas de respostas entram na fase 12) nem iCloud / Data and Backup (a Biblioteca sincroniza se `ProRule.isPro` na abertura, sem linha em Ajustes nem interruptor). Pede decisão do usuário.
   - **Seção Developer incompleta e fora de ordem.** Existem: Store (simulação do plano, "Entitlement", "Reset Simulation"), flags com "Restore Defaults" e o grupo de rollout, "Show Welcome", "Show All Tips on Next Launch" e "Markdown Preview". Faltam Data (dados de exemplo), Notifications ("Send Test Notification"), Preferences ("Delete Preferences"), Backup, Delete All Data, App (versão, identificadores, caminhos, conta e iCloud), logs e diagnóstico. A Store vem antes das flags, o playbook começa pelas flags. Pede ação.
   - **Sem `DeveloperModel` e lógica na view.** `FlagsSection` monta o `Binding` e percorre `FeatureFlag.allCases` para restaurar; `WelcomeDebugSection` guarda `showsAllTips` e chama `TablyTips`; `AboutRateRow` decide entre abrir `reviewURL` e `requestReview`; `IconChoice.choose()` e `ProColorChoice` decidem o fluxo Pro; `ProManageButton` ramifica entre navegação e `openURL`. A constituição manda lógica só no model. Pede ação.
   - **LiteMode não é lido na raiz.** Nenhum ponto injeta ou lê `liteMode` (do `ByescaleiraAccessibility`); a animação do herói do Sobre e os efeitos usam só `accessibilityReduceMotion`. Pede ação.
   - **Cópias de peças que existem no byescaleira-kit.** Os Ajustes usam `IconRow`, `SymbolBadge`, `SelectionMark`, `Chip` e `ProgressBar` (`TablyDesignSystem`), `RetroColor`, `RetroColorPicker` e `ColorSection`, `ModelHost`, `GuideSheet`, `GuidePage` e `GuideAction`, `CloseAction`, e `AppLanguage` e `LanguageSetting` (`TablyDomain/Localization`, com a exceção `foreign-localization` do ADR 0010). Saem na fase B.
   - **Aparência mais enxuta que a do playbook.** Cores Pro são 4 sólidas (Gold, Midnight, Forest, Wine), sem pacotes Metallic e Neon com preço e estado "Owned"; os 5 ícones ficam todos numa grade, sem galeria "More Icons", coleção do mês nem oferta "All Icons"; existe a seção extra "Reading Theme". É decisão de produto do Pro (ADR 0005). Só registro.
   - **Sobre sem a Lottie `about` e sem os quatro cartões.** O herói usa o ícone do app com entrada em escala; os valores são `IconRow` numa seção, não cartões com `SymbolBadge`; não há rodapé "Made in Brazil" (a frase "Made by one person in Brazil" está em Credits). Só registro.
   - **Endereços fixos no código.** `AboutModel` (Lottie, TabNews, Pocket TTS, FluidAudio) e `ProManageButton` (`https://apps.apple.com/account/subscriptions`) escrevem URLs no código; o playbook manda links só pelo `Info.plist`. Os links de ajuda, privacidade, termos, site, suporte e loja já vêm do `Info.plist`.
   - **Lacunas sem teste.** Aplicação do tema e da cor nas janelas (`Appearance+Window`), `themeFooter`, `languageFooter`, escrita e remoção de `AppleLanguages`, `setIcon` e `dropProStyle`, a ordem dos links do Sobre (só `privacy` é testado), `AboutModel.shareMessage`, `WhatsNewScreen`, `FiltersModel`, a seção Developer inteira e a ordem das linhas de `SettingsScreen` (só UI test parcial). Pede ação.

## Structure

Targets envolvidos e a regra de dependência: `FeatureSettings` depende de `TablyDomain`, `TablyDesignSystem`, `TablyResource`, `FeatureCore` e `FeatureStore`; ninguém importa o `FeatureSettings` além do `AppShell` e do app. O `AppShell` monta a aba e injeta as seções da conta; o app (`Tably/Tably/TablyApp.swift`) cria o `SettingsModel` e a cena `Settings` do Mac.

Arquivos em `TablyKit/Sources/FeatureSettings/`:

- **Modelo e informação:** `SettingsModel.swift` (preferências, `effective*`, ícone, reinício do perfil de gosto), `SettingsModel+Appearance.swift` (`tintName`, `themeFooter`, `themeSample`, `languageFooter`, `ThemeSample`), `Appearance.swift`, `Appearance+Window.swift`, `AppInfo.swift`, `AboutLink.swift`, `AboutModel.swift`, `AppIconSwitcher.swift`, `Release.swift`, `ReleaseNote.swift`.
- **Tela principal e injeção:** `SettingsScreen.swift` (tela, `SettingsSections`, `DevelopmentRow`, `VoicesSection`, `TasteResetGuide`), `SettingsRow.swift` (`SettingsRow`, `SettingsPage`, `SettingsRouteRow`), `View+TablySettings.swift` (`tablySettings`, `AppearanceModifier`).
- **Aparência:** `AppearanceScreen.swift`, `ThemeSection.swift`, `ThemePreview.swift`, `AccentColorSection.swift`, `ProAppearanceSections.swift` (`ProColorSection`, `ReadingThemeSection`, `AppIconSection`, `ProMark`).
- **Idioma:** `LanguageSection.swift`.
- **Sobre:** `AboutScreen.swift`, `AboutSections.swift` (valores, compartilhar, links, créditos), `WhatsNewScreen.swift`.
- **Developer (só Debug):** `StoreDeveloperSection.swift`, `FlagsSection.swift`, `WelcomeDebugSection.swift`, `MarkdownPreviewRow.swift`.
- **Hospedados aqui, descritos em outros canvases:** `ProSettings.swift` (TBL-013), `SafetyScreens.swift`, `SafetyListModel.swift` e `FiltersScreen.swift` (TBL-009), `GuidesHubScreen.swift` (TBL-010).

Fora do pacote: `TablyKit/Sources/AppShell/SectionScreen.swift` (aba "Settings" com `AccountTopSections` e `AccountBottomSections`), `Tably/Tably/TablyApp.swift` (`SettingsModel()`, `TablySettingsWindow`), `Tably/Tably/Info.plist` (chaves `TablyAppStoreID`, `TablySupportEmail`, `TablyHelpURL`, `TablyPrivacyURL`, `TablyTermsURL`, `TablyWebsiteURL`) e `Tably/Tably/Localizable.xcstrings` (catálogo único, 10 idiomas).

Testes: `TablyKit/Tests/FeatureSettingsTests/` (`SettingsModelTests`, `ProStyleTests`, `ReleaseTests`, `SafetyListModelTests`), `TablyKit/Tests/TablyDomainTests/AppLanguageTests.swift`, `TablyKit/Tests/FeatureCoreTests/FeatureFlagsTests.swift`; interface em `Tably/TablyUITests/` (`LaunchTests`, `ProTests`, `VoicesTests`).

## Operations

Das folhas para cima:

1. **Idioma (`TablyDomain/Localization`):** `AppLanguage` (10 idiomas mais `system`, `nativeName`, `code`, `locale`, `bundle`) e `LanguageSetting` (o idioma resolvido, guardado em `Mutex`). `String(appLocalized:)` e `Locale.app` leem dele. Verificação: `AppLanguageTests`.
2. **Estilo (`FeatureCore`):** `RetroColor` (26 cores, padrão `.sky`), `ProColor` (4), `ReadingTheme` (4), `AppIcon` (5). Verificação: `ProStyleTests.onlyTheClassicIconIsFree`.
3. **Informação do app (`AppInfo`, `AboutLink`):** `AppInfo(info:)` troca texto vazio por `nil`, monta "versão (build)", as URLs da loja (`https://apps.apple.com/app/id<ID>` e `?action=write-review`), `mailto:` do suporte e a lista de links na ordem fixa. Verificação: `SettingsModelTests.readsVersionAndLinksFromTheInfoDictionary`.
4. **Novidades (`Release`, `ReleaseNote`):** `Release.all` (uma release), `ordered` por comparação numérica, `featured(for:)` e `earlier(than:)`. Depende de: 3 (`info.number`). Verificação: `ReleaseTests`.
5. **Model (`SettingsModel`, `SettingsModel+Appearance`):** lê as preferências na abertura, propaga o idioma ao `LanguageSetting` antes de qualquer tela, expõe `effectiveTint`, `effectiveReadingTheme`, `setIcon`, `dropProStyle`, `locale`, `confirmTasteReset` e `resetTaste`, e os textos de rodapé. Depende de: 1 a 4. Verificação: `scripts/test.sh --affected` (`SettingsModelTests`, `ProStyleTests`).
6. **Aplicação do tema (`Appearance+Window`, `View+TablySettings`):** `tablySettings(_:)` injeta o model, `appTint` (resolve `ProColor`, depois `RetroColor`, depois `Color(hex:)`), o `readingTheme` efetivo e o `\.locale`, e chama `apply()` e `applyTint` quando a aparência ou a cor efetiva mudam. Depende de: 5. Verificação: build das plataformas; sem teste de unidade.
7. **Linhas e páginas (`SettingsRow`, `SettingsPage`, `SettingsRouteRow`):** `DisclosureLink` com `IconRow`; no Mac a página é um `Form` agrupado, nos demais uma `AdaptiveList`; o `SettingsRouteRow` abre uma rota por `open(route, in: section)`. Verificação: `LaunchTests`.
8. **Aparência (`AppearanceScreen` e seções):** ordem Theme, Accent Color, Pro Colors, Reading Theme, App Icon e o convite `ProShowcaseSection(.appearance)`. A prévia de tema desenha uma tela de 240 por 400 pt com os componentes do app sob `\.colorScheme` e a escala ao espaço; "Automatic" divide a prévia ao meio. As escolhas Pro passam por `pro.perform { ... }`. Depende de: 5 e 7. Verificação: `ProTests.testSettingsShowTheProPlanAndTheReadingThemes`.
9. **Idioma (`LanguageSection`):** `Picker` embutido ligado a `settings.language`. Depende de: 5 e 7.
10. **Sobre (`AboutScreen`, `AboutSections`, `WhatsNewScreen`):** `AboutScreen` hospeda um `AboutModel` por `ModelHost`; herói com entrada em escala (sem animação com Reduzir movimento), valores, compartilhar (fora da Apple TV), links, créditos; "What's New" mostra a release em destaque e as anteriores. Depende de: 3, 4 e 7.
11. **Conteúdo e Pro hospedados:** `ContentSafetySection` (linhas "Hidden Posts", "Blocked People" e "Filters", só com `LibraryState`), `ProSettingsSection` (só com `StoreModel` e a flag `proGate` ligada) e `GuidesHubScreen` (só com `showGuide` e a flag `guides`). Verificação: `SafetyListModelTests`; detalhes nos canvases de TBL-009, TBL-010 e TBL-013.
12. **Developer (`DevelopmentRow`, `StoreDeveloperSection`, `FlagsSection`, `WelcomeDebugSection`, `MarkdownPreviewRow`):** tudo dentro de `#if DEBUG`; a linha só existe se `FeatureFlags` está no ambiente. Verificação: `FeatureFlagsTests`; o resto, manual.
13. **Composição (`SettingsScreen` e `SectionScreen`/`TablyApp`):** `SettingsSections` empilha as seções na ordem descrita; `SectionScreen` entrega a conta pelos encaixes; `TablyApp` cria `SettingsModel()` e a cena `Settings` do Mac. Depende de: 5 a 12. Verificação: `LaunchTests`, `VoicesTests.testSettingsOpenVoicesOnlyWithTheFlag`, `ProTests`.

## Norms

- **Regra 3 da constituição (arquitetura):** `@MainActor @Observable`, models injetados por `@Environment(Tipo.self)`, `@Bindable var settings = settings` dentro do `body`, uma subview por seção. É a regra que `AboutRateRow`, `IconChoice`, `FlagsSection` e `WelcomeDebugSection` descumprem (ver Known divergences).
- **Regra 4 (código):** zero comentários, zero warnings, tokens do `TablyDesignSystem` (`.spaceM`, `.radiusM`, `.badgeXL`) em vez de números soltos, Swift Testing para lógica nova.
- **Regra 5 (design):** nativo Apple primeiro; toolbar e símbolos de linha sem `.fill`, exceto o selo de coroa das escolhas Pro; Reduzir movimento respeitado no herói do Sobre; confirmação como `GuideSheet` (o reinício do gosto); a Apple TV só consome conteúdo; sem círculos de progresso (a prévia usa `ProgressBar`, nunca `ProgressView(value:)`).
- **Regra 6 (textos):** `Text("Chave")` nas telas, `String(appLocalized:)` nos models e nos rodapés; inglês no código; catálogo único `Tably/Tably/Localizable.xcstrings` com 10 idiomas `translated`; texto que só pode ter um idioma fica em inglês.
- **Chaves de `UserDefaults`:** sempre `tably.settings.<nome>`; a única fora do prefixo é `AppleLanguages`, do sistema.
- **Debug fechado:** nada de Developer, `FeatureFlags.override` ou simulação de loja existe em build Release; `#if DEBUG` em volta do que for de desenvolvimento.
- **Links só do `Info.plist`:** valor vazio some da tela, nunca vira link quebrado.

## Safeguards

- **Funcional:**
  - `AppLanguage.languages.count` é 10 e `system` fica fora; os 10 idiomas são `en`, `pt-BR`, `es`, `de`, `fr`, `it`, `ja`, `ko`, `zh-Hans` e `ru`.
  - `RetroColor` tem 26 cores, `ProColor` 4, `ReadingTheme` 4 e `AppIcon` 5; só `standard` (ícone, tema de leitura) e as cores `RetroColor` são gratuitos.
  - `effectiveTint` e `effectiveReadingTheme` nunca devolvem estilo Pro com `isProActive` falso, e a escolha guardada não é apagada.
  - `Release.featured` nunca devolve versão acima da instalada, a não ser a mais antiga quando todas são maiores.
  - A seção "App Icon" nunca aparece onde `supportsAlternateIcons` é falso; "Share" e `ShareLink` nunca aparecem na Apple TV; "Voices" nunca aparece sem a flag `voices` ou na Apple TV.
- **Desempenho:** a abertura de `SettingsModel` só lê `UserDefaults` e uma vez o `Info.plist` (`AppInfo.main`); a prévia de tema é desenhada três vezes a 240 por 400 pt, sem imagens nem rede; trocar o idioma refaz a árvore principal uma vez (`.id(locale.identifier)`). Nenhum limite medido por teste.
- **Segurança e privacidade:**
  - Nada nos Ajustes sai do aparelho por conta própria: os endereços de Website, Help Center, Privacy Policy, Terms of Use, TabNews, Pocket TTS, FluidAudio e Lottie só abrem quando a pessoa toca; o compartilhamento envia a URL da loja ou "I'm using Tably. Take a look.".
  - Nenhuma preferência guarda segredo; as chaves gravadas são `tably.settings.appearance`, `tably.settings.language`, `tably.settings.tint`, `tably.settings.readingTheme`, `AppleLanguages` e a data do reinício do gosto em `TasteProfile.resetKey`.
  - As afirmações do Sobre ("No tracking", "Voices made on device", "Your library stays yours") têm de continuar verdadeiras para o rótulo da App Store e o `PrivacyInfo.xcprivacy`.
  - O endereço de suporte e os links vêm do `Info.plist` e não aparecem em log.
  - O Developer não existe em Release, e `FeatureFlags.override` é no-op fora de Debug (decisão de 24/10/2026, revisão da fase 11).
- **Integração e compatibilidade:**
  - Chaves de `UserDefaults` acima não mudam de nome nem de tipo (a versão publicada as lê).
  - `AppleLanguages` continua a chave do sistema; `system` a remove.
  - Rotas: `tably://settings` abre a aba, `tably://account`, `tably://account/sign-in`, `tably://account/sign-up` e `tably://account/recovery` abrem a aba (e as folhas), e `tably://developer/...` só existe em Debug.
  - Identificadores de acessibilidade usados pelos testes de interface: `pro.settings`, `pro.payment`, `pro.renewal`, `pro.switch`, `pro.switch.confirm`, `pro.subscribe`.
  - Chaves de texto já traduzidas nos 10 idiomas (por exemplo "Appearance", "Language", "About Tably", "Developer", "Restore Defaults", "Show Welcome") não mudam de chave.
  - Chaves do `Info.plist`: `TablyAppStoreID`, `TablySupportEmail`, `TablyHelpURL`, `TablyPrivacyURL`, `TablyTermsURL`, `TablyWebsiteURL`.
  - O `AppShell` continua dono da composição da aba; o `FeatureSettings` não importa `FeatureAccount`.
- **Fora do escopo:** corrigir qualquer divergência acima; criar as linhas de moeda, notificações, privacidade, widgets, jornada, iCloud ou Dados e Backup; um `DeveloperModel`, logs ou diagnóstico; trocar a fonte; pacotes de cores e galeria de ícones; mudar o layout da tela do Mac; qualquer rede, analytics ou novo dado persistido.
