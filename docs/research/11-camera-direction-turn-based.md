# Research brief 11: Camera direction for a turn-based fight (and whether to use Phantom Camera)

> **Read this first.** One research task for a background agent. Question: How do HSR and similar games direct the camera through a turn, and should we adopt the Phantom Camera addon or keep our own camera director? Priority: **Medium**. Write the answer to `docs/research/results/11-camera-direction-turn-based.md`.

- Area: Camera
- Status: done 2026-12-14, see [`results/11-camera-direction-turn-based.md`](results/11-camera-direction-turn-based.md)
- Date written: 2026-12-14

## The question
How do HSR and similar games direct the camera through a turn, and should we adopt the Phantom Camera addon or keep our own camera director?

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
- Decision log: `docs/decisions/003-hsr-battle-camera.md` (camera behind the acting hero, only the actor visible). Code: `game/battle/camera_director.gd`, `camera_pose.gd`, `battle_camera.gd`. Shots as data in `content/presentation/camera/` (`camera_rig.tres` lists overview, actor_idle, target_pick, attack_track, contact_punch, enemy_turn). Features: breathing sway, shake per tier, FOV kick, only-actor-visible mode.
- Target: `docs/art/target.md` section 1 (low three-quarter over-the-shoulder, Dutch tilt of 5 to 10 degrees on target select, whip-pans on attacks, ultimate cut to a close-up then an orbital swoop).
- The roadmap mentions Phantom Camera (MIT, Godot 4.4+) as an option.

## Gaps we see
- Dutch roll, whip-pan and the ultimate sequence (face close-up, orbital swoop) are not built.
- Camera cuts are not authored on the same timeline as animation and effects.
- No test for "enemy always in frame, actor not blocked by HUD" beyond the manual checks.
- We do not know whether Phantom Camera fits a cut-heavy timeline.

## What we need you to find out
1. How HSR, Genshin, Persona and Octopath handle battle cameras (per-move cameras authored in the animation, camera tracks in clips, free-cam rigs). What is authored by hand vs automatic?
2. Phantom Camera: features, maintenance, Godot 4.8 compatibility, cost in complexity, how it handles cuts, blends and tweens, and **how it would fit with our `camera_director.gd`**. Verdict: adopt, wrap, or skip.
3. Techniques for dramatic shots: whip-pan, dolly zoom, orbital sweep, low-angle hero shot, close-up face cut. How to author them as data keyframes.
4. Framing rules to keep fights readable (rule of thirds, keeping HUD-safe areas, framing 1 to 5 enemies).
5. How to **bake a camera track into the animation timeline** and how HSR's clips store camera cuts (our Welt ultimate has one baked in).
6. Recommendation and a first set of three shots to build.

## Good places to start
Phantom Camera repo and docs, Godot Camera3D docs, GDC talks on JRPG and anime-fighter cameras, our decision doc 003.

## How to do this research (rules for the research agent)
1. Use **primary sources**: official docs, source code and issue trackers, release notes, the author's own repo, first-party talks and papers. Blogs and videos only as pointers to a primary source, and say so when you used one.
2. Every claim gets a source link. Mark each claim **verified** (you read the primary source), **reported** (a secondary source said so), or **guess**. Put the date you read it. Godot and tool versions move fast, so state the version each answer applies to, and check it against **Godot 4.8**.
3. Prefer things that run on this setup: **WSL2 Linux plus Windows `Godot.exe`**, GDScript, no paid subscription unless the saving is large. Give a price whenever a tool costs money.
4. Do **not** edit game code or content. Reading the repo is fine and expected. If you want to try something, do it in a scratch folder and say so.
5. Where options exist, give a table (option, what it gives us, cost, risk) and then **one recommendation with a reason**. Say what you would try first and how long it would take.
6. Write the result to `docs/research/results/11-camera-direction-turn-based.md`. Start it with a "Read this first" box of at most three lines (the answer, the confidence, the one next step). Then findings, then the recommendation, then a list of every source. Keep plain words; define each term the first time.
7. If something here is wrong or already solved in the repo, say so first. Do not research what we already have.
