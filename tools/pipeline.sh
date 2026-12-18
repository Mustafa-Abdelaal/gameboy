#!/usr/bin/env bash
# Thin wrapper: tools/pipeline.sh <command> <id> [...]   (see docs/pipeline/README.md)
cd "$(dirname "${BASH_SOURCE[0]}")/.." || exit 1
# `notes` lists the owner's open workshop notes (tools/pipeline/notes.py); everything else goes to pipeline.py.
if [ "$1" = "notes" ]; then shift; exec python3 tools/pipeline/notes.py "$@"; fi
exec python3 tools/pipeline/pipeline.py "$@"
