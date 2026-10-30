# Todas as seções nos dois lados da dobra do iPhone Duo

## Requirements

No iPhone Duo meio aberto, o Feed e o post passam por cima da dobra: o app não lê a postura, e o post abre em tela cheia porque o Duo (669×951 pt) não chega aos 960 pt das colunas. Com a tela dobrada, toda seção passa a mostrar a raiz num lado da dobra e o que se abre nela no outro. A tela plana (aberta, fechada, iPhone, iPad, Mac, Vision, Apple TV) não muda. Análise: [TBL-021](../analysis/TBL-021-202610300850-[Analysis]-fold-postures-feed-and-post.md). Decisões do usuário em 30/10/2026: deitado com o post em cima e a lista embaixo; em pé com a lista à esquerda e o post à direita; todas as seções.

Definição de pronto:

- **Given** o Duo meio aberto em pé (dobra vertical) **When** a pessoa abre um post no Feed **Then** a lista fica no painel da esquerda, o post no da direita, o fundo das telas cobre o vinco, e nada cruza a dobra (`FoldNavigationTests.foldedSideBySideReadsBesideInEverySection`, captura em `docs/evidence/TBL-021/`).
- **Given** o Duo meio aberto deitado (dobra horizontal) **When** a pessoa abre um post **Then** o post fica no painel de cima e a lista no de baixo (`FoldNavigationTests.foldedStackedPutsReadingFirst`, captura).
- **Given** Início, Biblioteca ou Busca com a tela dobrada **When** a pessoa toca num post, perfil ou tema **Then** ele abre no painel de leitura, e a raiz da seção fica no outro.
- **Given** Ajustes com a tela dobrada **When** a pessoa toca em "Appearance" (ou qualquer linha com seta) **Then** a página abre no painel de leitura, e a lista dos Ajustes continua no outro.
- **Given** um painel de leitura vazio **When** a seção é dobrada sem nada aberto **Then** ele mostra o estado vazio da seção: "Choose a Post" (Início, Feed, Biblioteca), "Choose a Topic" (Busca) ou "Choose a Setting" (Ajustes), nos 10 idiomas (`AppSectionTests.readingPlaceholderPerSection`).
- **Given** um post aberto numa pilha **When** a pessoa dobra a tela **Then** ele passa para o painel de leitura; ao desdobrar, volta para a pilha da seção, sem perder o caminho (`FoldNavigationTests.foldingMovesStacksToReadingAndBack`, `FoldNavigationTests.foldingFromColumnsKeepsTheFeedReading`).
- **Given** o tamanho de acessibilidade (AX1 em diante) **When** a tela está dobrada **Then** cada seção fica numa coluna só, como hoje nas colunas (`FoldNavigationTests.accessibilitySizeNeverFolds`).
- **Given** os Ajustes dobrados com "Appearance" aberta do outro lado **When** a lista aparece **Then** a linha "Appearance" tem o traço `.isSelected` e o fundo de linha na cor do app (kit 0.7.2; usuário em 30/10/2026: "mata esse 3 pontos do backlog").
- **Given** a tela dobrada deitada **When** a página de cima rola **Then** o texto some na borda antes do vinco, sem passar sob ele (kit 0.7.2).
- **Given** o Início carregado **When** a pessoa dobra, desdobra ou gira dobrado **Then** o `HomeModel` é o mesmo e a lista não recarrega: os models das seções ficam no `SectionModels`, acima da forma. Prova: roteiro manual no simulador do Duo, conferido pelo usuário em 30/10/2026 junto com a linha selecionada e o vinco ("pronto, pode soltar o kit 0.7.2").
- **Given** a tela plana **When** a largura passa de 960 pt **Then** só Feed e Biblioteca abrem em colunas, como hoje; abaixo disso, pilha (`NavigationTests` atuais, com o `LayoutContext` plano no lugar da largura).

## Entities

```mermaid
classDiagram
  class LayoutContext {
    <<byescaleira-kit>>
    Posture posture
    Bool isAccessibilitySize
    Bool opensRoutesBeside
  }
  class ReadingLayout {
    <<enum>>
    stack
    columns
    folded(Axis)
  }
  class TablyNavigation {
    ReadingLayout layout
    fit(LayoutContext)
    splitsReading(AppSection) Bool
  }
  class AppSection {
    Bool readsBeside
    String readingPlaceholderTitle
    String readingPlaceholderMessage
    TablyAnimation readingPlaceholderAnimation
  }
  class PaneDestinationAction {
    <<byescaleira-kit>>
    callAsFunction(AnyView)
  }
  TablyNavigation --> ReadingLayout
  TablyNavigation ..> LayoutContext : fit
  TablyNavigation --> AppSection
```

- **`ReadingLayout`** (novo, `FeatureCore`): `.stack`, `.columns` (Feed e Biblioteca lado a lado a partir de 960 pt, como hoje) ou `.folded(Axis)`, que usa o eixo do `LayoutContext.posture` do kit: `.horizontal` são painéis lado a lado (em pé) e `.vertical` são painéis empilhados (deitado).
- **`TablyNavigation`:** troca `readsBeside`, `fit(width:)` e `fit(isAccessibilitySize:)` por `layout` e `fit(_ context: LayoutContext)`. `splitsReading(section)` é `section.readsBeside` em `.columns`, `true` em `.folded` e `false` em `.stack`. A troca de forma reaproveita `moveStacksToReading` e `moveReadingToStacks`, agora só para as seções que mudam.
- **`AppSection`:** ganha o título, o texto e a animação do estado vazio do painel de leitura: `.posts` em Início, Feed e Biblioteca, `.search` na Busca e `.launch` (a marca do app) nos Ajustes.
- **`PaneDestinationAction`** (novo, byescaleira-kit, `ByescaleiraDesign`): uma ação no ambiente (`\.paneDestination`). Quando existe, o `DisclosureLink` vira um botão que entrega o destino a ela, em vez de empilhar no mesmo `NavigationStack`. Sem ela, nada muda.

## Approach

1. **Estratégia:** o `FoldAwareArrangement(.split)` do kit divide a tela na dobra que o sistema informa (`reservedRegions(kind: .division)`). Com a tela dobrada, desde o kit 0.7.1 ele corta no meio da faixa, com margem de área segura de cada lado, e o fundo de cada painel cobre o vinco. O Tably só decide a forma (pilha, colunas ou dobra) e o que vai em cada painel.
2. **Decisões:**
   - **Ordem dos painéis:** em pé, primário à esquerda com a raiz da seção e secundário à direita com a leitura. Deitado, primário em cima com a leitura e secundário embaixo com a raiz. Foram as escolhas do usuário: ler na metade de pé e escolher na metade da mesa.
   - **Todas as seções na dobra, só Feed e Biblioteca nas colunas:** a tela plana larga não muda. Os Ajustes do iPad em duas colunas ficam fora do escopo.
   - **Página dos Ajustes no outro painel:** como as páginas são views (`DisclosureLink`) e não `Route`, o painel de leitura dos Ajustes guarda a página num `@State` da casca. Ela não sobrevive a desdobrar a tela: ao desdobrar, a lista dos Ajustes volta à raiz. Transformar cada página em `Route` seria uma refatoração maior, sem pedido.
   - **Gancho no kit:** `PaneDestinationAction` é genérico (qualquer app com dois painéis e páginas por `DisclosureLink`), então vai para o byescaleira-kit por PR, com a versão 0.7.0 (ADR 0011). A tag precisa do ok do usuário.
   - **Vinco com o fundo das telas (kit 0.7.1):** com o `ArrangementView`, a faixa da dobra mostrava o fundo da janela, de outra cor ("a parte do vinco ficou de uma cor diferente do background das telas", usuário em 30/10/2026). A correção é genérica e foi para o `FoldAwareArrangement` do kit, com o ok do usuário para a 0.7.1.
   - **Tamanho de acessibilidade:** sem dobra, como a regra das colunas de hoje, porque meia tela não cabe texto AX.
   - **Medida:** `.readsLayoutContext()` no fim do `MainScreen`, que mede a janela inteira; um modificador dentro dele passa o `LayoutContext` ao `TablyNavigation` a cada mudança, no lugar do `onGeometryChange` e do `dynamicTypeSize`.
   - **VoiceOver no painel dos Ajustes:** o painel avisa a troca de tela (`AccessibilityNotification.ScreenChanged`) quando a página muda, como a `ReadingColumn` já faz com o post. O kit deixou o aviso com quem fornece a ação, porque só ele sabe quando a página aparece (revisão de acessibilidade do kit, PR #23).
   - **Fechar:** o botão "Close" da leitura vira `ReadingCloseItem`, usado pela coluna e pela página dos Ajustes.
   - **Models acima da forma:** `SectionModels` cria o model de cada seção (`HomeModel`, `FeedModel` e `SourcesModel`, `LibraryModel`, `AccountModel`, `TrendingModel`) por fora da troca entre pilha, colunas e dobra; o `SectionScreen` só desenha. Sai o `FeedHost` (vira `FeedSwitch`) e o `TrendingHost`. A rolagem ainda volta ao topo ao trocar de forma, porque o contêiner muda.
   - **Linha aberta nos Ajustes:** o `SettingsRow` passa o símbolo como `id` do `DisclosureLink`, e a `SectionFold` guarda o `id` da página aberta para o `PaneDestinationAction(selectedID:)` (kit 0.7.2).
3. **Referências:** [Preparing your app for iPhone Duo](https://developer.apple.com/documentation/technologyoverviews/preparing-your-app-for-iphone-duo), a interface do `ArrangementView` e do `reservedRegions(kind: .division)` no SDK do iOS 27.1, e o `docs/platforms.md` do kit ("nada sobre a dobra", "Palco e detalhe"). O par lista e detalhe na dobra segue o Ajustes e o Mail do iPad, mas dividido pela dobra.

## Structure

```text
byescaleira-kit/
  Sources/ByescaleiraDesign/Layout/DisclosureLink.swift     lê \.paneDestination
  Sources/ByescaleiraDesign/Layout/PaneDestination.swift    PaneDestinationAction e a chave do ambiente (novo)
  Tests/ByescaleiraDesignTests/PaneDestinationTests.swift   (novo)
  docs/platforms.md, CHANGELOG.md                           0.7.0
TablyKit/
  Package.swift                                             byescaleira from: "0.7.2"
  Sources/FeatureCore/Navigation/ReadingLayout.swift        (novo)
  Sources/FeatureCore/Navigation/TablyNavigation.swift      layout, fit(_:), splitsReading
  Sources/FeatureCore/Navigation/AppSection.swift           textos do painel vazio
  Package.resolved                                          byescaleira-kit 0.7.2
  Sources/AppShell/MainScreen.swift                         .readsLayoutContext() e fit pelo LayoutContext
  Sources/AppShell/SectionStack.swift                       SectionPath, SectionFold, ReadingCloseItem e placeholder por seção
  Sources/FeatureContent/VoteControl.swift                  contador de votos sem corte em meia tela
  Tests/FeatureCoreTests/NavigationTests.swift              testes de antes, com LayoutContext plano
  Tests/FeatureCoreTests/FoldNavigationTests.swift          dobra, e os auxiliares LayoutContext.flat e .folded (arquivo próprio pelo limite de tamanho do lint)
  Tests/FeatureCoreTests/AppSectionTests.swift              placeholder
Tably/Tably/Localizable.xcstrings                           4 textos novos × 10 idiomas
Tably.xcworkspace/xcshareddata/swiftpm/Package.resolved     byescaleira-kit 0.7.2
docs/constitution.md                                        regra 5 com o dobrável
docs/backlog.md, CHANGELOG.md, spdd/README.md               registro da mudança
docs/evidence/TBL-021/                                      capturas em pé e deitado
```

## Operations

1. **Kit:**
   - `PaneDestinationAction` e o `DisclosureLink` que a usa, com testes e o `docs/platforms.md`.
   - PR no byescaleira-kit (#23); release 0.7.0 com o ok do usuário de 30/10/2026 (#24, tag `v0.7.0`).
   - Fundo dos painéis sob a dobra no `FoldAwareArrangement` (#26); release 0.7.1 com o ok do usuário (#27, tag `v0.7.1`).
   - Linha aberta marcada (`.isSelected`, fundo e chevron cheio) e conteúdo que some antes do vinco (#29); release 0.7.2 com o ok do usuário (#30, tag `v0.7.2`).
   - Verificação: `scripts/verify.sh --quick ios tvos macos` no kit.
2. **Navegação:**
   - `ReadingLayout`, `TablyNavigation.fit(_:)` e `splitsReading`.
   - Os textos do painel vazio no `AppSection`.
   - Verificação: `NavigationTests`, `AppSectionTests`.
3. **Casca:**
   - `.readsLayoutContext()` e `fit` no `MainScreen`.
   - `SectionFold` no `SectionStack`, com `FoldAwareArrangement(.split)`, a ordem por eixo, a pilha da raiz, a `ReadingColumn` e a página dos Ajustes pelo `\.paneDestination`.
   - Contador de votos do post com tamanho fixo (`VoteControl`): em meia tela o botão de comentários espremia "1 tabcoin" para "1 tabc…"; com o contador fixo, o `ViewThatFits` do `ActionRow` que já existia empilha a linha quando os dois não cabem.
   - Página dos Ajustes e rota no mesmo painel se excluem: quando uma rota abre no painel de leitura dos Ajustes ("Voices", deep link, `open(_:in:)`), a página aberta pelo `\.paneDestination` fecha; e abrir uma página fecha a rota (`closeReading`), para o "Close" fechar de verdade (revisão de código e de spec).
   - Verificação: `scripts/verify.sh --quick ios`.
4. **Textos:** 4 chaves nos 10 idiomas. Verificação: `scripts/strings.sh` sem chave sem tradução.
5. **Fechamento:**
   - `scripts/verify.sh --full`.
   - Capturas no Duo meio aberto, em pé e deitado, de Feed, post, Início, Busca e Ajustes, e no Duo aberto e fechado para provar que nada mudou.
   - Regra 5 da `docs/constitution.md` com o dobrável, igual à do byescaleira-workspace (`adaptive-layout.md` §7.2.2).
   - Backlog (sai o item "iPhone Duo aberto e meio aberto"), `CHANGELOG.md`, `spdd/README.md` (`TBL-021`, próxima `TBL-022`).
   - Revisão de spec, design, acessibilidade e código, e o PR mergeado.

## Norms

- **Regra 3:** a forma e a regra de cada seção ficam no `TablyNavigation` e no `AppSection`; a casca só monta.
- **Regra 4:** zero comentários, zero avisos e Swift Testing para o `ReadingLayout`, a troca de forma e os textos.
- **Regra 5:** nada sobre a dobra; as barras continuam com o sistema; o estado vazio é o `AnimatedEmptyStateView` de hoje.
- **Regra 6:** os textos novos nos 10 idiomas.
- **Regra 7:** a verificação visual é no simulador do Duo, porque não há Duo físico; a postura é trocada pelo usuário no Device Hub.
- **ADR 0011:** a peça genérica vai para o kit.

## Safeguards

- **Funcional:**
  - Tela plana igual: pilha abaixo de 960 pt e colunas só no Feed e na Biblioteca acima disso.
  - Fora do iOS 27.1 (iOS 26, iPadOS, macOS, visionOS, tvOS) não há divisão; `posture == .flat` e nada muda.
  - Deep links, `openURL` e "Open in Tably" passam pelo `open(_:in:)` e caem no painel certo.
  - O VoiceOver avisa a troca de tela no painel de leitura (`AccessibilityNotification.ScreenChanged`), como na coluna.
- **Limitação aceita:** a página dos Ajustes aberta no painel de leitura fecha ao desdobrar a tela, e a rolagem da raiz volta ao topo ao trocar de forma (o model fica).
- **Desempenho:** a postura só muda quando o `LayoutContext` muda; nenhuma medida por quadro.
- **Integração e compatibilidade:**
  - Nenhuma `Route`, chave salva, schema ou ID da loja muda.
  - O kit 0.7.0 só acrescenta (o `DisclosureLink` sem a ação se comporta como no 0.6.0); o 0.7.1 muda só o `FoldAwareArrangement` com a tela dobrada.
- **Fora do escopo:**
  - Ajustes em duas colunas no iPad plano.
  - Páginas dos Ajustes como `Route`.
  - Conteúdo paginado nas duas metades (revista).
  - Player e mini player (o sistema posiciona o acessório).
