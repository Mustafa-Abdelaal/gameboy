#!/usr/bin/env bash
# Our move against the game's own clip, joint by joint (elbows, knees, head, hands, feet), biggest differences first.
# Usage and what the numbers mean: tools/anim/clip_diff.py --help. It starts Godot: run it through tools/heavy.sh.
exec python3 "$(dirname "${BASH_SOURCE[0]}")/clip_diff.py" "$@"
