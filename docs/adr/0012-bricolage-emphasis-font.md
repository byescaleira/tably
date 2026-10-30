# 0012. Bricolage Grotesque na ênfase, SF Pro no corpo

- **Estado:** Aceito ("pode gerar tudo", 2026-10-29)
- **Data:** 2026-10-29
- **Mudança:** [`TBL-018`](../../spdd/prompt/TBL-018-202610292000-[Refactor]-design-kit-adoption-bricolage-os26.md)

## Contexto

O Tably usava `.fontDesign(.rounded)` na raiz de cada tela desde a fase 1, então quase todo texto saía em SF Pro Rounded. O workspace trocou a ênfase de todos os apps para a Bricolage Grotesque (ADR 0009 do Fiscal), e a auditoria `display-font` proíbe a SF arredondada. O Tably ficou com uma exceção temporária até esta adequação (ADR 0010).

## Decisão

- Use **Bricolage Grotesque** só na ênfase: títulos grandes das telas por `emphasisTitle(_:)`, títulos de seção por `sectionTitle()`, botões principais por `primaryButton()`, as palavras da nuvem do Em alta por `.emphasis(fixed:weight:)` e os títulos do markdown (`.largeTitle` a `.title3`) por `.emphasis(_:weight:)`.
- Use **SF Pro** em todo o resto, inclusive no corpo do markdown. Nunca `.fontDesign(.rounded)`.
- A fonte vem do `ByescaleiraDesign` e é registrada uma vez, na abertura, por `TablyAppearance.install()`.
- **Exceções:** a aba Feed mantém `navigationTitle`, porque o título abre o menu de troca entre TabNews e Fontes (`toolbarTitleMenu`), que o título personalizado esconderia; a prévia de markdown do Desenvolvedor também. Código e sintaxe de markdown seguem monoespaçados (ADR 0014).

## Consequências

- A ênfase fica clara: só o que importa muda de fonte, e o corpo fica mais legível.
- A mídia da loja (capturas e keyart) precisa ser refeita com a Bricolage antes do envio da 1.0 (fase D).
- `MarkdownEditorStateTests` passa a esperar a Bricolage nos títulos e a SF Pro no corpo.
- O ADR 0010 deixa de valer para `display-font` em `TablyKit/Sources/`.

## Alternativas consideradas

- **Manter a SF arredondada:** contraria a regra de todos os apps do workspace.
- **Bricolage no app inteiro:** é fonte de display e cansa em texto longo, como um post do TabNews.
