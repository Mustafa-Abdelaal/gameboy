# Research brief 12: Ultimate cut-ins and finisher cinematics, cheap to author

> **Read this first.** One research task for a background agent. Question: How do games build ultimate and finisher sequences (HUD vanish, dim, face close-up, speed lines, orbital camera, big effect, clean return) so we can author each hero's ultimate with little work? Priority: **High**. Write the answer to `docs/research/results/12-ultimate-cinematics.md`.

- Area: Cinematics
- Status: not started
- Date written: 2026-12-14

## The question
How do games build ultimate and finisher sequences (HUD vanish, dim, face close-up, speed lines, orbital camera, big effect, clean return) so we can author each hero's ultimate with little work?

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
- Targets: `docs/art/target.md` (ultimate level 5: arena dims, light pillars, shattering barriers, time budget 5.5 to 6.5 s, skippable) and the HSR ultimate stills `ref-02-hsr-ult-cutin*.png` in `docs/art/reference/`.
- Tools we have: cue timelines (`content/presentation/timelines/`, `game/battle/cue_player.gd`), camera director shots, HUD `hide_all()` / `show_all()` (`game/battle/battle_hud.gd`), rehearsal mode and F10 tuning panel, battle clock.
- Welt's ultimate (`Ani_Skill03`) is trimmed to 3.3 to 4.8 s because the source clip has a baked camera cut.

## Gaps we see
- No cut-in system (portrait slide, face close-up, background wipe).
- No per-hero ultimate timeline; no dimming and spotlight preset; no skip logic.
- No audio sequencing (voice line, music duck, impact).
- We do not know a standard shot list for an ultimate, or how long each beat lasts in the best games.

## What we need you to find out
1. Break down five or more ultimates (HSR, Genshin, Granblue Fantasy Versus, Persona 5 All-Out Attack, Honkai Impact 3rd) into **beat lists with timings** from primary or high-quality sources. Extract a common structure.
2. Which parts are reusable templates and which are per hero? Design a **template plus overrides** data structure for our timelines.
3. Technical recipes in Godot: HUD and music ducking, time dilation, background wipe shader, speed lines overlay, portrait cut-in with parallax, camera path and orbit, letterbox bars.
4. How to keep each ultimate under about 6 s but still dramatic, and how to make it skippable or fast-forwardable without breaking the battle simulation.
5. A cheap fallback for characters without special animation (use stock clips plus a camera and effect template).
6. A first implementation plan using only our existing cue player and camera director.

## Good places to start
GDC talks, Godot docs (AnimationPlayer, shaders, CanvasLayer), frame-by-frame analysis of games recorded by the owner, `docs/art/reference/` stills.

## How to do this research (rules for the research agent)
1. Use **primary sources**: official docs, source code and issue trackers, release notes, the author's own repo, first-party talks and papers. Blogs and videos only as pointers to a primary source, and say so when you used one.
2. Every claim gets a source link. Mark each claim **verified** (you read the primary source), **reported** (a secondary source said so), or **guess**. Put the date you read it. Godot and tool versions move fast, so state the version each answer applies to, and check it against **Godot 4.8**.
3. Prefer things that run on this setup: **WSL2 Linux plus Windows `Godot.exe`**, GDScript, no paid subscription unless the saving is large. Give a price whenever a tool costs money.
4. Do **not** edit game code or content. Reading the repo is fine and expected. If you want to try something, do it in a scratch folder and say so.
5. Where options exist, give a table (option, what it gives us, cost, risk) and then **one recommendation with a reason**. Say what you would try first and how long it would take.
6. Write the result to `docs/research/results/12-ultimate-cinematics.md`. Start it with a "Read this first" box of at most three lines (the answer, the confidence, the one next step). Then findings, then the recommendation, then a list of every source. Keep plain words; define each term the first time.
7. If something here is wrong or already solved in the repo, say so first. Do not research what we already have.
