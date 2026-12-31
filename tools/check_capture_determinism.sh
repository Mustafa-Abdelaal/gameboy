#!/usr/bin/env bash
# Self-check: the same capture command twice must give byte-identical PNGs (a still, and a 12-frame
# strip of a move that includes a hit). Exit 0 = identical, 1 = differ. Takes about 1 minute.
# Usage: tools/check_capture_determinism.sh
set -uo pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
T="$(mktemp -d)"; trap 'rm -rf "$T"' EXIT
rc=0
export ALLOW_SOFTWARE_FILM=1  # compares pictures byte by byte; run directly it uses the processor on purpose
for kind in still strip; do
  for n in 1 2; do
    if [[ $kind == still ]]; then
      "$ROOT/tools/screenshot.sh" "$T/$kind$n.png" res://game/battle/battle.tscn 2 >/dev/null 2>&1
    else
      "$ROOT/tools/move_strip.sh" "$T/$kind$n.png" welt basic 180 >/dev/null 2>&1
    fi
  done
  a="$(md5sum < "$T/${kind}1.png" 2>/dev/null)"; b="$(md5sum < "$T/${kind}2.png" 2>/dev/null)"
  if [[ -n "$a" && "$a" == "$b" ]]; then echo "determinism: $kind identical"; else echo "determinism: $kind DIFFERS"; rc=1; fi
done
exit $rc
