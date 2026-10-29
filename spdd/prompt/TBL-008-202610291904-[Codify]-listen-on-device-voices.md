# Ouvir posts com voz gerada no aparelho

## Requirements

Quem lê o TabNews no Tably quer ouvir o post e os comentários em voz alta, como um podcast, com o celular no bolso, sem mandar o texto nem a voz para servidor nenhum. A voz é gerada no próprio aparelho pelo Pocket TTS, da Kyutai, rodado pelo FluidAudio. O app traz uma voz padrão, a Tabby, e quem usa pode criar a própria voz dentro do app, gravando ou escolhendo um arquivo de áudio, depois de confirmar que a voz é dela ou de quem autorizou. Este canvas registra como isso funciona no código de 2026-10-29, sem propor mudança.

O que a pessoa recebe:

- **"Listen"** na barra do post, que lê título, autor, corpo e, se a pessoa quiser, os comentários, frase a frase.
- **Player** com o texto que acompanha a leitura, velocidade, voltar e avançar, AirPlay, ler ou não os comentários e a escolha da voz; **mini player** acima da barra de abas (ou na barra lateral no Mac e no Vision Pro) e controles na tela bloqueada.
- **Voices:** um modelo por idioma (português do Brasil e inglês), baixado só quando a pessoa pede, a voz Tabby, as vozes criadas por ela, prévia, escolher, renomear e apagar.
- **"Create Your Voice":** gravar até 15 s ou escolher áudio ou vídeo, ajustar o melhor trecho de 10 s, confirmar o consentimento, dar um nome e ouvir.
- **Privacidade:** a leitura e a clonagem acontecem no aparelho; as vozes criadas são privadas e só sincronizam, no Pro, pelo iCloud da própria pessoa.

Fora deste canvas: o leitor do post e o script dos comentários na tela (`TBL-004`), a loja do Pro (`TBL-013`), a lista de ajustes que leva a "Voices" (`TBL-014`), as flags remotas (`TBL-015`) e a barra de abas (`TBL-016`).

Definição de pronto:

- **Given** o post "Como aprendi Swift em 30 dias" de "ana" com dois parágrafos e uma frase de título **When** o roteiro é montado **Then** as linhas são o título, "Por ana.", cada frase do corpo e cada título de seção, em português, com os tipos `.title`, `.byline`, `.text` e `.heading` e ids de 0 a 5. Cobre: `SpeechScriptTests.readsTitleAuthorAndEachSentence`.
- **Given** um post com bloco de código, tabela e fórmula **When** o roteiro é montado **Then** cada um vira uma linha `.notice` curta ("Bloco de código pulado.", "Tabela pulada." e, em inglês, "Code block skipped." e "Formula skipped."), sem o conteúdo do bloco. Cobre: `SpeechScriptTests.skipsCodeTablesAndFormulasWithANotice` e `englishPostsUseEnglishPhrases`.
- **Given** um link `[documentação oficial da Apple](https://developer.apple.com)` e uma lista de dois itens **When** o roteiro é montado **Then** o link é lido pelo texto, nunca pelo endereço, e cada item é uma linha. Cobre: `SpeechScriptTests.readsLinksByTheirTextAndListsItemByItem`.
- **Given** dois parágrafos, um em português e outro em inglês **When** o roteiro é montado **Then** cada bloco guarda o próprio idioma, e o texto com menos de 20 letras usa o idioma do título. Cobre: `SpeechScriptTests.eachBlockKeepsItsOwnLanguage`.
- **Given** dois comentários, "bia" (comentário) e "caio" (resposta) **When** o roteiro é montado **Then** depois do corpo vêm "2 comentários.", "bia comentou.", o texto de "bia", "caio replied." e o texto de "caio", todos marcados `isComment`, com `firstComment == 3`; com 60 comentários só 50 são lidos ("50 comentários."). Cobre: `SpeechScriptTests.commentsFollowThePostWithWhoWroteThem` e `readsAtMostFiftyComments`.
- **Given** uma voz baixada para português **When** a pessoa toca em "Listen" **Then** o player passa a `.playing`, o áudio é agendado linha a linha na ordem (`0..<n`), a primeira fala é o título, `index` acompanha a linha tocada e, ao fim, `phase == .finished` e `progress == 1`. Cobre: `ListenPlayerTests.streamsEveryLineAndFollowsWhatIsPlaying`.
- **Given** o player tocando **When** a pessoa pausa, retoma e pula para a linha 3 **Then** a fase vai a `.paused` e `.playing`, `index == 3`, as linhas antes da 3 contam como lidas, o áudio recomeça na linha 3 e a linha atual é "Segunda frase do mesmo parágrafo.". Cobre: `ListenPlayerTests.pausesResumesAndJumps`.
- **Given** o mesmo post já em leitura **When** a pessoa toca em "Listen" de novo **Then** o player alterna entre pausa e leitura, sem recomeçar. Cobre: `ListenPlayerTests.listeningToTheSamePostAgainTogglesIt`.
- **Given** nenhuma voz baixada **When** a pessoa toca em "Listen" **Then** `start` devolve falso, o player não guarda roteiro, e a tela leva a "Voices" ("Download a voice in Voices to listen to posts."). Cobre: `ListenPlayerTests.withoutADownloadedVoiceItAsksForOne`.
- **Given** o motor com erro **When** a leitura começa **Then** a fase vira `.failed("Couldn't read this part. Try again.")` e a barra de status mostra a mensagem. Cobre: `ListenPlayerTests.aFailedStreamShowsItsReason`.
- **Given** a velocidade 1,5× **When** o player é recriado **Then** a velocidade continua 1,5× e o motor de áudio a recebe. Cobre: `ListenPlayerTests.speedIsRememberedAndApplied`.
- **Given** a leitura em andamento **When** a pessoa toca em Parar (`xmark`) **Then** o áudio termina, o roteiro é limpo, a fase vira `.idle` e o player fecha. Cobre: `ListenPlayerTests.stopEndsTheAudioAndClearsThePlayer`.
- **Given** "Read Comments" desligado **When** a leitura começa **Then** só as linhas do post são agendadas (`0..<postLines`), `lines.count == postLines`, a escolha é lembrada em `tably.listen.comments`, e ligar durante a leitura passa a ler os comentários também; desligar dentro dos comentários termina a leitura no fim do post (`progress == 1`). Cobre: `ListenPlayerTests.commentsCanBeLeftOutAndTheChoiceIsRemembered`, `turningCommentsOnWhilePlayingReadsThemToo`, `turningCommentsOffInsideThemEndsAtThePost`.
- **Given** os modelos de português (nada) e de inglês (200 bytes) **When** a biblioteca de vozes carrega **Then** português é `.missing`, inglês é `.ready(size: 200)`, `readyLanguages == [.english]` e `readySize == 200`. Baixar português vira `.ready(size: 500)` com a voz Tabby escolhida; falha offline vira `.failed` com o texto do erro; remover volta a `.missing`. Cobre: `VoiceLibraryTests`.
- **Given** duas vozes em português **When** a pessoa escolhe a segunda **Then** a escolha por idioma é lembrada em `tably.voices.chosen`, e sem escolha vale a primeira voz do idioma. Cobre: `VoiceLibraryTests.theChosenVoiceIsRememberedPerLanguage`.
- **Given** a tela Voices com o inglês baixado (275 MB) e o português não **When** carrega **Then** as prateleiras são `[.portuguese, .english]`, a linha do português diz "Download" e termina em "to download", a do inglês está em uso e começa com "Ready", e tocar numa voz não baixada a baixa e escolhe. Cobre: `VoicesModelTests.groupsVoicesByLanguageWithTheirModelState` e `downloadingThenTappingChoosesTheVoice`.
- **Given** a prévia de uma voz **When** a pessoa toca **Then** a frase "Olá! Eu vou ler os posts e os comentários do TabNews para você." (em inglês, "Hi! I'll read TabNews posts and comments out loud for you.") é gerada no aparelho e tocada, e uma falha de reprodução liga `previewFailed`. Cobre: `VoicesModelTests.previewSpeaksOnTheDeviceAndReportsFailure`.
- **Given** o português baixado **When** a pessoa remove o download **Then** o guia "Remove the Portuguese (Brazil) Download?" abre e, confirmado, o estado volta a `.missing`. Cobre: `VoicesModelTests.removingADownloadAsksFirst`.
- **Given** 6 s de áudio com o inglês baixado **When** a pessoa cria a voz "Rafa" **Then** o motor clona só o inglês, a voz aparece em inglês como própria (`ownID` preenchido), nada fica em português, e `generating` esvazia. Baixar o português depois gera a voz também para ele. Cobre: `OwnVoiceLibraryTests.aNewVoiceIsMadeForEveryDownloadedLanguage` e `aLanguageDownloadedLaterGetsTheVoiceToo`.
- **Given** um erro offline durante a clonagem **When** a pessoa cria a voz **Then** o erro `offline` sobe e nenhuma voz pela metade fica na lista. Cobre: `OwnVoiceLibraryTests.aFailedCloneLeavesNoHalfMadeVoice`.
- **Given** a voz própria escolhida **When** a pessoa a renomeia para "  Rafael " **Then** o nome vira "Rafael"; um nome de espaços lança `invalidInput("name")`; apagar a voz limpa a escolha e o idioma volta à "tabby-en". Cobre: `OwnVoiceLibraryTests.renamingAndDeletingKeepTheChoiceConsistent` e `OwnVoicesModelTests`.
- **Given** 10 vozes criadas **When** a pessoa tenta criar a 11ª **Then** `canCreateVoice` é falso e a criação lança `notAllowed`. Cobre: `OwnVoiceLibraryTests.stopsAtTheLimit`.
- **Given** uma gravação de 13 s **When** a pessoa para **Then** o passo é "excerpt", a janela tem 10 s (`10 * 24000` amostras) sem avisos e há 48 barras. Cobre: `VoiceCreationModelTests.aRecordingGoesStraightToTheBestTenSeconds`.
- **Given** uma gravação de 3 s **When** a pessoa para **Then** o passo volta a "source" com "This audio is too short. Use at least 5 seconds of speech."; com o microfone negado, o texto é "Allow the microphone for Tably in Settings to record your voice.". Cobre: `VoiceCreationModelTests.aShortOrDeniedRecordingExplainsWhy`.
- **Given** um arquivo importado de 7 s e outro sem áudio **When** a pessoa importa **Then** o de 7 s segue para o trecho inteiro, e o outro volta a "source" com "This file has no audio Tably can use. Try another one.". Cobre: `VoiceCreationModelTests.importedAudioIsUsedOrExplained`.
- **Given** um áudio de 20 s **When** a pessoa arrasta o destaque até 90% ou -1 **Then** a janela encosta no fim e no começo do áudio, sem passar. Cobre: `VoiceCreationModelTests.theHighlightMovesWithinTheAudio` e `theMeterAndTheDragFollowTheModel`.
- **Given** o passo de consentimento sem marcar **When** a pessoa toca em Continuar **Then** continua em "consent"; marcado, vai ao nome; nome vazio ou com 31 letras não cria; " Rafa " cria "Rafa", entra em "done", a voz aparece em inglês e a prévia toca uma vez. Cobre: `VoiceCreationModelTests.consentAndANameComeBeforeTheVoiceIsMade`.
- **Given** a criação com falha offline **When** a pessoa tenta criar **Then** o passo continua "name", `failure` traz o texto do erro offline, nenhuma voz é criada e voltar leva a "consent". Cobre: `VoiceCreationModelTests.aFailedCreationStaysOnTheNameStep`.
- **Given** 4 s de silêncio, 10 s de fala e 3 s de silêncio **When** o app escolhe o melhor trecho **Then** a janela de 10 s começa em 4 s (com folga de uma janela de 50 ms), sem avisos; áudio curto (6 s) é usado inteiro; menos de 5 s não basta; áudio baixo avisa `.tooQuiet`, estourado `.clipped` e com muita pausa `.tooMuchSilence`. Cobre: `VoiceSampleTests`.
- **Given** a voz criada em um aparelho **When** a lista de vozes carrega em outro **Then** a voz volta com o nome e o trecho, sem os arquivos de voz (cada aparelho os gera); só uma marca de remoção apaga a voz; um backup que falha nunca apaga a voz local; um iCloud vazio recebe as vozes locais em vez de apagá-las; a restauração respeita o limite de 10; criar durante a listagem não perde a voz nova; o nome segue a última renomeação. Cobre: `SyncedVoiceStoreTests`.
- **Given** o `DeviceVoiceStore` **When** a voz é criada **Then** o trecho é um arquivo de 24 kHz mono com o número exato de amostras, a lista traz só os idiomas com arquivo de voz, renomear e apagar funcionam, apagar de novo lança `missingRecord` e pastas sem detalhes são limpas. Cobre: `DeviceVoiceStoreTests`.
- **Given** o pacote do app **When** as vozes padrão são listadas **Then** há a Tabby em português e em inglês, cada arquivo com 512.000 bytes. Cobre: `BundledVoiceStoreTests.shipsTheStandardVoiceInEachLanguage`.
- **Given** áudio WAV mono, com outros trechos ou com bytes soltos **When** a duração é lida **Then** vale a do `data`; algo que não é WAV é recusado. Cobre: `WaveInfoTests`.

## Entities

```mermaid
classDiagram
  class ListenPlayer {
    SpeechScript? script
    Int index
    Phase phase
    Double rate
    Bool readsComments
    rates 0.75 1 1.25 1.5 2
    start()
    toggle()
    jump()
    stop()
  }
  class SpeechScript {
    PublicationReference reference
    String title
    String author
    SpeechLine[] lines
    commentLimit 50
  }
  class SpeechLine {
    Int id
    String text
    VoiceLanguage language
    Kind kind
    Bool isComment
  }
  class SpeechAudioOutput {
    <<protocol>>
    schedule()
    start()
    pause()
    setRate()
  }
  class StreamAudioOutput
  class NowPlaying
  class VoiceLibrary {
    Voice[] voices
    OwnVoice[] ownVoices
    VoiceModelState[] models
    chosenVoice(for)
    download()
    createVoice()
  }
  class Voice {
    String id
    String name
    VoiceLanguage language
    Kind kind
    URL file
    String? ownID
  }
  class OwnVoice {
    limit 10
    nameLimit 30
    minimumDuration 5
    maximumDuration 10
    URL reference
    URL[] files
  }
  class VoiceLanguage {
    portuguese pt-BR
    english en
  }
  class VoiceModelState {
    missing
    downloading
    ready
    failed
  }
  class VoiceSample {
    rate 24000
    bestWindow()
    issues()
  }
  class SpeechEngine {
    <<protocol>>
    stream()
    speak()
    cloneVoice()
    downloadModel()
  }
  class PocketSpeechEngine
  class MemorySpeechEngine
  class VoiceStore {
    <<protocol>>
    voices()
    ownVoices()
    createVoice()
  }
  class SyncedVoiceStore
  class DeviceVoiceStore
  class VoiceBackup {
    <<protocol>>
  }
  class VoicesModel
  class VoiceCreationModel {
    Step step
    Bool hasConsent
  }
  ListenPlayer --> SpeechScript
  ListenPlayer --> VoiceLibrary
  ListenPlayer --> SpeechAudioOutput
  ListenPlayer --> NowPlaying
  SpeechAudioOutput <|.. StreamAudioOutput
  SpeechScript --> SpeechLine
  SpeechLine --> VoiceLanguage
  VoiceLibrary --> Voice
  VoiceLibrary --> OwnVoice
  VoiceLibrary --> VoiceModelState
  VoiceLibrary --> SpeechEngine
  VoiceLibrary --> VoiceStore
  SpeechEngine <|.. PocketSpeechEngine
  SpeechEngine <|.. MemorySpeechEngine
  VoiceStore <|.. SyncedVoiceStore
  SyncedVoiceStore --> DeviceVoiceStore
  SyncedVoiceStore --> VoiceBackup
  VoicesModel --> VoiceLibrary
  VoiceCreationModel --> VoiceLibrary
  VoiceCreationModel --> VoiceSample
  OwnVoice --> Voice
```

- **`ListenPlayer`:** a máquina de estados da leitura (`idle`, `loading`, `playing`, `paused`, `finished`, `failed`), no `FeatureCore` para o `FeatureContent` não importar o `FeatureListen`.
- **`SpeechScript` e `SpeechLine`:** o roteiro de um post com idioma por linha e marca de comentário.
- **`SpeechAudioOutput`:** a saída de áudio (`StreamAudioOutput`, com `AVAudioEngine`, `AVAudioPlayerNode` e `AVAudioUnitTimePitch` a 24 kHz); `NowPlaying` liga a tela bloqueada e os comandos remotos.
- **`VoiceLibrary`:** os modelos baixados, as vozes padrão e as próprias, a escolha por idioma e a geração das vozes próprias para cada idioma pronto.
- **`Voice`, `OwnVoice`, `VoiceLanguage`, `VoiceModelState`:** as entidades do domínio; `OwnVoice` guarda o trecho de referência e um arquivo de voz por idioma.
- **`VoiceSample`:** as regras puras do trecho (melhor janela, envelope e avisos).
- **`SpeechEngine`:** o protocolo do motor, com `PocketSpeechEngine` (FluidAudio) e `MemorySpeechEngine` (testes e plataformas sem o pacote).
- **`VoiceStore`, `DeviceVoiceStore`, `SyncedVoiceStore`, `VoiceBackup`:** onde as vozes ficam no aparelho e como o trecho e o nome sincronizam pelo `LibraryDatabase`.
- **`VoicesModel` e `VoiceCreationModel`:** as telas de Voices e de criação, em seis passos (`source`, `recording`, `excerpt`, `consent`, `name`, `done`).

## Approach

1. **Estratégia da solução:** o roteiro (`SpeechScript`) vira frases com idioma; o `ListenPlayer` pede ao `VoiceLibrary` um fluxo de quadros de áudio para todas as frases de uma vez (uma sessão do motor por voz), agenda cada quadro na saída de áudio e avança `index` conforme os quadros tocam. O motor roda só na CPU (`computeUnits: .uniform(.cpuOnly)`, pesos `int8`), em Core ML pelo FluidAudio. As vozes próprias são um trecho de 24 kHz guardado no aparelho mais um arquivo de voz por idioma baixado, gerado localmente. O Ouvir só aparece com a flag remota `voices` ligada e, quando a cobrança vale, com o Pro (`pro.perform`).
2. **Decisões:**
   - **Ouvir no aparelho com o Pocket TTS** (`docs/decisions.md`, 23/10/2026; fase 7c): nenhum serviço pago na nuvem (decisão do usuário), o texto e a voz não saem do aparelho. ADR 0006 (Ouvir com voz gerada no aparelho, com as vozes fora da VPS).
   - **Pocket TTS pelo FluidAudio 0.17.7** (23/10/2026, teste técnico da 7c.3): fixado em `exact`, usado só pelo `TablyData`, em iOS, macOS e visionOS; português com o modelo de 24 camadas e inglês com o normal; só CPU, porque o Neural Engine não compila o modelo de 24 camadas e o app passava de 2 GB de memória. Sem espeak, para o app não carregar código GPL.
   - **Voz padrão Tabby** (23/10/2026): personagem original, dentro do app (512.000 bytes por idioma), com autorização de quem emprestou a voz; o nome lembra o TabNews e não uma pessoa.
   - **Um modelo por idioma, baixado só quando a pessoa pede** (23/10/2026): fora do backup, e o download segue com a pessoa fora da tela porque o `VoiceLibrary` mora na janela.
   - **Criar a própria voz no app** (23/10/2026, etapas 7c.5a a 7c.5c): trecho de 5 a 10 s (o limite de 10 s vem do encoder de clonagem), consentimento obrigatório, nome, prévia, até 10 vozes; a mesma voz é gerada para cada idioma baixado, inclusive os baixados depois.
   - **Sincronização no Pro só do trecho e do nome** (23/10/2026, 7c.5c): os arquivos de voz são gerados em cada aparelho, o que também sobrevive a uma troca de versão do modelo. A marca de remoção é a única coisa que apaga uma voz em outro aparelho.
   - **Comentários no Ouvir, com escolha** (23/10/2026, 7c.6): "Read Comments" no player, na ordem da árvore, com "<autor> comentou." ou "<autor> respondeu." antes de cada um, até 50.
   - **Player como o Música** (pedido do usuário, 23/10/2026): o texto acompanha a leitura, frase a frase, como a letra no Música; mini player no `tabViewBottomAccessory` (iOS) e na barra lateral (Mac e visionOS), player cheio em folha.
   - **Barra de progresso do player é `ProgressView(value:)`** por exceção pedida pelo usuário até o redesenho do player (`allow.progress-bar` no `.byescaleira-sdd.json`, ADR 0010).
   - **Frases faladas no código, fora do catálogo** (23/10/2026): são fala e não interface; ficam em português e em inglês, os dois idiomas de voz.
   - **Adiado** (23/10/2026): 7c.7 (modelos nos Background Assets da Apple e vozes prontas extras no CloudKit) e o motor na Apple TV.
3. **Tratamento de erros:**
   - **Sem voz para o idioma:** `start` devolve falso e a tela leva a Voices; com outro idioma pronto, a voz desse idioma lê no lugar.
   - **Falha do motor:** `phase == .failed("Couldn't read this part. Try again.")` e tocar em tocar/pausar tenta de novo desde a linha atual.
   - **Download do modelo:** erros viram `.failed(<texto do erro>)` com "Try Again"; cancelar volta a `.missing`.
   - **Clonagem:** se falha, a voz recém-criada é apagada, para não deixar voz pela metade; no `completeOwnVoices` uma falha é ignorada e a próxima volta a tentar ao abrir Voices.
   - **Gravação e importação:** áudio curto, microfone negado e arquivo sem áudio voltam ao passo "source" com texto próprio; outro erro de criação fica no passo "name" com o texto do erro offline ou "Couldn't Create the Voice".
   - **Prévia:** falha liga `previewFailed` ("Couldn't Play the Preview").
4. **Riscos:**
   - **Memória e velocidade do modelo** (961 MB e 1,7 a 1,9× o tempo real no português; cerca de 600 MB e 2× no inglês, medidos no iPhone 17 Pro) → só CPU, `int8` e `prepare` ao abrir o post.
   - **Download grande** (1,56 GB em português e 433 MB em inglês, tamanhos fixos em `PocketSpeechEngine.downloadSize`) → baixa só a pedido, mostra o tamanho e o espaço ocupado, e remove com guia.
   - **Voz clonada sem consentimento** → o passo "consent" exige a marcação e o texto pede só a própria voz ou a de quem concordou; as vozes são privadas.
   - **Dois conjuntos de vozes divergirem entre aparelhos** → `SyncedVoiceStore.reconcile` com marca de remoção e limite de 10.
5. **Known divergences** (o que diverge do playbook `byescaleira-sdd`; nada foi corrigido):
   - **`.fontDesign(.rounded)`** em `VoicesScreen` e `PlayerScreen`; o playbook pede Bricolage nas ênfases e SF Pro no corpo. Coberto por `allow.display-font` até a fase B.
   - **`ProgressView(value: player.progress)`** na barra do player (`PlayerProgress`): o playbook pede `ProgressBar` (um `Gauge` `.linearCapacity`). É a exceção `progress-bar`, a pedido do usuário, até o redesenho do player; os controles do player (`PlayerTransport`, `PlayerOptions`) esperam o mesmo redesenho.
   - **Cópias de peças que existem no byescaleira-kit:** `AdaptiveList`, `AdaptiveRow`, `AdaptiveStack`, `GuideSheet`, `GuideAction`, `GuidePage`, `SymbolBadge`, `Chip`, `SelectionMark`, `Loading` e `FixedToolbarSpacer`. Saem na fase B.
   - **Lógica e estilo na view:** `PlayerLine` escolhe fonte, peso, opacidade e itálico por `kind` e estado; `MiniPlayer` decide o que mostrar por `placement == .inline`.
   - **`ListenPlayer` no `FeatureCore` com efeitos de sistema:** o tipo mistura a máquina de estados com `NowPlaying` (MediaPlayer) e o nome das chaves de `UserDefaults`; foi posto no `FeatureCore` para o `FeatureContent` não importar o `FeatureListen`.
   - **Consentimento só na sessão:** `VoiceCreationModel.hasConsent` não é gravado em lugar nenhum; não há registro de que a pessoa confirmou.
   - **Só dois idiomas de voz:** o app tem 10 idiomas, mas `VoiceLanguage` tem `pt-BR` e `en`, e `SpeechScript.language(of:)` só reconhece esses dois; um post em outro idioma é lido por uma voz em português ou inglês.
   - **Apple TV sem Ouvir:** o botão "Listen" e a criação de voz não existem no tvOS, e o FluidAudio só entra em iOS, macOS e visionOS; no tvOS o motor é o `MemorySpeechEngine`.
   - **Sem teste:** o retorno a 1× quando a velocidade gravada não está na lista, `PocketSpeechEngine` (precisa do modelo), `StreamAudioOutput`, `NowPlaying` (comandos remotos, interrupção e fone desconectado), `AudioPreviewPlayer`, `MicrophoneRecorder`, `MediaImporter`, `WaveFile`, `ListenAccessory`, `PlayerScreen`, `MiniPlayer`, `VoicesScreen`, `VoiceRow`, `VoiceCreationScreen`; o modo de fundo `audio`, o AirPlay e a pausa com VoiceOver só se conferem no aparelho.
   - **Spec congelada desatualizada:** a `docs/listen.md` fala de vozes prontas no banco público do CloudKit, de Background Assets, de "Quote:" e "item N" no roteiro, de controles na barra de ferramentas do Mac e num ornamento do Vision Pro, e do player na Apple TV. O código tem só a Tabby embutida, o download do FluidAudio, linhas sem "Quote:" nem "item N", o mini player na barra lateral do Mac e do Vision Pro, e nenhum player no tvOS. Vale o código.

## Structure

Targets e arquivos reais, em `TablyKit/Sources` e `TablyKit/Tests`:

- **`TablyDomain`:** `Voices/Voice.swift` (`VoiceLanguage`, `Voice`, `OwnVoice`, `VoiceModelState`), `Voices/VoiceSample.swift`; `Repositories/SpeechEngine.swift` (`SpeechClip`, `SpeechRequest`, `SpeechFrame`, `MemorySpeechEngine`), `VoiceStore.swift` (`MemoryVoiceStore`), `VoiceBackup.swift`.
- **`TablyData`:** `Speech/PocketSpeechEngine.swift` (com `WaveInfo`), `DeviceVoiceStore.swift`, `SyncedVoiceStore.swift`, `BundledVoiceStore.swift`, `SampleVoiceStore.swift` (Debug); `Voices/tabby-en.bin` e `tabby-pt-BR.bin` (recurso do pacote); `Library/LibraryDatabase+Voices.swift` e `VoiceEntity`; `TablyDatabase.swift` (`voiceStore`, `speechEngine`).
- **`FeatureCore`:** `Listen/ListenPlayer.swift`, `SpeechScript.swift`, `SpeechAudioOutput.swift`, `NowPlaying.swift`; `Voices/VoiceLibrary.swift`; `Flags/FeatureFlag.swift` (`voices` e `proGate`).
- **`FeatureListen`:** `VoicesModel.swift`, `VoicesModel+Text.swift`, `VoicesScreen.swift`, `VoiceRow.swift`, `PlayerScreen.swift`, `MiniPlayer.swift`, `ListenPlayer+Text.swift`, `PreviewPlayer.swift`; `Creation/VoiceCreationModel.swift`, `VoiceCreationModel+Text.swift`, `VoiceCreationScreen.swift`, `VoiceAudio.swift`, `WaveFile.swift`.
- **`FeatureContent`:** `ContentListen.swift` (botão "Listen" e preparo do modelo) e `ContentModel+Listen.swift` (`makeSpeechScript`).
- **`FeatureSettings`:** `SettingsScreen.swift` (linha "Voices") e `AboutSections.swift` (créditos do Pocket TTS e do FluidAudio).
- **`AppShell`:** `ListenAccessory.swift` (mini player e folha do player), `TablyWindow.swift` (cria o `VoiceLibrary` e o `ListenPlayer`), `RouteScreen.swift` (rota de Voices).
- **App:** `Tably/Tably/Info.plist` (`UIBackgroundModes` com `audio`) e `InfoPlist.xcstrings` (`NSMicrophoneUsageDescription`).
- **Testes:** `FeatureCoreTests` (`ListenPlayerTests`, `SpeechScriptTests`, `VoiceLibraryTests`, `OwnVoiceLibraryTests`), `FeatureListenTests` (`VoicesModelTests`, `OwnVoicesModelTests`, `VoiceCreationModelTests`), `TablyDomainTests/VoiceSampleTests`, `TablyDataTests` (`DeviceVoiceStoreTests`, `SyncedVoiceStoreTests`, `BundledVoiceStoreTests`, `WaveInfoTests`).

## Operations

1. **Regras puras do trecho e da voz:** `VoiceSample` (24 kHz, quadros de 50 ms, `bestWindow` de 10 s, `issues` com os limiares de volume, estouro e silêncio, `envelope`), `OwnVoice` (limite de 10, nome de até 30, 5 a 10 s) e `Voice`/`VoiceLanguage`. Verificação: `VoiceSampleTests`.
2. **Roteiro:** `SpeechScript` percorre os blocos do markdown (títulos, parágrafos, listas, citações e detalhes), divide em frases com `NLTokenizer(.sentence)`, detecta o idioma por bloco com `NLLanguageRecognizer` (só português e inglês, com no mínimo 20 letras e os primeiros 2.000 caracteres), pula código, tabela e fórmula com um aviso curto e acrescenta até 50 comentários. Depende de: 1. Verificação: `SpeechScriptTests`.
3. **Armazenamento das vozes:** `DeviceVoiceStore` guarda em `Application Support/Voices/Own/<id>/` o `reference.caf` (24 kHz mono), o `voice.json` e um `<idioma>.bin` por idioma, exclui a pasta do backup e apaga pastas sem detalhes; `SyncedVoiceStore` serializa as operações e reconcilia com o `VoiceBackup` (`LibraryDatabase`) por marca de remoção; `BundledVoiceStore` lista a Tabby do pacote. Depende de: 1. Verificação: `DeviceVoiceStoreTests`, `SyncedVoiceStoreTests`, `BundledVoiceStoreTests`.
4. **Motor:** `PocketSpeechEngine` baixa e apaga o modelo de cada idioma, informa o tamanho, aquece, fala uma frase (`speak`), transmite quadros marcados com a linha de origem (`stream`, uma sessão por voz) e clona uma voz (`cloneVoice`); remove as 27 vozes de exemplo que vêm com o modelo; `MemorySpeechEngine` serve aos testes e à Apple TV. Depende de: 1. Verificação: sem teste do `PocketSpeechEngine`; os testes usam o `MemorySpeechEngine`.
5. **Biblioteca de vozes:** `VoiceLibrary.load`, `download`, `cancel`, `deleteModel`, `choose` (por idioma, em `tably.voices.chosen`), `createVoice`, `renameVoice`, `deleteVoice` e `completeOwnVoices`, que gera a voz própria para os idiomas que ainda não a têm. Depende de: 3 e 4. Verificação: `VoiceLibraryTests`, `OwnVoiceLibraryTests`.
6. **Player:** `ListenPlayer.start`, `listen`, `prepare`, `toggle`, `next`, `previous`, `jump`, `stop`; `play(from:)` monta um `SpeechRequest` por linha com a voz do idioma (ou a de outro idioma pronto), consome o fluxo e agenda os quadros; `readsComments` e `rate` ficam em `tably.listen.comments` e `tably.listen.rate`; `StreamAudioOutput` toca os quadros com a sessão `.playback` e `.spokenAudio`; `NowPlaying` publica título, autor e progresso e liga play, pause, próximo e anterior. Depende de: 2 e 5. Verificação: `ListenPlayerTests`.
7. **Criação da voz:** `VoiceCreationModel` conduz os seis passos (gravar até 15 s com medidor de 28 níveis, ou importar até 120 s de áudio ou vídeo, ajustar a janela em 48 barras, consentimento, nome, criar e ouvir a prévia). Depende de: 5. Verificação: `VoiceCreationModelTests`.
8. **Tela Voices:** `VoicesModel` agrupa as vozes por idioma com o estado do modelo, baixa, escolhe, renomeia, apaga (com guia), toca a prévia e abre a criação quando há idioma baixado e menos de 10 vozes. Depende de: 5 e 7. Verificação: `VoicesModelTests`, `OwnVoicesModelTests`.
9. **Integração no app:** `ContentListenItem` mostra "Listen" com a flag `voices` e o Pro; `ListenPreparation` aquece o modelo ao abrir o post; `ListenAccessory` põe o mini player acima da barra de abas (iOS) ou na barra lateral (macOS e visionOS) e a folha do player. Depende de: 6 e 8. Verificação: `scripts/build.sh Debug` e `scripts/ui-test.sh` (sem teste unitário).

## Norms

- **Arquitetura:** `ListenPlayer`, `VoiceLibrary`, `VoicesModel` e `VoiceCreationModel` são `@MainActor @Observable`; o motor, a saída de áudio, o gravador, o importador e o reprodutor de prévia entram por protocolo, para os testes trocarem por falsos. O `FeatureContent` não importa o `FeatureListen`: o post cria o `SpeechScript` e pede ao `ListenPlayer`, que mora no `FeatureCore`.
- **Código:** zero comentários, zero warnings, Swift Testing para a lógica; tokens do `TablyDesignSystem` (`.playControl`, `.rowHeight`, `.opacitySoft`).
- **Textos:** chaves em inglês no catálogo de 10 idiomas para a interface; as frases faladas e a frase da prévia ficam no código, em português e inglês.
- **Design:** sem anéis (o progresso do player é uma barra, com a exceção registrada); confirmação por `GuideSheet`; barras de ferramentas sem `.fill`; Reduzir movimento respeitado no texto do player (sem rolagem animada) e nas animações do cabeçalho de cada voz; o rodapé do player para em `xxxLarge`.
- **Plataformas:** iPhone, iPad, Mac e Vision Pro com Ouvir e criação de voz; a Apple TV não tem Ouvir nem criação (só lê, e o motor não compila no tvOS).
- **Pro e flags:** Ouvir depende da flag remota `voices` (desligada por padrão) e do Pro quando a cobrança vale (`proGate`); desligar `voices` esconde o Ouvir e a tela, sem apagar o que foi baixado ou criado.
- **Verificação:** `scripts/test.sh --affected` por commit; leitura em voz, tela bloqueada, AirPlay e velocidade real só no iPhone físico.

## Safeguards

- **Funcional:**
  - Só há voz em português do Brasil e em inglês; cada trecho usa a voz escolhida do idioma dele, ou a de outro idioma pronto quando falta.
  - Código, tabelas e fórmulas nunca são lidos; links são lidos pelo texto, nunca pela URL.
  - No máximo 50 comentários entram no roteiro; `Read Comments` ligado por padrão.
  - Velocidades possíveis: 0,75×, 1×, 1,25×, 1,5× e 2×, sem mudar o tom.
  - Até 10 vozes criadas, nome de 1 a 30 caracteres, trecho de 5 a 10 s, gravação de até 15 s e importação de até 120 s de áudio.
  - A criação de uma voz só avança do passo "consent" com a caixa marcada ("This is my voice, or I have permission to use it").
  - Falha na clonagem apaga a voz recém-criada; apagar uma voz limpa a escolha dela.
  - A voz Tabby não pode ser renomeada nem apagada.
- **Desempenho:**
  - Cada quadro de áudio tem 24 kHz, mono, e a leitura começa em cerca de 6 s na primeira frase (o modelo aquece); o app prepara o modelo ao abrir o post.
  - Medido no iPhone 17 Pro: português com 961 MB e 1,7 a 1,9× o tempo real; inglês com cerca de 600 MB e cerca de 2×.
  - O motor roda só na CPU, em `int8`; não usa o Neural Engine nem a GPU, para funcionar com o app em segundo plano.
  - Downloads: português 1,56 GB (cerca de 780 MB em disco) e inglês 433 MB (cerca de 275 MB), com progresso que só atualiza a cada 1%.
- **Segurança e privacidade:**
  - O texto do post e dos comentários, a voz clonada e o áudio gerado nunca saem do aparelho: a clonagem e a síntese rodam no `PocketSpeechEngine`, em Core ML, sem servidor do Tably.
  - A única rede do Ouvir é o download do modelo de cada idioma pelo FluidAudio, a pedido da pessoa; sem dados dela.
  - Nenhuma voz sem consentimento: o passo "Is This Voice Yours?" exige a confirmação de que a voz é da pessoa ou de quem autorizou, e a licença do Pocket TTS proíbe clonar sem consentimento. As vozes criadas são privadas, não se compartilham nem se publicam.
  - O trecho (`reference.caf`), os arquivos de voz e os modelos ficam em `Application Support`, fora do backup do iCloud.
  - No Pro, só o trecho e o nome da voz própria sincronizam, pelo iCloud privado da pessoa (`VoiceEntity` no `TablyLibrary`); os arquivos de voz são regenerados em cada aparelho. Nada vai ao banco público do CloudKit.
  - O microfone só é pedido ao gravar (`AVAudioApplication.requestRecordPermission`), é solto ao parar ou fechar, e `NSMicrophoneUsageDescription` está traduzido nos 10 idiomas.
  - O áudio gravado, importado ou de prévia nunca é logado; o código desta área não escreve logs.
  - A Tabby é um personagem original, com a voz de Rafael clonada com autorização dele (segundo a spec congelada), e nenhuma voz se passa por uma pessoa real.
- **Integração e compatibilidade:**
  - Chaves de `UserDefaults`: `tably.voices.chosen` (idioma para id da voz), `tably.listen.rate` e `tably.listen.comments`; em Debug, `tably.developer.sampleVoices` e `tably.developer.sampleRecording`. Renomear apaga a escolha da pessoa.
  - Pastas: `Application Support/Voices` (modelos) e `Application Support/Voices/Own/<id>/` (`reference.caf`, `voice.json`, `pt-BR.bin`, `en.bin`); o `PocketSpeechEngine.standard()` apaga `Application Support/fluidaudio` ao iniciar.
  - Esquema `TablyLibrary` (container `iCloud.tably`): `VoiceEntity` com `id`, `name`, `created`, `reference` (armazenamento externo) e `removed`; mudar isso **QUEBRA** a sincronização das vozes entre aparelhos.
  - Flags remotas `voices` e `proGate` (`FeatureFlag.pro`); o app é Pro quando a flag `proGate` está desligada ou há assinatura ativa.
  - `Info.plist` com `UIBackgroundModes` `audio` e o `NSMicrophoneUsageDescription` em `InfoPlist.xcstrings`; o FluidAudio fixo em `0.17.7`, só em iOS, macOS e visionOS.
  - Chaves de texto em inglês, como "Listen", "Voices", "Create Your Voice", "Is This Voice Yours?", "Read Comments", "Stop Listening" e "Download a voice in Voices to listen to posts."; renomear sem o `scripts/strings.sh` deixa as traduções órfãs.
  - Créditos obrigatórios no Sobre: Pocket TTS, da Kyutai (CC BY 4.0, pesos), e FluidAudio (Apache 2.0).
- **Fora do escopo:**
  - Voz na nuvem, voz de outra pessoa sem consentimento, compartilhar ou exportar vozes.
  - Ler em idiomas além de português do Brasil e inglês.
  - Ouvir na Apple TV e criar voz na Apple TV.
  - Vozes prontas extras no CloudKit, modelos nos Background Assets, "Compartilhar para o Tably" e o Voice Lab.
  - Escolher um motor diferente do Pocket TTS e usar o Neural Engine.
