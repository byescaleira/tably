# Vozes do Tably

O Tably lê posts em voz alta com o Pocket TTS, rodando no aparelho pelo FluidAudio (fase 7c, [docs/listen.md](../../docs/listen.md)). Uma voz é um arquivo de 512 KB: o embedding que o Pocket TTS calcula a partir de 10 a 20 s de áudio. Não há treino.

## A voz padrão

Os arquivos ficam em `TablyKit/Sources/TablyData/Resources/Voices/`, um por idioma (`tabby-pt-BR.bin` e `tabby-en.bin`). A voz padrão é a Tabby, um personagem original com a voz do Rafael. O português usa o modelo de 24 camadas; o inglês, o modelo normal. Por isso cada idioma tem o próprio arquivo.

Para trocar a voz padrão:

1. Grave de 10 a 20 s lendo um texto com a energia de quem apresenta uma notícia, num lugar silencioso. Só a voz de quem autorizou, com a autorização guardada.
2. Compile a ferramenta de linha de comando do FluidAudio, na mesma versão do app (0.17.7):

   ```bash
   git clone --depth 1 --branch v0.17.7 https://github.com/FluidInference/FluidAudio.git
   ```

   ```bash
   swift build -c release --product fluidaudiocli --package-path FluidAudio
   ```

3. Gere os dois arquivos. Num Mac com o macOS 26, use `--cpu-only`, porque o caminho pela GPU falha.

   ```bash
   FluidAudio/.build/release/fluidaudiocli tts "Olá, esta é a voz padrão do Tably." --backend pocket --language portuguese_24l --clone-voice referencia.wav --save-voice tabby-pt-BR.bin --cpu-only -o teste-pt.wav
   ```

   ```bash
   FluidAudio/.build/release/fluidaudiocli tts "Hi, this is Tably's standard voice." --backend pocket --language english --clone-voice referencia.wav --save-voice tabby-en.bin --cpu-only -o teste-en.wav
   ```

4. Ouça `teste-pt.wav` e `teste-en.wav` e as frases de `test-pt.txt` e `test-en.txt`, que têm números, versões, siglas e nomes em inglês.
5. Troque os arquivos em `Resources/Voices/` e apague os modelos que a ferramenta baixou (`~/.cache/fluidaudio`), que passam de 3 GB.
