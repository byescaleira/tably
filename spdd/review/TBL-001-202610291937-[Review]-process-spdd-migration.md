# SPDD Review: Tably no processo SPDD do byescaleira-workspace

- **Canvas:** [TBL-001](<../prompt/TBL-001-202610291905-[Docs]-process-spdd-migration.md>)
- **Escopo:** `origin/development..feature/workspace-adoption` (1badfd8, df0ec7f)
- **Revisor:** `byescaleira-workspace:spec-reviewer` (somente leitura; o coordenador gravou este relatório)
- **Veredito:** Needs Attention (nenhum bloqueador, 5 "deveria")

## Parte 1: diff contra o canvas

Passou:
- **Diff:** sem `.swift`, `.pbxproj`, `.xcstrings`, `site/`, `bridge/`, `admin/`, `scripts/` ou `Tably/`.
- **`CLAUDE.md`:** começa com `@AGENTS.md`.
- **Configuração:** o `.apple-sdd.json` saiu, e o `.claude/settings.json` registra o plugin, as perguntas e as negações.
- **ADRs:** 0001 a 0010 com o índice, e cada chave de `allow` explicada no ADR 0010.
- **Specs:** as 15 estão congeladas, com links válidos para canvases existentes.
- **Histórico:** `decisions.md` congelado e `spec-template.md` removido.
- **Índice:** `spdd/README.md` vai do TBL-001 ao TBL-017, com a próxima sequência TBL-018.
- **`Picker` segmentado:** está só em Known divergences e no backlog.

| # | Nível | Achado | Resolução |
| --- | --- | --- | --- |
| 1 | deveria | `docs/platforms.md:10`, `docs/onboarding.md:5` e `docs/roadmap.md:7` ainda citam "apple-sdd" | As duas specs estão congeladas, e o Safeguard proíbe mudar mais que o título e a frase. O roadmap descreve a fase 0 como foi. A menção fica como histórico; o critério da definição de pronto vale para os documentos vivos. |
| 2 | deveria | O `.byescaleira-sdd.json` não lista `Tably/TablyWidgets/Localizable.xcstrings`, que o `.apple-sdd.json` tinha | O arquivo não existe, porque o app não tem extensão de widgets (TBL-016, backlog P1). A remoção fica registrada aqui. |
| 3 | deveria | A regra 7 da constituição cita `scripts/verify.sh`, que o Tably não tem | O script entra na fase B (TBL-018), com a escada `--quick` e `--full`, como no template. |
| 4 | deveria | A regra 13 pede o mínimo 26, e o código está em 27.0 | A fase B troca o mínimo para 26 (TBL-018). |
| 5 | deveria | `spdd/README.md` sem o link do PR | Vai no fechamento, com o merge. |

Detalhes:
- **ADR 0010:** cita `circular-progress`, que o Approach do canvas não lista.
- **Constituição:** tem 13 regras, as 10 da skill mais 3 do template.
- **`settings.json`:** acrescenta `rsync` e `secrets/`.

## Parte 2: amostra de canvases `[Codify]`

| Canvas | Conferido | Resultado |
| --- | --- | --- |
| TBL-004 | Por inteiro: 32 testes, constantes, textos e chaves | Sem bloqueador. `ContentModel` tem 12 arquivos, não 13 (corrigido no backlog) |
| TBL-008 | Quase inteiro: 28 testes, versões, limites e chaves | Sem bloqueador. As medidas de memória vêm de `decisions.md` |
| TBL-013 | Em boa parte: 18 testes, IDs, janela de 60 dias, `proGate` | Sem bloqueador. `pro.subscribe` é um identificador de acessibilidade, não texto da tela |
| TBL-016 | Só os nomes de tipos e testes | Não conferido por inteiro |

Nenhum segredo, e-mail ou token nos trechos lidos.
