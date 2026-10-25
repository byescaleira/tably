import json, sys
source, target = sys.argv[1], sys.argv[2]
entries = json.load(open(source, encoding="utf-8"))
mapping = {}
for entry in entries:
    emoji = entry.get("emoji")
    if not emoji:
        continue
    for alias in entry.get("aliases", []):
        mapping.setdefault(alias, emoji)
with open(target, "w", encoding="utf-8") as handle:
    json.dump(dict(sorted(mapping.items())), handle, ensure_ascii=False, separators=(",", ":"))
print(len(mapping), "aliases")
