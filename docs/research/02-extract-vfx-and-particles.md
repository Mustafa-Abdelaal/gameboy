# Research brief 02: Get the full visual effects (VFX) out of the game, including particle numbers

> **Read this first.** One research task for a background agent. Question: How can we recover **complete** Unity particle effects (emission rates, curves, shaders, material settings, timelines) from HSR bundles, not just the textures and meshes? Priority: **High**. Write the answer to `docs/research/results/02-extract-vfx-and-particles.md`.

- Area: Pipeline / VFX
- Status: not started
- Date written: 2026-12-14

## The question
How can we recover **complete** Unity particle effects (emission rates, curves, shaders, material settings, timelines) from HSR bundles, not just the textures and meshes?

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
- Step 1 done: 76 effect prefabs for Welt dumped; list with textures, meshes, blend modes and the particle numbers we could read is in `docs/art/welt-effects-ingredients.md`.
- Step 2 done: textures exported as PNG and meshes as OBJ then packed into FBX (`tools/hsr/export_welt_effects.py`, `objs_to_fbx.py`; output in `assets/effects/welt/`). Helper notes: `tools/hsr/README.md`.
- Step 3 (rebuild in Godot) has not been done. Our own effects today are hand made: `game/battle/effects_player.gd`, `vfx_overlay.gdshader`, `vfx_trail.gdshader`, `content/presentation/vfx.tres`.

## Gaps we see
- **Emission counts and rates, particle curves and sub-emitters could not be read** by the tool. Shader names are lost (shown as `sh12345`). We only know "additive" or "alpha" blend.
- One bundle block (`69ed5fc9b2b6961bd0e25397d9f86353.block`) cannot be read: 14 textures and 7 meshes are missing.
- No data on how effects are **timed** against the animation (which frame spawns what, attach points, camera-facing rules).
- Nobody has checked whether the effects are Unity ParticleSystem, VFX Graph, or custom mesh animation. That decides how hard step 3 is.

## What we need you to find out
1. Which tools expose the full serialized `ParticleSystem` component (all modules: emission, shape, velocity over lifetime, color over lifetime, size curves, noise, sub-emitters, renderer)? Does AssetRipper do it? Does a newer AnimeStudio build? Is there a way to dump the raw serialized fields (a TypeTree dump) and decode them ourselves?
2. How do people recover HSR / Genshin **shaders** (names, source, properties) so effect materials can be remade? What do HSR's effect shaders do (dissolve, distortion, fresnel, soft particles, flipbook)?
3. Fix or work around the unreadable block (shader parsing loop and 8 GB memory). Is there a flag, a newer build, or a way to skip shaders?
4. Best practice for **rebuilding** Unity effects in Godot 4: what maps to `GPUParticles3D`, `CPUParticles3D`, `MeshInstance3D` with a shader, `AnimationPlayer` tracks, or `VisualShader`? Are there converters or importers for Unity particles to Godot?
5. For the effects we cannot read exactly, what is a defensible way to **reconstruct** them from video frames or from a few reference numbers, and how do others match "look" quickly?
6. A concrete plan for Welt's basic attack effect as the first full rebuild, with time estimate.

## Good places to start
AnimeStudio and AssetRipper source, Unity manual (ParticleSystem modules, Shuriken serialization), Godot docs (GPUParticles3D, ParticleProcessMaterial, shaders), HSR effect-prefab dumps already in `C:\Users\Mustafa\Downloads\hsr\welt\effects_dump\`.

## How to do this research (rules for the research agent)
1. Use **primary sources**: official docs, source code and issue trackers, release notes, the author's own repo, first-party talks and papers. Blogs and videos only as pointers to a primary source, and say so when you used one.
2. Every claim gets a source link. Mark each claim **verified** (you read the primary source), **reported** (a secondary source said so), or **guess**. Put the date you read it. Godot and tool versions move fast, so state the version each answer applies to, and check it against **Godot 4.8**.
3. Prefer things that run on this setup: **WSL2 Linux plus Windows `Godot.exe`**, GDScript, no paid subscription unless the saving is large. Give a price whenever a tool costs money.
4. Do **not** edit game code or content. Reading the repo is fine and expected. If you want to try something, do it in a scratch folder and say so.
5. Where options exist, give a table (option, what it gives us, cost, risk) and then **one recommendation with a reason**. Say what you would try first and how long it would take.
6. Write the result to `docs/research/results/02-extract-vfx-and-particles.md`. Start it with a "Read this first" box of at most three lines (the answer, the confidence, the one next step). Then findings, then the recommendation, then a list of every source. Keep plain words; define each term the first time.
7. If something here is wrong or already solved in the repo, say so first. Do not research what we already have.
