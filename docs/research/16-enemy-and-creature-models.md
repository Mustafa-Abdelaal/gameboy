# Research brief 16: Enemy and creature models: where to get good ones, and AI 3D generation

> **Read this first.** One research task for a background agent. Question: How do we get good-looking, rigged, animated enemies and bosses at low cost, including HSR enemies from the game files and AI-generated 3D models? Priority: **High**. Write the answer to `docs/research/results/16-enemy-and-creature-models.md`.

- Area: Art sourcing
- Status: not started
- Date written: 2026-12-14

## The question
How do we get good-looking, rigged, animated enemies and bosses at low cost, including HSR enemies from the game files and AI-generated 3D models?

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
- Current enemy models are shape-built placeholders and a few stock models (`assets/enemies/`). Real HSR enemies exist in the game files but we have not exported any. Pipeline for characters: `docs/pipeline/README.md`; model onboarder agent and `character-pipeline` skill (rigs a static model and gives it 9 stock animations).
- Earlier research: `docs/wayfinder/research/01-free-models-and-animations.md`.

## Gaps we see
- No real enemy roster art. This is the largest visual gap in the golden battle.
- Unknown: how HSR enemies are organised in the files (monster ids, models, skills, clips) and whether the same export route works.
- Unknown: AI image-to-3D and text-to-3D quality for rigged stylised monsters (mesh quality, topology, texturing, rig).
- No set of non-humanoid rigs (quadruped, blob, flying) in the pipeline.

## What we need you to find out
1. How to find and export HSR **monster and boss models and clips** with our current tooling (naming, `monster_*` containers, `Ani_*` sets), and an example list of ten good candidates fitting a "marsh, ruins, cave" theme, plus bosses.
2. AI 3D generation as of now (Meshy, Tripo, Rodin, Hunyuan3D, Trellis, others): input, output topology and texture quality, rigging, price, free tiers, local options. What is usable for enemies that need a toon look?
3. Auto-rigging for non-humanoids (Mixamo does humanoid only): Blender Rigify, AccuRIG, Mesh2Motion, Anything World, others.
4. Free monster model packs (Quaternius, Kenney, Sketchfab CC0, itch.io): quality and style fit for anime look, and how to restyle them with our toon shader.
5. A decision table (cost, time per enemy, quality) and a recommended workflow for ten enemies.
6. Animation sets for creatures: where to get attack, hit, die clips.

## Good places to start
Official sites and docs for each AI and rigging tool, Sketchfab and Quaternius pages, AnimeStudio filters, our `assets/enemies/` folder.

## How to do this research (rules for the research agent)
1. Use **primary sources**: official docs, source code and issue trackers, release notes, the author's own repo, first-party talks and papers. Blogs and videos only as pointers to a primary source, and say so when you used one.
2. Every claim gets a source link. Mark each claim **verified** (you read the primary source), **reported** (a secondary source said so), or **guess**. Put the date you read it. Godot and tool versions move fast, so state the version each answer applies to, and check it against **Godot 4.8**.
3. Prefer things that run on this setup: **WSL2 Linux plus Windows `Godot.exe`**, GDScript, no paid subscription unless the saving is large. Give a price whenever a tool costs money.
4. Do **not** edit game code or content. Reading the repo is fine and expected. If you want to try something, do it in a scratch folder and say so.
5. Where options exist, give a table (option, what it gives us, cost, risk) and then **one recommendation with a reason**. Say what you would try first and how long it would take.
6. Write the result to `docs/research/results/16-enemy-and-creature-models.md`. Start it with a "Read this first" box of at most three lines (the answer, the confidence, the one next step). Then findings, then the recommendation, then a list of every source. Keep plain words; define each term the first time.
7. If something here is wrong or already solved in the repo, say so first. Do not research what we already have.
