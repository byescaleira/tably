# 0004. Cinco plataformas, com a Apple TV só lendo

- **Estado:** Aceito
- **Data:** 2026-10-20
- **Mudança:** nenhuma (registrada na migração para o SPDD, [`TBL-001`](../../spdd/prompt/TBL-001-202610291905-[Docs]-process-spdd-migration.md); histórico em [decisions.md](../decisions.md))

## Contexto

O Tably roda em iPhone, iPad, Mac, Apple TV e Vision Pro com o mesmo código. Na Apple TV, o controle remoto torna formulários e edição ruins.

## Decisão

- Use um pacote e um target de app para as cinco plataformas; os desvios do tvOS seguem o ramo do visionOS quando a falta é a mesma.
- Na Apple TV o app só consome conteúdo: feed, posts, comentários, perfis, Fontes e Ouvir. Qualificar, comentar, publicar, editar, criar conta e formulários ficam no iPhone, iPad e Mac (diretriz do usuário, 22/10/2026).
- A conta entra na TV pelo iPhone ou iPad, pela conexão local cifrada do DeviceDiscoveryUI, sem servidor nosso; sair na TV só apaga o token dela.

## Consequências

- Toda feature nova decide o que aparece na TV antes do código.
- Canvas: TBL-016 (plataformas) e TBL-005 (conta).

## Alternativas consideradas

- **Target separado para a TV:** duplica código e diverge.
