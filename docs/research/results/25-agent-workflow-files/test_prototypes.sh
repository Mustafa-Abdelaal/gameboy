#!/usr/bin/env bash
# Re-runs the scratch tests from report 25 on a throwaway clone. Changes nothing in your checkout.
# Godot is NOT run: fake_godot.sh prints Godot-like output, so this tests the scripts' logic only.
# Usage: docs/research/results/25-agent-workflow-files/test_prototypes.sh [path-to-repo]
set -uo pipefail
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
SRC="${1:-$(git -C "$HERE" rev-parse --show-toplevel)}"
T="$(mktemp -d)"; trap 'rm -rf "$T"' EXIT
git clone -q --no-hardlinks "$SRC" "$T/repo" && cd "$T/repo" || exit 1
cp tools/verify.sh tools/verify_orig.sh
cp "$HERE/verify.sh" "$HERE/changed_fingerprint.sh" tools/
mkdir -p .claude/hooks && cp "$HERE/stop-check.sh" "$HERE/post-edit-content.sh" .claude/hooks/
chmod +x tools/*.sh .claude/hooks/*.sh
git add -A tools .claude/hooks && git -c user.email=t@t -c user.name=test commit -qm "test: prototypes"
export GODOT_BIN="$HERE/fake_godot.sh" CLAUDE_PROJECT_DIR="$T/repo"
echo "== Output size of a failing run, old verify.sh vs proposed"
for f in tests scripts content import "scripts,tests"; do
  FAKE_FAIL=$f tools/verify_orig.sh >"$T/a" 2>&1; FAKE_FAIL=$f tools/verify.sh >"$T/b" 2>&1
  printf '  %-14s old %6d bytes   new %4d bytes\n' "$f" "$(wc -c <"$T/a")" "$(wc -c <"$T/b")"
done
echo "== Stop hook"
G=$(git ls-files 'game/*.gd' | head -1)
stop() { echo "{\"cwd\":\"$2\",\"stop_hook_active\":$3}" | FAKE_FAIL=$4 .claude/hooks/stop-check.sh 2>"$T/err"
         printf '  %-46s exit %s (want %s)\n' "$1" "$?" "$5"; }
stop "clean tree"                         "$T/repo" false ""        0
echo "# t1" >> "$G"
stop "changed, quick checks pass"         "$T/repo" false ""        0
stop "same files again (skipped)"         "$T/repo" false scripts   0
echo "# t2" >> "$G"
stop "changed, scripts fail"              "$T/repo" false scripts   2
stop "sent back, nothing changed (no loop)" "$T/repo" true scripts  0
echo "# t3" >> "$G"
stop "sent back, edited again, still fails" "$T/repo" true scripts  2
git checkout -q -- "$G"
git worktree add -q .claude/worktrees/ui -b worktree-ui
echo "# wt" >> ".claude/worktrees/ui/$G"
stop "change in a worktree, cwd = worktree" "$T/repo/.claude/worktrees/ui" false scripts 2
stop "same session, main checkout clean"  "$T/repo" false scripts   0
echo "== PostToolUse content hook"
echo "{\"cwd\":\"$T/repo\"}" | FAKE_FAIL=content .claude/hooks/post-edit-content.sh >/dev/null 2>&1; echo "  bad content  exit $? (want 2)"
echo "{\"cwd\":\"$T/repo\"}" | .claude/hooks/post-edit-content.sh >/dev/null 2>&1;                  echo "  good content exit $? (want 0)"
echo "== .gitignore"
echo "  untracked before: $(git status --porcelain | grep -c worktrees)"; echo '.claude/worktrees/' >> .gitignore
echo "  untracked after adding .claude/worktrees/: $(git status --porcelain | grep -c worktrees)"
git worktree remove --force .claude/worktrees/ui
