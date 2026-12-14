# Research brief 01: Get full models and animations out of the game files, faster and with nothing lost

> **Read this first.** One research task for a background agent. Question: Is there a better, faster or more complete way than our current AnimeStudio route to extract HSR character models, skeletons, face rigs and animation clips, and what do we lose today? Priority: **High**. Write the answer to `docs/research/results/01-extract-models-and-animations.md`.

- Area: Pipeline
- Status: done 2026-12-14 (result in `docs/research/results/01-extract-models-and-animations.md`)
- Date written: 2026-12-14

## The question
Is there a better, faster or more complete way than our current AnimeStudio route to extract HSR character models, skeletons, face rigs and animation clips, and what do we lose today?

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
- Tool: `AnimeStudio.CLI.exe` (net10 build `76234e9`) driven by the `hsr-export` skill (`~/.claude/skills/hsr-export/hsr_export.py`). It reads a 2 GB asset map (`hsr_map.map`) and pulls exact game bundle blocks. Export of one character takes about 90 seconds after a 70 second first scan.
- Output per character: model FBX, textures (colour, lightmap, ramp, material LUT), animation clips as Unity text `.anim` files (10 to 100 MB each), weapon model.
- Then `tools/anim/port_pack.py` and `unity_anim_to_glb.py` convert clips to glTF at **30 fps** (we later forced 60 fps), and `tools/anim/import_clip.gd` copies them onto our skeleton. Welt has **194 bones and 83 clips** (22 battle `Ani_*` clips, 61 story `Adv_Ani_*` clips that we dropped).
- Journey logs of what went wrong and was fixed: `docs/pipeline/welt-journey.md`, `archer-journey.md`, `mydei-journey.md`, `docs/pipeline/README.md`, `docs/pipeline/porting.md`.

## Gaps we see
- The first version of Welt was stiff because our importer copied only 23 humanoid tracks; the source clips key about 200 bones. We found it late. We want to know what else we may be dropping.
- Cloth chains like `ClothBack` are keyed as baked physics in the source clips and look wrong when copied (we exclude and re-simulate them).
- Face: blend shapes, eye and mouth rigs, and expression clips. We do not know what the export gives or how the game drives the face.
- Camera and effect tracks inside the clips (the ultimate has a baked camera cut at 4.83 s). We trim them by hand.
- Export is per character and manual. A game update makes the asset map stale (rebuild by hand).
- One game block cannot be read at all (shader parsing loops, over 8 GB of memory).

## What we need you to find out
1. List every other tool that can read Unity asset bundles from this game (AssetRipper, AssetStudio and its forks, UABEA, community HSR / Genshin exporters, anything newer than AnimeStudio). For each: does it export skinned meshes with weights, blend shapes, animation clips at full sample rate, materials, particle systems, and does it run from WSL or headless?
2. How do the communities that rip HSR / Genshin models for Blender and Unity (for example MMD or "Genshin Impact Model Importer" style projects) get **complete** characters, and what extra data do they use that we skip (outline mesh, face-shadow data, light-map textures, bone lists)?
3. Is there a way to export a whole character in **one command** with a manifest, instead of our 5 manual steps? What would the manifest hold?
4. Which data in the clips is "real keyed motion" and which is "baked physics" or "runtime-driven" in HSR, and how do other projects tell them apart automatically?
5. How can we detect and handle a game update (stale map, changed ids) without a full rebuild?
6. A short list of the five changes that would most improve **quality** and the five that would most improve **speed**, ranked.

## Good places to start
AnimeStudio and AssetRipper repos and issue trackers, Unity manual (AnimationClip, SkinnedMeshRenderer, BlendShapes), glTF 2.0 spec, the repos of well-known HSR / Genshin Blender importers.

## How to do this research (rules for the research agent)
1. Use **primary sources**: official docs, source code and issue trackers, release notes, the author's own repo, first-party talks and papers. Blogs and videos only as pointers to a primary source, and say so when you used one.
2. Every claim gets a source link. Mark each claim **verified** (you read the primary source), **reported** (a secondary source said so), or **guess**. Put the date you read it. Godot and tool versions move fast, so state the version each answer applies to, and check it against **Godot 4.8**.
3. Prefer things that run on this setup: **WSL2 Linux plus Windows `Godot.exe`**, GDScript, no paid subscription unless the saving is large. Give a price whenever a tool costs money.
4. Do **not** edit game code or content. Reading the repo is fine and expected. If you want to try something, do it in a scratch folder and say so.
5. Where options exist, give a table (option, what it gives us, cost, risk) and then **one recommendation with a reason**. Say what you would try first and how long it would take.
6. Write the result to `docs/research/results/01-extract-models-and-animations.md`. Start it with a "Read this first" box of at most three lines (the answer, the confidence, the one next step). Then findings, then the recommendation, then a list of every source. Keep plain words; define each term the first time.
7. If something here is wrong or already solved in the repo, say so first. Do not research what we already have.
