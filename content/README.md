# content/

Gameplay data lives here as Godot Custom Resources saved as text `.tres` files.
Every gameplay number belongs in this folder, never in a `.gd` script (see `CLAUDE.md`).

Planned subfolders, created when the first file arrives: `characters/`, `skills/`,
`enemies/`, `encounters/`, `tuning/` (global constants such as the skill-point cap and
damage-formula numbers).

`tools/validate_content.gd` checks every file here as part of `tools/verify.sh`.
