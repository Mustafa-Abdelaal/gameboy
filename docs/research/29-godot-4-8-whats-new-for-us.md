# Research brief 29: What is new in Godot 4.5 to 4.8 that helps this project

> **Read this first.** One research task for a background agent. Question: Which new Godot features and fixes since 4.3 (up to 4.8-stable) change the best way to do animation, rendering, UI, import, or testing in this project? Priority: **High**. Write the answer to `docs/research/results/29-godot-4-8-whats-new-for-us.md`.

- Area: Tooling
- Status: not started
- Date written: 2026-12-14

## The question
Which new Godot features and fixes since 4.3 (up to 4.8-stable) change the best way to do animation, rendering, UI, import, or testing in this project?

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
- The project runs on Godot 4.8-stable (standard build, Forward+, GDScript). Many of our tools were written against older behaviour (for example animation import, retargeting, custom resources). The agents' own knowledge of Godot may be older than 4.8.
- Earlier import research: `docs/wayfinder/research/02-godot-model-and-animation-import.md`. Gotchas learned: `.claude/skills/godot-cli/SKILL.md`.

## Gaps we see
- No list of new features that apply. We may be rebuilding something that is now built in (IK, spring bones, retargeting, UI, compositor, animation tools, physics interpolation).

## What we need you to find out
1. Read every release note and the migration guides from 4.3 to 4.8 and extract only items relevant to: 3D animation, skeleton and IK, import, rendering and compositor, particles, shaders, UI and theme, audio, GDScript language, editor and CLI, testing.
2. For each item: version it arrived, what it does in two lines, and **which of our files or tools it could replace or improve** (cite our paths).
3. Known regressions or bugs in 4.8 that could hurt (open issues about glTF, animation, shaders).
4. A short "adopt now" list ranked by value.

## Good places to start
godotengine.org release notes and blog posts, Godot GitHub changelogs and milestones, official docs 'latest' vs '4.3' diffs.

## How to do this research (rules for the research agent)
1. Use **primary sources**: official docs, source code and issue trackers, release notes, the author's own repo, first-party talks and papers. Blogs and videos only as pointers to a primary source, and say so when you used one.
2. Every claim gets a source link. Mark each claim **verified** (you read the primary source), **reported** (a secondary source said so), or **guess**. Put the date you read it. Godot and tool versions move fast, so state the version each answer applies to, and check it against **Godot 4.8**.
3. Prefer things that run on this setup: **WSL2 Linux plus Windows `Godot.exe`**, GDScript, no paid subscription unless the saving is large. Give a price whenever a tool costs money.
4. Do **not** edit game code or content. Reading the repo is fine and expected. If you want to try something, do it in a scratch folder and say so.
5. Where options exist, give a table (option, what it gives us, cost, risk) and then **one recommendation with a reason**. Say what you would try first and how long it would take.
6. Write the result to `docs/research/results/29-godot-4-8-whats-new-for-us.md`. Start it with a "Read this first" box of at most three lines (the answer, the confidence, the one next step). Then findings, then the recommendation, then a list of every source. Keep plain words; define each term the first time.
7. If something here is wrong or already solved in the repo, say so first. Do not research what we already have.
