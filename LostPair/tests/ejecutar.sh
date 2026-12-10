#!/usr/bin/env bash
# Ejecuta todas las comprobaciones fuera de Roblox Studio.
# Requiere el intérprete tests/lrun (Luau real vía mlua):  cargo build --release --manifest-path tests/lrun/Cargo.toml
# y, opcionalmente, selene para el análisis estático:      cargo install selene
set -euo pipefail
cd "$(dirname "$0")/.."
LRUN="${LRUN:-tests/lrun/target/release/lrun}"
"$LRUN" check src/*.lua
if command -v selene >/dev/null; then selene src; fi
"$LRUN" run tests/reglas.lua
"$LRUN" run tests/locales.lua
for t in simulacion sim_vender sim_aleatorio; do
  echo "== $t"
  "$LRUN" run "tests/$t.lua" | tail -1
done
python3 generar.py
echo "LostPair.rbxlx regenerado."
