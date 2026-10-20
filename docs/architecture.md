# Arquitetura

O Tably segue a arquitetura padrão dos apps do Rafael (skill `apple-sdd`, `references/architecture.md`): um projeto Xcode fino que abre o banco e entrega a janela ao pacote `TablyKit`, com um target por feature. As features não se importam; navegam pedindo uma `Route` ao `AppShell`. Models `@MainActor @Observable` chegam às telas pelo `Environment`.

## Repositório

```text
tably/
├── Tably.xcworkspace          projeto + pacote; scheme compartilhado TablyKitTests
├── Tably/
│   ├── Tably.xcodeproj        target Tably (pasta sincronizada); scheme Production
│   └── Tably/                 TablyApp.swift, Info.plist, entitlements, Assets, TablyIcon.icon, Localizable.xcstrings
├── TablyKit/                  Package.swift, Sources/<Target>, Tests/<Target>Tests
├── scripts/                     build, lint, format, test, strings, icons, animations, simulator
├── ci_scripts/                  Xcode Cloud
└── docs/                        este arquivo, design-system, decisions, backlog, roadmap
```

## Targets

| Target | Responsabilidade | Depende de |
| --- | --- | --- |
| `TablyDomain` | Entidades (`Item`), valores (`YearMonth`), protocolos de repositório, `TablyError`, `AppLanguage`/`String(appLocalized:)`, `RemoteFlag` | nada |
| `TablyData` | `TablyDatabase` (SwiftData + CloudKit `iCloud.tably`), `TablyStore` (`@ModelActor`), entidades `@Model`, schema versionado, repositórios, `CloudKitFlagSource` | Domain |
| `TablyDesignSystem` | Tokens, estilos, modifiers, layouts e componentes sem regra de negócio | nada |
| `TablyResource` | Prévia do ícone e animações Lottie embutidas (`TablyResourceAnimation`) | nada |
| `FeatureCore` | `SessionModel`, navegação (`Route`, `AppSection`, `TablyNavigation`, `\.open`, `\.close`), `FeatureFlag`/`FeatureFlags`, guias (`Guide*`), `EmptyStateView`, `MonthPicker`, editor (`EditorStatus`, `EditorActions`, `editorLifecycle`), `errorAlert`, cores retrô, `TablyAnimationView` | Domain, DesignSystem, Resource, Lottie |
| `FeatureHome` | Início: herói, lista e estado vazio; editor de exemplo (`ItemEditorModel`) | Domain, DesignSystem, FeatureCore |
| `FeatureGuides` | `GuideScreen` e páginas dos tutoriais | Domain, DesignSystem, FeatureCore |
| `FeatureSettings` | Ajustes: Aparência (tema, cor de destaque), Idioma, Guias, Sobre, Desenvolvedor (flags) | Domain, DesignSystem, Resource, FeatureCore |
| `AppShell` | `TablyWindow`, `MainScreen`, `SectionStack`, `SectionScreen`, `RouteScreen`, `InspectorScreen`, `SplashScreen`/`LaunchProgress`, `DeepLinks`, `TablyServices` | todas as features |

`Item` é o exemplo vertical que nasce com o template (domínio → dados → feature → testes). Renomeie para a primeira entidade real ou remova quando ela existir.

## Links

| Link | Abre |
| --- | --- |
| `tably://home` | Início |
| `tably://items/new` | Editor de item novo |
| `tably://items/<id>` | Editor do item |
| `tably://settings` | Ajustes |

## Receita: nova feature

Siga `references/architecture.md › Receita: adicionar uma feature` da skill `apple-sdd`: domínio, dados, target `Feature<Nome>` com model e telas, `Package.swift`, `Route`/`AppSection`, flag se não estiver pronta, testes e `TestableReference` no scheme `TablyKitTests`, textos nos 10 idiomas, `docs/decisions.md`.
