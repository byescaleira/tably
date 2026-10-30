# Participar do TabNews: qualificar, comentar, publicar, editar e excluir

## Requirements

Quem lê o TabNews no Tably quer participar sem trocar de app: dar tabcoins a um post ou comentário, responder, publicar um post, editar e excluir o que é seu. Cada ação precisa da conta e dos termos na hora certa, e nunca pode perder o texto de quem escreve. Este canvas registra como isso funciona no código de 2026-10-29, sem propor mudança.

O que a pessoa recebe:

- **Qualificar** com as setas do post e de cada comentário. O saldo muda na hora e volta se o TabNews recusar.
- **Comentar e responder** numa folha de formulário com campo em markdown que ganha forma enquanto a pessoa digita.
- **Publicar** um post novo (título, fonte opcional, texto) e **salvar como rascunho no TabNews**.
- **Editar e excluir** o que é seu, com o texto atual buscado do TabNews.
- **Rascunho no aparelho**, salvo sozinho por alvo e por conta, que volta ao reabrir e só sai ao enviar ou descartar.
- **Tela Drafts**, com os rascunhos do aparelho e os enviados ao TabNews.

Fora deste canvas: os termos antes de participar (`TBL-009`), a conta e o Entrar (`TBL-005`), o leitor do post (`TBL-004`), o saldo no painel (`TBL-007`) e o renderizador de markdown (`TBL-003`).

Definição de pronto:

- **Given** o post "1" com 12 tabcoins, conta ativa e termos aceitos **When** a pessoa toca em "Rate Up" **Then** o saldo aparece na hora, a chamada ao repositório acontece uma vez e o saldo final é 20 (os totais devolvidos pelo TabNews), sem erro, com `celebrations == 1` e `celebratedID == "1"`. Cobre: `ContentVoteTests.aVoteShowsAtOnceAndKeepsTheNewTotals`.
- **Given** os totais `TabcoinTotals(balance: 5, credit: 6, debit: -1)` **When** a qualificação otimista roda **Then** ▲ dá `(6, 7, -1)` e ▼ dá `(4, 6, -2)`. Cobre: `ContentVoteTests.theOptimisticTotalsMoveOneStep`.
- **Given** o comentário "a" com 1 tabcoin e um TabNews que recusa o voto **When** a pessoa toca em "Rate Down" **Then** o saldo volta a 1, a linha de erro diz "You've rated this too many times. Try again in 72 hours.", e não há `celebrations`. Cobre: `ContentVoteTests.aRefusedVoteGoesBackAndSaysWhy`.
- **Given** uma resposta 400 sem código da rota de qualificar, uma 422 `RATE_CONTENT:NOT_ENOUGH` e uma 422 `TABCOINS:OWN_CONTENT` **When** o repositório traduz **Then** os erros são `voteLimit`, `notEnoughTabcoins` ("You don't have enough tabcoins to rate this.") e `ownContent` ("You can't rate your own content."). Um 400 com outra mensagem vira `rejected` com o texto do servidor. Cobre: `TabNewsPublicationRepositoryTests.aRefusedVoteSaysWhy` e `aVoteRefusedForAnotherReasonKeepsTheServerMessage`.
- **Given** uma qualificação cancelada no meio **When** a tarefa é cancelada **Then** o saldo volta ao valor anterior e nenhum erro aparece. Cobre: `ContentVoteTests.aCancelledVoteGoesBackWithoutAnError`.
- **Given** a pessoa sem conta, no post "1" com 12 tabcoins **When** toca em ▲ **Then** `accountRequest == 1`, nenhuma chamada sai, e depois de entrar (`.signedIn`) o voto pendente roda e o saldo vira 20. Se a folha de Entrar fecha sem conta, `cancelPendingAction` descarta o voto e o saldo continua 12. Cobre: `ContentVoteTests.withoutAnAccountTheVoteWaitsForSignIn` e `closingSignInWithoutAnAccountDropsTheVote`.
- **Given** o post "1" escrito por "filipe" e a conta "filipe" **When** a tela decide as setas **Then** `canVote(on: "1")` é falso, só o saldo aparece e `vote` não chama o repositório; o comentário "a" de outra pessoa continua votável. Cobre: `ContentVoteTests.yourOwnContentShowsOnlyTheBalance`.
- **Given** os termos ainda não aceitos **When** a pessoa qualifica **Then** nenhuma chamada sai e `terms.isAsking` fica verdadeiro; depois de `accept()` e `finish()` a qualificação roda e o saldo vira 20. Cobre: `ContentVoteTests.theFirstVoteWaitsForTheTerms`.
- **Given** o post "1" e o comentário "a" de "ana" **When** a pessoa responde a "a" **Then** `composeRequest == .reply(parentID: "a", author: "ana")`, `takeComposeRequest()` devolve o alvo e zera o pedido. Sem conta, o pedido existe e a navegação cuida do Entrar. Cobre: `ContentReplyTests.replyingOpensTheComposerForThatComment` e `withoutAnAccountTheReplyGoesThroughSignIn`.
- **Given** uma resposta publicada ao comentário "a" **When** a tela observa `lastPublished` **Then** o comentário entra uma só vez na árvore (linhas "a", "b", com "b" em `depth == 1`), recebe o foco, `commentCount` sobe 1 e o texto vira documento. Um comentário no post vai ao fim (`["a", "c"]`), e uma resposta de outra conversa é ignorada. Cobre: `ContentReplyTests.aPublishedReplyJoinsTheTreeOnce`, `aCommentOnThePostGoesToTheEnd`, `aReplyFromAnotherThreadIsIgnored`.
- **Given** a falha ao carregar os comentários **When** chega uma resposta publicada **Then** os comentários são recarregados e, ainda offline, `commentsFailure == .offline` e `focusedCommentID == nil`. Cobre: `ContentReplyTests.aReplyWhileTheCommentsFailedReloadsThem`.
- **Given** um post novo sem texto **When** a pessoa preenche **Then** `canSend` só fica verdadeiro com título e corpo; a fonte "github.com" bloqueia e mostra `sourceError`, "https://github.com/apple/swift" libera, e um título de 256 caracteres mostra `titleError` ("Use up to 255 characters in the title."). As regras são título 1 a 255, corpo 1 a 20.000 e fonte http ou https com host e até 2.000 caracteres; "ftp://exemplo.com", "exemplo.com", "https://" e "javascript:alert(1)" são recusadas. Cobre: `ComposeModelTests.aPostNeedsATitleAndAValidSource` e `PublicationDraftTests`.
- **Given** uma resposta em edição **When** o corpo é "   ", "Concordo!" ou 20.001 caracteres **Then** só "Concordo!" envia; com 20.001, `isBodyTooLong` é verdadeiro, o contador aparece (a partir de 18.000) e `errorMessage` diz "Use up to 20,000 characters.". Cobre: `ComposeModelTests.aReplyNeedsTextWithinTheLimit`.
- **Given** o corpo "  Ótimo post!  " em resposta a "p1" **When** a pessoa envia **Then** o rascunho enviado tem `parentID == "p1"` e `trimmedBody == "Ótimo post!"`, `isSent` fica verdadeiro, `lastPublished.id == "new"` e o rascunho local é removido. Cobre: `ComposeModelTests.sendingPublishesTheReplyAndClearsTheDraft`.
- **Given** um TabNews inalcançável **When** a pessoa envia **Then** `isSent` continua falso, o corpo "Ótimo post!" fica no campo, `errorMessage` diz "You're offline. Check your connection and try again." e o texto é gravado no aparelho. Cobre: `ComposeModelTests.aFailedSendKeepsTheTextAndSaysWhy` e `ComposeEditTests.aFailedSendKeepsTheTextOnTheDevice`.
- **Given** um post novo com título "Como aprendi Swift" **When** a pessoa publica **Then** o envio leva `status == .published`, `session.publishedRoute == .publication(leitora/c-new)` e o rascunho de chave `post` é removido. Cobre: `ComposeModelTests.publishingAPostOpensItAndClearsTheDraft`.
- **Given** o título "Como aprendi\nSwift" **When** a pessoa digita Return **Then** o título vira "Como aprendi Swift" e o foco vai para a fonte (`requestedFocus == .source`); ao abrir, `initialFocus == .title`. Cobre: `ComposeModelTests.returnInTheTitleMovesToTheSource`.
- **Given** um post novo "Rascunho" **When** a pessoa toca em "Save as TabNews Draft" **Then** o envio leva `status == .draft`, `lastPublished` continua vazio, o rascunho entra na lista de enviados, o guia "Draft Saved on TabNews" abre e `isSent` continua falso até o guia fechar; "See Drafts" liga `wantsDrafts`. Cobre: `ComposeModelTests.savingANewPostOnTabNewsSaysWhereItWent` e `aTabNewsDraftIsListedAndPublishedLater`.
- **Given** um rascunho do TabNews aberto de novo **When** a pessoa publica **Then** a tela se chama "TabNews Draft", a edição usa `status == .published`, a lista de enviados esvazia e `publishedRoute` aponta o post. Cobre: `ComposeModelTests.aTabNewsDraftIsListedAndPublishedLater`.
- **Given** um rascunho enviado ao TabNews **When** o autossalvamento roda **Then** nada é gravado como rascunho local e `hasSavedDraft` fica falso. Cobre: `ComposeEditTests.aSentPostDoesNotComeBackAsALocalDraft`.
- **Given** a resposta "Rascunho em andamento" salva **When** a folha reabre **Then** o campo e o editor trazem o mesmo texto, `discard()` limpa o campo e apaga o rascunho. Cobre: `ComposeModelTests.theDraftComesBackAndLeavesWhenDiscarded`.
- **Given** as contas "1" (ana) e "2" (bia) no mesmo aparelho **When** a bia abre o editor de post novo **Then** o título está vazio, a chave da ana é "1/post" e o rascunho "Da Ana" continua só nela. Cobre: `ComposeEditTests.localDraftsBelongToTheAccount`.
- **Given** a edição de "leitora/meu-post" **When** a folha abre **Then** o título é "Título original", a fonte "https://tabnews.com.br", o botão é "Save", a tela "Edit Post" e não há "Save as TabNews Draft"; salvar chama a edição de `meu-post`, `lastEdited.body == "Texto novo"`, `publishedRoute` fica vazio e `isSent` é verdadeiro. Cobre: `ComposeEditTests.editingAPublishedPostStartsFromItAndSavesInPlace`.
- **Given** a edição de um comentário **When** a folha abre **Then** a tela é "Edit Comment", sem campos de post nem rascunho do TabNews, `draft().parentID == "p1"` e `isComment` é verdadeiro ao salvar "Corrigido". Cobre: `ComposeEditTests.editingACommentKeepsItAComment`.
- **Given** a edição sem rede para buscar o original **When** a folha abre **Then** `isOriginalMissing`, `canSend` falso e `loadFailureMessage` igual ao offline; com a rede de volta, `retryOriginal()` traz "Título original" e libera o envio, mantendo por cima o rascunho local "Minha mudança" quando existia. Cobre: `ComposeEditTests.anEditThatCannotLoadTheOriginalOffersAnotherTry` e `aRetriedEditKeepsTheLocalDraft`.
- **Given** uma edição com texto igual ao publicado **When** o autossalvamento roda **Then** o rascunho local é apagado; `discard()` volta ao título e ao corpo publicados. Cobre: `ComposeEditTests.discardingAnEditGoesBackToThePublishedText`.
- **Given** o comentário "a" com a resposta "b" **When** a pessoa exclui "a" **Then** o guia "Delete This Comment?" abre, a linha "a" vira removida mantendo "b" e `commentCount` cai 1; no post, o guia é "Delete This Post?" e `isPostDeleted` e `isUnavailable` ficam verdadeiros. Falha na exclusão mantém o guia aberto com `deleteGuideMessage == TablyError.offline.errorDescription`. Cobre: `ContentOwnershipTests.deletingACommentKeepsItsReplies`, `deletingThePostLeavesTheScreen`, `aFailedDeletionStaysOpenAndSaysWhy`.
- **Given** a conta "filipe" **When** a tela decide Editar e Excluir **Then** só o conteúdo dele tem as ações (`ownPostID == "1"`, `isOwn("a")`, `!isOwn("b")`), e outra conta não abre `composeRequest`. Uma edição salva aparece no lugar ("Título novo", markdown reanalisado). Cobre: `ContentOwnershipTests.onlyYourOwnContentCanBeEditedOrDeleted` e `anEditShowsUpInPlace`.
- **Given** o texto "**forte**\r\nlinha" digitado no editor **When** `editBody` roda **Then** `body == "**forte**\nlinha"`, o texto do editor é igual ao corpo e o envio leva esse corpo. Cobre: `ComposeModelTests.theBodyStaysMarkdownWhileTheEditorStylesIt`.
- **Given** o corpo "Veja" **When** a pessoa toca no atalho Link **Then** o corpo vira "Veja[](https://)", o foco volta ao corpo (`requestedFocus == .body`) e há 7 atalhos. Com "Olá mundo" e seleção `5..<10`, Negrito dá "Olá **mundo**" com "mundo" selecionado; Itálico sem seleção em "Oi " dá "Oi **" com o cursor em 4; Título, Lista e Citação prefixam as linhas ("## ", "- ", "> "); Bloco de código em "Veja" dá "Veja\n```\n\n```" com o cursor em 9. Uma seleção além do fim é cortada. Cobre: `ComposeModelTests.aShortcutLandsInTheBodyAndAsksForTheField` e `ShortcutTests`.
- **Given** o `MarkdownEditorState` sem cursor posto **When** entra o atalho Negrito em "Texto" **Then** o texto vira "Texto****" com o cursor em `7..<7`; com o cursor no início, Título dá "## Texto****"; uma seleção de "dois" em "um dois" vira "um *dois*". Cobre: `MarkdownEditorStateTests.aShortcutGoesToTheEndUntilThereIsACursor` e `aSelectedWordIsWrapped`.
- **Given** um texto de cerca de 20.000 caracteres **When** uma tecla é digitada **Then** o editor reestiliza em menos de 250 ms, e textos hostis de 20.000 caracteres terminam em menos de 2 s no realce. Cobre: `MarkdownEditorStateTests.aLongPostRestylesQuickly` e `SourceHighlightTests.hostileTextEndsQuickly`.
- **Given** os rascunhos "1/post", "1/reply-a", "2/post" e um antigo sem chave **When** a conta "1" abre Drafts **Then** a lista traz `["1/post", "1/reply-a"]`, a resposta mostra "Concordo com tudo" no título e "Reply to ana" no começo dos detalhes, e o alvo é `.reply(parentID: "a", author: "ana")`; sem conta só aparece a chave "/post". Descartar pergunta antes e depois apaga. Cobre: `PublishModelTests`.
- **Given** os rascunhos enviados de "leitora" e de "outra" **When** a lista do TabNews carrega **Then** só o de "leitora" aparece, com título "Untitled"; excluir pede confirmação, falha offline deixa o guia aberto com o texto do erro, `missingRecord` tira da lista, e a exclusão feita remove do TabNews e da lista. Cobre: `DraftsModelTests`.
- **Given** o `FileDraftStore` **When** um rascunho é gravado **Then** ele sobrevive, um rascunho vazio apaga o arquivo, os locais saem do mais novo ao mais antigo com o alvo, e os enviados guardam um por post. Cobre: `FileDraftStoreTests`.
- **Given** a navegação com os termos aceitos **When** a pessoa sem conta abre `.compose(.newPost)` **Then** a folha é `.signIn`, e ao fechar com conta o editor abre; fechar sem conta descarta a rota. Drafts abre uma vez só na aba atual. Cobre: `NavigationTests.aRouteThatNeedsAnAccountWaitsForSignIn` e `draftsOpenOnceInTheCurrentTab`.

## Entities

```mermaid
classDiagram
  class ComposeTarget {
    newPost
    reply(parentID, author)
    edit(PublicationReference, isComment)
    String draftKey
    String? parentID
  }
  class PublicationDraft {
    String? parentID
    String title
    String body
    String sourceURL
    Status status
    titleLimit 255
    bodyLimit 20000
    sourceURLLimit 2000
    Problem[] problems
  }
  class LocalDraft {
    String title
    String body
    String sourceURL
    Date updatedAt
    String? key
    ComposeTarget? target
  }
  class SentDraft {
    PublicationReference reference
    String title
    String body
    String sourceURL
    Date savedAt
  }
  class DraftStore {
    <<protocol>>
    draft(for)
    localDrafts()
    save(for)
    remove()
    sentDrafts()
    saveSent()
    removeSent()
  }
  class FileDraftStore
  class MemoryDraftStore
  class ComposeModel {
    ComposeTarget target
    String title
    String sourceURL
    String body
    MarkdownEditorState editor
    Submission? submission
    TablyError? problem
    send()
    saveToTabNews()
    saveDraft()
    discard()
  }
  class PublishModel {
    LocalDraft[] drafts
    DraftsModel tabNews
  }
  class DraftsModel {
    SentDraft[] drafts
    SentDraft? pendingDeletion
  }
  class MarkdownEditorState {
    AttributedString text
    AttributedTextSelection selection
    insert(MarkdownShortcut)
  }
  class MarkdownShortcut {
    heading
    bold
    italic
    link
    list
    quote
    code
  }
  class ContentModel {
    VoteState[] votes
    ComposeTarget? composeRequest
    vote(on, direction)
    reply(to)
    edit()
    deletePending()
  }
  class VoteState {
    TabcoinTotals totals
    Bool isSending
    TablyError? error
  }
  class PublicationRepository {
    <<protocol>>
    publish
    edit
    delete
    vote
  }
  class SessionModel {
    Publication? lastPublished
    Publication? lastEdited
  }
  ComposeModel --> ComposeTarget
  ComposeModel --> MarkdownEditorState
  ComposeModel --> DraftStore
  ComposeModel --> PublicationRepository
  ComposeModel --> SessionModel
  MarkdownEditorState --> MarkdownShortcut
  PublishModel --> DraftsModel
  PublishModel --> LocalDraft
  DraftsModel --> SentDraft
  DraftStore <|.. FileDraftStore
  DraftStore <|.. MemoryDraftStore
  LocalDraft --> ComposeTarget
  ContentModel --> VoteState
  ContentModel --> ComposeTarget
  ContentModel --> PublicationRepository
```

- **`ComposeTarget`:** o alvo da folha. A chave do rascunho vem dele: `post`, `reply-<id>` e `edit-<usuario>-<slug>`.
- **`PublicationDraft`:** o que vai ao TabNews, com as regras de tamanho e a validação do link em `problems`.
- **`LocalDraft`:** o texto em edição no aparelho. Guarda a chave (`<id da conta>/<chave do alvo>`) e o alvo; rascunhos antigos sem chave ou sem alvo não aparecem em Drafts.
- **`SentDraft`:** cópia do que o app enviou como rascunho ao TabNews, porque nenhuma rota de leitura os devolve.
- **`DraftStore`:** protocolo com a versão em arquivo (`FileDraftStore`) e a de memória para testes.
- **`ComposeModel`:** estado e regras da folha única de post, resposta e edição; os textos ficam nas extensões `+Text`, `+State` e `+Editor`.
- **`PublishModel` e `DraftsModel`:** a tela Drafts, com os rascunhos do aparelho e os do TabNews.
- **`MarkdownEditorState`:** texto estilizado e seleção, no `FeatureCore`, para o model não importar SwiftUI.
- **`MarkdownShortcut`:** os sete atalhos, puros, no `TablyMarkdown`.
- **`ContentModel` (extensões `+Votes`, `+Replies`, `+Ownership`):** qualificar, responder, editar e excluir dentro da tela do post.
- **`VoteState`:** os totais mostrados, o envio em andamento e o erro de cada conteúdo.
- **`SessionModel`:** leva a última publicação e a última edição para a tela do post, que não conhece a folha.

## Approach

1. **Estratégia da solução:** uma só folha (`ComposeScreen`, com `ComposeModel`) serve post novo, resposta e edição, e abre por `Route.compose(ComposeTarget)` na navegação global. O post observa `SessionModel.lastPublished` e `lastEdited` para inserir o comentário ou mostrar a edição, porque a folha e o post não se conhecem. O texto do campo é sempre o markdown cru; `MarkdownEditorState` só muda os atributos. O repositório de publicações (`TabNewsPublicationRepository`) traduz as recusas do TabNews em `TablyError`.
2. **Decisões:**
   - **Fase 7 em quatro etapas** e **rascunhos nos dois lugares** (`docs/decisions.md`, 22/10/2026): autossalvos no aparelho e "Save as TabNews Draft". Como o TabNews não devolve rascunhos por nenhuma rota de leitura, o app guarda a lista dos que ele mesmo enviou. ADR 0003 (contrato da API do TabNews).
   - **Comentário sempre com `status: published`:** o padrão da API para `POST /contents` é rascunho (22/10/2026).
   - **Erros de qualificar vêm dos códigos oficiais** (`OWN_CONTENT`, `RATE_CONTENT:NOT_ENOUGH`, `SERIALIZATION_FAILURE`); o limite de 72 h não tem código, só a rota de qualificar devolve esse 400, e o repositório o traduz em `voteLimit` (22/10/2026). ADR 0003.
   - **Rascunho em arquivo, não no cache:** o `FileDraftStore` grava JSON protegido por alvo no Application Support; limpar o `TablyCache` não leva o texto (22/10/2026).
   - **Rascunhos separados por conta e fixados ao abrir a folha:** a chave leva o id da conta; "enviado" é marcado logo após a resposta do TabNews (revisões da fase 7, 22/10/2026).
   - **Qualificar no cabeçalho do post e em cada comentário, sempre visível** (decisão do usuário, 22/10/2026), em cápsula de vidro no post e compacto no comentário (revisão de design).
   - **O saldo sai do texto de detalhes** quando as setas aparecem, e as setas levam o saldo como valor no VoiceOver (22/10/2026).
   - **Cancelar não pergunta:** o rascunho já está salvo; quem quer apagar usa "Discard Draft", que confirma num guia (22/10/2026).
   - **Excluir um comentário o troca por "Comentário removido"** com as respostas mantidas (22/10/2026).
   - **O guia de rascunho salvo** tem Done como principal e See Drafts como secundário (decisão do usuário; 22/10/2026).
   - **Editor com markdown ao vivo** (decisão do usuário, 24/10/2026): sem prévia, marcas visíveis em secundário, scanner próprio (`MarkdownHighlighter`) em vez do `MarkdownParser`, estado no `FeatureCore`, atalhos para post, resposta e edição, tokens `.editorHeight` (220) e `.editorMaxHeight` (480). ADR 0002 (markdown próprio).
   - **Escrever é um menu com ação principal** (`WriteMenu`, 24/10/2026): tocar abre Novo post, tocar e segurar mostra Novo post e Drafts.
   - **Apple TV só lê:** `showsVoteControls` é falso no tvOS, não há `WriteMenu`, e a folha não abre. ADR 0004.
3. **Tratamento de erros:**
   - **Qualificar:** o saldo volta ao anterior e a linha embaixo diz o motivo (`voteLimit`, `notEnoughTabcoins`, `ownContent`, `tooManyRequests`, offline); cancelar volta sem erro.
   - **Enviar:** o texto fica no campo e é gravado no aparelho na hora; `errorMessage` mostra o erro do TabNews (`titleInUse`, `publishingBlocked`, `badRequest`, offline) ou `onSave`.
   - **Carregar o original de uma edição:** a folha mostra `FailureStateView` com "Try Again" e não deixa salvar.
   - **Excluir:** o guia fica aberto com o motivo; `missingRecord` retira o rascunho da lista como se tivesse dado certo.
   - **Corpo acima de 20.000:** o botão fica desligado e o rodapé diz "Use up to 20,000 characters."
4. **Riscos:**
   - **Aceite de termos e conta antes da ação:** quem esquece de cobrir um novo ponto de entrada (voto, resposta, post) pula os termos → `TablyNavigation.present(_:isSignedIn:)` e `ContentModel.vote` são os dois pontos de controle, e os testes de `NavigationTests` e `ContentVoteTests` os cobrem.
   - **Texto perdido num erro de rede** → autossalvamento a cada 0,6 s e gravação imediata no erro.
   - **Reestilizar a cada tecla** → o teste de 250 ms e o scanner linear.
5. **Known divergences** (o que diverge do playbook `byescaleira-sdd`; nada foi corrigido):
   - **`.fontDesign(.rounded)`** em `ComposeScreen`, `PublishScreen` e `DraftsScreen`, e `design: .rounded` nas fontes do editor (`MarkdownSource`), travado pelo `MarkdownEditorStateTests.loadingStylesTheMarkdownWithoutChangingIt`. O playbook pede Bricolage nas ênfases e SF Pro no corpo. A exceção `display-font` do `.byescaleira-sdd.json` cobre a fonte até a fase B da migração.
   - **Cópias de peças que existem no byescaleira-kit:** `EditorActions`, `ProgressButton`, `ErrorAlert`, `DismissKeyboardOnScroll`, `GuideSheet`, `GuideAction`, `GuidePage`, `AdaptiveList`, `AdaptiveRow` e `EmptyStateView`. Saem na fase B. `EditorStatus`, `FieldFooter` e `CharacterCounter` não têm homônimo.
   - **Sem teste:** o autossalvamento com atraso (`ComposeModel.textChanged`, `saveDelay` de 0,6 s), o limiar do contador (18.000), `WriteMenu`, `TermsGuide`, `ComposeScreen`, `PublishScreen`, `DraftsScreen`, o `DraftsModel` com `deletePending` cancelado, o `.completeFileProtection` do `FileDraftStore` e o foco do teclado e o saldo otimista visível durante o envio (o teste confere só os totais otimistas puros e o resultado final); só o `scripts/ui-test.sh` e a conferência visual os alcançam.
   - **Lógica na view:** `VoteButtons` escolhe fontes e paddings por `isCompact` e `ComposeBodyEditor` escolhe `TextEditor` ou `TextField` por plataforma dentro do `body`; o model não conhece essas decisões.
   - **Estado de depuração na view:** `ContentScreen` lê `UserDefaults.standard` em `#if DEBUG` (`tably.developer.sampleVoteError`, `sampleCelebration`) fora do model.

## Structure

Targets e arquivos reais, em `TablyKit/Sources` e `TablyKit/Tests`:

- **`TablyDomain`:** `Drafts/ComposeTarget.swift`, `PublicationDraft.swift`, `LocalDraft.swift`, `SentDraft.swift`; `Repositories/DraftStore.swift` (com `MemoryDraftStore`) e `PublicationRepository.swift`; `TablyError.swift` (textos de `voteLimit`, `notEnoughTabcoins`, `ownContent`, `titleInUse`, `publishingBlocked`).
- **`TablyData`:** `Drafts/FileDraftStore.swift`; `TabNews/TabNewsPublicationRepository.swift` (`publish`, `edit`, `delete`, `vote`) e `TabNewsFailure.swift` (tradução dos códigos); `TablyDatabase.swift` liga o `FileDraftStore.standard()` fora dos testes.
- **`TablyMarkdown`:** `MarkdownShortcut.swift` e `MarkdownHighlighter.swift` com `SourceLines.swift`, `SourceInlineScanner.swift`.
- **`FeatureCore`:** `Editor/MarkdownEditorState.swift`, `EditorStatus.swift`, `EditorActions.swift`, `View+EditorLifecycle.swift`; `Markdown/MarkdownSource.swift` (atributos do editor); `Navigation/WriteMenu.swift`, `TablyNavigation.swift`, `Route.swift` (`.compose`, `.drafts`, `.tabNewsDrafts`); `Session/SessionModel.swift` (`lastPublished`, `lastEdited`, `publishedRoute`); `Components/FieldFooter.swift` e `ProgressButton.swift`.
- **`FeatureCompose`:** `ComposeModel.swift` e as extensões `+State`, `+Editor`, `+Text`; `ComposeScreen.swift`, `ComposeEditor.swift`; `PublishModel.swift`, `PublishModel+Text.swift`, `PublishScreen.swift`; `DraftsModel.swift`, `DraftsModel+Text.swift`, `DraftsScreen.swift`.
- **`FeatureContent`:** `ContentModel+Votes.swift`, `ContentModel+Replies.swift`, `ContentModel+Ownership.swift`, `VoteControl.swift`, `ContentComments.swift` (Add a Comment, Reply, Edit, Delete no menu de cada comentário), `ContentScreen.swift` (barra do post e guia de exclusão).
- **`AppShell`:** `RouteScreen.swift` cria o `ComposeModel`, o `PublishModel` e o `DraftsModel`; `DeepLink.swift` (`tably://publish` e os `tably://developer/compose-*`); `TablyCommands.swift` (atalho de novo post no Mac).
- **Testes:** `FeatureComposeTests` (`ComposeModelTests`, `ComposeEditTests`, `PublishModelTests`, `DraftsModelTests`, `ComposeStubs`), `FeatureContentTests` (`ContentVoteTests`, `ContentReplyTests`, `ContentOwnershipTests`), `FeatureCoreTests` (`MarkdownEditorStateTests`, `EditorStatusTests`, `NavigationTests`), `TablyMarkdownTests` (`ShortcutTests`, `SourceHighlightTests`), `TablyDataTests` (`FileDraftStoreTests`, `TabNewsPublicationRepositoryTests`, `TabNewsFailureTests`), `TablyDomainTests` (`PublicationDraftTests`), `AppShellTests` (`DeepLinkTests`).

## Operations

1. **Regras de domínio:** `PublicationDraft.problems` aplica título 1 a 255, corpo 1 a 20.000 e fonte web; `ComposeTarget.draftKey` e `parentID`; `LocalDraft.isEmpty` ignora espaços. Verificação: `PublicationDraftTests`.
2. **Armazenamento dos rascunhos:** `FileDraftStore` (ator) grava um JSON por chave, nomeado pelo SHA-256 da chave, em `Application Support/Drafts`, com `.atomic` e `.completeFileProtection`; `sent.json` guarda os enviados, um por post; salvar vazio apaga. `MemoryDraftStore` faz o mesmo na memória. Verificação: `FileDraftStoreTests`.
3. **Tradução das recusas:** `TabNewsFailure.map` leva 422 `TABCOINS:OWN_CONTENT`, `RATE_CONTENT:NOT_ENOUGH` e `SERIALIZATION_FAILURE` a `ownContent`, `notEnoughTabcoins` e `tooManyRequests`; 400 `slug` repetido a `titleInUse`; 403 `NEGATIVE_USER_EARNINGS` a `publishingBlocked`. O repositório troca o `badRequest` sem código da rota de qualificar por `voteLimit` e recusa um `PublicationDraft` inválido antes de sair do aparelho. Depende de: 1. Verificação: `TabNewsFailureTests` e `TabNewsPublicationRepositoryTests`.
4. **Atalhos e realce do markdown:** `MarkdownShortcut.applied(to:selection:)` devolve o texto e a seleção em posições UTF-8; `MarkdownHighlighter.spans(in:)` devolve os trechos linha a linha, em tempo linear. Verificação: `ShortcutTests` e `SourceHighlightTests`.
5. **Estado do editor:** `MarkdownEditorState.load`, `edit`, `use(tint:)` e `insert` reestilizam com `MarkdownSource` sem trocar caracteres; sem cursor posto, o atalho vai ao fim. Depende de: 4. Verificação: `MarkdownEditorStateTests`.
6. **Qualificar:** `ContentModel.vote(on:_:)` confere `canVote`, espera os termos, pede a conta, aplica o saldo otimista, chama o repositório, grava o voto na Biblioteca e, em erro, devolve o saldo anterior com o erro. `resumePendingAction` roda o voto guardado quando a conta chega; `cancelPendingAction` o descarta. Depende de: 3. Verificação: `ContentVoteTests`.
7. **Responder, editar e excluir no post:** `reply(to:)` e `edit(_:)` preenchem `composeRequest`; `insertPublished` põe o comentário na árvore; `applyEdited` troca o texto e esquece a tradução; `confirmDeletion` e `deletePending` excluem com `status: deleted` e transformam o comentário em nó removido. Depende de: 6. Verificação: `ContentReplyTests` e `ContentOwnershipTests`.
8. **Folha do editor:** `ComposeModel.start` restaura o rascunho enviado ou busca o original e depois o rascunho local; `saveDraft` grava só se o texto difere do original ou do enviado; `send` e `saveToTabNews` chamam `submit`, que publica ou edita, limpa os rascunhos, avisa a sessão e marca `isSent`. Depende de: 2, 3 e 5. Verificação: `ComposeModelTests` e `ComposeEditTests`.
9. **Tela Drafts:** `PublishModel.load` filtra os rascunhos do aparelho pelo prefixo da conta e carrega os do TabNews do `owner`; `DraftsModel.deletePending` apaga no TabNews e na lista. Depende de: 2. Verificação: `PublishModelTests` e `DraftsModelTests`.
10. **Navegação:** `TablyNavigation.present(_:isSignedIn:)` pede os termos, depois a conta, e guarda a rota para `sheetClosed`; `openDrafts` empilha a rota uma só vez; `WriteMenu` liga o botão ao menu. Depende de: 8 e 9. Verificação: `NavigationTests`, `DeepLinkTests`.
11. **Telas:** `ComposeScreen`, `ComposeBodyEditor`, `VoteControl`, `PublishScreen`, `DraftsScreen` e os menus de `ContentComments` e `ContentScreen` desenham o que os models decidem. Depende de: 6 a 10. Verificação: `scripts/build.sh Debug` e `scripts/ui-test.sh` (sem teste unitário).

## Norms

- **Arquitetura:** models `@MainActor @Observable` (`ComposeModel`, `PublishModel`, `DraftsModel`, `ContentModel`) com repositórios injetados por `Repositories`; lógica, formatação e textos no model (`+Text`); as views `ComposeScreen`, `PublishScreen` e `DraftsScreen` desenham seções e ações. `FeatureCompose` e `FeatureContent` não se importam: o post pede a folha por `composeRequest` e `Route.compose`, e a folha avisa o post por `SessionModel`.
- **Código:** zero comentários, zero warnings, Swift Testing para a lógica; tokens do `TablyDesignSystem` (`.editorHeight`, `.rowHeight`, `.spaceS`) em vez de números soltos.
- **Textos:** chaves em inglês no catálogo único de 10 idiomas; `Text("Key")` nas telas e `String(appLocalized:)` nos models; o texto digitado pela pessoa nunca é traduzido.
- **Design:** `GuideSheet` para toda confirmação (descartar, excluir, rascunho salvo); barra de ferramentas sem `.fill`; botão de envio é `ProgressButton`; sem anéis; Reduzir movimento respeitado no saldo (`reduceMotion` tira o `.snappy`).
- **Apple TV só lê:** nenhuma ação desta área existe no tvOS.
- **Verificação:** build da plataforma e `scripts/test.sh --affected` por commit; conferência com conta real só pela conta do usuário.
- **Aprovação humana:** o app nunca publica, edita ou exclui sozinho; toda escrita no TabNews nasce de um toque da pessoa.

## Safeguards

- **Funcional:**
  - Nenhum envio sai com `PublicationDraft.isValid == false`: o repositório lança `onSave` sem chamar a rede (`TabNewsPublicationRepositoryTests.anInvalidDraftNeverLeavesTheDevice`).
  - Título até 255, corpo até 20.000 e fonte até 2.000 caracteres, só http ou https.
  - Até 3 qualificações por pessoa por conteúdo em 72 h (regra do TabNews); a 4ª aparece como `voteLimit`. Não existe desfazer.
  - O próprio conteúdo nunca mostra setas.
  - Um comentário publicado entra na árvore uma só vez; um voto otimista sempre volta ao valor anterior em erro ou cancelamento.
  - Publicado não volta a rascunho no TabNews, e o botão "Save as TabNews Draft" só existe para post novo ou rascunho vindo da lista.
  - O rascunho local de uma edição igual ao publicado é apagado.
- **Desempenho:**
  - Reestilizar um texto de cerca de 20.000 caracteres a cada tecla leva menos de 250 ms no teste; entrada hostil termina em menos de 2 s.
  - O autossalvamento espera 0,6 s sem digitar (`ComposeModel.saveDelay`), e o contador de caracteres aparece a partir de 18.000.
  - O campo cresce de 220 a 480 pt e depois rola por dentro.
- **Segurança e privacidade:**
  - O texto em edição fica só no aparelho, em arquivo com `.completeFileProtection` no Application Support, fora do `TablyCache`, e separado por id de conta; uma conta não vê o texto da outra.
  - A lista dos rascunhos enviados guarda a cópia do texto no aparelho; sair da conta não apaga os rascunhos locais.
  - Nenhum texto, rascunho ou saldo é enviado a servidor do Tably; a única saída é a escrita no TabNews, feita só com o cookie da sessão da pessoa.
  - O código desta área não escreve logs; os erros mostrados vêm de `TablyError`, sem cookie, e-mail nem o corpo escrito.
- **Integração e compatibilidade:**
  - Rotas do TabNews usadas: `POST /contents` (com `parent_id` para comentário e `status` `published` ou `draft`), `PATCH /contents/[usuário]/[slug]` (editar, publicar rascunho e excluir com `status: deleted`) e `POST /contents/[usuário]/[slug]/tabcoins` (`transaction_type` `credit` ou `debit`); não existe `DELETE`.
  - Chaves de rascunho: `post`, `reply-<id>` e `edit-<usuário>-<slug>`, com o prefixo `<id da conta>/` (ou `/` sem conta). Mudar o formato esconde os rascunhos existentes.
  - Arquivos: `Application Support/Drafts/<sha256 da chave>.json` e `sent.json`.
  - Deep links: `tably://publish` abre Drafts sobre o Início; em Debug, `tably://developer/compose-post`, `compose-reply`, `compose-edit`, `compose-edit-missing`, `compose-long`, `draft-saved`, `drafts` e `own-profile`. Argumentos de Debug: `tably.developer.previewOwner`, `sampleVoteError` e `sampleCelebration`.
  - Chaves de texto em inglês, como "New Post", "Reply", "Edit Post", "Edit Comment", "TabNews Draft", "Draft Saved on TabNews", "Rate Up" e "Rate Down"; renomear uma chave sem o `scripts/strings.sh` deixa as 9 traduções órfãs.
  - A chave `tably.terms.accepted` (termos) é do `TBL-009`.
- **Fora do escopo:**
  - Prévia do markdown, denúncia, notificações, menções e anexos na folha.
  - Rascunhos criados no site aparecerem no app: o TabNews não os devolve.
  - Desfazer uma qualificação, editar o saldo ou a bio (conta, `TBL-005`).
  - Participar na Apple TV.
  - Fila offline de envios, sincronização de rascunhos pelo iCloud e idioma de escrita diferente do da pessoa.
