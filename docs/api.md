# Cliente da API do TabNews (histórico)

Congelada em 29/10/2026; a verdade atual está em [`spdd/prompt/TBL-002-202610291856-[Codify]-api-and-data-tabnews-client-and-repositories.md`](../spdd/prompt/TBL-002-202610291856-[Codify]-api-and-data-tabnews-client-and-repositories.md).

O `TablyAPI` é o motor que fala com a API pública do TabNews: monta cada pedido, manda pela rede, entende a resposta e os erros. Ele não tem interface, não conhece SwiftData nem o domínio do app, e é a única peça que importa `URLSession`. O contrato que ele implementa está em [research/tabnews-api.md](research/tabnews-api.md) (código oficial no commit `11aa57b`); as decisões ficam em [decisions.md](decisions.md) e o plano geral em [roadmap.md](roadmap.md).

## Princípios

- **O código oficial é o contrato.** Não há servidor de teste, então cada rota segue o que `tabnews-api.md` mostra do código, e os testes usam respostas gravadas a partir dele. Quando o contrato muda, muda primeiro o documento.
- **Respostas tolerantes.** Todo campo de resposta é opcional e enum desconhecido vira `.unknown`, porque o TabNews omite campos por rota e muda sem aviso. Quem decide o que é obrigatório é a camada de dados (fase 3).
- **Sessão explícita.** O cliente não guarda o login. Cada pedido recebe o token de sessão de quem chama, e cada resposta devolve a mudança de cookie (`session_id` novo ou apagado). O Keychain fica com a camada de dados, e o `HTTPCookieStorage` fica desligado.
- **Erro pelo código, nunca pela mensagem.** As mensagens do TabNews são em português e para humanos; o app decide por `status_code`, `key` e `error_location_code`.
- **Uma rota, um endpoint tipado.** Cada uma das 34 combinações de método e caminho vira uma função que devolve `Endpoint<Resposta>`, com corpo e query tipados.

## Onde fica

| Target | O que fica nele |
| --- | --- |
| `TablyAPI` | `TabNewsServer`, `Endpoint`, `HTTPMethod`, `TabNewsTransport` e `URLSessionTransport`, `TabNewsClient`, `TabNewsResponse`, `TabNewsError` e `TabNewsProblem`, `PageInfo`, `SessionCookie`, `TabNewsCoding`, e as respostas e corpos de cada rota (`*Payload`, `*Body`, `*Query`) |
| `TablyAPITests` | Um arquivo de teste por assunto, com `StubTransport` (falso de `TabNewsTransport`) e fixtures JSON gravadas do contrato |
| `TablyData` (fase 3) | Usa o `TablyAPI`, converte para o domínio, guarda o token no Keychain e o cache em SwiftData |

`TablyAPI` não depende de nenhum outro target. Só o `TablyData` e os testes o importam.

## Mecânicas e regras

### Pedido

- Base: `https://www.tabnews.com.br/api/v1` (`TabNewsServer.production`). O host de produção não é confirmável pelo código; se mudar, muda só aqui.
- Caminho por segmentos, cada um com percent-encoding (`username` e `slug` vêm de dados de terceiros).
- Sempre `Accept: application/json`. Com corpo, sempre `Content-Type: application/json`, porque o TabNews responde 415 sem ele em toda escrita com cookie e em `POST /sessions`.
- Corpo em JSON com chaves em snake_case. A query vai na ordem em que o endpoint a declara.
- Com sessão, `Cookie: session_id=<token>`. Os cookies automáticos ficam desligados (`httpShouldHandleCookies = false`).
- Tempo limite de 30 s por pedido.

### Resposta

| Situação | Resultado |
| --- | --- |
| 2xx com JSON | Valor decodificado (chaves snake_case, datas ISO-8601 com ou sem milissegundos e com `Z` ou fuso) |
| 2xx de RSS ou de miniatura | Os bytes, sem decodificar (`Data`) |
| 401 que apaga o cookie `session_id` | `TabNewsError.sessionExpired(_:)`: a sessão acabou e o token deve ser apagado |
| Outro não 2xx com o envelope de erro (inclusive o 401 de senha errada no login, que não apaga cookie) | `TabNewsError.server(status:problem:)`, com `name`, `message`, `action`, `key`, `type`, `errorLocationCode`, `errorId` e `requestId` |
| Não 2xx sem envelope legível | `TabNewsError.status(_:)` |
| Resposta que não é HTTP | `TabNewsError.invalidResponse` |
| Falha de rede | `TabNewsError.transport(_:)` com o código do `URLError` (sem rede, tempo esgotado) |
| Pedido cancelado | `CancellationError`, nunca um erro de rede |
| Outra falha do transporte | `TabNewsError.invalidResponse` |
| JSON 2xx que não decodifica | `TabNewsError.decoding(_:)` com o caminho do campo |

### Paginação

- O TabNews pagina por número de página (`page`, `per_page` de 1 a 100, padrão 30), sem cursor e sem campo no corpo.
- `PageInfo` vem dos headers: `X-Pagination-Total-Rows` (total) e `Link` com `rel="first"`, `"prev"`, `"next"` e `"last"`. Cada um vira o número da página (`page` da URL). `prev` e `next` faltam quando não existem.
- Sem `Link` e sem `X-Pagination-Total-Rows`, a resposta não tem `PageInfo`. Só com o total, o `PageInfo` traz o total e nenhuma página.

### Sessão

| Header na resposta | `SessionCookie` |
| --- | --- |
| `Set-Cookie: session_id=<token>; Max-Age=2592000` | `.set(token:expiresAt:)` |
| `Set-Cookie: session_id=invalid; Max-Age=-1` | `.cleared` |
| Sem `session_id` | `nil` |

O 401 de sessão inválida ("Usuário não possui sessão ativa.") vem com o cookie apagado e vira `sessionExpired`; a camada de dados apaga o token. O 401 de senha errada (`CONTROLLER:SESSIONS:POST_HANDLER:DATA_MISMATCH`) não apaga cookie e continua `server`. A validade do cookie é calculada pelo `Max-Age` a partir do relógio injetado.

### Rotas

Cada rota é uma função de `TabNewsRoutes` que devolve o `Endpoint` tipado; o cliente manda com `send(_:session:)`.

| Rota | Função | Resposta |
| --- | --- | --- |
| `GET /contents` | `contents(_:)` | `[ContentPayload]` + `PageInfo` |
| `GET /contents/[username]` | `contents(of:_:)` | `[ContentPayload]` + `PageInfo` (inclui comentários e anúncios da pessoa) |
| `GET /contents/[username]/[slug]` | `content(username:slug:)` | `ContentPayload` com o markdown inteiro |
| `GET .../children` | `children(username:slug:)` | Árvore de `ContentPayload` com `children`; nós vazios para comentários do meio que não estão publicados |
| `GET .../parent` e `.../root` | `parent(username:slug:)`, `root(username:slug:)` | `ContentPayload`, sem título, corpo e dono quando não está publicado |
| `GET .../thumbnail` | `thumbnail(username:slug:)` | `Data` (PNG 1200×630), `Accept: image/png` |
| `GET /contents/rss` | `rss()` | `Data` (RSS 2.0), `Accept: application/rss+xml, text/xml` |
| `POST /contents` | `createContent(_:)` | `ContentPayload` sem `childrenDeepCount` (201) |
| `PATCH /contents/[username]/[slug]` | `updateContent(username:slug:_:)` | `ContentPayload`; recusa o corpo vazio antes de mandar, porque o TabNews responderia 400 |
| `PATCH` com `status: "deleted"` | `deleteContent(username:slug:)` | `ContentPayload`; não existe `DELETE` de conteúdo |
| `POST .../tabcoins` | `rateContent(username:slug:_:)` | `TabcoinsPayload` com os novos totais (201) |
| `POST /sessions` | `createSession(email:password:)` | `SessionPayload` com `token` (201) + `SessionCookie.set` |
| `DELETE /sessions` | `deleteSession()` | `SessionPayload` sem token + `SessionCookie.cleared`; só encerra a sessão atual |
| `GET /user` | `currentUser()` | `UserPayload` com `email`, `notifications` e saldo; o TabNews renova a sessão e soma a recompensa diária aqui |
| `GET /users/[username]` | `user(username:)` | `UserPayload` público (sem e-mail) |
| `PATCH /users/[username]` | `updateUser(username:_:)` | `UserPayload`; nome, e-mail, descrição e notificações (senha não, o TabNews ignora); e-mail novo só muda depois da confirmação |
| `PATCH /activation` | `activate(tokenId:)` | `TokenPayload`; não faz login |
| `PATCH /email-confirmation` | `confirmEmail(tokenId:)` | `TokenPayload` |
| `POST /recovery` | `requestRecovery(_:)` com `.email` ou `.username` | `TokenPayload` sem `id` (201) |
| `PATCH /recovery` | `resetPassword(tokenId:password:)` | `TokenPayload`; encerra todas as sessões e não faz login |
| `GET /sponsored-beta` | `sponsored(_:)` | `[AdPayload]` (patrocinados em ordem aleatória, `type: "markdown"`) |
| `GET /status` | `status()` | `StatusPayload` (banco e servidor); 503 vira `TabNewsError.status(503)` |
| `GET /status/votes` | `votesGraph()` | `VotesGraphPayload` (moderação); ids de nós e arestas em `FlexibleValue`, porque vêm como texto ou número |
| `GET /swr` | `clock()` | `ClockPayload` com o relógio do servidor em milissegundos |
| `GET /analytics/*` | `analytics(_:)` com `.comments`, `.posts` ou `.signups` | `[AnalyticsPayload]`, um ponto por dia dos últimos dois meses (`date` em `dd/mm`) |
| `GET /users` | `users(_:)` | `[UserPayload]` + `PageInfo` (moderação) |
| `DELETE /users/[username]` | `banUser(username:)` | `UserPayload` com `nuked`; o corpo `{"ban_type":"nuke"}` vai no `DELETE` |
| `GET` e `POST /migrations` | `pendingMigrations()`, `runMigrations()` | `[MigrationPayload]` (administração; formato não confirmado pelo código) |
| `GET /events/firewall/[id]` | `firewallEvent(id:)` | `FirewallEventPayload` com os afetados e os eventos; `metadata` livre em `JSONValue` |
| `POST /moderations/review_firewall/[id]` | `reviewFirewall(id:_:)` com `.confirm` ou `.undo` | `FirewallEventPayload` com o evento novo |

`ContentStatus` (`draft`, `published`, `deleted`, `firewall`), `ContentKind` (`content`, `ad`), `UserFeature` (as 28 permissões de `models/user-features.js`) e `EventKind` (os 19 tipos de evento) caem em `.unknown` com valor novo, pelo `FallbackDecodable`.

As chaves do `metadata` dos eventos (`JSONValue`) chegam em camelCase, porque a conversão de snake_case do decodificador vale para o JSON inteiro: o `from_rule` do servidor é lido como `metadata["fromRule"]`.

Para apagar o link de origem de um conteúdo, `ContentUpdateBody(removesSourceUrl: true)` manda `"source_url": null`; os outros campos `nil` simplesmente não vão no corpo.

## Construção

- `TabNewsClient.send(_:session:)` é `async throws` e devolve `TabNewsResponse<Valor>` (valor, `status`, `PageInfo?`, `SessionCookie?`).
- `TabNewsTransport` é o único protocolo, porque injeta a rede nos testes. O app usa `URLSessionTransport` com uma `URLSession` efêmera.
- Testes em Swift Testing, sem rede: o `StubTransport` grava os pedidos e devolve respostas montadas das fixtures.

## O que fica com você

- Nada nesta fase. A primeira conversa com o servidor real acontece na fase 5, no seu aparelho.

## Etapas

| Etapa | Entrega |
| --- | --- |
| 2.1 | Transporte, montagem do pedido, codificação, envelope de erro, `PageInfo` pelos headers, `SessionCookie` pelo `Set-Cookie` e testes — feita em 20/10/2026 |
| 2.2 | Conteúdos: listar (global e por usuário), ler, árvore, pai e raiz, miniatura, criar, editar, excluir (`status: "deleted"`), qualificar (TabCoins), RSS — feita em 21/10/2026 |
| 2.3 | Sessão e usuários: entrar, sair, usuário atual, cadastro, perfil público, editar perfil, ativação, confirmação de e-mail, recuperação de senha — feita em 21/10/2026 |
| 2.4 | O resto: status, analytics, patrocinados, `swr`, lista de usuários, banimento, migrações e moderação (firewall) — feita em 21/10/2026 |
