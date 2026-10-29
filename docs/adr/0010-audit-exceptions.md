# 0010. Exceções da auditoria

- **Estado:** Aceito com o ok do canvas TBL-001 ("pode gerar tudo", 2026-10-29)
- **Data:** 2026-10-29
- **Mudança:** [`TBL-001`](../../spdd/prompt/TBL-001-202610291905-[Docs]-process-spdd-migration.md)

## Contexto

A auditoria do plugin `byescaleira-workspace` (`bin/audit`, configurada em `.byescaleira-sdd.json`) barra regras do playbook. Algumas violações do Tably são legítimas ou têm saída marcada numa fase seguinte da adequação ao workspace.

## Decisão

| Regra | Onde | Por quê | Até quando |
| --- | --- | --- | --- |
| `literal-color` | `TablyDesignSystem`, `TablyDesignSystemTests` | O design system define as cores com valores literais | Fase B: as cópias do template saem para o byescaleira-kit |
| `foreign-localization` | `TablyDomain/Localization` | Cópia do `AppLanguage` do template | Fase B: passa a vir do `ByescaleiraFoundation` |
| `circular-progress` | `TablyDesignSystem/Components/ProgressBar.swift` | A regra trata todo `Gauge` como anel, e a barra usa só `.linearCapacity` (24/10/2026) | Fase B: o `ProgressBar` passa a ser o do kit |
| `display-font` | `TablyKit/Sources/` | O app inteiro usa a SF arredondada; trocar uma tela só deixaria dois tipos (29/10/2026) | Fase B: a Bricolage entra no app inteiro |
| `progress-bar` | `FeatureListen/PlayerScreen.swift` | Os controles e a barra do player esperam o redesenho do player (pedido do usuário) | Redesenho do player (backlog) |

Os `Picker` segmentados de Feed, Perfil e Biblioteca **não** entram como exceção: são divergências conhecidas dos canvases e saem na fase C.

## Consequências

- Cada fase que encerra uma exceção tira a chave do `.byescaleira-sdd.json` no mesmo commit e marca a linha aqui num ADR novo que substitui este.
- Enquanto `display-font` valer, uma fonte arredondada nova em `TablyKit/Sources/` passa sem aviso: a revisão de design confere à mão.

## Alternativas consideradas

- **Corrigir tudo na fase A:** a fase A é só documentação; as correções dependem do kit e do redesenho do player.
- **Desligar as regras:** esconderia violações novas fora destas pastas.
