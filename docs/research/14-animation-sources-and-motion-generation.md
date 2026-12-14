# Research brief 14: Where to get more animation: libraries, motion capture, and AI motion generation

> **Read this first.** One research task for a background agent. Question: What are the best cheap or free sources of high-quality humanoid combat animation, and how good are AI motion-generation tools today for stylised attacks? Priority: **Medium**. Write the answer to `docs/research/results/14-animation-sources-and-motion-generation.md`.

- Area: Animation
- Status: not started
- Date written: 2026-12-14

## The question
What are the best cheap or free sources of high-quality humanoid combat animation, and how good are AI motion-generation tools today for stylised attacks?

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
- Earlier research: `docs/wayfinder/research/01-free-models-and-animations.md` and `docs/pipeline/mixamo-shopping-list.md` (Mixamo list). Stock library and recipes: `tools/anim/recipes/`, `tools/anim/sets/`, `content/animation_catalog/`. VMD (MikuMikuDance) import exists (`tools/anim/import_vmd.sh`).
- HSR clips are our best source for characters from that game. For originals and others we use Mixamo and a procedural recipe tool (`author-animation` skill).

## Gaps we see
- No answer on **new characters outside HSR**: where do stylised sword / spear / gun / magic attack animations come from?
- No data on AI motion tools (text to motion, video to motion).
- No data on pose-tracking mocap from a webcam or video (cheap options).
- No checking of Mixamo's current state and quality for anime-style acting.

## What we need you to find out
1. Free and paid animation libraries for stylised combat (Mixamo, Rokoko free packs, Unity and Unreal Marketplace packs convertible to glTF, itch.io, OpenGameArt, MMD motion sites), with licence terms, quality, and rig type. Note the format and how hard it is to port.
2. AI motion generation: text to motion, video to motion, image to motion (MDM, MotionGPT, Move AI, DeepMotion, Plask, Cascadeur, Kinetix, others). Quality for **fast stylised attacks**, output format, price, and failure modes.
3. Cascadeur and other physics-assist animation tools: cost, learning curve, export to glTF.
4. Webcam or phone video to motion capture, free or cheap, and clean-up effort.
5. What gives the **best result per hour** for one new character with 8 combat clips? Recommend a method and a fallback.
6. Format conversion map: VMD, BVH, FBX, glTF to our `import_clip.gd`.

## Good places to start
Each tool's official site and docs and papers; the Mixamo, Cascadeur and Rokoko docs; academic papers for MDM and MotionGPT.

## How to do this research (rules for the research agent)
1. Use **primary sources**: official docs, source code and issue trackers, release notes, the author's own repo, first-party talks and papers. Blogs and videos only as pointers to a primary source, and say so when you used one.
2. Every claim gets a source link. Mark each claim **verified** (you read the primary source), **reported** (a secondary source said so), or **guess**. Put the date you read it. Godot and tool versions move fast, so state the version each answer applies to, and check it against **Godot 4.8**.
3. Prefer things that run on this setup: **WSL2 Linux plus Windows `Godot.exe`**, GDScript, no paid subscription unless the saving is large. Give a price whenever a tool costs money.
4. Do **not** edit game code or content. Reading the repo is fine and expected. If you want to try something, do it in a scratch folder and say so.
5. Where options exist, give a table (option, what it gives us, cost, risk) and then **one recommendation with a reason**. Say what you would try first and how long it would take.
6. Write the result to `docs/research/results/14-animation-sources-and-motion-generation.md`. Start it with a "Read this first" box of at most three lines (the answer, the confidence, the one next step). Then findings, then the recommendation, then a list of every source. Keep plain words; define each term the first time.
7. If something here is wrong or already solved in the repo, say so first. Do not research what we already have.
