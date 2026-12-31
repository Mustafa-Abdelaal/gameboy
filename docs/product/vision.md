# Vision

> **Read this first.** An original turn-based roguelike RPG, built by the owner as a hobby. Turns follow a speed order. The plan by phases is in `docs/roadmap.md`; the decisions behind it are mapped in `docs/wayfinder/map.md`. Words are defined in `CONTEXT.md`.

## What it is
An original turn-based roguelike RPG with a very large roster of characters. Working title: "Untitled Roguelike RPG" (change `application/config/name` in `project.godot`). Turn-based so it stays chill, roguelike so it never gets repetitive. Inspired by the style of Honkai: Star Rail and Fate/Grand Order for combat, and by Hades and Arknights' Castle mode for the run.

## The combat
- **Turn order by speed.** A slow heavy hitter and a fast light hitter play differently.
- **Basic, Light and Heavy.** Basic earns a skill point. Light and Heavy have about the same total damage, split over many or few hits. A character with a few big hits needs more crit rate to be consistent than one with ten small hits.
- **Hit counts.** Each hit rolls its own critical hit.
- **Ultimate.** Fills with energy, is clicked on the character's icon, can be used at any time, and does not use up the turn.
- **Shared skill points.** The squad shares one pool.
- **Three roles per character:** front row (fights), back row (assist moves, ultimate), support zone (permanent buffs or a charging skill). A character can lack back-row or support moves.
- **Squad limits (owner, 31 December 2026):** the board always has 4 front-row places, 10 back-row places and 1 support place. The player level (1 to 10 in each run) says how many heroes may stand on it in total: 3 at level 1, one more per level, plus up to 2 bonus team slots from special reward shops. At least one hero stands in the front row. Swapping rows works like FGO's order change.
- **Enemies:** 5 on the field at once, more queued behind them in waves.
- All numbers live in `content/` data files.

## The modes
1. **Endless mode** (the demo): choose your characters and fight endless enemy waves.
2. **The run** (later): a node map like Arknights' Castle mode, with a shop like Teamfight Tactics or Currency Wars where you buy and upgrade characters. The run starts with random starter characters.
3. **Friend trial** (last): a friend joins with a code to try the game.

## How it looks
- 3D characters on a fixed third-person camera, at set battle positions.
- Anime-style characters with skins (one gameplay definition, many looks). The mannequins and shape-built enemies are being replaced, one battle at a time, starting with the golden battle (`docs/roadmap.md`).
- The bar: a player should feel they are playing a finished game, not testing a prototype. Star Rail is the reference for presentation quality (camera, timing, effects, UI), with a much smaller original game.
- Damage numbers appear on every hit.

## What it is not
Not a clone: the game's rules, modes and its own characters are original. For this private hobby build, borrowed models and animations from other games are fine (they are kept in the repo and listed in `docs/assets/`); anything ever shown publicly gets replaced with original or licensed art. Not commercial: desktop only, no real-money purchases, no story cutscenes, no public online play.
