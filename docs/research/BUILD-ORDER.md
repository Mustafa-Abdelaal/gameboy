# Build order

> **Read this first**
> This is the to-do list for the golden stage: one battle as polished as Star Rail. Round 1 (B01 to B25) is done. On 2026-12-17 the last 15 research results were read and the rest was re-planned into four milestones, picture first.
> Next step: start a fresh session and say "Build item M1.1 from `docs/research/BUILD-ORDER.md`". When it's committed, go straight on to the next one.

Written 2026-12-14, re-planned 2026-12-17. Sources: the eight digests in `docs/research/digest/`. Item codes (`M1.1`, `B01`, `D03`) are defined in this file only; codes such as `S1` or `U1` in a "Details" column are defined in the digest named beside them.

## The golden stage: four milestones (set 2026-12-17)

**The goal, in the owner's words:** one complete battle with all its effects, sound and animation, no less polished than a working Star Rail battle. After that, only two jobs are left: the character pipeline (to add heroes and enemies sideways) and the roguelike run.

**Why the order changed.** Items B01 to B25 and D01 went fast (26 items, about 13 hours of actual work, spread over 65 hours). It felt slow because most of them fixed things under the surface, while the floor, the backdrop and the enemies, which fill most of the screen, were never on the list: the research about them wasn't read yet when this file was written. So the new rule is **picture first**: what fills the screen comes before what fine-tunes it.

### The golden battle, decided

| Part | Pick | Why |
|---|---|---|
| Heroes | Welt, Archer, Mydei, Saber. Welt leads: every new thing is built on him first | The owner asked for the other three to get everything Welt got (2026-12-17). This undoes the autonomous run's switch to Kael Ashbrand, who is still an orange mannequin |
| Enemies | Three Antimatter Legion fighters: `AML_Minion02_00` (twin blades), `AML_Minion03_00` (floating, silver), and `AML_Elite01_00` as the big one | They're in the owner's reference still, the export is proven, and they have broken-state clips (`results/16b-monster-export-test.md`) |
| Enemy numbers | Reuse the stats and rules of enemies that already exist. The two small ones carry 2 layers, the elite 3 | No new systems. With layers, the break moment (the enemy staggers and loses its turn) happens on screen |
| Stage | The obsidian duel arena | It's the look in `docs/art/target.md`; shaders and numbers exist in `results/23-scratch/` |
| Camera | The low idle shot (`idle_flat`) as the starting point | The art target asks for a low over-the-shoulder angle; today's shot looks down at the floor |

### How to work through it

- **Every item must change what the owner sees or hears**, except the few in "Speed first". If an item can't name the change, it waits.
- **Tests only for rules and data.** For looks: one capture, one check for broken things, done. Tests were 43% of the code added in round 1.
- **Chain the items.** When one is committed, start the next one; don't wait for the owner between items. The owner is needed only at the four gates.
- **Two lanes at once.** Lane 1 (stage, enemies, HUD, sound, ultimate) and lane 2 (Archer, Mydei, Saber). Commit by explicit path.
- **Sizes** are small, medium or large. In round 1 an average item took about 30 minutes of work, and the largest about 2 hours; the old "agent hours" were far too high.

### Speed first (do these before or beside milestone 1)

| Code | Item | Details | Size |
|---|---|---|---|
| T1 | Faster pictures: skip drawing the frames before the wanted moment, and make the same command give the same picture. About 41 s down to 8 s per still in the research test. The saved patch no longer applies; redo it by hand. Wait until `D02` is committed (same files) | `digest/speed-and-tools.md`, item 3 | medium |
| T2 | The F10 panel replays the move by itself after a slider is released, and can loop it. Needed before gate 1's tuning | `digest/speed-and-tools.md`, item 4 | medium |
| T3 | Block `git add -A`, `git add .` and `git commit -a` in the project settings, since sessions share this folder | `digest/speed-and-tools.md`, item 2 | small |

### Milestone 1: the screenshot

Done when one still of the battle, HUD included, could pass for a finished game.

| Code | Item | Details | Size | Done when |
|---|---|---|---|---|
| M1.1 | Obsidian floor, night sky and light; rehearsal moves off the marsh | `digest/stage-enemies-characters.md`, S1 | medium | Capture of Welt on the new floor |
| M1.2 | First enemy in the game: `AML_Minion03_00`, with toon shader, outline, and idle, hit, attack, broken and death clips. Extend the export script to take monster folders. **Check first:** its `.anim` clips play on the model without twisting | `results/16b-monster-export-test.md` | large | It replaces the box robot in rehearsal and plays all five |
| M1.3 | The other two enemies the same way | same | medium | Three enemies in one capture |
| M1.4 | The golden encounter (`content/encounters/golden.tres`: three enemies, new stage) that rehearsal can also load, and the low idle camera | `idle_flat.tres`; B20's framing test | small | Capture beside the Star Rail reference still; framing test passes |
| M1.5 | Arena and backdrop: raised disc, gold-capped pylons, dark shards and spires, floating light rings | stage digest, S2 | medium | Wide capture shows depth, nothing inside the battle circle |
| M1.6 | HUD look: dark cut-corner panels, Saira font, no text under 18 px | `digest/sound-ui.md`, U1 and U2 | large | Before and after captures |
| M1.7 | Real faces: hero and enemy portraits and skill icons from the game files, in the cards, turn order and action buttons | `results/16b-monster-export-test.md`, "Also found" | small | No letter circles left |

**Gate 1 (owner, 10 minutes):** look at the still. Say what still looks cheap. Pick the idle camera.

### Milestone 2: one full round

Done when a hero's turn and an enemy's turn both look and sound finished.

| Code | Item | Details | Size | Done when |
|---|---|---|---|---|
| M2.1 | Sound mix: limiter, music down, hits get louder by weight, smooth dip under big moments | sound digest, S1 | medium | Every light hit is heard over the music; nothing clips |
| M2.2 | Welt's light and heavy moves get their own timing, camera and effects. Today both timelines are copies of the basic attack's | `results/02-vfx-decode/`, `SceneFx` | large | Each move reads differently in a capture strip |
| M2.3 | Enemy turns: a short wind-up the player can read (looks only, no new charge rule), attack clip, camera from the hero's side, hit effect, the hero reacts | `docs/art/target.md` pace budget (1.2 to 1.5 s) | large | Both small enemies and the elite attack this way |
| M2.4 | The break moment: stagger clip, short slow motion, loud sound, the enemy stays down until it recovers | combat digest, G1 | medium | Capture strip of a break |
| M2.5 | The kill: death clip, dissolve, last-hit slow motion | `docs/polish-checklist.md` | medium | No enemy sinks into the floor any more |
| M2.6 | Enemy sounds and Welt's voice lines from the game files, with a Voice channel. **Check first:** his voice events can be found in the voice pack (never tried) | sound digest, V1 | large | Welt speaks on skill and ultimate |
| M2.7 | Damage numbers in the new font, and a "Blocked" pop for 0-damage hits | sound digest, U4; combat digest, G3 | small | Readable over bright effects |

**Gate 2 (owner, about 1 hour):** tune Welt's three moves with the F10 panel (this is the old `O1` and `O3`), and play a few rounds.

### Milestone 3: the ultimate

Done when Welt's ultimate is the moment you'd show a friend.

| Code | Item | Size |
|---|---|---|
| D02 | Party ultimates on the cue player (being built 2026-12-17) | medium |
| D03 | Takeover: HUD gone, stage goes dark, gold spotlight, speed lines, wipe. Includes the music dip so the ultimate is the loudest thing in the fight | large |
| D04 | Three camera moves: face close-up, sweep, impact | medium |
| D05 | Live close-up of the face | small |
| D08 | Face expressions (`Emo_*` clips), so the close-up isn't a frozen face. Moved up, because `D05` needs it | large |
| M3.1 | Welt's own ultimate effects at full loudness, from his decoded effect files | large |
| D06 | Target slow motion after the big hit | small |
| D07 | Skip button, and a short version after the first time | medium |

**Gate 3 (owner, 30 minutes):** play the ultimate, tune it.

### Milestone 4: the whole fight

Done when the owner plays the battle from start to victory and has nothing left to point at.

| Code | Item | Size |
|---|---|---|
| M4.1 | Archer, Mydei and Saber get the toon look, outline, weapon and cloth (lane 2, already started) | large, three times |
| M4.2 | Their effects, sounds, voice and ultimates, one hero per item | large, three times |
| M4.3 | Battle start: enemies arrive with their entrance clips, camera sweeps in, HUD slides on | medium |
| M4.4 | Victory: the music ends cleanly, jingle, victory poses, result panel | medium |
| M4.5 | Music: try Star Rail's battle music; if it can't be pulled out, keep today's loop | medium |
| M4.6 | Action buttons, bars and target marks in the new HUD style; shapes as well as colours | medium |
| D13 | Heads turn toward who they hit or who hits them | medium |
| D14 | Frame-time check on the owner's graphics card (`O2`, 5 minutes), then fix what's slow | medium |

**Gate 4 (owner):** play it three times, write down everything that bothers you. One round of fixes, then one more. Then the golden stage is **done**.

### After the golden stage

1. **Character pipeline.** One command takes a Star Rail hero or enemy from the game files to ready. Proof: a fifth hero and a fourth enemy with no new game code. 90 enemies have a complete clip set, so variety won't be the limit.
2. **The run.** Order in `digest/combat-run-later.md`: fix the balance bot first, then the economy, then deeper combat (weaknesses, turn shifting), then the friend trial.

### What happened to the other phase D items

| Code | Was | Now |
|---|---|---|
| D01 | Lighting presets | done |
| D09 | Sound timeline from the datamine | Later, with the character pipeline. For Welt, placing sounds by ear is enough |
| D10 | Sound variety kept on export | Later, with the character pipeline |
| D11 | Plated Sentinel, enemy colours | Later. The Sentinel isn't in the golden battle any more, and real enemies bring their own colours |
| D12 | Role badge on enemy nameplates | Later, with deeper combat |
| D15 | Smoother blending into hit clips | Only if the owner finds hit reactions late |

## How to use this list

- **One item, one fresh context.** Start with: "Build item `<code>` from `docs/research/BUILD-ORDER.md`. Read the details it names first." To chain items, the main session hands each one to a fresh `implementer` and starts the next when it's committed.
- **First step of every item:** the "check first" in its row or its digest. If the check fails, stop, write one line under "Results that were wrong" at the bottom of this file, and tell the owner.
- **Model:** Sonnet (`implementer`) by default, with high effort for the large items. An independent Opus review (`code-reviewer`) only for `D02` and `D03`. `test-runner` runs the checks, `visual-qa` looks at captures. The session the owner opens reads every diff.
- **Last step of every item:** `tools/verify.sh` green, one short line in `docs/STATE.md` (details go in `docs/state-log.md`), commit by explicit path.
- **The number rule still holds:** every look or feel number an item adds goes in a `.tres` under `content/`, never in code.

## Decisions settled in round 1

These were the disagreements between research results. The owner asked the planning session to pick, so each is decided. All of them can be undone later.

| Question | Pick | Why, in plain words |
|---|---|---|
| Which effect system? Our own `SceneFx` (already plays Welt's basic hit) or result 05's new `VfxDef` library | **Keep `SceneFx`** and grow it (palette, ring and arc shapes, shared materials) | It already works on screen and covers the main part of result 05's plan. Building a second system would mean porting the Welt hit for nothing. Every effect is a scene with a `SceneFx` node: the effect style's `hit_scene` plays it today, and a timeline `vfx` cue can spawn the same scene later. |
| How to freeze time for hit-stop | **One time factor per fighter** that drives the clip and the cloth together (result 07) | Today hit-stop stops the clip but the coat tail keeps swinging 31 cm during the freeze. One factor fixes that, and the later "slow the targets" cue uses the same knob. |
| How to draw the impact frame (the 1 to 2 frames of black ink on white paper) | **Stencil build (result 10), crits, kills and ultimate finishers only.** If it fails its check, fall back to the compositor route | The overlay route (result 09) turns a lit floor and pale skin white. Result 09 admits this itself. |
| Glow threshold 1.0 stops the hit flash and Welt's effects from glowing | **Raise the threshold and give `SceneFxLayer` a brightness boost in the same item** (`B06`) | Only colours brighter than 1.0 glow after the change. Doing both together means the Welt hit never loses its glow. |
| The 30 fps clip bake bug | **Fix it first among the pipeline items** (`B04`), passing the frame rate down to the function that bakes | Every fast swing carries only 30 fps motion today. Each later clip item builds on this one. |
| The `ClothBack` coat bone: keep its baked keys or let physics drive it | **Physics drives it, plus body colliders** (result 07) | Result 07 measured the real model: the baked keys sit 80 to 96 degrees off and are broken. Result 01's automatic finder waits until a second hero has the same problem. |
| Git-ignore the Mixamo and Star Rail files | **No** | The owner's rule: nothing that belongs to the game is git-ignored. |
| Effect look for Welt's basic hit: Star Rail's purple black hole or the art target's cyan and gold | **Keep Welt's purple** | It's Welt's own identity and the owner already built it. Cyan and gold stay the default for other heroes. |
| Shake: one capped "trauma" value (result 10) or keyed camera moves (result 11) | **Both, as layers.** Keyed moves set where the camera is; trauma adds the shake on top, with one cap on total roll | They don't really collide. Result 10's claim that shake has no cap is half wrong: the count is capped at 8 (`camera_director.gd:28`), only the strength isn't. |
| Ultimate camera shots | **Three camera-move files** (result 11), not three hard-coded shots (result 12) | No new hard-coded names and no change to the camera shot validator. |
| Ultimate dim | **Blend a lighting preset** (result 09), timed by a cue (result 12) | The toon shader turns the engine's ambient light off, so dimming one light would miss the characters. |
| Hit flash: an extra material pass or a setting inside the toon shader | **Inside the toon shader**, once it exists (`B15`). Until then, the existing pass at full white (`B07`) | No extra draw per mesh. |
| Order of the bone helpers on one skeleton (hit blending, head look-at, squash, cloth) | **Hit blending, look-at, squash, cloth last**, set in one place in `combatant_view.gd` (`B09`) | Cloth must react to the final pose. |
| Tonemap | **AgX** (`B06`), with before and after pictures for the owner | It stops bright spots clipping to flat white. Colours come out slightly less saturated; one value switches it back. |
| How far to push the Star Rail toon look | **Body, hair and face shader first; ink outline only after the owner sees it** | The body shader is the biggest visible gain. The outline doubles the draw cost of every character. |
| Hollow Sentinel identity (not in the golden battle since 2026-12-17) | **Plated**: no shield layers, a flat cut of 30 (`D11`) | Then "use Heavy on the Sentinel" is a clear lesson. Today half the heroes prefer Light and half Heavy, so the player learns nothing. |
| Enemy colours (shape-built enemies only) | **Bronze for grunts, steel blue for guards**, gold and white kept for heroes and the boss (`D11`) | Easy to change in the skin files. |
| Ultimate length | **Full version the first time in a battle, a short 2 s version after**, with a setting to always show the full one | Matches Star Rail and keeps repeat turns quick. |
| Face close-up in ultimates | **Live 3D close-up of the model** | Nothing to draw, matches the reference stills. |
| Sound timeline from a fan datamine (TurnBasedGameData) | **Use it**, pinned to one commit with a local copy | Guessing event names already fails for Mydei and Archer. |
| Cascadeur ($19 a month) for retiming clips | **Not now.** Blender first | Costs money; buy only if two retimed clips still look floaty. |
| Live-game tool for agents (godot-mcp-runtime) | **Not now**, parked under "Later" | It can't start rehearsal mode and can't judge feel. The screenshot route covers broken-thing checks. |
| Floor reflections | **Off** until the owner's frame time is measured (owner step `O2`) | They cost 4.5 to 10 ms on weak cards. |

Two digest claims turned out wrong while planning:
- **"Only the owner can re-export Welt."** The export tool runs from WSL here (`hsr-export` skill), and the light maps, warm and cool ramps and material tables are already on disk in `C:\Users\Mustafa\Downloads\hsr\welt\avatar_00\textures`. Our pipeline only copied the colour images. `B14` copies the rest. Only the face shadow map may still need a search in the asset map.
- **"The clip facts need the owner's PC."** The same folder holds Welt's 84 `.anim` files, so `B04` runs those searches itself.

## Round 1, finished: B01 to B25 (Welt's basic attack)

Sizes are agent hours. "Digest" is the page with the full item text and its "does it hold" check.

### Stage 0: green checks first

| Code | Item | Digest | Model | Size | Done when |
|---|---|---|---|---|---|
| B01 | Short failure output: `tools/verify.sh` and `tools/test.sh` print only the failing lines and the path of the full log | tooling-design 1 | Sonnet | 1 | A failing run prints under 5 KB and the log path |
| B02 | Fix the one red test, `test_tweak_hero_attack_in_data_raises_damage` (`tests/unit/combat/test_damage.gd:85`; 272 of 273 pass on 2026-12-14). Find the cause; don't retune shipped balance to make it pass | tooling-design 2 | Sonnet | 1 | `tools/verify.sh` fully green |

### Stage 1: bugs under the body and the clips

| Code | Item | Digest | Model | Size | Done when |
|---|---|---|---|---|---|
| B03 | Turn on clip blending (drop `_anim.stop()` in `_play_clip`), retune blend times in `motion_smoothing.tres`, add the "blend really happens" test, check no hit mark in `content/clip_marks/` sits under 0.12 s | feel: first three items | Sonnet, high effort | 4 | The test fails with `stop()` put back and passes without it; a capture of Welt's basic shows no snap |
| B04 | Real frame rate for clips: first run the seven clip-fact searches on Welt's `.anim` files in `Downloads\hsr\welt\avatar_00\anim`; then pass the frame rate into the bake in `tools/anim/import_clip.gd` (line 222), fix the BVH speed in `tools/blender/anim_to_glb.py`, re-import Welt's clips | pipeline: first three items | Sonnet | 3 | `Ani_Skill02` re-imported with fewer than half its keys on a straight line; rehearsal still plays |
| B05 | Data quick wins: Welt coat tail colliders (`welt_cloth.tres`), battle sun with 2 shadow splits at 20 m, colour textures compressed (only `*_Color.png`, never light maps or ramps) | feel: coat tail colliders; pipeline: sun shadow, texture compression | Sonnet | 1.5 | Captures of the dash back (no coat through the back) and of the floor shadows, checked by `visual-qa` |

### Stage 2: base look

| Code | Item | Digest | Model | Size | Done when |
|---|---|---|---|---|---|
| B06 | Render settings: AgX tonemap, 4x edge smoothing, glow threshold 1.0, no shine on the rim light. Tonemap and glow values live in stage data. Same session: a brightness boost field on `SceneFxLayer` so Welt's hit still glows | look 1 | Sonnet | 2 to 3 | Before and after captures of the battle and of Welt's hit saved in `docs/research/captures/` for the owner |
| B07 | Pure white hit flash: the 0.6 at `combatant_view.gd:602` moves into `feedback.tres`, 1.0 for heavy hits and up, hold and fade frames per tier | feel: pure white hit flash | Sonnet | 1 | A crit in rehearsal reads white under AgX (capture) |
| B08 | `SceneFx` warm-up: one shared material per look, and effect meshes drawn once on the battle's loading frame so the first hit doesn't stall. (Its numbers already moved into `SceneFxLayer` on 2026-12-14.) | look 4 (SceneFx notes), look 15 | Sonnet | 2 | The first hit in a fresh battle shows no shader compile in the pipeline monitors |

### Stage 3: feel core

| Code | Item | Digest | Model | Size | Done when |
|---|---|---|---|---|---|
| B09 | One clock for clip and cloth: each fighter gets a time factor (0 frozen, 0.2 slowed) that drives its `AnimationPlayer` and skeleton by hand. `freeze_body` uses it. Fix the bone helper order in one place. Queued clips, `animation_finished` and hit marks must still work | feel: one clock, section 4 "clock" and "skeleton modifiers" | **Opus**, Opus review | 4 to 5 | Welt frozen for 12 frames: coat doesn't move, swing resumes with the same momentum; all battle tests green |
| B10 | Spring bone centre ("relative to the character"), wind as data, `reset()` after `place()` | feel: spring bone centre | Sonnet | 2 | Two dashes: coat swing smaller with the centre setting (numbers in the report) |
| B11 | One shake budget: one capped trauma value, mostly rotation; stop the second `camera_punch` when a timeline already shakes; cap total roll | feel: one shake budget | Sonnet | 3 | Total camera offset on a crit is no bigger than today's (logged before and after) |
| B12 | Victim shake during hit-stop, plus squash and knockback on imported models, both on the new clock | feel: victim shake, squash and knockback | Sonnet | 3 | Slow-motion capture of a heavy hit: target jitters and squashes, weapon and effects follow |
| B13 | Move timelines for light, heavy, ranged and ultimate moves, starting as copies of `basic_melee.tres`. **Done 2026-12-16** for light, heavy and ranged; hero ultimates wait for `D02`, which takes them off their own cinematic clock | feel: move timelines | Sonnet | 3 | Every Welt move in rehearsal plays through the cue player (basic, light and heavy; the ultimate after `D02`) |

**Owner checkpoint 1** (`O1`, 20 minutes): play Welt in rehearsal. See "Owner steps" below.

### Stage 4: the Star Rail look on Welt

| Code | Item | Digest | Model | Size | Done when |
|---|---|---|---|---|---|
| B14 | Bring in the toon textures: copy light maps, ramps and material tables from `Downloads\hsr\welt\avatar_00\textures` into `assets/characters/welt/`, set their import (lossless, no mipmaps on ramps and tables, alpha untouched); search the asset map for the face shadow map; open `Avatar_Welt_00_Model_Chara.fbx` straight in Godot and count blend shapes, vertex colours, tangents and bones | look 3, 4, 5; pipeline: FBX test | Sonnet | 3 | Textures committed with the right import; a short report of what the FBX holds and whether its tangents are smoothed normals |
| B15 | Body and hair toon shader and a `ToonPreset` resource picked by the skin; stage rim and ambient reach the shader as global values; the stage rim light kept off characters; hit flash moves into the shader. **Done 2026-12-16**; captures in `docs/research/captures/b15/` | look 6, 9; section 3 "hit flash route" | Sonnet high effort, Opus review | 5 | Battle-distance and close-up captures of Welt for the owner to judge |
| B16 | Face shadow shader fed by the head bone | look 7 | Sonnet | 3 | Head turned left and right in a test scene: shadow stays on the right cheek |
| B17 | Ink outline, only if the owner asks for it after `B15`. **Done 2026-12-16**; captures in `docs/research/captures/b17/` | look 8 | Sonnet | 4 | Outline 1 to 2 pixels at battle distance, hair tips not fat |

### Stage 5: camera

| Code | Item | Digest | Model | Size | Done when |
|---|---|---|---|---|---|
| B18 | Camera move keys: `CameraKey` and `CameraMove` resources, a `camera_move` cue, orbit paths, the six fixed shot names moved into data. May take two sessions. **Done 2026-12-17** | feel: camera move keys | Sonnet high effort, Opus review | 7 | Orbit around one party slot in rehearsal stays on its circle; shake and field-of-view kick still layer on top |
| B19 | Basic attack whip-pan as the first camera move **Done 2026-12-17**; capture in `docs/research/captures/b19/` | feel: whip-pan | Sonnet | 2 | Capture strip of the basic attack |
| B20 | Framing test with HUD boxes as data; fix the bad five-enemy framings; capture today's idle shot and the flatter candidate side by side **Done 2026-12-17**; captures in `docs/research/captures/b20/` | feel: framing test, idle framing | Sonnet | 3 | Test passes; two captures in `docs/research/captures/` for the owner |

### Stage 6: effects

| Code | Item | Digest | Model | Size | Done when |
|---|---|---|---|---|---|
| B21 | **Done 2026-12-17** Decode Welt's particle dumps into timing numbers (script from result 02's appendix, run on the dump folder on the PC) | pipeline: decode the particle dumps; stuck block | Sonnet | 1.5 | `summary.json` with mostly exact matches for the four `skill01_*` prefabs |
| B22 | **Done 2026-12-17** `SceneFx` shapes: a palette file, a ring shader and a slash arc shader, timings from `B21` | look 14, 16 (rebuilt on `SceneFx`) | Sonnet, high effort | 6 | Welt's basic hit uses the ring; capture checked by `visual-qa` |
| B23 | **Done 2026-12-17** Weapon trail during the travel beat. Built as a general trail any hero with a held weapon can use (skin field `weapon_trail`), switched on for Ashbrand's blade, not on Welt's cane (Welt is another game's character); a custom ribbon, not `Trail3D` (see "Results that were wrong"); capture in `docs/research/captures/b23/` | look 17 | Sonnet | 2 | Capture of frames 6 to 12 of the basic attack |
| B24 | **Done 2026-12-17** Effects section in the F10 tuning panel, and the "effects cover the pose" test | look 18 | Sonnet, high effort | 8, may take two sessions | Test fails a washed-out effect and passes Ashbrand's basic hit |

### Stage 7: impact frame

| Code | Item | Digest | Model | Size | Done when |
|---|---|---|---|---|---|
| B25 | **Done 2026-12-17** Stencil impact frame on crits, kills and ultimate finishers; a settings switch to turn flashes and impact frames off; one shared limit for every large flash: the next may start 0.34 s after the last one ended. If the paper comes out grey or the first show stalls over 100 ms, switch to the compositor route (neither happened, so it stayed on the stencil); captures in `docs/research/captures/b25/` | feel: stencil impact frame, off switch; look section 3 | **Opus**, Opus review | 8 | Capture of Ashbrand's basic attack as a crit (`--rehearse-crit`): black fighters on white paper for 2 frames |

**Owner checkpoint 2** (`O3`, about an hour): the real phase C tuning session.

## Later: the second character and the pipeline (phase E)

Not needed for the golden battle. Pick these up when a second hero goes through the pipeline: the FBX route straight into Godot, reading every clip curve with a drop report, the cane on the weapon bone, one command per character, spotting game updates, import self-checks, smaller clip libraries, 8 clips from free libraries, start-snap and gap checks, pillar and distortion effect layers, a sword user's effect dump, the godot-mcp-runtime trial.

Frozen until phase E: four new enemies and pools, the "heal only if hurt" rule, telegraphs for any enemy, the telegraph data check.

Dropped: git-ignoring game files, the automatic physics-bone finder, the overlay impact frame, the one-light ultimate dim, the hard-coded ultimate shots, shadow meshes for skinned characters, Phantom Camera, the Vefects impact pack.

## Owner steps

| Code | What | When | Time |
|---|---|---|---|
| O1 | Play Welt in rehearsal (`tools/godot.sh run -- --rehearse=welt`, keys 1 to 4, R replays, F6 slow motion). Say what feels off. Try heavy hit-stop at 6 frames, then at 3 (F10 panel), keep the one you like | gate 2 | 20 min |
| O2 | Measure frame time: run one battle and one ultimate with the Monitors tab open, note the GPU milliseconds | any time, needed for `D14` | 5 min |
| O3 | Phase C tuning: Welt's basic attack in rehearsal with the F10 panel until it feels finished. Save writes the numbers to the `.tres` files | gate 2 | 1 hour |
| O4 | Optional: record a few Star Rail ultimates on your PC and run `beats.sh` from result 12 for real beat timings | before `D04` | 30 min |

Picture choices come with the items that make them: AgX or not (`B06`), the toon look (`B15`), the outline (`B17`), the idle framing (`B20`). Each leaves two captures in `docs/research/captures/` for the owner to compare.

## Results that were wrong

One line per wrong claim found while building, so the next item doesn't repeat it.

- Result 16: "take Gnaw Sting (`SW_Minion01_02`) as the Mire Gnawer". It has only one battle clip of its own; see `results/16b-monster-export-test.md`. The same report's clip-name pattern also matches nothing.
- Result 24: the saved capture patch no longer applies (checked 2026-12-17); redo it by hand, see `digest/speed-and-tools.md`.
- The "agent hours" in this file: round 1 took about 13 hours of work for 26 items.

- Result 10: "the camera director has no shake cap". It caps the count at 8; only the strength is uncapped.
- Digests: "re-export Welt on the owner's PC". The textures are already exported; see "Decisions settled here".
- Result 02 (B21): "decode_particles.py decodes the particle dumps with the Unity 2019.4 layout". On the real Welt dump it decodes 0 of 1484 objects exactly (every ParticleSystem reads past the end of its file; every renderer has 128 to 188 spare bytes), for Unity versions 2017.4 to 2022.3. The game uses a changed layout, so B21 is blocked. The script is saved as `tools/hsr/decode_particles.py` for a later layout fix. Fixed 2026-12-17: the script now patches in HSR's extra fields and decodes all 1484 exactly (`docs/research/results/02-vfx-decode/`).
- Result 17 (B23): "Godot 4.8's `Trail3D` draws and freezes on pause." `Trail3D` exists in 4.8 (a `LineBase3D` with `lifetime`, `width`, `emitting`), but it follows one point and keeps its own clock, so it cannot span a blade's base and tip and cannot freeze with one fighter's hit-stop (only with a paused tree). B23 builds the ribbon itself (`game/battle/weapon_trail.gd`, an `ImmediateMesh` ticked by the fighter's own clock). Not checked: whether `Trail3D` draws in the invisible capture.
