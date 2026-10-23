#!/usr/bin/env python3
import argparse
import pathlib
import random
import re
import sys
import urllib.request

SOURCE = "https://raw.githubusercontent.com/common-voice/common-voice/main/server/data/{language}/sentence-collector.txt"
HERE = pathlib.Path(__file__).resolve().parent
ALLOWED = {
    "pt": re.compile(r"^[A-Za-zÀ-ÖØ-öø-ÿ0-9 ,.;:!?'\"()\-–—]+$"),
    "en": re.compile(r"^[A-Za-z0-9 ,.;:!?'\"()\-–—]+$"),
}


def read_lines(path):
    if not path.exists():
        return []
    return [line.strip() for line in path.read_text(encoding="utf-8").splitlines() if line.strip() and not line.startswith("#")]


def download(language, cache):
    cache.mkdir(parents=True, exist_ok=True)
    target = cache / f"common-voice-{language}.txt"
    if not target.exists():
        print(f"Downloading Common Voice sentences ({language}, CC0)…")
        urllib.request.urlretrieve(SOURCE.format(language=language), target)
    return read_lines(target)


def usable(sentence, language, minimum_words, maximum_words):
    words = sentence.split()
    if not minimum_words <= len(words) <= maximum_words:
        return False
    if sentence[-1] not in ".!?":
        return False
    if sentence.isupper() or not sentence[0].isupper():
        return False
    return bool(ALLOWED[language].match(sentence))


def main():
    parser = argparse.ArgumentParser(description="Builds the sentence list that the generator reads to make a Piper training set.")
    parser.add_argument("--language", choices=["pt", "en"], required=True)
    parser.add_argument("--count", type=int, default=2000)
    parser.add_argument("--seed", type=int, default=7)
    parser.add_argument("--minimum-words", type=int, default=4)
    parser.add_argument("--maximum-words", type=int, default=22)
    parser.add_argument("--cache", type=pathlib.Path, default=pathlib.Path.home() / ".cache" / "tably-voices")
    parser.add_argument("--out", type=pathlib.Path)
    args = parser.parse_args()

    tech = read_lines(HERE / f"tech-{args.language}.txt")
    held_out = {line.casefold() for line in read_lines(HERE / f"test-{args.language}.txt")}
    seen = set(held_out)
    chosen = []
    for sentence in tech:
        key = sentence.casefold()
        if key not in seen:
            seen.add(key)
            chosen.append(sentence)

    pool = []
    for sentence in download(args.language, args.cache):
        key = sentence.casefold()
        if key not in seen and usable(sentence, args.language, args.minimum_words, args.maximum_words):
            seen.add(key)
            pool.append(sentence)

    missing = max(args.count - len(chosen), 0)
    if missing > len(pool):
        sys.exit(f"Only {len(pool)} usable sentences for {missing} slots; lower --count or widen the word limits.")
    random.Random(args.seed).shuffle(pool)
    chosen += pool[:missing]

    out = args.out or HERE / f"sentences-{args.language}.txt"
    out.write_text("\n".join(chosen) + "\n", encoding="utf-8")
    print(f"{len(chosen)} sentences ({len(tech)} technical) → {out}")


if __name__ == "__main__":
    main()
