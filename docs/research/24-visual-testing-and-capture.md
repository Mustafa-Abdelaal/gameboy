# Research brief 24: Automated visual checks and capture without stealing the owner's screen

> **Read this first.** One research task for a background agent. Question: How can we get fast, reliable invisible captures and automated visual checks (screenshots, video, frame strips) of Godot scenes from WSL2, and how far can an AI check go before the owner has to play? Priority: **High**. Write the answer to `docs/research/results/24-visual-testing-and-capture.md`.

- Area: Tooling
- Status: not started
- Date written: 2026-12-14

## The question
How can we get fast, reliable invisible captures and automated visual checks (screenshots, video, frame strips) of Godot scenes from WSL2, and how far can an AI check go before the owner has to play?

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
- Invisible capture route in `docs/testing.md`: `tools/screenshot.sh <out.png> [scene] [frames] [--autoplay=<n>]`, `tools/lib_capture.sh`, `tools/capture_clip.sh`, `tools/anim/sheet.sh`. The `visual-qa` agent (`.claude/agents/visual-qa.md`) checks stills for broken things only. Tests: GdUnit4 in `tests/`; full check `tools/verify.sh`.
- Owner rule: never open a Godot window on the owner's desktop; the owner judges feel.

## Gaps we see
- Capture is slow (fresh Godot start) and is a still image, not video with sound.
- No reference-image comparison (regression against approved stills).
- No automatic checks for common visual bugs (character out of frame, text overlap, black frame, effect covering the pose).
- Unknown: headless rendering options on this machine (Vulkan under WSL2, `--rendering-driver`, virtual display, Godot's movie maker mode).

## What we need you to find out
1. The current options for rendering Godot **without a visible window** from WSL2 with a Windows build and with a Linux build (`--headless` does not render; `--write-movie` movie maker; virtual displays; Windows off-screen windows). Speed, GPU use, pitfalls.
2. Record **video with audio** of a rehearsal move for review (movie maker mode), and how to turn it into frame strips an AI can read cheaply.
3. Image comparison tools for golden stills (perceptual diff, SSIM) and how to store baselines in the repo.
4. Automated geometry checks done in-engine (is the actor in the camera frustum, is a UI rect outside the viewport, overlap tests) as GdUnit4 tests.
5. How to reduce AI vision cost: resolution, crops, contact sheets, which model is enough.
6. Recommendation for a `tools/` command set.

## Good places to start
Godot docs (command line, Movie Maker mode, rendering drivers), WSL2 GPU docs, GdUnit4 docs.

## How to do this research (rules for the research agent)
1. Use **primary sources**: official docs, source code and issue trackers, release notes, the author's own repo, first-party talks and papers. Blogs and videos only as pointers to a primary source, and say so when you used one.
2. Every claim gets a source link. Mark each claim **verified** (you read the primary source), **reported** (a secondary source said so), or **guess**. Put the date you read it. Godot and tool versions move fast, so state the version each answer applies to, and check it against **Godot 4.8**.
3. Prefer things that run on this setup: **WSL2 Linux plus Windows `Godot.exe`**, GDScript, no paid subscription unless the saving is large. Give a price whenever a tool costs money.
4. Do **not** edit game code or content. Reading the repo is fine and expected. If you want to try something, do it in a scratch folder and say so.
5. Where options exist, give a table (option, what it gives us, cost, risk) and then **one recommendation with a reason**. Say what you would try first and how long it would take.
6. Write the result to `docs/research/results/24-visual-testing-and-capture.md`. Start it with a "Read this first" box of at most three lines (the answer, the confidence, the one next step). Then findings, then the recommendation, then a list of every source. Keep plain words; define each term the first time.
7. If something here is wrong or already solved in the repo, say so first. Do not research what we already have.
