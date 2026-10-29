# 0007. Tradução pelo framework Translation da Apple

- **Estado:** Aceito
- **Data:** 2026-10-22
- **Mudança:** nenhuma (registrada na migração para o SPDD, [`TBL-001`](../../spdd/prompt/TBL-001-202610291905-[Docs]-process-spdd-migration.md); histórico em [decisions.md](../decisions.md))

## Contexto

O inglês é a língua primária do app, mas o conteúdo do TabNews é em português.

## Decisão

- Traduza posts e comentários no aparelho pelo framework Translation, grátis, no lugar, no leitor de markdown, com "Ver original"; código, links e nomes ficam intactos.
- Só iPhone, iPad e Mac: o framework não existe na Apple TV e no Vision Pro.

## Consequências

- Sem chave, sem servidor e sem custo; o texto não sai do aparelho.
- Canvas: TBL-004.

## Alternativas consideradas

- **Folha pronta do sistema (`translationPresentation`):** tira o post do layout.
- **API paga de tradução:** custo e texto saindo do aparelho.
