# Tably no processo SPDD do byescaleira-workspace

## Requirements

O Tably passa a seguir a skill `byescaleira-sdd` do plugin `byescaleira-workspace`, no lugar do `apple-sdd`. As regras ficam na constituição e no `AGENTS.md`, e as decisões duradouras em ADRs. A verdade de cada capacidade passa a ser um canvas `[Codify]` em `spdd/prompt/`, que descreve o código como ele é hoje. Esta fase é só de documentação e configuração: nenhum arquivo Swift, de projeto Xcode, de catálogo de textos, do site, da ponte ou do admin muda. O kit, a fonte, o sistema mínimo e o Desenvolvedor ficam para as fases B e C da [análise](../analysis/TBL-001-202610291841-[Analysis]-workspace-and-kit-adoption.md).

Definição de pronto:

- **Given** o repositório na `development` **When** um agente abre o Tably **Then** o `CLAUDE.md` começa com `@AGENTS.md`, e o `AGENTS.md` manda seguir as skills `sdd` e `byescaleira-sdd`, sem nenhuma menção a `apple-sdd` fora de `docs/decisions.md` e da pasta de mídia da loja.
- **Given** o `.claude/settings.json` **When** alguém abre o repositório no Claude Code **Then** o marketplace `byescaleira-workspace` está registrado e o plugin `byescaleira-workspace@byescaleira-workspace` está ligado.
- **Given** a raiz do repositório **When** `bin/audit` roda **Then** ele lê o `.byescaleira-sdd.json`, o `.apple-sdd.json` não existe mais, e cada chave de `allow` tem um ADR em `docs/adr/` que a explica.
- **Given** `docs/constitution.md` **When** é lido **Then** traz as 10 regras inegociáveis da skill `byescaleira-sdd`, com as particularidades do Tably: cinco plataformas, a Apple TV só lendo, inglês como língua primária e os 10 idiomas.
- **Given** as 15 specs vivas (`api`, `data`, `markdown`, `feed`, `translation`, `account`, `participate`, `dashboard`, `listen`, `safety`, `onboarding`, `sources`, `topics`, `pro` e `platforms`) **When** a fase termina **Then** cada uma tem o título `# <Capacidade> (histórico)` e a frase "Congelada em 29/10/2026; a verdade atual está em `spdd/prompt/<arquivo>.md`.", apontando para um canvas `[Codify]` que existe.
- **Given** `spdd/README.md` **When** a fase termina **Then** ele lista `TBL-001` e os 16 canvases `[Codify]`, de `TBL-002` a `TBL-017`, como **entregue**, e mostra `TBL-018` como próxima sequência.
- **Given** cada canvas `[Codify]` **When** é lido **Then** tem as sete seções H2 na ordem. A definição de pronto sai dos testes e do comportamento real, com os textos da interface em inglês. O que diverge do playbook fica em "Known divergences", no fim de Approach, sem correção.
- **Given** `docs/decisions.md` **When** a fase termina **Then** ele começa com "Histórico congelado em 29/10/2026; decisões novas vão para `docs/adr/`." e não ganha entrada nova.
- **Given** uma divergência que esta fase acharia tentadora de corrigir, como o `Picker` segmentado do Feed **When** a fase termina **Then** ela está só em "Known divergences" do canvas da área e no `docs/backlog.md`, e o código continua igual (`git diff --stat` sem arquivo `.swift`).

## Entities

```mermaid
classDiagram
  class Constitution {
    10 regras inegociáveis
    particularidades do Tably
  }
  class ADR {
    número NNNN
    estado Proposto|Aceito
    contexto, decisão, consequências
  }
  class CodifyCanvas {
    ID TBL-002..TBL-017
    sete seções
    Known divergences
  }
  class FrozenSpec {
    título (histórico)
    link para o canvas
  }
  class SpddIndex {
    código TBL
    próxima sequência
    linhas ID, canvas, estado, branch, PR
  }
  class AuditConfig {
    include, exclude, catalogs
    allow por regra
  }
  SpddIndex "1" --> "*" CodifyCanvas
  FrozenSpec "*" --> "1" CodifyCanvas
  AuditConfig "1" --> "*" ADR : cada allow tem um
  Constitution "1" --> "*" ADR : muda só por
```

- **`Constitution`:** nova. Sai do modelo `templates/app/docs/constitution.md` do workspace.
- **`ADR`:** novo. Segue o modelo do workspace (`docs/adr/0000-template.md`, `README.md` com o índice).
- **`CodifyCanvas`:** novo, um por capacidade.
- **`FrozenSpec`:** são os `docs/<capacidade>.md` existentes. Só o título e a primeira frase mudam.
- **`AuditConfig`:** o `.byescaleira-sdd.json`, com o mesmo conteúdo do `.apple-sdd.json` de hoje mais as chaves das exceções novas.

## Approach

1. **Estratégia da solução:** a fase segue o caminho de migração de um projeto de antes do SPDD (skill `sdd`, `process.md` §10; skill `byescaleira-sdd`, `process.md`, "Projeto que já existia antes do SPDD").
   - Os arquivos de processo vêm dos modelos do workspace (`templates/app`), preenchidos com o Tably.
   - Os 16 canvases `[Codify]` saem do `spdd-reverse`, em quatro frentes paralelas por subagente, só documentação. Cada frente lê a spec viva da capacidade, o código e os testes, e não altera nada fora de `spdd/prompt/` e das specs da sua capacidade.
   - Referências: o Fiscal fez a mesma migração em 2026-10-29 (`align-workspace`, `kit-adoption`), e o byescaleira-kit tem `AGENTS.md` e constituição no formato atual.
2. **Decisões:**
   - **Capacidades:** 16 canvases `[Codify]`, um por capacidade ativa, na tabela de Structure. Agrupar por target deixaria Feed e Post separados quando são uma leitura só, e um canvas por spec deixaria Ajustes, a navegação e a ponte sem canvas.
   - **Guias de recurso:** `web.md`, `force-update.md`, `admin.md`, `site.md` e `subscription-sandbox.md` continuam vivos (`byescaleira-sdd`, `process.md` §3.2) e ganham o link para o canvas da área. `architecture.md`, `design-system.md`, `validation.md`, `brief.md`, `backlog.md` e `roadmap.md` também continuam vivos.
   - **`docs/spec-template.md`:** sai, porque o modelo agora é o canvas.
   - **ADRs:** só para o que ainda vale e que outra mudança precisaria saber (`process.md` §6), não para as 76 entradas do histórico. Os ADRs planejados:
     - 0001: registrar decisões em ADRs.
     - 0002: leitor de markdown próprio, sem dependência.
     - 0003: contrato da API do TabNews pelo código oficial, sessão por cookie e cliente não oficial.
     - 0004: cinco plataformas, com a Apple TV só lendo e a conta entrando pelo iPhone.
     - 0005: freemium com o Tably Pro (escopo, preços e 7 dias grátis), widgets e Siri grátis.
     - 0006: Ouvir com voz gerada no aparelho, com as vozes fora da VPS.
     - 0007: tradução pelo framework Translation.
     - 0008: criar conta pelo site do TabNews.
     - 0009: identidade azul céu.
     - 0010: exceções da auditoria.
   - **Estado dos ADRs:** 0001 a 0009 nascem **Aceito**, porque registram decisões já tomadas por você nas datas do histórico. O 0010 nasce **Proposto** e vira **Aceito** com o ok deste canvas.
   - **Exceções da auditoria (ADR 0010):**
     - `literal-color` no `TablyDesignSystem` e `foreign-localization` no `TablyDomain/Localization`: vieram do template e saem na fase B, junto com as cópias.
     - `display-font` em `TablyKit/Sources`: temporária até a fase B (decisão de 29/10/2026).
     - `progress-bar` só no `FeatureListen/PlayerScreen.swift`: os controles e a barra do player esperam o redesenho do player (seu pedido).
     - `segmented-picker` em Feed, Perfil e Biblioteca: não entra como exceção. Fica como divergência conhecida e é corrigida na fase C. Por isso, enquanto isso, o `bin/audit --all` continua apontando esses três.
   - **Permissões do `.claude/settings.json`:** o modelo do Fiscal, com os scripts do Tably liberados, `git push`, `ssh` e `scp` perguntando, e `.env`, `*.p8` e `*.pem` negados. O `launch.json` local continua.
3. **Tratamento de erros:**
   - **Canvas sem teste:** se o `spdd-reverse` de uma capacidade achar comportamento sem teste nem spec, o canvas registra o que o código faz e marca a lacuna em "Known divergences" ("sem teste"). O código não muda.
   - **Spec e código em conflito:** vale o código. O canvas registra o código, e a divergência fica anotada.
4. **Riscos:**
   - **Canvases rasos ou inventados:** cada frente cita os arquivos e os testes que leu, e o `spec-reviewer` confere uma amostra de 4 canvases contra o código na revisão.
   - **Duas frentes no mesmo arquivo:** cada frente é dona de uma lista fechada de canvases e specs. Só o coordenador mexe em `spdd/README.md`, `docs/backlog.md` e `docs/roadmap.md`.

## Structure

Nenhum target do `TablyKit` muda. Arquivos criados e alterados:

```mermaid
flowchart TB
  root["raiz: AGENTS.md (novo), CLAUDE.md (@AGENTS.md), README.md, .byescaleira-sdd.json (novo), .apple-sdd.json (sai), .claude/settings.json (novo), CHANGELOG.md (novo)"]
  spdd["spdd/: README.md, analysis/TBL-001, prompt/TBL-001, prompt/TBL-002..TBL-017 [Codify], review/"]
  docs["docs/: constitution.md, adr/ (README, 0000-template, 0001..0010), specs congeladas, decisions.md congelado, spec-template.md (sai), backlog.md, roadmap.md, architecture.md, design-system.md, validation.md, guias de recurso com link"]
  root --> spdd --> docs
```

Capacidades, canvases e insumos:

| ID | Canvas `[Codify]` | Código | Spec congelada |
| --- | --- | --- | --- |
| TBL-002 | `api-and-data` | `TablyAPI`, `TablyData`, `TablyDomain` | `api.md`, `data.md` |
| TBL-003 | `markdown` | `TablyMarkdown`, `FeatureCore/Markdown` | `markdown.md` |
| TBL-004 | `feed-and-reading` | `FeatureFeed`, `FeatureContent`, `FeatureCore/Reader`, `FeatureCore/Publications` | `feed.md`, `translation.md` |
| TBL-005 | `account` | `FeatureAccount`, `FeatureCore/Session` | `account.md` |
| TBL-006 | `participate` | `FeatureCompose`, `FeatureCore/Editor` | `participate.md` |
| TBL-007 | `home-and-library` | `FeatureHome`, `FeatureLibrary`, `FeatureCore/Library` | `dashboard.md` |
| TBL-008 | `listen` | `FeatureListen`, `FeatureCore/Listen`, `FeatureCore/Voices` | `listen.md` |
| TBL-009 | `safety` | `FeatureCore/Safety` | `safety.md` |
| TBL-010 | `onboarding-and-guides` | `FeatureGuides`, `FeatureCore/Onboarding`, `Guide`, `Tips`, `EmptyState` | `onboarding.md` |
| TBL-011 | `sources` | `FeatureSources`, `FeatureCore/Sources` | `sources.md` |
| TBL-012 | `topics-and-search` | `FeatureSearch`, `FeatureCore/Topics` | `topics.md` |
| TBL-013 | `pro` | `FeatureStore`, Pro nos Ajustes | `pro.md` |
| TBL-014 | `settings` | `FeatureSettings` | — |
| TBL-015 | `force-update-and-flags` | `FeatureCore/Update`, `FeatureCore/Flags`, `admin/` | — (guias `force-update.md` e `admin.md` continuam vivos) |
| TBL-016 | `platforms-and-shell` | `AppShell`, `FeatureCore/Navigation`, app, widgets, intents | `platforms.md` |
| TBL-017 | `web` | `bridge/`, ponte no app | — (guia `web.md` continua vivo) |

## Operations

1. **Arquivos de processo:**
   - Escrever `AGENTS.md` a partir de `templates/app/AGENTS.md`, com os comandos e scripts reais do Tably (os de hoje no `CLAUDE.md`), a estrutura do repositório, o git flow, o cache de build e os revisores.
   - `CLAUDE.md` passa a ser `@AGENTS.md` mais a seção "Claude Code" (plugin, revisores, permissões).
   - Atualizar no `README.md` a linha do processo.
   - Verificação: `grep -rn "apple-sdd" --exclude-dir=.git . | grep -v -e docs/decisions.md -e docs/app-store` sem resultado.
2. **Constituição:** escrever `docs/constitution.md` a partir do modelo, com as particularidades do Tably (cinco plataformas, Apple TV só lendo, inglês primário, 10 idiomas, Pro escrito na regra de monetização). Verificação: leitura contra as 10 regras do `SKILL.md`.
3. **ADRs:** criar `docs/adr/README.md` (índice), `0000-template.md` e os ADRs 0001 a 0010 de Approach, cada um com Contexto, Decisão, Consequências e Alternativas, citando a data da decisão original em `decisions.md`. Depende de: 2. Verificação: índice com 10 linhas e links válidos.
4. **Auditoria e plugin:**
   - Criar o `.byescaleira-sdd.json` com o conteúdo do `.apple-sdd.json` mais `allow.display-font` (`^TablyKit/Sources/`) e `allow.progress-bar` (`/FeatureListen/PlayerScreen\.swift$`), e apagar o `.apple-sdd.json`.
   - Criar o `.claude/settings.json` com o marketplace, o plugin e as permissões.
   - Depende de: 3. Verificação: `python3 <workspace>/bin/audit --all`, sem violação além dos três `segmented-picker`.
5. **`spdd/README.md` e `CHANGELOG.md`:** índice com `TBL-001` a `TBL-017` e a próxima sequência `TBL-018`, e `CHANGELOG.md` no formato Keep a Changelog com `Unreleased` (padrão de versão do `defaults.md`). Verificação: links do índice abrem.
6. [P] **Frente 1 dos `[Codify]`:** TBL-002, TBL-003, TBL-004 e TBL-005, pelo `spdd-reverse`, com as specs da frente congeladas. Cobre: definição de pronto, linhas dos canvases e das specs congeladas.
7. [P] **Frente 2 dos `[Codify]`:** TBL-006, TBL-007, TBL-008 e TBL-009, com as specs da frente congeladas. Cobre: idem.
8. [P] **Frente 3 dos `[Codify]`:** TBL-010, TBL-011, TBL-012 e TBL-013, com as specs da frente congeladas. Cobre: idem.
9. [P] **Frente 4 dos `[Codify]`:** TBL-014, TBL-015, TBL-016 e TBL-017. `platforms.md` fica congelada, e os guias `force-update.md`, `admin.md` e `web.md` ganham o link para o canvas. Cobre: idem.
10. **Documentos vivos:**
    - `docs/decisions.md` congelado com a frase de abertura, e `docs/spec-template.md` removido.
    - `architecture.md`, `design-system.md`, `validation.md`, `brief.md`, `admin.md`, `web.md`, `onboarding.md` e `platforms.md` sem `apple-sdd`.
    - `docs/roadmap.md` com as fases A a D da adequação e o roteiro antigo marcado como feito até a fase 11.
    - `docs/backlog.md` com as "Known divergences" de cada canvas que pedem ação.
    - Depende de: 6 a 9. Verificação: `grep` da operação 1 e links relativos conferidos.
11. **Fechamento:** revisão pelo `spdd-code-review` (spec-reviewer) numa amostra de 4 canvases contra o código; `spdd/README.md` com tudo **entregue** e o link do PR; o PR `feature/workspace-adoption` → `development` aberto e mergeado. Depende de: 10. Verificação: `git diff --stat origin/development` sem `.swift`, `.pbxproj`, `.xcstrings`, `site/`, `bridge/` e `admin/`.

## Norms

- **Regra 1:** prosa em pt-BR. Os nomes das sete seções do canvas e das seções da análise ficam em inglês. Os textos da interface citados nos canvases vão em inglês, entre aspas, como aparecem no app.
- **Regra 2:**
  - O canvas `[Codify]` registra o código como ele é e não propõe mudança (skill `spdd-reverse`).
  - Divergências ficam em "Known divergences", no fim de Approach.
  - Só o bloco Mermaid entra em Entities. Nenhum bloco de código.
  - Nada de `TODO`, front matter ou metadados no corpo.
- **Nomes de arquivo:** `TBL-NNN-AAAAMMDDHHmm-[Codify]-<escopo>-<descricao>.md`, com a descrição em inglês e o carimbo da hora em que o arquivo nasceu. No shell, os caminhos vão entre aspas.
- **Regra 8:** nenhum commit direto na `development`. Commits em inglês, cada um com `Canvas: spdd/prompt/TBL-001-202610291905-[Docs]-process-spdd-migration.md` no corpo e o `Co-Authored-By`.
- **Regra 9:** cada frente roda num worktree próprio, sem build e sem simulador, dona só dos seus canvases e specs. O coordenador integra uma frente por vez.
- **Regra 10:** toda chave de `allow` tem um ADR.
- **Comunicação:** o relatório final segue `communication.md`.

## Safeguards

- **Funcional:** nenhum arquivo `.swift`, `.pbxproj`, `.xcstrings`, `.plist`, `.entitlements` ou `.json` de recurso muda, e nada em `site/`, `bridge/`, `admin/`, `scripts/`, `ci_scripts/` ou `Tably/`. Os únicos JSON tocados são o `.byescaleira-sdd.json` e o `.claude/settings.json`. O build e os testes não rodam porque nada compila de outro jeito, e o diff prova isso.
- **Desempenho:** as quatro frentes são subagentes só de leitura e escrita de Markdown, sem `swift build` nem simulador.
- **Segurança e privacidade:**
  - Nenhum canvas copia segredo, chave, senha de teste, e-mail de conta ou token, mesmo que esteja num arquivo de exemplo ou num teste.
  - O `.claude/settings.json` nega a leitura de `.env`, `*.p8` e `*.pem`.
- **Integração e compatibilidade:**
  - A versão publicada não é afetada, porque nenhum dado, link, chave ou texto do app muda.
  - O hook do plugin passa a ler o `.byescaleira-sdd.json`, e o `scripts/audit.sh` (auditoria de dados do `TablyAudit`) continua igual.
- **Fora do escopo:**
  - Corrigir qualquer divergência achada.
  - Kit, fonte, sistema mínimo, versão `1.0.0` no projeto e Desenvolvedor.
  - ADR para cada entrada de `decisions.md`.
  - Reescrever as specs congeladas além do título e da frase.
  - Canvas para `site/` (landing) e para a mídia da loja.
  - Mudar o Cashly.
