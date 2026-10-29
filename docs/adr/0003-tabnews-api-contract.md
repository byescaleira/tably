# 0003. Contrato da API do TabNews pelo código oficial

- **Estado:** Aceito
- **Data:** 2026-10-20
- **Mudança:** nenhuma (registrada na migração para o SPDD, [`TBL-001`](../../spdd/prompt/TBL-001-202610291905-[Docs]-process-spdd-migration.md); histórico em [decisions.md](../decisions.md))

## Contexto

O Tably é um cliente não oficial. Não há servidor de teste do TabNews nem documentação formal da API; o comportamento real está no código aberto do TabNews.

## Decisão

- Use o código oficial do TabNews (commit `11aa57b`) como contrato: 34 rotas tipadas no `TablyAPI`, sem dependências, com o `TabNewsTransport` como único protocolo e respostas gravadas como fixtures nos testes.
- Sessão pelo cookie `session_id`, guardada no Keychain pela camada de dados; o cliente não guarda sessão e os cookies automáticos da `URLSession` ficam desligados.
- "Sessão expirada" é o 401 que apaga o cookie (`TabNewsError.sessionExpired`), nunca a mensagem do erro.
- Atributos de resposta tolerantes (opcionais) e enums com `.unknown` para valores novos.

## Consequências

- Mudança no TabNews só aparece em produção: o contrato é revisto contra o código oficial quando algo quebra.
- Canvas da capacidade: TBL-002.

## Alternativas consideradas

- **Raspar o site:** frágil e contra o uso esperado.
- **Servidor próprio intermediário:** custo e dado da pessoa passando por nós.
