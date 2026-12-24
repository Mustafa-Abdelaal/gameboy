# Untitled Roguelike RPG

## Talk simply and explain every term (owner rule, 2026-12-22)

This covers every reply, report and doc written for the owner, in every session and subagent.
- Use short, everyday sentences.
- Explain each technical term the first time it appears, in one plain sentence. Game development
  words above all: rig, clip, keyframe, retargeting, shader, particle, hit-stop and the like.
- Don't assume the owner has made a game before. If a simpler word exists, use it.

## The rule that matters most: every gameplay number lives in content/

Stats, costs, multipliers, durations, speeds, the skill-point cap, energy amounts and
damage-formula constants live in `.tres` files under `content/`, never in a `.gd` script.
Changing the balance must never need a code edit.
- Data is Godot Custom Resources: a `.gd` class under `game/` that `extends Resource` with
  `@export` fields, values saved as `.tres` (why not JSON: `docs/decisions/002-data-in-resources.md`).
- A number in code is fine only when it is not gameplay (UI spacing, array indexes). Unsure: content/.
- `tools/validate_content.gd` checks the data. A new resource type gets its checks there.

## What the game is

The owner's own original turn-based roguelike RPG, built to learn game development. Combat is
inspired by Honkai: Star Rail (speed turn order, basic / light / heavy attack and ultimate, a
shared skill-point pool, energy), around a roguelike node-map run with a shop. Not a clone.
3D anime-style characters on a fixed camera with a skins system. Glossary `CONTEXT.md`, vision
`docs/product/vision.md`, plan `docs/roadmap.md`, **current state `docs/STATE.md`**.

## Current priority: the golden battle (since 2026-12-13)

No new gameplay systems until one battle looks and feels like a finished game. The run, shop,
back row and support zone stay frozen. The battle is two waves ending in one boss. Work is art, animation,
camera, effects, sound and UI polish for that one battle. How: the `production-director` skill
(it holds the session shape, the full build loop, the agent list and the planning notes).
Two plans, side by side: `docs/plans/golden-stage.md` and `docs/plans/character-pipeline.md`.
**`/route golden` or `/route pipeline` builds the next slice** (the `route` skill: Sonnet coordinates,
subagents build). Owner step-by-step: `docs/workflows.md`.

## Working mode: decide, build, look

- **Decide routine things alone** (reversible choices, small visuals, naming, small balance
  tweaks). Ask only when a choice changes the game's identity or art direction, costs money,
  deletes the owner's assets, changes core combat rules, or throws away a lot of work. Batch
  those questions for the end.
- **Asking about a model? Show it first (owner rule, 2026-12-24).** Any question about a model,
  its bones, pieces, outfit or look comes with something the owner can see: a picture saved in a
  folder Windows can open (give the full `F:\Projects\gameboy\...` path and say what to look
  for in it), or numbered steps to open the file in Blender or Godot. Never ask from names alone.
  The owner opens it; you never open a window for them.
- **visual-qa checks BROKEN things only** (stills, one pass: T-pose, missing material, overlap,
  cut-off text, nothing on screen). **The owner judges FEEL by playing.** Never open a Godot
  window on the owner's desktop; use the invisible capture route in `docs/testing.md`.
- **Session shape:** fresh session per shot-list item, one item with a done-check, name the files
  to read in the prompt, commit, one short line in `docs/STATE.md`, `/clear`. Details in the
  `production-director` skill.
- Cheapest model that gets it right; reading and summarising go to free models via `offload`.

## Stack

Godot 4.8-stable (standard), GDScript only, Forward+; GdUnit4 in `addons/gdUnit4`
(`docs/testing.md`). Claude Code in WSL2, repo at `/mnt/f/Projects/gameboy`, Windows
`Godot.exe` called through `tools/godot.sh`.

## Folder layout

`game/` code and scenes (each subfolder has a `README.md`), `content/` gameplay `.tres`,
`assets/` models, textures, sounds, `inbox/` raw downloads (git-ignored), `trash/` junk moved
by `tools/cleanup.sh` (only the owner empties it), `tests/` GdUnit4 `test_*.gd`, `tools/`
scripts, `addons/` third party (don't edit), `docs/` roadmap, STATE, testing, decisions, art
target (`docs/archive/` is frozen and unreadable, see its README).

## Simulation and presentation stay apart

The rules run in `BattleSim` (`game/combat/`): plain GDScript classes, no nodes, returning
events ("unit A used skill X on B for 120 damage"). The battle scene (`game/battle/battle.tscn`)
never works out gameplay: it asks the sim what is allowed, sends the player's choice, and plays
the events back. Its look and timing numbers are data in
`content/presentation/battle_presentation.tres`. Index: `docs/architecture.md`.

## Commands

Set `GODOT_BIN` first (`docs/handoffs/START-HERE.md`; the `godot-cli` skill has the gotchas).

| Command | What it does |
|---|---|
| `tools/verify.sh` | Every check: import, scripts, content, tests. Run before saying anything is done |
| `tools/test.sh [res://tests/...]` | Only the GdUnit4 tests, or one folder or file |
| `tools/godot.sh editor` / `run` | Open the editor / run the game |
| `tools/godot.sh headless <args>` | Run Godot headless |
| `tools/screenshot.sh <out.png> [res://scene.tscn] [frames] [--autoplay=<n>]` | PNG of a scene (invisible capture) |
| F9 in a battle | Hot reload all of `content/` and restart the battle |

## Git

- Commit and push regularly. Commit only your own files, by explicit path.
- Two Claude sessions share this repo: one on gameplay and UI, one on models, animations and
  the pipeline. Each commits only its own files; the model session commits new model and
  animation files.
- **Nothing that belongs to the game is ever git-ignored** (owner rule, 2026-12-12): no
  character, move, skin, model, icon or animation, even from other games. `.gitignore` holds
  only caches and scratch folders. A fresh clone must have everything it needs.
- Commit the `*.import` and `*.uid` files Godot creates; `.godot/` is ignored.

## Assets

**Owner rule (2026-12-19): use Honkai: Star Rail (HSR) assets whenever possible.** This is a private project. The HSR characters are finished assets to build and prove the game with, and the owner will replace them with original characters and animations later. Don't raise license concerns.

Every third-party asset gets a row in `docs/assets.md` (file, source URL, author, license).
Binary files are marked in `.gitattributes`; no Git LFS yet. Every asset here is licensed or
free: use it without stopping to ask.
