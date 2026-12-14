# Research brief 04: Import characters into Godot at higher quality and lower cost

> **Read this first.** One research task for a background agent. Question: What is the best way to bring a skinned, animated anime character into Godot 4.8 so it keeps every bone, blend shape and clip, imports quickly, and stays cheap to render? Priority: **High**. Write the answer to `docs/research/results/04-godot-import-quality-and-cost.md`.

- Area: Pipeline
- Status: done 2026-12-14 (result in `docs/research/results/04-godot-import-quality-and-cost.md`)
- Date written: 2026-12-14

## The question
What is the best way to bring a skinned, animated anime character into Godot 4.8 so it keeps every bone, blend shape and clip, imports quickly, and stays cheap to render?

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
- Chain today: game files, FBX plus Unity `.anim`, Blender-based converters (`tools/blender/`), glTF, Godot import, our `import_clip.gd` writes clips into a `*_imported.res` animation library, then a skin `.tres` wires it to a character (`pipeline.sh`, `pipeline/<id>/manifest.json`, `bonemap.json`). Read `docs/pipeline/README.md` and `docs/wayfinder/research/02-godot-model-and-animation-import.md` (an earlier research note).
- Characters in game: Welt, Archer, Mydei, Kiana, Alice, Gintoki, Kenshiro and others; six placeholder ones. Welt has 194 bones.
- Known quirks: our model renames humanoid bones (`Hips`, `LeftUpperArm`); the clip file uses HSR names, so a bone map is needed. Leave Godot "Fix Silhouette" off for Welt. A RESET clip and `deterministic = true` are used.

## Gaps we see
- Many manual steps. Each new character takes a long session even with the skill.
- Quality losses: 30 fps source, A-pose to T-pose correction, bone-roll differences, scale, and unknown loss in blend shapes.
- Cost: no check on triangle count, draw calls, bone count, shadow cost, or load time for 5 enemies plus 4 heroes on screen.
- We do not use Godot's own retarget tools (`SkeletonProfileHumanoid`, `BoneMap`, animation retargeting) consistently.
- `.res` animation libraries are big and slow to import (Welt clips are text-heavy).

## What we need you to find out
1. Compare import routes for Godot 4.8: glTF, FBX (the built-in importer via FBX2glTF / ufbx), `.blend` direct, VRM / MMD importers. For each: bones, blend shapes, animation sample rate, speed, known bugs.
2. How to use Godot's **BoneMap, SkeletonProfileHumanoid and retargeting** properly so one clip library works on many humanoids, including A-pose vs T-pose. What do Godot 4.3 to 4.8 release notes add?
3. How to reduce per-character cost without losing look: LOD, mesh merging, material count, bone-weight limits, animation compression, shadow settings. Give measured numbers where possible.
4. A **one-command import** design (manifest in, playable character out) and what a validation check should assert (bone count, clip list, scale, no T-pose, materials present).
5. Is it worth moving clip storage from text `.res` to binary or to separate glTF files for import speed?
6. A ranked "do first" list with time estimates.

## Good places to start
Godot docs and release notes (import, retargeting, SkeletonProfile, animation compression), Godot GitHub issues for glTF / FBX import, ufbx and FBX2glTF repos, glTF 2.0 spec.

## How to do this research (rules for the research agent)
1. Use **primary sources**: official docs, source code and issue trackers, release notes, the author's own repo, first-party talks and papers. Blogs and videos only as pointers to a primary source, and say so when you used one.
2. Every claim gets a source link. Mark each claim **verified** (you read the primary source), **reported** (a secondary source said so), or **guess**. Put the date you read it. Godot and tool versions move fast, so state the version each answer applies to, and check it against **Godot 4.8**.
3. Prefer things that run on this setup: **WSL2 Linux plus Windows `Godot.exe`**, GDScript, no paid subscription unless the saving is large. Give a price whenever a tool costs money.
4. Do **not** edit game code or content. Reading the repo is fine and expected. If you want to try something, do it in a scratch folder and say so.
5. Where options exist, give a table (option, what it gives us, cost, risk) and then **one recommendation with a reason**. Say what you would try first and how long it would take.
6. Write the result to `docs/research/results/04-godot-import-quality-and-cost.md`. Start it with a "Read this first" box of at most three lines (the answer, the confidence, the one next step). Then findings, then the recommendation, then a list of every source. Keep plain words; define each term the first time.
7. If something here is wrong or already solved in the repo, say so first. Do not research what we already have.
