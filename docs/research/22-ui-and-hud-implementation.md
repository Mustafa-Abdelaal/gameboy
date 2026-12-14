# Research brief 22: HUD and UI: sleek tactical style built in Godot

> **Read this first.** One research task for a background agent. Question: How do we build the sleek, angled, dark-slate HUD from our art target (Master Duel and HSR references) in Godot 4.8 with themes, animation and data, not code? Priority: **Medium**. Write the answer to `docs/research/results/22-ui-and-hud-implementation.md`.

- Area: UI
- Status: not started
- Date written: 2026-12-14

## The question
How do we build the sleek, angled, dark-slate HUD from our art target (Master Duel and HSR references) in Godot 4.8 with themes, animation and data, not code?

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
- HUD as a scene: `game/battle/battle_hud.tscn` plus `battle_hud.gd` (turn rail, hero cards, action bar, skill points, target plate, brackets), `hud_kit.gd`, `hero_card.gd`, `skill_pips.gd`, `status_chips.gd`. Data `content/presentation/battle_hud.tres`, `content/ui/`. Menus and run screens in `game/ui/` and `game/run_ui/`.
- Target (`docs/art/target.md`): angled cut panels, thin metallic ice-blue trim, gold / cyan only on available states, bold numerics with outlines, 100 to 150 ms transitions, lock-on brackets, low-HP danger states. References: `ref-04-md-hud-style*.png`.

## Gaps we see
- No shared UI theme resource (fonts, colours, panel styles). No angled panel shape tool.
- No design on typography, number fonts, icon style, or HUD animation timings.
- Several screens still look prototype-grade (menu, team select, run map, shop).
- Resolution and aspect scaling not checked beyond 1280x720.

## What we need you to find out
1. Godot 4.8 UI techniques for angled and cut-corner panels (StyleBoxFlat limits, nine-patch, `Polygon2D`, shader-drawn shapes, SVG), animated bars, number roll, and tween-based transitions. Examples from open-source projects.
2. Theme resource design: one `Theme` per mood (battle, menu) driven by data, with colour and type tokens.
3. Fonts and number display for a tactical HUD: free fonts that fit (licences), outlines and shadow, readability rules, localisation notes.
4. UX of turn-based battle HUDs: HSR, Persona, Octopath, Master Duel. What information is shown, grouped how, at what size, plus accessibility (contrast, colour-blindness).
5. Scaling for multiple resolutions and ultrawide, safe areas, controller navigation.
6. A style-guide outline we can write into `docs/art/` and a first list of components to rebuild.

## Good places to start
Godot UI docs (Control, Theme, containers, stretch modes), open-source Godot UI kits, Master Duel and HSR screenshots, accessibility guidelines (WCAG contrast).

## How to do this research (rules for the research agent)
1. Use **primary sources**: official docs, source code and issue trackers, release notes, the author's own repo, first-party talks and papers. Blogs and videos only as pointers to a primary source, and say so when you used one.
2. Every claim gets a source link. Mark each claim **verified** (you read the primary source), **reported** (a secondary source said so), or **guess**. Put the date you read it. Godot and tool versions move fast, so state the version each answer applies to, and check it against **Godot 4.8**.
3. Prefer things that run on this setup: **WSL2 Linux plus Windows `Godot.exe`**, GDScript, no paid subscription unless the saving is large. Give a price whenever a tool costs money.
4. Do **not** edit game code or content. Reading the repo is fine and expected. If you want to try something, do it in a scratch folder and say so.
5. Where options exist, give a table (option, what it gives us, cost, risk) and then **one recommendation with a reason**. Say what you would try first and how long it would take.
6. Write the result to `docs/research/results/22-ui-and-hud-implementation.md`. Start it with a "Read this first" box of at most three lines (the answer, the confidence, the one next step). Then findings, then the recommendation, then a list of every source. Keep plain words; define each term the first time.
7. If something here is wrong or already solved in the repo, say so first. Do not research what we already have.
