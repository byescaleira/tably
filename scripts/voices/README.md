# Tably voices

Tably reads posts aloud with Pocket TTS, running on the device through FluidAudio (phase 7c, [docs/listen.md](../../docs/listen.md)). A voice is a 512 KB file: the embedding that Pocket TTS computes from 10 to 20 s of audio. There is no training.

## The default voice

The files live in `TablyKit/Sources/TablyData/Resources/Voices/`, one per language (`tabby-pt-BR.bin` and `tabby-en.bin`). The default voice is Tabby, an original character with Rafael's voice. Portuguese uses the 24-layer model; English, the normal model. That is why each language has its own file.

To change the default voice:

1. Record 10 to 20 s reading a text with the energy of someone presenting the news, in a quiet place. Only the voice of someone who authorized it, with the authorization kept.
2. Build FluidAudio's command-line tool, at the same version as the app (0.17.7):

   ```bash
   git clone --depth 1 --branch v0.17.7 https://github.com/FluidInference/FluidAudio.git
   ```

   ```bash
   swift build -c release --product fluidaudiocli --package-path FluidAudio
   ```

3. Generate the two files. On a Mac with macOS 26, use `--cpu-only`, because the GPU path fails.

   ```bash
   FluidAudio/.build/release/fluidaudiocli tts "Olá, esta é a voz padrão do Tably." --backend pocket --language portuguese_24l --clone-voice referencia.wav --save-voice tabby-pt-BR.bin --cpu-only -o teste-pt.wav
   ```

   ```bash
   FluidAudio/.build/release/fluidaudiocli tts "Hi, this is Tably's standard voice." --backend pocket --language english --clone-voice referencia.wav --save-voice tabby-en.bin --cpu-only -o teste-en.wav
   ```

4. Listen to `teste-pt.wav` and `teste-en.wav` and to the sentences in `test-pt.txt` and `test-en.txt`, which have numbers, versions, acronyms and English names.
5. Swap the files in `Resources/Voices/` and delete the models the tool downloaded (`~/.cache/fluidaudio`), which are over 3 GB.
