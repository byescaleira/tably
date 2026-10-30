# SPDD Review: Developer completo e alinhamento ao playbook

- **Canvas:** [TBL-019](<../prompt/TBL-019-202610292030-[Feat]-settings-developer-tools-and-playbook-alignment.md>)
- **Escopo:** `origin/development..feature/playbook-alignment`
- **Veredito final:** Ready to Merge (o bloqueador de código foi corrigido e re-revisado)

| Revisor | Veredito | Bloqueadores | Deveria |
| --- | --- | --- | --- |
| `code-reviewer` (também desvio contra o canvas) | Reprovado, depois aprovado na re-revisão | 1 | 5 |
| `design-reviewer` (também acessibilidade) | Aprovado (registrado em `review-approve`) | 0 | 2 |

## Bloqueador

| Achado | Resolução |
| --- | --- |
| O registro das flags remotas, linha da definição de pronto, não tinha teste, e o `FeatureFlags` usava `EventLog.shared` direto | O `FeatureFlags` recebe `log:`, e cancelamento não vira erro. Testes `logsTheRemoteFlagsItLoaded`, `logsAFailureAndKeepsTheSavedValues` e `aCancelledRefreshLogsNothing` |

## Deveria

| Origem | Achado | Resolução |
| --- | --- | --- |
| código | A contagem incluía chaves de outros domínios, que não somem | `persistentDomain(forName:)` com o domínio injetado |
| código | O teste aceitava `>= 1` e não lia o rodapé | `== 1` e o rodapé começando por "1 " |
| código | A escolha "On" não conferia `isOn` | `choosingOnTurnsTheFlagOnForTheApp` |
| código | `deletePreferences` usava o log compartilhado | Usa o log injetado |
| código | O model ia no binário da loja | `DeveloperModel` e o teste são internos e ficam em `#if DEBUG` |
| design | Pílula selecionada marcada só pela cor | Backlog do kit (`ChoicePills`) |
| design | Altura das pílulas na Biblioteca vazia da Apple TV | Não verificado em tela; backlog |

## Detalhes resolvidos

- O rodapé das flags voltou a mostrar o grupo de liberação.
- "Delete Preferences" tem o título em vermelho e limpa os overrides pelo `FlagOverrides`.
- O título da linha destrutiva segue o padrão do kit.

## Verificação

- `scripts/verify.sh --full`: lint, as quatro plataformas, os 761 testes, os 17 da ponte e o `site-i18n` passaram.
- Admin: 21 testes, com as dependências instaladas à parte.
- `bin/audit --all`: limpo.
- Capturas em `docs/evidence/TBL-019/`: o Developer com as flags e o diagnóstico (simulador iOS 27.1, Duo fechado).
