# Research brief 05: Build the effects in Godot: particles, trails, slash arcs, shockwaves

> **Read this first.** One research task for a background agent. Question: What is the best way to build HSR-quality attack effects (slash arcs, trails, impact bursts, shockwaves, floor rings, energy pillars) in Godot 4.8 cheaply and tuneably, and how should they be driven by data? Priority: **High**. Write the answer to `docs/research/results/05-rebuild-effects-in-godot.md`.

- Area: VFX
- Status: not started
- Date written: 2026-12-14

## The question
What is the best way to build HSR-quality attack effects (slash arcs, trails, impact bursts, shockwaves, floor rings, energy pillars) in Godot 4.8 cheaply and tuneably, and how should they be driven by data?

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
- Our current effects: `game/battle/effects_player.gd`, two shaders (`vfx_overlay.gdshader`, `vfx_trail.gdshader`, plus `vfx_bubble.gdshader`), values in `content/presentation/vfx.tres`. Cue events (contact, hit-stop, shake, vfx, sfx, camera) are fired by `game/battle/cue_player.gd` from timelines in `content/presentation/timelines/`.
- Welt has exported effect textures and meshes in `assets/effects/welt/` with a shopping list in `docs/art/welt-effects-ingredients.md`.
- Target loudness in `docs/art/target.md`: basic level 2 (crisp trails, cyan/gold sparks), heavy 3.5 (shockwaves, cyber-glyph rings, impact frame), ultimate 5 (light pillars, shattering barriers, bloom). Rule: effects peak behind or around the character and never hide poses.

## Gaps we see
- No reusable effect **library** (slash, burst, ring, pillar, trail). Each effect is one-off code.
- No decision on GPUParticles3D vs mesh-plus-shader effects vs `AnimationPlayer` driven meshes.
- Unknown tools: Godot VFX addons, VisualShader recipes, flipbook and distortion shader techniques, soft particles, depth fade in Forward+.
- No tuning of effects in the F10 panel yet.
- No test for "effect is visible but does not cover the pose".

## What we need you to find out
1. The best-practice stack for stylised combat VFX in Godot 4: which node types, which shader techniques (additive blend, dissolve, fresnel, UV scroll, flipbook, vertex displacement, distortion via screen texture), and known performance traps.
2. Existing open-source Godot VFX packs, addons and demo projects (name, licence, version, quality) worth copying from. Include "slash arc" and "sword trail" techniques (ribbon trail meshes, `Trail3D`-style addons).
3. How do HSR and Genshin build a slash arc, hit spark, shockwave ring and ultimate pillar (from the effect dumps and GDC / CEDEC talks)? Give recipes we can follow with our textures.
4. How to make effects **data-driven**: an effect resource (`.tres`) with layers (mesh or particles, texture, blend, colour over time, scale curve, duration, attach point) that the cue player spawns by name. Propose a schema.
5. How to match our colour rules (ice-white, gold, cyan, crimson) with one palette resource.
6. First three effects to build, with the ingredients they need.

## Good places to start
Godot docs (GPUParticles3D, ParticleProcessMaterial, shading language, VisualShader, compositor), GDC and CEDEC VFX talks on HSR / Genshin / Guilty Gear Strive, Godot VFX addon repos, our own `docs/art/welt-effects-ingredients.md`.

## How to do this research (rules for the research agent)
1. Use **primary sources**: official docs, source code and issue trackers, release notes, the author's own repo, first-party talks and papers. Blogs and videos only as pointers to a primary source, and say so when you used one.
2. Every claim gets a source link. Mark each claim **verified** (you read the primary source), **reported** (a secondary source said so), or **guess**. Put the date you read it. Godot and tool versions move fast, so state the version each answer applies to, and check it against **Godot 4.8**.
3. Prefer things that run on this setup: **WSL2 Linux plus Windows `Godot.exe`**, GDScript, no paid subscription unless the saving is large. Give a price whenever a tool costs money.
4. Do **not** edit game code or content. Reading the repo is fine and expected. If you want to try something, do it in a scratch folder and say so.
5. Where options exist, give a table (option, what it gives us, cost, risk) and then **one recommendation with a reason**. Say what you would try first and how long it would take.
6. Write the result to `docs/research/results/05-rebuild-effects-in-godot.md`. Start it with a "Read this first" box of at most three lines (the answer, the confidence, the one next step). Then findings, then the recommendation, then a list of every source. Keep plain words; define each term the first time.
7. If something here is wrong or already solved in the repo, say so first. Do not research what we already have.
