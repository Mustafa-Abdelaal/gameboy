#!/usr/bin/env bash
# Prints the path of a fast copy of the project (on the Linux disk, ~/.cache; not /tmp, which eats 2 GB of RAM) for invisible captures.
# Why: the project lives on the Windows drive (/mnt/f), which reads about 10 MB/s cold, and a
# battle loads ~600 MB of models and textures: 50+ s of the 60 s a still used to take was just
# waiting for that disk. The copy is refreshed with rsync (first run ~1 min, later runs a few
# seconds: only changed files move). Files the game does not read (git, docs, inbox) are left out.
# Set CAPTURE_MIRROR=keep to skip the refresh in a batch, CAPTURE_MIRROR=off to capture straight from the real folder; CAPTURE_MIRROR_DIR to move the copy.
set -uo pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
if [[ "${CAPTURE_MIRROR:-on}" == "off" ]] || ! command -v rsync >/dev/null 2>&1; then echo "$ROOT"; exit 0; fi
DEST="${CAPTURE_MIRROR_DIR:-$HOME/.cache/gameboy-capture-mirror}"
mkdir -p "$DEST"
# CAPTURE_MIRROR=keep: reuse the copy as it is (saves the 4 s check; use in a batch of captures after one sync).
if [[ "${CAPTURE_MIRROR:-on}" == "keep" && -f "$DEST/project.godot" ]]; then echo "$DEST"; exit 0; fi
rsync -rt --delete --delete-excluded \
  --exclude=/.git --exclude=/docs --exclude=/inbox --exclude=/trash --exclude=/reports \
  --exclude=/pipeline --exclude=/addons/gdUnit4 --exclude=/tests --exclude=/.claude --exclude=/.godot/editor \
  "$ROOT/" "$DEST/" >&2 || { echo "$ROOT"; exit 0; }
echo "$DEST"
