# Vozes do Tably

Estes scripts produzem as vozes que o Tably baixa para ler posts em voz alta (fase 7c, [docs/listen.md](../../docs/listen.md)). Cada voz é um modelo Piper leve (cerca de 60 MB) que o app roda no aparelho com o sherpa-onnx 1.13.8. A voz nasce de uma referência curta de áudio: o Chatterbox clona essa referência lendo 2.000 frases, e o Piper aprende a voz com esse conjunto de frases.

Nada disso roda no Mac de desenvolvimento: ele não tem espaço nem memória para os modelos.

| Onde | O quê |
| --- | --- |
| Notebook Windows (WSL2) | Gravar a referência, testar a clonagem com 5 frases e ouvir o resultado |
| GPU alugada (Ubuntu, NVIDIA de 24 GB) | Gerar o conjunto de treino, treinar, exportar e conferir |
| VPS | Guardar os arquivos e o `catalog.json` |

## Arquivos

| Arquivo | Para quê |
| --- | --- |
| `sentences-pt.txt`, `sentences-en.txt` | As 2.000 frases de treino de cada idioma: 60 de tecnologia (`tech-*.txt`) e o resto do Common Voice (CC0) |
| `test-pt.txt`, `test-en.txt` | 30 frases de conferência, fora do treino: números, siglas, versões, nomes em inglês e as frases que o app fala ("Code block skipped") |
| `make-sentences.py` | Refaz as listas de frases (`--count`, `--seed`) |
| `make-dataset.py` | Fala cada frase com a voz clonada e grava o conjunto no formato LJSpeech (WAV a 22.050 Hz, mono, `metadata.csv`) |
| `prepare-voice.py` | Transforma a exportação do Piper nos arquivos que o app baixa e fala as frases de teste e a prévia com o sherpa-onnx, o mesmo motor do app |
| `make-catalog.py` | Monta o `catalog.json` com tamanho e `sha256` de cada arquivo e confere o formato com o `catalog.schema.json` |
| `example/` | Um catálogo com uma voz de teste em inglês (LJSpeech, domínio público), usado no desenvolvimento do app |

## Licenças (antes de publicar qualquer voz)

- **Chatterbox** (Resemble AI): MIT, com uso comercial permitido. É o gerador das vozes do Pro. O áudio que ele gera leva uma marca d'água inaudível (PerTh).
- **OmniVoice e VoiceStudio:** os pesos do OmniVoice são CC-BY-NC, sem uso comercial. Servem só para testar ideias, nunca para gerar o conjunto de treino de uma voz do Pro.
- **Voz base do Piper:** use só `en_US-ljspeech-medium`, treinada do zero com o LJSpeech, que é domínio público. As bases em pt-BR (faber, cadu, jeff) foram ajustadas a partir da `lessac`, cuja licença de dados não é clara.
- **Piper (piper1-gpl) e espeak-ng:** são GPL. O treino só usa as ferramentas. O app embute o espeak-ng pelo sherpa-onnx 1.13.8, por isso o Tably será publicado como código aberto GPL (ver `docs/decisions.md`).
- **Referências:** só a sua voz ou a de quem autorizou por escrito, guardando a autorização. Personagens são interpretados por essas pessoas; nunca imitam alguém real.

## 1. Gravar a referência (notebook)

1. Grave de 10 a 15 segundos falando natural, num lugar silencioso, com o microfone a um palmo. Pode ser o Gravador de Voz do Windows ou o Audacity.
2. Exporte em WAV mono (no Audacity: Arquivo › Exportar › WAV, 1 canal). Corte silêncios longos no começo e no fim.
3. Para um personagem, interprete a voz (ritmo, humor e timbre) durante toda a gravação, porque o Chatterbox copia o jeito de falar.
4. Nomeie como `<id>.wav`, por exemplo `luna-pt.wav`. O id leva letras minúsculas e hífens, termina no idioma e nunca muda depois de publicado.

## 2. Testar a clonagem no notebook (opcional, CPU)

O notebook não tem NVIDIA, então o teste roda na CPU: cada frase leva de 10 a 40 segundos. Bastam 5 frases para decidir se vale alugar a GPU.

No PowerShell como administrador, uma vez só:

```powershell
wsl --install -d Ubuntu
```

No Ubuntu (WSL2):

```bash
sudo apt update && sudo apt install -y python3-venv python3-pip ffmpeg git
git clone <repositório do Tably> tably && cd tably/scripts/voices
python3 -m venv ~/voices && source ~/voices/bin/activate
pip install -r requirements.txt chatterbox-tts
cp /mnt/c/Users/<você>/Desktop/luna-pt.wav .
python3 make-dataset.py --engine chatterbox --language pt --sentences test-pt.txt --reference luna-pt.wav --out ~/teste-luna --limit 5 --device cpu
explorer.exe "$(wslpath -w ~/teste-luna/wavs)"
```

Se a voz não ficou parecida, regrave a referência ou ajuste `--exaggeration` (0,3 mais neutro, 0,7 mais expressivo) e `--cfg-weight` (mais baixo deixa a fala mais lenta e clara).

## 3. Alugar a GPU

- Qualquer serviço com Ubuntu e CUDA, como RunPod, Vast.ai ou Lambda: uma RTX 4090, A10 ou L4 de 24 GB, com 60 GB de disco.
- Custa de US$ 0,30 a 0,80 por hora. Estimativa por voz: 1 hora para gerar as frases e de 6 a 10 horas de treino, de US$ 3 a 8.
- Desligue a máquina ao terminar; disco parado também é cobrado.

Preparação, uma vez por máquina:

```bash
sudo apt update && sudo apt install -y build-essential cmake ninja-build espeak-ng ffmpeg git python3-venv
git clone <repositório do Tably> tably
git clone https://github.com/OHF-Voice/piper1-gpl.git piper
python3 -m venv ~/voices && source ~/voices/bin/activate
pip install -r tably/scripts/voices/requirements.txt chatterbox-tts
cd piper && pip install -e '.[train]' && ./build_monotonic_align.sh && cd ..
mkdir -p base && wget -O base/ljspeech-medium.ckpt https://huggingface.co/datasets/rhasspy/piper-checkpoints/resolve/main/en/en_US/ljspeech/medium/lj-med_1000.ckpt
wget https://github.com/k2-fsa/sherpa-onnx/releases/download/tts-models/espeak-ng-data.zip && unzip -q espeak-ng-data.zip
```

Do notebook, envie a referência: `scp luna-pt.wav <usuário>@<máquina>:~/`.

## 4. Gerar o conjunto de treino

```bash
cd ~/tably/scripts/voices
python3 make-dataset.py --engine chatterbox --language pt --sentences sentences-pt.txt --reference ~/luna-pt.wav --out ~/data/luna-pt
```

- Saem `wavs/0001.wav…`, `metadata.csv` e `rejected.txt`, com as frases que saíram curtas ou longas demais.
- Se parar no meio, rode o mesmo comando de novo: ele pula o que já existe.
- Confira o total no fim. De 1,5 a 3 horas é o ideal; menos de 1 hora deixa a voz instável.
- Ouça umas 10 frases aleatórias. Se houver muitas com erro, apague esses WAVs e rode de novo.

Para quem leu as frases em vez de clonar, grave cada linha de `sentences-pt.txt` como `0001.wav`, `0002.wav`… numa pasta e use `--engine recordings --recordings <pasta>`.

## 5. Treinar a voz Piper

```bash
cd ~
python3 -m piper.train fit \
  --data.voice_name luna-pt \
  --data.csv_path data/luna-pt/metadata.csv \
  --data.audio_dir data/luna-pt/wavs \
  --model.sample_rate 22050 \
  --data.espeak_voice pt-br \
  --data.cache_dir cache/luna-pt \
  --data.config_path data/luna-pt/config.json \
  --data.batch_size 32 \
  --trainer.max_epochs 2000 \
  --ckpt_path base/ljspeech-medium.ckpt
```

- Use `--data.espeak_voice en-us` para vozes em inglês.
- A base parou na época 1.000, então `--trainer.max_epochs 2000` dá mais 1.000 épocas de ajuste, o ponto de partida.
- Os checkpoints ficam em `lightning_logs/version_*/checkpoints/`. Exporte um no meio do caminho (passo 6) e ouça. Se já estiver bom, pare antes.
- Se o checkpoint base não carregar no piper1-gpl, por diferença de versão do Lightning, o treino roda igual com o `piper_train` do [rhasspy/piper](https://github.com/rhasspy/piper/blob/master/TRAINING.md) 1.2.

## 6. Exportar e conferir

```bash
python3 -m piper.train.export_onnx --checkpoint lightning_logs/version_0/checkpoints/<último>.ckpt --output-file export/luna-pt.onnx
cp data/luna-pt/config.json export/luna-pt.onnx.json
python3 tably/scripts/voices/prepare-voice.py --onnx export/luna-pt.onnx --id luna-pt --revision 1 --out publish --phonemizer espeak-ng-data --test tably/scripts/voices/test-pt.txt
```

- Saem `publish/luna-pt-1.onnx`, que é o modelo com os metadados do sherpa-onnx, `luna-pt-1.tokens.txt`, `luna-pt-1.preview.m4a` e a pasta `luna-pt-1-test/` com as 30 frases.
- Traga a pasta de teste para o notebook (`scp -r <usuário>@<máquina>:~/publish/luna-pt-1-test .`) e ouça tudo com fone.
- A voz só vai para o catálogo se ler bem números, versões, siglas e nomes em inglês.

## 7. Publicar

1. Em `publish/`, crie o `voices.json` no formato de `example/voices.json`, com o `baseUrl` da VPS e cada arquivo pelo nome. O phonemizer pode continuar apontando para o release do sherpa-onnx.
2. Rode `python3 tably/scripts/voices/make-catalog.py publish/voices.json`. Ele mede os arquivos, confere o formato e grava `publish/catalog.json`.
3. Envie para a VPS: `rsync -av publish/ <vps>:/srv/cdn/tably/voices/`. Os `.onnx` e `.m4a` ficam com cache longo e o `catalog.json` com cache curto.
4. Para atualizar uma voz, gere com `--revision 2`. O nome dos arquivos muda e o app oferece "Update".

O lançamento pede pelo menos 5 vozes, com 2 ou mais em pt-BR e 2 ou mais em inglês.
