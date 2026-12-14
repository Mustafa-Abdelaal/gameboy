# Research brief 19: The run: node map, shop, rewards and pacing

> **Read this first.** One research task for a background agent. Question: How do successful roguelike runs structure their map, shop and rewards, and what should our run (node map with shop, random starters, upgrade by duplicates) copy or avoid? Priority: **Low**. Write the answer to `docs/research/results/19-roguelike-run-and-economy.md`.

- Area: Design
- Status: not started
- Date written: 2026-12-14

## The question
How do successful roguelike runs structure their map, shop and rewards, and what should our run (node map with shop, random starters, upgrade by duplicates) copy or avoid?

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
- Built but never played by the owner (frozen): node map, hub and shops, rewards, saving, locked difficulties. Rules in `game/run/`, screens in `game/run_ui/`, numbers in `content/run/run.tres` and `content/meta/meta.tres`, smoke test `tools/smoke_run.sh`.
- The boss is the wall in short runs (47% win rate in the bot simulation). Phase 4 checklist: `docs/roadmap.md`.
- Account-wide progression was cut back (no currency or meta shop yet) on purpose.

## Gaps we see
- No design reasoning behind the node mix, prices, or reward curves.
- Unknown how Arknights' Integrated Strategies, Currency Wars (HSR mode), Teamfight Tactics and Slay the Spire handle shops, duplicate-upgrade and pacing.
- No analysis of run length vs session length.

## What we need you to find out
1. Compare map and shop structures: StS, Hades, Arknights IS, Currency Wars, TFT, Monster Train. What do they put on the map, how often is a choice meaningful?
2. How do they handle **economy** (gold per fight, price scales, interest, rerolls) and **star-up by duplicates**?
3. Pacing guidelines: nodes per run, run length in minutes, boss timing, difficulty ramp, and where players quit.
4. Meta progression options for later that avoid the "no global progression yet" decision: what small unlocks give most reward feeling.
5. A tuning approach using our bot simulation: what to measure and target (win rate by run length).

## Good places to start
GDC talks and postmortems, designers' own posts, the games' wikis where they quote data.

## How to do this research (rules for the research agent)
1. Use **primary sources**: official docs, source code and issue trackers, release notes, the author's own repo, first-party talks and papers. Blogs and videos only as pointers to a primary source, and say so when you used one.
2. Every claim gets a source link. Mark each claim **verified** (you read the primary source), **reported** (a secondary source said so), or **guess**. Put the date you read it. Godot and tool versions move fast, so state the version each answer applies to, and check it against **Godot 4.8**.
3. Prefer things that run on this setup: **WSL2 Linux plus Windows `Godot.exe`**, GDScript, no paid subscription unless the saving is large. Give a price whenever a tool costs money.
4. Do **not** edit game code or content. Reading the repo is fine and expected. If you want to try something, do it in a scratch folder and say so.
5. Where options exist, give a table (option, what it gives us, cost, risk) and then **one recommendation with a reason**. Say what you would try first and how long it would take.
6. Write the result to `docs/research/results/19-roguelike-run-and-economy.md`. Start it with a "Read this first" box of at most three lines (the answer, the confidence, the one next step). Then findings, then the recommendation, then a list of every source. Keep plain words; define each term the first time.
7. If something here is wrong or already solved in the repo, say so first. Do not research what we already have.
