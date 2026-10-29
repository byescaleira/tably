# 0002. Leitor de markdown próprio, sem dependência

- **Estado:** Aceito
- **Data:** 2026-10-20
- **Mudança:** nenhuma (registrada na migração para o SPDD, [`TBL-001`](../../spdd/prompt/TBL-001-202610291905-[Docs]-process-spdd-migration.md); histórico em [decisions.md](../decisions.md))

## Contexto

O TabNews é escrito em GFM, com tabelas, blocos de código, imagens e notas de rodapé. O `AttributedString(markdown:)` da Apple não desenha tabela, bloco de código nem imagem, e a versão anterior do app dependia do Markly.

## Decisão

- Use o `TablyMarkdown` próprio: um parser de GFM num motor sem UI, testado com posts reais do TabNews, e a renderização em SwiftUI pelo design system, que recebe a árvore de blocos e não sabe nada de markdown (decisão do usuário, 20/10/2026).
- Nenhuma dependência externa de markdown; o editor (`MarkdownEditorState`) usa o mesmo motor.

## Consequências

- O leitor segue o design system e a acessibilidade do app (Dynamic Type, VoiceOver, foco na TV).
- Todo recurso novo do GFM é trabalho do Tably, com teste.
- Canvas da capacidade: TBL-003.

## Alternativas consideradas

- **Markly ou outra biblioteca:** traz identidade visual própria e mais uma dependência.
- **Markdown nativo da Apple:** não desenha tabela, código nem imagem.
