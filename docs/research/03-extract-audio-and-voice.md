# Research brief 03: Get each character's sounds, voice lines and music ready to use

> **Read this first.** One research task for a background agent. Question: What is the fastest reliable way to turn HSR's Wwise audio (sound banks and `.pck` packs) into named `.wav` / `.ogg` files mapped to each move and hit, and can we do it for all characters? Priority: **High**. Write the answer to `docs/research/results/03-extract-audio-and-voice.md`.

- Area: Pipeline / Audio
- Status: not started
- Date written: 2026-12-14

## The question
What is the fastest reliable way to turn HSR's Wwise audio (sound banks and `.pck` packs) into named `.wav` / `.ogg` files mapped to each move and hit, and can we do it for all characters?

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
- Helpers exist in `tools/hsr_audio/`: `akpk.py` (reads the AKPK pack format), `extract_pck.py`, `resolve_event.py` (event name to sound), `event_hash_check.py`, `scan_strings.py`, `dump_welt_audio_names.py`.
- Welt's moves already play their own HSR sounds through new skin sound tables (latest commit `fd6923c`). Audio assets live in `assets/audio/` (`welt/`, `sfx/`, `music/`); a README is in `assets/audio/README.md`. Data: `content/audio/audio.tres`; code in `game/audio/`.
- The rest of the game's sounds are placeholders made by `tools/make_placeholder_sounds.py` and `make_swoosh_sounds.py`.

## Gaps we see
- Only Welt is done, by hand. We do not know how to find "which sound belongs to which move" for other characters without guessing.
- Voice lines (selection, attack shouts, ultimate lines) and per-language voice banks are untouched.
- No music: we have no battle track, menu track or ultimate sting.
- Wwise events carry **timing, layering, randomisation and bus rules** (several sounds per event, random pick, pitch jitter). We flatten them to single files and lose that.
- Unknown: legal-style is out of scope, but what **formats and tools** (vgmstream, wwiser, ww2ogg, `bnkextr`) are current and which work from WSL.

## What we need you to find out
1. The current best tools for unpacking Wwise `.pck` / `.bnk` / `.wem` (vgmstream, wwiser, others), versions, and exact commands. Do they run in WSL?
2. How to map a **character move to its Wwise events** automatically (naming rules in HSR, event hash lookup, the audio-event ids in animation or effect prefabs). Can the effect prefabs and animation clips tell us which event fires at which time?
3. How to preserve a Wwise event's behaviour (random containers, layered sounds, pitch / volume randomisation) in Godot (`AudioStreamRandomizer`, `AudioStreamPlaylist`, buses).
4. Voice lines: how they are organised per character and language, how to export, and how a turn-based game uses them (selection, attack, ultimate, low HP, win).
5. Music: where the battle, menu and boss tracks live in the game files, how to extract, and how a game does adaptive music (layers or stems that change by state) in Godot.
6. A short plan for exporting a **new character's full sound set in one command**.

## Good places to start
vgmstream and wwiser repos and docs, Audiokinetic Wwise documentation (events, containers, SoundBank format), Godot audio docs, the `tools/hsr_audio/` scripts in this repo.

## How to do this research (rules for the research agent)
1. Use **primary sources**: official docs, source code and issue trackers, release notes, the author's own repo, first-party talks and papers. Blogs and videos only as pointers to a primary source, and say so when you used one.
2. Every claim gets a source link. Mark each claim **verified** (you read the primary source), **reported** (a secondary source said so), or **guess**. Put the date you read it. Godot and tool versions move fast, so state the version each answer applies to, and check it against **Godot 4.8**.
3. Prefer things that run on this setup: **WSL2 Linux plus Windows `Godot.exe`**, GDScript, no paid subscription unless the saving is large. Give a price whenever a tool costs money.
4. Do **not** edit game code or content. Reading the repo is fine and expected. If you want to try something, do it in a scratch folder and say so.
5. Where options exist, give a table (option, what it gives us, cost, risk) and then **one recommendation with a reason**. Say what you would try first and how long it would take.
6. Write the result to `docs/research/results/03-extract-audio-and-voice.md`. Start it with a "Read this first" box of at most three lines (the answer, the confidence, the one next step). Then findings, then the recommendation, then a list of every source. Keep plain words; define each term the first time.
7. If something here is wrong or already solved in the repo, say so first. Do not research what we already have.
