# Domínio e dados do TabNews

O que o app sabe sobre o TabNews: conteúdos, comentários, pessoas, a conta de quem está logado e os erros, já no formato do app. O `TablyDomain` define as entidades e os protocolos; o `TablyData` os implementa com o cliente da API ([api.md](api.md)), guarda o login no Keychain e um cache para ler sem internet. As decisões ficam em [decisions.md](decisions.md) e o plano geral em [roadmap.md](roadmap.md).

## Princípios

- **O domínio decide o que é obrigatório.** A API manda tudo opcional; na conversão, um conteúdo sem `id`, `slug` ou dono, ou uma pessoa sem `id` ou nome, é descartado e nunca chega a uma tela. Assim as telas não precisam tratar campo faltando.
- **Features só veem protocolos.** Nenhuma feature importa `TablyAPI` nem `TablyData`; elas pedem a `Repositories`, como no Cashly.
- **O login tem um dono só.** O `SessionStore` (actor no `TablyData`) é o único que lê e grava o token no Keychain, aplica cada mudança de cookie e apaga o token quando a sessão expira.
- **Ler offline é cache, não sincronização.** O que veio do TabNews fica num banco local, fora do iCloud, separado do banco sincronizado que guardará o que é da pessoa (salvos, bloqueios). Apagar o cache nunca perde nada.
- **Erro do TabNews vira erro do app.** Cada `TabNewsError` vira um `TablyError` com texto nos 10 idiomas; só as validações do servidor, que não têm caso conhecido, mostram a mensagem dele (em português, como o próprio TabNews).

## Onde fica

| Target | O que fica nele |
| --- | --- |
| `TablyDomain` | `Publication`, `PublicationReference`, `CommentNode`, `Person`, `Account`, `Capability`, `TabcoinTotals`, `Page`, `FeedQuery`, `PublicationDraft`, os protocolos `PublicationRepository`, `PersonRepository` e `AccountRepository`, e os casos novos de `TablyError` |
| `TablyData` | `TabNewsConversion` (payload → domínio), `TabNewsFailure` (`TabNewsError` → `TablyError`), `TabNewsGateway` (envio, token, cookie e expiração da sessão, por `SessionAccess`), `TabNewsPublicationRepository`, `TabNewsPersonRepository`, `TabNewsAccountRepository`, `SessionStore`, `KeychainCredentialStore`, o banco do cache (`CacheStore`, `CachedPublicationEntity`, `CachedListEntity`) |
| `TablyDataTests` | Conversão, erros, repositórios sobre um transporte falso, sessão com um cofre falso e cache em memória |

`TablyData` passa a depender de `TablyAPI`. O `Item` do template continua até a fase 5, quando o feed substitui a tela Início que o usa.

## Mecânicas e regras

### Entidades

| Entidade | Campos | Obrigatórios na conversão |
| --- | --- | --- |
| `PublicationReference` | `username`, `slug` | os dois |
| `Publication` | `id`, `reference`, `ownerID`, `parentID`, `title`, `body`, `status`, `kind`, `sourceURL`, `createdAt`, `publishedAt`, `updatedAt`, `tabcoins` (`TabcoinTotals`), `commentCount` | `id`, `slug`, `ownerUsername` |
| `CommentNode` | `.comment(Publication, replies:)` ou `.hidden(id:replies:)` para o comentário do meio que não está publicado | `.comment` segue `Publication`; `.hidden` só precisa de `id` |
| `Person` | `id`, `username`, `bio`, `tabcoins`, `tabcash`, `createdAt` | `id`, `username` |
| `Account` | `person`, `email`, `notifications`, `capabilities` | os de `Person` |
| `Page<Item>` | `items`, `page`, `nextPage`, `totalCount`, `source` (`.network` ou `.cache(Date)`) | — |

- `title` é opcional (comentários não têm); `body` falta nas listas e vem completo na leitura e na árvore.
- `status` e `kind` têm `.unknown`; um conteúdo `.unknown` continua visível, mas não aceita ações.
- Pai ou raiz que não está publicado chega sem dono e sem slug, então vira `TablyError.missingRecord`: a tela mostra "publicação indisponível" em vez de um link quebrado.
- `Capability` traduz as permissões do TabNews para o que o app faz: `post` (`create:content:text_root`), `comment` (`create:content:text_child`), `edit` (`update:content`), `vote` (`update:content`), `editProfile` (`update:user`), `moderate` (`update:content:others`, `ban:user`, `review:firewall`), `nuked`. Permissão desconhecida é ignorada.

### Erros

| `TabNewsError` | `TablyError` |
| --- | --- |
| `transport` sem rede ou tempo esgotado | `.offline` |
| `sessionExpired` | `.sessionExpired` (e o `SessionStore` apaga o token) |
| 401 `CONTROLLER:SESSIONS:POST_HANDLER:DATA_MISMATCH` | `.invalidCredentials` |
| 403 `...USER_NOT_ACTIVATED` | `.accountNotActivated` |
| outro 403 | `.notAllowed` |
| 404 | `.missingRecord` |
| 429 | `.tooManyRequests` |
| 400 ou 422 com mensagem | `.rejected(mensagem do servidor)` |
| 5xx ou `status` sem envelope | `.serverUnavailable` |
| `decoding`, `invalidResponse`, `invalidRequest` | `.onFetch` (leitura) ou `.onSave` (escrita) |

### Sessão

- Keychain: serviço `com.byescaleira.tably.session`, conta `session_id`, `kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly`, sem iCloud Keychain (cada aparelho tem a própria sessão, como no site).
- Guarda o token e a validade. `SessionCookie.set` grava; `.cleared` e `TablyError.sessionExpired` apagam.
- Token vencido pela validade guardada não é enviado (conta como sem login).
- O `SessionStore` publica as mudanças (`AccountRepository.sessionStates()`, um `AsyncStream<SessionState>` que começa pelo estado atual e só repete quando ele muda), para o `SessionModel` reagir na fase 6.
- Entrar guarda o cookie da resposta; se ela vier sem cookie, guarda o `token` do corpo. Depois lê `/user` para devolver a conta.
- Sair tenta encerrar a sessão no servidor e **sempre** apaga o login local, inclusive sem internet.
- Redefinir a senha também apaga o login local, porque o TabNews encerra todas as sessões da conta.
- Editar o perfil lê a conta atual para saber o nome de usuário do caminho, e devolve a conta atualizada.

### Cache

- Banco local à parte (`ModelConfiguration` "Cache", sem CloudKit), aberto junto com o banco do app.
- Guarda o payload de cada conteúdo lido (`CachedPublicationEntity`: `id`, `username`, `slug`, JSON, `cachedAt`) e a ordem de cada lista (`CachedListEntity`: chave como `feed.relevant.1`, ids, `cachedAt`).
- Leitura: sempre a rede primeiro; se o erro for `.offline`, devolve o cache com `source: .cache(data)`; sem cache, o erro sobe.
- Limite: 500 conteúdos e 50 listas, apagando os mais antigos.

## Construção

- Conversão e mapeamento de erros são funções puras, testadas com os payloads das fixtures do `TablyAPI`.
- Repositórios são `struct` internas que recebem o `TabNewsGateway` (cliente e sessão) e, na etapa 3.4, o `CacheStore`; os testes usam um `TabNewsTransport` falso e um cofre de credenciais falso, sem rede nem Keychain.

## O que fica com você

- Nada nesta fase.

## Etapas

| Etapa | Entrega |
| --- | --- |
| 3.1 | Domínio: entidades, `Capability`, `Page`, `FeedQuery`, `PublicationDraft`, protocolos e os casos novos de `TablyError` com texto nos 10 idiomas — feita em 21/10/2026 |
| 3.2 | Conversão, mapeamento de erros e os repositórios de conteúdo e de pessoas sobre o `TablyAPI` — feita em 21/10/2026 |
| 3.3 | Sessão: `KeychainCredentialStore`, `SessionStore` e o repositório da conta (entrar, sair, conta atual, cadastro, ativação, recuperação, editar perfil) — feita em 21/10/2026 |
| 3.4 | Cache offline: banco local, leitura com queda para o cache, limites e testes |
