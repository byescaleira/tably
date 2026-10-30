# 0011. Design, componentes e idioma vêm do byescaleira-kit

- **Estado:** Aceito ("pode gerar tudo", 2026-10-29)
- **Data:** 2026-10-29
- **Mudança:** [`TBL-018`](../../spdd/prompt/TBL-018-202610292000-[Refactor]-design-kit-adoption-bricolage-os26.md)

## Contexto

O `TablyDesignSystem` e parte do `FeatureCore` e do `TablyDomain` eram cópias do template do `apple-sdd`, e cada app divergiu na sua cópia. O pacote Swift `byescaleira` (repositório privado `byescaleira/byescaleira-kit`) passou a ser a referência em código das diretrizes de design, plataforma e acessibilidade, e o Fiscal já o adotou ([pedido do usuário](../../spdd/analysis/TBL-001-202610291841-[Analysis]-workspace-and-kit-adoption.md): "pode adequar o projeto, junto com o byescaleira-kit spm").

## Decisão

- O `TablyKit` depende do kit: `ByescaleiraDesign`, `ByescaleiraAccessibility` e `ByescaleiraPlatform` reexportados pelo `TablyDesignSystem`; `ByescaleiraUI` pelo `FeatureCore` (e `ByescaleiraAnimation` usado pelo `TablyAnimationView`); `ByescaleiraFoundation` pelo `TablyDomain`. A Lottie passa a vir do kit.
- Até a versão `0.6.0` do kit existir (tag com o ok do usuário), a dependência é por revisão da `development` do kit; depois, `from: "0.6.0"`.
- No Tably fica só o que é do Tably: `tablySky`, os temas de leitura, os tamanhos próprios, o confete e os nomes das animações. Peça genérica nova ou correção numa peça do kit vai para o kit. As lacunas achadas na adoção já foram para o kit: o Sky do Tably no `RetroColor` (#16), o alinhamento do `FlowLayout` (#17) e os textos vindos do model, o `isDismissible` dos guias e o cabeçalho do `GuidePage` (#19).
- Os scripts carregam `scripts/kit-access.sh`, que passa a conta `byescaleira` do `gh` só no ambiente do comando e usa `-scmProvider system` no `xcodebuild`.

## Consequências

- Correções de componente chegam ao Tably por uma revisão ou versão nova do kit, sem copiar código.
- Quem clonar o Tably sem acesso ao kit não compila; o Xcode Cloud precisa de acesso ao `byescaleira/byescaleira-kit` (passo do usuário no App Store Connect).
- Os testes das peças que foram para o kit saem do Tably e passam a valer lá.
- As chaves de texto das peças do kit saem do catálogo do Tably como obsoletas; o kit traz as traduções dele.

## Alternativas consideradas

- **Manter as cópias:** é o que fez os apps divergirem, e a auditoria nova barra a fonte.
- **Kit copiado como subpasta:** compila sem acesso, mas volta a divergir.
