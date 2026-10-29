# Layout por plataforma (histórico)

Congelada em 29/10/2026; a verdade atual está em [`spdd/prompt/TBL-016-202610291904-[Codify]-platforms-and-shell-navigation-widgets-intents.md`](../spdd/prompt/TBL-016-202610291904-[Codify]-platforms-and-shell-navigation-widgets-intents.md).

A fase 10 do [roadmap.md](roadmap.md). Cada plataforma ganha o desenho próprio:
- iPad, Mac e Vision Pro leem em duas colunas;
- o Mac ganha menus e atalhos;
- a Apple TV lê o post em duas páginas viradas pelo controle.

Segue `adaptive-layout.md` do apple-sdd. As decisões ficam em [decisions.md](decisions.md); as pendências, em [backlog.md](backlog.md).

## Objetivo

Em tela grande, ler é a tarefa principal. O post fica com a coluna larga, e a lista fica ao lado para escolher o próximo. Na TV, o texto é lido de longe, como num livro aberto, sem rolar.

## Etapas

| Etapa | Entrega |
| --- | --- |
| 10.1 | **Duas colunas no iPad, Mac e Vision Pro:** Feed e Biblioteca com a lista à esquerda e o post na coluna larga; o painel lateral de 400 pt sai |
| 10.2 | **Mac:** tamanho de janela, menus e atalhos (atualizar, novo post, abas) |
| 10.3 | **Apple TV:** leitor em duas páginas viradas pelo controle, atualizar o feed e Ajustes sem quebrar palavras |
| 10.4 | **Vision Pro e conferência final:** build, ajustes que aparecerem e capturas de iPad, Mac e TV |

## 10.1 Duas colunas

- **Quando:** com a janela de 960 pt ou mais (`TablyNavigation.fit(width:)`, que já existe), em iPad, Mac e Vision Pro. Abaixo disso, e no iPhone, as rotas empurram na pilha como hoje.
- **Onde:** só nas abas que são listas de posts, o Feed e a Biblioteca (`AppSection.readsBeside`).
  - O Início é um painel em colunas (`AdaptiveList`) e ficaria espremido numa coluna estreita, então ele, Publicar e Você empurram a rota na pilha também na tela larga. A página fica na coluna central de 560 pt.
- **Como:** a aba vira um `NavigationSplitView`.
  - **Coluna da lista:** a tela da aba, com largura de 320 a 440 pt (ideal 380).
  - **Coluna de leitura:** uma `NavigationStack` própria com a rota escolhida. Sem rota, mostra "Choose a post" com a animação `posts`.
  - **Abrir da lista** troca o post da coluna de leitura. **Abrir de dentro da leitura** (o perfil do autor, um link para outro post) empilha na própria coluna, que tem voltar. "Close" (xmark) limpa a coluna.
- **O painel lateral (`.inspector` e a folha do visionOS) sai.** O estado passa a se chamar `reading` e `readingPath`, e continua preso à aba: trocar de aba não fecha a leitura da outra.
- **Janela que encolhe abaixo de 960 pt com um post aberto:** a leitura vai para a pilha da aba (post e o que estava empilhado nela), para não perder o lugar.
- **A linha selecionada** fica marcada na lista (`isSelected` no `PublicationLink`, fundo de seleção), e o VoiceOver diz "Selected".

## 10.2 Mac

- **Janela:** tamanho mínimo de 720 × 560 e padrão de 1200 × 800 (`defaultSize`, `windowResizability(.contentMinSize)`).
- **Menus** (`TablyCommands`, lendo a janela ativa por `FocusedValue`):

| Menu | Item | Atalho |
| --- | --- | --- |
| File | New Post | ⌘N |
| View | Refresh | ⌘R |
| View | Home, Feed, Publish, Library, You | ⌘1 a ⌘5 |

- **Refresh** recarrega a aba ativa (Feed, Início, Biblioteca), pelo mesmo caminho do puxar para atualizar.
- **New Post** passa pelos termos e pela conta, como o botão de Publicar.

## 10.3 Apple TV

- **Leitor em duas páginas** (`PagedReader`, só no tvOS):
  - a tela mostra duas páginas lado a lado, como um livro aberto;
  - ← e → do controle viram as páginas (`onMoveCommand`), e o indicador embaixo diz "Pages 3–4 of 12";
  - a primeira página começa com o cabeçalho do post (título, autor, data e tabcoins); depois vêm os blocos do markdown, cada um inteiro numa página.
- **Paginação** (`ReaderPagination`, testável, no `FeatureCore`):
  - cada bloco é medido na largura da página e entra na página atual se couber;
  - se não couber, abre página nova;
  - um título nunca fica sozinho no pé da página: ele desce junto com o bloco seguinte;
  - um bloco maior que a página inteira (um parágrafo longo, código) começa no espaço que sobra, se couberem pelo menos 3 linhas, e continua nas páginas seguintes, cortado em linhas inteiras (a altura da linha é medida na tela). Nada encolhe: texto pequeno não se lê de longe, e as imagens do markdown são inline.
- **Comentários:** na última página, select abre a lista de comentários (rolagem com foco), e Menu volta à mesma página.
- **VoiceOver:** com ele ligado, a TV mostra o post em leitura contínua, porque o leitor paginado depende do controle remoto.
- **Progresso de leitura:** a página atual dividida pelo total, gravada como hoje na Biblioteca. Ao reabrir, volta à página.
- **O título grande da barra sai do leitor da TV,** porque ficava por cima do texto ao rolar.
- **Feed:** ganha o botão "Refresh" ao lado do seletor de ordem.
- **Ajustes e painéis:** a coluna mínima do `AdaptiveList` vai a 560 pt na TV, para não quebrar palavras ("Ap-pear-ance").

## 10.4 Vision Pro e conferência

- O Vision Pro herda as duas colunas da 10.1. Não há simulador de visionOS nesta máquina (sem disco para o runtime), então a verificação é o build sem warnings. A conferência visual fica para quando houver aparelho ou runtime.
- **Capturas:**
  - iPad 13" deitado e em pé, iPad 11" em pé;
  - Mac numa janela larga e numa estreita;
  - Apple TV no feed, no leitor e nos comentários;
  - iPhone sem mudança.

## Testes

- **Swift Testing:**
  - `NavigationTests`: abrir da lista troca a leitura; abrir de dentro empilha; Close limpa; encolher a janela leva a leitura para a pilha; abas que não leem ao lado empurram.
  - `ReaderPaginationTests`: blocos que cabem, quebra de página, bloco maior que a página, escala mínima, página de um bloco só e progresso.
  - `TablyCommands` sem lógica própria: os comandos chamam métodos do `TablyNavigation` já testados.
- **Interface:**
  - `FeedLayoutTests` no iPad: a lista e o post lado a lado, e outro post troca a coluna.
  - `ReaderRemoteTests` na TV: → vira a página, o indicador muda, e a última página leva aos comentários.

## Fora desta fase

- O player no Mac (barra de ferramentas) e o ornamento no Vision Pro: dependem do redesenho dos controles que o usuário vai fazer.
- O Ouvir na TV (bloqueado pelo FluidAudio, no backlog).
- Várias janelas no iPad e no Mac sincronizando curtidas, ocultos e bloqueios (backlog).
