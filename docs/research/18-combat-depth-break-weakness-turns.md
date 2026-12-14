# Research brief 18: Combat depth: weakness, break, turn manipulation and statuses

> **Read this first.** One research task for a background agent. Question: Which combat mechanics give the most depth per line of code for a turn-based roguelike like ours, for use after the golden battle is done? Priority: **Low**. Write the answer to `docs/research/results/18-combat-depth-break-weakness-turns.md`.

- Area: Design
- Status: not started
- Date written: 2026-12-14

## The question
Which combat mechanics give the most depth per line of code for a turn-based roguelike like ours, for use after the golden battle is done?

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
- Existing mechanics: speed turn order, shared skill points, energy and ultimates, shield layers and break (`CONTEXT.md`), five statuses (bleed, defense down, shield, attack up, taunt), row swaps and assist turns, support zone. ADR for turn order: `docs/adr/0001-speed-order-turns.md`. Simulation is plain GDScript in `game/combat/` (`BattleSim`).
- Frozen until phase E (`docs/roadmap.md`).

## Gaps we see
- No element or weakness types. No turn manipulation (advance, delay, extra turn). No counter or follow-up attacks. No team synergy rules.
- Unknown how our deterministic simulation (same seed, same battle) would carry extra systems.

## What we need you to find out
1. Compare HSR (toughness, weakness break, action advance and delay), Honkai Impact, Octopath (break and boost), Persona (weakness and one more), Into the Breach (positioning) and Slay the Spire (intent). What does each system force the player to do?
2. Pick the three systems with the best depth to complexity ratio for our rules, and describe each as data fields and simulation events.
3. Risks: how each affects readability, animation load (each new event needs presentation), and balance.
4. Notes on keeping the simulation deterministic and testable when adding such systems.

## Good places to start
Official game descriptions and designer talks, GDC postmortems.

## How to do this research (rules for the research agent)
1. Use **primary sources**: official docs, source code and issue trackers, release notes, the author's own repo, first-party talks and papers. Blogs and videos only as pointers to a primary source, and say so when you used one.
2. Every claim gets a source link. Mark each claim **verified** (you read the primary source), **reported** (a secondary source said so), or **guess**. Put the date you read it. Godot and tool versions move fast, so state the version each answer applies to, and check it against **Godot 4.8**.
3. Prefer things that run on this setup: **WSL2 Linux plus Windows `Godot.exe`**, GDScript, no paid subscription unless the saving is large. Give a price whenever a tool costs money.
4. Do **not** edit game code or content. Reading the repo is fine and expected. If you want to try something, do it in a scratch folder and say so.
5. Where options exist, give a table (option, what it gives us, cost, risk) and then **one recommendation with a reason**. Say what you would try first and how long it would take.
6. Write the result to `docs/research/results/18-combat-depth-break-weakness-turns.md`. Start it with a "Read this first" box of at most three lines (the answer, the confidence, the one next step). Then findings, then the recommendation, then a list of every source. Keep plain words; define each term the first time.
7. If something here is wrong or already solved in the repo, say so first. Do not research what we already have.
