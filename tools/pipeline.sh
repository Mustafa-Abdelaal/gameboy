#!/usr/bin/env bash
# Thin wrapper: tools/pipeline.sh <command> <id> [...]   (see docs/pipeline/README.md)
cd "$(dirname "${BASH_SOURCE[0]}")/.." || exit 1
exec python3 tools/pipeline/pipeline.py "$@"
