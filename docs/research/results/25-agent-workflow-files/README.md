# Files for result 25 (agent workflow)

Prototypes from [`../25-agent-workflow-for-game-dev.md`](../25-agent-workflow-for-game-dev.md). Nothing here is wired into the game or into `.claude/` yet; each file says where it would go.

| File | Would go to | What it is |
|---|---|---|
| `verify.sh` | `tools/verify.sh` | Same steps as today, but a failing step prints at most 12 explaining lines and the log path, not the whole log. Adds `--fast` and `--only`. Logs in `reports/verify/` (already git-ignored). |
| `changed_fingerprint.sh` | `tools/changed_fingerprint.sh` | One line that changes whenever a game file changes; `clean` when nothing changed. Used by the Stop hook to skip checks that already passed. |
| `stop-check.sh` | `.claude/hooks/stop-check.sh` | Stop hook: runs `verify.sh --fast` only if game files changed since they last passed; sends the short failure back to Claude once; never loops. |
| `post-edit-content.sh` | `.claude/hooks/post-edit-content.sh` | PostToolUse hook: validates `content/` right after Claude edits a `.tres` there. |
| `settings.hooks.json` | merge into `.claude/settings.json` | The two hooks plus deny rules that stop `git add -A` / `git commit -a` sweeps. |
| `fake_godot.sh` | stays here | Test stand-in that prints Godot-like output. **Not Godot.** |
| `test_prototypes.sh` | stays here | Re-runs every scratch test on a throwaway clone: `docs/research/results/25-agent-workflow-files/test_prototypes.sh` |

Tested only with `fake_godot.sh` on Linux (2026-12-14). Not yet run with the real Godot, on WSL2 with `Godot.exe`, or inside a real Claude Code session.
