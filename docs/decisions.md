# Decisões

Registro das decisões que moldam o código, em ordem. Cada entrada diz o que foi decidido e por quê; o detalhe de implementação está no código e no histórico do git.

## 20/10/2026: criação do Tably

- **Estrutura do template `apple-sdd`.** Projeto Xcode fino com pasta sincronizada, pacote `TablyKit` com um target por feature (`FeatureHome`, `FeatureGuides`, `FeatureSettings`), `FeatureCore` para o compartilhado e `AppShell` como único ponto que conhece todas. É a forma do Cashly, para que cada app novo saia igual.
- **iOS, iPadOS, macOS e visionOS 27** com o mesmo código, Swift 6 e `ENABLE_DEBUG_DYLIB = NO` (App Intents registram em Debug).
- **Dados em SwiftData com CloudKit** no container `iCloud.tably`, desligado no simulador; App Group `group.com.byescaleira`.
- **Design system completo** copiado do Cashly, com tokens obrigatórios pelo lint; nada de anéis circulares, toolbar sem `.fill`, `.fontDesign(.rounded)`.
- **Dez idiomas** (en, pt-BR, es, de, fr, it, ja, ko, zh-Hans, ru) num catálogo único, todos traduzidos.
- **`Item` como exemplo vertical** (domínio, dados, Início, editor e testes) para mostrar o caminho completo; é substituído pela primeira entidade real.
- **Sem widget, assinatura ou onboarding no início.** Entram quando o produto pedir, seguindo as referências da skill (`platform-integrations.md`, `monetization.md`, `onboarding-and-guides.md`).
- **Pronto para a loja desde o início.** Atualização obrigatória (`AppRelease` no banco público do CloudKit, `AppUpdateModel`, `UpdateHoldModel`, tela de bloqueio com Atualizar e Exportar dados, cache `app-release.json`; ver `force-update.md`), novidades em Ajustes › Sobre (`ReleaseNote`, `WhatsNewScreen`), modo vitrine `-tably.developer.showcase YES` só em Debug, inicializador do schema do CloudKit (`-TablyInitializeCloudSchema`, só no aparelho) e o atalho "New Item" com as frases em `AppShortcuts.xcstrings`.
- **Loja preparada, sem código de assinatura.** `Tably.storekit` com o grupo "Tably Pro" (mensal e anual, anual no nível 1, 7 dias grátis) ligado ao scheme `Production`; scheme `Sandbox` sem ele; alvo `TablyStoreTests` hospedado pelo app, com o plano `StoreKit`, conferindo o catálogo (`scripts/store-test.sh`). O `FeatureStore` entra seguindo `monetization.md`.
- **Testes de interface em XCTest** no alvo `TablyUITests` (isolamento `nonisolated`, o único lugar sem Swift Testing), com um teste de abertura; `scripts/ui-test.sh`.
- **`scripts/audit.sh` pula** enquanto o pacote não tiver o executável `TablyAudit` (receita em `tooling-and-ci.md`).
- **Exceções da auditoria (`.apple-sdd.json › allow`).** `literal-color` vale no `TablyDesignSystem`, onde as cores são definidas, e no `TablyDesignSystemTests`, que testa o `Color(hex:)` com textos de cor; `foreign-localization` vale em `TablyDomain/Localization`, que implementa o `String(appLocalized:)`.

## 20/10/2026: recomeço do Tably no apple-sdd

- **O código anterior foi arquivado na branch `legacy/v0` (tag `legacy-v0`), e o app recomeçou do template na mesma pasta**, por decisão do usuário. A versão anterior era um cliente em camadas sobre Nebula e Cosmos. As ilustrações, os ícones Development/Production e a `SignupScreen` ficaram nesse commit e podem voltar quando houver tela para eles. O sistema de ilustrações continua no worktree `worktree-doodle-illustrations`.
- **apple-sdd puro, sem Nebula nem Cosmos**, por decisão do usuário. Rede, Keychain e design ficam no `TablyKit`, no padrão do Cashly, para o `bin/audit` e o `design-reviewer` valerem sem exceções.
- **A 1.0 sai em iPhone, iPad, Mac, Apple TV e Apple Vision Pro**, por decisão do usuário. O template cobre iOS, macOS e visionOS, então o tvOS entra como plataforma nova no `TablyKit` e no projeto. Isso fica registrado aqui porque nenhum app do Cashly tem tvOS ainda.
- **Freemium com Tably Pro**, por decisão do usuário. Tudo o que a conta faz no site fica grátis; o Pro só leva o que o app acrescenta (ver `brief.md`).
- **Não há ambiente local do TabNews; o código oficial é o contrato**, por decisão do usuário. O mapa `docs/research/tabnews-api.md` foi conferido rota por rota contra `filipedeschamps/tabnews.com.br` no commit `11aa57b` (19/10/2026): são 26 handlers e 34 combinações de método e caminho. Os testes da camada de rede usam respostas gravadas a partir desse contrato, não um servidor.
- **Exigências da revisão para conteúdo de terceiros desde a spec.** Denunciar, bloquear e ocultar ficam locais, e a exclusão de conta vira um pedido por e-mail, porque a API não tem rota para isso (`DELETE /users/[username]` é banimento de moderador).

## 20/10/2026: brief aprovado

- **Brief aprovado pelo usuário, sem mudanças de público nem de posicionamento.**
- **Nome na loja "Tably: Reader for TabNews" (en-US) e "Tably: Leitor do TabNews" (pt-BR)**, por decisão do usuário. Se a revisão recusar a marca "TabNews", a alternativa é "Tably: Tech News Community".
- **Tably Pro**, por decisão do usuário: temas e ícones, widgets, leitura offline e salvos sincronizados pelo iCloud, filtros e alertas de respostas, inteligência no aparelho com Foundation Models e App Intents com a Siri e a Apple Intelligence. Tudo o que o site faz continua grátis. Os preços ficam para a fase da loja.
