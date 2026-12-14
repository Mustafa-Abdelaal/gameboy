# Research brief 20: Balance workflow: simulation, formulas and tuning by data

> **Read this first.** One research task for a background agent. Question: How should we use our simulation and data files to balance characters, enemies and runs at scale, and what do professional balance workflows look like? Priority: **Low**. Write the answer to `docs/research/results/20-balance-and-simulation.md`.

- Area: Design / Tools
- Status: not started
- Date written: 2026-12-14

## The question
How should we use our simulation and data files to balance characters, enemies and runs at scale, and what do professional balance workflows look like?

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
- Tools: `tools/balance_sim.sh` and `tools/balance_sim.gd` (bot battles), `tools/check_roster.gd`, `tools/check_run.gd`, `tools/check_boss.gd`, `tools/validate_content.gd`, `tools/check_magic_numbers.sh`. The simulation is deterministic (same seed, same battle). All numbers in `content/*.tres`; `content/balance/` holds damage-formula constants.
- Phase 4 balance is placeholder.

## Gaps we see
- The bot is simple; no coverage of strategy, no stats dashboard, no per-character win-rate table.
- No guidance on the damage formula (defense curve, crit scaling).
- Spreadsheet export or visual editing of the data is missing.

## What we need you to find out
1. Balance workflows in turn-based and roguelike games: simulation bots, win-rate bands, power curves, outlier detection. What to measure.
2. Better bot strategies (heuristic, Monte Carlo, simple search) and their cost in GDScript.
3. Damage-formula design (defense as ratio or subtraction, crit and scaling) with examples and pitfalls.
4. Data editing: CSV round trip with `.tres`, Godot inspector plugins for tables, a minimal dashboard.
5. A plan for a nightly balance report in `tools/`.

## Good places to start
GDC balance talks, designer blogs, Godot docs.

## How to do this research (rules for the research agent)
1. Use **primary sources**: official docs, source code and issue trackers, release notes, the author's own repo, first-party talks and papers. Blogs and videos only as pointers to a primary source, and say so when you used one.
2. Every claim gets a source link. Mark each claim **verified** (you read the primary source), **reported** (a secondary source said so), or **guess**. Put the date you read it. Godot and tool versions move fast, so state the version each answer applies to, and check it against **Godot 4.8**.
3. Prefer things that run on this setup: **WSL2 Linux plus Windows `Godot.exe`**, GDScript, no paid subscription unless the saving is large. Give a price whenever a tool costs money.
4. Do **not** edit game code or content. Reading the repo is fine and expected. If you want to try something, do it in a scratch folder and say so.
5. Where options exist, give a table (option, what it gives us, cost, risk) and then **one recommendation with a reason**. Say what you would try first and how long it would take.
6. Write the result to `docs/research/results/20-balance-and-simulation.md`. Start it with a "Read this first" box of at most three lines (the answer, the confidence, the one next step). Then findings, then the recommendation, then a list of every source. Keep plain words; define each term the first time.
7. If something here is wrong or already solved in the repo, say so first. Do not research what we already have.
