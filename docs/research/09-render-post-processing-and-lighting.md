# Research brief 09: Post-processing and lighting for the obsidian arena look

> **Read this first.** One research task for a background agent. Question: Which Godot 4.8 render settings, post-processing and lighting setups give a crisp dark arena with rim-lit characters, bloom, and dramatic ultimate dimming, at stable frame rate? Priority: **High**. Write the answer to `docs/research/results/09-render-post-processing-and-lighting.md`.

- Area: Rendering
- Status: not started
- Date written: 2026-12-14

## The question
Which Godot 4.8 render settings, post-processing and lighting setups give a crisp dark arena with rim-lit characters, bloom, and dramatic ultimate dimming, at stable frame rate?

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
- Target look: `docs/art/target.md` (obsidian arena, ice-white rim, gold and crimson accents, floor reflections, ultimate dims the arena and spotlights the actor).
- Stages: six placeholder environments in `content/stages/`, built by `game/battle/stage_builder.gd`. Environment settings are data in `content/stages/` and `content/presentation/`. The green field is a known weak spot.
- Forward+ renderer, Godot 4.8. A Master Duel and HSR style reference set is in `docs/art/reference/`.

## Gaps we see
- No decision on tonemapper, glow / bloom settings, SSAO / SSIL, SDFGI vs baked lighting, volumetric fog, reflections for the floor, or anti-aliasing.
- No rim-light technique (light-based vs shader-based).
- Ultimate dimming is not done as a lighting preset.
- No performance budget (target hardware unknown, check with the owner's PC).

## What we need you to find out
1. A recipe list for "dark stylised arena" in Godot 4.8: Environment, tonemap (AgX, Filmic, ACES), glow with HDR threshold, color grading (LUT via `Environment.adjustment`), SSAO / SSIL, SSR for a glossy floor, volumetric fog and light shafts. Each with measured or documented cost.
2. Rim and key lighting for characters: a directional rim light per character vs a shader fresnel term. Which looks right for anime shading.
3. Lighting presets as data (`.tres`) that can be swapped per stage and per ultimate, including blending between presets over time (dimming, spotlight beam).
4. Anti-aliasing and thin-line quality for hair and outlines (MSAA, TAA, FXAA, SMAA, resolution scale).
5. Compositor effects (post-process in 4.3+): vignette, chromatic aberration, radial blur, speed-line overlay, impact-frame inversion. Which exist as addons or samples.
6. A budget table: effect, frame cost, gain. And a first preset to try for the "Obsidian Duel Stage".

## Good places to start
Godot docs (Environment, Compositor, rendering, lighting), Godot release notes 4.3 to 4.8, performance articles from Godot contributors, our reference stills in `docs/art/reference/`.

## How to do this research (rules for the research agent)
1. Use **primary sources**: official docs, source code and issue trackers, release notes, the author's own repo, first-party talks and papers. Blogs and videos only as pointers to a primary source, and say so when you used one.
2. Every claim gets a source link. Mark each claim **verified** (you read the primary source), **reported** (a secondary source said so), or **guess**. Put the date you read it. Godot and tool versions move fast, so state the version each answer applies to, and check it against **Godot 4.8**.
3. Prefer things that run on this setup: **WSL2 Linux plus Windows `Godot.exe`**, GDScript, no paid subscription unless the saving is large. Give a price whenever a tool costs money.
4. Do **not** edit game code or content. Reading the repo is fine and expected. If you want to try something, do it in a scratch folder and say so.
5. Where options exist, give a table (option, what it gives us, cost, risk) and then **one recommendation with a reason**. Say what you would try first and how long it would take.
6. Write the result to `docs/research/results/09-render-post-processing-and-lighting.md`. Start it with a "Read this first" box of at most three lines (the answer, the confidence, the one next step). Then findings, then the recommendation, then a list of every source. Keep plain words; define each term the first time.
7. If something here is wrong or already solved in the repo, say so first. Do not research what we already have.
