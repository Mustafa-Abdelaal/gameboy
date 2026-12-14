# Research brief 27: Going original: making our own characters (art path, not licences)

> **Read this first.** One research task for a background agent. Question: What is the best low-cost workflow to produce our own original anime-style 3D characters later (concept to model to rig to toon skin), instead of borrowing models? Priority: **Medium**. Write the answer to `docs/research/results/27-original-characters-and-art-style.md`.

- Area: Art
- Status: not started
- Date written: 2026-12-14

## The question
What is the best low-cost workflow to produce our own original anime-style 3D characters later (concept to model to rig to toon skin), instead of borrowing models?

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
- Vision: borrowed models are fine for this private build; for anything shown publicly they must be replaced with original or licensed art (`docs/product/vision.md`, `docs/assets.md`). Roadmap phase 6: the owner's own models, art and sound.
- Existing tools: `character-pipeline` and `rig-humanoid` skills, `tools/make_character.sh` (data-only characters from stock moves), VRM and other free models from earlier research (`docs/wayfinder/research/01-free-models-and-animations.md`).

## Gaps we see
- No chosen original art direction or tool chain for modelling.
- No evaluation of character creators (VRoid Studio, Blender add-ons, Character Creator, MetaHuman style tools), or of AI concept and 3D tools for a consistent style.
- No plan for skins (alternate outfits) as data.

## What we need you to find out
1. Compare ways to make an original stylised humanoid with little modelling skill: VRoid Studio (export, licence, toon quality), Blender workflows (base meshes, sculpt, Rigify), Character Creator or similar, AI image-to-3D with clean-up, hiring a freelancer (typical price ranges).
2. How consistent can a **roster style** be with AI-assisted concept art (LoRAs, reference sheets) feeding a 3D workflow?
3. How to get a model into our pipeline with a toon shader, outline, face shadow and the standard humanoid bone map.
4. Skins as data: outfit swaps, colour variants, accessories, performance cost.
5. Recommendation, with a "first original character in 2 weeks" plan, plus the price of each step.

## Good places to start
Official docs and sites for each tool (VRoid, Blender, Rigify, character creators), creators' own tutorials, our `docs/pipeline/`.

## How to do this research (rules for the research agent)
1. Use **primary sources**: official docs, source code and issue trackers, release notes, the author's own repo, first-party talks and papers. Blogs and videos only as pointers to a primary source, and say so when you used one.
2. Every claim gets a source link. Mark each claim **verified** (you read the primary source), **reported** (a secondary source said so), or **guess**. Put the date you read it. Godot and tool versions move fast, so state the version each answer applies to, and check it against **Godot 4.8**.
3. Prefer things that run on this setup: **WSL2 Linux plus Windows `Godot.exe`**, GDScript, no paid subscription unless the saving is large. Give a price whenever a tool costs money.
4. Do **not** edit game code or content. Reading the repo is fine and expected. If you want to try something, do it in a scratch folder and say so.
5. Where options exist, give a table (option, what it gives us, cost, risk) and then **one recommendation with a reason**. Say what you would try first and how long it would take.
6. Write the result to `docs/research/results/27-original-characters-and-art-style.md`. Start it with a "Read this first" box of at most three lines (the answer, the confidence, the one next step). Then findings, then the recommendation, then a list of every source. Keep plain words; define each term the first time.
7. If something here is wrong or already solved in the repo, say so first. Do not research what we already have.
