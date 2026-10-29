# Conta do TabNews (`FeatureAccount`) (histórico)

Congelada em 29/10/2026; a verdade atual está em [`spdd/prompt/TBL-005-202610291906-[Codify]-account-sign-in-and-profile.md`](../spdd/prompt/TBL-005-202610291906-[Codify]-account-sign-in-and-profile.md).

A fase 6 do [roadmap.md](roadmap.md): entrar, criar conta, ativar, recuperar a senha, editar o perfil, sair e lidar com a sessão que expira, na aba **Você**. Usa o `AccountRepository` da [data.md](data.md) (fase 3), que já fala com as rotas de sessão, ativação e recuperação do TabNews ([research/tabnews-api.md](research/tabnews-api.md)). Qualificar, comentar e publicar ficam para a fase 7. As decisões estão em [decisions.md](decisions.md) e as pendências em [backlog.md](backlog.md).

## Princípios

- **Ler nunca pede conta.** O feed, os posts e os perfis continuam abertos para quem não entrou; a conta só aparece quando a pessoa vai à aba Você ou, na fase 7, tenta participar.
- **Tudo o que o site faz com a conta, o app faz.** Entrar, ativar, trocar a senha, editar nome, bio, e-mail e notificações. Criar a conta acontece na página de cadastro do TabNews, aberta dentro do app, porque o TabNews pede ali uma verificação humana (ver [decisions.md](decisions.md), 24/10/2026). Nada disso é Pro.
- **O e-mail do TabNews termina no app.** Os links de ativação, de nova senha e de troca de e-mail apontam para `tabnews.com.br`, que o app não consegue capturar; a pessoa cola o link no app (botão **Colar**, sem alerta de permissão) e o app conclui pela API. Quem abrir o link no navegador conclui no site e volta para entrar (decisão do usuário).
- **A sessão fica só no Keychain do aparelho.** O token do TabNews nunca vai para o iCloud nem para servidor nosso; na Apple TV ele chega do iPhone por uma conexão local cifrada.
- **Falha não apaga o que foi digitado.** Erro de rede, senha errada ou nome em uso aparecem embaixo do campo certo, com o texto mantido.

## Onde fica

| Target | O que fica nele |
| --- | --- |
| `TablyDomain` | `Account`, `SessionState`, `ProfileChanges`, `AccountRepository` (prontos desde a fase 3); `EmailLink` (novo): reconhece um link ou token colado e diz se é ativação, nova senha ou troca de e-mail |
| `TablyData` | `TabNewsAccountRepository` e `SessionStore` (prontos); `SessionTransfer` (novo, etapa 6.5): o envio e o recebimento do token entre o iPhone e a Apple TV |
| `FeatureAccount` (novo) | `AccountModel` (estado da conta na aba), `SignInModel`, `SignUpModel`, `RecoveryModel`, `ProfileEditorModel` e as telas de cada um |
| `FeatureCore` | `SessionModel` passa a acompanhar `sessionStates()` e a conta atual; `AppSection.account` (aba Você); `Route.signIn`, `Route.signUp`, `Route.recovery`, `Route.editProfile` |
| `AppShell` | A aba Você entre Início e Ajustes; quando há conta, ela mostra o perfil próprio com o `PersonScreen` do `FeatureFeed` (o `AppShell` compõe, o `FeatureAccount` não importa o `FeatureFeed`); o alerta de sessão expirada; os deep links `tably://account` e `tably://account/sign-in` |

`FeatureAccount` depende de `TablyDomain`, `TablyDesignSystem` e `FeatureCore`.

## Mecânicas e regras

### Aba Você

| Estado | O que aparece |
| --- | --- |
| Sem conta | Estado vazio com a animação da conta, "Participe do TabNews", "Qualifique, comente e publique com a sua conta." e os botões **Entrar** (principal) e **Criar conta** |
| Com conta | O perfil próprio (herói, bio, Publicações e Comentários, igual ao perfil público) com **Editar perfil** na barra e um menu com **Sair** e **Excluir conta** |
| Carregando a conta | O perfil com os valores de exemplo e `.loading` |
| Conta sem rede | O perfil do cache da conta (último `currentAccount()` guardado em memória) ou o erro com **Tentar de novo** |

- **Sair** pede confirmação num guia ("Sair do TabNews neste aparelho?"), chama `DELETE /sessions` e limpa o Keychain mesmo se a rede falhar.
- **Excluir conta**: a API não tem rota para isso. Um guia explica que o pedido vai por e-mail à equipe do TabNews e abre o Mail com destinatário, assunto ("Excluir minha conta do TabNews") e o nome de usuário preenchidos. Exigência da diretriz 5.1.1(v) da loja, como no brief.

### Entrar

- Campos: e-mail (`.textContentType(.username)`, teclado de e-mail, sem autocorreção) e senha (`.password`), com **Entrar** e os links **Esqueci a senha** e **Criar conta**.
- Validação local antes de enviar: e-mail entre 7 e 254 caracteres com `@`, senha entre 8 e 72. O botão fica desativado até valer.
- Respostas:

| Resposta do TabNews | O que a pessoa vê |
| --- | --- |
| 201 | Fecha a tela, a aba Você mostra o perfil, e o feed recarrega (`SessionModel.generation`) |
| 401 `DATA_MISMATCH` (`invalidCredentials`) | "E-mail ou senha incorretos." embaixo da senha |
| 403 `USER_NOT_ACTIVATED` (`accountNotActivated`) | O passo de ativação: "Sua conta ainda não foi ativada. Enviamos um novo link para o seu e-mail." com o campo de colar o link |
| 429 | "Muitas tentativas. Espere um pouco e tente de novo." |
| Sem rede | O motivo e o texto digitado mantido |

### Criar conta

- O TabNews protege `POST /api/v1/users` com o desafio do Cloudflare (a caixa "verifique se você é humano"), que só um navegador passa. Por isso o app não tem formulário de cadastro: **Criar conta** abre um guia na folha global (`Route.signUp`).
- O guia: título "Crie sua conta no TabNews", o motivo em uma frase, a animação da conta e três passos (`GuideSteps`): cadastrar-se no site e confirmar que é humano, abrir o link de ativação do e-mail, voltar e entrar com o mesmo e-mail e senha. Embaixo, o aviso de que criar a conta aceita os termos de uso do TabNews e o link **Ler os termos de uso** numa linha própria, com 44 pt de alvo (abre no mesmo navegador do app).
- **Continuar no TabNews** (principal) abre `https://www.tabnews.com.br/cadastro` no navegador dentro do app (`onOpenURL(prefersInApp: true)`, o Safari do sistema em folha no iPhone, iPad e Vision Pro); no Mac, o navegador padrão. A folha continua aberta para a volta.
- **Entrar** (secundário, 44 pt de alvo) troca a folha pela tela de entrar. No Mac e no iPad com teclado, Return abre o cadastro e Esc fecha a folha. Uma conta ainda não ativada cai no passo de ativação de lá (403 `USER_NOT_ACTIVATED`), que reenvia o link e aceita colá-lo.
- Na Apple TV não há cadastro: o deep link `tably://account/sign-up` leva à aba de Ajustes, e a tela de entrar não mostra Criar conta.

### Colar o link do e-mail

- `EmailLink` aceita o link inteiro (`https://www.tabnews.com.br/cadastro/ativar/<uuid>`, `/cadastro/recuperar/<uuid>`, `/perfil/confirmar-email/<uuid>`, com ou sem `www`) ou só o código UUID. Qualquer outra coisa mostra "Este não é um link do TabNews."
- Ativação: `PATCH /activation`, depois `POST /sessions` com o e-mail e a senha guardados na tela; sem eles (link colado depois de fechar o app), vai para Entrar com uma confirmação "Conta ativada. Entre para continuar."
- Link vencido ou usado (404 `token_id`): "Este link venceu. Peça outro." com o botão que reenvia (entrar de novo reenvia a ativação; recuperar pede outro link).
- O botão é o `PasteButton` do sistema, que não abre o alerta de permissão da área de transferência; o campo também aceita digitar ou colar à mão.

### Recuperar a senha

1. **Pedir:** e-mail, **Enviar link**. A resposta é sempre a mesma por causa da proteção contra enumeração: "Se houver uma conta com esse e-mail, o link chega em instantes e vale por 15 minutos."
2. **Colar o link** (mesma tela de colar).
3. **Senha nova** (8 a 72, `.newPassword`): `PATCH /recovery`. O TabNews encerra todas as sessões; o app entra de novo com o e-mail do passo 1 e a senha nova.

### Editar perfil

- Campos: nome de usuário, bio em markdown (até 5000 caracteres, com contador e a prévia do `MarkdownView`), e-mail e "Receber notificações por e-mail" (`notifications`).
- **Salvar** só envia o que mudou (`ProfileChanges`). Nome em uso fica no campo. Trocar o e-mail não muda na hora: "Enviamos um link para <novo e-mail> para confirmar a troca." com o passo de colar o link (`PATCH /email-confirmation`). Um e-mail já em uso é ignorado pelo TabNews sem erro; o app diz "Se o e-mail não chegar, ele pode já estar em uso."
- A senha não muda por aqui (o TabNews descarta o campo); o formulário tem o link **Trocar a senha**, que abre a recuperação com o e-mail da conta.
- Sair sem salvar com mudanças pergunta "Descartar as alterações?".

### Sessão expirada

- Quando uma chamada protegida volta 401, o `SessionStore` apaga o token e anuncia `signedOut`. Se a pessoa não tinha pedido para sair, aparece o alerta "Sua sessão terminou. Entre de novo para continuar." com **Entrar** e **Agora não**; o feed recarrega como visitante.
- Quem recupera a senha em outro aparelho também cai aqui, porque o TabNews encerra todas as sessões.
- Na Apple TV o texto é "Entre de novo com o seu iPhone. Dá para continuar lendo sem conta.", e **Entrar** só leva à aba Você, onde está **Entrar com o iPhone** (a TV não mostra o formulário de senha, nem por deep link).

### Apple TV: entrar pelo iPhone (decisão do usuário)

- Na TV, a aba Você sem conta mostra **Entrar com o iPhone** e o texto "Abra o Tably no iPhone ou iPad com a sua conta do TabNews."
- O botão abre o `DevicePicker` do DeviceDiscoveryUI com o serviço `tably-session` (`NSApplicationServices`). A pessoa escolhe o iPhone; o sistema abre o Tably nele e pede para autorizar o pareamento.
- No iPhone, o Tably escuta com `NWListener` (`.applicationService(name: "tably-session")`) e mostra "Entrar na Apple TV como <usuário>?" com **Entrar** e **Cancelar**. Ao confirmar, envia o token pela conexão cifrada do sistema; a TV confere com `GET /user` antes de anunciar a sessão, e só então a guarda de vez no Keychain. Se a conferência falhar, o token sai sem aviso de sessão expirada (sem rede, a TV diz que está offline).
- **Tempos e desistências:** a TV espera a resposta por até 30 s; ao passar disso, ou se a conexão cair, ela cancela a conexão e mostra o erro. No iPhone, o guia fecha sozinho quando a TV desiste, quando passam 30 s ou quando o pedido é respondido em outra janela.
- Sem conta no iPhone, ele responde "Entre no Tably neste iPhone primeiro." e a TV mostra o mesmo texto.
- **A TV usa a mesma sessão do iPhone.** Sair na TV só apaga o token da TV (sem `DELETE /sessions`, que encerraria o iPhone junto); sair no iPhone encerra a sessão e a TV cai em sessão expirada.
- Criar conta e recuperar a senha na TV mostram "Faça isso no iPhone, iPad ou Mac." (a TV não tem navegador para o cadastro no site).
- Requisitos da Apple: Apple TV 4K, compra universal com o mesmo bundle id (já é o caso) e só uma conexão por vez.

### Outras plataformas

- **iPad e Mac:** as telas de entrar e recuperar abrem em folha (`.sheet`) com `.formStyle(.grouped)` e largura de formulário, e o guia de criar conta na mesma folha, com largura de leitura; editar perfil abre ao lado, como o post.
- **Vision Pro:** igual ao iPad, com o teclado do sistema.

## Construção

1. **Domínio:** `EmailLink` (reconhecimento do link e do código) e as regras de validação dos campos (`AccountRules`: limites de e-mail, senha, nome e bio); testes `EmailLinkTests` e `AccountRulesTests` em `TablyDomainTests`.
2. **Dados:** `TabNewsAccountRepository` já cobre as rotas; testes novos só se algum caso de resposta faltar. Etapa 6.5: `SessionTransfer` com mensagens `Codable` sobre `NWConnection`, testado com um par de conexões locais falsas.
3. **Feature:** cada model com a lógica, os textos e os erros por campo; a view só desenha. Testes dos models com o `AccountRepository` falso (respostas de cada linha das tabelas acima).
4. **Integrações:** `SessionModel` no `FeatureCore` passa a ser a fonte única do estado da conta para todas as abas; o `generation` continua recarregando o feed.
5. **Textos:** chaves em inglês no `Localizable.xcstrings`, com as 9 traduções; terminologia do TabNews ("tabcoins", "tabcash", "publicação").
6. **Testes de interface:** entrar com erro de senha (sem conta real), o guia de criar conta até Entrar (sem abrir o site), recuperar até o passo de colar o link, e o estado sem conta da aba Você. Entrar de verdade fica fora da suíte automática (não há ambiente de teste do TabNews nem conta de teste nossa).

## O que fica com você

- Criar ou escolher uma conta do TabNews para a verificação manual de entrar, sair, editar perfil e trocar e-mail (o app não guarda senhas em arquivos do projeto).
- Confirmar o endereço do pedido de exclusão de conta (hoje `contato@tabnews.com.br`, a confirmar com a equipe do TabNews).
- Testar o entrar pelo iPhone numa Apple TV 4K de verdade: o simulador da TV não faz o pareamento do DeviceDiscoveryUI.

## Etapas

| Etapa | Entrega |
| --- | --- |
| 6.1 | Aba Você sem conta, Entrar (validação, erros por campo, conta não ativada), `SessionModel` acompanhando a sessão, Sair e o alerta de sessão expirada — feita em 21/10/2026 |
| 6.2 | Criar conta, o passo de colar o link (`EmailLink`, `PasteButton`), ativação com entrada automática e o caminho pelo site — feita em 22/10/2026; em 24/10/2026 o formulário de cadastro virou o guia que abre o cadastro do site (desafio do Cloudflare) |
| 6.3 | Recuperar a senha: pedir o link, colar, senha nova e entrar de novo — feita em 22/10/2026 |
| 6.4 | Aba Você com conta: perfil próprio, Editar perfil (nome, bio com prévia, e-mail com confirmação, notificações) e Excluir conta por e-mail — feita em 22/10/2026 |
| 6.5 | Apple TV: entrar pelo iPhone com o DeviceDiscoveryUI e sair só na TV; conferência no iPad, no Mac e no Vision Pro — feita em 22/10/2026 |
| 6.6 | Traduzir posts e comentários no idioma do app com o framework Translation (spec à parte em [translation.md](translation.md)) — feita em 22/10/2026 |
