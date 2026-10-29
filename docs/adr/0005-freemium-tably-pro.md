# 0005. Freemium com o Tably Pro

- **Estado:** Aceito
- **Data:** 2026-10-24
- **Mudança:** nenhuma (registrada na migração para o SPDD, [`TBL-001`](../../spdd/prompt/TBL-001-202610291905-[Docs]-process-spdd-migration.md); histórico em [decisions.md](../decisions.md))

## Contexto

O brief definiu o Tably como freemium. O uso de todo dia (ler, participar, widgets, Siri) não pode ser pago.

## Decisão

- Grátis para sempre: ler, conta, participar, widgets, App Intents, Siri, Atalhos, tradução e alertas de respostas.
- Tably Pro: Mensal R$ 14,90 e Anual R$ 99,90, 7 dias grátis para quem nunca assinou, Anual no nível 1, sem vitalício (decisão do usuário, 24/10/2026). Entra: salvos offline e sincronização pelo iCloud, temas e ícones exclusivos, filtros, Fontes além de 3, Ouvir e Foundation Models.
- Uma regra só para "é Pro" (`StoreState`/`ProRule`), portão `ProAccess` no ambiente e a flag `pro` como interruptor do portão.
- Ao perder o Pro nada some: o que é exclusivo volta ao padrão sem apagar a escolha.

## Consequências

- Os preços por país e os produtos ficam no App Store Connect, com o usuário.
- Canvas: TBL-013.

## Alternativas consideradas

- **App pago:** afasta a comunidade do TabNews.
- **Vitalício:** receita única que não sustenta a manutenção.
