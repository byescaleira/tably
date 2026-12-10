# TabNews account (`FeatureAccount`) (history)

Frozen on 2026-10-29; the current truth is in [`spdd/prompt/TBL-005-202610291906-[Codify]-account-sign-in-and-profile.md`](../spdd/prompt/TBL-005-202610291906-[Codify]-account-sign-in-and-profile.md).

Phase 6 of the [roadmap.md](roadmap.md): sign in, create an account, activate, recover the password, edit the profile, sign out and handle the expiring session, in the **Você** tab. It uses the `AccountRepository` from [data.md](data.md) (phase 3), which already talks to TabNews's session, activation and recovery routes ([research/tabnews-api.md](research/tabnews-api.md)). Rating, commenting and publishing are left for phase 7. The decisions are in [decisions.md](decisions.md) and the open items in [backlog.md](backlog.md).

## Principles

- **Reading never asks for an account.** The feed, posts and profiles stay open to anyone not signed in; the account only shows up when the person goes to the Você tab or, in phase 7, tries to take part.
- **Everything the site does with the account, the app does.** Sign in, activate, change the password, edit name, bio, e-mail and notifications. Creating the account happens on TabNews's sign-up page, opened inside the app, because TabNews asks for a human check there (see [decisions.md](decisions.md), 2026-10-24). None of this is Pro.
- **The TabNews e-mail ends in the app.** The activation, new-password and e-mail-change links point to `tabnews.com.br`, which the app cannot capture; the person pastes the link into the app (**Colar** button, no permission alert) and the app finishes through the API. Whoever opens the link in the browser finishes on the site and comes back to sign in (user's decision).
- **The session stays only in the device's Keychain.** The TabNews token never goes to iCloud or to a server of ours; on Apple TV it arrives from the iPhone over an encrypted local connection.
- **A failure does not erase what was typed.** A network error, wrong password or taken name appear under the right field, with the text kept.

## Where it lives

| Target | What lives in it |
| --- | --- |
| `TablyDomain` | `Account`, `SessionState`, `ProfileChanges`, `AccountRepository` (ready since phase 3); `EmailLink` (new): recognizes a pasted link or token and says whether it is activation, new password or e-mail change |
| `TablyData` | `TabNewsAccountRepository` and `SessionStore` (ready); `SessionTransfer` (new, step 6.5): sending and receiving the token between the iPhone and the Apple TV |
| `FeatureAccount` (new) | `AccountModel` (account state in the tab), `SignInModel`, `SignUpModel`, `RecoveryModel`, `ProfileEditorModel` and the screens of each |
| `FeatureCore` | `SessionModel` now follows `sessionStates()` and the current account; `AppSection.account` (Você tab); `Route.signIn`, `Route.signUp`, `Route.recovery`, `Route.editProfile` |
| `AppShell` | The Você tab between Início and Ajustes; when there is an account, it shows the own profile with `PersonScreen`'s `FeatureFeed` (`AppShell` composes, `FeatureAccount` does not import `FeatureFeed`); the expired-session alert; the deep links `tably://account` and `tably://account/sign-in` |

`FeatureAccount` depends on `TablyDomain`, `TablyDesignSystem` and `FeatureCore`.

## Mechanics and rules

### Você tab

| State | What shows |
| --- | --- |
| No account | Empty state with the account animation, "Participe do TabNews", "Qualifique, comente e publique com a sua conta." and the buttons **Entrar** (main) and **Criar conta** |
| With account | The own profile (hero, bio, Publicações and Comentários, same as the public profile) with **Editar perfil** in the bar and a menu with **Sair** and **Excluir conta** |
| Loading the account | The profile with the sample values and `.loading` |
| Account offline | The profile from the account cache (last `currentAccount()` kept in memory) or the error with **Tentar de novo** |

- **Sair** asks for confirmation in a guide ("Sair do TabNews neste aparelho?"), calls `DELETE /sessions` and clears the Keychain even if the network fails.
- **Excluir conta**: the API has no route for this. A guide explains that the request goes by e-mail to the TabNews team and opens Mail with the recipient, subject ("Excluir minha conta do TabNews") and username filled in. Required by store guideline 5.1.1(v), as in the brief.

### Sign in

- Fields: e-mail (`.textContentType(.username)`, e-mail keyboard, no autocorrection) and password (`.password`), with **Entrar** and the links **Esqueci a senha** and **Criar conta**.
- Local validation before sending: e-mail between 7 and 254 characters with `@`, password between 8 and 72. The button stays disabled until it holds.
- Responses:

| TabNews response | What the person sees |
| --- | --- |
| 201 | Closes the screen, the Você tab shows the profile, and the feed reloads (`SessionModel.generation`) |
| 401 `DATA_MISMATCH` (`invalidCredentials`) | "E-mail ou senha incorretos." under the password |
| 403 `USER_NOT_ACTIVATED` (`accountNotActivated`) | The activation step: "Sua conta ainda não foi ativada. Enviamos um novo link para o seu e-mail." with the field to paste the link |
| 429 | "Muitas tentativas. Espere um pouco e tente de novo." |
| No network | The reason and the typed text kept |

### Create account

- TabNews protects `POST /api/v1/users` with Cloudflare's challenge (the "verify you are human" box), which only a browser passes. That is why the app has no sign-up form: **Criar conta** opens a guide in the global sheet (`Route.signUp`).
- The guide: title "Crie sua conta no TabNews", the reason in one sentence, the account animation and three steps (`GuideSteps`): sign up on the site and confirm being human, open the activation link from the e-mail, come back and sign in with the same e-mail and password. Below, the notice that creating the account accepts TabNews's terms of use and the **Ler os termos de uso** link on its own line, with a 44 pt target (opens in the same browser as the app).
- **Continuar no TabNews** (main) opens `https://www.tabnews.com.br/cadastro` in the in-app browser (`onOpenURL(prefersInApp: true)`, the system Safari in a sheet on iPhone, iPad and Vision Pro); on the Mac, the default browser. The sheet stays open for the return.
- **Entrar** (secondary, 44 pt target) swaps the sheet for the sign-in screen. On the Mac and on iPad with a keyboard, Return opens the sign-up and Esc closes the sheet. An account not yet activated lands on the activation step there (403 `USER_NOT_ACTIVATED`), which resends the link and accepts pasting it.
- On Apple TV there is no sign-up: the deep link `tably://account/sign-up` leads to the Ajustes tab, and the sign-in screen does not show Criar conta.

### Pasting the e-mail link

- `EmailLink` accepts the whole link (`https://www.tabnews.com.br/cadastro/ativar/<uuid>`, `/cadastro/recuperar/<uuid>`, `/perfil/confirmar-email/<uuid>`, with or without `www`) or just the UUID code. Anything else shows "Este não é um link do TabNews."
- Activation: `PATCH /activation`, then `POST /sessions` with the e-mail and password kept on the screen; without them (link pasted after closing the app), it goes to Entrar with a confirmation "Conta ativada. Entre para continuar."
- Expired or used link (404 `token_id`): "Este link venceu. Peça outro." with the button that resends (signing in again resends the activation; recovering asks for another link).
- The button is the system `PasteButton`, which does not open the clipboard permission alert; the field also accepts typing or pasting by hand.

### Recover the password

1. **Ask:** e-mail, **Enviar link**. The response is always the same because of the protection against enumeration: "Se houver uma conta com esse e-mail, o link chega em instantes e vale por 15 minutos."
2. **Paste the link** (same paste screen).
3. **New password** (8 to 72, `.newPassword`): `PATCH /recovery`. TabNews ends all sessions; the app signs in again with the e-mail from step 1 and the new password.

### Edit profile

- Fields: username, bio in markdown (up to 5000 characters, with a counter and the `MarkdownView` preview), e-mail and "Receber notificações por e-mail" (`notifications`).
- **Salvar** only sends what changed (`ProfileChanges`). A taken name stays in the field. Changing the e-mail does not take effect at once: "Enviamos um link para <novo e-mail> para confirmar a troca." with the paste-the-link step (`PATCH /email-confirmation`). An e-mail already in use is ignored by TabNews without an error; the app says "Se o e-mail não chegar, ele pode já estar em uso."
- The password does not change here (TabNews discards the field); the form has the **Trocar a senha** link, which opens recovery with the account's e-mail.
- Leaving without saving with changes asks "Descartar as alterações?".

### Expired session

- When a protected call returns 401, `SessionStore` clears the token and announces `signedOut`. If the person had not asked to sign out, the alert "Sua sessão terminou. Entre de novo para continuar." appears with **Entrar** and **Agora não**; the feed reloads as a visitor.
- Whoever recovers the password on another device also lands here, because TabNews ends all sessions.
- On Apple TV the text is "Entre de novo com o seu iPhone. Dá para continuar lendo sem conta.", and **Entrar** only leads to the Você tab, where **Entrar com o iPhone** is (the TV does not show the password form, not even through a deep link).

### Apple TV: sign in through the iPhone (user's decision)

- On the TV, the Você tab without an account shows **Entrar com o iPhone** and the text "Abra o Tably no iPhone ou iPad com a sua conta do TabNews."
- The button opens DeviceDiscoveryUI's `DevicePicker` with the `tably-session` service (`NSApplicationServices`). The person chooses the iPhone; the system opens Tably on it and asks to authorize the pairing.
- On the iPhone, Tably listens with `NWListener` (`.applicationService(name: "tably-session")`) and shows "Entrar na Apple TV como <usuário>?" with **Entrar** and **Cancelar**. On confirming, it sends the token over the system's encrypted connection; the TV checks with `GET /user` before announcing the session, and only then keeps it for good in the Keychain. If the check fails, the token goes away without an expired-session notice (with no network, the TV says it is offline).
- **Timings and give-ups:** the TV waits for the answer for up to 30 s; past that, or if the connection drops, it cancels the connection and shows the error. On the iPhone, the guide closes by itself when the TV gives up, when 30 s pass or when the request is answered in another window.
- With no account on the iPhone, it answers "Entre no Tably neste iPhone primeiro." and the TV shows the same text.
- **The TV uses the same session as the iPhone.** Signing out on the TV only deletes the TV's token (no `DELETE /sessions`, which would end the iPhone's too); signing out on the iPhone ends the session and the TV falls into expired session.
- Creating an account and recovering the password on the TV show "Faça isso no iPhone, iPad ou Mac." (the TV has no browser for the sign-up on the site).
- Apple's requirements: Apple TV 4K, universal purchase with the same bundle id (already the case) and only one connection at a time.

### Other platforms

- **iPad and Mac:** the sign-in and recovery screens open in a sheet (`.sheet`) with `.formStyle(.grouped)` and form width, and the create-account guide in the same sheet, with reading width; edit profile opens alongside, like the post.
- **Vision Pro:** same as the iPad, with the system keyboard.

## Build

1. **Domain:** `EmailLink` (recognizing the link and the code) and the field validation rules (`AccountRules`: limits for e-mail, password, name and bio); tests `EmailLinkTests` and `AccountRulesTests` in `TablyDomainTests`.
2. **Data:** `TabNewsAccountRepository` already covers the routes; new tests only if some response case is missing. Step 6.5: `SessionTransfer` with `Codable` messages over `NWConnection`, tested with a pair of fake local connections.
3. **Feature:** each model with the logic, the texts and the per-field errors; the view only draws. Model tests with the fake `AccountRepository` (responses for each row of the tables above).
4. **Integrations:** `SessionModel` in `FeatureCore` becomes the single source of the account state for all tabs; `generation` keeps reloading the feed.
5. **Texts:** keys in English in `Localizable.xcstrings`, with the 9 translations; TabNews terminology ("tabcoins", "tabcash", "publicação").
6. **UI tests:** sign in with a wrong password (no real account), the create-account guide up to Entrar (without opening the site), recovery up to the paste-the-link step, and the no-account state of the Você tab. Really signing in stays outside the automatic suite (there is no TabNews test environment or test account of ours).

## What stays with you

- Create or choose a TabNews account for the manual check of signing in, signing out, editing the profile and changing the e-mail (the app does not keep passwords in project files).
- Confirm the address for the account deletion request (today `contato@tabnews.com.br`, to confirm with the TabNews team).
- Test signing in through the iPhone on a real Apple TV 4K: the TV simulator does not do the DeviceDiscoveryUI pairing.

## Steps

| Step | Delivery |
| --- | --- |
| 6.1 | Você tab without an account, Entrar (validation, per-field errors, account not activated), `SessionModel` following the session, Sair and the expired-session alert — done on 2026-10-21 |
| 6.2 | Create account, the paste-the-link step (`EmailLink`, `PasteButton`), activation with automatic sign-in and the path through the site — done on 2026-10-22; on 2026-10-24 the sign-up form became the guide that opens the site's sign-up (Cloudflare challenge) |
| 6.3 | Recover the password: ask for the link, paste, new password and sign in again — done on 2026-10-22 |
| 6.4 | Você tab with an account: own profile, Editar perfil (name, bio with preview, e-mail with confirmation, notifications) and Excluir conta by e-mail — done on 2026-10-22 |
| 6.5 | Apple TV: sign in through the iPhone with DeviceDiscoveryUI and sign out only on the TV; check on iPad, Mac and Vision Pro — done on 2026-10-22 |
| 6.6 | Translate posts and comments into the app's language with the Translation framework (separate spec in [translation.md](translation.md)) — done on 2026-10-22 |
