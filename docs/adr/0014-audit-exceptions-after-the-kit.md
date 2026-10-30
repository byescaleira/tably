# 0014. Exceções da auditoria depois do kit

- **Estado:** Aceito ("pode gerar tudo", 2026-10-29)
- **Data:** 2026-10-29
- **Mudança:** [`TBL-018`](../../spdd/prompt/TBL-018-202610292000-[Refactor]-design-kit-adoption-bricolage-os26.md)

## Contexto

Com o byescaleira-kit (ADR 0011) e a Bricolage (ADR 0012), quatro das cinco exceções do [ADR 0010](0010-audit-exceptions.md) perderam o motivo. Dois usos legítimos continuam fora das regras.

## Decisão

| Regra | Onde | Por quê |
| --- | --- | --- |
| `literal-color` | `TablyDesignSystem/` | O design system do Tably é o único lugar com os valores das cores próprias (temas de leitura) |
| `display-font` | `Markdown(Style\|Text\|Source).swift`, `ComposeEditor.swift`, `MarkdownEditorStateTests.swift` | Código e sintaxe de markdown são monoespaçados por natureza; a regra mira números e títulos de destaque |
| `progress-bar` | `FeatureListen/PlayerScreen.swift` | Os controles e a barra do player esperam o redesenho do player (pedido do usuário) |

Saem `foreign-localization`, `circular-progress` e o `display-font` amplo de `TablyKit/Sources/`. Os `Picker` segmentados de Feed, Perfil e Biblioteca continuam sem exceção e saem na fase C.

## Consequências

- Fonte arredondada nova em qualquer arquivo volta a ser barrada.
- O ADR 0010 passa a "Substituído por 0014".

## Alternativas consideradas

- **Trocar a fonte do código para não acionar a regra:** esconderia o motivo em vez de registrá-lo.
