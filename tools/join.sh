#!/usr/bin/env bash
# Join a helper's finished work into main in one command: check it is safe, merge it, push it. For the coordinating session.
#   tools/join.sh <helper name>              <name> as in tools/worktree.sh (folder ~/gameboy-work/<name>, branch work/<name>)
#   tools/join.sh --dry-run <helper name>    only the checks; changes nothing
#   tools/join.sh --no-push <helper name>    join, but don't push
# It stops at the first thing that is wrong, with one line saying why.
# Exit codes: 2 wrong usage, 3 the merge would conflict, 4 joined but the push failed, other non-zero: see the last line.
# WORKTREES=<folder> says where the helper folders are, as in tools/worktree.sh.
set -uo pipefail

usage() { sed -n '2,8p' "$0"; exit 2; }
stop() { echo "PROBLEM: $1"; exit "${2:-1}"; }

name=""; dry=0; push=1
for arg in "$@"; do
  case "$arg" in
    --dry-run) dry=1 ;;
    --no-push) push=0 ;;
    -*) usage ;;
    *) [ -z "$name" ] || usage; name="$arg" ;;
  esac
done
[[ "$name" =~ ^[a-z0-9-]+$ ]] || usage

MAIN="$(git -C "$(dirname "${BASH_SOURCE[0]}")" worktree list --porcelain | sed -n '1s/^worktree //p')"
dest="${WORKTREES:-$HOME/gameboy-work}/$name"; branch="work/$name"
[ -d "$dest" ] || stop "there is no helper folder $dest"
git -C "$MAIN" rev-parse -q --verify "refs/heads/$branch" >/dev/null || stop "there is no branch $branch"

# 1. main is free: nobody is saving in it, and nothing is staged.
for ((i = 0; i < 60; i++)); do
  [ -e "$MAIN/.git/index.lock" ] || break
  sleep 1
done
[ -e "$MAIN/.git/index.lock" ] && stop "$MAIN/.git/index.lock is still there after 60 seconds; somebody else is saving"
git -C "$MAIN" diff --cached --quiet || stop "$MAIN has files staged but not committed; commit them first"

# 2. What is coming.
count="$(git -C "$MAIN" rev-list --count "main..$branch")" || stop "can't count the commits of $branch"
echo "$branch brings $count commit(s):"
git -C "$MAIN" diff --stat "main...$branch" | tail -5

# 3. Trial merge, without touching any folder.
trial="$(git -C "$MAIN" merge-tree --write-tree --name-only main "$branch")"; rc=$?
if [ "$rc" = 1 ]; then
  echo "Files in conflict:"
  sed -n '2,/^$/p' <<<"$trial" | sed '/^$/d'
  stop "$branch conflicts with main; nothing was changed" 3
fi
[ "$rc" = 0 ] || stop "the trial merge itself failed (git exit $rc)"

# 4. The stray file Godot leaves in helper folders: fine to delete when it is the same as main's.
stray="pipeline/archer/heavy/joints.gd.uid"; skip=""
if [ -e "$dest/$stray" ] && ! git -C "$dest" ls-files --error-unmatch "$stray" >/dev/null 2>&1; then
  cmp -s "$dest/$stray" "$MAIN/$stray" || stop "$dest/$stray is not saved and differs from main's copy"
  if [ "$dry" = 1 ]; then
    echo "Would delete the stray $dest/$stray (same as main's)"; skip="$stray"
  else
    rm "$dest/$stray" || stop "can't delete $dest/$stray"
    echo "Deleted the stray $dest/$stray (same as main's)"
  fi
fi

# 5. Nothing else unsaved in the helper's folder.
changed="$(git -C "$dest" status --porcelain --untracked-files=no)" || stop "git status failed in $dest"
new="$(git -C "$dest" ls-files --others --exclude-standard | grep -vxF "${skip:-//}" | head -20)"
if [ -n "$changed$new" ]; then
  [ -n "$changed" ] && echo "$changed"
  [ -n "$new" ] && sed 's/^/?? /' <<<"$new"
  stop "$dest has unsaved changes; commit them first"
fi

[ "$dry" = 1 ] && { echo "WOULD JOIN $name"; exit 0; }

# 6. The join itself.
"$MAIN/tools/worktree.sh" join "$name"; rc=$?
[ "$rc" = 0 ] || stop "the join of $name failed; see the lines above" "$rc"
hash="$(git -C "$MAIN" rev-parse --short main)"

# 7 and 8. Push, and say how it ended.
[ "$push" = 1 ] || { echo "JOINED $name as $hash, not pushed (--no-push)"; exit 0; }
timeout 120 git -C "$MAIN" push -q || { echo "JOINED $name as $hash, but the PUSH FAILED; run git push again"; exit 4; }
echo "JOINED $name as $hash, pushed"
