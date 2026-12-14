# Research brief 13: Animation quality: blending, additive layers, IK, retargeting, hit reactions

> **Read this first.** One research task for a background agent. Question: How do we make animation on imported characters feel like a finished game: clean blends, no snaps, hands on weapons, feet planted, and reusable clips across different bodies? Priority: **High**. Write the answer to `docs/research/results/13-animation-quality-and-retargeting.md`.

- Area: Animation
- Status: not started
- Date written: 2026-12-14

## The question
How do we make animation on imported characters feel like a finished game: clean blends, no snaps, hands on weapons, feet planted, and reusable clips across different bodies?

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
- Clip tooling in `tools/anim/` (about 40 scripts): `import_clip.gd`, `port_pack.py`, `ready_check.sh` (quality gate), `detect_hits.sh` (finds hit frames), `body_clearance.gd` (keeps arms out of the body), `sheet.sh` (frame strips), `make_reset.gd`. Skills: `animate-character`, `author-animation`, `character-pipeline`, `rig-humanoid`. Specs: `docs/specs/06-animation-assign.md`, `docs/pipeline/authoring-animations.md`.
- Moves map to clips through `content/animation_map/` and clip marks in `content/clip_marks/` (hit frames per clip).
- Known issues: start snaps on clips, left arm sinks into the body up to 0.10 m on Welt, root-motion drift on some clips, no foot planting.

## Gaps we see
- No clip blending rules (cross-fade lengths per transition), no animation tree or state logic beyond play-by-name.
- No additive layers (breathing, hit flinch, hand poses on weapons).
- No IK (feet to ground, hand to weapon, look-at). The cane is attached by a hand-tuned offset.
- Cross-character reuse is shaky: stock moves vs each character's own clips.
- AI or mocap sources for new motions are unexplored (see also the animation-sources brief).

## What we need you to find out
1. Best practice for blending and transitions in Godot 4.8: `AnimationTree` state machines and blend spaces vs plain `AnimationPlayer` with cross-fade, and how turn-based games do it. Recommended cross-fade lengths per transition type.
2. Godot's IK options in 4.x (`SkeletonIK3D` deprecated? `LookAtModifier3D`, `TwoBoneIK3D`, `IKModifier3D` and their status in 4.8): foot planting, hand-on-weapon, look-at. Which work with imported rigs.
3. Techniques to fix start snaps and drift automatically (frame trimming, root-motion extraction, pose matching).
4. Additive and procedural layers: breathing, flinch on hit, weapon sway, idle variations.
5. Retargeting quality: how to retarget between differently proportioned humanoids without sliding feet or arm intersections; open-source retargeters (Blender, Godot, standalone).
6. Review our `ready_check` rules against industry checks and list missing ones.

## Good places to start
Godot docs (AnimationTree, AnimationPlayer, retargeting, IK nodes and release notes), GDC animation talks (Naughty Dog, Ubisoft, Arc System Works), Blender retarget add-on docs.

## How to do this research (rules for the research agent)
1. Use **primary sources**: official docs, source code and issue trackers, release notes, the author's own repo, first-party talks and papers. Blogs and videos only as pointers to a primary source, and say so when you used one.
2. Every claim gets a source link. Mark each claim **verified** (you read the primary source), **reported** (a secondary source said so), or **guess**. Put the date you read it. Godot and tool versions move fast, so state the version each answer applies to, and check it against **Godot 4.8**.
3. Prefer things that run on this setup: **WSL2 Linux plus Windows `Godot.exe`**, GDScript, no paid subscription unless the saving is large. Give a price whenever a tool costs money.
4. Do **not** edit game code or content. Reading the repo is fine and expected. If you want to try something, do it in a scratch folder and say so.
5. Where options exist, give a table (option, what it gives us, cost, risk) and then **one recommendation with a reason**. Say what you would try first and how long it would take.
6. Write the result to `docs/research/results/13-animation-quality-and-retargeting.md`. Start it with a "Read this first" box of at most three lines (the answer, the confidence, the one next step). Then findings, then the recommendation, then a list of every source. Keep plain words; define each term the first time.
7. If something here is wrong or already solved in the repo, say so first. Do not research what we already have.
