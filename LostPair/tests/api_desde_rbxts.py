"""Extrae clases, propiedades y enums de Roblox desde el paquete npm @rbxts/types.

Uso:  npm pack @rbxts/types && tar xzf rbxts-types-*.tgz
      python3 tests/api_desde_rbxts.py package/include/generated > tests/roblox_api.lua

La tabla resultante la usa tests/mock_roblox.lua para rechazar propiedades,
métodos, eventos, clases o enums que no existen en Roblox.
"""
import json
import re
import sys
from pathlib import Path

gen = Path(sys.argv[1])
classes = {}
current = None
for line in (gen / "None.d.ts").read_text(encoding="utf-8").splitlines():
    m = re.match(r"^interface (\w+)(?:<.*?>)?(?: extends ([\w]+))?.*\{$", line)
    if m:
        # Las interfaces repetidas (fusión de declaraciones) se combinan.
        current = classes.setdefault(m.group(1), {"extends": None, "props": {}, "methods": [], "events": []})
        current["extends"] = current["extends"] or m.group(2)
        continue
    if line.startswith("}"):
        current = None
        continue
    if current is None:
        continue
    m = re.match(r"^    (readonly )?(\w+)(?:<.*?>)?(\(|\??: )(.*)$", line)
    if not m or m.group(2).startswith("_nominal"):
        continue
    name, kind, rest = m.group(2), m.group(3), m.group(4)
    if kind == "(":
        current["methods"].append(name)
    elif "RBXScriptSignal" in rest:
        current["events"].append(name)
    else:
        current["props"][name] = {"type": rest.rstrip(";"), "readonly": bool(m.group(1))}

enums = {}
stack = []
for line in (gen / "enums.d.ts").read_text(encoding="utf-8").splitlines():
    m = re.match(r"^    export namespace (\w+) \{", line)
    if m:
        stack = [m.group(1)]
        enums[m.group(1)] = []
        continue
    m = re.match(r"^        export const (\w+):", line)
    if m and stack:
        enums[stack[0]].append(m.group(1))

def lua(v):
    if isinstance(v, bool):
        return "true" if v else "false"
    if v is None:
        return "nil"
    if isinstance(v, str):
        return json.dumps(v, ensure_ascii=False)
    if isinstance(v, list):
        return "{" + ",".join(lua(x) for x in v) + "}"
    return "{" + ",".join("[%s]=%s" % (json.dumps(k, ensure_ascii=False), lua(x)) for k, x in v.items()) + "}"

# Sólo se guarda lo que las pruebas necesitan: tipo de cada propiedad y si es de sólo lectura.
slim = {n: {"extends": c["extends"], "props": {k: [p["type"], p["readonly"]] for k, p in c["props"].items()},
            "methods": sorted(set(c["methods"])), "events": c["events"]} for n, c in classes.items()}
sys.stdout.write("-- Generado por tests/api_desde_rbxts.py a partir de @rbxts/types. No editar a mano.\n")
sys.stdout.write("return " + lua({"classes": slim, "enums": enums}) + "\n")
