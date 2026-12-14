# Research brief 30: In-game and editor tools for tuning feel and content

> **Read this first.** One research task for a background agent. Question: What tuning tools do professional teams build (timeline editors, curve editors, live value tweaks), and which should we add so the owner can tune feel without asking the AI? Priority: **Medium**. Write the answer to `docs/research/results/30-dev-tools-for-tuning.md`.

- Area: Tooling
- Status: not started
- Date written: 2026-12-14

## The question
What tuning tools do professional teams build (timeline editors, curve editors, live value tweaks), and which should we add so the owner can tune feel without asking the AI?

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
- Done: F6 / F7 / F8 clock, F9 hot reload of `content/`, F10 tuning panel for timeline cues, camera shots, camera rig and hit-stop and shake, rehearsal mode with a cue strip. Details: `game/battle/README.md`. Owner workflow: `docs/workflows.md`.
- Owner rule: the owner judges feel by playing; the AI does not.

## Gaps we see
- The tuning panel covers only some values; no effects, lighting, UI timings or sounds.
- No A/B comparison (before and after of a tweak), no undo, no preset save per move.
- No in-game timeline editor to drag cues; edits are slider-based.
- Unknown: open-source Godot addons for timelines, curves, debug menus, live editing.

## What we need you to find out
1. Surveys of tuning tooling in games: Unreal Sequencer-style timelines, Unity Timeline, in-game debug menus, "tweak vars" systems, live reload. What features do artists use most?
2. Godot addons and projects for timelines, curve editing, in-game inspectors and debug menus (names, licence, maintenance, 4.8 support).
3. Design for an extended panel: sections for effects, lighting, audio and UI; presets; compare-with-last; copy values to `.tres` safely (our Save already validates before writing).
4. How to expose a **replay with changed parameters** quickly (rebuild a move on every change).
5. A prioritised list of five tools to add next, with effort estimates.

## Good places to start
Godot addon repos and docs, Unity Timeline and Unreal Sequencer docs, GDC tools talks.

## How to do this research (rules for the research agent)
1. Use **primary sources**: official docs, source code and issue trackers, release notes, the author's own repo, first-party talks and papers. Blogs and videos only as pointers to a primary source, and say so when you used one.
2. Every claim gets a source link. Mark each claim **verified** (you read the primary source), **reported** (a secondary source said so), or **guess**. Put the date you read it. Godot and tool versions move fast, so state the version each answer applies to, and check it against **Godot 4.8**.
3. Prefer things that run on this setup: **WSL2 Linux plus Windows `Godot.exe`**, GDScript, no paid subscription unless the saving is large. Give a price whenever a tool costs money.
4. Do **not** edit game code or content. Reading the repo is fine and expected. If you want to try something, do it in a scratch folder and say so.
5. Where options exist, give a table (option, what it gives us, cost, risk) and then **one recommendation with a reason**. Say what you would try first and how long it would take.
6. Write the result to `docs/research/results/30-dev-tools-for-tuning.md`. Start it with a "Read this first" box of at most three lines (the answer, the confidence, the one next step). Then findings, then the recommendation, then a list of every source. Keep plain words; define each term the first time.
7. If something here is wrong or already solved in the repo, say so first. Do not research what we already have.
