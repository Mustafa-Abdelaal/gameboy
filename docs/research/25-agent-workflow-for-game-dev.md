# Research brief 25: How to run AI agents on a game project cheaply and well

> **Read this first.** One research task for a background agent. Question: What agent workflows, skills, subagent setups and prompts give the best results per dollar when building a Godot game with Claude Code, and what should we change in ours? Priority: **Medium**. Write the answer to `docs/research/results/25-agent-workflow-for-game-dev.md`.

- Area: Process
- Status: done 2026-12-14 (result in `docs/research/results/25-agent-workflow-for-game-dev.md`)
- Date written: 2026-12-14

## The question
What agent workflows, skills, subagent setups and prompts give the best results per dollar when building a Godot game with Claude Code, and what should we change in ours?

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
- Project rules and skills in `CLAUDE.md` and `.claude/skills/` (`production-director`, `godot-cli`, `content-authoring`, `character-pipeline`, `animate-character`, `hsr-character-import` and more) and agents in `.claude/agents/` (`animator`, `model-onboarder`, `visual-qa`). Session shape: one shot-list item per fresh session, commit, one line in `docs/STATE.md`, `/clear`. Owner workflow: `docs/workflows.md`. Two Claude sessions share the repo (gameplay and UI; models and animation).
- Cost rules: cheapest model that gets it right, reading and summarising go to free models.

## Gaps we see
- Unknown whether our skills are the right size and trigger well.
- The model session and the gameplay session sometimes clash (uncommitted work, failing tests that belong to the other session).
- No review of how others structure game projects for agents (spec files, asset manifests, verification loops).

## What we need you to find out
1. Published guidance and case studies on using coding agents for game development (Anthropic docs on Claude Code, skills, subagents, hooks; community projects building Godot games with agents). What works, what fails (art and feel judgment, scene files).
2. Best practice for **skills and CLAUDE.md** size and structure; how to test whether a skill triggers.
3. Verification loops for games: tests, capture, rules-as-checks, hooks that run `tools/verify.sh`.
4. Working with two parallel sessions on one repo: branches, worktrees, ownership files, lock conventions.
5. Cost: which tasks to give a small model, how to keep context short, caching tips.
6. Concrete changes to our setup, ranked.

## Good places to start
Anthropic Claude Code docs and engineering posts, Godot community write-ups, our `.claude/` folder.

## How to do this research (rules for the research agent)
1. Use **primary sources**: official docs, source code and issue trackers, release notes, the author's own repo, first-party talks and papers. Blogs and videos only as pointers to a primary source, and say so when you used one.
2. Every claim gets a source link. Mark each claim **verified** (you read the primary source), **reported** (a secondary source said so), or **guess**. Put the date you read it. Godot and tool versions move fast, so state the version each answer applies to, and check it against **Godot 4.8**.
3. Prefer things that run on this setup: **WSL2 Linux plus Windows `Godot.exe`**, GDScript, no paid subscription unless the saving is large. Give a price whenever a tool costs money.
4. Do **not** edit game code or content. Reading the repo is fine and expected. If you want to try something, do it in a scratch folder and say so.
5. Where options exist, give a table (option, what it gives us, cost, risk) and then **one recommendation with a reason**. Say what you would try first and how long it would take.
6. Write the result to `docs/research/results/25-agent-workflow-for-game-dev.md`. Start it with a "Read this first" box of at most three lines (the answer, the confidence, the one next step). Then findings, then the recommendation, then a list of every source. Keep plain words; define each term the first time.
7. If something here is wrong or already solved in the repo, say so first. Do not research what we already have.
