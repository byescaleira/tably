# SPDD Analysis: Tably no byescaleira-workspace e no byescaleira-kit

## Original Requirement

> "terminei o workspace, pode adequar o projeto, junto com o byescaleira-kit spm" (Rafael, 2026-10-29)

Contexto dos pedidos anteriores:
- Em 2026-10-29 o Rafael adiou a adequação até o fim do workspace: "assim que eu terminar te aviso para adequar o projeto".
- O modo desenvolvedor vale para todo o byescaleira-workspace, inclusive o Cashly e os projetos futuros. O escopo escolhido: menu Developer completo, simular os planos da loja, ajustar flags no aparelho, logs e diagnóstico.

Critérios de aceite:
1. **Processo:** o Tably segue a skill `byescaleira-sdd` do plugin `byescaleira-workspace`, e não mais o `apple-sdd`. Ele tem `AGENTS.md`, constituição, `spdd/`, ADRs e `.byescaleira-sdd.json`.
2. **Dependência:** o `TablyKit` depende do pacote `byescaleira` (`byescaleira/byescaleira-kit`) por versão. As cópias do template saem do Tably, e fica só o que é do Tably.
3. **Fonte:** a ênfase é a Bricolage Grotesque e o corpo é SF Pro, sem `.rounded`. Sai a exceção temporária `display-font` do `.apple-sdd.json`.
4. **Auditoria:** `bin/audit --all` passa sem violação e sem exceção que não tenha ADR.
5. **Desenvolvedor:** a seção Developer fica completa, no padrão de `settings-structure.md`.

## Domain Concept Identification

### Existing Concepts

- **Design system** (`TablyDesignSystem`, 39 arquivos):
  - É uma cópia do template `apple-sdd`.
  - Tem tokens, paleta retrô, `Typography` com `.rounded`, `ProgressBar`, superfícies, `FlowLayout`, `AdaptiveList` e botões.
  - O alvo `TablyDesignSystemTests` testa essas peças.
- **Peças genéricas do `FeatureCore`** (88 arquivos no total):
  - Genéricas: guias (`GuideSheet`, `GuidePage`, `GuideSteps`), `EmptyStateView`, `ErrorAlert`, `EditorActions`, `ModelHost`, seletores de cor e mês.
  - Só do Tably, e ficam: markdown, publicações, ouvir, sessão, flags, atualização obrigatória, `TablyNavigation`, dicas e `TablyAnimation`.
- **Peças com o mesmo nome no kit:** 54 arquivos do `TablyDesignSystem` e do `FeatureCore` têm um homônimo no kit (`ByescaleiraDesign`, `ByescaleiraUI`, `ByescaleiraFoundation`). Como no Fiscal, nenhuma deve estar igual: o kit é a versão mais nova, com contraste testado, `LiteMode` e as cinco plataformas.
- **Idioma do app** (`AppLanguage` e `LanguageSetting` em `TablyDomain/Localization`): são cópias do que hoje é o `ByescaleiraFoundation`.
- **Flags** (`FeatureFlag` e `FeatureFlags` em `FeatureCore/Flags`):
  - Hoje há flags remotas e locais.
  - Um Desenvolvedor parcial já existe em `FeatureSettings`.
- **Animação** (`TablyAnimation`): Lottie direto pelo `lottie-spm`, enquanto o kit tem o `PaletteAnimationView`.
- **Processo atual:**
  - Regras: `CLAUDE.md` aponta para `apple-sdd`, e a auditoria lê o `.apple-sdd.json`.
  - Specs vivas em `docs/*.md`: `feed`, `account`, `participate`, `listen`, `sources`, `topics`, `pro`, `safety`, `onboarding`, `platforms`, `force-update`, `markdown`, `data`, `api`, `translation`, `dashboard` e `web`.
  - `docs/decisions.md` tem 76 decisões, inclusive a exceção temporária da fonte (29/10/2026).
- **Mídia da loja** (`docs/app-store/media/source/style.css`): as capturas e o keyart usam "Tably Rounded".
- **Sistema mínimo:** iOS, macOS, tvOS e visionOS 27.0, com `MARKETING_VERSION = 1.0`.

### New Concepts Required

- **Dependência do kit:**
  - O pacote `byescaleira` é privado, `from: "0.5.1"`.
  - O acesso de build vem do `scripts/kit-access.sh`, o mesmo do Fiscal, por causa do `~/.netrc` de outra conta.
- **Reexportação por camada:**
  - `TablyDesignSystem` → `ByescaleiraDesign`, `ByescaleiraAccessibility` e `ByescaleiraPlatform`.
  - `FeatureCore` → `ByescaleiraUI` e `ByescaleiraAnimation`.
  - `TablyDomain` → `ByescaleiraFoundation`.
  - Assim as features não mudam de `import`.
- **Constituição e ADRs:** `docs/constitution.md`, `docs/adr/`, `AGENTS.md` como fonte compartilhada e `CLAUDE.md` começando com `@AGENTS.md`.
- **Canvases `[Codify]`:** um por capacidade ativa, gerados pelo `spdd-reverse` a partir das specs vivas e do código. As specs ficam congeladas como histórico.
- **Peças genéricas do Desenvolvedor:** ajuste local de flags com "Restaurar padrões", registro de eventos sem dado pessoal e um diagnóstico para copiar ou compartilhar. Onde elas moram é a decisão 1.

### Key Business Rules

- **Sistema mínimo:** 26 em todas as plataformas. O que é do 27 fica atrás de `#available`, com alternativa no 26 (padrão de `defaults.md`, 2026-10-28).
- **Versão:** `1.0.0` em todos os alvos, `CHANGELOG.md` com `Unreleased` (padrão de `defaults.md`).
- **Fonte:** Bricolage só na ênfase, com SF Pro no resto (padrão de `defaults.md`).
  - Ênfase: títulos grandes por `emphasisTitle(_:)`, títulos de seção, botões principais e números de destaque.
  - Os widgets registram a fonte no `init()` do `WidgetBundle`.
- **Apple TV só consome conteúdo:** a adequação não acrescenta edição na TV.
- **Fora da adequação:** os controles do player e a barra de progresso do player não mudam. O `ProgressView(value:)` do `PlayerScreen` vira exceção com ADR, até o redesenho do player (pedido do usuário).

## Strategic Approach

### Solution Direction

A direção copia o caminho que o Fiscal fez no mesmo dia. Primeiro o processo: `AGENTS.md`, constituição, `spdd/`, ADRs e `.byescaleira-sdd.json`, com os canvases `[Codify]` das capacidades ativas escritos em paralelo, só documentação. Depois a dependência do kit: as cópias saem, a reexportação mantém os `import` das features e o que é só do Tably fica onde está. Entram junto a Bricolage no app, nos widgets e na mídia da loja, o mínimo 26 e a versão `1.0.0`. Por último uma varredura do playbook contra o repositório, como a `align-workspace` do Fiscal, para fechar as lacunas que não pedem decisão. Ela inclui a seção Desenvolvedor completa e os três `Picker` segmentados que a auditoria barra.

### Key Design Decisions

| Decisão | Escolha | Trade-off |
| --- | --- | --- |
| Ordem | Processo e canvases `[Codify]` antes do kit | Os canvases descrevem o app de hoje, e as fases seguintes mudam o código por `spdd-prompt-update` e `spdd-sync`, com rastro; custa uma fase só de documentação antes do código |
| Import das features | Reexportação nas três camadas | Diff pequeno nas features; esconde de onde vem cada peça, que o `docs/design-system.md` passa a listar |
| Peça do kit diferente da cópia | Vale a do kit; a diferença que for do Tably vira extensão no Tably ou PR no kit | Pode mudar tons e contraste: o laranja, a mostarda e o oliva ficam mais escuros no claro |
| `TablyAnimation` | Passa a usar o `PaletteAnimationView` do kit, mantendo os nomes de animação do Tably | Lottie passa a vir do kit; o `lottie-spm` sai do `Package.swift` do Tably |
| Specs vivas | Viram insumo dos `[Codify]` e ficam congeladas (`# <Capacidade> (histórico)`) | Uma rodada de documentação; daí em diante a verdade fica em `spdd/prompt/` |
| `docs/decisions.md` | Congelado; decisões que ainda valem e são duradouras viram ADRs aceitos | ADRs só para o que ainda vale, não para as 76 |
| Mídia da loja | `style.css` com a Bricolage, e as capturas e o keyart refeitos | Refazer a mídia é parte do custo de enviar a 1.0 com a fonte nova (decisão 2) |

### Alternatives Considered

- **Manter as cópias do template:** foi isso que fez os apps divergirem, e a auditoria nova já barra a fonte.
- **Trocar só a fonte, sem o kit:** é preciso tocar as mesmas 37 telas duas vezes.
- **Kit como subpasta copiada:** compila sem acesso ao repositório, mas volta a divergir (ADR 0010 do Fiscal).

## Risk & Gap Analysis

| Critério de aceite | Coberto pela direção? | Lacuna ou risco |
| --- | --- | --- |
| 1. Processo SPDD | sim | São cerca de 15 capacidades para `[Codify]`; escrevo em paralelo por subagentes, só documentação |
| 2. Dependência do kit | sim | API do kit diferente da cópia em algumas peças: a compilação aponta, e cada adaptação fica no Tably |
| 3. Bricolage sem `.rounded` | sim | 37 arquivos com `.rounded`; o markdown segue o design system (memória de 2026-10-21) e muda junto |
| 4. Auditoria sem violação | parcial | Os `Picker` segmentados de Feed, Perfil e Biblioteca pedem troca de componente (pílulas ou `Menu`); o `ProgressView` do player fica como exceção com ADR |
| 5. Desenvolvedor completo | parcial | Depende de onde moram as peças genéricas (decisão 1) |

- **Riscos:**
  - **Mínimo 26 sem runtime 26:** esta máquina só tem o runtime iOS 27.1, então os caminhos do 26 só serão compilados, não rodados, como no Fiscal. Mitigação: `#available` com alternativa em cada uso de API do 27, e o build com o SDK 27 aponta onde.
  - **Kit privado:**
    - **Xcode Cloud:** precisa de acesso ao `byescaleira/byescaleira-kit`, um passo seu no App Store Connect.
    - **`~/.netrc`:** atrapalha o git local. A saída é o `scripts/kit-access.sh` do Fiscal, que passa a conta `byescaleira` do `gh` só no comando.
  - **Mudança visual em todas as telas:** a fonte e os tons mudam. Mitigação: capturas antes e depois no mesmo simulador, e revisão de design e de acessibilidade no fim da fase do kit.
  - **Catálogo de textos:** os textos das peças do kit vêm do catálogo do kit. O `scripts/strings.sh` passa a ignorá-los para não marcar chaves do Tably como obsoletas, o que aconteceu no Fiscal com 969 chaves.
- **Lacunas (decididas pelo Rafael em 2026-10-29):**
  - **Decisão 1, peças genéricas do Desenvolvedor:** ficam no byescaleira-kit. Um PR no kit adianta flags e logs da fase 7 no `ByescaleiraFoundation`, e o Tably só monta a sua página Developer.
  - **Decisão 2, envio da 1.0:** depois da adequação. A 1.0 sai com a Bricolage, o kit e o mínimo 26, e a mídia da loja é refeita na fase D.
  - **Decisão 3, Cashly:** não entra agora e fica como está.
- **Quebra:**
  - **Dados:** nenhuma. Sem mudança de schema, de chaves de `UserDefaults` ou de deep links.
  - **Visual e mídia:** o visual muda, e a mídia já preparada para a loja fica desatualizada.
  - **Código:** a API pública do `TablyKit` muda só por dentro, já que as features continuam importando as mesmas camadas.

## Roadmap da adequação (L)

| Fase | ID | Entrega |
| --- | --- | --- |
| A | `TBL-001` (este) e os `[Codify]` a partir de `TBL-002` | **Processo:** `AGENTS.md`, `CLAUDE.md` com `@AGENTS.md`, `docs/constitution.md`, `docs/adr/`, `.byescaleira-sdd.json` no lugar do `.apple-sdd.json`, o plugin `byescaleira-workspace` no `.claude/settings.json`, specs congeladas e um `[Codify]` por capacidade ativa |
| B | próximo ID livre | **byescaleira-kit:** dependência `from: "0.5.1"` com `kit-access.sh`, as cópias fora, Bricolage no app e nos widgets, mínimo 26, `1.0.0` e `CHANGELOG.md`, sem a exceção `display-font` |
| C | próximo ID livre | **Alinhamento ao playbook:** varredura das referências contra o repositório (Desenvolvedor completo sobre as peças genéricas que entram por um PR no kit, `LiteMode` na raiz, `MotionBudget`, `Picker` segmentados, Ajustes na ordem do playbook e o que mais a varredura achar sem pedir decisão) |
| D | próximo ID livre | **Loja:** mídia com a Bricolage (capturas e keyart), conforme a decisão 2 |

Cada fase termina com a verificação completa, uma rodada de revisão e um PR mergeado na `development`.
