# 0013. Sistema mínimo 26 com o que é do 27 atrás de `#available`

- **Estado:** Aceito ("pode gerar tudo", 2026-10-29)
- **Data:** 2026-10-29
- **Mudança:** [`TBL-018`](../../spdd/prompt/TBL-018-202610292000-[Refactor]-design-kit-adoption-bricolage-os26.md)

## Contexto

O Tably nasceu com o mínimo 27 em iOS, macOS, tvOS e visionOS. A regra 13 da constituição, que vale para todos os apps do workspace desde 2026-10-28, pede o mínimo 26, compilando com o SDK mais novo. O kit também exige 26.

## Decisão

- Mínimo 26 no `TablyKit/Package.swift` e nos alvos do projeto; `MARKETING_VERSION` `1.0.0`.
- O que é do 27 fica atrás de `#available`, com alternativa no 26:
  - aba Busca: `.prominent` no 27 e `.search` no 26;
  - áudio do Ouvir: `connectNode` e `playAudio()` no 27, `connect` e `play()` no 26;
  - gravação da própria voz: `installAudioTap` no 27, `installTap` no 26;
  - pausa por interrupção: `didBecomeInactiveNotification` no 27, `interruptionNotification` no 26;
  - resgate de código: `offerCodeRedemption(options:)` no 27, sem opções no 26;
  - mini player na barra das abas: `tabViewBottomAccessory(isEnabled:)` do 26.1, e no 26.0 o acessório sempre presente com o player só quando há o que tocar.

## Consequências

- O app alcança quem ainda está no 26.
- Esta máquina só tem o runtime 27.1: os caminhos do 26 só foram compilados, não rodados.
- No 26.0 o acessório da barra pode aparecer vazio enquanto nada toca.

## Alternativas consideradas

- **Manter o 27:** contraria a constituição e corta quem não atualizou.
