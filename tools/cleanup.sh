#!/usr/bin/env bash
# Keep assets/ clean (scan, tidy, keep, trash, restore, empty, status). See docs/pipeline/README.md, "Keeping it clean".
cd "$(dirname "${BASH_SOURCE[0]}")/.." || exit 1
exec python3 -I tools/cleanup.py "$@"
