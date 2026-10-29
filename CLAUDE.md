@AGENTS.md

## Claude Code

- **Plugin:** `.claude/settings.json` registra o marketplace `byescaleira-workspace` (GitHub `byescaleira/byescaleira-workspace`) e liga o plugin `byescaleira-workspace@byescaleira-workspace` para todo o time. Ao abrir o repositório, aceite a confiança na pasta e a instalação do plugin; confira com `/plugin`.
- **Skills (SPDD):** `/byescaleira-workspace:spdd-analysis`, `:spdd-reasons-canvas`, `:spdd-generate`, `:spdd-prompt-update`, `:spdd-sync`, `:spdd-code-review`, `:spdd-reverse`, `:spdd-story`, `:spdd-api-test` (ponte), `:constitution`, `:adr` e `:review`. A skill `byescaleira-sdd` do plugin vale em todo trabalho Apple (processo, arquitetura, código, design, idiomas, testes, verificação e release).
- **Revisores:** `byescaleira-workspace:spec-reviewer` (pelo `spdd-code-review`, contra o canvas) em toda fase com canvas; `byescaleira-workspace:design-reviewer` antes de commitar ou integrar interface (registra a aprovação que libera o commit); `byescaleira-workspace:accessibility-reviewer` junto com ele; `byescaleira-workspace:code-reviewer` ao fim de cada fase; `byescaleira-workspace:security-reviewer` quando o diff mexe em rede, sessão, ponte, admin ou entitlements.
- **Hooks do plugin:** ao encerrar (`Stop` e `SubagentStop`) roda a auditoria com `.byescaleira-sdd.json` e bloqueia com violações; antes de `git commit` ou `git merge` com interface, exige a aprovação do revisor de design.
- **Permissões:** `.claude/settings.json` libera os scripts do projeto e `git status`/`diff`/`log`, pergunta antes de `git push`, `ssh` e `scp`, e bloqueia a leitura de `.env`, `secrets/`, `*.pem` e `*.p8`. Ajustes pessoais vão em `.claude/settings.local.json` e `CLAUDE.local.md`, os dois fora do git.
- **Preview:** a configuração `site` do `.claude/launch.json` sobe `node scripts/site-server.mjs` na porta 4173.
