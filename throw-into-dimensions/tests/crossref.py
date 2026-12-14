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
print(f"checked {sum(len(v) for v in defs.values())} definitions; " + ("cross-module references ok" if not bad else f"{bad} problems"))
sys.exit(1 if bad else 0)
