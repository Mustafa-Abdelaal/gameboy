#!/usr/bin/env bash
# From a filled move form to a clip in the game. Usage (all of it: tools/anim/move.sh --help):
#   tools/anim/move.sh <id> build pipeline/<id>/forms/<Name>.form.md [--from <step>]   all of the steps below in one go (build_move.py)
#   tools/anim/move.sh <id> form|find|plan pipeline/<id>/forms/<Name>.form.md
#   tools/anim/move.sh <id> try <Name> --moment <moment>
#   tools/anim/move.sh <id> keep <Name>
#   tools/anim/move.sh <id> bring <hero>/<Clip>          (the clip as `find` names it)
#   tools/anim/move.sh <id> show <hero>/<Clip>           (a picture of the clip on this hero; imports nothing)
#   tools/anim/move.sh <id> reindex
#   tools/anim/move.sh <id> wire|unwire pipeline/<id>/forms/<Name>.form.md [--dry-run]   (wire_move.py)
#   tools/anim/move.sh <id> watch pipeline/<id>/forms/<Name>.form.md|basic|light|heavy [--enemy <enemy id>]   (watch_move.py)
case "${2:-}" in build) exec python3 "$(dirname "${BASH_SOURCE[0]}")/build_move.py" "$@" ;; wire | unwire) exec python3 "$(dirname "${BASH_SOURCE[0]}")/wire_move.py" "$@" ;; watch) exec python3 "$(dirname "${BASH_SOURCE[0]}")/watch_move.py" "$@" ;; esac
exec python3 "$(dirname "${BASH_SOURCE[0]}")/move.py" "$@"
