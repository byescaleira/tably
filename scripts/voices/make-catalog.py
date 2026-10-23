#!/usr/bin/env python3
import argparse
import hashlib
import json
import pathlib
import re
import sys

HERE = pathlib.Path(__file__).resolve().parent
VOICE_FILES = ("model", "tokens", "preview")
LANGUAGES = {"pt-BR", "en"}
KINDS = {"recording", "character"}


def describe(entry, folder, base_url):
    if isinstance(entry, dict):
        return {"url": entry["url"], "size": entry["size"], "sha256": entry["sha256"]}
    path = folder / entry
    if not path.exists():
        sys.exit(f"Missing file: {path}")
    digest = hashlib.sha256()
    with path.open("rb") as stream:
        for chunk in iter(lambda: stream.read(1 << 20), b""):
            digest.update(chunk)
    return {"url": f"{base_url.rstrip('/')}/{path.name}", "size": path.stat().st_size, "sha256": digest.hexdigest()}


def problems(catalog):
    found = []
    ids = [voice["id"] for voice in catalog["voices"]]
    if len(ids) != len(set(ids)):
        found.append("voice ids repeat")
    for voice in catalog["voices"]:
        label = voice["id"]
        if not re.fullmatch(r"[a-z0-9]+(-[a-z0-9]+)*", label):
            found.append(f"{label}: id must be lowercase words joined by hyphens")
        if voice["language"] not in LANGUAGES:
            found.append(f"{label}: language must be one of {sorted(LANGUAGES)}")
        if voice["kind"] not in KINDS:
            found.append(f"{label}: kind must be one of {sorted(KINDS)}")
        if not isinstance(voice["revision"], int) or voice["revision"] < 1:
            found.append(f"{label}: revision must be a positive integer")
    files = [catalog["phonemizer"]] + [voice[key] for voice in catalog["voices"] for key in VOICE_FILES]
    for file in files:
        if not file["url"].startswith("https://"):
            found.append(f"{file['url']}: must be https")
        if not re.fullmatch(r"[0-9a-f]{64}", file["sha256"]):
            found.append(f"{file['url']}: sha256 must be 64 lowercase hex characters")
    try:
        import jsonschema

        jsonschema.validate(catalog, json.loads((HERE / "catalog.schema.json").read_text(encoding="utf-8")))
    except ImportError:
        pass
    except Exception as error:
        found.append(str(error).splitlines()[0])
    return found


def main():
    parser = argparse.ArgumentParser(description="Builds catalog.json from a voices manifest, measuring size and sha256 of every local file.")
    parser.add_argument("manifest", type=pathlib.Path)
    parser.add_argument("--out", type=pathlib.Path)
    args = parser.parse_args()

    manifest = json.loads(args.manifest.read_text(encoding="utf-8"))
    folder = args.manifest.resolve().parent
    base_url = manifest["baseUrl"]
    phonemizer = manifest["phonemizer"]
    catalog = {
        "version": 1,
        "phonemizer": {**describe(phonemizer["file"], folder, base_url), "format": "zip", "revision": phonemizer["revision"]},
        "voices": [],
    }
    for voice in manifest["voices"]:
        entry = {key: voice[key] for key in ("id", "revision", "name", "language", "style", "kind")}
        entry["sampleRate"] = 22050
        for key in VOICE_FILES:
            entry[key] = describe(voice[key], folder, base_url)
        entry["minimumApp"] = voice.get("minimumApp", "1.0")
        catalog["voices"].append(entry)

    found = problems(catalog)
    if found:
        sys.exit("\n".join(found))
    out = args.out or folder / "catalog.json"
    out.write_text(json.dumps(catalog, indent=2, ensure_ascii=False) + "\n", encoding="utf-8")
    languages = sorted({voice["language"] for voice in catalog["voices"]})
    print(f"{len(catalog['voices'])} voices ({', '.join(languages)}) → {out}")


if __name__ == "__main__":
    main()
