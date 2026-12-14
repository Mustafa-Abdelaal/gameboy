# Research brief 17: Power and skill design: kits, ultimates, archetypes and fantasy

> **Read this first.** One research task for a background agent. Question: How should we design a character kit (basic, light, heavy, ultimate, assist, support skill) so each hero has a clear identity, strong decisions and satisfying numbers? Priority: **Medium**. Write the answer to `docs/research/results/17-power-and-skill-design.md`.

- Area: Design
- Status: not started
- Date written: 2026-12-14

## The question
How should we design a character kit (basic, light, heavy, ultimate, assist, support skill) so each hero has a clear identity, strong decisions and satisfying numbers?

## The project in 10 lines (same in every brief)
- A private, original turn-based roguelike RPG built in **Godot 4.8 (GDScript only, Forward+)** by one owner who is learning. Combat is inspired by Honkai: Star Rail (HSR): speed turn order, basic / light / heavy attack, ultimate, shared skill points, energy. Around it sits a node-map run with a shop.
- Characters are 3D anime-style models on a fixed battle camera. Many are borrowed from HSR and exported from the owner's own game files (private hobby build, so licence worries are out of scope).
- **Current priority: the golden battle.** One battle must look and feel like a finished game before any new system gets built. The run, shop, back row and support zone are frozen. The work is art, animation, camera, effects, sound and UI polish. Plan: `docs/roadmap.md`. Current state: `docs/STATE.md`.
- Look target (the owner's words): dark obsidian arena, ice-white / steel-blue rim light, gold and crimson accents, crisp holographic effects, sleek angled HUD, Naruto-Storm-style impact frames, HSR-style ultimate cut-ins. Full text: `docs/art/target.md`.
- **Rule: every gameplay number lives in `content/*.tres` files, never in code.** Simulation (`game/combat/`, `BattleSim`, plain classes, same seed gives the same battle) is kept apart from presentation (`game/battle/`, plays events back).
- Tooling: Claude Code in WSL2, repo at `/mnt/f/Projects/gameboy`, Windows `Godot.exe` called through `tools/godot.sh`. Tests are GdUnit4. Visual checks use an invisible capture route (`tools/screenshot.sh`, `docs/testing.md`), never a window on the owner's desktop.
- The owner judges *feel* by playing. AI checks only for *broken* things (T-pose, missing material, cut-off text).
- Glossary of game words: `CONTEXT.md`. Vision: `docs/product/vision.md`. Architecture index: `docs/architecture.md`.

## What we have today
- Rules (`CONTEXT.md`, `docs/product/vision.md`): basic earns a skill point; light and heavy have about the same total damage split over different hit counts (many small hits vs few big ones, so crit rate matters differently); ultimate costs energy, can be used any time and does not take the turn; back-row assist moves; support-zone permanent buffs or charging skills; weapons with signature moves.
- Data: `content/characters/`, `content/moves/`, `content/move_templates/` (stock moves with random multipliers, baked once), `content/statuses/`, `content/weapons/`, `tools/make_character.sh`. The numbers are placeholders.
- 14 characters exist, six are test or placeholder (vexa, garrow, zephyra, orrin, and so on).

## Gaps we see
- No design framework: kits are made from templates, not from identity.
- Unknown: how much variety our current effect set (damage, heal, statuses) can express, and which new effect types would unlock the best kits.
- No guide for **numbers**: how much stronger an ultimate should be, how energy, speed and crit trade off.
- The frozen systems (back row, support) have placeholder skills.

## What we need you to find out
1. Kit design principles from HSR, Genshin, FGO, Arknights, Slay the Spire and Hades: role, resource loop, one signature mechanic per hero, how kits cross-synergise.
2. A taxonomy of **power types** (single target burst, AoE, DoT, buffer, debuffer, shielder, healer, summoner, counter, speed manipulator) and how each expresses in our data fields.
3. Ultimate design: scaling, cost, "feel" cinematics vs power, how to avoid dominant ultimates.
4. Numbers: published HSR damage formula and its stat interactions (attack, crit, speed, break), typical multiplier ranges per move type, and how to pick starting numbers we can tune.
5. A list of **new effect types** (a handful) that would unlock the most variety for the least code, ranked.
6. Six sample character kits (names and mechanics only, no art) that test our rules, written as `.tres` field lists.

## Good places to start
Official game guides and wikis where they quote the game's own data, GDC talks and designer blog posts (Hades, Slay the Spire), the HSR damage formula as documented by the community with sources.

## How to do this research (rules for the research agent)
1. Use **primary sources**: official docs, source code and issue trackers, release notes, the author's own repo, first-party talks and papers. Blogs and videos only as pointers to a primary source, and say so when you used one.
2. Every claim gets a source link. Mark each claim **verified** (you read the primary source), **reported** (a secondary source said so), or **guess**. Put the date you read it. Godot and tool versions move fast, so state the version each answer applies to, and check it against **Godot 4.8**.
3. Prefer things that run on this setup: **WSL2 Linux plus Windows `Godot.exe`**, GDScript, no paid subscription unless the saving is large. Give a price whenever a tool costs money.
4. Do **not** edit game code or content. Reading the repo is fine and expected. If you want to try something, do it in a scratch folder and say so.
5. Where options exist, give a table (option, what it gives us, cost, risk) and then **one recommendation with a reason**. Say what you would try first and how long it would take.
6. Write the result to `docs/research/results/17-power-and-skill-design.md`. Start it with a "Read this first" box of at most three lines (the answer, the confidence, the one next step). Then findings, then the recommendation, then a list of every source. Keep plain words; define each term the first time.
7. If something here is wrong or already solved in the repo, say so first. Do not research what we already have.
