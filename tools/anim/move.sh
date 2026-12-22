#!/usr/bin/env bash
# Try one move safely, then keep it. Usage:
#   tools/anim/move.sh <id> try <Name> --moment <moment>
#   tools/anim/move.sh <id> keep <Name>
exec python3 "$(dirname "${BASH_SOURCE[0]}")/move.py" "$@"
