# Research brief 15: Enemy design: types, readability, telegraphs and weaknesses

> **Read this first.** One research task for a background agent. Question: What makes enemies in a turn-based roguelike readable, varied and fun, and what set of enemy archetypes should we build for the golden battle and the run? Priority: **Medium**. Write the answer to `docs/research/results/15-enemy-design.md`.

- Area: Design
- Status: not started
- Date written: 2026-12-14

## The question
What makes enemies in a turn-based roguelike readable, varied and fun, and what set of enemy archetypes should we build for the golden battle and the run?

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
- Enemies in `content/enemies/`: training dummy, Hollow Sentinel, Mire Gnawer, Marsh Brute, Bog Spitter, Time Eater, boss Hollow Tyrant (telegraph aura and marker, break meter, phase cinematic, summons). Moves in `content/moves/`. Enemy AI in `game/combat/`. The enemy models are shape-built, not real art (`content/skins/*_default.tres`).
- Mechanics that exist: shield layers and a break state, taunt, bleed and other statuses, five enemies on the field plus a queue. Glossary in `CONTEXT.md`.
- Balance of the boss: 47% win rate in the bot sim (`tools/balance_sim.sh`). Enemy numbers are placeholders in `content/`.

## Gaps we see
- No design theory behind the roster: no archetypes, no counters, no per-wave variety.
- Telegraphing and readability rules are guesses.
- Enemy visuals are the weakest part of the golden battle.
- No elite or mini-boss patterns; no enemy that interacts with positions or statuses in interesting ways.

## What we need you to find out
1. Enemy archetype catalogues from HSR, Slay the Spire, Darkest Dungeon, Octopath, Arknights, Persona and Into the Breach: grunt, tank, glass cannon, healer, summoner, debuffer, assassin, boss. What each teaches the player.
2. Telegraph and readability rules: how games show the next enemy action (intent icons, aura, markers) and how many things a player can track at once.
3. Weakness and break systems compared (HSR toughness, Octopath shields, Pokemon types, StS block): which fit our shield-layer system and how to extend it without new code complexity.
4. Wave and encounter design for short roguelike runs: composition, pacing, elites, bosses, gauntlets.
5. Enemy **visual** design guidance: silhouette, colour coding by role, animation set per enemy (idle, attack, hit, death), and what the minimum set is.
6. A first roster proposal: 8 enemies with role, one gimmick each and how to express them as `.tres` data using our current mechanics. Flag anything that would need a new mechanic.

## Good places to start
GDC talks and postmortems (Slay the Spire, Into the Breach, Darkest Dungeon), HSR enemy and weakness documentation from the game itself, game design books by primary authors.

## How to do this research (rules for the research agent)
1. Use **primary sources**: official docs, source code and issue trackers, release notes, the author's own repo, first-party talks and papers. Blogs and videos only as pointers to a primary source, and say so when you used one.
2. Every claim gets a source link. Mark each claim **verified** (you read the primary source), **reported** (a secondary source said so), or **guess**. Put the date you read it. Godot and tool versions move fast, so state the version each answer applies to, and check it against **Godot 4.8**.
3. Prefer things that run on this setup: **WSL2 Linux plus Windows `Godot.exe`**, GDScript, no paid subscription unless the saving is large. Give a price whenever a tool costs money.
4. Do **not** edit game code or content. Reading the repo is fine and expected. If you want to try something, do it in a scratch folder and say so.
5. Where options exist, give a table (option, what it gives us, cost, risk) and then **one recommendation with a reason**. Say what you would try first and how long it would take.
6. Write the result to `docs/research/results/15-enemy-design.md`. Start it with a "Read this first" box of at most three lines (the answer, the confidence, the one next step). Then findings, then the recommendation, then a list of every source. Keep plain words; define each term the first time.
7. If something here is wrong or already solved in the repo, say so first. Do not research what we already have.
