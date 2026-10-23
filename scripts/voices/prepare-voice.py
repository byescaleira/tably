#!/usr/bin/env python3
import argparse
import json
import pathlib
import shutil
import subprocess
import sys

NAMES = {"pt": "Portuguese", "en": "English"}
PREVIEW = {
    "pt": "Olá! Eu vou ler os posts e os comentários do TabNews para você.",
    "en": "Hi! I will read TabNews posts and comments out loud for you.",
}


def sherpa_metadata(config):
    voice = config["espeak"]["voice"]
    family = voice.split("-")[0]
    language = config.get("language", {}).get("name_english") or NAMES.get(family, family)
    return {
        "model_type": "vits",
        "comment": "piper",
        "language": language,
        "voice": voice,
        "has_espeak": 1,
        "n_speakers": config.get("num_speakers", 1),
        "sample_rate": config["audio"]["sample_rate"],
    }


def write_model(source, target, metadata):
    import onnx

    model = onnx.load(str(source))
    existing = {entry.key for entry in model.metadata_props}
    for key, value in metadata.items():
        if key not in existing:
            entry = model.metadata_props.add()
            entry.key = key
            entry.value = str(value)
    onnx.save(model, str(target))


def write_tokens(config, target):
    lines = [f"{symbol} {ids[0]}" for symbol, ids in config["phoneme_id_map"].items()]
    target.write_text("\n".join(lines) + "\n", encoding="utf-8")


def synthesizer(model, tokens, phonemizer):
    import sherpa_onnx

    vits = sherpa_onnx.OfflineTtsVitsModelConfig(model=str(model), tokens=str(tokens), data_dir=str(phonemizer))
    config = sherpa_onnx.OfflineTtsConfig(model=sherpa_onnx.OfflineTtsModelConfig(vits=vits, num_threads=2), max_num_sentences=1)
    return sherpa_onnx.OfflineTts(config)


def speak(engine, text, path):
    import soundfile as sf

    audio = engine.generate(text, sid=0, speed=1.0)
    sf.write(path, audio.samples, audio.sample_rate, subtype="PCM_16")


def main():
    parser = argparse.ArgumentParser(description="Turns a Piper export into the files the app downloads (model with sherpa-onnx metadata and tokens.txt), then speaks the test sentences and the preview with sherpa-onnx, the same engine the app uses.")
    parser.add_argument("--onnx", type=pathlib.Path, required=True)
    parser.add_argument("--config", type=pathlib.Path)
    parser.add_argument("--id", required=True)
    parser.add_argument("--revision", type=int, default=1)
    parser.add_argument("--out", type=pathlib.Path, required=True)
    parser.add_argument("--phonemizer", type=pathlib.Path, help="Unpacked espeak-ng-data folder; enables the test and preview audio.")
    parser.add_argument("--test", type=pathlib.Path, help="Test sentences to speak, one per line.")
    args = parser.parse_args()

    config_path = args.config or args.onnx.with_name(args.onnx.name + ".json")
    config = json.loads(config_path.read_text(encoding="utf-8"))
    rate = config["audio"]["sample_rate"]
    if rate != 22050:
        sys.exit(f"Expected 22050 Hz, found {rate} Hz in {config_path}.")

    stem = f"{args.id}-{args.revision}"
    args.out.mkdir(parents=True, exist_ok=True)
    model = args.out / f"{stem}.onnx"
    tokens = args.out / f"{stem}.tokens.txt"
    metadata = sherpa_metadata(config)
    write_model(args.onnx, model, metadata)
    write_tokens(config, tokens)
    print(f"{model.name} ({model.stat().st_size / 1_000_000:.1f} MB) and {tokens.name}, voice {metadata['voice']}")

    if not args.phonemizer:
        return
    engine = synthesizer(model, tokens, args.phonemizer)
    family = metadata["voice"].split("-")[0]
    preview = args.out / f"{stem}.preview.wav"
    speak(engine, PREVIEW.get(family, PREVIEW["en"]), preview)
    if shutil.which("ffmpeg"):
        subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", str(preview), "-c:a", "aac", "-b:a", "64k", str(args.out / f"{stem}.preview.m4a")], check=True)
        preview.unlink()
    else:
        print("ffmpeg not found; the preview stayed as WAV.")

    if args.test:
        folder = args.out / f"{stem}-test"
        folder.mkdir(exist_ok=True)
        sentences = [line.strip() for line in args.test.read_text(encoding="utf-8").splitlines() if line.strip()]
        for index, text in enumerate(sentences, start=1):
            speak(engine, text, folder / f"{index:02d}.wav")
        print(f"{len(sentences)} test sentences → {folder}")


if __name__ == "__main__":
    main()
