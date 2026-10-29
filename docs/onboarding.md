# Guias e primeira abertura (histórico)

Congelada em 29/10/2026; a verdade atual está em [`spdd/prompt/TBL-010-202610291859-[Codify]-onboarding-and-guides-first-launch.md`](../spdd/prompt/TBL-010-202610291859-[Codify]-onboarding-and-guides-first-launch.md).

A fase 9 do [roadmap.md](roadmap.md): a abertura com carregamento real, o onboarding que explica o TabNews, os tabcoins e o tabcash para quem chega, os guias do Tably no hub de Ajustes, os estados vazios e de erro com Lottie e as dicas do TipKit. Segue `onboarding-and-guides.md` do apple-sdd. As decisões ficam em [decisions.md](decisions.md); o que sobrar, em [backlog.md](backlog.md).

## Objetivo

Quem abre o Tably pela primeira vez entende em menos de um minuto o que é o TabNews, que dá para ler sem conta e o que são tabcoins e tabcash. Depois disso, cada parte do app tem um guia curto no hub, os estados vazios convidam a agir e os erros dizem o que aconteceu e como sair.

## Etapas

| Etapa | Entrega |
| --- | --- |
| 9.1 | **Abertura e onboarding:** a splash espera as cargas reais; o onboarding abre depois dela, uma vez |
| 9.2 | **Guias do Tably:** o catálogo, as páginas, o progresso e o hub com "x of y" e "Next for you" |
| 9.3 | **Estados vazios e de erro:** erro com Lottie (offline e falha), vazio com exemplo ou seção animada com convite |
| 9.4 | **Dicas (TipKit):** curtir, ouvir e qualificar, no máximo uma por dia |
| 9.5 | **Novidades e animações:** a nota da 1.0 com o que o app faz hoje e as animações novas |

## 9.1 Abertura e onboarding

### Splash

O `LaunchProgress` ganha uma etapa por carga real:

| Etapa | Status | Termina quando |
| --- | --- | --- |
| `database` | "Preparing your data" | O banco abre (`TablyWindow` pronto) |
| `session` | "Checking your account" | A sessão salva é lida (`SessionModel.isRestored`) |
| `library` | "Loading your library" | Curtidos, lidos, ocultos e bloqueios carregam (`LibraryState.isReady`) |

A conta da rede (saldo, perfil) e o feed não seguram a splash: o Início já mostra o carregamento de cada seção. O resto não muda: 0,6 s depois de tudo, fade de 0,4 s, e no máximo 8 s.

O erro de abertura do banco troca o `ContentUnavailableView` do sistema pelo `AnimatedEmptyStateView` com a animação `trouble` e o botão "Try Again".

### Onboarding

- **Quando:** na primeira abertura, só depois que a splash some (`launch.isDismissed`), uma vez por aparelho (`tably.onboarding.done` no `UserDefaults`). Em Debug, Ajustes › Desenvolvedor › "Show Welcome" reabre.
- **Onde:** `OnboardingScreen` no `FeatureGuides`, apresentada pela `MainScreen` numa `GuideSheet` com `.interactiveDismissDisabled()`. O estado (`OnboardingModel`) fica no `FeatureCore`, porque a `MainScreen` decide quando abrir e Ajustes reabre.
- **Sem permissões e sem conta obrigatória:** ler não pede nada.

| Passo | Animação | Título | Texto | Botões |
| --- | --- | --- | --- | --- |
| `welcome` | `launch` | "Welcome to Tably" | "Read TabNews, the community for tech and programming, right away. No account needed." | "Get Started" |
| `tabcoins` | `tabcoins` | "Tabcoins" | "Every post and comment has tabcoins, the score the community gives it. Yours grow when people rate what you publish." | "Continue", voltar |
| `tabcash` | `tabcash` | "Tabcash" | "Rating someone else's post or comment costs you 2 tabcoins and earns you 1 tabcash. The author gains or loses 1 tabcoin." | "Continue", voltar |
| `ready` | `done` | "You're Ready" | "Sign in to rate, comment and publish, or start reading now. You can sign in anytime from Settings." | "Start Reading"; secundário "Sign In" (fora da Apple TV e só sem conta), voltar |

Na Apple TV, sem conta, o texto vira "Start reading now. Rating, commenting and publishing happen on iPhone, iPad and Mac." "Sign In" fecha o onboarding, leva para a aba Ajustes e abre a entrada. Com conta já salva, o último passo diz "You're signed in, so you can rate, comment and publish." e só tem "Start Reading". Os valores de tabcoins e tabcash vêm do código oficial (`balance.rateContent`, já registrado na fase 7).

## 9.2 Guias do Tably

### Catálogo

Os ids são estáveis: `tour`, `appearance` e `privacy` continuam, com as páginas reescritas.

| Guia | Categoria | Título | Subtítulo | Animação | Min | Onde aparece |
| --- | --- | --- | --- | --- | --- | --- |
| `tour` | Start Here | "Meet Tably" | "The five tabs and what each one does" | `launch` | 2 | Todas |
| `tabcoins` | Start Here | "Tabcoins and Tabcash" | "How the community scores posts" | `tabcoins` | 2 | Todas |
| `library` | Reading | "Your Library" | "Liked, read and rated posts, even offline" | `posts` | 1 | Todas |
| `translate` | Reading | "Read in Your Language" | "Translate posts and comments on device" | `conversation` | 1 | Fora da Apple TV, com a flag `translation` |
| `listen` | Reading | "Listen to Posts" | "Hear posts and comments with a voice" | `voices` | 2 | Fora da Apple TV, com as flags `pro` e `voices` |
| `participate` | Joining In | "Rate and Comment" | "Join the conversation on TabNews" | `account` | 2 | Fora da Apple TV |
| `publish` | Joining In | "Write a Post" | "Drafts on this device, then TabNews" | `editor` | 2 | Fora da Apple TV |
| `safety` | Joining In | "Hide and Block" | "Keep out what you don't want to see" | `block` | 1 | Todas |
| `appearance` | Personalize | "Make It Yours" | "Theme, accent color and language" | `editor` | 1 | Todas |
| `privacy` | Data and Privacy | "Privacy" | "Where your data lives" | `privacy` | 1 | Todas |

- `Guide.isAvailable(flags:)` decide o que aparece; o hub e o "próximo" só contam os disponíveis.
- **Páginas** em `Tutorial+Start`, `Tutorial+Reading`, `Tutorial+Joining` e `Tutorial+Data`, cada uma com título, texto e até ~3 linhas de `GuideSteps`, com frases do Tably (os nomes das abas, "Hide Post", "Block @username", "Read Comments").

### Progresso

- **`GuideProgress`** (`FeatureCore`, `@MainActor @Observable`) guarda os ids concluídos em `tably.guides.done` e expõe `isDone`, `complete`, `doneCount`, `total`, `fraction`, `remainingMinutes`, `next` e `doneCount(in:)`, sempre sobre os guias disponíveis.
- **Concluir** é tocar "Done" na última página. "Skip" não conta.
- O Tably não tem XP: a conclusão só alimenta o hub.

### Hub (Ajustes › Guias)

1. **Progresso:** "3 of 10 guides done", os minutos que faltam e uma barra linear. Nunca porcentagem.
2. **Next for you:** a animação, o título e o subtítulo do próximo guia não concluído e o botão "Start · 2 min". Com tudo concluído, a animação `done`, "Every guide done" e "Come back whenever you want a refresher."
3. **Uma seção por categoria** com "feitos/total", e o cartão de cada guia com miniatura parada, título, subtítulo, duração e um check oliva quando concluído (VoiceOver: "Done").

## 9.3 Estados vazios e de erro

- **Erro em tela cheia** (Feed, post, perfil, editor, abertura): `FailureStateView`, sobre o `AnimatedEmptyStateView`, com a animação `offline` quando a causa é `TablyError.offline` e `trouble` nos outros casos, título, a mensagem do erro e "Try Again". O vazio em tela cheia continua com o exemplo preenchido.
- **Erro dentro de uma lista** (seções do Início, conta, comentários, rodapé do feed e do perfil): `FailureRow`, um componente só, com título, mensagem e `RetryButton`, no lugar dos `VStack` repetidos.
- **Seções vazias** (`EmptySectionView`) ganham uma frase opcional que convida a agir:

| Lugar | Hoje | Depois |
| --- | --- | --- |
| Comentários | "No comments yet" | + "Be the first to share what you think." |
| Rascunhos › On TabNews | Só um texto | Seção com a animação `posts`, "Nothing on TabNews yet" e "Posts you publish show up here." |
| Início › Destaques vazio | Só o cabeçalho | Seção com a animação `posts` e "No highlights right now" |
| Início sem conta | Linha-convite | + o botão "What Are Tabcoins?", que abre o guia `tabcoins` |

## 9.4 Dicas (TipKit)

- **`TablyTips`** (`FeatureCore`) com o evento `postOpened` (doado pelo `ContentModel` quando o post abre), `configure(cloudContainer:)` no `init` do app (`iCloud.tably` no aparelho, `nil` no simulador), `.displayFrequency(.daily)` e "Show All Tips on Next Launch" em Ajustes › Desenvolvedor. Os testes de interface passam `-tably.tips.hidden YES`, que esconde todas.
- **Dicas** (no `FeatureContent`, fora da Apple TV):

| Dica | Onde | Regra | Some quando |
| --- | --- | --- | --- |
| `LikeTip`: "Like to Keep It" / "Liked posts stay in Library, ready to read offline." | Popover no coração da barra | `postOpened` ≥ 2 | A pessoa curte |
| `RateTip`: "Rate with Tabcoins" / "Rate up or down to tell the community what helps. Each rating costs you 2 tabcoins." + "Learn More" (guia `tabcoins`) | Abaixo das ações do post | `postOpened` ≥ 3 e com conta | A pessoa qualifica |
| `ListenTip`: "Listen to This Post" / "Hear the post and its comments while you do something else." | Popover nos fones | `postOpened` ≥ 4 | A pessoa toca Ouvir |

## 9.5 Novidades e animações

- **Novidades da 1.0** com o que existe hoje: ler o TabNews, a conta e participar (tabcoins e tabcash), Início, Biblioteca, traduzir, ocultar e bloquear, guias e dez idiomas. Ouvir entra quando a flag sair (fase 11).
- **Animações novas** em `scripts/animations.py`: `tabcoins` (▲ e ▼ com o placar subindo), `tabcash` (a troca de 2 tabcoins por 1 tabcash), `offline` (nuvem e wi-fi cortado), `trouble` (aviso com a seta de tentar de novo) e `block` (a mão levantada, também na folha de bloquear, item do backlog da fase 8). `widgets` e `backup`, sobras do template sem uso, saem.

## Testes

- Swift Testing: `LaunchProgressTests` (etapas e status), `OnboardingModelTests` (passos, voltar, concluir, conta salva), `GuideProgressTests` (disponíveis por flag e plataforma, próximo, contagem, minutos), `GuideCatalogTests` (todo guia tem página, título e animação) e `FailureTextTests` (offline e falha). O TipKit não roda em teste de unidade: as dicas ficam na verificação visual.
- Interface: `OnboardingTests` (abre na primeira vez, passa os quatro passos e não volta na segunda abertura) e `GuidesTests` (hub com progresso, concluir um guia muda "x of y"), com capturas no claro e no escuro em AX3.

## Fora desta fase

- Guia interativo com os números da pessoa (o saldo real no guia de tabcoins).
- Sincronizar o progresso dos guias pelo iCloud.
- Apple TV: o onboarding mostra os três primeiros passos e "Start Reading"; o desenho de TV vem na fase 10.
