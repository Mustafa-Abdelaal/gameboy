# content/

Gameplay data lives here as Godot Custom Resources saved as text `.tres` files.
Every gameplay number belongs in this folder, never in a `.gd` script (see `CLAUDE.md`).

Subfolders: `balance/` (global tuning such as the skill-point cap and damage-formula
numbers), `characters/`, `skills/`, `skins/`, `enemies/`, `encounters/`, and `sandbox.tres`
(the test battle). How to add each: `.claude/skills/content-authoring/SKILL.md`.

`tools/validate_content.gd` checks every file here as part of `tools/verify.sh`.
