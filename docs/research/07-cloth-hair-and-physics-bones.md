# Research brief 07: Cloth, hair, belts and coat tails that move naturally

> **Read this first.** One research task for a background agent. Question: What is the best way in Godot 4.8 to simulate secondary motion (coats, hair, skirts, belts, ribbons) on imported anime rigs, and how do we tune it by data? Priority: **Medium**. Write the answer to `docs/research/results/07-cloth-hair-and-physics-bones.md`.

- Area: Animation
- Status: not started
- Date written: 2026-12-14

## The question
What is the best way in Godot 4.8 to simulate secondary motion (coats, hair, skirts, belts, ribbons) on imported anime rigs, and how do we tune it by data?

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
- We have a spring-bone resource type (`SkirtPhysicsData`) used by `content/presentation/welt_cloth.tres` (Welt's coat tails) and `lasignora_skirt.tres`, linked from a skin as `skirt_physics`. Code lives under `game/battle/` and `game/content_types/`.
- Source clips key chains like `ClothBack1..4_JNT` as baked physics poses, so we exclude them (manifest `exclude_bones`) and simulate at runtime.
- Welt's pose-only sheet renders do not simulate, so we judge the result only in the running battle.

## Gaps we see
- Not judged under real physics yet.
- No collision with the body, no wind, no reaction to hit-stop or time slowdown (our battle clock changes time scale).
- Hair strands and chest / belt bones are not simulated.
- We do not know how Godot 4.x's built-in `SpringBoneSimulator3D` (if present in 4.8) or addons compare with ours.

## What we need you to find out
1. What Godot 4.8 offers natively for spring bones, jiggle, and cloth (`SpringBoneSimulator3D`, `PhysicalBoneSimulator3D`, `SoftBody3D`). Honest limits.
2. Open-source spring-bone addons (for example for VRM) and how they behave with hit-stop and slow motion.
3. How HSR / Genshin handle character secondary motion (dynamic bones, baked physics in clips) and how to blend simulation with keyed motion.
4. Collision with body and cane, gravity, wind, damping. Typical parameter ranges for coats vs hair vs skirts.
5. How to make simulation deterministic and pause cleanly during hit-stop.
6. Recommendation: keep our own resource or switch, and the setup steps.

## Good places to start
Godot class reference and release notes, VRM spring bone spec, repos of Godot spring-bone addons, our own `welt_cloth.tres` and the code that reads it.

## How to do this research (rules for the research agent)
1. Use **primary sources**: official docs, source code and issue trackers, release notes, the author's own repo, first-party talks and papers. Blogs and videos only as pointers to a primary source, and say so when you used one.
2. Every claim gets a source link. Mark each claim **verified** (you read the primary source), **reported** (a secondary source said so), or **guess**. Put the date you read it. Godot and tool versions move fast, so state the version each answer applies to, and check it against **Godot 4.8**.
3. Prefer things that run on this setup: **WSL2 Linux plus Windows `Godot.exe`**, GDScript, no paid subscription unless the saving is large. Give a price whenever a tool costs money.
4. Do **not** edit game code or content. Reading the repo is fine and expected. If you want to try something, do it in a scratch folder and say so.
5. Where options exist, give a table (option, what it gives us, cost, risk) and then **one recommendation with a reason**. Say what you would try first and how long it would take.
6. Write the result to `docs/research/results/07-cloth-hair-and-physics-bones.md`. Start it with a "Read this first" box of at most three lines (the answer, the confidence, the one next step). Then findings, then the recommendation, then a list of every source. Keep plain words; define each term the first time.
7. If something here is wrong or already solved in the repo, say so first. Do not research what we already have.
