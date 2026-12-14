#!/usr/bin/env bash
# PostToolUse hook for Edit|Write on content/**: validate the gameplay data right after the edit.
# Exit 2 shows the short failure to Claude (the edit itself already happened).
input="$(cat)"   # the "if" rule in settings already matched the file; only "cwd" is read
cwd="$(printf '%s' "$input" | sed -n 's/.*"cwd" *: *"\([^"]*\)".*/\1/p' | head -n 1)"
cd "${cwd:-${CLAUDE_PROJECT_DIR:-.}}" 2>/dev/null && cd "$(git rev-parse --show-toplevel)" || exit 0
out="$(tools/verify.sh --only content 2>&1)" && exit 0
echo "$out" >&2
exit 2
