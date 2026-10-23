# Ouvir (fase 7c)

A fase 7c do [roadmap.md](roadmap.md) faz o Tably ler o post e os comentários em voz alta, como um podcast. A voz é gerada no próprio aparelho pelo Pocket TTS, da Kyutai, que clona uma voz a partir de 5 a 20 segundos de áudio, sem treino. O Tably vem com uma voz padrão, a do Rafael, clonada com autorização do próprio dono, e quem usa pode criar a própria voz dentro do app, gravando ou escolhendo um arquivo de áudio. Tudo é de graça: nenhum serviço pago na nuvem. Tudo é Pro e fica atrás da flag remota `voices`. As decisões estão em [decisions.md](decisions.md); o que falta, em [backlog.md](backlog.md).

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

- **Padrão:** a voz do Rafael, clonada de 17,5 s de gravação dele. Os arquivos da voz (512 KB por idioma) vão dentro do app; os modelos não.
- **Prontas (até 5, depois):**
  - Os registros `Voice` ficam no banco público do CloudKit (`iCloud.tably`), lidos sem conta do iCloud: `id`, `name`, `language`, `style`, `kind` (`recording` ou `character`), `revision`, `minimumApp`, a referência de áudio como `CKAsset` (10 a 20 s), a prévia (`CKAsset`, cerca de 10 s) e a ordem.
  - O app guarda o catálogo e o relê no máximo a cada 6 horas.
  - Publicar uma voz é criar o registro no CloudKit Console ou no admin (`docs/admin.md`), sem novo build.
- **Criadas pela pessoa** (no iPhone, iPad, Mac e Vision Pro):
  1. **Origem:** gravar no app, com um texto curto na tela para ler e um medidor de nível em barras; ou escolher qualquer arquivo de áudio ou vídeo (Arquivos, Fotos, compartilhar para o Tably).
  2. **Trecho:** o app sugere os melhores 10 a 20 segundos (fala contínua, pouco ruído e sem estouro), e a pessoa ajusta numa forma de onda.
     - Avisa quando o áudio está baixo, estourado ou com silêncio demais.
  3. **Consentimento:** um guia pede a confirmação de que a voz é da pessoa ou de quem autorizou. Sem marcar, não continua.
  4. **Nome e prévia:** a pessoa dá um nome e ouve a voz lendo uma frase. A voz entra na lista do idioma escolhido.
  - Ficam no aparelho (Application Support) e, com o Pro no iCloud privado, sincronizam entre os aparelhos da pessoa.
  - Limite de 10 vozes criadas.
- **Escolha:** uma voz por idioma, com a marca de escolha e o chip "In Use". A primeira voz de um idioma já fica escolhida.

## Modelos e downloads

- **Um pacote por idioma:** os modelos do Pocket TTS (cerca de 200 MB por idioma em int8; o tamanho final sai do teste técnico) vão em Background Assets hospedados pela Apple, com um pacote por idioma (`voice-pt`, `voice-en`).
  - São baixados sob demanda na primeira vez que a pessoa escolhe uma voz daquele idioma, com progresso na tela.
  - A Apple hospeda até 200 GB e 100 pacotes por app ([limites](https://developer.apple.com/help/app-store-connect/reference/apple-hosted-asset-pack-size-limits)).
  - Em desenvolvimento, os pacotes são servidos pelo mock local das ferramentas de Background Assets do Xcode.
- **Vozes prontas:** a referência e a prévia vêm do CloudKit e ficam em cache, junto com o embedding já calculado.
- **Apagar:** cada idioma baixado mostra quanto ocupa e tem Apagar. Apagar o modelo de um idioma não apaga as vozes criadas, só pede o download de novo para ouvir.
- **Backup:** o cache e os modelos ficam fora do backup do iCloud. As referências das vozes criadas entram no backup e na sincronização, porque não dá para recriá-las.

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
- **Divisão:** o texto vira frases (`NLTokenizer(.sentence)`), e a frase seguinte é gerada enquanto a atual toca, para não haver silêncio entre elas.

## Player

- **Motor:**
  - `AVAudioEngine` com `AVAudioPlayerNode` e buffers PCM de 24 kHz.
  - A velocidade vai de 0,75× a 2× (`AVAudioUnitTimePitch`, sem mudar o tom).
  - Avançar e voltar pulam de frase em frase, ou de comentário em comentário quando o botão é segurado.
- **Segundo plano e tela bloqueada:**
  - Sessão `.playback` com `.spokenAudio` e o modo de fundo `audio`.
  - `MPNowPlayingInfoCenter` com título, autor e progresso por frases.
  - `MPRemoteCommandCenter` para tocar, pausar, avançar e voltar.
  - Interrupções e fones desconectados pausam.
- **AirPlay e Apple TV:** `AVRoutePickerView` no player. Na Apple TV, o post ganha Ouvir e o player ocupa a tela, controlado pelo controle remoto.
- **Onde aparece:**
  - **Post:** botão **Listen** (`headphones`) na barra, num grupo próprio antes do coração.
  - **Mini player:** acima da barra de abas (`tabViewBottomAccessory`), com título, play/pause e próximo. Tocar abre o player cheio.
  - **Player cheio:** uma folha com título, autor, frase atual em destaque, barra de progresso (nunca anel), velocidade, avançar e voltar, AirPlay e voz.
  - **Vozes:** na aba Você, na seção própria dentro da Pro, e pelo atalho do player.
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
| 7c.1 | Ferramentas Piper em `scripts/voices/` (saem na 7c.4) e as frases de teste |
| 7c.2 | Tela de vozes, estado compartilhado e download verificado (sobre o catálogo da VPS; muda na 7c.4) |
| 7c.3 | Teste técnico: Pocket TTS no iPhone pelo FluidAudio, o motor `SpeechEngine` e a voz padrão escolhida |
| 7c.4 | Voz padrão e Ouvir o post, atrás da flag: download do modelo no app (com progresso e em disco), a tela de vozes adaptada, o botão Listen, o player cheio e o mini player; sobe no TestFlight |
| 7c.5 | Criar a própria voz: gravar ou importar, cortar, consentimento, nome e prévia, com sincronização privada no Pro |
| 7c.6 | Segundo plano, tela bloqueada, AirPlay e Apple TV, comentários e versão traduzida |
| 7c.7 | Modelos nos Background Assets da Apple e vozes prontas extras no CloudKit |

## O que fica com você

- **Voz padrão:** já gravada (`audio.wav`, 17,5 s). Uma gravação lendo uma notícia com energia de apresentador, num lugar silencioso, deixa a voz ainda mais viva; dá para trocar a qualquer momento.
- **Vozes prontas extras (7c.7):** de 10 a 20 segundos limpos de cada pessoa que autorizar, com a autorização guardada.
- **TestFlight (7c.4):** subir o build com a flag `voices` ligada só para você.
- **Aparelho:** ouvir com fone, na tela bloqueada e no AirPlay; o simulador não mostra a velocidade real.
- **O notebook com Windows não é mais necessário.** Não há treino nem conjunto de frases para gerar.
