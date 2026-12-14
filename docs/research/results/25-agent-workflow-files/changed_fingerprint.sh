#!/usr/bin/env bash
# Prints one line that changes whenever a file the game is built from changes:
# the commit, plus a hash of uncommitted changes and untracked files under the game folders.
# Prints "clean" when nothing under those folders differs from the last commit.
set -uo pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT" || exit 1
PATHS=(game content tests tools addons assets project.godot)
changes="$(git status --porcelain --untracked-files=all -- "${PATHS[@]}")"
[[ -z "$changes" ]] && { echo clean; exit 0; }
{
  git rev-parse HEAD
  git diff HEAD --binary -- "${PATHS[@]}"
  git ls-files --others --exclude-standard -z -- "${PATHS[@]}" | xargs -0 -r git hash-object --
} | sha1sum | cut -d' ' -f1
