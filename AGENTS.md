# Tably

Guia para qualquer agente de código (Claude Code, Codex, Cursor e afins) e para quem chega ao repositório. É a fonte compartilhada das regras, dos comandos e da estrutura; o `CLAUDE.md` importa este arquivo e acrescenta só o que é do Claude Code.

Cliente nativo do TabNews (`tabnews.com.br`) para iPhone, iPad, Mac, Apple TV e Vision Pro, com o mesmo código: feed, posts em markdown, comentários, perfis, conta e participação, Ouvir com voz gerada no aparelho, Fontes RSS e Atom, Em alta e o Tably Pro. Cache local em SwiftData; o container `iCloud.tably` serve o banco público das flags e das versões mínimas e, no Pro, a sincronização da pessoa. Site público em `site/`, ponte do Tably na Web em `bridge/` e painel em `admin/`.

## Regras

- **Constituição:** [docs/constitution.md](docs/constitution.md) traz as regras inegociáveis (processo, arquitetura, código, design, textos, verificação, git, aprovação humana). Ela vence qualquer outro texto do repositório, inclusive os canvases.
- **Idioma:** responda em pt-BR, inclusive nas notas de andamento; código, chaves de texto, nomes de tipos e commits em inglês. Inglês é a língua primária do app.
- **Código:** zero comentários, zero warnings, Swift Testing para toda lógica nova, tokens do design system em vez de números soltos.
- **Apple TV só lê:** nada de formulário, edição, criar conta ou participar na TV; a conta entra pelo iPhone ([ADR 0004](docs/adr/0004-five-platforms-tv-reads-only.md)).
- **Aprovação humana:** todo merge e todo push na `main` e na `development` (o agente abre o PR da fase, e o merge dele espera o ok), envio para a App Store ou o TestFlight, publicação do site e deploy na VPS só com o ok explícito do usuário, pedido a cada vez.
- **CI:** Xcode Cloud (`ci_scripts/`). O repositório não usa GitHub Actions.
- **Simulador:** só pelo sim-monitor ou por `scripts/simulator.sh acquire/release <udid>`, no máximo dois ligados na máquina; verificação visual no iPhone físico quando houver.
- **Cache de build:** `~/Library/Developer/TablyBuild`, ou `TABLY_BUILD_ROOT` próprio por agente em paralelo; um build pesado por vez.
- **GitHub:** o `~/.netrc` desta máquina é de outra conta; use `git -c url."https://byescaleira@github.com/".insteadOf="https://github.com/" fetch|push` e não mexa no arquivo.
- **byescaleira-kit:** design, componentes, guias, idioma e animação vêm do pacote privado `byescaleira` ([ADR 0011](docs/adr/0011-byescaleira-kit.md)); os scripts carregam `scripts/kit-access.sh` para baixá-lo pela conta `byescaleira` do `gh`. Peça genérica nova vai para o kit, num PR de lá.

## Fluxo de trabalho (SPDD)

O repositório segue o SPDD (Structured-Prompt-Driven Development, do [open-spdd](https://github.com/gszhangwei/open-spdd)) desde 2026-10-29: o prompt estruturado de cada mudança, o **REASONS Canvas**, é versionado junto do código e mantido em sincronia depois. **Quando a realidade diverge, corrija o canvas primeiro e depois o código.**

1. **Índice** em [spdd/README.md](spdd/README.md): o código do projeto (`TBL`), a próxima sequência e uma linha por mudança (ID `TBL-<NNN>`, canvas, estado, branch, PR).
2. **Análise** em `spdd/analysis/<ID>-<AAAAMMDDHHmm>-[Analysis]-<descricao>.md`: o quê e o porquê, sem código. Para tela existente, crítica honesta antes de redesenhar. As decisões genuínas ficam escritas e aparecem no resultado.
3. **REASONS Canvas** em `spdd/prompt/<ID>-<AAAAMMDDHHmm>-[<Tipo>]-<escopo>-<descricao>.md`: Requirements (definição de pronto em Given/When/Then), Entities, Approach, Structure, Operations, Norms e Safeguards. O código segue sem parar, até o resultado que o usuário vê. Cada capacidade que já existia tem um canvas `[Codify]` (`TBL-002` a `TBL-017`) com o código como ele era em 2026-10-29.
4. **Geração** operação por operação, na ordem do canvas. A análise e o canvas entram no primeiro commit de código, e todo commit da mudança traz `Canvas: spdd/prompt/<arquivo>.md` no corpo. "Em etapas" quer dizer parar e esperar o ok entre uma etapa e outra.
5. **Correção e sincronia:** requisito ou comportamento mudou, o canvas muda antes do código (`spdd-prompt-update`); refatoração muda o código e depois o canvas (`spdd-sync`). O canvas nunca é editado à mão.
6. **Resultado, revisão e fechamento:** primeiro o PR da fase, com o relatório completo do trabalho, corrigido até o usuário aprovar. Depois a validação pesada, no mesmo PR: o diff da fase é revisado contra o canvas e pelos revisores que ele toca, uma vez, e o PR leva o canvas, a sincronia, os Safeguards e as evidências (`docs/evidence/<ID>/`). O merge espera o ok do usuário. Depois do merge, a linha em `spdd/README.md` fica **entregue**.
7. **Decisões** de arquitetura, dados, dependências, plataforma ou exceções do lint e da auditoria viram um ADR em [docs/adr/](docs/adr/README.md). O `docs/decisions.md` e as specs marcadas "(histórico)" em `docs/` são histórico congelado.

## Caminho rápido

1. **Dimensione antes de começar:** S (ajuste, bug, polimento, texto) vai direto ao código num commit; se muda um comportamento descrito num canvas, rode antes o `spdd-prompt-update`, e se só refatora uma área com canvas, o `spdd-sync` depois. M (uma feature, uma tela nova ou refeita) passa por análise e canvas. L (área nova) ganha as fases no [roadmap](docs/roadmap.md), e cada fase segue como uma M.
2. **Padrão em vez de pergunta:** quando a constituição, a skill `byescaleira-sdd` ou o `defaults.md` da skill `sdd` já respondem, siga e registre a escolha em Approach do canvas. Pergunte só o que muda produto, dinheiro, dados da pessoa ou o que é publicado, junto com o resultado.
3. **Uma rodada de revisão por fase:** a revisão contra o canvas e os revisores de código, design e acessibilidade, juntos, uma vez, depois do ok no resultado.
4. **Checkpoint no fim da fase, depois do ok no resultado:** verificação completa, commit, `spdd/README.md`, roadmap e backlog em dia, canvas em sincronia e o relatório do PR atualizado, com o merge esperando o ok.

## Comandos

| Comando | Para quê |
| --- | --- |
| `scripts/verify.sh --quick [ios\|macos\|tvos\|visionos]` | Durante o trabalho: build da plataforma (iOS por padrão) e os testes dos alvos afetados |
| `scripts/verify.sh --full` | Uma vez, antes do merge da fase: lint, build das quatro plataformas, suíte inteira, ponte, site, admin e auditoria |
| `scripts/format.sh` | Formata o Swift (`--check` só confere) |
| `scripts/lint.sh` | Formatação e SwiftLint estrito (`.swiftlint.yml`) |
| `scripts/build.sh Debug [ios\|macos\|tvos\|visionos]` | Build das plataformas, ou de uma |
| `scripts/test.sh [--affected]` | Suíte `TablyKitTests` no simulador (só os alvos afetados com `--affected`; `TABLY_TEST_DESTINATION` escolhe o simulador) |
| `scripts/store-test.sh` | `TablyStoreTests` com o `Tably.storekit` |
| `scripts/ui-test.sh` | `TablyUITests` |
| `scripts/strings.sh` | Sincroniza o `Localizable.xcstrings` com os textos do último build; depois traduza os 10 idiomas |
| `scripts/audit.sh` | Auditoria de dados do pacote (pula enquanto não houver o `TablyAudit`) |
| `scripts/simulator.sh acquire\|release <udid>`, `status` | Reserva, devolve e lista simuladores (limite de 2) |
| `scripts/device.sh` | Instala no iPhone físico |
| `python3 scripts/app-icon.py`, `scripts/icons.sh`, `python3 scripts/animations.py` | Ícone do app, ícones e animações Lottie |
| `python3 scripts/sandbox-tester.py` | Testadores da sandbox da App Store |
| `python3 scripts/store-media.py list\|replace\|repair` | Capturas da loja no App Store Connect pela API (chave em `ASC_KEY_ID`, `ASC_ISSUER_ID`, `ASC_KEY_PATH`) |
| `node scripts/site-server.mjs` | Site e ponte em `http://127.0.0.1:4173` |
| `python3 scripts/site-i18n.py extract\|check` | Textos do site nos 10 idiomas |

Durante o trabalho e antes de cada commit, `scripts/verify.sh --quick`; uma vez antes do merge da fase, `scripts/verify.sh --full` (`scripts/store-test.sh` e `scripts/ui-test.sh` quando a mudança tocar compras ou fluxos de interface). Nunca diga que verificou o que não verificou.

## Estrutura

```text
tably/
├── AGENTS.md, CLAUDE.md           regras para agentes (este arquivo e as notas do Claude Code)
├── .claude/                       settings.json (permissões e plugin) e launch.json (preview do site)
├── .byescaleira-sdd.json          configuração da auditoria do plugin
├── Tably.xcworkspace              projeto + pacote; scheme compartilhado TablyKitTests
├── Tably/                         projeto Xcode fino: app, widgets, TablyUITests e TablyStoreTests
├── TablyKit/                      pacote com um target por feature (Sources/<Target>, Tests/<Target>Tests)
├── site/, bridge/, admin/         site público, ponte do Tably na Web e painel na VPS
├── scripts/, ci_scripts/          ferramentas locais e Xcode Cloud
├── spdd/                          índice, análises, canvases e revisões (SPDD)
└── docs/                          constituição, ADRs, guias, evidências dos PRs e histórico
```

## Documentação

- [Constituição](docs/constitution.md), [SPDD: análises e canvases](spdd/README.md), [ADRs](docs/adr/README.md) e o [histórico de decisões](docs/decisions.md).
- [Brief](docs/brief.md), [arquitetura](docs/architecture.md), [design system](docs/design-system.md), [backlog](docs/backlog.md) e [roadmap](docs/roadmap.md).
- [Atualização obrigatória](docs/force-update.md), [compras e sandbox](docs/subscription-sandbox.md), [Tably na Web](docs/web.md), [admin](docs/admin.md), [site](docs/site.md), [validação antes de distribuir](docs/validation.md) e [App Store](docs/app-store/README.md).
- Padrão completo dos apps: skill `byescaleira-sdd` do plugin `byescaleira-workspace`.

## Versão

`MARKETING_VERSION` em SemVer igual em todos os alvos; [CHANGELOG.md](CHANGELOG.md) com `Unreleased` atualizado em todo PR; tag `vX.Y.Z` em cada versão da loja, com o ok do usuário ([constituição](docs/constitution.md), regra 13).

## Git flow

`main` (loja), `development` (integração) e `feature/<assunto>` saindo da `development` e voltando com `git merge --no-ff`. Nunca commite direto na `main` ou na `development`; `main` só por merge pedido pelo usuário. Frentes independentes em paralelo usam um worktree por frente (`.claude/worktrees/`), com `TABLY_BUILD_ROOT` próprio e sem simulador.
