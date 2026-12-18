#!/usr/bin/env bash
# Give a character moves from the shared move library (content/shared_moves/): imports each shared clip onto the
# character with --fit-body (adjusted to its body) and writes the skin's moment lines. Dry run unless --write.
# Usage: tools/anim/apply_move_set.sh <character id> <spec> [--write] [options]
#        tools/anim/apply_move_set.sh --list [--moment M] [--weapon W] [--body TYPE]      the catalog, filtered
#        tools/anim/apply_move_set.sh --sets                                              the named sets
#   spec    set names and moment=move pieces, comma separated, later pieces win:
#           sword_basic        |  sword_basic,heavy=welt_heavy   |   idle=welt_idle,basic=saber_basic
#   --write         do it (without it nothing is changed: it prints what it would do)
#   --skin FILE     the skin to write (default content/skins/<id>_default.tres)
#   --lib RES       put the clips in this library file instead of assets/characters/<id>/<id>_imported.res
#                   (a scratch copy, e.g. res://reports/p19/libs/gintoki.res); then nothing is recorded in pipeline/<id>/clips.json
#   --model RES     the character's model scene when it is not assets/characters/<id>/<id>_model.tscn
#   --work DIR      where exported source clips are kept (default pipeline/<id>/work/shared; git-ignored)
# The clips are named Shared_<move id> in the character's library (a library does not allow "/" in a name, so
# `Shared_` stands for the `shared/` prefix); the skin gets `imported/Shared_<move id>`.
# Details and how to add a move: docs/pipeline/shared-moves.md
cd "$(dirname "${BASH_SOURCE[0]}")/../.." || exit 1
[[ $# -ge 1 ]] || { sed -n '2,17p' "${BASH_SOURCE[0]}"; exit 2; }
exec python3 -I tools/anim/apply_move_set.py "$@"
