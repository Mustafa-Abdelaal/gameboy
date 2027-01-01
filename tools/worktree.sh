#!/usr/bin/env bash
# A separate working folder (git worktree) for one helper, on the fast Linux drive, so helpers don't wait for each other.
#   tools/worktree.sh new <name> [hero ...]   makes ~/gameboy-work/<name> on branch work/<name>, from the newest main.
#                                             [hero ...]: also copies those heroes' pipeline/<hero>/work folders (not in git).
#                                             Takes about 8 minutes (/mnt/f is slow), so reuse folders:
#   tools/worktree.sh next <name>             a joined folder, ready for the next job: newest main, Godot's cache kept (seconds)
#   tools/worktree.sh catchup <name>          takes the newest main into a folder in use; on a clash it stops and changes nothing
#   tools/worktree.sh join <name>             merges the finished branch into main (run it in the main folder, nobody else merging)
#   tools/worktree.sh remove <name>           deletes the folder; refuses while something in it is not committed or not merged
#   tools/worktree.sh list
# In a worktree use the Linux Godot:  export GODOT_BIN=~/.local/opt/godot/Godot_v4.8-stable_linux.x86_64
# inbox/ (16 GB, not in git) is linked, so it is SHARED: read from it, never write into it from a worktree.
# WORKTREES=<folder> puts them somewhere else.
set -euo pipefail
MAIN="$(git -C "$(dirname "${BASH_SOURCE[0]}")" worktree list --porcelain | sed -n '1s/^worktree //p')"
BASE="${WORKTREES:-$HOME/gameboy-work}"
what="${1:-}"; name="${2:-}"
[ "$what" = list ] && exec git -C "$MAIN" worktree list
[[ "$what" =~ ^(new|next|catchup|join|remove)$ && "$name" =~ ^[a-z0-9-]+$ ]] || { sed -n '2,13p' "$0"; exit 2; }
dest="$BASE/$name"; branch="work/$name"
link_inbox() {
  mkdir -p "$dest/inbox"; [ -f "$MAIN/inbox/.gdignore" ] && cp "$MAIN/inbox/.gdignore" "$dest/inbox/"
  # reports/ holds thousands of pictures for people; without this marker Godot imports every one of them.
  mkdir -p "$dest/reports"; : > "$dest/reports/.gdignore"
  for f in "$MAIN"/inbox/*; do [ -e "$dest/inbox/$(basename "$f")" ] || ln -s "$f" "$dest/inbox/$(basename "$f")"; done
}
saved() { [ -z "$(git -C "$dest" status --porcelain)" ] || { echo "PROBLEM: $dest has unsaved changes; commit them first"; exit 1; }; }
joined() { git -C "$MAIN" merge-base --is-ancestor "$branch" main || { echo "PROBLEM: $branch is not in main yet"; exit 1; }; }
runnable() { find "$dest/tools" "$dest/.claude" -name '*.sh' -exec chmod +x {} +; }
case "$what" in
next)
  saved; joined
  git -C "$dest" merge -q --ff-only main
  runnable; link_inbox
  echo "READY $dest (branch $branch) at $(git -C "$dest" log --oneline -1)" ;;
catchup)
  [ -d "$dest" ] || { echo "PROBLEM: there is no folder $dest"; exit 1; }
  git -C "$MAIN" rev-parse -q --verify "refs/heads/$branch" >/dev/null || { echo "PROBLEM: there is no branch $branch"; exit 1; }
  [ "$(git -C "$dest" symbolic-ref -q HEAD)" = "refs/heads/$branch" ] || { echo "PROBLEM: $dest is not on branch $branch"; exit 1; }
  # A merge somebody started and has not committed can look clean; leave it alone.
  ! git -C "$dest" rev-parse -q --verify MERGE_HEAD >/dev/null || { echo "PROBLEM: $dest is in the middle of a merge; finish it first"; exit 1; }
  changed="$(git -C "$dest" status --porcelain --untracked-files=no)"
  [ -z "$changed" ] || { echo "PROBLEM: $dest has uncommitted changes; commit them first:"; echo "$changed"; exit 1; }
  if git -C "$dest" merge-base --is-ancestor refs/heads/main HEAD; then echo "NOTHING TO DO $dest already has all of main"; exit 0; fi
  # Try the merge without touching the folder: merge-tree ends with 1 on a clash and names the files after its first line.
  code=0; tried="$(git -C "$dest" merge-tree --write-tree --name-only --no-messages HEAD refs/heads/main)" || code=$?
  [ $code != 1 ] || { echo "CLASH: $dest is unchanged. These files clash with main:"; echo "$tried" | sed 1d; exit 1; }
  [ $code = 0 ] || { echo "PROBLEM: could not try the merge (git code $code)"; exit 1; }
  if ! git -C "$dest" merge -q -m "Catch up $branch with main" refs/heads/main; then
    git -C "$dest" rev-parse -q --verify MERGE_HEAD >/dev/null && git -C "$dest" merge --abort
    echo "PROBLEM: git did not merge (its message is above); $dest is unchanged"; exit 1
  fi
  runnable; link_inbox
  echo "CAUGHT UP $dest (branch $branch) at $(git -C "$dest" log --oneline -1)"
  echo "Files changed under this folder: run a Godot import before any Godot check or test." ;;
new)
  [ -e "$dest" ] && { echo "PROBLEM: $dest is already there"; exit 1; }
  mkdir -p "$BASE"
  git -C "$MAIN" worktree add -q -b "$branch" "$dest" main
  # The Windows drive calls every file runnable; the Linux drive goes by what git stored.
  runnable; link_inbox
  shift 2
  for hero in "$@"; do [ -d "$MAIN/pipeline/$hero/work" ] && rsync -r "$MAIN/pipeline/$hero/work" "$dest/pipeline/$hero/"; done
  # Godot's cache: from a copy on the Linux drive when there is one (much faster than /mnt/f).
  cache="$MAIN/.godot"
  for c in "$BASE"/*/.godot "$HOME/.cache/gameboy-mirror-main/.godot" "$HOME/.cache/gameboy-capture-mirror-gameboy/.godot"; do
    [ "$c" != "$dest/.godot" ] && [ -d "$c/imported" ] && { cache="$c"; break; }
  done
  rsync -rt --exclude=/editor "$cache/" "$dest/.godot/"
  echo "READY $dest (branch $branch)"
  echo "Next: cd $dest && export GODOT_BIN=~/.local/opt/godot/Godot_v4.8-stable_linux.x86_64 && tools/heavy.sh tools/godot.sh import" ;;
join)
  saved
  # A merge that fails halfway throws unsaved edits out of the main folder (2026-12-25: three sessions' work had to be rescued).
  # So the real merge happens in the helper's folder, and main only moves forward to it: that never sets files aside.
  [ -e "$MAIN/.git/index.lock" ] && { echo "PROBLEM: somebody else is saving in $MAIN right now; try again in a minute"; exit 1; }
  git -C "$MAIN" diff --cached --quiet || { echo "PROBLEM: $MAIN has files staged but not committed; commit them first"; exit 1; }
  git -C "$dest" merge -q -m "Join $branch" main || { echo "PROBLEM: conflict; solve it in $dest, commit, then join again"; exit 1; }
  git -C "$MAIN" merge -q --ff-only "$branch" && echo "JOINED $branch: $(git -C "$MAIN" log --oneline -1)" ;;
remove)
  saved; joined
  git -C "$MAIN" worktree remove "$dest" && git -C "$MAIN" branch -d "$branch" ;;
esac
