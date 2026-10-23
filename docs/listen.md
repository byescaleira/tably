# Ouvir (fase 7c)

A fase 7c do [roadmap.md](roadmap.md) faz o Tably ler o post e os comentários em voz, como um podcast. As vozes são neurais e rodam no aparelho, sem internet depois de baixadas. São próprias: uma referência curta de quem autorizou, clonada pelo Chatterbox para gerar o conjunto de treino e treinada como voz Piper leve. O app as baixa da VPS do usuário. Tudo é Pro e fica atrás da flag remota `voices`. As decisões estão em [decisions.md](decisions.md); o que falta fazer, em [backlog.md](backlog.md).

## Princípios

- **O texto não sai do aparelho.** A síntese roda no iPhone (sherpa-onnx com vozes Piper). A VPS só entrega os arquivos de voz e o catálogo.
- **Nenhuma voz imita uma pessoa real sem autorização.** Cada voz é uma gravação própria com autorização por escrito ou um personagem original criado por descrição, nunca uma imitação. Sem as vozes do sistema, por decisão do usuário.
- **Ouvir é consumo.** Funciona também na Apple TV e no AirPlay, mas não muda nada no TabNews.
- **O código não se lê.** Blocos de código, tabelas e fórmulas são pulados com um aviso curto falado ("Code block skipped").
- **Tudo é Pro e desligável.** Fica atrás da flag remota `voices` e da flag `pro` até a loja da fase 11. Desligar `voices` esconde o botão Ouvir e a tela de vozes, sem apagar o que já foi baixado.

## Como as vozes são feitas (fora do app)

O passo a passo completo, com comandos, está em [scripts/voices/README.md](../scripts/voices/README.md). O app só consome o resultado.

- **Onde roda:**
  - O Mac de desenvolvimento não tem espaço nem memória, então não roda nada disso.
  - No notebook Windows (WSL2): gravar a referência, testar a clonagem com 5 frases na CPU e ouvir.
  - Numa GPU alugada por hora (Ubuntu, NVIDIA de 24 GB): gerar o conjunto de treino, treinar, exportar e conferir. Custa de US$ 3 a 8 por voz.
1. **Referência:** de 10 a 15 segundos de fala limpa, de quem autorizou por escrito. Um personagem é interpretado por essa pessoa, nunca imita alguém real.
2. **Conjunto de treino:**
   - `make-dataset.py` faz o Chatterbox Multilingual (MIT) clonar a referência lendo 2.000 frases (`sentences-pt.txt` ou `sentences-en.txt`): 60 de tecnologia no estilo do TabNews e o resto do Common Voice (CC0).
   - Saem de 1,5 a 3 horas de WAV a 22.050 Hz, mono, no formato LJSpeech.
   - Gravações próprias lidas frase a frase entram pelo mesmo script (`--engine recordings`).
3. **Treino:**
   - Ajuste fino do Piper (piper1-gpl) a partir da `en_US-ljspeech-medium`, que é domínio público, nos dois idiomas, com o espeak em `pt-br` ou `en-us`.
   - Mais ou menos 1.000 épocas, ouvindo os checkpoints no caminho.
4. **Conferir e publicar:**
   - `prepare-voice.py` grava o modelo com os metadados do sherpa-onnx e o `tokens.txt`, e fala as 30 frases de teste (`test-pt.txt` e `test-en.txt`) e a prévia com o sherpa-onnx 1.13.8, o mesmo motor do app.
   - `make-catalog.py` mede os arquivos e monta o `catalog.json`, conferido pelo `catalog.schema.json`.
5. **Licenças:**
   - **Chatterbox:** MIT; o áudio gerado leva uma marca d'água inaudível.
   - **OmniVoice e VoiceStudio:** os pesos são CC-BY-NC, então servem só para testar ideias, nunca para vozes do Pro.
   - **Base do Piper:** só a LJSpeech, porque as bases pt-BR vêm da `lessac`, que tem licença de dados incerta.
   - **espeak-ng:** é GPL e vai embutido no app pelo sherpa-onnx 1.13.8, por isso o Tably será publicado como GPL.
   - **Referências:** sempre com autorização por escrito, guardada.

## Catálogo e downloads

- **Catálogo:** `https://tably.byescaleira.com/voices/catalog.json`, lido ao abrir a tela de vozes e no máximo a cada 6 horas (puxar a lista força a leitura). Sem rede, vale o último catálogo guardado.
- **Em desenvolvimento:**
  - `-tably.developer.sampleVoices YES` usa quatro vozes de exemplo em memória, sem rede (testes de interface).
  - `-tably.developer.voiceCatalog <url>` lê outro catálogo; no simulador, pode ser `file://` apontando para `scripts/voices/example/catalog.json`.
  - `tably://developer/voices` abre a tela.

```json
{
  "version": 1,
  "phonemizer": { "url": ".../espeak-ng-data.zip", "size": 9037020, "sha256": "...", "format": "zip", "revision": 1 },
  "voices": [
    {
      "id": "luna-pt",
      "revision": 1,
      "name": "Luna",
      "language": "pt-BR",
      "style": "Calm",
      "kind": "character",
      "sampleRate": 22050,
      "model": { "url": ".../luna-pt-1.onnx", "size": 63531507, "sha256": "..." },
      "tokens": { "url": ".../luna-pt-1.tokens.txt", "size": 940, "sha256": "..." },
      "preview": { "url": ".../luna-pt-1.preview.m4a", "size": 36932, "sha256": "..." },
      "minimumApp": "1.0"
    }
  ]
}
```

- **Formato:** `scripts/voices/catalog.schema.json`; `scripts/voices/example/catalog.json` tem uma voz de teste em inglês (LJSpeech, domínio público) com arquivos reais no Hugging Face, para o desenvolvimento.
- **Lançamento:** 5 vozes ou mais, entre português (pt-BR) e inglês (en), com pelo menos 2 por idioma.
  - `kind` diz se é `recording` (a voz de quem gravou) ou `character` (um personagem interpretado por quem gravou).
  - A tela mostra isso em linguagem simples ("Recorded voice", "Original character").
- **Downloads:**
  - Vão para `Application Support/Voices/<id>/` (modelo e `tokens.txt`).
  - O phonemizer (`espeak-ng-data`, zip de 9 MB) é compartilhado por todas as vozes e é descompactado em `Application Support/Voices/phonemizer/`.
  - Usam `URLSession` com progresso e conferência do `sha256`. Uma tentativa interrompida continua de onde parou (cabeçalho `Range`). Se o arquivo não confere, ele é apagado e a linha mostra o erro, com Tentar de novo.
  - O download continua se a pessoa sai da tela, porque o estado fica no `VoiceLibrary` da janela. Continuar com o app fechado (sessão em segundo plano) fica para a 7c.4.
  - O zip do phonemizer é aberto por um leitor próprio (`ZipArchive`, com o framework Compression), sem dependência nova.
  - Antes de baixar, confere o espaço livre e mostra "There isn't enough space" se faltar.
  - A pasta `Voices` é marcada como excluída do backup do iCloud, porque é grande e baixável de novo.
  - Na Apple TV, a pasta fica em Caches, porque o tvOS não guarda arquivos em Application Support. O sistema pode apagá-la, e a voz volta a aparecer para baixar.
- **Apagar:** cada voz tem Apagar, que mostra o tamanho que libera. Apagar a última voz apaga também o phonemizer.
- **Atualizar:** uma voz com `revision` maior no catálogo mostra "Update", e a antiga continua tocando até a nova terminar de baixar.

## Leitura

- **O que se lê, em ordem:**
  1. título;
  2. "by <autor>";
  3. corpo, bloco a bloco: títulos, parágrafos, listas com "item 1…" e citações com "Quote:";
  4. ao fim, "N comments", e, se a pessoa escolher, os comentários na ordem da árvore, com "<autor> replied" antes de cada um.
- **Pulado:** código, tabelas, fórmulas, imagens e HTML, com uma frase curta ("Code block skipped", "Table skipped"). Links são lidos pelo texto, nunca pela URL.
- **Idioma:**
  - Cada trecho usa a voz escolhida para o idioma dele, detectado com o `LanguageDetector` que já existe.
  - Se o post está mostrando a tradução, lê-se a versão traduzida.
  - Sem voz baixada para o idioma, o botão Ouvir explica e leva à tela de vozes.
- **Divisão:** o texto vira frases (`NLTokenizer(.sentence)`). A frase seguinte é sintetizada enquanto a atual toca, para não haver silêncio entre elas.

## Player

- **Motor:** `AVAudioEngine` com `AVAudioPlayerNode` e buffers PCM gerados pelo sherpa-onnx.
  - A velocidade vai de 0,75× a 2× (`AVAudioUnitTimePitch`, sem mudar o tom).
  - Avançar e voltar pulam de frase em frase, ou de comentário em comentário quando segurados.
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
  - **Vozes:** na aba Você, na seção Tably Pro Preview, com as flags `pro` e `voices`, e pelo atalho do player (7c.3).
    - Cada idioma tem a sua seção, e cada voz mostra o tipo, o tamanho e o estado.
    - Os botões da linha: ouvir a prévia, baixar, atualizar, parar e tentar de novo.
    - Tocar numa voz baixada a escolhe para o idioma (chip "In Use"). A primeira voz baixada de um idioma já fica escolhida.
    - Apagar fica no deslize e no menu, com um guia que mostra o espaço liberado.
- **Acessibilidade:**
  - Com o VoiceOver ligado, Ouvir avisa que vai tocar por cima e pausa quando o VoiceOver fala.
  - Os controles têm rótulos e valores.
  - Reduzir movimento tira a animação de onda do mini player.

## Construção

1. **Ferramentas (7c.1):**
   - `scripts/voices/`: `make-sentences.py`, `make-dataset.py`, `prepare-voice.py`, `make-catalog.py`, as listas de frases, o `catalog.schema.json` e o `README.md`.
   - `example/`: um catálogo com a voz de teste em inglês (LJSpeech) e a prévia dela.
2. **Domínio:**
   - `Voice`, `VoiceCatalog`, `VoiceInstall` (estado do download).
   - `SpeechScript`, que transforma um `MarkdownDocument` com comentários em trechos com idioma.
   - Testes de roteiro: código pulado, links, listas e idioma por trecho.
3. **Dados:**
   - `VoiceCatalogClient` (o JSON da VPS) e `VoiceStore` (arquivos, `sha256`, exclusão do backup).
   - `SpeechEngine` (protocolo), com `SherpaSpeechEngine`. O sherpa-onnx entra pelo Swift Package Manager como XCFramework fixado na 1.13.8, só no `TablyData`.
   - A 1.13.8 é a última com o espeak-ng embutido; a 2.0 o removeu por ser GPL.
4. **Feature `FeatureListen` (novo):**
   - `VoicesModel`/`VoicesScreen` (catálogo, baixar, prévia, apagar).
   - `PlayerModel` (fila de frases, síntese adiantada, Now Playing, comandos remotos), mini player e `PlayerScreen`.
   - O post pede para ouvir pela navegação. O `FeatureContent` não importa o `FeatureListen`: um `ListenRequest` no `FeatureCore` leva o roteiro.
5. **Integrações:** modo de fundo `audio` no `Info.plist`, flag `voices` em `FeatureFlag` (desligada por padrão) e `pro`.
6. **Textos:** chaves em inglês com as 9 traduções, inclusive as frases faladas ("by", "Code block skipped", "replied") nos dois idiomas de voz.

## Etapas

| Etapa | Entrega |
| --- | --- |
| 7c.1 | Ferramentas para produzir vozes (`scripts/voices/`), formato do catálogo e uma voz de teste |
| 7c.2 | Catálogo, download e a tela de vozes (baixar, prévia, apagar, atualizar), atrás das flags |
| 7c.3 | Ouvir o post: roteiro, síntese no aparelho, player cheio e mini player |
| 7c.4 | Segundo plano, tela bloqueada, AirPlay e Apple TV, comentários e versão traduzida |

## O que fica com você

- **Produzir as vozes:** gravar a referência (a sua e as de quem autorizar, incluindo os personagens), testar no notebook, gerar e treinar na GPU alugada e conferir as frases de teste.
- **VPS:** pasta pública `tably/voices/` no CDN com HTTPS e cache longo para os `.onnx`, e o `catalog.json` com cache curto.
- **Licenças:** guardar as autorizações das gravações e publicar o código do Tably como GPL antes de lançar o Ouvir.
- **Aparelho:** ouvir no iPhone com fone, na tela bloqueada e no AirPlay; o simulador não confirma o áudio em segundo plano.
