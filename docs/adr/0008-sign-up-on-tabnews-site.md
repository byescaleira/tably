# 0008. Criar conta pelo site do TabNews

- **Estado:** Aceito
- **Data:** 2026-10-24
- **Mudança:** nenhuma (registrada na migração para o SPDD, [`TBL-001`](../../spdd/prompt/TBL-001-202610291905-[Docs]-process-spdd-migration.md); histórico em [decisions.md](../decisions.md))

## Contexto

O TabNews pôs `POST /api/v1/users` atrás do desafio gerenciado do Cloudflare; o pedido do app nunca passa.

## Decisão

- Criar conta é um guia que abre `https://www.tabnews.com.br/cadastro` no Safari em folha (no Mac, no navegador padrão), com os três passos e o aviso dos termos.
- Entrar, ativar e recuperar a senha continuam nativos; sem cadastro na Apple TV.

## Consequências

- O caminho nativo de cadastro saiu do `TablyAPI`.
- Canvas: TBL-005.

## Alternativas consideradas

- **Resolver o desafio no app:** contra o propósito do desafio e frágil.
