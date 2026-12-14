"""Checks that every Module.member used across src/ is defined in that module."""
import re, pathlib, sys
root = pathlib.Path("src")
files = {p.stem: p for p in root.rglob("*.luau")}
defs = {}
for name, p in files.items():
    s = p.read_text()
    m = re.search(r"^return\s+(\w+)", s, re.M)
    if not m: continue
    tbl = m.group(1)
    d = set(re.findall(rf"^\s*function\s+{tbl}[.:](\w+)", s, re.M))
    d |= set(re.findall(rf"^\s*{tbl}\.(\w+)\s*=", s, re.M))
    # fields in a table constructor: local X = { a = ..., }
    ctor = re.search(rf"local\s+{tbl}\s*=\s*\{{(.*?)^\}}", s, re.S | re.M)
    if ctor: d |= set(re.findall(r"^\s*(\w+)\s*=", ctor.group(1), re.M))
    defs[name] = d
bad = 0
for name, p in files.items():
    s = p.read_text()
    for alias, mod in re.findall(r"local\s+(\w+)\s*=\s*require\([^)]*?\.(\w+)\)", s):
        if mod not in defs or not defs[mod]: continue
        for i, line in enumerate(s.splitlines(), 1):
            for mem in re.findall(rf"\b{alias}[.:](\w+)", line):
                if mem not in defs[mod]:
                    print(f"{p}:{i}: {alias}.{mem} not defined in {mod}")
                    bad += 1
# localization keys used literally in the code must exist in en.luau and es.luau
loc = {}
for lang in ("en", "es"):
    loc[lang] = set(re.findall(r'^\s*\["([^"]+)"\]\s*=', (root / "shared" / "Locale" / f"{lang}.luau").read_text(), re.M))
used = set()
for p in root.rglob("*.luau"):
    if "Locale" in p.parts or "Generated" in p.parts:
        continue
    s = p.read_text()
    used |= {(k, p) for k in re.findall(r'\bT\(\s*"([A-Za-z0-9_]+)"', s)}
    used |= {(k, p) for k in re.findall(r'\bbind\([^,()]+,\s*"([A-Za-z0-9_]+)"', s)}
    used |= {(k, p) for k in re.findall(r'\bkey\s*=\s*"([A-Za-z0-9_]+)"', s)}
    s_nosound = re.sub(r'Audio\.(?:play|loop|cue|music|ambience)\(\s*"[^"]*"', "", s)  # sound names are not keys
    used |= {(k, p) for k in re.findall(r'"((?:btn|go|sign|settings|quest|ach|title|trail|color)_[A-Za-z0-9_]+)"', s_nosound)}
seen = set()
for k, p in sorted(used, key=lambda x: x[0]):
    if k.endswith("_") or k in seen or k[0].isupper():
        continue
    seen.add(k)
    for lang in ("en", "es"):
        if k not in loc[lang]:
            print(f"{p}: localization key '{k}' missing in {lang}.luau")
            bad += 1
# sound names used in the code must exist in the generated AudioMap (music/cues/ambience or sfx)
amap = (root / "shared" / "Generated" / "AudioMap.luau").read_text()
sounds = set(re.findall(r'\["([A-Za-z0-9_]+)"\]\s*=\s*\{', amap))
for p in root.rglob("*.luau"):
    if "Generated" in p.parts:
        continue
    s = p.read_text()
    names = re.findall(r'\bAudio\.(?:play|loop|cue|music|ambience)\(\s*"([A-Za-z0-9_]+)"', s)
    for n in names:
        if n.endswith("_"):
            continue  # a prefix completed at run time (stamp_<rarity>), checked below
        if n not in sounds:
            print(f"{p}: sound '{n}' is not in AudioMap.luau")
            bad += 1
cfg = (root / "shared" / "Config.luau").read_text()
for rid in re.findall(r'\{\s*id\s*=\s*"(Common|Uncommon|Rare|Epic|Legendary|Mythic|Anomaly)"', cfg):
    if "stamp_" + rid not in sounds:
        print(f"AudioMap.luau: missing sound 'stamp_{rid}'")
        bad += 1
print(f"checked {sum(len(v) for v in defs.values())} definitions; " + ("cross-module references ok" if not bad else f"{bad} problems"))
sys.exit(1 if bad else 0)
