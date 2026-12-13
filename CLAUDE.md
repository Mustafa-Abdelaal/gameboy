# Untitled Roguelike RPG

## The rule that matters most: every gameplay number lives in content/

Every gameplay number (stats, costs, multipliers, durations, speeds, the skill-point cap,
energy amounts, damage-formula constants) lives in data files under `content/`, never in a
`.gd` script. Changing the balance must never need a code edit.

- Data is Godot Custom Resources: a `.gd` class under `game/` that `extends Resource` with
  `@export` fields, and the actual values saved as text `.tres` files under `content/`.
- `.tres` files are typed, editable in the Godot Inspector, diff cleanly in git, and can point
  at scenes and textures. Why not JSON: `docs/decisions/002-data-in-resources.md`.
- A number in code is only fine when it is not gameplay: UI spacing, frame counts for tools,
  array indexes. If you are unsure, it goes in content/.
- `tools/validate_content.gd` checks the data. When you add a resource type, add its checks there.

## What the game is

The owner's own original turn-based roguelike RPG, built to learn game development.
Combat is inspired by the style of Honkai: Star Rail: turn order from each character's speed,
a basic / light / heavy attack and an ultimate per front-row character (moves have hit counts),
a skill-point pool shared by the squad, and energy that fills up to unlock the ultimate. Every
character can also have a back-row assist and a support-zone skill. Around the fights sits a
roguelike run: a node map with a shop where characters are bought and upgraded (planned, the
owner designs the details). The glossary is `CONTEXT.md`; the plan is `docs/roadmap.md` and
`docs/wayfinder/map.md`.

It is NOT a clone of any game, but inspired by many. Working title "Untitled Roguelike RPG" (set in `project.godot`).

Look: 3D anime-style characters on a fixed camera, standing at set battle positions, with a
skins system (one gameplay definition per character, many looks). The mannequins and
shape-built enemies are being replaced, starting with the golden battle below.

Vision: `docs/product/vision.md`. Milestones and status: `docs/roadmap.md`.

## Current priority: the golden battle (since 2026-12-13)

The systems are far ahead of the look. Until one battle looks and feels like a finished game,
**no new gameplay systems**: the run, shop, back row and support zone stay frozen as they are.
Work goes into art, animation, camera, effects, sound and UI polish for that one battle.
How to run that work: the `production-director` skill. Plan and status: top of `docs/roadmap.md`.
The owner's step-by-step for both workflows (a new character, and game work): `docs/workflows.md`.

## Working mode: decide, build, look

There are no learning guardrails: Claude does every step itself, first-time tasks included.

- **Decide routine things alone.** Don't stop to ask about reversible implementation
  choices, minor visual or UI choices, naming, small balance tweaks, or anything the docs
  already settle. Pick the option that best fits the vision and art direction, write it in
  the handoff (or a decision record if it's a real choice), and keep going. If the owner says
  "you decide" or "whatever", that settles it; don't ask again.
- **Ask only when** a choice changes the game's identity or art direction, costs money,
  deletes the owner's assets, changes the core combat rules, or would throw away a lot of
  existing work. Batch those questions for the end of the work, not the middle.
- **Visual changes need visual proof.** A change that alters what is on screen is not done
  until it was captured and reviewed by the `visual-qa` agent, and its P0 and P1 problems
  (broken or clearly unfinished) are fixed. Passing tests never overrule a failed visual
  review. Never open a Godot window on the owner's desktop while they work; use the
  invisible capture route in `docs/testing.md`, or batch screenshots at the end and warn
  the owner first if that route isn't set up yet.
- **Cheapest model that gets it right.** This is a hobby project. Haiku for finding things,
  running checks and pipeline chores; Sonnet (`implementer`, `visual-qa`) for building and
  judging looks; Opus (`implementer-hard`, `code-reviewer`) only where a wrong result would
  cost a lot of rework. Reading and summarising go to free models via `offload`.

## Stack

- Godot 4.8-stable, standard build (not .NET), GDScript only, Forward+ renderer.
- Tests: GdUnit4 6.2.3, vendored in `addons/gdUnit4` (see `docs/testing.md`).
- Developed on Windows 10: Claude Code in WSL2 Ubuntu, repo at `/mnt/f/Projects/gameboy`
  (the GitHub repo is named `gameboy`),
  Godot is the Windows `Godot.exe` called from WSL through `tools/godot.sh`.
  The owner's global `windows-wsl` skill covers WSL paths and calling `.exe` files.

## Folder layout

| Folder | What goes in it |
|---|---|
| `game/` | All code and scenes. `main/` menu, `battle/` battle scene, `boot/` startup helpers |
| `content/` | Gameplay data as `.tres` files (characters, skills, enemies, tuning) |
| `assets/` | Models, textures, sounds, fonts (create it when the first asset arrives) |
| `inbox/` | Originals and raw downloads (source models, Mixamo files, dance packs). Git-ignored, hidden from Godot. Drop new downloads here |
| `trash/` | Junk moved out of `assets/` by `tools/cleanup.sh`, by date. Git-ignored. Only the owner empties it |
| `tests/` | GdUnit4 tests, files named `test_*.gd` |
| `tools/` | Shell scripts and headless check scripts |
| `addons/` | Third-party Godot add-ons (GdUnit4). Don't edit them |
| `docs/` | Vision, roadmap, architecture, testing, decisions, asset list, handoffs |

## Simulation and presentation stay apart

The rules run in `BattleSim` (`game/combat/`), plain GDScript classes with no nodes, which
return events such as "unit A used skill X on B for 120 damage". The battle scene
(`game/battle/battle.tscn`) never works out gameplay: it asks the sim what is allowed, sends
the player's choice, and plays the returned events back one at a time (lunges, flashes,
damage numbers, HP bars). Its look and timing numbers (positions, camera, tween times, colors)
are data too, in `content/presentation/battle_presentation.tres`. So the rules are tested
headless in milliseconds, and visuals change without touching the rules. Details:
`docs/architecture.md`.

## Commands

Set `GODOT_BIN` first (see `docs/handoffs/START-HERE.md`). The `godot-cli` skill in
`.claude/skills/` has the details and the gotchas.

| Command | What it does |
|---|---|
| `tools/verify.sh` | Every automated check: import, load all scripts and scenes, content check, tests. Run before saying anything is done |
| `tools/test.sh [res://tests/...]` | Only the GdUnit4 tests, or one folder or file |
| `tools/godot.sh editor` | Open the Godot editor on this project |
| `tools/godot.sh run` | Run the game |
| `tools/godot.sh headless <args>` | Run Godot headless with any args |
| `tools/screenshot.sh <out.png> [res://scene.tscn] [frames] [--autoplay=<n>]` | Save a PNG of a scene (needs a display). `--autoplay=<n>` makes the battle play n actions by itself first, fast |
| `tools/godot.sh run -- --autoplay=<n>` | Run the game; the battle plays its first n actions by itself (heroes use their first usable action on the first valid target) |
| F9 in a battle | Debug hot reload: re-reads every file in `content/` and restarts the battle with the new data ("Content reloaded" appears) |

## How to build a feature

1. Investigate: read the relevant docs and code first.
2. Plan, with acceptance criteria the owner can check. For anything the player sees, the
   criteria describe the look and feel, not only the behaviour.
3. Tests only for rules (the sim, content checks). Don't write tests for visuals.
4. Implement. Numbers go in `content/`, logic in plain classes, visuals in scenes.
5. Run `tools/verify.sh`. It must say `RESULT: PASSED`.
6. For visual changes, capture and review (the `visual-qa` agent), then fix its P0 and P1
   findings and review again, up to 3 rounds.
7. For risky changes only, get an independent review (the owner's global `code-reviewer`).
8. Fix the findings.
9. Update the docs: roadmap status, architecture if it changed, a decision record for real
   choices, and the handoff note in `docs/handoffs/`.

## Planning: wayfinder

Big design questions are decided on a map before any code is written. The map lives in
`docs/wayfinder/` (how it works: `docs/wayfinder/README.md`). Chart it with `/wayfinder`,
work its tickets one per session, then turn a cleared phase into a spec with `to-spec`.
Never invent design the owner hasn't decided (run structure, original characters, the
meaning of a skill or effect); raise it as a ticket instead. The planning skills in
`.claude/skills/` (`wayfinder`, `grilling`, `domain-modeling`, `research`, `prototype`,
`to-spec`, `to-tickets`, `handoff`) are unedited outside copies; don't edit them.

## Agents and skills

- The owner's global agents (`finder`, `researcher`, `implementer`, `implementer-hard`,
  `code-reviewer`, `test-runner`) come from their global setup. Don't copy them into this repo.
- This repo adds the `visual-qa` agent (the visual director: captures scenes and animation
  clips, compares them with the art direction, and can reject work that runs but looks bad),
  the `production-director` skill (how to take a player-facing piece from idea to finished),
  the `godot-cli` and `content-authoring` skills, the model and animation agents and skills,
  and the planning skills listed above.

## Assets

- Every third-party asset gets a row in `docs/assets.md`: file, source URL, author, license.
- Binary files are marked in `.gitattributes`. No Git LFS for now (a later decision, see roadmap).
- Every single asset in this game is either licensed or free so you can use it directly without 
  stopping and ask if it's legal or okay to use.

## Git

- Commit and push regularly
- **Nothing that belongs to the game is ever git-ignored** (owner rule, 2026-12-12): no character,
  move, skin, model, icon or animation, not even models taken from other games. `.gitignore`
  holds only caches and scratch folders. Never add a "local only, never commit" line for game
  content. A fresh clone must have everything it needs.
- Two Claude sessions share this repo: one on gameplay and UI, one on models, animations and
  the pipeline. Each commits only its own files; the model session commits the new model and
  animation files (they are untracked but no longer ignored).
- Commit the `*.import` and `*.uid` files Godot creates; `.godot/` is ignored.
