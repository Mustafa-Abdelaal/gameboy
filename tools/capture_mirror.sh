#!/usr/bin/env bash
# Prints the path of a fast copy of the project (on the Linux disk, ~/.cache; not /tmp, which eats 2 GB of RAM) for invisible captures.
# Why: the project lives on the Windows drive (/mnt/f), which reads about 10 MB/s cold, and a
# battle loads ~600 MB of models and textures: 50+ s of the 60 s a still used to take was just
# waiting for that disk. The copy is refreshed with rsync (first run ~1 min, later runs a few
# seconds: only changed files move). Files the game does not read (git, docs, inbox) are left out.
# Set CAPTURE_MIRROR=keep to skip the refresh in a batch, CAPTURE_MIRROR=off to capture straight from the real folder; CAPTURE_MIRROR_DIR to move the copy.
# CAPTURE_GPU=1 (film with the graphics card): the Windows Godot reads the project, so the copy is on a Windows drive instead,
# one per work folder: in C:\Caches\gameboy-gpu (the fast drive) while C: has room, else in F:\Caches\gameboy-gpu (see
# capture_gpu_dir in tools/lib_capture.sh; CAPTURE_GPU_DIR overrides). CAPTURE_MIRROR=off and CAPTURE_MIRROR_DIR do not count there.
set -uo pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
GPU="${CAPTURE_GPU:-0}"
if [[ "$GPU" == 1 ]]; then
  command -v rsync >/dev/null 2>&1 || { echo "capture: rsync is not installed" >&2; exit 1; }
  # shellcheck source=tools/lib_capture.sh
  source "$ROOT/tools/lib_capture.sh"
  DEST="$(capture_gpu_dir "$(basename "$ROOT")")/$(basename "$ROOT")"
else
  if [[ "${CAPTURE_MIRROR:-on}" == "off" ]] || ! command -v rsync >/dev/null 2>&1; then echo "$ROOT"; exit 0; fi
  # One copy per work folder: with a shared one, two helpers' "rsync --delete" wiped each other's files.
  DEST="${CAPTURE_MIRROR_DIR:-$HOME/.cache/gameboy-capture-mirror-$(basename "$ROOT")}"
fi
mkdir -p "$DEST"
# CAPTURE_MIRROR=keep: reuse the copy as it is (saves the 4 s check; use in a batch of captures after one sync).
if [[ "${CAPTURE_MIRROR:-on}" == "keep" && -f "$DEST/project.godot" ]]; then echo "$DEST"; exit 0; fi
LEAVE_OUT=(.git docs inbox trash reports pipeline addons/gdUnit4 tests .claude .godot/editor)
full_copy() { rsync -rt --delete --delete-excluded "${LEAVE_OUT[@]/#/--exclude=/}" "$ROOT/" "$DEST/" >&2; }
if [[ "$GPU" != 1 ]]; then full_copy || { echo "$ROOT"; exit 0; }; echo "$DEST"; exit 0; fi

# Asking Windows about 16,000 files takes 28 s, so a list of what was copied last time (name, size, time) stays next to the
# copy, and only the differences are sent. Delete the list to force a full comparison.
export LC_ALL=C
LIST="$(dirname "$DEST")/_lists/$(basename "$DEST").txt"; NEW="$(mktemp)"; trap 'rm -f "$NEW" "$NEW".*' EXIT
mkdir -p "$(dirname "$LIST")"
SKIP=(); for d in "${LEAVE_OUT[@]}"; do SKIP+=(-path "./$d" -prune -o); done
(cd "$ROOT" && find . "${SKIP[@]}" -type f -printf '%P\t%s\t%T@\n' | sort) > "$NEW"
if [[ -f "$LIST" && -f "$DEST/project.godot" ]]; then
  tr -d '\r' < "$LIST" > "$NEW.old"
  rm -f "$LIST"  # a refresh that is cut off must not look finished
  comm -23 "$NEW" "$NEW.old" | cut -f1 > "$NEW.send"
  comm -13 <(cut -f1 "$NEW" | sort) <(cut -f1 "$NEW.old" | sort) > "$NEW.gone"
  (cd "$DEST" && tr '\n' '\0' < "$NEW.gone" | xargs -0 -r rm -f --) || exit 1
  rsync -t --files-from="$NEW.send" "$ROOT/" "$DEST/" >&2 || exit 1
else
  # One retry: on 31 Dec 2026 a write to C: failed partway ("Cannot allocate memory"). The second go sends only what is missing.
  full_copy || full_copy || exit 1
fi
cp "$NEW" "$LIST"
echo "$DEST"
