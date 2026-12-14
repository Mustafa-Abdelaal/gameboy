# Research brief 23: Stages and arenas: real environments instead of a green field

> **Read this first.** One research task for a background agent. Question: How do we build a handful of attractive, swappable battle stages (obsidian arena first) cheaply, and which free assets fit? Priority: **Medium**. Write the answer to `docs/research/results/23-stage-and-environment-art.md`.

- Area: Art
- Status: not started
- Date written: 2026-12-14

## The question
How do we build a handful of attractive, swappable battle stages (obsidian arena first) cheaply, and which free assets fit?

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
- Six placeholder stages in `content/stages/` (marsh, ruins, cave, forest, ember wastes, boss arena) built by `game/battle/stage_builder.gd` at runtime. Roadmap plan: a stage scene with a lighting preset and a swappable backdrop (phase B and E).
- Target look: `docs/art/target.md` (dark obsidian arena, floor glow and reflections, light rings).

## Gaps we see
- Stage geometry is generic and the field is green.
- No backdrop system, no skybox or distant scenery, no floor material design, no lighting preset per stage.
- No answer on how to prove a stage swap needs zero code changes (phase E).

## What we need you to find out
1. How turn-based 3D games stage a battle (a small arena plus a painted or modelled backdrop, depth layering, fog, parallax). Examples with screenshots.
2. Procedural and cheap ways to build a stylised arena in Godot (CSG, GridMap, MultiMesh decoration, shader floors with grid and glow, HDRI skyboxes).
3. Free asset packs fitting our looks (Kenney, Quaternius, Poly Haven HDRIs, Sketchfab CC0), and AI tools for skybox and texture generation.
4. A stage definition schema as a resource: backdrop scene, lighting preset, floor material, fog, music, camera offsets.
5. Three stage concepts that cover the target look and the six placeholders' themes.

## Good places to start
Godot docs (Environment, GridMap, CSG, MultiMesh), Poly Haven, Kenney, official asset sites.

## How to do this research (rules for the research agent)
1. Use **primary sources**: official docs, source code and issue trackers, release notes, the author's own repo, first-party talks and papers. Blogs and videos only as pointers to a primary source, and say so when you used one.
2. Every claim gets a source link. Mark each claim **verified** (you read the primary source), **reported** (a secondary source said so), or **guess**. Put the date you read it. Godot and tool versions move fast, so state the version each answer applies to, and check it against **Godot 4.8**.
3. Prefer things that run on this setup: **WSL2 Linux plus Windows `Godot.exe`**, GDScript, no paid subscription unless the saving is large. Give a price whenever a tool costs money.
4. Do **not** edit game code or content. Reading the repo is fine and expected. If you want to try something, do it in a scratch folder and say so.
5. Where options exist, give a table (option, what it gives us, cost, risk) and then **one recommendation with a reason**. Say what you would try first and how long it would take.
6. Write the result to `docs/research/results/23-stage-and-environment-art.md`. Start it with a "Read this first" box of at most three lines (the answer, the confidence, the one next step). Then findings, then the recommendation, then a list of every source. Keep plain words; define each term the first time.
7. If something here is wrong or already solved in the repo, say so first. Do not research what we already have.
