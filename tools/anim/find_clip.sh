#!/usr/bin/env bash
# Search every animation clip of every hero and pack by words. The index is built by tools/anim/clip_index.sh.
# Usage: tools/anim/find_clip.sh "hook punch" [--hero welt] [--kind kick] [-n 50]
exec python3 "$(dirname "${BASH_SOURCE[0]}")/find_clip.py" "$@"
