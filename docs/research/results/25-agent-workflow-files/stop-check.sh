#!/usr/bin/env bash
# Stop hook: before Claude ends its turn, run the quick checks if game files changed
# since they last passed. Exit 2 sends the short failure back to Claude to fix.
# Needs no jq. Reads the hook's JSON from stdin.
input="$(cat)"
# Work in the checkout Claude is in (its worktree), not where the session started:
# ${CLAUDE_PROJECT_DIR} stays at the start folder after Claude enters a worktree, "cwd" follows it.
cwd="$(printf '%s' "$input" | sed -n 's/.*"cwd" *: *"\([^"]*\)".*/\1/p' | head -n 1)"
cd "${cwd:-${CLAUDE_PROJECT_DIR:-.}}" 2>/dev/null && cd "$(git rev-parse --show-toplevel)" || exit 0
fp="$(tools/changed_fingerprint.sh)" || exit 0
[[ "$fp" == clean ]] && exit 0                                   # nothing changed: no check
# Already passed on exactly these files (quick checks or a full verify): no check.
for stamp in reports/verify/last-pass-import,scripts,content reports/verify/last-pass-all; do
  [[ "$(cat "$stamp" 2>/dev/null)" == "$fp" ]] && exit 0
done
# Already sent back once and Claude changed nothing since: let it stop, so we never loop.
if [[ "$input" == *'"stop_hook_active":true'* || "$input" == *'"stop_hook_active": true'* ]] \
   && [[ "$(cat reports/verify/last-fail-fast 2>/dev/null)" == "$fp" ]]; then
  exit 0
fi
if out="$(tools/verify.sh --fast 2>&1)"; then exit 0; fi
echo "$fp" > reports/verify/last-fail-fast
{ echo "The quick checks fail on your changes. Fix them before you finish, or say why you can't:"
  echo "$out"; } >&2
exit 2
