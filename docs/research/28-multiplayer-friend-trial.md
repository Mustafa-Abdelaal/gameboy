# Research brief 28: Friend trial by code: how to let a friend play

> **Read this first.** One research task for a background agent. Question: How can a friend try the game by entering a code, with the least engineering, given our deterministic battle simulation? Priority: **Low**. Write the answer to `docs/research/results/28-multiplayer-friend-trial.md`.

- Area: Engineering
- Status: not started
- Date written: 2026-12-14

## The question
How can a friend try the game by entering a code, with the least engineering, given our deterministic battle simulation?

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
- Vision phase 7: a limited multiplayer where a friend joins with a code. No networking exists yet. The battle simulation (`BattleSim`, `game/combat/`) is deterministic: the same seed and the same inputs give the same battle, and its events are plain data.

## Gaps we see
- No decision between co-op, versus, or just "trial a build". Unknown best join-by-code mechanism (relay server, WebRTC, Steam, direct IP).
- No idea what the simplest synchronisation is for a turn-based deterministic sim (lockstep of player choices).

## What we need you to find out
1. Options in Godot 4.8: high-level multiplayer (ENet), WebSocket relay, WebRTC with a signalling server, Steam networking, third-party relays (Nakama, Colyseus, Epic Online Services, Photon, Playfab). Cost, ease of join codes, NAT traversal.
2. Lockstep or "send choices only" synchronisation for a deterministic turn-based sim: what must be identical (RNG, content hashes, version), and how to detect desync.
3. The smallest viable feature: a shared run, versus, or asynchronous challenge by code (seed sharing)? Compare effort and fun.
4. Security and cheating basics, only as needed for a friend trial.
5. Recommendation and a minimal plan.

## Good places to start
Godot networking docs, relay and signalling service docs, Gaffer On Games (networking articles), GDC talks on deterministic lockstep.

## How to do this research (rules for the research agent)
1. Use **primary sources**: official docs, source code and issue trackers, release notes, the author's own repo, first-party talks and papers. Blogs and videos only as pointers to a primary source, and say so when you used one.
2. Every claim gets a source link. Mark each claim **verified** (you read the primary source), **reported** (a secondary source said so), or **guess**. Put the date you read it. Godot and tool versions move fast, so state the version each answer applies to, and check it against **Godot 4.8**.
3. Prefer things that run on this setup: **WSL2 Linux plus Windows `Godot.exe`**, GDScript, no paid subscription unless the saving is large. Give a price whenever a tool costs money.
4. Do **not** edit game code or content. Reading the repo is fine and expected. If you want to try something, do it in a scratch folder and say so.
5. Where options exist, give a table (option, what it gives us, cost, risk) and then **one recommendation with a reason**. Say what you would try first and how long it would take.
6. Write the result to `docs/research/results/28-multiplayer-friend-trial.md`. Start it with a "Read this first" box of at most three lines (the answer, the confidence, the one next step). Then findings, then the recommendation, then a list of every source. Keep plain words; define each term the first time.
7. If something here is wrong or already solved in the repo, say so first. Do not research what we already have.
