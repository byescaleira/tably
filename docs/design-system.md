# Design system

O `TablyDesignSystem` é o único lugar com valores visuais. As features usam só os tokens; número solto de espaçamento, raio, opacidade ou fonte nas features, no `AppShell` e no target do app é erro de lint (`design_token_*` em `.swiftlint.yml`). Os valores, componentes e regras completos estão na skill `byescaleira-sdd`, salvo onde esta tabela diz outra coisa (como a coluna de leitura da Apple TV) (`references/design-tokens.md`, `design-components.md`, `motion-and-lottie.md`, `adaptive-layout.md`).

## Tokens

| Grupo | Arquivo | Tokens |
| --- | --- | --- |
| Espaçamento | `Tokens/Spacing.swift` | `.spaceHairline` 2, `.space2XS` 4, `.spaceXS` 6, `.spaceS` 8, `.spaceM` 12, `.spaceL` 16, `.spaceInset` 20, `.spaceXL` 24, `.space2XL` 32 |
| Raio | `Tokens/Radius.swift` | `.radiusS` 8, `.radiusM` 16, `.radiusL` 22, `.radiusGroup` 26 |
| Opacidade | `Tokens/Opacity.swift` | `.opacityHidden` 0,02, `.opacityFill` 0,12, `.opacityTint` 0,2, `.opacitySoft` 0,35, `.opacityStrong` 0,8 |
| Tamanho | `Tokens/Size.swift` | `.badgeS` 28, `.badgeM` 36, `.badgeL` 44, `.badgeXL` 56, `.ring` 76, `.medallion` 112, `.barHeight` 10, `.chartHeight` 180, `.editorHeight` 220 e `.editorMaxHeight` 480 (alturas mínima e máxima do campo de texto do editor, que rola por dentro depois disso), `.rowHeight` 44, `.emptyAnimationWidth` 260, `.readableColumn` 560 (1100 na Apple TV, decisão de 21/10/2026 em `decisions.md`), `.inspectorMin` 320, `.inspectorIdeal` 400, `.inspectorMax` 480 |
| Ícone | `Tokens/IconSize.swift` | `.icon(.xs/.s/.m/.l/.xl/.hero, weight:)` |
| Tipografia | `Tokens/Typography.swift` | `.amountHero`, `.amountTitle`, `.amountRow`, `.amountInput`, `.chipLabel`, `.rowTitle`, `.buttonLabel`, `.titleLarge`, `.titleMedium`, `.rowDetail` |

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
