#!/usr/bin/env python3
import argparse
import math
import pathlib
import sys

import numpy as np
import soundfile as sf
from scipy.signal import resample_poly

RATE = 22050
PEAK = 0.89
SILENCE_DB = -40
PADDING_SECONDS = 0.12
SHORTEST_SECONDS = 0.6
LONGEST_SECONDS = 15


class Recordings:
    def __init__(self, folder):
        self.folder = folder

    def speak(self, index, text):
        path = self.folder / f"{index:04d}.wav"
        if not path.exists():
            return None
        audio, rate = sf.read(path, always_2d=False)
        return audio, rate


class OmniVoiceEngine:
    def __init__(self, reference, reference_text, device):
        import torch
        from omnivoice import OmniVoice

        dtype = torch.float16 if device.startswith("cuda") else torch.float32
        self.model = OmniVoice.from_pretrained("k2-fsa/OmniVoice", device_map=device, dtype=dtype)
        self.reference = str(reference)
        self.reference_text = reference_text

    def speak(self, index, text):
        audio = self.model.generate(text=text, ref_audio=self.reference, ref_text=self.reference_text)
        return audio[0], 24000


class ChatterboxEngine:
    def __init__(self, reference, language, device, exaggeration, cfg_weight):
        from chatterbox.mtl_tts import ChatterboxMultilingualTTS

        self.model = ChatterboxMultilingualTTS.from_pretrained(device=device)
        self.reference = str(reference)
        self.language = language
        self.exaggeration = exaggeration
        self.cfg_weight = cfg_weight

    def speak(self, index, text):
        audio = self.model.generate(
            text,
            language_id=self.language,
            audio_prompt_path=self.reference,
            exaggeration=self.exaggeration,
            cfg_weight=self.cfg_weight,
        )
        return audio.detach().cpu().numpy(), self.model.sr


def mono(audio):
    samples = np.asarray(audio, dtype=np.float32).squeeze()
    if samples.ndim == 2:
        samples = samples.mean(axis=int(np.argmin(samples.shape)))
    return samples


def conform(audio, rate):
    samples = mono(audio)
    if rate != RATE:
        divisor = math.gcd(rate, RATE)
        samples = resample_poly(samples, RATE // divisor, rate // divisor).astype(np.float32)
    peak = float(np.max(np.abs(samples))) if samples.size else 0.0
    if peak == 0:
        return samples
    threshold = peak * 10 ** (SILENCE_DB / 20)
    voiced = np.flatnonzero(np.abs(samples) > threshold)
    padding = int(PADDING_SECONDS * RATE)
    start = max(int(voiced[0]) - padding, 0)
    end = min(int(voiced[-1]) + padding, samples.size)
    return samples[start:end] * (PEAK / peak)


def detect_device(requested):
    if requested != "auto":
        return requested
    try:
        import torch

        if torch.cuda.is_available():
            return "cuda"
        return "mps" if torch.backends.mps.is_available() else "cpu"
    except ImportError:
        return "cpu"


def make_engine(args, device):
    if args.engine == "recordings":
        if not args.recordings:
            sys.exit("--recordings is required with --engine recordings.")
        return Recordings(args.recordings)
    if not args.reference:
        sys.exit("--reference is required to clone a voice.")
    if args.engine == "omnivoice":
        if not args.reference_text:
            sys.exit("--reference-text is required with --engine omnivoice.")
        return OmniVoiceEngine(args.reference, args.reference_text, device)
    return ChatterboxEngine(args.reference, args.language, device, args.exaggeration, args.cfg_weight)


def main():
    parser = argparse.ArgumentParser(description="Speaks every sentence with one voice and writes an LJSpeech set (22,050 Hz mono WAV and metadata.csv) for Piper training.")
    parser.add_argument("--engine", choices=["chatterbox", "omnivoice", "recordings"], required=True)
    parser.add_argument("--language", choices=["pt", "en"], required=True)
    parser.add_argument("--sentences", type=pathlib.Path, required=True)
    parser.add_argument("--out", type=pathlib.Path, required=True)
    parser.add_argument("--reference", type=pathlib.Path)
    parser.add_argument("--reference-text")
    parser.add_argument("--recordings", type=pathlib.Path)
    parser.add_argument("--device", default="auto")
    parser.add_argument("--seed", type=int, default=7)
    parser.add_argument("--exaggeration", type=float, default=0.5)
    parser.add_argument("--cfg-weight", type=float, default=0.5)
    parser.add_argument("--limit", type=int)
    args = parser.parse_args()

    sentences = [line.strip() for line in args.sentences.read_text(encoding="utf-8").splitlines() if line.strip()]
    if args.limit:
        sentences = sentences[: args.limit]
    folder = args.out / "wavs"
    folder.mkdir(parents=True, exist_ok=True)

    device = detect_device(args.device)
    if args.engine != "recordings":
        import torch

        torch.manual_seed(args.seed)
    engine = make_engine(args, device)
    print(f"{len(sentences)} sentences with {args.engine} on {device}")

    rows, rejected, seconds = [], [], 0.0
    for index, text in enumerate(sentences, start=1):
        name = f"{index:04d}.wav"
        path = folder / name
        if not path.exists():
            spoken = engine.speak(index, text)
            if spoken is None:
                rejected.append(f"{name}|missing|{text}")
                continue
            samples = conform(*spoken)
            duration = samples.size / RATE
            if not SHORTEST_SECONDS <= duration <= LONGEST_SECONDS:
                rejected.append(f"{name}|{duration:.1f}s|{text}")
                continue
            sf.write(path, samples, RATE, subtype="PCM_16")
        seconds += sf.info(path).duration
        rows.append(f"{name}|{text}")
        if index % 50 == 0:
            print(f"{index}/{len(sentences)} · {seconds / 60:.0f} min")

    (args.out / "metadata.csv").write_text("\n".join(rows) + "\n", encoding="utf-8")
    (args.out / "rejected.txt").write_text("\n".join(rejected) + ("\n" if rejected else ""), encoding="utf-8")
    print(f"{len(rows)} clips, {seconds / 3600:.2f} h, {len(rejected)} rejected → {args.out}")


if __name__ == "__main__":
    main()
