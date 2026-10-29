# Ouvir (fase 7c) (histórico)

Congelada em 29/10/2026; a verdade atual está em [`spdd/prompt/TBL-008-202610291904-[Codify]-listen-on-device-voices.md`](../spdd/prompt/TBL-008-202610291904-[Codify]-listen-on-device-voices.md).

A fase 7c do [roadmap.md](roadmap.md) faz o Tably ler o post e os comentários em voz alta, como um podcast. A voz é gerada no próprio aparelho pelo Pocket TTS, da Kyutai, que clona uma voz a partir de 5 a 20 segundos de áudio, sem treino. O Tably vem com uma voz padrão, a Tabby, um personagem original com a voz do Rafael (clonada com autorização dele), e quem usa pode criar a própria voz dentro do app, gravando ou escolhendo um arquivo de áudio. Tudo é de graça: nenhum serviço pago na nuvem. Tudo é Pro e fica atrás da flag remota `voices`. As decisões estão em [decisions.md](decisions.md); o que falta, em [backlog.md](backlog.md).

## Princípios

- **O texto e a voz não saem do aparelho.** O app gera a fala e clona a voz localmente. A rede só serve para baixar o modelo do idioma e as vozes prontas.
- **Tudo no app, sem instalar nada.** Criar uma voz leva menos de um minuto: gravar ou escolher um áudio, cortar o trecho, confirmar e ouvir. Não há treino, computador nem MCP.
- **Nenhuma voz sem consentimento.** Antes de criar uma voz, a pessoa confirma que ela é dela ou de quem autorizou. A licença do Pocket TTS proíbe clonar voz sem consentimento.
  - As vozes criadas são privadas: ficam só nos aparelhos da pessoa e não se compartilham.
  - As 5 vozes prontas são gravações autorizadas por escrito.
- **Ouvir é consumo.** Funciona também na Apple TV e no AirPlay, e não muda nada no TabNews. Criar voz exige microfone ou arquivos, então não existe na Apple TV: lá aparecem as vozes prontas e as sincronizadas.
- **O código não se lê.** Blocos de código, tabelas e fórmulas são pulados com um aviso curto falado ("Code block skipped").
- **Tudo é Pro e desligável.** Fica atrás das flags `voices` e `pro` até a loja da fase 11. Desligar `voices` esconde o Ouvir e a tela de vozes, sem apagar o que já foi baixado ou criado.

## Motor: Pocket TTS

- **Modelo:** [kyutai-labs/pocket-tts](https://github.com/kyutai-labs/pocket-tts).
  - Tem 100 milhões de parâmetros e roda em tempo real na CPU, com saída de 24 kHz.
  - Fala português, inglês, francês, alemão, espanhol, italiano e holandês.
  - O código é MIT e os pesos são CC-BY-4.0, o que pede crédito no Sobre.
- **Clonagem:** a voz é um embedding calculado a partir do áudio de referência. Calcular demora alguns segundos, uma vez só; depois carregar o embedding é imediato.
- **Rodar no iPhone** (decidido no teste técnico da 7c.3):
  - Pelo [FluidAudio](https://github.com/FluidInference/FluidAudio) 0.17.7 (Apache-2.0), um pacote Swift que roda o Pocket TTS em Core ML, fixado na versão e usado só pelo `TablyData` (`PocketSpeechEngine`).
  - O português usa o modelo de 24 camadas (`portuguese_24l`), mais natural; o inglês, o modelo normal, porque o de 24 camadas não existe em inglês.
  - Pesos int8 e só CPU e GPU (`avoidNeuralEngine`): o Neural Engine não compila o modelo de 24 camadas, e com ele o app passava de 2 GB de memória e era encerrado.
- **Medido no iPhone 17 Pro:**

  | Modelo | Velocidade | Memória | Carregar |
  | --- | --- | --- | --- |
  | Português, 24 camadas | 1,7 a 1,9× o tempo real | 961 MB | 3,9 s com o modelo em disco |
  | Inglês, normal | ~2× | ~600 MB | 38 s na primeira vez, com o download |

  - A primeira frase leva cerca de 6 s, porque o modelo aquece. O Ouvir prepara o modelo assim que o post abre.
- **Vozes descartadas por qualidade:** o Supertonic 3 (mais rápido, mas sem naturalidade) e o Chatterbox (mais natural, mas com 2,2 GB e abaixo do tempo real). A voz na nuvem também ficou de fora (decisão do usuário: nada pago).
- **Sem espeak:** o Pocket TTS tem tokenizador próprio. Por isso o app não embute código GPL e não precisa ser publicado como GPL.

## Vozes

- **Padrão:** a Tabby, personagem original com a voz do Rafael, clonada de 17,5 s de gravação dele. O nome lembra o TabNews e não uma pessoa: nenhuma voz se passa por alguém real. Os arquivos da voz (512 KB por idioma) vão dentro do app; os modelos não.
- **Prontas (até 5, depois):**
  - Os registros `Voice` ficam no banco público do CloudKit (`iCloud.tably`), lidos sem conta do iCloud: `id`, `name`, `language`, `style`, `kind` (`recording` ou `character`), `revision`, `minimumApp`, a referência de áudio como `CKAsset` (10 a 20 s), a prévia (`CKAsset`, cerca de 10 s) e a ordem.
  - O app guarda o catálogo e o relê no máximo a cada 6 horas.
  - Publicar uma voz é criar o registro no CloudKit Console ou no admin (`docs/admin.md`), sem novo build.
- **Criadas pela pessoa** (no iPhone, iPad, Mac e Vision Pro):
  1. **Origem:** gravar no app, com um texto curto na tela para ler e um medidor de nível em barras (até 15 s); ou escolher um arquivo de áudio ou vídeo (Arquivos e Fotos). Compartilhar para o Tably fica no backlog.
  2. **Trecho:** o app sugere os melhores 10 segundos (fala contínua, sem estouro e com pouco silêncio), e a pessoa ajusta numa forma de onda em barras. O mínimo é 5 s.
     - O limite de 10 s vem do encoder de clonagem do Pocket TTS no FluidAudio (entrada fixa de 240.000 amostras a 24 kHz); a clonagem do teste técnico usou o mesmo caminho.
     - Avisa quando o áudio está baixo, estourado ou com silêncio demais.
  3. **Consentimento:** um guia pede a confirmação de que a voz é da pessoa ou de quem autorizou. Sem marcar, não continua.
  4. **Nome e prévia:** a pessoa dá um nome e ouve a voz lendo uma frase.
  - **Uma voz, todos os idiomas baixados:** o mesmo trecho gera a voz para cada idioma com modelo no aparelho, porque cada pacote do Pocket TTS tem o próprio encoder (cerca de 28 MB, baixado na primeira criação). Quando a pessoa baixa outro idioma depois, a voz é gerada para ele a partir do trecho guardado.
  - **No aparelho:** `Application Support/Voices/Own/<id>/`, com o trecho (`reference.caf`, 24 kHz mono), um arquivo de voz por idioma e os metadados (nome, data). Fora do backup, como os modelos.
  - **Sincronização no Pro:** só o trecho e o nome vão para o iCloud privado; cada aparelho gera os arquivos de voz localmente, o que também sobrevive a uma troca de versão do modelo.
  - Renomear e apagar pelo deslize e pelo menu; apagar abre um guia.
  - **Entrada:** a linha "Create Your Voice" abaixo do herói da tela de vozes abre o guia de criação (6 passos). Fica desligada sem idioma baixado ou no limite, com o motivo no rodapé. Não existe na Apple TV.
  - Limite de 10 vozes criadas.
- **Escolha:** uma voz por idioma, com a marca de escolha e o chip "In Use". A primeira voz de um idioma já fica escolhida.

## Modelos e downloads

- **Um modelo por idioma, baixado no app:** a linha da voz mostra quanto vai baixar e baixa só quando a pessoa pede.
  - Hoje o download vem do repositório público do FluidAudio no Hugging Face, pelo próprio FluidAudio: em disco, com retomada e progresso.
  - Vai para `Application Support/Voices`, fora do backup do iCloud.
  - Depois do download, o app apaga as 27 vozes de exemplo que vêm no pacote.
  - Tamanhos medidos no iPhone 17 Pro:

    | Idioma | Download | No aparelho |
    | --- | --- | --- |
    | Português | 1,56 GB | cerca de 780 MB |
    | Inglês | 433 MB | cerca de 275 MB |

  - O download segue quando a pessoa sai da tela, porque fica no `VoiceLibrary` da janela.
  - Os Background Assets da Apple entram na 7c.7.
- **Voz padrão:** os arquivos da voz (512 KB por idioma) vão dentro do app.
- **Apagar:** "Remove Download" no deslize e no menu de uma voz pronta apaga o modelo daquele idioma, mostrando o espaço que libera. As vozes ficam e baixam de novo quando a pessoa ouvir.
- **Prévia:** gerada no aparelho com a voz, numa frase curta escrita no idioma da voz (fica no código, fora do catálogo de textos, porque é fala e não interface), e tocada em seguida. Tocar no indicador de "preparando" cancela. Na primeira vez leva alguns segundos, porque o modelo aquece; a linha mostra "Preparing the voice…".
- **Apple TV:** a linha Voices não aparece até o FluidAudio compilar para o tvOS (backlog).

## Leitura

- **O que se lê, em ordem:**
  1. título;
  2. "by <autor>";
  3. corpo, bloco a bloco: títulos, parágrafos, listas com "item 1…" e citações com "Quote:";
  4. ao fim, "N comments" e, se a pessoa escolher, os comentários na ordem da árvore, com "<autor> replied" antes de cada um.
- **Pulado:** código, tabelas, fórmulas, imagens e HTML, com uma frase curta ("Code block skipped", "Table skipped"). Links são lidos pelo texto, nunca pela URL.
- **Idioma:**
  - Cada trecho usa a voz escolhida para o idioma dele, detectado com o `LanguageDetector` que já existe.
  - Se o post está mostrando a tradução, lê-se a versão traduzida.
  - Sem voz para o idioma, o botão Ouvir explica e leva à tela de vozes.
- **Divisão:** o texto vira frases (`NLTokenizer(.sentence)`). O post inteiro vai numa só sessão de streaming do Pocket TTS (`PocketTtsSession`): a voz é processada uma vez e o áudio chega em quadros de 80 ms, marcados com a frase de origem. Assim frases curtas não travam esperando a próxima, e o destaque segue o quadro que está tocando.

## Player

- **Motor:**
  - `AVAudioEngine` com `AVAudioPlayerNode` e buffers PCM de 24 kHz.
  - A velocidade vai de 0,75× a 2× (`AVAudioUnitTimePitch`, sem mudar o tom).
  - Avançar e voltar pulam de frase em frase, ou de comentário em comentário quando o botão é segurado.
- **Segundo plano e tela bloqueada:**
  - Sessão `.playback` com `.spokenAudio` e o modo de fundo `audio`.
  - `MPNowPlayingInfoCenter` com título, autor e progresso por frases.
  - `MPRemoteCommandCenter` para tocar, pausar, avançar e voltar.
  - Interrupções (a sessão fica inativa) e fones desconectados pausam.
  - O modelo roda só na CPU: o iOS não deixa usar a GPU com o app em segundo plano.
  - **Parar** (`xmark` no player e no menu do mini player) encerra tudo: some o acessório, a sessão de áudio é desativada e a tela bloqueada perde o Now Playing.
- **AirPlay e Apple TV:** `AVRoutePickerView` no player. Na Apple TV, o post ganha Ouvir e o player ocupa a tela, controlado pelo controle remoto.
- **Onde aparece:**
  - **Post:** botão **Listen** (`headphones`) na barra, num grupo próprio antes do coração.
  - **Por plataforma, como o app Música** (pedido do usuário em 23/10/2026):
    - **iPhone:** mini player acima da barra de abas (`tabViewBottomAccessory`), com o título do post, play/pause e próximo. Tocar nele abre o player cheio numa folha que sobe a partir do mini player.
    - **iPad:** o mesmo acessório da barra de abas. Com a barra lateral aberta, ele fica no rodapé do conteúdo, como no Música do iPadOS. O player cheio abre em folha.
    - **Mac:** os controles e o visor do que está tocando (título, autor, barra de progresso) ficam na barra de ferramentas da janela, como no Música do macOS. O player cheio abre numa janela própria e pequena, como o MiniPlayer do Música.
    - **Apple TV:** o player ocupa a tela inteira com o texto do post rolando como a letra no Música da TV, e responde ao controle remoto (pausar, avançar e voltar frase a frase). Depende do motor no tvOS (backlog).
    - **Vision Pro:** os controles ficam num ornamento embaixo da janela, como no Música do visionOS.
  - **Player cheio:** título, autor, barra de progresso (nunca anel), velocidade, voltar e avançar, AirPlay e a voz.
    - **Rodapé** (pedido do usuário: "tudo mini, mal distribuído"): num painel de vidro com a largura toda. Em cima a barra e a frase atual; no meio voltar, play (72 pt, proeminente) e avançar, espalhados; embaixo três colunas iguais: velocidade (o valor, como "1×"), AirPlay e vozes. O texto do rodapé para em xxxLarge para a leitura continuar visível em AX.
    - Título e rodapé são `safeAreaBar`, então o texto passa desfocado por baixo dos dois (`scrollEdgeEffectStyle(.soft)`; no visionOS fica sem o efeito).
    - **O texto acompanha a leitura, como a letra no Música** (pedido do usuário em 23/10/2026): o post aparece frase a frase, a que está sendo lida fica em destaque e o texto rola sozinho para mantê-la à vista. As já lidas ficam mais apagadas, e tocar numa frase pula para ela.
    - Com Reduzir movimento, o texto pula para a frase atual em vez de rolar animado.
    - O VoiceOver lê a frase atual como valor do texto, sem anunciar cada rolagem.
  - **Vozes:** na aba Ajustes, na seção própria dentro da Pro, e pelo atalho do player.
- **Acessibilidade:**
  - Com o VoiceOver ligado, Ouvir avisa que vai tocar por cima e pausa quando o VoiceOver fala.
  - Os controles têm rótulos e valores.
  - Reduzir movimento tira a animação de onda do mini player.

## Construção

1. **Motor (7c.3):** `SpeechEngine` (protocolo no domínio) com o `PocketSpeechEngine` no `TablyData`. O Voice Lab, a tela de desenvolvedor usada para medir no iPhone, saiu depois das medições.
2. **Domínio:**
   - `Voice` (pronta ou criada), `VoiceModelPack` (idioma, estado do download) e `VoiceSample` (o trecho escolhido, com a checagem de nível).
   - `SpeechScript`, que transforma um `MarkdownDocument` com comentários em trechos com idioma.
   - Testes do roteiro: código pulado, links, listas e idioma por trecho.
3. **Dados:**
   - `CloudKitVoiceSource` (registros públicos `Voice`), `VoiceModelStore` (Background Assets) e `VoiceStore` (vozes criadas, embeddings e cache).
   - O `VoiceLibrary` e a tela de vozes da 7c.2 passam a usar essas fontes no lugar do catálogo na VPS.
4. **Feature `FeatureListen`:**
   - `VoicesModel`/`VoicesScreen` (já existe): idiomas baixados, vozes prontas e criadas, prévia, escolher e apagar.
   - `VoiceCreationModel`/`VoiceCreationScreen`: gravar ou importar, cortar, consentimento, nome e prévia.
   - `PlayerModel` (fila de frases, síntese adiantada, Now Playing e comandos remotos), mini player e `PlayerScreen`.
   - O post pede para ouvir pela navegação. O `FeatureContent` não importa o `FeatureListen`: um `ListenRequest` no `FeatureCore` leva o roteiro.
5. **Integrações:**
   - Modo de fundo `audio` e `NSMicrophoneUsageDescription` no `Info.plist` (com as traduções).
   - Background Assets (extensão e manifesto dos pacotes).
   - Registro `Voice` no esquema público do CloudKit.
   - Flags `voices` e `pro`.
6. **Textos:** chaves em inglês com as 9 traduções, inclusive as frases faladas ("by", "Code block skipped", "replied") nos idiomas de voz.

## Etapas

| Etapa | Entrega |
| --- | --- |
| 7c.1 | Ferramentas Piper em `scripts/voices/` (saíram na 7c.4a) e as frases de teste |
| 7c.2 | Tela de vozes, estado compartilhado e download verificado (sobre o catálogo da VPS, trocado na 7c.4a) |
| 7c.3 | Teste técnico: Pocket TTS no iPhone pelo FluidAudio, o motor `SpeechEngine` e a voz padrão escolhida |
| 7c.4a | Voz padrão dentro do app, download do modelo de cada idioma (com progresso, em disco e fora do backup), a tela de vozes adaptada e a prévia gerada no aparelho; saem o catálogo da VPS, o leitor de zip e as ferramentas Piper |
| 7c.4b | Ouvir o post: roteiro, botão Listen, player cheio e mini player, modelo preparado ao abrir o post; sobe no TestFlight |
| 7c.5a | Motor e lista das vozes criadas: clonar no aparelho (`SpeechEngine.cloneVoice`), `OwnVoiceStore` com trecho, arquivos por idioma e metadados, geração para idiomas baixados depois, renomear e apagar, e as vozes criadas dentro de cada idioma na tela de vozes (ícone de microfone, "Your voice", Renomear e Apagar no deslize e no menu) |
| 7c.5b | Criar a voz: gravar ou importar, trecho na forma de onda com sugestão e avisos, consentimento, nome e prévia; microfone no `Info.plist` (10 idiomas) e no entitlement do Mac |
| 7c.5c | Sincronização privada no Pro (trecho e nome no banco da Biblioteca, com reconciliação ao carregar as vozes) e os ajustes da revisão de integração |
| 7c.6 | Comentários no roteiro com a escolha "Read Comments" no player, e a versão traduzida (segundo plano, tela bloqueada e AirPlay entraram na 7c.4b; o motor no tvOS segue no backlog) |
| 7c.7 | Modelos nos Background Assets da Apple e vozes prontas extras no CloudKit |

## O que fica com você

- **Voz padrão:** já gravada (`audio.wav`, 17,5 s). Uma gravação lendo uma notícia com energia de apresentador, num lugar silencioso, deixa a voz ainda mais viva; dá para trocar a qualquer momento.
- **Vozes prontas extras (7c.7):** de 10 a 20 segundos limpos de cada pessoa que autorizar, com a autorização guardada.
- **TestFlight (7c.4):** subir o build com a flag `voices` ligada só para você.
- **Aparelho:** ouvir com fone, na tela bloqueada e no AirPlay; o simulador não mostra a velocidade real.
- **O notebook com Windows não é mais necessário.** Não há treino nem conjunto de frases para gerar.
