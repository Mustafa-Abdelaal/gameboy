#!/usr/bin/env bash
# Makes a character's built-in weapons into props, from pipeline/<id>/weapons.json.
# Usage: tools/anim/weapons.sh <character_id>     (safe to run again after editing the file)
set -euo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")/../.."
[[ $# -eq 1 ]] || { sed -n '2,3p' "$0"; exit 2; }
LOG="$(mktemp)"
tools/godot.sh headless --script res://tools/anim/weapons.gd -- "$1" 2>&1 | tee "$LOG"
if grep -qE "SCRIPT ERROR|Parse Error" "$LOG"; then exit 1; fi
python3 - "$1" <<'PY'
import sys
sys.path.insert(0, "tools/pipeline")
import pipeline
path = "assets/characters/%s/%s_model.tscn" % (sys.argv[1], sys.argv[1])
text = open(path).read()
with open(path, "w") as f:
    f.write(pipeline.splice_weapons(sys.argv[1], text))
print("weapon props written into", path)
PY
