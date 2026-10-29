# Conta do TabNews: entrar, ativar, recuperar e perfil (como está hoje)

## Requirements

Ler o TabNews nunca pede conta, mas participar pede. Quem tem conta do TabNews quer entrar no Tably com o mesmo e-mail e a mesma senha do site, ativar a conta, recuperar a senha, editar o perfil e sair, sem perder o que digitou quando algo falha. O e-mail do TabNews termina no app: os links de ativação, de nova senha e de troca de e-mail apontam para `tabnews.com.br`, então a pessoa cola o link no app. Criar a conta acontece no site do TabNews, aberto dentro do app. Na Apple TV, que só lê, a conta chega do iPhone por uma conexão local. A sessão fica só no Keychain do aparelho.

Este canvas registra o código como ele é. Cobre o `FeatureAccount` (aba Você, entrar, criar conta, ativar, recuperar, editar perfil, excluir conta, sair, pareamento da Apple TV), o `FeatureCore/Session` (`SessionModel`) e as regras de conta do domínio (`AccountRules`, `EmailLink`, `ProfileChanges`) e do pareamento (`SessionTransfer`, `NetworkSessionTransfer`, `SessionTransferMessage`). O repositório da conta, o `SessionStore` e o Keychain estão no TBL-002. O perfil público e a lista de publicações do perfil próprio estão no TBL-004, o leitor de markdown da bio no TBL-003, as rotas, a folha global de entrar e o alerta de sessão expirada no `AppShell` e na navegação (TBL-016).

Definição de pronto:

- **Given** o formulário de entrar **When** o e-mail é "filipe" ou a senha tem 7 caracteres **Then** `canSubmit` é falso; com um e-mail válido e senha de 8 caracteres é verdadeiro e o envio chama o repositório uma vez (`SignInModelTests.waitsForAValidEmailAndPassword`).
- **Given** as regras de conta **When** os campos são validados **Then** e-mail tem 7 a 254 caracteres, sem espaço, com um `@` e domínio com ponto (`a@b.co` não vale, e um e-mail válido com espaços nas pontas vale depois de aparado), nome de usuário tem 3 a 30 letras e números ASCII (`ab`, `fi lipe`, `filipe_d`, `joão` e 31 caracteres não valem), senha tem 8 a 72 caracteres depois de aparar (`  1234567  ` e 73 caracteres não valem) e bio tem até 5.000 (`AccountRulesTests`).
- **Given** o e-mail digitado com espaços nas pontas **When** a pessoa entra **Then** o repositório recebe o e-mail aparado e `isSignedIn` fica verdadeiro (`SignInModelTests.signsInWithTheTrimmedEmail`).
- **Given** uma senha errada **When** o servidor responde `invalidCredentials` **Then** a mensagem é "The email or password doesn't match.", o e-mail e a senha continuam digitados e a mensagem some ao editar qualquer campo (`SignInModelTests.aWrongPasswordStaysTypedAndClearsWhenEdited`).
- **Given** uma conta ainda não ativada **When** o servidor responde `accountNotActivated` **Then** o passo de ativação abre sozinho com o e-mail e a senha em memória, e a mensagem é "Your account isn't active yet. We emailed you a new link, valid for 15 minutes."; uma falha genérica diz "Couldn't sign in. Try again." (`SignInModelTests.anInactiveAccountSaysANewLinkWasSent`, `aGenericFailureSaysItCouldNotSignIn`, `ActivationModelTests.signInOpensTheLinkStepForAnInactiveAccount`).
- **Given** o link `https://www.tabnews.com.br/cadastro/ativar/<uuid>` colado **When** a ativação roda com e-mail e senha em memória **Then** ativa e entra sozinha; sem credenciais mostra "Account activated. Sign in to continue." e oferece "Sign In"; "I Activated in the Browser" só entra (`ActivationModelTests.pastingTheLinkActivatesAndSignsIn`, `withoutCredentialsItAsksToSignIn`, `activatingInTheBrowserJustSignsIn`).
- **Given** um link de outro tipo ou texto qualquer **When** é colado na ativação **Then** o problema é `invalidLink`, a mensagem é "This isn't a TabNews activation link." e o TabNews não é chamado (`ActivationModelTests.anotherLinkIsRejectedWithoutCallingTabNews`).
- **Given** um link de ativação vencido (`linkExpired`) ou inexistente (`missingRecord`) **When** a ativação roda **Then** o link é vencido e, com credenciais, "Send a New Link" entra de novo, o servidor reenvia a ativação e o aviso é "We sent a new link to <e-mail>."; sem credenciais a mensagem é "This link expired or was already used. Sign in again and we'll email you a new one." com "Sign In" (`ActivationModelTests.anExpiredLinkOffersANewOne`, `anExpiredLinkWithoutCredentialsSendsBackToSignIn`, `aMissingTokenAlsoCountsAsExpired`).
- **Given** a recuperação com um e-mail válido **When** a pessoa pede o link **Then** o servidor recebe o e-mail, a tela do link abre e as instruções citam o e-mail e os 15 minutos; colar o link `/cadastro/recuperar/<uuid>` abre a senha nova; salvar uma senha de 8 a 72 caracteres redefine e entra de novo com o e-mail e a senha nova (`RecoveryModelTests.asksForTheLinkThenTheNewPasswordAndSignsIn`).
- **Given** um link de ativação colado na recuperação **When** a pessoa continua **Then** o problema é `invalidLink` e a mensagem é "This isn't a TabNews password link."; um link vencido volta para a tela do link com o motivo e deixa "Continue" desativado; sem e-mail o motivo é "This link expired or was already used. Enter your email and we'll send a new one." (`RecoveryModelTests.anotherKindOfLinkIsRejected`, `anExpiredLinkGoesBackAndOffersAnotherOne`, `anExpiredLinkWithoutAnEmailGoesBackToAskForIt`).
- **Given** a senha trocada sem e-mail na tela, ou a entrada que falha depois da troca **When** a recuperação termina **Then** o aviso é "Password changed. Sign in with the new password." e "Sign In" é oferecido; um pedido de link que falha fica na tela do e-mail com o motivo; digitar de novo limpa o problema (`RecoveryModelTests.withoutAnEmailItAsksToSignIn`, `aFailedSignInAfterTheChangeStillSaysItChanged`, `aFailedRequestStaysOnTheEmail`).
- **Given** um e-mail digitado em Entrar **When** a pessoa abre "Forgot Password?" **Then** a rota de recuperação leva o e-mail aparado, ou `nil` se ele for inválido (`RecoveryModelTests.signInPassesTheTypedEmailToRecovery`).
- **Given** "Create Account" **When** a pessoa continua **Then** a URL aberta é `https://www.tabnews.com.br/cadastro` e a tela explica os três passos ("Sign Up on TabNews", "Confirm Your Email", "Sign In to Tably"), o aviso "By creating an account, you agree to the TabNews Terms of Use." e o link "Read the Terms of Use" (`SignUpModelTests`).
- **Given** o editor de perfil recém-aberto **When** nada mudou **Then** `canSave` é falso e sair não pergunta; com uma mudança, sair pergunta "Discard Changes?" (`ProfileEditorModelTests.startsWithTheAccountAndNothingToSave`, `leavingWithChangesAsksFirst`).
- **Given** a bio editada para "Nova bio  \n" e as notificações desligadas **When** a pessoa salva **Then** o repositório recebe só `ProfileChanges(bio: "Nova bio", notifications: false)`, a conta é recarregada e a bio da sessão vira "Nova bio" (`ProfileEditorModelTests.savesOnlyWhatChanged`).
- **Given** um nome de usuário em uso **When** o servidor responde `usernameUnavailable` **Then** a mensagem fica embaixo do campo ("This username isn't available.") e some ao voltar ao nome original; "fi lipe" mostra "Use only letters and numbers, with no spaces or accents." e bloqueia salvar (`ProfileEditorModelTests.aTakenUsernameStaysUnderTheField`).
- **Given** uma bio com 5.001 caracteres **When** a pessoa tenta salvar **Then** `isBioTooLong`, o erro é "Use up to 5,000 characters." e `canSave` é falso; a prévia segue a bio e some quando ela é só espaços (`ProfileEditorModelTests.aLongBioCannotBeSaved`, `thePreviewFollowsTheBio`).
- **Given** um novo e-mail com maiúsculas e espaços nas pontas **When** a pessoa salva **Then** o repositório recebe o e-mail em minúsculas e aparado, a tela "Confirm Your New Email" abre com o novo endereço e colar o link `/perfil/confirmar-email/<uuid>` confirma e conclui; um link de outro tipo é `invalidLink`, um vencido oferece "Send Another Link" e um e-mail em uso aparece embaixo do campo do e-mail (`ProfileEditorModelTests.aNewEmailAsksForTheConfirmationLink`, `aWrongOrExpiredConfirmationLinkOffersAnotherOne`, `aTakenEmailShowsUnderTheEmail`).
- **Given** a conta carregada **When** a pessoa escolhe "Delete Account" **Then** o guia explica que o TabNews não deixa apps excluírem contas e a URL `mailto:` leva o endereço da equipe do TabNews, o nome de usuário e o texto do pedido; sem conta a URL é `nil` (`ProfileEditorModelTests.deletingWritesToTheTabNewsTeam`).
- **Given** nenhuma sessão **When** a aba Você abre **Then** a fase é `signedOut`, com o convite, `generation` 0 e sem aviso de sessão expirada (`AccountSessionTests.startsSignedOutWithAnInvitation`).
- **Given** uma sessão guardada **When** o app abre **Then** a conta carrega (`.signedIn(username:)`) sem recarregar o feed (`generation` 0); entrar depois de sair sobe `generation` para 1 (`AccountSessionTests.aStoredSessionLoadsTheAccountWithoutReloadingTheFeed`, `signingInReloadsTheFeed`).
- **Given** a conta que falha ao carregar com `.offline` **When** a pessoa toca em "Try Again" **Then** a fase vai de `.failed(.offline)` para `.signedIn(username:)` (`AccountSessionTests.aFailedAccountOffersRetry`).
- **Given** a pessoa que pediu para sair **When** confirma o guia "Sign Out of TabNews?" **Then** o repositório sai uma vez, a fase vira `signedOut`, `generation` sobe e não há aviso de sessão expirada; **Given** a sessão que some sem a pessoa pedir **Then** `hasExpired` fica verdadeiro, e `closeExpiry(signIn: true)` fecha o aviso e entrega o pedido de entrar uma única vez (`AccountSessionTests.signingOutAsksFirstAndDoesNotWarn`, `anEndedSessionWarnsAndCanOpenSignIn`).
- **Given** o fluxo de estados do repositório **When** `observe()` roda **Then** o `SessionModel` passa a `signedIn` (`AccountSessionTests.followsTheSessionStream`).
- **Given** a conta carregada ao entrar **When** `loadAccount()` roda de novo no mesmo dia **Then** a Biblioteca guarda um único registro de saldo, com o dia de `BalanceTrend.day(of:)`, por pessoa (`SessionBalanceTests.loadingTheAccountRecordsTodaysBalance`).
- **Given** o iPhone com sessão e um pedido da Apple TV **When** chega o pedido **Then** o guia "Sign In on Apple TV?" abre com o nome da conta; um segundo pedido enquanto o primeiro está aberto é recusado sozinho; responder "Sign In" manda a resposta aprovada uma vez; se a TV desiste, o guia fecha e nada é respondido (`SessionTransferTests.theIPhoneAsksBeforeSharingAndAnswersOnce`, `aRequestTheTVGaveUpOnClosesTheGuide`).
- **Given** a Apple TV e o iPhone escolhido **When** o pareamento roda **Then** a TV recebe a sessão; uma recusa mostra o texto de `pairingDeclined` ("Sign-in was canceled on the iPhone.") e um aparelho sem suporte mostra "Signing in with iPhone needs an Apple TV 4K." (`SessionTransferTests.theTVPairsOrSaysWhy`).
- **Given** o iPhone **When** responde ao pedido **Then** aprovado manda `session` com o token e a validade, recusado manda `declined` e sem sessão manda `signedOut`; sem sessão ou sem ninguém para responder ele recusa na entrada (`NetworkSessionTransferTests.theIPhoneSharesOnlyAnApprovedSession`, `theIPhoneRefusesWhenNobodyCanAnswer`).
- **Given** a TV com a mensagem de sessão **When** adota **Then** guarda o token, confere a conta antes de anunciar `signedIn` e, se a conferência falha com `pairingFailed` ou `serverUnavailable`, apaga o token sem anunciar e mostra `pairingFailed`; com `offline` mostra `offline`; uma recusa não guarda nada (`NetworkSessionTransferTests.theTVAnnouncesTheSessionOnlyAfterCheckingIt`, `aSessionThatFailsTheCheckLeavesQuietly`, `aRefusalStoresNothing`).
- **Given** uma mensagem de transferência **When** é decodificada **Then** a sessão viaja com a validade; token vazio, dados quebrados e mais de 4.096 bytes dão `pairingFailed`; `declined` e `signedOut` viram `pairingDeclined` e `pairingSignedOut` (`SessionTransferMessageTests`).
- **Given** um link do e-mail **When** `EmailLink` lê **Then** reconhece `/cadastro/ativar/<uuid>`, `/cadastro/recuperar/<uuid>` e `/perfil/confirmar-email/<uuid>` em `tabnews.com.br` e `www.tabnews.com.br`, com ou sem `<>`; aceita o UUID sozinho (qualquer tipo) e rejeita outro domínio, esquema `ftp`, token inválido e caminho diferente (`EmailLinkTests`).

## Entities

```mermaid
classDiagram
  class SessionModel {
    <<MainActor Observable>>
    +SessionState state
    +Account account
    +Int generation
    +Bool hasExpired
    +TablyError accountError
    +observe()
    +apply(state)
    +loadAccount()
    +signOut()
    +observeTransfers()
    +answerTransfer(approve)
  }
  class AccountModel {
    <<MainActor Observable>>
    +Phase phase
    +Bool isPairing
    +confirmSignOut()
    +signOut()
    +pair(endpoint)
    +deletionURL URL
  }
  class SignInModel {
    <<MainActor Observable>>
    +String email
    +String password
    +TablyError error
    +signIn()
  }
  class SignUpModel {
    +signUpURL URL
    +termsURL URL
  }
  class ActivationModel {
    <<MainActor Observable>>
    +String link
    +Problem problem
    +Notice notice
    +paste(text)
    +activate()
    +signInWithoutLink()
  }
  class RecoveryModel {
    <<MainActor Observable>>
    +String email
    +String link
    +String password
    +requestLink()
    +continueWithLink()
    +savePassword()
  }
  class ProfileEditorModel {
    <<MainActor Observable>>
    +String username
    +String bio
    +String email
    +Bool notifications
    +changes ProfileChanges
    +save()
    +confirmEmail()
  }
  class AccountRules {
    <<enum>>
    +isEmail(text) Bool
    +isUsername(text) Bool
    +isPassword(text) Bool
  }
  class EmailLink {
    +Kind kind
    +String token
    +matches(kind) Bool
  }
  class ProfileChanges {
    +String username
    +String email
    +String bio
    +Bool notifications
  }
  class Account {
    +Person person
    +String email
    +Set capabilities
  }
  class SessionState {
    <<enum>>
    signedIn
    signedOut
  }
  class SessionTransfer {
    <<protocol>>
    +events()
    +answer(request, approve)
    +receive(endpoint)
  }
  class NetworkSessionTransfer {
    <<actor>>
  }
  class SessionTransferMessage {
    +Kind kind
    +String token
    +Date expiresAt
  }
  class AccountRepository {
    <<protocol>>
  }
  SessionModel --> AccountRepository
  SessionModel --> SessionState
  SessionModel --> Account
  SessionModel --> SessionTransfer
  AccountModel --> SessionModel
  SignInModel --> AccountRepository
  SignInModel --> ActivationModel
  ActivationModel --> EmailLink
  RecoveryModel --> EmailLink
  ProfileEditorModel --> SessionModel
  ProfileEditorModel --> ProfileChanges
  SignInModel ..> AccountRules
  ProfileEditorModel ..> AccountRules
  NetworkSessionTransfer ..|> SessionTransfer
  NetworkSessionTransfer --> SessionTransferMessage
```

- **`SessionModel`:** a fonte única do estado da conta para todas as abas. Segue `sessionStates()`, carrega a conta ao entrar, sobe `generation` só quando o estado muda (o feed recarrega por ela), marca `hasExpired` quando a sessão some sem pedido de sair e guarda o último post publicado e editado. Também registra o saldo do dia na Biblioteca e media o pedido de pareamento da Apple TV.
- **`AccountModel`:** o estado da aba Você (`signedOut`, `loading`, `failed`, `signedIn(username:)`), as confirmações de sair e excluir, o seletor de aparelho e o pareamento da Apple TV.
- **`SignInModel`, `SignUpModel`, `ActivationModel`, `RecoveryModel`, `ProfileEditorModel`:** um model por tela, com a validação, os estados, os erros por campo e todos os textos. `SignUpModel` não tem formulário, só a URL do cadastro e a dos termos.
- **`AccountRules`, `EmailLink`, `ProfileChanges`:** valores do domínio. `AccountRules` guarda os limites e a validação; `EmailLink` reconhece o link ou o código colado; `ProfileChanges` leva só o que mudou.
- **`SessionTransfer`, `SessionTransferRequest`, `SessionTransferEvent`, `SessionTransferEndpoint`, `NetworkSessionTransfer`, `SessionTransferMessage`:** o pareamento. O protocolo vive no domínio, a implementação sobre `Network` no `TablyData`, e a mensagem tem tipo `session`, `declined` ou `signedOut`.

## Approach

1. **Estratégia da solução:** a conta é uma aba própria, "You", com um model `@MainActor @Observable` por tela, todos sobre o `AccountRepository` do domínio (TBL-002). O `SessionModel` do `FeatureCore` é a fonte única e as telas só desenham. A confirmação de e-mail, a ativação e a recuperação terminam no app pela colagem do link, com o `PasteButton` do sistema (sem alerta de permissão da área de transferência), porque o app não captura links de `tabnews.com.br`.
2. **Decisões** (datas em `docs/decisions.md`):
   - **Aba "You" própria, entre Início e Ajustes** (21/10/2026): é a casa de participar; sem conta, convite com Entrar e Criar conta; com conta, o perfil próprio.
   - **Os links do e-mail terminam colando o link** (21/10/2026): `EmailLink` reconhece os três tipos e o UUID sozinho; a tela recusa os outros tipos antes de chamar o TabNews.
   - **`SessionModel` é a fonte única da conta** (21/10/2026): recarrega o feed só quando o estado muda, não ao abrir com sessão guardada.
   - **Entrar abre numa folha global** (21/10/2026), com a largura de formulário no iPad e no Mac; sair e sessão expirada são guias (`GuideSheet`), não alertas.
   - **Erro embaixo do campo certo, texto mantido** (21/10/2026), anunciado ao VoiceOver.
   - **Ativou, entrou** (22/10/2026): com e-mail e senha em memória, a ativação entra sozinha.
   - **A recuperação entra sozinha** (22/10/2026): ao trocar a senha, o app entra com o e-mail e a senha nova; a resposta do pedido é sempre a mesma por causa da proteção contra enumeração.
   - **O editor envia só o que mudou** (22/10/2026), compara o e-mail sem diferença de maiúsculas e apara os espaços no fim da bio; a senha não muda por ali (o TabNews descarta o campo).
   - **Excluir conta é um pedido por e-mail** (21 e 22/10/2026): a API não tem rota para isso; o guia abre o Mail com o pedido em português, que é para a equipe do TabNews.
   - **Apple TV entra pelo iPhone** (22/10/2026; ADR 0004): `DevicePicker` do DeviceDiscoveryUI com o serviço `tably-session`; o iPhone escuta com `NWListener` e pergunta antes de enviar; a TV confere a sessão com `GET /user` antes de anunciar; a TV usa a mesma sessão do iPhone, então sair na TV só apaga o token dela, sem `DELETE /sessions`.
   - **Criar conta pelo site do TabNews** (24/10/2026; ADR 0008): o `POST /users` ficou atrás do desafio gerenciado do Cloudflare; o guia abre `https://www.tabnews.com.br/cadastro` no navegador dentro do app (`onOpenURL(prefersInApp: true)`) e a TV não cria conta.
3. **Tratamento de erros:** `CancellationError` é silenciosa. Todo outro erro vira `TablyError`, mostrado embaixo do campo ou no rodapé da tela com o texto do catálogo; só as validações do servidor mostram a mensagem dele (TBL-002). Falha ao carregar a conta mostra "Couldn't load your profile" com "Try Again". Na transferência, falha de verificação vira `pairingFailed` ou `offline`, e o token da TV é apagado sem avisar sessão expirada. O pedido da TV some depois de 30 s ou quando a conexão cai.
4. **Riscos:**
   - O TabNews muda o desafio do cadastro ou os links do e-mail → o cadastro já é pelo site, e `EmailLink` aceita o UUID sozinho.
   - Sessão derrubada por outro aparelho (recuperar a senha encerra todas) → aviso "Your Session Ended" e leitura como visitante.
   - Token em trânsito entre iPhone e TV → vai pela conexão cifrada do sistema, só depois de a pessoa tocar em Sign In, com mensagem de no máximo 4.096 bytes.
   - O simulador da Apple TV não faz o pareamento → só verificável numa Apple TV 4K de verdade.
5. **Known divergences** (do playbook `byescaleira-sdd`; nada foi corrigido):
   - **Fonte arredondada:** `SignInScreen`, `SignUpScreen`, `ActivationScreen`, `RecoveryScreen` e `ProfileEditorScreen` aplicam `.fontDesign(.rounded)`; é a exceção `display-font` do ADR 0010, com saída na fase B.
   - **Texto fora do catálogo:** o assunto e o corpo do e-mail de exclusão (`AccountModel.deletionURL`) são fixos em português, por decisão de 22/10/2026 (a leitora é a equipe do TabNews), e o endereço de contato fica numa constante (`deletionAddress`) que o spec ainda marca como "a confirmar com a equipe do TabNews".
   - **Model central largo:** o `SessionModel` reúne sessão, conta, saldo na Biblioteca, pareamento da Apple TV, último post publicado e editado, e pedido de entrar; `didPublish`, `didEdit` e `lastPublished` acoplam a conta ao fluxo de publicar (TBL-006).
   - **Tipo apagado no domínio:** `SessionTransferEndpoint` guarda um `any Sendable` que o `NetworkSessionTransfer` converte para `NWEndpoint`.
   - **Sem teste:** as telas (`AccountSections`, `SignInScreen`, `SignUpScreen`, `ActivationScreen`, `RecoveryScreen`, `ProfileEditorScreen`) e o `DevicePicker` da Apple TV não têm teste unitário; do `NetworkSessionTransfer` só `reply`, `admission` e `adopt` são testados, e o ouvinte `NWListener` (só `iOS`), o `receive(from:)`, o tempo limite de 30 s e a retirada do pedido não; `ProfileEditorModel.previewBio` (debounce de 300 ms) só é coberto por `renderPreview`; os testes de interface (`AccountTests`, `AccountRemoteTests`) rodam fora do `scripts/test.sh --affected`.
   - **Dados de exemplo no código de produção:** `Account.sample` e os ganchos `preview*` ficam em `#if DEBUG` dentro dos models.
   - **Spec congelada defasada:** `docs/account.md` cita textos em português ("E-mail ou senha incorretos.", "Sair do TabNews neste aparelho?") e `SessionTransfer` em `TablyData`, enquanto no app os textos são ingleses ("The email or password doesn't match.", "Sign Out of TabNews?") e o protocolo vive no `TablyDomain`.

## Structure

`FeatureAccount` depende de `TablyDomain`, `TablyDesignSystem`, `TablyMarkdown` e `FeatureCore`; não importa o `FeatureFeed` (o `AppShell` compõe o perfil próprio com o `PersonScreen`). O `SessionModel` fica no `FeatureCore`.

- `TablyKit/Sources/FeatureAccount`, aba e pareamento: `AccountModel`, `AccountModel+Text`, `AccountSections`, `AccountComponents`.
- `TablyKit/Sources/FeatureAccount`, entrar e criar conta: `SignInModel`, `SignInModel+Text`, `SignInScreen`, `SignUpModel`, `SignUpModel+Text`, `SignUpScreen`.
- `TablyKit/Sources/FeatureAccount`, ativar e recuperar: `ActivationModel`, `ActivationModel+Text`, `ActivationScreen`, `RecoveryModel`, `RecoveryModel+Text`, `RecoveryScreen`.
- `TablyKit/Sources/FeatureAccount`, perfil: `ProfileEditorModel`, `ProfileEditorModel+Text`, `ProfileEditorScreen`.
- `TablyKit/Sources/FeatureCore/Session`: `SessionModel`, `SessionModel+Text`, `SessionModel+Symbol`.
- `TablyKit/Sources/TablyDomain`: `Values/AccountRules`, `Values/EmailLink`, `Values/SessionState`, `Drafts/ProfileChanges`, `Repositories/AccountRepository`, `Repositories/SessionTransfer`.
- `TablyKit/Sources/TablyData/TabNews`: `NetworkSessionTransfer`, `SessionTransferMessage` (o repositório da conta e o `SessionStore` estão no TBL-002).
- Testes: `TablyKit/Tests/FeatureAccountTests` (`SignInModelTests`, `SignUpModelTests`, `ActivationModelTests`, `RecoveryModelTests`, `ProfileEditorModelTests`, `AccountSessionTests`, `SessionTransferTests`, `StubAccount`), `TablyKit/Tests/TablyDomainTests` (`AccountRulesTests`, `AccountTests`, `EmailLinkTests`), `TablyKit/Tests/TablyDataTests` (`NetworkSessionTransferTests`, `SessionTransferMessageTests`), `TablyKit/Tests/FeatureCoreTests/SessionBalanceTests.swift` e, em `Tably/TablyUITests`, `AccountTests` e `AccountRemoteTests`.
- Configuração: `Tably/Tably/Info.plist` com o serviço `tably-session` em `NSApplicationServices`.

## Operations

1. **Regras do domínio:** `AccountRules` (limites e validação), `EmailLink` (kind e token), `ProfileChanges`, `SessionState` e o protocolo `AccountRepository`. Verificação: `scripts/test.sh --affected` (`AccountRulesTests`, `EmailLinkTests`, `AccountTests`).
2. **Pareamento (`TablyDomain` e `TablyData`):** `SessionTransfer`, `SessionTransferMessage` (tamanho máximo 4.096), `NetworkSessionTransfer` (ouvinte só no iOS, `reply`, `admission`, `adopt`, tempo limite de 30 s). Depende de: 1 e do `SessionStore` (TBL-002). Verificação: `scripts/test.sh --affected` (`SessionTransferMessageTests`, `NetworkSessionTransferTests`).
3. **Sessão (`FeatureCore`):** `SessionModel` (`observe`, `apply`, `loadAccount`, `signOut`, `closeExpiry`, `takeSignInRequest`, `observeTransfers`, `answerTransfer`) e os textos de `SessionModel+Text`. Depende de: 1 e 2. Verificação: `scripts/test.sh --affected` (`AccountSessionTests`, `SessionBalanceTests`).
4. **Entrar e criar conta (`FeatureAccount`):** `SignInModel` (validação, erro por campo, abre a ativação) e `SignUpModel` (URL do cadastro e dos termos). Depende de: 1. Verificação: `scripts/test.sh --affected` (`SignInModelTests`, `SignUpModelTests`).
5. **Ativar e recuperar (`FeatureAccount`):** `ActivationModel` e `RecoveryModel`, com o link colado, o problema `invalidLink` e a entrada automática. Depende de: 1 e 4. Verificação: `scripts/test.sh --affected` (`ActivationModelTests`, `RecoveryModelTests`).
6. **Perfil e conta (`FeatureAccount`):** `ProfileEditorModel` (só o que mudou, e-mail com confirmação, prévia, descartar) e `AccountModel` (fases, sair, excluir por e-mail, pareamento). Depende de: 3 e 5. Verificação: `scripts/test.sh --affected` (`ProfileEditorModelTests`, `AccountSessionTests`, `SessionTransferTests`).
7. **Telas (`FeatureAccount`):** `AccountSections`, `SignInScreen`, `SignUpScreen`, `ActivationScreen`, `RecoveryScreen`, `ProfileEditorScreen`, `AccountComponents` (`PasteButton` fora da Apple TV, `textContentType` e teclado por campo). Depende de: 4 a 6. Verificação: `scripts/build.sh Debug ios` e `scripts/build.sh Debug tvos`; `scripts/ui-test.sh` com `AccountTests` e `AccountRemoteTests` pelo sim-monitor.
8. **Integração:** as rotas `signIn`, `signUp`, `recovery(email:)` e `editProfile`, a folha global, o alerta de sessão expirada, o guia "Sign In on Apple TV?", o perfil próprio com o `PersonScreen` e os deep links `tably://account`, `tably://account/sign-in`, `tably://account/sign-up` e `tably://account/recovery` (TBL-016). Depende de: 7. Verificação: `scripts/build.sh Debug ios`.

## Norms

- **Regra 1:** nomes de tipos, chaves de texto e commits em inglês; este canvas em pt-BR.
- **Regra 3:** `FeatureAccount` não importa outra feature; o `SessionModel` é injetado por `@Environment`; lógica, validação, textos e erros só nos models; uma tela por seção.
- **Regra 4:** zero comentários e zero warnings; Swift Testing com `StubAccount` e `StubTransfer`, sem rede; senhas e e-mails de teste só nos testes.
- **Regra 5:** guias (`GuideSheet`) para confirmar sair, sessão expirada e descartar; erro embaixo do campo, anunciado ao VoiceOver; Reduzir movimento respeitado; layout adaptativo (folha com largura de formulário no iPad e no Mac; teclado do sistema no Vision Pro).
- **Regra 6:** textos em inglês no código e no catálogo de 10 idiomas, com `String(appLocalized:)` nos models; terminologia do TabNews ("tabcoins", "tabcash").
- **TV só lendo (Regra 5; ADR 0004):** a Apple TV não tem formulário de senha, nem criar conta, nem recuperar, nem editar perfil, nem excluir conta; só entra pelo iPhone, lê e sai.
- **Segurança:** o token só vai ao Keychain do aparelho (TBL-002); senha e e-mail digitados ficam só em memória e nunca em log nem em `UserDefaults`.
- **Regra 7:** `scripts/test.sh --affected` durante o trabalho; o pareamento real só numa Apple TV 4K e num iPhone.

## Safeguards

- **Funcional:**
  - E-mail de 7 a 254 caracteres, senha de 8 a 72, nome de usuário de 3 a 30 letras e números e bio de até 5.000 caracteres; o botão de enviar só liga com tudo válido.
  - Falha nunca apaga o que a pessoa digitou.
  - Sair apaga o login local mesmo sem internet e nunca mostra o aviso de sessão expirada.
  - Salvar o perfil nunca envia campo que não mudou, e um perfil sem mudança não gera pedido.
  - Link de outro tipo nunca é enviado ao TabNews.
  - A Apple TV nunca envia `DELETE /sessions`.
  - O iPhone só envia a sessão depois de a pessoa tocar em "Sign In"; um segundo pedido enquanto há um aberto é recusado.
  - O token transferido só é anunciado depois de `GET /user` confirmar a conta.
- **Desempenho:**
  - Pedido de pareamento aguarda no máximo 30 s (`NetworkSessionTransfer.timeout`).
  - Mensagem de transferência de no máximo 4.096 bytes.
  - A prévia da bio espera 300 ms depois da última tecla e o parse corre fora da main actor.
  - Abrir o app com sessão guardada não recarrega o feed.
- **Segurança e privacidade:**
  - A senha e o e-mail digitados não são gravados nem logados; a senha só vive em memória no passo de ativação.
  - A sessão não vai para o iCloud nem para servidor nosso; na Apple TV ela chega do iPhone por conexão local cifrada.
  - O app usa o `PasteButton` do sistema, sem ler a área de transferência por conta própria.
  - O cadastro acontece no site do TabNews, e o app não cria conta por API.
  - Nenhum canvas, teste novo ou texto copia credenciais reais.
- **Integração e compatibilidade:**
  - A versão publicada lê o serviço `tably-session` do `Info.plist` (`NSApplicationServices`), os deep links `tably://account`, `tably://account/sign-in`, `tably://account/sign-up` e `tably://account/recovery`, o Keychain da sessão (TBL-002), as rotas `sessions`, `user`, `users/<usuário>`, `activation`, `email-confirmation` e `recovery` da API, os domínios `tabnews.com.br` e `www.tabnews.com.br` dos links do e-mail e as chaves de texto citadas ("Sign In", "Create Account", "Forgot Password?", "I Have an Activation Link", "Activate Your Account", "Reset Your Password", "Edit Profile", "Delete Account", "Sign Out of TabNews?", "Your Session Ended", "Sign In on Apple TV?", "Sign In with iPhone").
  - Mudar `SessionTransferMessage` (campos `kind`, `token`, `expiresAt`) ou o nome do serviço quebra o pareamento entre versões diferentes do app no iPhone e na Apple TV.
  - Não há **QUEBRA** neste canvas, porque ele descreve o código existente.
- **Fora do escopo:**
  - Corrigir qualquer divergência listada.
  - Formulário de cadastro nativo, login social, troca de senha dentro do editor, excluir a conta por API ou autenticação biométrica.
  - Perfil público e lista de publicações (TBL-004), publicar e comentar (TBL-006), repositório, `SessionStore` e Keychain (TBL-002), Pro (TBL-013).
  - Novas dependências.
