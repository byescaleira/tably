# 0006. Ouvir com voz gerada no aparelho

- **Estado:** Aceito
- **Data:** 2026-10-23
- **Mudança:** nenhuma (registrada na migração para o SPDD, [`TBL-001`](../../spdd/prompt/TBL-001-202610291905-[Docs]-process-spdd-migration.md); histórico em [decisions.md](../decisions.md))

## Contexto

Ouvir o post como podcast é do Pro. Vozes do sistema soam robóticas, e treinar vozes num servidor exige GPU e horas.

## Decisão

- Gere a voz no aparelho pelo Pocket TTS (MIT, pesos CC-BY-4.0), que clona uma voz de 5 a 20 s de áudio sem treino.
- A pessoa cria a própria voz no app, gravando ou importando um áudio, com consentimento obrigatório e sem atalho; vozes criadas são privadas.
- Modelos por idioma pelos Background Assets da Apple; as vozes prontas no CloudKit público. Nada na VPS (decisão do usuário, 23/10/2026).

## Consequências

- Nada do texto nem da voz sai do aparelho ou do iCloud da pessoa.
- O player e a barra de progresso dele esperam o redesenho dos controles (ADR 0010).
- Canvas: TBL-008.

## Alternativas consideradas

- **Piper treinado na VPS:** GPU, horas por voz e um servidor para manter.
- **Vozes do sistema:** qualidade abaixo do que vale a assinatura.
