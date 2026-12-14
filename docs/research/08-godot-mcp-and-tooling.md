# Research brief 08: Godot MCP servers and editor tooling: better than our setup?

> **Read this first.** One research task for a background agent. Question: Would a Godot MCP server (or similar) make Claude Code faster and cheaper on this project than our current command-line setup, and which one is the best? Priority: **High**. Write the answer to `docs/research/results/08-godot-mcp-and-tooling.md`.

- Area: Tooling
- Status: done 2026-12-14 (result in `docs/research/results/08-godot-mcp-and-tooling.md`)
- Date written: 2026-12-14

## The question
Would a Godot MCP server (or similar) make Claude Code faster and cheaper on this project than our current command-line setup, and which one is the best?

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
- Today the agent works through scripts: `tools/godot.sh` (editor, run, headless), `tools/verify.sh` (import, scripts, content, tests), `tools/test.sh` (GdUnit4), `tools/screenshot.sh` (invisible capture of any scene with N frames, `--autoplay`), `tools/capture_clip.sh`, `tools/anim/sheet.sh` (frame strips). Docs: `docs/testing.md`, skill `godot-cli`.
- Windows `Godot.exe` is called from WSL2 (`GODOT_BIN`). Setup: `docs/handoffs/START-HERE.md`.
- No MCP server for Godot is configured. Skills: `.claude/skills/` (godot-cli, production-director, content-authoring, character-pipeline and more).

## Gaps we see
- Every check starts a fresh Godot process (slow import and cold start).
- The agent cannot inspect the running scene tree, call a node method, or read the editor's output live.
- No way to drive the editor (create nodes, edit scenes) except editing text `.tscn` files.
- We do not know how mature the MCP projects are, or whether they work with WSL2 plus Windows Godot.

## What we need you to find out
1. List every Godot MCP server and editor-bridge project (for example Godot-MCP projects, GDAI MCP, godot-mcp, Claude Code plugins): maintainer, last release, Godot version, tools exposed, install method, licence, price, stars and open issues.
2. For each: can it work with Windows `Godot.exe` driven from WSL2? Can it run **headless**? Can it capture screenshots without a visible window? Can it read the running game's scene tree and output?
3. What would it replace in our scripts, and what would it add that we cannot do now (live scene inspection, property edits, running a single scene and reading errors, input simulation)?
4. Security and cost: what do they ask for, what do they cost in tokens per call?
5. Other tooling worth knowing: Godot language server (LSP) and debug adapter (DAP) for GDScript diagnostics, `gdtoolkit` (gdlint / gdformat), GDScript test runners, CI.
6. A verdict: adopt, trial, or skip, with a 1-day trial plan if "trial".

## Good places to start
Each project's GitHub repo, README, releases and issues; Godot docs on command line, LSP and DAP; Anthropic's MCP docs.

## How to do this research (rules for the research agent)
1. Use **primary sources**: official docs, source code and issue trackers, release notes, the author's own repo, first-party talks and papers. Blogs and videos only as pointers to a primary source, and say so when you used one.
2. Every claim gets a source link. Mark each claim **verified** (you read the primary source), **reported** (a secondary source said so), or **guess**. Put the date you read it. Godot and tool versions move fast, so state the version each answer applies to, and check it against **Godot 4.8**.
3. Prefer things that run on this setup: **WSL2 Linux plus Windows `Godot.exe`**, GDScript, no paid subscription unless the saving is large. Give a price whenever a tool costs money.
4. Do **not** edit game code or content. Reading the repo is fine and expected. If you want to try something, do it in a scratch folder and say so.
5. Where options exist, give a table (option, what it gives us, cost, risk) and then **one recommendation with a reason**. Say what you would try first and how long it would take.
6. Write the result to `docs/research/results/08-godot-mcp-and-tooling.md`. Start it with a "Read this first" box of at most three lines (the answer, the confidence, the one next step). Then findings, then the recommendation, then a list of every source. Keep plain words; define each term the first time.
7. If something here is wrong or already solved in the repo, say so first. Do not research what we already have.
