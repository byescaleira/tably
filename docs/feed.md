# Ler o TabNews (`FeatureFeed`, `FeatureContent`) (histórico)

Congelada em 29/10/2026; a verdade atual está em [`spdd/prompt/TBL-004-202610291903-[Codify]-feed-and-reading-posts-comments-translation.md`](../spdd/prompt/TBL-004-202610291903-[Codify]-feed-and-reading-posts-comments-translation.md).

A fase 5 do [roadmap.md](roadmap.md): o feed com Relevantes e Recentes, a leitura do post com o leitor de [markdown.md](markdown.md), a árvore de comentários e o perfil público. Tudo usa só os repositórios da [data.md](data.md) e nada depende de conta; qualificar, comentar e publicar ficam para as fases 6 e 7. As decisões estão em [decisions.md](decisions.md) e as pendências em [backlog.md](backlog.md).

## Princípios

- **O app mostra o mesmo que o site.** As listas, a ordem e os números vêm da API do TabNews sem filtro nem reordenação próprios: Relevantes é a ordem do site (`strategy=relevant`), Recentes é `strategy=new`. Assim, quem alterna entre o app e o site não estranha.
- **Ler primeiro, sem conta.** Abrir o app mostra o feed na hora, sem pedir login; o perfil, o post e os comentários são públicos.
- **Funciona sem internet.** Com a rede fora, o feed e os posts já vistos vêm do cache (`CachedPublicationRepository`), e a tela diz que é uma cópia e de quando (`Page.Source.cache(Date)`), em vez de mostrar erro.
- **Uma linha do feed diz se vale abrir.** Título, autor, há quanto tempo, TabCoins e comentários, e o domínio da fonte quando o post tem link; nada de prévia do corpo, que o feed da API nem traz.
- **Comentários em árvore legível no iPhone.** O recuo para num limite e a conversa continua legível em qualquer profundidade; um ramo inteiro recolhe com um toque.
- **Mesmo código nas cinco plataformas.** iPhone em pilha; iPad e Mac abrem o post ao lado do feed quando cabe (regra que já existe no `TablyNavigation`); Apple TV e Vision Pro funcionam com foco e olhar. O desenho próprio de cada plataforma é da fase 10.

## Onde fica

| Target | O que fica nele |
| --- | --- |
| `FeatureFeed` (novo) | `FeedModel` e `FeedScreen` (aba do feed, que substitui o Início), `PublicationRow` (a linha reaproveitada no perfil) e `PersonModel`/`PersonScreen` (perfil público) |
| `FeatureContent` (novo) | `ContentModel` e `ContentScreen` (o post), `ContentComments` e `CommentRow` (a árvore) e a conversão de datas, contagens e domínio em texto |
| `FeatureCore/Navigation` | `Route.publication(PublicationReference)` e `Route.person(username:)`, e os deep links `tably://<usuário>/<slug>` e `tably://<usuário>` |
| `AppShell` | A aba do feed no lugar do Início e as rotas novas no `RouteScreen` |
| Saiu na 5.5 | `FeatureHome`, `Item`, `ItemRepository`, `SwiftDataItemRepository`, o editor de item e o `ShowcaseData` de itens |

`FeatureFeed` e `FeatureContent` dependem de `TablyDomain`, `TablyDesignSystem`, `TablyMarkdown` e `FeatureCore`; não se importam (o feed abre o post por `Route`).

## Mecânicas e regras

### Feed

| Regra | Valor |
| --- | --- |
| Ordens | "Relevantes" (`relevant`, padrão) e "Recentes" (`new`), num seletor no topo; a escolha fica guardada entre aberturas |
| Escopo | Só publicações (`posts`), como a página inicial do site |
| Página | 30 itens (`FeedQuery.defaultPageSize`); a próxima carrega quando faltam 5 linhas para o fim; `Page.nextPage == nil` encerra |
| Relevantes acaba | O pool de Relevantes é finito (posts com TabCoins dos últimos 7 dias); no fim aparece o rodapé "Você viu tudo" com um botão para Recentes |
| Atualizar | Puxar para atualizar recarrega a página 1 e substitui a lista; voltar ao app depois de 10 minutos também recarrega |
| Repetidos | Um id que já está na lista não entra de novo (a ordem Relevantes muda entre uma página e outra) |
| Linha | Título em até 3 linhas; o domínio da fonte (`github.com`) com o símbolo de link quando houver `sourceURL`; embaixo, "5 tabcoins · 12 comentários · autor · há 3 h", na ordem do site; conteúdo patrocinado (`kind == .ad`) com o chip "Patrocinado" acima do título (`PublicationSummary`, no `FeatureCore`) |
| Sem rede | Lista do cache com o chip "Offline · atualizado há 3 h"; sem cache, estado vazio "Sem conexão" com "Tentar de novo" |
| Erro | Estado vazio com o motivo do `TablyError` e "Tentar de novo"; erro ao carregar a próxima página vira um rodapé com "Tentar de novo", sem apagar o que já está na tela |
| Primeira carga | Linhas de exemplo com `.redacted(reason: .placeholder)`, sem spinner solto |

### Post

| Regra | Valor |
| --- | --- |
| Cabeçalho | Título; autor (abre o perfil); data de publicação absoluta e relativa; TabCoins; comentários; e "Editado" quando `updatedAt` passa de 1 minuto depois de `publishedAt` |
| Fonte | Quando há `sourceURL`, uma linha "Fonte" com o domínio que abre o link |
| Corpo | `MarkdownView`, com o parse fora da main actor (`MarkdownParser.parse` é `Sendable`); corpo vazio não desenha nada |
| Ações | Compartilhar o link `https://www.tabnews.com.br/<usuário>/<slug>`; sem "abrir no navegador", porque o TabNews já é um site e o app existe para não precisar dele (decisão do usuário em 21/10/2026); na Apple TV não há compartilhar |
| Status | Post excluído ou não publicado mostra o estado vazio "Esta publicação não está disponível" com "Voltar"; 404 idem |
| Comentário aberto direto | Um link para um comentário abre o comentário com um botão "Ver a discussão inteira", que abre o post raiz (`root(of:)`) |

### Comentários

| Regra | Valor |
| --- | --- |
| Origem | `comments(of:)` traz a árvore inteira de uma vez (`/children`); carrega depois do corpo, sem segurar o post |
| Ordem | A do site (a API já entrega ordenada) |
| Linha | Autor, há quanto tempo, TabCoins e o corpo em markdown |
| Recuo | Um nível de recuo por resposta até a profundidade 4 (2 no iPhone com Dynamic Type de acessibilidade); mais fundo, fica no último recuo com "respondendo a @autor" |
| Recolher | Tocar no autor recolhe o comentário e as respostas, mostrando "N respostas ocultas"; tocar de novo abre |
| Oculto | `CommentNode.hidden` (excluído, mas com respostas) vira a linha "Comentário removido", mantendo as respostas |
| Contagem | O título da seção é só "Comentários" (a contagem fica no cabeçalho do post, decisão da 5.3); sem comentários, "Nenhum comentário ainda" |
| Muitos | A árvore é desenhada de forma preguiçosa (`LazyVStack`), para posts com centenas de comentários |

### Perfil

| Regra | Valor |
| --- | --- |
| Cabeçalho | Usuário, "Membro desde", TabCoins e TabCash quando a API os traz, e a bio em markdown |
| Lista | Publicações da pessoa (`contents(of:)`, `new`), com a mesma linha e paginação do feed, sem repetir o nome da pessoa; seletor "Publicações" e "Comentários" (`scope`); comentário usa o começo do texto como título |
| Não existe | 404 mostra o estado vazio "Perfil não encontrado" |

### Navegação e links

- O feed abre o post por `Route.publication(reference)`; o autor abre `Route.person(username:)`. No iPad e no Mac o post abre ao lado do feed quando a largura deixa (regra do `TablyNavigation`); no iPhone e na Apple TV, na pilha.
- Deep links: `tably://<usuário>/<slug>` abre o post e `tably://<usuário>` abre o perfil. Links do próprio TabNews dentro de um post (`https://www.tabnews.com.br/<usuário>/<slug>`) abrem no app; o resto vai para o navegador.

## Construção

- Models `@MainActor @Observable` com a lógica, os textos e as contagens; as views só desenham. Datas relativas e números passam pelo locale do app (`Locale.app`).
- Testes em Swift Testing com repositórios falsos (sem rede): paginação, repetidos, fim de Relevantes, cache, erros, recuo da árvore, recolher, textos do cabeçalho, links do TabNews.
- Verificação visual com dados reais do site no simulador (a leitura é pública), pelos deep links, e na Apple TV o caminho do controle num teste de interface.

## O que fica com você

- Conferir no iPhone, ao fim de cada etapa, o feed e um post longo com comentários (roteiro no relatório).

## Etapas

| Etapa | Entrega |
| --- | --- |
| 5.1 | `FeatureFeed`: aba do feed no lugar do Início, Relevantes e Recentes, paginação, atualizar, cache offline, estados de carga, vazio e erro — feita em 21/10/2026 |
| 5.2 | `FeatureContent`: o post com cabeçalho, fonte, corpo em markdown e compartilhar, `Route.publication` e o deep link do post — feita em 21/10/2026 |
| 5.3 | Comentários em árvore no post: recuo com limite, recolher, comentário removido, contagem, comentário aberto direto — feita em 21/10/2026 |
| 5.4 | Perfil público com publicações e comentários, `Route.person` e o deep link do perfil, links do TabNews dentro do post abrindo no app — feita em 21/10/2026 |
| 5.5 | Saída do template: `FeatureHome`, `Item` e o editor de item removidos, sem banco SwiftData sincronizado até a fase 11 (só o cache local), docs e testes de interface atualizados — feita em 21/10/2026 |
