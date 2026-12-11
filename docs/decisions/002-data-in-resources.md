# 002: Every gameplay number lives in content/, as Godot Resources (.tres)

Date: 11 Dec 2026. Status: accepted.

## The rule
Every gameplay number (stats, costs, multipliers, durations, speeds, the skill-point cap,
energy amounts, damage-formula constants) lives in data files under `content/`, never
hardcoded in `.gd` scripts. Changing balance must never need a code edit.

## Context
The owner wants to tweak the game constantly while learning. If numbers live in code, every
balance change becomes a code change, with the risk of breaking something.

## Options for the data format
- **JSON files**: universal and easy to read, but untyped (a typo becomes a silent wrong value),
  no editing in the Godot Inspector, and pointing at a scene or texture is just a string path that
  nothing checks.
- **Godot Custom Resources saved as text `.tres`**: a resource class declares typed `@export`
  fields; the values are saved as text. Typed, editable in the Inspector with proper fields,
  sliders and file pickers, readable diffs in git, and real references to scenes, meshes and
  textures that Godot keeps up to date when files move.
- **CSV or spreadsheets**: nice for big tables of numbers, but the same weaknesses as JSON.

## Decision
Custom Resources saved as text `.tres` under `content/`. Resource class scripts live in `game/`.

## Consequences
- Every new kind of data gets a resource class with typed exports, and checks in
  `tools/validate_content.gd`.
- Never save content as binary `.res`; always `.tres` so diffs stay readable.
- If a big table of numbers ever needs a spreadsheet, add an import tool that writes `.tres`
  files, rather than reading CSV at runtime.
