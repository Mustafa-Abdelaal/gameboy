# Research briefs

> **Read this first.** Each file here is one self-contained research task for a background research agent. Give the agent one file, it writes its answer to `docs/research/results/`. Start with the **High** priority ones: they feed the golden battle (`docs/roadmap.md`).

**Animation has its own set:** 48 topics in [`animation/`](animation/README.md), added 2026-12-22.

## How to use
1. Pick a brief. Send its path to the research agent (for example "do `docs/research/01-extract-models-and-animations.md`").
2. The agent writes `docs/research/results/<same name>.md` with sources.
3. Bring the result back to a planning session. Decisions the owner makes go to `docs/decisions/`; plans go to `docs/specs/`.
4. Update the Status column here when a brief is done.

Every brief repeats a short project summary, so each file works alone. Rules for the agent (primary sources, source marks, no code edits) are inside each file.

## All briefs

| File | Area | Priority | What it answers | Status |
|---|---|---|---|---|
| [`01-extract-models-and-animations.md`](01-extract-models-and-animations.md) | Pipeline | High | Get full models and animations out of the game files, faster and with nothing lost | done 2026-12-14, see [`results/01-…`](results/01-extract-models-and-animations.md); a second independent run is in [`results/01b-…`](results/01b-extract-models-and-animations-second-run.md) |
| [`02-extract-vfx-and-particles.md`](02-extract-vfx-and-particles.md) | Pipeline / VFX | High | Get the full visual effects (VFX) out of the game, including particle numbers | done 2026-12-14, see [`results/02-…`](results/02-extract-vfx-and-particles.md) |
| [`03-extract-audio-and-voice.md`](03-extract-audio-and-voice.md) | Pipeline / Audio | High | Get each character's sounds, voice lines and music ready to use | done 2026-12-14, see [`results/03-…`](results/03-extract-audio-and-voice.md) |
| [`04-godot-import-quality-and-cost.md`](04-godot-import-quality-and-cost.md) | Pipeline | High | Import characters into Godot at higher quality and lower cost | done 2026-12-14, see [`results/04-…`](results/04-godot-import-quality-and-cost.md) |
| [`05-rebuild-effects-in-godot.md`](05-rebuild-effects-in-godot.md) | VFX | High | Build the effects in Godot: particles, trails, slash arcs, shockwaves | done 2026-12-14, see [`results/05-…`](results/05-rebuild-effects-in-godot.md) |
| [`06-toon-shader-and-hsr-look.md`](06-toon-shader-and-hsr-look.md) | Rendering | High | Make Godot characters look like HSR: toon shading, outlines, face shadow | done 2026-12-14, see [`results/06-…`](results/06-toon-shader-and-hsr-look.md) |
| [`08-godot-mcp-and-tooling.md`](08-godot-mcp-and-tooling.md) | Tooling | High | Godot MCP servers and editor tooling: better than our setup? | done 2026-12-14, see [`results/08-…`](results/08-godot-mcp-and-tooling.md) |
| [`09-render-post-processing-and-lighting.md`](09-render-post-processing-and-lighting.md) | Rendering | High | Post-processing and lighting for the obsidian arena look | done 2026-12-14, see [`results/09-render-post-processing-and-lighting.md`](results/09-render-post-processing-and-lighting.md) |
| [`10-impact-frames-hit-stop-and-game-feel.md`](10-impact-frames-hit-stop-and-game-feel.md) | Feel | High | Game feel: impact frames, hit-stop, shake, squash and flash | done 2026-12-14, see [`results/10-…`](results/10-impact-frames-hit-stop-and-game-feel.md) |
| [`12-ultimate-cinematics.md`](12-ultimate-cinematics.md) | Cinematics | High | Ultimate cut-ins and finisher cinematics, cheap to author | done 2026-12-14, see [`results/12-…`](results/12-ultimate-cinematics.md) |
| [`13-animation-quality-and-retargeting.md`](13-animation-quality-and-retargeting.md) | Animation | High | Animation quality: blending, additive layers, IK, retargeting, hit reactions | done 2026-12-14, see [`results/13-…`](results/13-animation-quality-and-retargeting.md) |
| [`16-enemy-and-creature-models.md`](16-enemy-and-creature-models.md) | Art sourcing | High | Enemy and creature models: where to get good ones, and AI 3D generation | done 2026-12-14, see [`results/16-…`](results/16-enemy-and-creature-models.md) |
| [`24-visual-testing-and-capture.md`](24-visual-testing-and-capture.md) | Tooling | High | Automated visual checks and capture without stealing the owner's screen | done 2026-12-14, see [`results/24-…`](results/24-visual-testing-and-capture.md) |
| [`29-godot-4-8-whats-new-for-us.md`](29-godot-4-8-whats-new-for-us.md) | Tooling | High | What is new in Godot 4.5 to 4.8 that helps this project | done 2026-12-14, see [`results/29-…`](results/29-godot-4-8-whats-new-for-us.md) |
| [`07-cloth-hair-and-physics-bones.md`](07-cloth-hair-and-physics-bones.md) | Animation | Medium | Cloth, hair, belts and coat tails that move naturally | done 2026-12-14, see [`results/07-…`](results/07-cloth-hair-and-physics-bones.md) |
| [`11-camera-direction-turn-based.md`](11-camera-direction-turn-based.md) | Camera | Medium | Camera direction for a turn-based fight (and whether to use Phantom Camera) | done 2026-12-14, see [`results/11-…`](results/11-camera-direction-turn-based.md) |
| [`14-animation-sources-and-motion-generation.md`](14-animation-sources-and-motion-generation.md) | Animation | Medium | Where to get more animation: libraries, motion capture, and AI motion generation | done 2026-12-14, see [`results/14-…`](results/14-animation-sources-and-motion-generation.md) |
| [`15-enemy-design.md`](15-enemy-design.md) | Design | Medium | Enemy design: types, readability, telegraphs and weaknesses | done 2026-12-14, see [`results/15-…`](results/15-enemy-design.md) |
| [`17-power-and-skill-design.md`](17-power-and-skill-design.md) | Design | Medium | Power and skill design: kits, ultimates, archetypes and fantasy | done 2026-12-14, see [`results/17-…`](results/17-power-and-skill-design.md) |
| [`21-sound-design-and-music.md`](21-sound-design-and-music.md) | Audio | Medium | Sound design and music for the golden battle | done 2026-12-14, see [`results/21-…`](results/21-sound-design-and-music.md) |
| [`22-ui-and-hud-implementation.md`](22-ui-and-hud-implementation.md) | UI | Medium | HUD and UI: sleek tactical style built in Godot | done 2026-12-14, see [`results/22-…`](results/22-ui-and-hud-implementation.md) |
| [`23-stage-and-environment-art.md`](23-stage-and-environment-art.md) | Art | Medium | Stages and arenas: real environments instead of a green field | done 2026-12-14, see [`results/23-…`](results/23-stage-and-environment-art.md) |
| [`25-agent-workflow-for-game-dev.md`](25-agent-workflow-for-game-dev.md) | Process | Medium | How to run AI agents on a game project cheaply and well | done 2026-12-14, see [`results/25-…`](results/25-agent-workflow-for-game-dev.md) |
| [`27-original-characters-and-art-style.md`](27-original-characters-and-art-style.md) | Art | Medium | Going original: making our own characters (art path, not licences) | done 2026-12-14, see [`results/27-…`](results/27-original-characters-and-art-style.md) |
| [`30-dev-tools-for-tuning.md`](30-dev-tools-for-tuning.md) | Tooling | Medium | In-game and editor tools for tuning feel and content | done 2026-12-14, see [`results/30-…`](results/30-dev-tools-for-tuning.md) |
| [`18-combat-depth-break-weakness-turns.md`](18-combat-depth-break-weakness-turns.md) | Design | Low | Combat depth: weakness, break, turn manipulation and statuses | done 2026-12-14, see [`results/18-…`](results/18-combat-depth-break-weakness-turns.md) |
| [`19-roguelike-run-and-economy.md`](19-roguelike-run-and-economy.md) | Design | Low | The run: node map, shop, rewards and pacing | done 2026-12-14, see [`results/19-…`](results/19-roguelike-run-and-economy.md) |
| [`20-balance-and-simulation.md`](20-balance-and-simulation.md) | Design / Tools | Low | Balance workflow: simulation, formulas and tuning by data | done 2026-12-14, see [`results/20-…`](results/20-balance-and-simulation.md) |
| [`26-performance-and-export.md`](26-performance-and-export.md) | Engineering | Low | Performance and building a real game build (Windows, maybe more) | done 2026-12-14, see [`results/26-…`](results/26-performance-and-export.md) |
| [`28-multiplayer-friend-trial.md`](28-multiplayer-friend-trial.md) | Engineering | Low | Friend trial by code: how to let a friend play | done 2026-12-14, see [`results/28-…`](results/28-multiplayer-friend-trial.md) |

## Priority in plain words
- **High**: blocks or strongly shapes the golden battle (look, effects, camera, animation, extraction, tooling).
- **Medium**: improves quality or prepares later phases.
- **Low**: systems that are frozen until phase E of the roadmap; research now only so the plan is ready.

## Suggested order for the first round
1. `29-godot-4-8-whats-new-for-us` and `08-godot-mcp-and-tooling` (cheap, may change how everything else is done).
2. `02-extract-vfx-and-particles`, `01-extract-models-and-animations`, `03-extract-audio-and-voice` (the extraction route decides what we can build).
3. `06-toon-shader-and-hsr-look`, `09-render-post-processing-and-lighting`, `05-rebuild-effects-in-godot` (the look).
4. `10-impact-frames-hit-stop-and-game-feel`, `12-ultimate-cinematics`, `13-animation-quality-and-retargeting` (the feel).

## After a result lands (the flow, set 2026-12-14)

A result is advice from a background agent, not a decision. Most of them say "medium confidence, nothing was tried on the real game files", so each one gets checked before it becomes work. The steps:

1. **Land.** The agent's result is merged to `main` as `results/NN-<name>.md`. A second run of the same brief is kept next to it as `NNb-...`; it is a free cross-check, not a duplicate to delete.
2. **Digest (Sonnet, one pass per theme).** Four agents read the results of one theme each and write one page per theme to `docs/research/digest/<theme>.md`: what to build, which files it touches, what each item depends on, what it contradicts in another result, what was verified and what is still a guess. Themes: pipeline (01, 01b, 02, 03, 04, 14), look (05, 06, 09), feel and camera (07, 10, 11, 12, 13), tooling and design (08, 15).
3. **Plan (one Opus session).** It reads the four digests, not the 5,000 lines, settles contradictions, and writes `docs/research/BUILD-ORDER.md`: the ordered list of build items (each one a single fresh session with a done-check) plus the owner questions, batched.
4. **Build (fresh session per item).** Sonnet `implementer` by default; Opus `implementer-hard` only for tricky engine work. The first step of every item is the "does it hold" check from the result's own "Next step", on the real game files or the real battle.
5. **Judge.** The owner plays it. Results that were wrong get a line in the digest so the next item does not repeat the mistake.

Quick wins (a bug with a known one-line fix, a data-only change) skip steps 2 and 3 and go straight to a Sonnet session.

**All 30 are answered (2026-12-14) and digested (2026-12-17).** Round 2's four digests: `stage-enemies-characters.md` (16, 23, 27), `sound-ui.md` (21, 22, part of 03), `speed-and-tools.md` (24, 25, 26, 29, 30), `combat-run-later.md` (15, 17, 18, 19, 20, 28). The plan they led to is the four milestones in `BUILD-ORDER.md`. [`results/16b-monster-export-test.md`](results/16b-monster-export-test.md) is a test on the owner's PC that settles result 16's open questions.
