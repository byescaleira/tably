# Fase 11: Tably Pro (histórico)

Congelada em 29/10/2026; a verdade atual está em [`spdd/prompt/TBL-013-202610291906-[Codify]-pro-subscription-and-paywall.md`](../spdd/prompt/TBL-013-202610291906-[Codify]-pro-subscription-and-paywall.md).

O Tably é freemium (brief, 20/10/2026). Tudo o que o site do TabNews faz continua grátis no app: ler, qualificar, comentar, publicar, editar, o perfil, ocultar e bloquear, traduzir, as Fontes até 3, a nuvem Em alta, widgets e Atalhos. O Pro fica com o que só o app oferece. Esta fase troca a flag de prévia (`pro`, "Tably Pro Preview") por uma assinatura de verdade, seguindo `monetization.md` do byescaleira-sdd e o código do Cashly.

## Decisões do usuário (24/10/2026)

- **Planos:** Mensal R$ 14,90 e Anual R$ 99,90, os dois com 7 dias grátis para quem nunca assinou, e outros países no equivalente automático da Apple. O Anual fica no nível 1 do grupo e o Mensal no 2, como já está no `Tably.storekit`. Não há plano vitalício.
- **Alertas de respostas são grátis.** Eles vão para a fase 12, com as notificações. O Pro fica com os filtros.
- **Só a assinatura, sem Loja avulsa.** Os temas e os ícones extras ficam dentro do Pro.
- **Leitura offline no Pro:** os posts salvos ficam baixados com os comentários e as imagens, numa lista Salvos da Biblioteca, sincronizada pelo iCloud. O cache automático de hoje (feed e posts abertos) continua grátis.

## Grátis × Pro

| Grátis para sempre | Tably Pro |
| --- | --- |
| Ler, qualificar, comentar, publicar, editar e excluir, perfil | **Salvos e leitura offline:** salvar posts, baixados com comentários e imagens, sincronizados pelo iCloud |
| Ocultar posts e bloquear pessoas, termos | **Filtros:** silenciar palavras e temas no Feed, no Início e no Em alta |
| Traduzir posts e comentários | **Fontes sem limite** (o grátis vai até 3) |
| Fontes até 3, Em alta, Biblioteca no aparelho | **Biblioteca no iCloud:** curtidos, lidos, qualificados, Fontes e filtros em todos os aparelhos |
| Widgets, Atalhos, Siri, notificações de respostas (fase 12) | **Temas e ícones exclusivos** |
| Cache automático para ler o que já abriu sem rede | **Ouvir** com as vozes, enquanto a flag remota `voices` estiver ligada |

- **A tabela do paywall mostra exatamente o que o portão bloqueia.** O resumo com Foundation Models (fase 13) só entra no paywall quando existir.
- **Ao perder o Pro, nada some.** Os salvos continuam na lista, e os já baixados continuam legíveis; salvar novos pede o Pro. As Fontes além de 3 continuam lidas, e adicionar novas pede o Pro. Os filtros param de valer, mas ficam guardados. O ícone e o tema exclusivos voltam ao padrão. A sincronização pelo iCloud para, e os dados ficam no aparelho.

## Etapas

### 11.1 Loja e portão

- **Domínio** (`TablyDomain/Store`): `Entitlement`, `ProSubscription` (com `renewalTolerance`, `grantsPro`, `scheduledPlan`), `ShopItem` só com os dois planos (`tably.pro.monthly`, `tably.pro.yearly`) e `planLevel`, `StoreState` e `ProRule`.
- **`FeatureStore`** portado do Cashly:
  - `StoreClient` com `StoreKitClient` (só transações verificadas, visionOS com `purchase(confirmIn:)`);
  - `StoreModel` com `start()`, `refresh()` agendado para o fim do acesso e ao voltar ao primeiro plano, e um caminho de compra só (`buy(_:)`, `subscribe()`, `switchPlan()`, `restoreQuietly()`);
  - lembrete 2 dias antes do fim do teste;
  - simulação no menu de desenvolvedor (Real, Free, Trial, Pro, Renewal Off, Downgrade Scheduled, Grace Period, Billing Retry), só em Debug.
- **Portão** (`FeatureCore/Store`): `ProAccess` no ambiente (`\.pro`, com `isPro`, `isOnHold`, `perform`, `present`), `ProOnly`, `ProShowcaseSection` e `ProPitch`. Ele é montado na janela com o `StoreModel` e a flag remota `pro`.
- **A flag `pro` muda de sentido:** deixa de ser "Tably Pro Preview" (desligada por padrão) e vira o interruptor do portão (ligada por padrão). Desligada, todo mundo é Pro, o que serve para testes e como emergência na revisão. Os sete pontos que hoje leem a flag passam a ler o `ProAccess`: Fontes, Ouvir, Guias, Início "Para você", Ajustes e o resumo.
- **Sincronização da Biblioteca pelo iCloud** segue o portão. O `LibraryDatabase` já abre com o container quando é Pro; a decisão passa a sair do `ProRule` na abertura.

### 11.2 Paywall e Ajustes › Tably Pro

- **`PaywallScreen`**, sem `SubscriptionStoreView`:
  - herói com a animação `pro` (nova, gerada no `scripts/animations.py`), "Tably Pro" e uma frase do que o Pro soma;
  - tabela Grátis × Pro com as linhas acima;
  - linha do tempo do teste, só para quem é elegível;
  - cartões dos planos, com o Anual primeiro e pré-selecionado, e o selo "Best value" com a economia contra 12 mensalidades;
  - botão "Start 7-day free trial" ou "Subscribe";
  - rodapé com Restore, Redeem Code, Terms e Privacy.
- **Ajustes › Tably Pro** mostra as sete situações da referência (assinado, renovação desligada, downgrade agendado, teste, carência, nova tentativa, expirado), troca de plano numa `PlanSwitchScreen` e o Gerenciar assinatura. A seção "Tably Pro Preview" sai.
- **Onde o paywall aparece:**
  - oferta automática no máximo a cada 7 dias, depois do onboarding, sem Pro e fora de "On Hold";
  - um `ProShowcaseSection` por tela:
    - Biblioteca: Salvos e iCloud;
    - Fontes: no limite de 3;
    - Ajustes › Filtros;
    - Aparência: temas e ícones;
  - os botões Pro (Salvar, Ouvir, Adicionar a 4ª fonte) chamam `pro.perform` e avisam o VoiceOver com "Requires Tably Pro".
- **Testes:** `FakeStoreClient` nos testes do pacote (`FeatureStoreTests`) e o `TablyStoreTests` hospedado (`scripts/store-test.sh`) com compra, teste, troca de plano e restauração sobre o `Tably.storekit`.

### 11.3 Salvos e leitura offline

- **Salvar** (`bookmark`) no post e no menu da linha, pelo `pro.perform`. Ele fica em `SavedEntity` no `LibraryDatabase`, com chave `username/slug`, e sincroniza pelo iCloud no Pro.
- **Baixar:** o post completo, a árvore de comentários e as imagens do markdown vão para uma pasta própria de Application Support (`Saved/<chave>/`), que não é cache e não é apagada pelo sistema. Há um indicador de progresso e uma nova tentativa quando a rede voltar. Em outro aparelho, o salvo sincronizado baixa sozinho.
- **Biblioteca › Salvos** é a primeira lista do menu da Biblioteca, com o estado "Downloaded", "Downloading…", "Waiting for a connection" ou "Couldn't download" em cada linha. Remover apaga os arquivos. Sem o Pro, a lista mostra o convite (`ProShowcaseSection(.library)`).
- **Leitura:** sem rede, o post salvo abre do disco, com os comentários e as imagens. Com rede, ele abre da rede como qualquer post. O arquivo é baixado de novo quando a cópia falhou ou ficou sem imagens por falta de rede, ao voltar ao app.
- **Tamanho:** o rodapé de Salvos diz quanto os downloads ocupam, e o menu da Biblioteca tem "Remove All Saved", que apaga os salvos e os arquivos (confirmado num guia).

### 11.4 Temas e ícones

- **Ícones:** uma coleção "Pro" de ícones alternativos (gerados no `scripts/app-icon.py`, no estilo do ícone atual) no seletor de Ajustes › Aparência, com o chip "Pro". Sem o Pro, tocar abre o paywall. Ao perder o Pro, o ícone volta ao padrão.
- **Temas:** cores de destaque e temas de leitura exclusivos no seletor de Aparência (`ThemeSection`), com o chip "Pro". O tema do leitor muda o fundo e o texto do post: Sépia, Papel e Noite. Ao perder o Pro, volta ao padrão.

### 11.5 Filtros

- **Silenciar palavras e temas:** uma lista de termos, digitados ou vindos do Em alta (tocar e segurar um tema › "Mute"), que esconde do Feed, do Início, do Em alta e das Fontes os posts e artigos cujo título os contém. A comparação ignora maiúsculas e acentos e usa palavra inteira.
- **Ajustes › Filtros** tem a lista, adicionar e remover, e um interruptor por lugar (Feed, Início, Em alta, Fontes).
- **Os filtros moram no `LibraryState`**, junto de ocultar e bloquear (que continuam grátis), e sincronizam pelo iCloud no Pro.
- **Transparência:** o rodapé do Feed diz "N posts hidden by your filters" e leva à lista.

## Fora desta fase

- **Alertas de respostas:** grátis, na fase 12.
- **Resumos com Foundation Models:** fase 13.
- **App Store Connect:** produtos, preços, textos curtos e capturas de revisão ficam com o usuário, no lançamento (fase 14).

## Testes

- `ProSubscriptionTests` e `StoreModelTests` com o `FakeStoreClient`: compra, pendente, cancelada, teste → ativo → expirado, carência, nova tentativa, renovação desligada, troca de plano, reembolso, restaurar, oferta a cada 7 dias e simulação.
- `TablyStoreTests` (hospedado): catálogo, assinar com teste, upgrade e downgrade, restaurar.
- Salvos: salvar e remover, baixar com comentários e imagens, abrir offline, perder o Pro mantém os baixados, sincronizado baixa.
- Filtros: palavra inteira, acentos, cada lugar, contagem de escondidos.
- Temas e ícones: o portão, a volta ao padrão ao perder o Pro.
- Testes de interface: o paywall pela 4ª fonte, salvar e ler offline, um filtro escondendo um post, e a troca de tema, em claro e escuro AX3.
