# Research brief 06: Make Godot characters look like HSR: toon shading, outlines, face shadow

> **Read this first.** One research task for a background agent. Question: How do we get the HSR / Genshin anime character look in Godot 4.8: ramp shading, rim light, outline, face shadow map, emission and the material LUT? Priority: **High**. Write the answer to `docs/research/results/06-toon-shader-and-hsr-look.md`.

- Area: Rendering
- Status: done 2026-12-14 (result in `docs/research/results/06-toon-shader-and-hsr-look.md`)
- Date written: 2026-12-14

## The question
How do we get the HSR / Genshin anime character look in Godot 4.8: ramp shading, rim light, outline, face shadow map, emission and the material LUT?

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
- The export gives us textures per character: colour, lightmap, **ramp** and **material LUT** images (see the `hsr-export` skill). Today most characters render with plain materials, so they look like game models, not like HSR.
- Look target: `docs/art/target.md` (crisp rim light, dark obsidian stage, cold highlights). Other shaders in the project are VFX shaders only.
- Environment lighting is in the stage builder: `game/battle/stage_builder.gd` and `content/stages/`.

## Gaps we see
- No character toon shader at all, no outline, no face shadow, no rim control.
- We do not know how HSR uses its ramp and LUT textures, or what the lightmap channels hold.
- No decision about outline method (inverted hull, post process, normal-based) and its cost with 194 bones.
- Haven't checked which texture channels need special import settings (sRGB off, no mipmaps, etc.).

## What we need you to find out
1. How HSR / Genshin character shading works (public analyses, GDC / CEDEC talks, community shader reproductions): ramp lookup, `_LightMap` channels, face SDF shadow, fresnel, specular, emission, hair and eye materials. List each texture and what it controls.
2. Existing open-source Godot 4 toon / anime / Genshin-style shaders (names, licences, quality, maintenance). Which is the best base to adapt?
3. Outline techniques in Godot 4.8 compared (inverted hull with a second pass, screen-space edge detection with the compositor, per-mesh outline). Cost and artefacts for skinned meshes and thin hair strands.
4. How to apply one shader across a character's many materials from a data file (a `.tres` toon preset), so the skin resource can choose it.
5. Import settings needed for ramp, LUT and lightmap textures.
6. A staged plan: minimum viable toon look (one evening), then face shadow, then outline, then polish. State the expected visual gain of each step.

## Good places to start
Godot shading language docs, miHoYo GDC / CEDEC talks on character rendering, open-source Godot toon shader repos, the exported textures in `assets/characters/<id>/`.

## How to do this research (rules for the research agent)
1. Use **primary sources**: official docs, source code and issue trackers, release notes, the author's own repo, first-party talks and papers. Blogs and videos only as pointers to a primary source, and say so when you used one.
2. Every claim gets a source link. Mark each claim **verified** (you read the primary source), **reported** (a secondary source said so), or **guess**. Put the date you read it. Godot and tool versions move fast, so state the version each answer applies to, and check it against **Godot 4.8**.
3. Prefer things that run on this setup: **WSL2 Linux plus Windows `Godot.exe`**, GDScript, no paid subscription unless the saving is large. Give a price whenever a tool costs money.
4. Do **not** edit game code or content. Reading the repo is fine and expected. If you want to try something, do it in a scratch folder and say so.
5. Where options exist, give a table (option, what it gives us, cost, risk) and then **one recommendation with a reason**. Say what you would try first and how long it would take.
6. Write the result to `docs/research/results/06-toon-shader-and-hsr-look.md`. Start it with a "Read this first" box of at most three lines (the answer, the confidence, the one next step). Then findings, then the recommendation, then a list of every source. Keep plain words; define each term the first time.
7. If something here is wrong or already solved in the repo, say so first. Do not research what we already have.
