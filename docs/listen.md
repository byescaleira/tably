# Ouvir (fase 7c)

A fase 7c do [roadmap.md](roadmap.md) faz o Tably ler o post e os comentários em voz, como um podcast. As vozes são neurais e rodam no aparelho, sem internet depois de baixadas. São próprias: gravações autorizadas e personagens cômicos originais, criados no VoiceStudio/OmniVoice e treinados como vozes Piper leves. O app as baixa da VPS do usuário. Tudo é Pro e fica atrás da flag remota `voices`. As decisões estão em [decisions.md](decisions.md); o que falta fazer, em [backlog.md](backlog.md).

## Princípios

- **O texto não sai do aparelho.** A síntese roda no iPhone (sherpa-onnx com vozes Piper). A VPS só entrega os arquivos de voz e o catálogo.
- **Nenhuma voz imita uma pessoa real sem autorização.** Cada voz é uma gravação própria com autorização por escrito ou um personagem original criado por descrição, nunca uma imitação. Sem as vozes do sistema, por decisão do usuário.
- **Ouvir é consumo.** Funciona também na Apple TV e no AirPlay, mas não muda nada no TabNews.
- **O código não se lê.** Blocos de código, tabelas e fórmulas são pulados com um aviso curto falado ("Code block skipped").
- **Tudo é Pro e desligável.** Fica atrás da flag remota `voices` e da flag `pro` até a loja da fase 11. Desligar `voices` esconde o botão Ouvir e a tela de vozes, sem apagar o que já foi baixado.

## Como as vozes são feitas (fora do app)

Este é o processo que o usuário roda uma vez por voz, num PC Windows com placa NVIDIA (o Mac daqui não tem memória para isso). O app só consome o resultado.

- **Máquina:** Windows com placa NVIDIA de 8 GB de memória de vídeo ou mais (12 GB deixa o treino mais rápido), 16 a 32 GB de RAM e 50 GB livres.
- **Onde roda cada parte:** o VoiceStudio roda direto no Windows, com CUDA. O script de conjunto de treino e o treino do Piper rodam no WSL2 (Ubuntu), que enxerga a GPU NVIDIA. O envio para a VPS sai do WSL2 com `rsync` ou `scp`.
- **Sem placa NVIDIA:** o VoiceStudio roda na CPU, mais devagar. O treino do Piper vai para uma GPU alugada por hora na nuvem, com os mesmos scripts.
- **Os scripts** (`scripts/voices/`) são Python puro, sem nada exclusivo do Mac, e o README tem o passo a passo para Windows e WSL2.

1. **Criar a voz no VoiceStudio** ([debpalash/VoiceStudio](https://github.com/debpalash/VoiceStudio), que usa o [OmniVoice](https://huggingface.co/k2-fsa/OmniVoice) do k2-fsa):
   - **Gravação própria:** 10 a 30 segundos de fala limpa e a transcrição exata.
   - **Personagem original:** o *voice design* cria a voz por descrição em texto (idade, timbre, ritmo, humor), sem referência de pessoa real.
2. **Gerar o conjunto de treino.** O OmniVoice lê de 1.500 a 3.000 frases por voz (1 a 3 horas de áudio), por idioma. As frases são `scripts/voices/sentences-pt.txt` e `sentences-en.txt` (etapa 7c.1): frases de tecnologia no estilo do TabNews, com números, siglas e nomes de linguagens.
   - O script `scripts/voices/make-dataset.py` chama o pacote `omnivoice` em lote e grava WAV a 22.050 Hz e mono, no formato LJSpeech (`metadata.csv`) que o Piper treina.
3. **Treinar a voz Piper.** O ajuste fino parte de uma voz base `medium` do mesmo idioma (pt-BR ou en-US), com GPU por algumas horas.
   - Exporta `voice.onnx` (20 a 60 MB) e `voice.onnx.json`.
   - O passo a passo fica em `scripts/voices/README.md`.
4. **Conferir e publicar.**
   - Ouvir as 30 frases de teste do script: números, siglas, código entre crases, nomes em inglês dentro de frase em português.
   - Gerar a prévia (`preview.m4a`, 10 s).
   - Subir para a VPS e acrescentar a voz ao `catalog.json`.
5. **Licenças, antes de ir ao Pro:**
   - **VoiceStudio:** é AGPL. Usar como ferramenta é livre; não pode entrar no app.
   - **OmniVoice:** conferir se os pesos e o áudio gerado podem treinar outro modelo para uso comercial.
   - **Voz base do Piper:** cada uma tem a licença do conjunto de dados de origem; escolher só as de uso comercial.
   - **Gravações próprias:** autorização por escrito de quem gravou.

## Catálogo e downloads

- **Catálogo:** `https://<cdn da VPS>/tably/voices/catalog.json`, lido ao abrir a tela de vozes e no máximo a cada 6 horas.

```json
{
  "version": 1,
  "phonemizer": { "url": ".../espeak-ng-data-1.zip", "size": 18500000, "sha256": "..." },
  "voices": [
    {
      "id": "luna-pt",
      "name": "Luna",
      "language": "pt-BR",
      "style": "Calm",
      "kind": "character",
      "model": { "url": ".../luna-pt-1.onnx", "size": 63200000, "sha256": "..." },
      "config": { "url": ".../luna-pt-1.onnx.json", "sha256": "..." },
      "preview": ".../luna-pt-1.m4a",
      "minimumApp": "1.0"
    }
  ]
}
```

- **Lançamento:** 5 vozes ou mais, entre português (pt-BR) e inglês (en), com pelo menos 2 por idioma.
  - `kind` diz se é `recording` (gravação própria) ou `character` (personagem original).
  - A tela mostra isso em linguagem simples ("Recorded voice", "Original character").
- **Downloads:**
  - Vão para `Application Support/Voices/<id>/` e o phonemizer (`espeak-ng-data`), compartilhado por todas as vozes, para `Application Support/Voices/phonemizer/`.
  - Usam `URLSession` em segundo plano, com progresso, retomada e conferência do `sha256`. Se o arquivo não confere, ele é apagado e a tela mostra o erro com Tentar de novo.
  - Os arquivos são marcados como excluídos do backup do iCloud, porque são grandes e baixáveis de novo.
- **Apagar:** cada voz tem Apagar, que mostra o tamanho que libera. Apagar a última voz apaga também o phonemizer.
- **Atualizar:** uma voz com versão nova no catálogo mostra "Update", e a antiga continua tocando até a nova terminar de baixar.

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
  - **Vozes:** em Você › Ajustes › Voices, e pelo atalho do player.
- **Acessibilidade:**
  - Com o VoiceOver ligado, Ouvir avisa que vai tocar por cima e pausa quando o VoiceOver fala.
  - Os controles têm rótulos e valores.
  - Reduzir movimento tira a animação de onda do mini player.

## Construção

1. **Ferramentas (7c.1):**
   - `scripts/voices/` com `make-dataset.py`, as listas de frases, `README.md` (treino Piper e publicação) e `catalog.schema.json`.
   - Um catálogo de exemplo com uma voz de teste pequena, para os testes do app.
2. **Domínio:**
   - `Voice`, `VoiceCatalog`, `VoiceInstall` (estado do download).
   - `SpeechScript`, que transforma um `MarkdownDocument` com comentários em trechos com idioma.
   - Testes de roteiro: código pulado, links, listas e idioma por trecho.
3. **Dados:**
   - `VoiceCatalogClient` (o JSON da VPS) e `VoiceStore` (arquivos, `sha256`, exclusão do backup).
   - `SpeechEngine` (protocolo), com `SherpaSpeechEngine`. O sherpa-onnx entra pelo Swift Package Manager como XCFramework fixado numa versão, só no `TablyData`.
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

- **Produzir as vozes:** gravar a sua (e as de quem autorizar), criar os personagens no VoiceStudio, gerar os conjuntos com o script, treinar no Piper com GPU e conferir as frases de teste.
- **VPS:** pasta pública `tably/voices/` no CDN com HTTPS e cache longo para os `.onnx`, e o `catalog.json` com cache curto.
- **Licenças:** confirmar as do OmniVoice e das vozes base do Piper e guardar as autorizações das gravações.
- **Aparelho:** ouvir no iPhone com fone, na tela bloqueada e no AirPlay; o simulador não confirma o áudio em segundo plano.
