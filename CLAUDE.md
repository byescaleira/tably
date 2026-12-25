@AGENTS.md

## Claude Code

- **Plugin:** `.claude/settings.json` registra o marketplace `byescaleira-workspace` (GitHub `byescaleira/byescaleira-workspace`) e liga o plugin `byescaleira-workspace@byescaleira-workspace` para todo o time. Ao abrir o repositório, aceite a confiança na pasta e a instalação do plugin; confira com `/plugin`.
- **Skills (SPDD):** `/byescaleira-workspace:spdd-analysis`, `:spdd-reasons-canvas`, `:spdd-generate`, `:spdd-prompt-update`, `:spdd-sync`, `:spdd-code-review`, `:spdd-reverse`, `:spdd-story`, `:spdd-api-test` (ponte), `:constitution`, `:adr` e `:review`. A skill `byescaleira-sdd` do plugin vale em todo trabalho Apple (processo, arquitetura, código, design, idiomas, testes, verificação e release).
- **Revisores,** uma vez, depois do ok no resultado: `byescaleira-workspace:spec-reviewer` (pelo `spdd-code-review`, contra o canvas) em toda fase com canvas; `byescaleira-workspace:ui-reviewer` antes de integrar interface (revisa design e acessibilidade juntos e registra a aprovação que libera o merge); `byescaleira-workspace:code-reviewer` em toda fase; `byescaleira-workspace:security-reviewer` quando o diff mexe em rede, sessão, ponte, admin ou entitlements.
- **Hooks do plugin:** ao encerrar (`Stop` e `SubagentStop`) roda a auditoria com `.byescaleira-sdd.json` e bloqueia com violações; antes de um `git merge` de interface na `development`, ou de um `git commit` de interface fora de `feature/*`, exige a aprovação do revisor de interface.
- **Permissões:** `.claude/settings.json` libera os scripts do projeto e `git status`/`diff`/`log`, pergunta antes de `git push`, `ssh` e `scp`, e bloqueia a leitura de `.env`, `secrets/`, `*.pem` e `*.p8`. Ajustes pessoais vão em `.claude/settings.local.json` e `CLAUDE.local.md`, os dois fora do git.
- **Preview:** a configuração `site` do `.claude/launch.json` sobe `node scripts/site-server.mjs` na porta 4173.
