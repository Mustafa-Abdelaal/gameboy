# Research brief 10: Game feel: impact frames, hit-stop, shake, squash and flash

> **Read this first.** One research task for a background agent. Question: What exact techniques make a hit feel heavy in a stylised 3D fighter (Naruto Storm, HSR, Guilty Gear Strive), and how do we build them in Godot with data we can tune? Priority: **High**. Write the answer to `docs/research/results/10-impact-frames-hit-stop-and-game-feel.md`.

- Area: Feel
- Status: not started
- Date written: 2026-12-14

## The question
What exact techniques make a hit feel heavy in a stylised 3D fighter (Naruto Storm, HSR, Guilty Gear Strive), and how do we build them in Godot with data we can tune?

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
- Done: battle clock with slow motion (F6), pause (F7), step (F8); per-tier hit-stop freezing only attacker and target bodies (`content/presentation/feedback.tres`); smooth directional camera shake per tier; FOV kick; tuning panel (F10) with sliders; rehearsal mode (`--rehearse=welt`). Details: `game/battle/README.md`.
- The owner's reaction references (light hit, heavy knockback, uppercut launch, electric hit, critical) with what to copy are in `docs/art/target.md` section 3.
- Cue timeline resources: `content/presentation/timelines/`, player `game/battle/cue_player.gd`.

## Gaps we see
- **Impact frames** (one or two frames of black-and-white or inverted colour with radial lines on contact) are not built.
- **Target reactions** (squash and stretch, flash, knockback, launch, stumble, dust ring) are only partly there; enemies are shape-built or stiff.
- No hit-pause tuned per attack type; no screen-space distortion; no per-hit sound sync rules.
- Unknown: how professional games layer these so the hit feels "heavy" (timing numbers).

## What we need you to find out
1. Concrete timing and magnitude tables from primary sources (GDC talks such as "Juice it or lose it", Guilty Gear Xrd / Strive talks, Arc System Works, CyberConnect2 on Naruto Storm, game-feel books and open code): hit-stop frames per attack weight, shake amplitude and decay, flash length, FOV kick size.
2. How to build an **impact frame** in Godot: full-screen shader or compositor pass (invert, threshold, ink lines, radial speed lines), one or two frames, and when to trigger it. Give sample shader approach and cost.
3. Hit reactions on a skinned model: procedural squash and stretch on a skeleton, additive hit animations, ragdoll-lite, knockback curves, launch arcs, recovery. What works with imported rigs.
4. Material flash on hit (white silhouette, tinted), implemented with a shader parameter or overlay material in Godot.
5. Ground and dust effects on contact (rings, debris) in cheap form.
6. A "recipe sheet" per hit tier (light, heavy, crit, ultimate) with starting numbers we can put in `feedback.tres`.

## Good places to start
GDC Vault and talk transcripts, Arc System Works GDC talks, Godot docs for shaders and compositor, open-source Godot fighting or action game projects with hit-stop.

## How to do this research (rules for the research agent)
1. Use **primary sources**: official docs, source code and issue trackers, release notes, the author's own repo, first-party talks and papers. Blogs and videos only as pointers to a primary source, and say so when you used one.
2. Every claim gets a source link. Mark each claim **verified** (you read the primary source), **reported** (a secondary source said so), or **guess**. Put the date you read it. Godot and tool versions move fast, so state the version each answer applies to, and check it against **Godot 4.8**.
3. Prefer things that run on this setup: **WSL2 Linux plus Windows `Godot.exe`**, GDScript, no paid subscription unless the saving is large. Give a price whenever a tool costs money.
4. Do **not** edit game code or content. Reading the repo is fine and expected. If you want to try something, do it in a scratch folder and say so.
5. Where options exist, give a table (option, what it gives us, cost, risk) and then **one recommendation with a reason**. Say what you would try first and how long it would take.
6. Write the result to `docs/research/results/10-impact-frames-hit-stop-and-game-feel.md`. Start it with a "Read this first" box of at most three lines (the answer, the confidence, the one next step). Then findings, then the recommendation, then a list of every source. Keep plain words; define each term the first time.
7. If something here is wrong or already solved in the repo, say so first. Do not research what we already have.
