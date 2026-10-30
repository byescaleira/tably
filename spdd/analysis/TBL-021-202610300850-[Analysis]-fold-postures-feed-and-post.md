# SPDD Analysis: Feed e post no iPhone Duo meio aberto

## Original Requirement

Pedido do usuário em 30/10/2026, depois de conferir o Duo no simulador: "a tela do feed e tela de detalhe da noticia não estão adaptadas para o meio aberto". Antes ele tinha pedido a conferência nas três posturas: "tem ele completamente aberto, meio aberto (em pé e deitado)".

## Domain Concept Identification

### Existing Concepts

- **`TablyNavigation.readsBeside`** (`FeatureCore`): liga a leitura ao lado (lista e post em duas colunas) quando a janela tem `width >= .readableColumn + .inspectorIdeal`, ou seja, 560 + 400 = 960 pt, fora do tamanho de acessibilidade. Ela é medida no `MainScreen` por `onGeometryChange` e vale só para as seções com `AppSection.readsBeside`: Feed e Biblioteca.
- **`SectionStack` / `SectionSplit` / `ReadingColumn`** (`AppShell`): uma `NavigationStack` por seção, ou então um `NavigationSplitView` com a lista à esquerda e a leitura (com a pilha própria) à direita.
- **`FeedScreen`** (`FeatureFeed`): uma `List` simples com `.readableWidth()`.
- **`ContentScreen`** (`FeatureContent`): uma `ScrollView` com cabeçalho, ações, corpo e comentários, também com `.readableWidth()`.
- **byescaleira-kit 0.6.0, `ByescaleiraPlatform`:**
  - `.readsLayoutContext()` mede a janela e, no iOS 27.1, as regiões reservadas de dobra e de oclusão (`GeometryProxy.reservedRegions(kind: .division)`).
  - `LayoutContext` traz a `posture` (`.flat` ou `.folded(axis:division:)`), os `panes` (os dois lados da dobra), `opensRoutesBeside` (960 pt) e `avoidsOcclusions`.
  - `FoldAwareArrangement(.split)` usa o `ArrangementView` do sistema no 27.1 e, antes disso, um `HStack` ou um `VStack`.
- **iOS 27.1:** `ArrangementView` com `.arrangementViewStyle(.split)` põe o primário e o secundário um de cada lado da dobra; `UIHingeInteraction` dá o estado e o ângulo, mas não a posição.

### New Concepts Required

- **Leitura na dobra:** a terceira forma de uma seção que lê ao lado, além da pilha e da divisão em colunas. Com a tela dobrada, a lista fica num painel e o post no outro, cada um com a sua `NavigationStack`, divididos exatamente na dobra pelo sistema.
- **A postura no `TablyNavigation`:** a decisão de ler ao lado passa a considerar a dobra, e não só a largura.

### Key Business Rules

- Nada de conteúdo sobre a dobra: nem texto, nem botão, nem linha da lista (HIG do iPhone Duo e `docs/platforms.md` do kit).
- O que está aberto não se perde na troca de postura: ao dobrar ou desdobrar, o post aberto e a pilha da seção continuam, como já acontece hoje na troca entre a pilha e as colunas (`moveStacksToReading` / `moveReadingToStacks`).
- O VoiceOver avisa a troca de tela no painel de leitura, como na coluna de hoje.
- Tamanho de acessibilidade: o texto grande não cabe em meia tela. Nele, o app fica numa coluna só, como na regra de hoje das colunas, e a dobra é evitada pelo próprio sistema nas barras.

## Crítica honesta das telas hoje (Duo, iOS 27.1)

- **Aberto, em pé (669×951 pt) e deitado (951×669 pt):** as duas larguras ficam abaixo de 960 pt, então Feed e post nunca ficam lado a lado. O post abre por cima da lista, em tela cheia, com a coluna legível de 560 pt centralizada. Na tela plana isso é aceitável.
- **Meio aberto, deitado (dobra horizontal):** a captura de 30/10/2026 mostra o post em tela cheia, com a dobra passando no meio da dica "Rate with Tabcoins" e, rolando, no meio do texto. A metade de baixo fica deitada na mesa e a de cima de pé, e a leitura atravessa a dobra a cada rolagem. É o pior caso.
- **Meio aberto, em pé (dobra vertical):** a lista do Feed e o post ocupam a largura toda, com as linhas, o título e os botões cortados no meio pela dobra.
- O app não lê a postura em lugar nenhum, então nenhuma tela sabe da dobra. As barras já ficam certas porque o sistema as põe na vertical sozinho.

## Strategic Approach

### Solution Direction

1. O `MainScreen` passa a ler o `LayoutContext` do kit (`.readsLayoutContext()`) e entrega ao `TablyNavigation` a largura, o tamanho de acessibilidade **e a postura**.
2. Com a tela dobrada, fora do tamanho de acessibilidade, o Feed e a Biblioteca passam para a **leitura na dobra**: um `FoldAwareArrangement(.split)` com a pilha da lista num painel e a `ReadingColumn` de hoje no outro. Com a tela plana, nada muda: as colunas a partir de 960 pt e a pilha abaixo disso.
3. A posição de cada painel segue a postura (decisão 1 abaixo).
4. As outras seções (Início, Busca, Ajustes) e os posts abertos a partir delas continuam numa coluna. O `ArrangementView` não se aplica a elas, e ficam para o backlog, salvo decisão 3.

### Key Design Decisions

- **Peça do kit, não do Tably:** o `FoldAwareArrangement` e o `LayoutContext` já existem no kit 0.6.0, então nada novo vai para o kit. Se a mudança precisar de um ajuste genérico (por exemplo, `LayoutContext.isFolded`), ele vai num PR do kit (ADR 0011).
- **Sistema primeiro:** a divisão exata fica com o `ArrangementView`. O Tably não calcula a posição da dobra; a alternativa do kit só roda fora do 27.1, onde não há dobra.
- **Mesma regra de mover pilhas:** dobrar equivale a "ler ao lado", então reaproveita `moveStacksToReading` e `moveReadingToStacks`.
- **Sem `NavigationSplitView` na dobra:** o kit avisa que o `ArrangementView` não deve ficar dentro dele; na dobra, cada painel tem a sua `NavigationStack`.

### Alternatives Considered

- **Só baixar o limite das colunas para caber 669 pt:** isso põe o post ao lado da lista, mas a divisória do `NavigationSplitView` não cai na dobra, e a dobra deitada continua cortando o texto.
- **Calcular os painéis no Tably a partir do `UIHingeInteraction`:** a API não dá a posição da dobra, e o `ArrangementView` já faz isso.
- **Uma coluna só, com um vão na altura da dobra:** a rolagem continua atravessando a dobra.

## Risk & Gap Analysis

- **O simulador não mostra a dobra na captura:** a imagem sai plana. A prova é a posição dos painéis em relação ao meio da tela, nas duas posturas, mais a conferência visual sua no Device Hub.
- **A divisão do kit para o dobrado é estimada** (`iPhoneDuoFolded`, `isEstimate`); a real vem do sistema em `reservedRegions`, e a prova registra o valor medido.
- **Meia tela é estreita:** em pé, cada painel tem cerca de 324 pt, como um iPhone pequeno; deitado, cerca de 324 pt de altura, umas 12 linhas de texto. As linhas do Feed e o cabeçalho do post precisam caber sem cortar no AX1 a AX2; do AX3 em diante vale a coluna única.
- **Mini player e abas:** o acessório do Ouvir e a barra vertical continuam com o sistema; conferir que não caem sobre a dobra.
- **Outras plataformas:** iPad, Mac, Vision e Apple TV não têm dobra (`posture == .flat`), então seguem iguais; os testes do `TablyNavigation` cobrem isso.

## Decisões para o usuário

1. **Deitado (dobra horizontal):** o que fica em cima e o que fica embaixo?
2. **Em pé (dobra vertical):** a lista à esquerda e o post à direita?
3. **Escopo:** só Feed e Biblioteca (as seções que já leem ao lado) nesta mudança, ou também Início, Busca e Ajustes?

Sigo para o canvas?
