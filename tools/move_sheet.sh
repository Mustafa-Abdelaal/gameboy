#!/usr/bin/env bash
# Contact sheet and before/after film from films made with tools/move_video.sh --moments. No Godot.
#   tools/move_sheet.sh sheet <out.png> <film> [<film> ...]    one block of key moments per film
#   tools/move_sheet.sh compare <before> <after> <out.mp4>     side by side, both from the move's start
# A film's moments are read from <film without ending>.moments.json.
here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
exec uv run --quiet --no-project --with av --with pillow python "$here/move_sheet.py" "$@"
