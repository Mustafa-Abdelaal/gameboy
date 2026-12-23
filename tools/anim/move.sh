#!/usr/bin/env bash
# From a filled move form to a clip in the game. Usage (all of it: tools/anim/move.sh --help):
#   tools/anim/move.sh <id> form|find|plan pipeline/<id>/forms/<Name>.form.md
#   tools/anim/move.sh <id> try <Name> --moment <moment>
#   tools/anim/move.sh <id> keep <Name>
#   tools/anim/move.sh <id> reindex
exec python3 "$(dirname "${BASH_SOURCE[0]}")/move.py" "$@"
