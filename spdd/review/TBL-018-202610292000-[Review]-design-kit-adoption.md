# SPDD Review: Tably no byescaleira-kit, com a Bricolage e o mínimo 26

- **Canvas:** [TBL-018](<../prompt/TBL-018-202610292000-[Refactor]-design-kit-adoption-bricolage-os26.md>)
- **Escopo:** `origin/development..feature/kit-adoption`
- **Veredito final:** Ready to Merge (o bloqueador de código foi corrigido e re-revisado)

| Revisor | Veredito | Bloqueadores | Deveria |
| --- | --- | --- | --- |
| `spec-reviewer` | Needs Attention | 0 | 3 |
| `design-reviewer` | Aprovado (registrado em `review-approve`) | 0 | 2 |
| `accessibility-reviewer` | Aprovado | 0 | 4 |
| `code-reviewer` | Reprovado, depois aprovado na re-revisão | 1 | 3 |

## Bloqueador

| Achado | Resolução |
| --- | --- |
| `VoiceAudio.swift`: no iOS 26 a closure do `installTap` herdava o `@MainActor` e travaria na thread de áudio na primeira gravação de voz | `VoiceAudio.tap(_:)` `nonisolated static` monta o bloco fora do isolamento; `VoiceAudioTests.theTapRunsOffTheMainActor` chama o bloco de um `Task.detached`. Re-revisão: resolvido |

## Deveria

| Origem | Achado | Resolução |
| --- | --- | --- |
| spec, código | A chave "System" ficou `stale`, mas o `AppLanguage` do kit a lê do catálogo do app | A chave fica `manual` no catálogo; "Unmute" (sem uso) saiu |
| spec | `verify.sh --full` faz mais do que o canvas dizia | Canvas atualizado (Operation 7) |
| spec, código | Commits sem `Canvas:` | Os commits finais da fase têm a linha |
| design, acessibilidade | Mini player no iOS 26.0 sem `isEnabled` | Registrado como risco no canvas e no ADR 0013; o 26.1 em diante usa `isEnabled` |
| design | Exceções `display-font` de `ComposeEditor.swift` e do teste | Mantidas: `bin/audit --all` acusa os dois arquivos sem elas |
| acessibilidade | Título do `GuidePage` sem o trait de cabeçalho | Já está no kit, PR #19 |
| acessibilidade | `tablySky` com 4,27:1 sobre o cinza agrupado | Cor anterior à fase; vai para o backlog |
| código | Ramo do iOS 26 sem runtime para testar | Só o runtime 27.1 existe nesta máquina; registrado no canvas e no ADR 0013 |
| código | Auditoria acusa os `Picker` segmentados | Fora do escopo; saem na fase C (TBL-019) |

## Detalhes resolvidos

- `.fontDesign(nil)` que só anulavam o `.rounded` saíram do markdown.
- A contagem das cópias é 57 (canvas corrigido); `Colors/ProStyle.swift` fica, porque é do Tably.
- Na verificação visual, a cor padrão de uma instalação nova saiu laranja, o padrão do kit. Agora o Tably usa `RetroColor.tably` (Sky), e `SettingsModelTests` e `ProStyleTests` conferem o valor `2477B8`, não mais o padrão do kit.

## Verificação

- `scripts/verify.sh --full`: lint sem violação, as quatro plataformas, 750 testes, os 17 testes da ponte e o `site-i18n` passaram. Os testes do admin foram pulados, porque não há `node_modules`.
- Depois das correções: `FeatureListenTests`, `FeatureCoreTests` e `FeatureSettingsTests` passaram, e o iOS compilou.
- Capturas em `docs/evidence/TBL-018/`: splash e Em alta no claro, Ajustes no escuro.
