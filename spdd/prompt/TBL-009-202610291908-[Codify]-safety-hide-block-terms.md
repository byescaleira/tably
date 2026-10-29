# Segurança da comunidade: ocultar, bloquear e termos

## Requirements

O TabNews é conteúdo gerado por pessoas, então quem usa o Tably precisa controlar o que vê e saber as regras antes de participar. A pessoa pode ocultar um post, bloquear alguém e aceitar os termos do TabNews na primeira vez que qualifica, comenta, responde ou publica. Tudo isso muda só o que o Tably mostra, no aparelho; nada é enviado ao TabNews. Este canvas registra como isso funciona no código de 2026-10-29, sem propor mudança.

O que a pessoa recebe:

- **Ocultar um post** pelo menu de toque longo de qualquer linha de post e pelo menu "More" do post. O post some do Feed, do Início, da Biblioteca, de Em alta e do perfil da pessoa.
- **Bloquear uma pessoa** pelo menu da linha de post, pelo menu do post, pelo menu de cada comentário e pela barra do perfil. Um guia confirma. Os posts dela somem de todas as listas, os comentários dela viram uma linha "Comment from a blocked person" sem texto (as respostas de outras pessoas ficam na árvore), o perfil dela mostra um aviso com "Unblock" e o Ouvir pula os comentários dela.
- **Desfazer sempre:** os Ajustes têm "Hidden Posts" ("Show Again") e "Blocked People" ("Unblock"); um post aberto por link mostra o aviso com o botão.
- **Termos antes de participar:** na primeira vez, o guia "Before You Join In" aparece antes da ação; "Agree" grava o aceite e "Cancel" descarta a ação.
- **Aviso de cliente não oficial** no Sobre e no rodapé dos Ajustes.
- **Sem denúncia:** a API do TabNews não tem rota de denúncia para quem não modera, e o Tably não cria canal próprio (decisão do usuário, 23/10/2026). O risco com a diretriz 1.2 da App Store fica registrado.

Fora deste canvas: a conta e o Entrar (`TBL-005`), o resto de Participar (`TBL-006`), o Início e a Biblioteca que recebem o filtro (`TBL-007`), a lista de ajustes e o Sobre (`TBL-014`), o silenciar palavras do Pro (`TBL-013`) e o conteúdo do post (`TBL-004`).

Definição de pronto:

- **Given** os posts "a" e "b" de "filipe" **When** a pessoa oculta "a" **Then** `isVisible` é falso para "a", `visible([a, b])` devolve só "b", a lista de ocultos traz a referência de "a"; "Show Again" volta a mostrar e esvazia a lista guardada. Cobre: `LibrarySafetyTests.hiddenPostsLeaveTheListsAndComeBack`.
- **Given** o pedido de bloquear "Ana" **When** o guia abre **Then** `isConfirmingBlock` é verdadeiro e o título é "Block @Ana?"; confirmado, `isBlocked("ana")` vale sem diferenciar maiúsculas, os posts de "ana" saem de `visible`, o bloqueio sobrevive a um novo `LibraryState` e "Unblock" o remove do estado e do banco. Cobre: `LibrarySafetyTests.blockingAsksFirstAndHidesEveryPostOfThePerson`.
- **Given** o guia de bloqueio aberto **When** a pessoa o dispensa com "Cancel" **Then** `blockConfirmed()` não bloqueia ninguém. Cobre: `LibrarySafetyTests.cancellingTheGuideBlocksNobody`.
- **Given** o Feed Relevantes com "a" e "b" de "filipe" **When** a pessoa oculta "a" e depois bloqueia "filipe" **Then** `shownPublications` passa a `["b"]` e depois a vazio, e `publications.count` continua 2. Cobre: `FeedSafetyTests.hiddenPostsAndBlockedPeopleStayOutOfTheFeed`.
- **Given** uma primeira página de 8 posts, 6 deles do bloqueado "spam", e uma segunda com "i" e "j" **When** a rolagem chega ao fim visível **Then** o Feed busca a segunda página e mostra `["a", "b", "i", "j"]` e `hasReachedEnd`; uma primeira página toda filtrada busca a próxima e não vira estado vazio. Cobre: `FeedSafetyTests.aBlockedTailStillLoadsTheNextPage` e `aFullyFilteredPageLoadsTheNextOneAndIsNotEmpty`.
- **Given** "ana" bloqueada, com a resposta "b" de "bia" **When** os comentários carregam **Then** as linhas têm `isBlocked == [true, false]`, a de "ana" mostra "Comment from a blocked person" e não tem documento, e o roteiro do Ouvir lê só "bia". Cobre: `ContentVoteTests.blockedPeopleHaveTheirCommentsHiddenAndThePostNoticed`.
- **Given** o post aberto **When** a pessoa o oculta **Then** `safetyNotice == .hidden` e o aviso "You Hid This Post" tem "Show Again", que o levanta (`nil`); com o autor bloqueado, o aviso é `.blocked("filipe")` e a ação é "Unblock". Cobre: `ContentVoteTests.blockedPeopleHaveTheirCommentsHiddenAndThePostNoticed`.
- **Given** um post oculto e uma pessoa bloqueada **When** a pessoa abre "Hidden Posts" e "Blocked People" **Then** a lista oculta traz "Post a" com "Hidden <idade>", "Show Again" a esvazia e o post volta a ser visível; a lista bloqueada tem o título "Blocked People", o texto "@ana", o ícone `a.circle.fill`, e "Unblock" a esvazia e libera a pessoa. Cobre: `SafetyListModelTests`.
- **Given** o perfil de "filipe" **When** a pessoa bloqueia pela barra do perfil **Then** `canBlock` vale, `isBlocked` fica verdadeiro, o texto do estado vazio cita "@filipe", e "Unblock" desfaz; no perfil próprio `canBlock` é falso. Cobre: `PersonModelTests.aBlockedPersonCanBeUnblockedFromTheProfile`.
- **Given** o banco da Biblioteca **When** um post é ocultado e uma pessoa bloqueada **Then** ambos voltam em `hidden()` e `blocks()` e saem ao serem removidos. Cobre: `LibraryDatabaseTests.keepsHiddenPostsAndBlockedPeople`.
- **Given** os termos ainda não aceitos **When** a pessoa tenta uma ação (`perform`) **Then** a ação não roda e `isAsking` fica verdadeiro; `accept()` fecha o guia, grava o aceite e a ação roda quando o guia termina de fechar (`finish()`); depois, as ações rodam direto e um novo `ParticipationTerms` com os mesmos ajustes já nasce aceito. Cobre: `ParticipationTermsTests.anActionWaitsForTheTermsAndRunsAfterAgreeing`.
- **Given** o guia dos termos **When** a pessoa toca em "Cancel" **Then** a ação pendente é descartada e `isAccepted` continua falso. Cobre: `ParticipationTermsTests.cancellingDropsTheAction`.
- **Given** o guia dispensado e um novo pedido logo em seguida **When** o `finish()` do guia anterior chega atrasado **Then** o pedido novo não é descartado, o guia volta a perguntar e, aceito, só a segunda ação roda. Cobre: `ParticipationTermsTests.aLateDismissKeepsANewerRequest`.
- **Given** os termos não aceitos e a conta ativa **When** a pessoa toca em ▲ num post **Then** nenhuma qualificação sai (0 chamadas), `terms.isAsking` fica verdadeiro e, depois de aceitar, a qualificação roda e o saldo vira 20. Cobre: `ContentVoteTests.theFirstVoteWaitsForTheTerms`.
- **Given** os termos não aceitos **When** a pessoa abre qualquer rota `.compose` (comentar, responder, editar ou publicar) **Then** `TablyNavigation.present` pede os termos antes do Entrar e da folha. Cobre: roteiro de interface `Tably/TablyUITests/SafetyTests.testComposingAsksForTheTermsFirst`; os testes unitários de `NavigationTests` rodam com os termos já aceitos.
- **Given** o guia dos termos **When** abre **Then** o título é "Before You Join In", o texto é "TabNews has zero tolerance for abusive content. When you rate, comment or publish, you follow the TabNews terms of use.", o link é "Read the Terms of Use" (fora da Apple TV) e os botões são "Agree" e "Cancel". Cobre: sem teste unitário; `SafetyTests.testComposingAsksForTheTermsFirst` toca em "Agree".
- **Given** o Feed no iPhone **When** a pessoa segura uma linha, toca em "Hide Post", segura outra, toca em "Block @<autor>" e confirma o guia "Block" **Then** o post oculto some da lista e os Ajustes mostram "Hidden Posts" e "Blocked People" com um "Unblock". Cobre: `SafetyTests.testAPostIsHiddenAndAPersonBlockedFromTheFeed`.

## Entities

```mermaid
classDiagram
  class LibraryState {
    Set~String~ hiddenKeys
    Set~String~ blockedUsernames
    String? pendingBlock
    Int revision
    hide()
    showAgain()
    askToBlock()
    blockConfirmed()
    unblock()
    isVisible()
  }
  class SafetyStore {
    <<protocol>>
    hidden()
    saveHidden()
    removeHidden()
    blocks()
    saveBlock()
    removeBlock()
  }
  class MemorySafetyStore
  class LibraryDatabase
  class HiddenRecord {
    Publication publication
    Date hiddenAt
  }
  class BlockRecord {
    String username
    Date blockedAt
  }
  class ParticipationTerms {
    Bool isAccepted
    Bool isAsking
    termsURL
    perform()
    accept()
    decline()
    finish()
  }
  class ContentModel {
    SafetyNotice? safetyNotice
    canHidePost
    canBlock()
    hidePost()
    block()
  }
  class SafetyNotice {
    hidden
    blocked(username)
  }
  class CommentRow {
    Bool isBlocked
  }
  class PersonModel {
    Bool isBlocked
    canBlock
  }
  class SafetyListModel {
    Kind kind
    HiddenRecord[] hidden
    BlockRecord[] blocked
  }
  class TablyNavigation {
    ParticipationTerms terms
    present(route, isSignedIn)
  }
  LibraryState --> SafetyStore
  SafetyStore <|.. MemorySafetyStore
  SafetyStore <|.. LibraryDatabase
  SafetyStore --> HiddenRecord
  SafetyStore --> BlockRecord
  ContentModel --> LibraryState
  ContentModel --> ParticipationTerms
  ContentModel --> SafetyNotice
  ContentModel --> CommentRow
  PersonModel --> LibraryState
  SafetyListModel --> LibraryState
  TablyNavigation --> ParticipationTerms
```

- **`LibraryState` (extensão `+Safety`):** guarda em memória as chaves dos ocultos e os nomes dos bloqueados em minúsculas, para filtrar sem consultar o banco, e aumenta `revision` a cada mudança para as telas recarregarem.
- **`SafetyStore`, `HiddenRecord`, `BlockRecord`:** o protocolo e os registros; `LibraryDatabase` os guarda (`HiddenEntity` e `BlockEntity`) e `MemorySafetyStore` serve aos testes.
- **`ParticipationTerms`:** o aceite e a ação pendente; guarda `tably.terms.accepted`.
- **`ContentModel.SafetyNotice`:** o aviso do post aberto (`hidden` ou `blocked`) e as regras de quando ocultar ou bloquear aparece.
- **`CommentRow.isBlocked`:** marca o comentário de pessoa bloqueada, sem autor, detalhes nem texto.
- **`PersonModel` e `SafetyListModel`:** o bloqueio pelo perfil e as duas listas dos Ajustes.

## Approach

1. **Estratégia da solução:** ocultar e bloquear moram no banco da Biblioteca, atrás do protocolo `SafetyStore`, e o `LibraryState` mantém o espelho em memória. Cada model de lista aplica o filtro (`FeedModel.shownPublications`, `PersonModel.shownPublications`, `HomeModel`, `LibraryModel`, `ContentModel.commentRows`), e a contagem bruta continua para a paginação. Os termos são um objeto pequeno, `ParticipationTerms`, que guarda a ação pendente e roda quando o guia termina de fechar; o ponto de controle é `TablyNavigation.present` para qualquer `.compose` e `ContentModel.vote`. Os guias de bloqueio e de termos ficam na janela (`blockGuides()` e `termsGuides()`), porque a ação nasce dentro de uma linha de lista.
2. **Decisões:**
   - **Tudo no aparelho e grátis** (`docs/decisions.md`, 22/10/2026 e 23/10/2026): ocultar e bloquear não mudam nada no TabNews e, com o Pro, sincronizam pelo iCloud privado junto da Biblioteca. ADR 0005 (freemium com o Tably Pro, ocultar e bloquear grátis).
   - **Sem denúncia** (decisão do usuário, 23/10/2026): sem rota na API para quem não modera e sem canal próprio. Se a revisão da Apple cobrar a diretriz 1.2, o canal entra depois. ADR 0003 (contrato da API do TabNews).
   - **`SafetyStore` próprio, implementado pelo banco da Biblioteca** (23/10/2026): `HiddenEntity` e `BlockEntity`; nomes comparados sem diferenciar maiúsculas.
   - **Os filtros moram nos models** e a paginação usa a lista visível (correção da revisão da fase 8, 23/10/2026): se uma página nova não traz nada visível, o Feed e o perfil buscam até mais 3; a primeira, toda filtrada, já busca a próxima; o estado vazio decide pela lista visível.
   - **Menus em `PublicationLink` e nos menus do post e de cada comentário** (23/10/2026); a própria conta e a Apple TV não oferecem as ações. Só posts são ocultados; comentários só são bloqueados (por quem os escreveu).
   - **Termos verificados em `TablyNavigation.present` e em `ContentModel.vote`** (23/10/2026), pedidos antes do Entrar para não disputar a tela com outra folha; um `finish()` atrasado não descarta um pedido novo.
   - **Textos verdadeiros no Sobre** (23/10/2026): saíram os textos do template; entrou o aviso de cliente não oficial.
   - **Apple TV só consome** (ADR 0004): lá não há ocultar nem bloquear, mas o que foi sincronizado no Pro vale.
   - **Termos do TabNews por link:** o guia aponta para `https://www.tabnews.com.br/termos-de-uso` (fora da Apple TV).
3. **Tratamento de erros:**
   - **Banco:** as gravações usam `try?`; se falham, o filtro em memória continua valendo na sessão e some ao reabrir (sem aviso).
   - **Termos cancelados:** a ação pendente é descartada e nada é mostrado.
   - **Bloqueio de si mesmo:** `canBlock` é falso para a própria conta (comparação sem diferenciar maiúsculas) e a ação não aparece.
4. **Riscos:**
   - **Revisão da Apple (diretriz 1.2) sem denúncia** → risco registrado; a resposta é acrescentar o canal se a revisão pedir (decisão do usuário).
   - **Filtro esquecido numa lista nova** → cada lista chama `visible` ou `isVisible`; o `ContentModel.commentRows` e o Ouvir usam `row.author`, que é nulo quando bloqueado.
   - **Ponto de entrada de participação sem os termos** → os dois pontos de controle são testados só em parte (veja "Sem teste").
5. **Known divergences** (o que diverge do playbook `byescaleira-sdd`; nada foi corrigido):
   - **`.fontDesign(.rounded)`** em `ContentScreen`, que mostra o aviso de segurança do post; o playbook pede Bricolage nas ênfases e SF Pro no corpo. Coberto por `allow.display-font` até a fase B.
   - **Cópias de peças que existem no byescaleira-kit:** `GuideSheet`, `GuideAction`, `GuidePage` (o guia de bloqueio e o dos termos), `EmptyStateView` e `AdaptiveRow` (as listas dos Ajustes). Saem na fase B.
   - **Lógica de segurança no `LibraryState`, em `FeatureCore`:** a extensão `+Safety` divide o tipo com histórico e filtros (veja `TBL-007`), e `BlockGuides` e `TermsGuides` são `ViewModifier` do `FeatureCore`; os textos do guia de bloqueio (`blockGuideTitle`, `blockGuideMessage`) moram no `LibraryState`, não numa extensão `+Text`.
   - **Decisão de menu na view:** `PublicationLink.canModerate` (própria conta, comentário e Apple TV) mora na view, enquanto o `ContentModel` e o `PersonModel` guardam a regra equivalente no model.
   - **Sem teste:** `TermsGuide` (textos e link), `BlockGuides`, `PublicationLink` (menu e ações do VoiceOver), `TablyNavigation.present` com os termos não aceitos (os testes unitários usam termos aceitos), `LibraryModel` e `HomeModel` filtrando ocultos e bloqueados, `TopicModel`, os textos do aviso do post e do Sobre; a falha de gravação do banco; a sincronização dos ocultos e bloqueados pelo iCloud.
   - **Sem denúncia:** a diretriz 1.2 pede denunciar conteúdo; o app oferece só ocultar e bloquear no aparelho.
   - **Spec congelada desatualizada:** a `docs/safety.md` cita o texto "Tably is an independent app. It isn't made by or affiliated with TabNews." e a mensagem dos termos "o TabNews não tolera conteúdo abusivo"; o código usa "Tably is an independent app and isn't affiliated with TabNews." nos Ajustes, "An independent app. It isn't made by or affiliated with TabNews." no Sobre e "TabNews has zero tolerance for abusive content. When you rate, comment or publish, you follow the TabNews terms of use." nos termos. Vale o código.

## Structure

Targets e arquivos reais, em `TablyKit/Sources` e `TablyKit/Tests`:

- **`TablyDomain`:** `Repositories/SafetyStore.swift` (`HiddenRecord`, `BlockRecord`, `SafetyStore`, `MemorySafetyStore`).
- **`TablyData`:** `Library/LibraryDatabase+Safety.swift` e `HiddenEntity`/`BlockEntity` em `LibraryEntities.swift`.
- **`FeatureCore`:** `Safety/ParticipationTerms.swift` e `TermsGuide.swift` (`termsGuides()`); `Library/LibraryState+Safety.swift` e `BlockGuide.swift` (`blockGuides()`); `Navigation/TablyNavigation.swift` (`terms`, `present`, `sheetClosed`); `Publications/PublicationLink.swift` (menu de ocultar e bloquear).
- **`FeatureContent`:** `ContentModel+Safety.swift`, `ContentModel+Comments.swift` e `CommentRow.swift` (comentário bloqueado), `ContentComments.swift` (menu do comentário), `ContentScreen.swift` (menu "More" e `ContentSafetyNotice`).
- **`FeatureFeed`:** `FeedModel.swift` (filtro e paginação), `PersonModel.swift` e `PersonScreen.swift` (bloqueio pelo perfil).
- **`FeatureHome`, `FeatureLibrary`, `FeatureSearch`:** `HomeModel+Library.swift`, `LibraryModel.swift` e `TopicModel.swift` aplicam `isVisible`.
- **`FeatureSettings`:** `SafetyListModel.swift` e `SafetyScreens.swift` (seção "Content", "Hidden Posts" e "Blocked People"); `SettingsScreen.swift` e `AboutScreen.swift` (aviso de cliente não oficial).
- **`AppShell`:** `MainScreen.swift` aplica `blockGuides()` e `termsGuides()`; `RouteScreen.swift` passa `navigation.terms` ao `ContentModel`.
- **App:** `Tably/TablyUITests/SafetyTests.swift`.
- **Testes:** `FeatureCoreTests` (`LibrarySafetyTests`, `ParticipationTermsTests`, `NavigationTests`), `FeatureFeedTests` (`FeedSafetyTests`, `PersonModelTests`), `FeatureContentTests/ContentVoteTests`, `FeatureSettingsTests/SafetyListModelTests`, `TablyDataTests/LibraryDatabaseTests`.

## Operations

1. **Registros e banco:** `HiddenRecord` e `BlockRecord` no domínio; `LibraryDatabase` implementa `SafetyStore` com um registro por post e por nome em minúsculas, apagando duplicatas ao ler e ao gravar; `MemorySafetyStore` guarda em memória. Verificação: `LibraryDatabaseTests.keepsHiddenPostsAndBlockedPeople`.
2. **Estado:** `LibraryState.hide`, `showAgain`, `askToBlock`, `blockConfirmed`, `unblock`, `isVisible`, `visible`, `isHidden`, `isBlocked`, `hiddenRecords` e `blockRecords`; `load` preenche as chaves ao abrir o app. Depende de: 1. Verificação: `LibrarySafetyTests`.
3. **Filtros nas listas:** `FeedModel` e `PersonModel` expõem `shownPublications` e buscam a próxima página quando a visível fica vazia; `HomeModel`, `LibraryModel` e `TopicModel` filtram com `isVisible`; `ContentModel` marca `isBlocked` e esconde autor, detalhes e texto do comentário e do Ouvir. Depende de: 2. Verificação: `FeedSafetyTests`, `PersonModelTests` e `ContentVoteTests.blockedPeopleHaveTheirCommentsHiddenAndThePostNoticed`.
4. **Aviso do post e menus:** `ContentModel.safetyNotice`, `canHidePost`, `canModeratePost`, `canBlock`, `hidePost`, `block` e `liftSafetyNotice`; `PublicationLink` e os menus do post e dos comentários chamam essas ações. Depende de: 2. Verificação: `ContentVoteTests`, `SafetyTests.testAPostIsHiddenAndAPersonBlockedFromTheFeed`.
5. **Listas dos Ajustes:** `SafetyListModel` carrega, mostra os textos e refaz `showAgain` e `unblock`. Depende de: 2. Verificação: `SafetyListModelTests`.
6. **Termos:** `ParticipationTerms.perform` roda a ação ou a guarda e abre o guia; `accept` grava `tably.terms.accepted`; `decline` fecha; `finish` roda a pendente só se aceita; `TablyNavigation.present` e `ContentModel.vote` chamam `perform`; `TermsGuides` e `BlockGuides` desenham os guias. Verificação: `ParticipationTermsTests`, `ContentVoteTests.theFirstVoteWaitsForTheTerms`, `SafetyTests.testComposingAsksForTheTermsFirst`.

## Norms

- **Arquitetura:** o estado e as regras ficam em tipos `@MainActor @Observable` (`LibraryState`, `ParticipationTerms`, `ContentModel`, `PersonModel`, `SafetyListModel`); as views só desenham e chamam ações. As features não se importam: a ação de bloquear passa por `LibraryState`, e a de participar, por `TablyNavigation`.
- **Código:** zero comentários, zero warnings, Swift Testing para a lógica; as chaves de `UserDefaults` ficam num `enum Key` privado do tipo que as usa.
- **Textos:** chaves em inglês no catálogo de 10 idiomas; os guias usam `GuideSheet`; termos fixos "Hide Post", "Block @<nome>", "Unblock", "Show Again", "Agree" e "Cancel".
- **Design:** confirmação de bloqueio e termos por guia; o aviso do post é um estado vazio animado (`.privacy`) com botão principal; a lista vazia usa `.block`; toque longo, deslizar e ações do VoiceOver para as mesmas ações.
- **Apple TV só lê:** `canModerate`, `canBlock` e `canModeratePost` são falsos no tvOS; lá os bloqueios e ocultos sincronizados valem.
- **Verificação:** `scripts/test.sh --affected` por commit; os testes de interface aceitam os termos por `-tably.terms.accepted YES`.

## Safeguards

- **Funcional:**
  - Ocultar e bloquear não mudam nada no TabNews e não notificam ninguém; só o que o Tably mostra.
  - O nome bloqueado é comparado sem diferenciar maiúsculas; a própria conta nunca vê as ações de ocultar ou bloquear em seu conteúdo.
  - Comentário não se oculta; só se bloqueia quem o escreveu. As respostas de outras pessoas a um comentário bloqueado continuam na árvore.
  - Os termos são pedidos uma vez e nunca de novo depois do aceite; cancelar descarta a ação pendente.
  - Ocultar e "Show Again" são imediatos e sem confirmação; bloquear sempre confirma; "Unblock" não confirma.
  - O guia dos termos nunca aparece junto com outra folha: ele fecha antes de a ação pendente rodar.
  - Uma página inteira filtrada nunca trava a rolagem do Feed nem do perfil: busca a seguinte (até 3 vezes).
- **Desempenho:**
  - O filtro usa conjuntos em memória (`hiddenKeys`, `blockedUsernames`), sem consultar o banco por linha.
  - A paginação do Feed e do perfil busca no máximo 3 páginas extras quando a nova não traz nada visível.
- **Segurança e privacidade:**
  - Ocultos e bloqueados ficam no aparelho; com o Pro e fora do simulador sincronizam só pelo iCloud privado da própria pessoa, junto da Biblioteca. Nada é enviado ao TabNews nem a servidor do Tably.
  - O registro de um oculto guarda o `Publication` em JSON, com título e autor, no aparelho.
  - A lista de bloqueados e a de ocultos nunca saem do aparelho nem entram em logs; o código desta área não escreve logs.
  - O aceite dos termos é uma marca local (`tably.terms.accepted`), sem identificar a pessoa.
- **Integração e compatibilidade:**
  - Chave de `UserDefaults`: `tably.terms.accepted` (booleano); renomear pede os termos de novo a todos. Argumentos de interface: `-tably.terms.accepted YES|NO`.
  - Esquema `TablyLibrary` (`iCloud.tably`): `HiddenEntity` (`key`, `payload`, `hiddenAt`) e `BlockEntity` (`username`, `blockedAt`), com valor padrão em todo atributo; mudar isso **QUEBRA** a sincronização.
  - Link dos termos: `https://www.tabnews.com.br/termos-de-uso` (`ParticipationTerms.termsURL`).
  - Chaves de texto em inglês, como "Before You Join In", "Read the Terms of Use", "Hide Post", "You Hid This Post", "You Blocked @<nome>", "Hidden Posts", "Blocked People", "Comment from a blocked person" e "Block @<nome>?"; renomear sem o `scripts/strings.sh` deixa as traduções órfãs.
  - O `PublicationLink` é usado por todas as listas: mudar o menu muda o Feed, o Início, a Biblioteca, o perfil e a busca.
- **Fora do escopo:**
  - Denunciar conteúdo, bloquear no TabNews, silenciar uma conversa e moderar como administrador.
  - Compartilhar ou exportar as listas de ocultos e bloqueados.
  - Ocultar ou bloquear na Apple TV.
  - Os termos de uso do Tably e a política de privacidade (links no `Info.plist`, passo do usuário).
  - Silenciar palavras (Pro), que é o filtro de `LibraryState+Filters`.
