# Arquitetura

O Tably segue a arquitetura padrão dos apps do Rafael (skill `byescaleira-sdd`, `references/architecture.md`): um projeto Xcode fino que abre o banco e entrega a janela ao pacote `TablyKit`, com um target por feature. As features não se importam; navegam pedindo uma `Route` ao `AppShell`. Models `@MainActor @Observable` chegam às telas pelo `Environment`.

## Repositório

```text
tably/
├── Tably.xcworkspace          projeto + pacote; scheme compartilhado TablyKitTests
├── Tably/
│   ├── Tably.xcodeproj        target Tably (pasta sincronizada); scheme Production
│   └── Tably/                 TablyApp.swift, Info.plist, entitlements, Assets, TablyIcon.icon, Localizable.xcstrings
├── TablyKit/                  Package.swift, Sources/<Target>, Tests/<Target>Tests
├── scripts/                     verify, build, lint, format, test, strings, icons, animations, simulator, kit-access
├── ci_scripts/                  Xcode Cloud
├── spdd/                        análises, canvases e revisões (SPDD)
└── docs/                        este arquivo, design-system, constituição, ADRs, backlog, roadmap
```

## Targets

| Target | Responsabilidade | Depende de |
| --- | --- | --- |
| `TablyDomain` | Entidades (`Publication`, `PublicationReference`, `CommentNode`, `Person`, `Account`, `Capability`, `TabcoinTotals`), valores (`Page`, `FeedQuery`, `VoteDirection`), rascunhos (`ComposeTarget`, `LocalDraft`, `SentDraft`, o protocolo `DraftStore` e o `MemoryDraftStore`; `PublicationDraft`, `ProfileChanges`), protocolos de repositório (`PublicationRepository`, `PersonRepository`, `AccountRepository`), `TablyError`, `RemoteFlag`; reexporta o `ByescaleiraFoundation` (`AppLanguage`, `LanguageSetting`, `String(appLocalized:)`, `YearMonth`) | byescaleira-kit |
| `TablyAPI` | Cliente da API do TabNews sem UI: `TabNewsClient`, `Endpoint`, `TabNewsTransport`/`URLSessionTransport`, `TabNewsError`/`TabNewsProblem`, `PageInfo`, `SessionCookie` (spec em `api.md`) | nada |
| `TablyMarkdown` | Leitor de markdown sem UI: `MarkdownParser.parse(_:)` devolve `MarkdownDocument` (blocos, trechos, listas, tabelas, notas de rodapé) no markdown que o TabNews mostra (spec em `markdown.md`); para o editor, `MarkdownHighlighter.spans(in:)` (os trechos do texto-fonte, em posições UTF-8) e `MarkdownShortcut` (os atalhos que inserem a sintaxe) | nada |
| `TablyData` | `TablyDatabase` (os rascunhos em `FileDraftStore`, no Application Support; o acesso ao TabNews: `TabNewsGateway`, `SessionStore` com o token no Keychain, e o cache offline `CacheStore` num banco SwiftData local próprio), repositórios (`CachedPublicationRepository` sobre `TabNewsPublicationRepository`, `TabNewsPersonRepository`, `TabNewsAccountRepository`), `CloudKitFlagSource` e `CloudKitAppReleaseSource` no banco público `iCloud.tably`, e a Biblioteca `LibraryDatabase` (banco SwiftData `TablyLibrary`: lidos, curtidos, qualificados e saldo diário), que sincroniza pelo iCloud privado só com a flag `pro` e só no aparelho, e o Ouvir: `PocketSpeechEngine` (Pocket TTS pelo FluidAudio, modelo por idioma em `Application Support/Voices`, fora do backup) e `BundledVoiceStore` (a voz padrão dentro do app) | Domain, TablyAPI |
| `TablyDesignSystem` | Reexporta `ByescaleiraDesign`, `ByescaleiraAccessibility` e `ByescaleiraPlatform` do byescaleira-kit e guarda só os tokens e peças do Tably ([design-system.md](design-system.md)) | byescaleira-kit |
| `TablyResource` | Prévia do ícone e animações Lottie embutidas (`TablyResourceAnimation`) | nada |
| `FeatureCore` | `SessionModel` (que grava o saldo do dia ao carregar a conta), `LibraryState` (o estado compartilhado da Biblioteca: curtidos, progresso, escopo pedido), `VoiceLibrary` (vozes, o modelo de cada idioma, downloads e a voz escolhida por idioma), navegação (`Route`, `AppSection` com cinco abas e a Busca em `.search`, `TablyNavigation`, `\.open`, `\.close`, o botão de escrever `WriteMenu`), `FeatureFlag`/`FeatureFlags`, a linha de publicação (`PublicationRow`, `PublicationLink`), `EmptySectionView`, `RetryButton`, `PublicationSummary`, `TabNewsLink`, leitor de markdown (`MarkdownView`) e o estilo do markdown-fonte no editor (`MarkdownSource`), editor (`EditorStatus`, `editorLifecycle`, `MarkdownEditorState`), `TablyAnimationView` | Domain, DesignSystem, Resource, `ByescaleiraUI` e `ByescaleiraAnimation` (reexporta o `ByescaleiraUI`: guias, estado vazio, editor, `errorAlert`, cores retrô) |
| `FeatureHome` | O painel do Início (`HomeModel`/`HomeScreen`: saldo e variação, continuar lendo, destaques, evolução em barras, qualificações, curtidos e, no Pro, "Para você") | Domain, DesignSystem, FeatureCore, Swift Charts |
| `FeatureFeed` | A aba Feed (Relevantes e Recentes) e o perfil público (`FeedModel`, `PersonModel`) | Domain, DesignSystem, TablyMarkdown, FeatureCore |
| `FeatureLibrary` | A aba Biblioteca (`LibraryModel`/`LibraryScreen`: curtidos, lidos e qualificados) | Domain, DesignSystem, FeatureCore |
| `FeatureListen` | Ouvir posts: a tela de vozes (`VoicesModel`/`VoicesScreen`: baixar o modelo do idioma, prévia gerada no aparelho, escolher, remover o download); o player chega na 7c.4b | Domain, DesignSystem, FeatureCore |
| `FeatureContent` | O post, com cabeçalho, corpo em markdown e a árvore de comentários (`ContentModel`), qualificar (`ContentModel+Votes`, `VoteControl`), responder, editar e excluir o que é seu (`+Replies`, `+Ownership`) e traduzir (`+Translation`) | Domain, DesignSystem, TablyMarkdown, FeatureCore |
| `FeatureCompose` | A folha de escrever (`ComposeModel`/`ComposeScreen`: resposta, post novo, edição, markdown que se formata enquanto a pessoa digita, atalhos de Markdown, rascunho local por conta e rascunho no TabNews), a lista de rascunhos no TabNews (`DraftsModel`/`DraftsScreen`) e a tela Rascunhos (`PublishModel`/`PublishScreen`, rota `drafts`) | Domain, DesignSystem, TablyMarkdown, FeatureCore |
| `FeatureAccount` | A conta do TabNews no topo da aba Ajustes: convite, entrar, sair, o guia de criar conta no site do TabNews, ativar colando o link do e-mail, recuperar a senha, editar o perfil e pedir a exclusão (`AccountModel`, `SignInModel`, `SignUpModel`, `ActivationModel`, `RecoveryModel`, `ProfileEditorModel`); o perfil próprio é o `PersonScreen`, composto pelo `AppShell` | Domain, DesignSystem, TablyMarkdown, FeatureCore |
| `FeatureGuides` | `GuideScreen` e páginas dos tutoriais | Domain, DesignSystem, FeatureCore |
| `FeatureSearch` | A aba Busca (`SearchScreen`), por enquanto o estado vazio "Search Is Coming" | Domain, DesignSystem, FeatureCore |
| `FeatureSettings` | Ajustes: Aparência (tema, cor de destaque), Idioma, Guias, Sobre, Desenvolvedor (flags) | Domain, DesignSystem, Resource, FeatureCore |
| `AppShell` | `TablyWindow`, `MainScreen`, `SectionStack`, `SectionScreen`, `RouteScreen`, `InspectorScreen`, `SplashScreen`/`LaunchProgress`, `DeepLinks`, `TablyServices` | todas as features |

O exemplo `Item` do template saiu na fase 5 (21/10/2026): o Início é o feed do TabNews e não há dado do usuário guardado no aparelho além do cache offline e da sessão.

## Plataformas

iOS, iPadOS, macOS, tvOS e visionOS 27 com o mesmo código (`SUPPORTED_PLATFORMS` com `appletvos appletvsimulator`, `TARGETED_DEVICE_FAMILY = "1,2,3,7"`). O tvOS não vem do template; os desvios dele ficam só onde a API não existe na Apple TV:

| Onde | No tvOS |
| --- | --- |
| `ShapeStyle+Grouped`, `FixedToolbarSpacer`, `DismissKeyboardOnScroll`, `WhatsNewScreen` | Mesmo ramo do visionOS: fundo do sistema, sem espaçador fixo, sem teclado na rolagem, título sem subtítulo |
| `RowActions` | Sem deslizar; as mesmas ações já estão no menu de contexto que toda linha tem (pressionar e segurar) |
| `GuideSheet` | Sem `presentationDetents` e com o fundo de folha do sistema, como no visionOS |
| `routeInspector`, `InspectorScreen` | Folha no lugar do inspector, como no visionOS |
| `MonthPicker` | Só os botões de ano, sem o gesto de arrastar |
| `UpdateRequiredScreen`, Sobre | Sem compartilhar; "Rate Tably" só com o link da loja |
| `AppPlatform` | Caso `tvos`, com política própria de versão no CloudKit e no admin |
| Ícone | `TablyTVIcon.brandassets` (ícone em camadas e Top Shelf) e `TablyVisionIcon.solidimagestack` (fundo, meio e frente) gerados do `TablyIcon.icon` por `scripts/tv-icons.swift`, chamado no fim de `scripts/icons.sh`; `ASSETCATALOG_COMPILER_APPICON_NAME[sdk=appletv*] = TablyTVIcon` e `[sdk=xros*]`/`[sdk=xrsimulator*] = TablyVisionIcon` |

## Links

| Link | Abre |
| --- | --- |
| `tably://home` | Início |
| `tably://feed` | Feed |
| `tably://publish` | Rascunhos sobre o Início (na Apple TV, o Início) |
| `tably://search` | Busca |
| `tably://library` | Biblioteca |
| `tably://account` | Aba Ajustes |
| `tably://account/sign-in` | Folha de entrar |
| `tably://account/sign-up` | Guia de criar conta no site do TabNews (na TV, Ajustes) |
| `tably://account/recovery` | Folha de recuperar a senha |
| `tably://<usuário>` | Perfil público |
| `tably://<usuário>/<slug>` | Post ou comentário |
| `tably://settings` | Aba Ajustes |

## Receita: nova feature

Siga `references/architecture.md › Receita: adicionar uma feature` da skill `byescaleira-sdd`: domínio, dados, target `Feature<Nome>` com model e telas, `Package.swift`, `Route`/`AppSection`, flag se não estiver pronta, testes e `TestableReference` no scheme `TablyKitTests`, textos nos 10 idiomas, `docs/decisions.md`.

## byescaleira-kit

O `TablyKit` depende do pacote `byescaleira` (repositório privado `byescaleira/byescaleira-kit`) por revisão até a versão `0.6.0` existir, depois por versão ([ADR 0011](adr/0011-byescaleira-kit.md)). Os scripts carregam `scripts/kit-access.sh`, que passa a conta `byescaleira` do `gh` só no ambiente do comando (o `~/.netrc` da máquina é de outra conta) e usa `-scmProvider system` no `xcodebuild`. O Xcode Cloud precisa de acesso ao repositório do kit no App Store Connect. Atualizar o kit é trocar a revisão ou a versão no `TablyKit/Package.swift`, resolver (`xcodebuild -resolvePackageDependencies`) e passar `scripts/verify.sh --full`.
