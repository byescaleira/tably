# Design system

Desde 29/10/2026 o design system do Tably vem do pacote `byescaleira` (byescaleira-kit, [ADR 0011](adr/0011-byescaleira-kit.md)): tokens, paleta retrô, Bricolage Grotesque na ênfase, componentes, guias, estado vazio e animação tingida. O `TablyDesignSystem` reexporta `ByescaleiraDesign`, `ByescaleiraAccessibility` e `ByescaleiraPlatform`; o `FeatureCore` reexporta `ByescaleiraUI`; o `TablyDomain` reexporta `ByescaleiraFoundation`. As features usam só os tokens; número solto de espaçamento, raio, opacidade ou fonte nas features, no `AppShell` e no target do app é erro de lint (`design_token_*` em `.swiftlint.yml`). Os valores, componentes e regras completos estão no kit (`docs/components.md` e os canvases `KIT-*` dele) e na skill `byescaleira-sdd`, salvo onde esta página diz outra coisa.

Peça genérica nova ou correção numa peça do kit vai para o kit, num PR de lá, e não numa cópia aqui.

## Só do Tably

| Grupo | Arquivo | O quê |
| --- | --- | --- |
| Cor | `TablyDesignSystem/Tokens/TablyTokens.swift` | `Color.tablySky` (`#2477B8` no claro, `#5AB0EA` no escuro), a cor do Tably ([ADR 0009](adr/0009-sky-blue-identity.md)); o `RetroColor.sky` do kit tem o mesmo valor |
| Cor | `TablyDesignSystem/Styles/Color+Reading.swift` | Cores dos temas de leitura Sépia, Papel e Noite (Pro) |
| Tamanho | `TablyDesignSystem/Tokens/TablyTokens.swift` | `.playControl` 72, `.chartHeight` 180, `.editorHeight` 220, `.editorMaxHeight` 480, `.topicBase` 17 (palavra da nuvem do Em alta), `.paywallColumn` 72, `.iconChoice` 60, `.emptyAnimationWidth` 260, `.listColumn` 380, `.groupedColumn` 320 (560 na Apple TV) |
| Tipografia | `TablyDesignSystem/Tokens/TablyTokens.swift` | `.sectionAction` (subheadline semibold) |
| Tipografia | `TablyDesignSystem/Styles/Font+Title.swift` | `Font.TextStyle.isTitle`: no markdown, títulos de `.largeTitle` a `.title3` vão na Bricolage e o resto na SF Pro |
| Componente | `TablyDesignSystem/Components/Confetti.swift` | Confete da qualificação |
| Animação | `FeatureCore/Components/TablyAnimation.swift` | `TablyAnimationView`, os nomes das animações do Tably sobre o `PaletteAnimationView` do kit |

## Fonte

- **Ênfase em Bricolage Grotesque, corpo em SF Pro** ([ADR 0012](adr/0012-bricolage-emphasis-font.md)). Títulos grandes das telas por `emphasisTitle(_:)`, títulos de seção por `sectionTitle()`, botões principais por `primaryButton()`, a nuvem do Em alta por `.emphasis(fixed:weight:)` e os títulos do markdown por `.emphasis(_:weight:)`. A fonte é registrada uma vez, na abertura, por `TablyAppearance.install()`.
- **Exceções:** a aba Feed mantém `navigationTitle`, porque o título abre o menu de troca entre TabNews e Fontes (`toolbarTitleMenu`); a prévia de markdown do Desenvolvedor também. Código e sintaxe de markdown usam fonte monoespaçada ([ADR 0014](adr/0014-audit-exceptions-after-the-kit.md)).

## Exceções às receitas

- **Tela de lista contínua usa `List` + `readableWidth()`, não `AdaptiveList`** (decisão do usuário em 21/10/2026, ampliada no mesmo dia, `decisions.md`). Vale para toda tela cujo conteúdo principal é uma lista paginada, aba ou rota, como o feed e o perfil: nas colunas do `AdaptiveList` a segunda coluna ficaria vazia. Abas de painel com várias seções independentes continuam no `AdaptiveList`.
- **`Chip` quebra em até duas linhas nos tamanhos de acessibilidade** (decisão do usuário em 21/10/2026): a receita A1 do playbook (hoje `byescaleira-sdd`) fixa uma linha, mas o texto cortava no maior Dynamic Type; nos tamanhos normais continua uma linha.
- **Convite para entrar usa animação, não exemplo** (decisão do usuário em 21/10/2026): o estado vazio de tela inteira "falta conta" (aba Você sem conta e, na fase 7, os pedidos para entrar) usa o `AnimatedEmptyStateView` do `FeatureCore`, com a animação `account`, título, texto e o botão principal. A receita 10.1 pede um exemplo preenchido; aqui a pessoa ainda não tem nada para mostrar, e a animação conta o que a conta habilita. Os outros estados vazios de tela inteira continuam com exemplo (`EmptyStateView`).
- **Guias rolam nos tamanhos de acessibilidade** (decisão do usuário em 22/10/2026): nos tamanhos normais o `GuideSheet` continua medindo a própria altura, com no máximo cerca de 3 linhas de texto por página; nos tamanhos de acessibilidade ele abre na altura cheia (`.large`) dentro de um `ScrollView`, em vez de dividir cada guia em mais páginas. A referência do playbook (hoje `byescaleira-sdd`) pede dividir em páginas; rolar só nesses tamanhos resolve todos os guias sem mudar o texto de cada um.
- **Texto de uso do pareamento com a Apple TV só em inglês** (decisão do usuário em 22/10/2026): `NSApplicationServiceUsageDescription` fica dentro de uma lista do `NSApplicationServices` no `Info.plist`, que o `InfoPlist.xcstrings` não alcança; o texto sai num idioma só, "Sign in to TabNews on Apple TV with the Tably app on your iPhone or iPad.", e o usuário escolheu o inglês. Os outros textos do pareamento (convite, botão, guia do iPhone, erros) estão nos 10 idiomas.
- **Feed em lista plain** (decisão do usuário em 22/10/2026): o feed é uma rolagem contínua sem várias seções, então usa `.listStyle(.plain)`, com a linha nova do `PublicationRow` (autor e tempo, título, fonte, ▲ tabcoins e comentários). Relevantes e Recentes saíram do controle segmentado para um menu na barra (no tvOS, que não tem esse menu, o controle continua no topo da lista). O Início continua agrupado; o perfil passou para lista plain na revisão de 23/10/2026 (seção "Perfil e linha de comentário").
- **A aba Ajustes substitui o menu do usuário** (decisão do usuário na fase 6, confirmada em 22/10/2026; a aba se chamava Você até 24/10/2026): a receita 2 pede o `UserMenu` à esquerda nas abas; no Tably a conta mora no topo da aba Ajustes (perfil, publicações e saída), então as abas não levam esse menu.
- **Escrever é um botão da barra, não uma aba** (pedido do usuário em 24/10/2026): `WriteMenu` (`square.and.pencil`, sem `.fill`) nas barras do Início e do Feed, com tocar para Novo post e tocar e segurar para Rascunhos. No Feed fica depois do menu de ordem, separado por `FixedToolbarSpacer`.
- **Editor mostra o markdown formatado com as marcas visíveis** (pedido do usuário em 24/10/2026): sem prévia separada; o texto-fonte ganha o desenho do leitor (mesmas fontes por nível, monoespaçada, `.subtleFill`, cores do código), e as marcas ficam em secundário (spec em `participate.md`).
- **Termos próprios em japonês e chinês para "perfil" de pessoa** (decisão do usuário em 21/10/2026): プロフィール e 个人资料, como nas redes sociais; a tabela do playbook (hoje `byescaleira-sdd`) (プロファイル, 档案) vem de perfis de finanças.

## Linhas com download

Usadas na tela de vozes (fase 7c) e em qualquer lista de itens que se baixam:
- **Colunas fixas à direita:** enquanto o item não está no aparelho, a coluna mostra a ação: baixar, parar ou tentar de novo. Quando ele fica pronto, aparecem a prévia (play/stop, ou o indicador de progresso enquanto a prévia é gerada) e a `SelectionMark`.
- **Escolhido:** o chip de estado ("In Use") fica ao lado do nome.
- **Status na terceira linha:** quanto falta baixar, ou "Ready" com o tamanho no aparelho; durante o download, a barra e o percentual com `numericText`; o erro em `.negative`.
- **Remover o download:** pelo deslize, sem papel destrutivo porque a linha continua na lista, e pelo menu de contexto. Os dois abrem um guia que mostra o espaço liberado.
- **Tamanhos de acessibilidade:** a linha empilha (`AdaptiveRow`) e o ícone do tipo sai.

## Cabeçalho do post

Pedido do usuário em 23/10/2026 ("não está aproveitando o espaço"):
- **Autor como linha:** avatar da inicial (`InitialSymbol`, hierárquico na cor de destaque), nome e data com o chip "Edited" ao lado; a linha inteira abre o perfil.
- **Barra de ações em cápsulas de vidro** que dividem a largura: tabcoins (votar) e comentários (rola até a discussão) numa linha; Traduzir e Resumir na outra, só enquanto a ação está disponível. Em AX, cada linha empilha (`ViewThatFits`).
- **Estados depois da ação** (traduzido, resumo, falhas) aparecem abaixo da barra, como antes.
- **Fonte** fica numa linha leve abaixo do autor.

## Perfil e linha de comentário

Pedido do usuário em 23/10/2026 (o perfil e os comentários no layout novo do Feed e da Biblioteca):
- **Perfil em lista plain:** a primeira seção traz o cabeçalho, a bio sem cartão e, no próprio perfil, a nota sobre tabcoins.
  - O cabeçalho tem o avatar da inicial (`InitialSymbol`, hierárquico na cor de destaque), tabcoins em `amountRow`, tabcash e "Member since" em secundário. Em AX, empilha (`AdaptiveRow`).
  - As publicações usam `PublicationLink`/`PublicationRow`, sob o título da seção com o escopo ("Posts" ou "Comments").
- **Escopo no menu da barra:** como a ordem do Feed e o escopo da Biblioteca, com símbolos (`doc.text`, `bubble.left`). Na Apple TV, segmentado no topo da lista.
- **Linha de comentário como a de notícia:**
  - byline pequena com avatar da inicial, autor em semibold e "· idade"; o chevron de recolher fica à direita;
  - o texto vem abaixo;
  - embaixo, os votos compactos e um **Reply** visível (antes, só no menu de contexto).
  - Em AX, autor e idade empilham sem o ponto (`ViewThatFits`).
  - O tap na byline continua recolhendo, e o menu de contexto mantém perfil, traduzir, responder, editar e apagar.

## Confete

Explosão que sai do botão (pedido do usuário em 23/10/2026): o botão marca a origem com `.confettiSource(id)` e a tela desenha por cima com `.confetti(trigger:from:)`, para os papéis passarem sobre as cápsulas de vidro e o texto. Uns 70 papéis (retângulos e bolinhas da paleta retrô) saem em leque para cima, perdem velocidade no ar, caem com gravidade, giram e somem em 1,8 s. `Canvas` com `TimelineView` pausada fora da explosão; sem toque e oculto do VoiceOver; com Reduzir movimento não aparece. Usada ao dar um tabcoin (voto para cima, no post e nos comentários), com um háptico leve (não de sucesso, porque aparece antes da resposta do servidor).

## Cores

- Paleta retrô do sistema visual (`Color.retroMustard`, `.retroOrange`, `.retroRust`, `.retroOlive`, `.retroTeal`, `.retroDenim`, `.retroPlum`, `.retroBrown`, `.retroCream`), com variante escura.
- Semânticas: `.positive`, `.negative`, `.warning`, `.info`, `.companion`, `.disabled`.
- Cor de destaque escolhida pela pessoa: `RetroColor` (26 cores) em `FeatureCore`, aplicada como `.tint` e `\.appTint`.

## Barras de progresso

- **Toda barra de progresso é um `Gauge` com `.gaugeStyle(.linearCapacity)`**, nunca `ProgressView(value:)` (regra do usuário, 24/10/2026). O componente é o `ProgressBar(value:color:)` do `TablyDesignSystem`, e as telas não montam o `Gauge` à mão.
- **A Apple TV não tem `Gauge`**, e lá o mesmo componente usa `ProgressView(value:)`.
- **`ProgressView()` sem valor** continua como indicador de carregamento (rodinha), e anéis de progresso continuam proibidos.
- **A barra do player (`PlayerScreen`) fica para o redesenho dos controles**, que está com o usuário.

## Animações

Lottie gerada por `scripts/animations.py` (sem fundo, camadas nomeadas pela paleta), embutida em `TablyResourceAnimation.swift` e tocada por `TablyAnimationView(_:loops:isStill:)`. `voices` (fone, onda e citação) é a do Ouvir. Prévia em `scripts/animations-preview.html`.
