# Participar do TabNews (fase 7) (histórico)

Congelada em 29/10/2026; a verdade atual está em [`spdd/prompt/TBL-006-202610291857-[Codify]-participate-qualify-comment-publish.md`](../spdd/prompt/TBL-006-202610291857-[Codify]-participate-qualify-comment-publish.md).

A fase 7 do [roadmap.md](roadmap.md): qualificar com TabCoins, comentar e responder, publicar, editar e excluir o que é seu, e ver o saldo de TabCoins e TabCash. Usa o `PublicationRepository` da [data.md](data.md) (votar, publicar, editar e excluir já existem desde a fase 3) e a conta da [account.md](account.md). As decisões estão em [decisions.md](decisions.md); o que falta fazer, em [backlog.md](backlog.md).

## Princípios

- **Tudo grátis, como no site.** Qualificar, comentar, publicar, editar e excluir nunca ficam atrás do Pro (brief).
- **Participar pede conta na hora certa.** Sem conta, a ação abre o convite para entrar (folha de Entrar) e, ao voltar com conta, a ação continua de onde parou.
- **Nada do que foi escrito se perde.** O texto em edição é salvo sozinho no aparelho; erro de rede ou recusa do TabNews mantém o texto e diz o motivo embaixo do campo certo.
- **A Apple TV só lê** (diretriz do usuário): nenhum botão desta fase aparece no tvOS.
- **O app mostra o que o TabNews decide.** Limites e saldos vêm das respostas da API; o app não adivinha regras que o servidor pode mudar, só antecipa as que estão no contrato (abaixo).

## Onde fica

| Target | O que fica nele |
| --- | --- |
| `TablyDomain` | `PublicationDraft`, `VoteDirection`, `TabcoinTotals` (prontos); `ComposeTarget` (novo: post novo, resposta a um conteúdo, edição de um conteúdo seu) e as regras de tamanho do contrato |
| `TablyData` | Repositório pronto; `FileDraftStore` (novo, etapa 7.2): rascunhos locais por alvo em arquivos no Application Support; a lista dos rascunhos enviados ao TabNews entra na 7.3 |
| `FeatureContent` | Qualificar no cabeçalho do post e de cada comentário; Responder; Editar e Excluir no menu do que é seu |
| `FeatureCompose` (novo) | `ComposeModel` e a folha do editor (título, link de fonte, corpo em markdown que ganha forma enquanto a pessoa digita, e os atalhos de Markdown no fim), usada para post, comentário e edição |
| `FeatureCore` | `Route.compose(ComposeTarget)` e a ação que pede a conta antes de participar |
| `AppShell` | Botão de escrever (`WriteMenu`, do `FeatureCore`, nas barras do Início e do Feed), a abertura do post publicado e as rotas de desenvolvedor (`tably://developer/compose-post`, `compose-reply`, `compose-edit`, `drafts`, `draft-saved`, `own-profile`) |

## Mecânicas e regras

### Qualificar (etapa 7.1, feita em 22/10/2026)

- **Onde:** no post, setas ▲ e ▼ ao lado do saldo de TabCoins no cabeçalho; em cada comentário, setas compactas no cabeçalho dele, sempre visíveis, como no site (decisão do usuário).
- **Rota:** `POST /contents/[username]/[slug]/tabcoins` com `transaction_type: credit|debit`; a resposta traz os totais novos (`tabcoins`, `tabcoins_credit`, `tabcoins_debit`), que substituem os da tela.
- **Otimista com volta:** o saldo muda na hora (+1/−1) e volta ao valor anterior se a API recusar, com o motivo numa linha embaixo.
- **Limite do contrato:** até 3 qualificações por pessoa por conteúdo em 72 h, crédito e débito somados; a 4ª volta 400 sem código (só a rota de qualificar devolve esse 400, então o repositório o traduz em `voteLimit`: "Você já qualificou este conteúdo vezes demais. Tente de novo em 72 horas."). Não existe desfazer.
- **Recusas com código** (código oficial do TabNews): `TABCOINS:OWN_CONTENT` vira `ownContent`, `RATE_CONTENT:NOT_ENOUGH` vira `notEnoughTabcoins` ("Você não tem tabcoins suficientes para qualificar.") e `TABCOINS:SERIALIZATION_FAILURE` vira `tooManyRequests`. O próprio conteúdo não mostra as setas.
- **Desenho:** no post, as setas e o saldo ("▲ 5 tabcoins ▼") ficam numa cápsula de vidro do sistema (`surface`), abaixo da data e dos comentários; nos comentários, "▲ 3 ▼" compacto à direita do autor, descendo para a linha de baixo nos tamanhos de acessibilidade. Cada seta tem 44 pt de toque. Com as setas na tela, o saldo sai do texto de detalhes do post e do comentário para não aparecer duas vezes; na Apple TV continua no texto.
- **Acessibilidade:** as setas são "Qualificar positivamente" e "Qualificar negativamente", com o saldo como valor; ações também no VoiceOver.

| Situação | O que a pessoa vê |
| --- | --- |
| Sem conta | Tocar abre Entrar; ao voltar com conta, a qualificação acontece |
| Conteúdo seu | Só o saldo, sem setas |
| Enviando | Setas desligadas, saldo já atualizado |
| Recusa (limite, saldo, rede) | Saldo volta e a linha de erro explica |

### Comentar e responder (etapa 7.2, feita em 22/10/2026)

- **Responder** no post (abaixo do corpo) e em cada comentário (menu e ação do VoiceOver) abre a folha do editor; no iPad e no Mac em tamanho de formulário (decisão do usuário).
- **Rota:** `POST /contents` com `parent_id` e `body`, sempre com `status: published` (o padrão da API é rascunho).
- **Corpo:** 1 a 20.000 caracteres; o contador aparece perto do limite.
- **Depois de enviar:** a folha fecha, o comentário entra na árvore no lugar certo (o pai é expandido) e a tela rola até ele; o total de comentários do post sobe na hora.
- **Onde fica:** **Comentar** logo abaixo do título Comentários; **Responder** no menu de tocar e segurar e nas ações do VoiceOver de cada comentário (o rodapé dos comentários diz "tocar e segurar para responder, ver o perfil ou traduzir"; no Mac, clique com Control). Sem conta, os dois pedem para entrar e a folha abre ao voltar com conta.
- **Folha:** "Respondendo a @autor", o campo em markdown, que se formata enquanto a pessoa digita, o rodapé "O rascunho fica neste aparelho até você enviar." e **Descartar rascunho** (com guia) quando há rascunho salvo. **Cancelar** fecha sem perguntar, porque o texto já está salvo.
- **Rascunho local:** salvo sozinho a cada pausa (0,6 s sem digitar) e ao fechar, em arquivo protegido no Application Support (não no `TablyCache`, que pode ser apagado ao limpar o cache); some ao enviar ou descartar.

### Publicar (etapa 7.3, feita em 22/10/2026)

- **Novo post** no botão de escrever das barras do Início e do Feed abre a mesma folha da resposta, com título (1 a 255), fonte opcional (http/https, até 2.000, com erro embaixo do campo) e texto em markdown (1 a 20.000), que se formata enquanto a pessoa digita (seção "Editor"). Sem conta, a barra pede para entrar e abre a folha ao voltar com conta.
- **Recusas do TabNews** (código oficial): título que começa igual a outro post seu (`CHECK_FOR_CONTENT_UNIQUENESS:ALREADY_EXISTS`, campo `slug`) e bloqueio por posts recentes mal avaliados (`NEGATIVE_USER_EARNINGS`), cada um com o seu texto.
- **Rota:** `POST /contents` sem `parent_id`, `status: published`. Depois de publicar, o post abre.
- **Rascunhos, os dois (decisão do usuário):**
  - **No aparelho:** o texto em edição é salvo sozinho (a cada pausa e ao fechar) por alvo (post novo, resposta a X, edição de Y) e volta ao reabrir; **Descartar** pergunta antes.
  - **No TabNews:** **Salvar como rascunho no TabNews** envia com `status: draft`. O TabNews não devolve rascunhos por nenhuma rota de leitura, então o app guarda a lista dos rascunhos que ele mesmo enviou (slug e cópia do texto) e os mostra em **Rascunhos no TabNews**, hoje na tela Rascunhos (menu do botão de escrever). Tocar num deles abre a folha com o texto; **Publicar** faz `PATCH` com `status: published` e abre o post; **Atualizar rascunho no TabNews** salva sem publicar; **Excluir rascunho** (deslizar, menu ou VoiceOver) confirma num guia e faz `PATCH` com `status: deleted`. Rascunhos criados no site não aparecem no app (o rodapé da lista explica), e a lista vazia mostra um exemplo e **Novo post**.
- **Depois de publicar**, a folha fecha e o post abre na aba em que a pessoa estava.

### Editor com markdown ao vivo (24/10/2026)

Pedido do usuário: a folha não tem mais prévia; o texto renderiza enquanto a pessoa digita, e a última seção traz dicas e atalhos de Markdown.

- **O markdown cru continua sendo a fonte.** O campo é um `TextEditor` com `AttributedString` (iOS, iPadOS, macOS e visionOS 26 ou mais); os caracteres são exatamente o que vai para o TabNews (`ComposeModel.body`), e só os atributos mudam. As marcas (`#`, `**`, `` ` ``, `>`, `-`, `[ ](…)`) ficam visíveis em secundário, para editar sem surpresa; o conteúdo ganha o desenho: títulos de `.title` a `.subheadline`, negrito, itálico (SF padrão, porque a arredondada não tem itálico), tachado, código e blocos de código em monoespaçada sobre `.subtleFill`, citação em secundário, link na cor de destaque e código com as cores do `CodeHighlighter`.
- **Onde fica:** `MarkdownHighlighter` (no `TablyMarkdown`, sem interface) devolve os trechos em posições UTF-8 do texto, linha a linha, reaproveitando as regras de bloco do leitor; `MarkdownSource` (no `FeatureCore`) transforma os trechos em atributos com os tokens do design system; `MarkdownEditorState` (no `FeatureCore`) guarda o texto estilizado e a seleção, para o `ComposeModel` não importar SwiftUI.
- **A cada tecla** o texto inteiro é reestilizado no lugar, sem trocar caracteres, para o cursor não pular. Um post de 20.000 caracteres reestiliza em menos de 0,5 s no teste; texto hostil termina em menos de 2 s, como no leitor. Quebras `\r\n` viram `\n`.
- **Atalhos (última seção, "Markdown Shortcuts"):** Título (`## ` no começo da linha), Negrito (`**`), Itálico (`*`, que funciona também no meio da palavra), Link (`[texto](https://)`, com o endereço selecionado para colar por cima), Lista (`- `), Citação (`> `) e Bloco de código (cercas em linhas próprias). Tocar coloca a sintaxe onde está o cursor (ou no fim, se a pessoa ainda não tocou no texto), em volta da seleção quando há uma, e devolve o foco ao campo. Os de linha valem para todas as linhas selecionadas. O rodapé lembra que uma linha em branco começa um parágrafo e que o TabNews mantém cada quebra de linha. A lógica é pura (`MarkdownShortcut.applied(to:selection:)`, testada no `TablyMarkdownTests`).
- **Na Apple TV** a folha não abre; o código mantém o `TextField` simples, porque o `TextEditor` não existe no tvOS.

### Editar, excluir e saldo (etapa 7.4, feita em 22/10/2026)

- **Editar** e **Excluir** no menu "…" da barra do post seu e no menu de tocar e segurar (e nas ações do VoiceOver) do comentário seu. Editar abre a mesma folha com o texto atual, buscado do TabNews ("Edit Post"/"Edit Comment", botão **Salvar** com ✓, sem a opção de rascunho no TabNews); salvar faz `PATCH` com `status: published` e a tela mostra o texto novo na hora.
- **Excluir** pede confirmação num guia ("Excluir este post?"/"Excluir este comentário?", "Ele será excluído do TabNews para todo mundo. Não dá para desfazer."), que fica aberto com progresso até terminar e mostra o motivo se falhar; faz `PATCH` com `status: deleted` (não há `DELETE`). O post excluído fecha a tela; o comentário excluído vira "Comentário removido" com as respostas mantidas, e o total cai um.
- Publicado não volta a rascunho (o contrato recusa).
- **Saldo:** o herói do perfil já mostra tabcoins e tabcash; no perfil próprio, um rodapé explica de onde vêm (código oficial `balance.rateContent`): "Os tabcoins vêm das qualificações que o seu conteúdo recebe. Qualificar o conteúdo de outra pessoa custa 2 tabcoins e rende 1 tabcash."
- **Depois de salvar um post novo como rascunho no TabNews** (decisão do usuário): um guia "Rascunho salvo no TabNews" diz onde ele ficou, com **Ver rascunhos** (fecha a folha e abre a lista) e **Concluído**, e vibração de sucesso. Atualizar um rascunho vindo da lista só fecha a folha.

## Construção

1. **Domínio:** `ComposeTarget`, regras de tamanho (`PublicationRules`) e validação do link; testes em `TablyDomainTests`.
2. **Dados:** `FileDraftStore` no Application Support (rascunhos locais e enviados, separados por conta); mapeamento dos erros novos (limite de qualificação, saldo, slug duplicado) em `TabNewsFailure`, com fixtures; testes em `TablyDataTests`.
3. **Feature:** `ContentModel+Votes` (estado otimista por conteúdo) no `FeatureContent`; `ComposeModel` no `FeatureCompose` com a lógica, os contadores, o autossalvamento e os textos; as views só desenham. Testes com repositório falso.
4. **Navegação:** `Route.compose`, a folha global (`TablyNavigation.present`) e o pedido de conta antes de participar.
5. **Textos:** chaves em inglês com as 9 traduções.
6. **Verificação:** simulador do iPhone (claro, escuro, AX3) e iPad; fluxos com conta real só com a conta do usuário (abaixo).

## O que fica com você

- Uma conta do TabNews para conferir qualificar, comentar, publicar, editar e excluir de verdade (a conta de testes não pode ser criada por mim). Sugestão: publicar e excluir num post de teste.
