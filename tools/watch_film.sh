#!/usr/bin/env bash
# Shrinks a film, or lets Gemini watch it and say what is wrong with the movement. Usage: tools/watch_film.sh -h
set -uo pipefail
here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# The key stays in this program's own environment; it is never printed.
GEMINI_API_KEY="$(sed -n 's/^GEMINI_API_KEY=//p' ~/.config/offload/keys.env 2>/dev/null | tr -d "\"'")" \
	exec uv run --quiet --no-project --with av --with pillow python "$here/watch_film.py" "$@"
