# Plan: the golden stage

> **Read this first**
> One complete battle, as polished as a Star Rail battle, cut into slices a fresh session can finish. Nothing here is built yet; the groundwork (B01 to B25, D01, D02) is in `docs/research/BUILD-ORDER.md`.
> Next step: open a session and type `/route golden`. It builds the first open slice and stops.

Written 2026-12-17 from the owner's answers of that day. Slice codes (`G01`) are defined here, `P01` codes in `docs/plans/character-pipeline.md`. Older codes (`M1.1`, `D03`) are in `BUILD-ORDER.md`, kept only because the research digests use them.

## The battle we're building

| Part | Decision |
|---|---|
| Heroes | Welt, Archer, Mydei, Saber. Welt gets every new thing first. Kael Ashbrand is out |
| Wave 1 | Two small Star Rail enemies: the floating silver fighter (`AML_Minion03_00`) and the twin-blade one (`AML_Minion02_00`). Each gets its full set of moves |
| Wave 2 | The boss walks in, same arena, no scene change: Flame Reaver (folder `W4_FireProwler_00`; the name is matched from memory, `P13` confirms it with a picture) |
| Time Eater | Stays in the game, gets bones and moves later (pipeline plan, "Later") |
| Hollow Tyrant | The stock boss is dropped; Flame Reaver takes its place (`G32`) |
| Energy | Heroes start this battle with 70% energy |
| Stage | The obsidian duel arena from `docs/art/target.md` |
| Still frozen | Run, shop, back row, support zone, new combat rules |

## What the owner pointed at, and where it's fixed

| What you see | Why it happens | Slice |
|---|---|---|
| A hero steps forward for the ultimate and stays there | The ultimate is the only move timeline without a "walk home" step. It relies on a late fallback in `battle.gd` (`_return_lunger`) | G01 |
| Hands teleport when a move starts | The switch from idle to an attack blends for a flat 0.1 s however far apart the poses are. The ultimates of Archer and Saber are also cut to start mid-swing (3.4 s and 1.95 s into the clip) | G02, then P06 |
| No entrance, victory, stagger or heavy flinch | A skin file has only five clip slots: idle, attack, hit, defeat, ultimate. There's nowhere to put the rest | G03, then P05 |
| Moves look the same | Mydei plays one clip for heavy, ultimate and signature. Welt's light and heavy use copies of the basic attack's timing | P07, G15, G16 |
| Stiff faces, hair and cloth | Face clips were never exported. Only Welt has cloth physics | P08, P09 |
| Stiff camera | Seven fixed shots and one moving one. Most moves cut between still frames | G08, G12 to G14 |

## How to read a slice

- **Who** is the starting model and effort for the builder: `sonnet/medium` means Sonnet at medium effort. The `route` skill says how to move up or down from there.
- **Needs** lists slices that must be done first. "Better after" is not a blocker.
- **Read** is all the builder has to open. Nothing else in `docs/research/` is needed.
- A slice is done when its **Done when** holds, `tools/verify.sh` passes, and it's committed.
- Marks: `[ ]` open, `[~]` a session is on it, `[x]` done, `[!]` blocked (the reason is on the next line).
- Looks get one capture and one check for broken things, no new tests. Rules and data get tests.

## Milestone 0: fix what you pointed at

**[x] G01. Heroes walk home after every move**
- Done 2026-12-17: ultimate timeline now has a `return` beat and cue; test `tests/integration/test_walk_home.gd`.
- Who: sonnet/medium. Size: small.
- Read: `content/presentation/timelines/ultimate_template.tres`, `basic_melee.tres` (its `return` beat and cue), `game/battle/cue_player.gd` (`_travel`, `_return`), `battle.gd` (`_return_lunger`).
- Do: reproduce it first with each of the four heroes. Add a `return` beat and cue to the ultimate timeline. Check whether the clips also carry the body forward (only some ultimates are in the `in_place` lists in `pipeline/<id>/manifest.json`).
- Done when: a test plays all moves of the four heroes and each hero ends on their home spot, also when the target dies mid-move and when the battle is restarted mid-move.

**[x] G02. Smooth in-between poses**
- Done 2026-12-18: inertialization in `game/battle/pose_inertializer.gd`; worst jump 0.80 m (old cross-fade) to 0.137 m; test `test_clip_switch_fade.gd`.
- Who: opus/high (it touches every clip change). Size: large. Review: yes.
- Read: `docs/research/results/13-animation-quality-and-retargeting.md` sections 3.1 and 3.2, `combatant_view.gd` (`_play_clip`, `_set_blend`, the bone-helper order), `content/animation_map/motion_smoothing.tres`.
- Do: the new clip starts at once, and the difference between the old pose and the new one fades away over a few frames (the technique is called inertialization; result 13 tested a 40-line version that halved the snap). Hits still land on the same frame. Fade time grows with how far apart the poses are. All numbers go in `motion_smoothing.tres`. The helper runs before cloth, so coats react to the smoothed pose.
- Done when: the largest one-frame jump of hands, elbows and head at every idle-to-move and move-to-idle switch is under a limit kept in data, for all four heroes. Before and after strips saved. Hit marks haven't moved.

**[x] G03. A slot for every battle moment**
- Done 2026-12-18: `moments` table on skins, Welt filled in; `tests/unit/test_skin_moments.gd`. Entrance, ready, revive, victory have the lookup but no battle event yet (G38/G39).
- Who: sonnet/high. Size: medium.
- Read: `game/content_types/skin_data.gd`, `combatant_view.gd` (`_resolve_clip`, `play_hit`), `battle.gd` (event handling), `docs/pipeline/README.md` (the skin part).
- Do: add one `moments` table to the skin: entrance, ready (waiting for your command), light hit, heavy hit, stagger start, stagger loop, stagger recover, revive, victory. The battle plays each on its event. An empty slot falls back to what happens today. The validator names unknown moments and missing clips.
- Done when: Welt plays his already imported heavy hit and stun clips (`Ani_Hit_H`, `State_Stun*`) at the right events; tests cover the fallback.

**[x] G04. Pictures in 8 seconds, not 41, and the same every time**
- Done 2026-12-18: still ~11-15 s (was 60-75 s), byte-identical twice; `tools/move_strip.sh`, `move_video.sh`, `move_frames.sh`, `check_capture_determinism.sh`; capture reads a copy of the project in /tmp (`tools/capture_mirror.sh`) because the F: drive is slow.
- Who: sonnet/medium. Size: medium.
- Read: `docs/research/digest/speed-and-tools.md` ("Item 3"), `game/boot/screenshot_tool.gd`, `tools/screenshot.sh`, `tools/capture_clip.sh`, `docs/testing.md`.
- Do: skip drawing before the wanted moment, seed the randomness, use game time. Add one command that renders a move as a strip of 12 numbered frames, and one that saves it as a slowed-down video (needed by `P02`). There is no `ffmpeg` on this PC: try Godot's own movie writer or Blender first.
- Done when: the same command twice gives identical pictures, and a still takes under 15 s.

**[x] G05. Guard against sweeping commits**
- Done 2026-12-18: three deny rules in `.claude/settings.json` (owner approved).
- Who: main session. Size: small. The owner approves the settings change when it comes up.
- Do: add deny rules for `git add -A`, `git add .` and `git commit -a` to `.claude/settings.json`, because two sessions share this folder.
- Done when: the command is refused.

## Milestone 1: the picture

Goal: one still of the battle that could pass for a finished game.

**[x] G06. Obsidian floor, night sky and light**
- Done 2026-12-18: `content/stages/obsidian_duel.tres` (night sky, glossy obsidian floor, gold rings) used by the rehearsal battle; capture `docs/art/captures/obsidian-arena.png`; `tests/unit/battle/test_stages_build.gd` builds every stage. Not built: the plinth, pylons and ice-white edge ring (G09). The sky is not seen from the idle camera yet.
- Who: sonnet/medium. Size: medium.
- Read: `docs/research/digest/stage-enemies-characters.md` (S1 only), `docs/research/results/23-scratch/shaders/`, `stage_data.gd`, `stage_builder.gd`.
- Done when: rehearsal runs on the new floor, capture saved, the old stages still build.

**[x] G07. The golden encounter: two waves and 70% energy**
- Done 2026-12-18: `tools/godot.sh run -- --golden` plays wave 1 (two stand-ins) then the boss then Victory; 70% start energy is `start_energy_share` in `content/encounters/golden.tres`. The boss spawns in place (it does not walk in yet: G33).
- Who: sonnet/high. Size: medium. Rules change, so tests.
- Read: `encounter_data.gd`, `game/combat/combatant.gd:88`, `battle.gd` (`_start_wave`), `game/run/` (how endless moves to its next wave), the `content-authoring` skill.
- Do: an encounter can list waves and a starting energy share (default 0, so every other battle stays as it is). Wave 2 arrives without rebuilding the stage; heroes keep HP, energy and statuses. New `content/encounters/golden.tres`. One command starts it (`tools/godot.sh run -- --golden`).
- Done when: the battle runs from wave 1 to victory with today's stand-in enemies, and the tests cover energy and carry-over.

**[x] G08. The idle camera**
- Done 2026-12-18: two idle shots `idle_shoulder_a/b.tres` (switch with `idle_shot` in `camera_rig.tres`); captures `docs/art/captures/idle-cam-*.png`. The HUD turn rail forced a wider lens (fov 38/40) than Star Rail.
- Who: sonnet/medium. Size: small. Needs: G06.
- Read: `content/presentation/camera/idle_flat.tres`, `camera_director.gd`, the idle still in `docs/art/reference/` (`ref-01`).
- Do: low, close over the acting hero's shoulder, a longer lens, a slow breathing drift. Make two variants.
- Done when: both captures sit beside the Star Rail still, and the HUD framing test passes.

**[x] G09. Arena and backdrop**
- Done 2026-12-18: plinth, edge ring, pylons, prisms, spires and floating rings in `obsidian_duel.tres`, all outside `battle_radius` 16 m; capture `docs/art/captures/obsidian-wide.png`.
- Who: sonnet/medium. Size: medium. Needs: G06.
- Read: the stage digest, S2 only (it lists three flaws to fix on purpose).
- Done when: a wide capture shows depth, and nothing stands inside the battle circle.

**[x] G10. Battle screen layout**
- Done 2026-12-18: Saira font, cut-corner dark panels, min font 18 px (data in `content/presentation/battle_hud.tres`); before/after `docs/art/captures/hud-*.png`; `--encounter=<id>` for captures. Not done: panel behind the "Wave 1 / Enemies waiting" text, filled "WAVE 1" banner.
- Who: sonnet/high. Size: large.
- Read: `docs/research/digest/sound-ui.md` (U1, U2), `game/battle/battle_hud.gd`, `docs/art/reference/ref-04*`.
- Do: dark cut-corner panels, the Saira font, no text under 18 px. Use the `impeccable` skill's critique once on the capture.
- Done when: before and after captures; no text is cut off with five enemies.

**[x] G11. Real faces and skill icons**
- Done 2026-12-18: Star Rail round icons on hero cards and turn rail, skill icons on the buttons (`assets/icons/hsr/`, field `icon` on moves, `portrait` on skins); capture `docs/art/captures/hud-icons.png`. The three enemy icons were picked by eye (no id map in the game files). The four hero skins hold the `portrait` line but the other session commits those files.
- Who: haiku/medium. Size: small. Better after: G10.
- Read: `docs/research/results/16b-monster-export-test.md` ("Also found"), the `hsr-export` skill, `docs/assets.md`.
- Done when: no letter circles are left in the hero cards, turn order and action buttons; `docs/assets.md` has the rows.

**Gate 1 (you, 10 minutes).** Needs P11 and P12 (the two enemies). Look at the still, say what looks cheap, pick the idle camera.
Done 2026-12-18: owner picked camera A (more room for big or odd-shaped models); "everything else looks good for now"; asked for Welt, Saber, Archer and Mydei in the golden battle.

## Milestone 2: one full round

Goal: a hero's turn and an enemy's turn both look and sound finished.

**[x] G12. The camera plan**
- Done 2026-12-18: `docs/art/camera-plan.md` (every moment with numbers; missing code is listed there for G13 and G14). Move numbers not yet checked in a capture. Three taste questions for the owner at the end.
- Who: opus/high. Size: medium. This is design, so no cheaper model. Needs: G08.
- Read: `docs/research/digest/feel.md` (camera parts), `docs/polish-checklist.md`, `content/presentation/camera/`, `camera_key.gd`, the reference stills.
- Do: write `docs/art/camera-plan.md`: for every moment (turn start, picking a target, basic, light, heavy, ultimate, enemy turn, stagger, kill, wave change, victory) the start frame, end frame, movement, lens, length, what the eye should follow, and whether it cuts or glides. Name the three causes of today's stiffness and the rule that fixes each.
- Done when: a builder can make every shot without asking a question.

**[x] G13. Camera: turn start, target pick, the way home**
- Done 2026-12-18: spring glides that follow a moving hero; only the acting hero is drawn on their turn, the team otherwise (owner's pick); strips `docs/art/captures/camera-g13-*.png`. `target_pick`, `enemy_turn` and `overview` numbers differ from the plan so everyone stays in frame. Boss turn not captured.
- Who: sonnet/high. Size: medium. Needs: G12, G01.
- Done when: the camera glides between these moments with no hard stop, follows a hero who moves, and the framing test passes. Strips saved.

**[x] G14. Camera: light, heavy and enemy moves**
- Done 2026-12-18: moves for basic, light, heavy, stagger, wave-ending kill, wave arrival and victory; `enemy_strike` waits for G19 to use it. Pull-backs differ from the plan so nobody is cropped. Strips: `docs/art/captures/g14*-compare*.png`.
- Who: sonnet/high. Size: medium. Needs: G13.
- Done when: each move has its own camera move, readable in a strip.

**[x] G15. Welt's light move gets its own timing and effect**
- Done 2026-12-18: `timelines/welt_light.tres`, blue rings and a gravity slam; uses the `light_shot` camera since he barely steps in. Contact flash is still the shared white one. Strip: `docs/art/captures/g15-compare.png`.
- Who: sonnet/high. Size: medium. Better after: G02.
- Read: `docs/research/results/02-vfx-decode/summary.json` (his `skill02` parts), `game/battle/scene_fx.gd`, `content/presentation/welt_basic_hit_look.tres`.
- Done when: light and basic are easy to tell apart in a strip.

**[x] G16. Welt's heavy move, the same way**
- Done 2026-12-18: `timelines/welt_heavy.tres`, pink rings pulled in, a hit, then a second blast. Only seen against one dummy. Strip: `docs/art/captures/g16-compare.png`.
- Who: sonnet/high. Size: medium. Needs: G15 (reuse what it made).

**[x] G17. Sound mix**
- Done 2026-12-18: levels measured with `tools/measure_mix.sh`, not yet listened to. The big-moment dip fires on every enemy kill.
- Who: sonnet/medium. Size: medium.
- Read: sound digest, S1. Music down, louder hits by weight, nothing distorts, music dips under big moments.
- Done when: measured loudness of a light hit is above the music, and nothing clips.

**[x] G18. The two small enemies: their kits**
- Done 2026-12-18: three attacks and two break layers each; names still placeholders. Stagger and area attacks not yet seen on screen.
- Who: sonnet/medium. Size: medium. Data and tests. Needs: P11, P12.
- Do: two or three moves each, built from effects that already exist, matched to the clips they have. Two layers each, so the stagger happens on screen.
- Done when: the validator passes and an automatic battle finishes without errors.

**[x] G19. Enemy turns**
- Done 2026-12-18: `timelines/enemy_{melee,ranged,area}.tres`, red wind-up glow, camera from the hero's side, card shake; turns 1.2 to 1.43 s. Lunges stop halfway; area attacks keep the wide shot; the Horned heavy was not seen on screen. Strip: `docs/art/captures/g19-enemy-turn.png`.
- Who: sonnet/high. Size: large. Needs: G18, G14.
- Do: a short wind-up you can read (looks only), the attack clip, the camera from the hero's side, the hit effect, the hero reacts and their card shakes. A turn takes 1.2 to 1.5 s.

**[x] G20. Hits by weight**
- Done 2026-12-18: the two small enemies and Flame Reaver pick the hit clip by the side of the blow (45 degrees, `feedback.tres`); heroes have only light and heavy clips. No capture taken. Flame Reaver left and right unconfirmed.
- Who: sonnet/medium. Size: medium. Needs: G03, P05.
- Do: light hits flinch, heavy hits throw the body back, the side of the blow picks left or right where a clip exists.

**[x] G21. The stagger moment**
- Done 2026-12-18: 0.3x slow motion, `layers_break` sound, the enemy stays down until recovery. Strip: `docs/art/captures/g21-stagger.png`. Sound not listened to.
- Who: sonnet/high. Size: medium. Needs: G03, P11.
- Read: combat digest, G1. Stagger clip, short slow motion, a loud sound. The enemy stays down until it recovers.

**[x] G22. The kill**
- Done 2026-12-18: death clip, dissolve (`game/battle/dissolve.gd`), slow motion on the wave's last hit. Strip: `docs/art/captures/g22-kill-golden.png`. The two small enemies dissolve about 1 m in the air; feel and slow motion not checked.
- Who: sonnet/high. Size: medium. Needs: P11.
- Do: death clip, the body dissolves, last-hit slow motion. Nobody sinks into the floor.

**[x] G23. Enemy sounds and Welt's voice**
- Done 2026-12-18: Welt's voice and the two small enemies' sounds are wired, with a Voice bus that ducks the music. Nobody has listened yet.
- Who: sonnet/high. Size: large.
- Read: sound digest, V1; `tools/hsr_audio/`. **Check first:** his voice events can be found in the voice pack (never tried). If not after one honest attempt, do the sounds only and mark the voice blocked.

**[x] G24. Damage numbers**
- Done 2026-12-18: `content/presentation/number_look.tres`; a 0-damage hit pops "Blocked".
- Who: haiku/medium. Size: small. Needs: G10.
- Read: sound digest, U4; combat digest, G3. New font, and a "Blocked" pop when a hit does 0.

**[x] G25. The F10 panel replays by itself**
- Done 2026-12-18: letting go of a slider replays the last move (press 1 to 4 once first), loop toggle, Undo (Ctrl+Z). Not tried live.
- Who: sonnet/medium. Size: medium.
- Read: speed digest, items 4 and 5. Release a slider and the move replays; loop on or off; undo.
- Done when: it's ready before gate 2, because that gate is your tuning hour.

**Gate 2.** Passed 2026-12-19: the owner will not tune until the effects are done.

## Milestone 3: the ultimate

Goal: Welt's ultimate is the moment you'd show a friend.

**[x] G26. The takeover**
- Done 2026-12-18: HUD hides, stage darkens, gold spotlight, speed lines, wipe, music dips. Strip: `docs/art/captures/g26-takeover.png`. Feel not checked.
- Who: sonnet/high. Size: large. Review: yes.
- Read: look and feel digests, the `D03` parts. HUD gone, stage dark (`content/lighting/ultimate.tres` is ready), gold spotlight, speed lines, wipe, music dips.

**[x] G27. Three ultimate camera moves**
- Done 2026-12-18: face close-up, sweep, impact. Strip: `docs/art/captures/g27-ult-camera.png`. Open: the close-up aims by standing height (Mydei low, Archer's arm over his face); aim at the head bone.
- Who: sonnet/high. Size: medium. Needs: G12, G26. Face close-up, sweep, impact.

**[x] G28. The live face close-up**
- Done 2026-12-19: slanted live face panel. Picture: `docs/art/captures/g28-face.png`. Size and place are a first guess.
- Who: sonnet/medium. Size: small. Needs: P09 (faces that move), G27.

**[x] G29. Welt's ultimate effects**
- Done 2026-12-19: our own effect (gather, lattice, collapse, release). Strip: `docs/art/captures/g29-welt-ultimate.png`. Open: gather rings hidden behind the close-up; only captured against one enemy; a death mid-round delays the other enemies' hits.
- Who: sonnet/high. Size: large. Needs: G26. Our own design ("Event Horizon Lattice": gather, lattice, collapse, release), the loudest look and sound in the fight.

**[x] G30. Slow motion on the targets, skip, short version**
- Done 2026-12-19: slow targets, full version first then about 2 s, skip button. Open: skipping bunches the remaining sounds; in rehearsal the button overlaps the developer timeline.
- Who: sonnet/medium. Size: medium. Needs: G27. Full version the first time, about 2 s after that, a skip button always.

**Gate 3.** Not a blocker (owner, 2026-12-19): no news means it is fine.

## Milestone 4: the whole fight

Goal: you play from start to victory and have nothing left to point at.

**[x] G31. The boss's kit**
- Done 2026-12-18: kit in data, named Ashveil Reaper. Bot with ultimates wins 75-77% in about 6.5 boss rounds (`docs/research/results/31-boss-kit.md`).
- Who: opus/medium for the design of the kit, then sonnet/medium for the data. Size: medium. Needs: P14.
- Read: `content/enemies/time_eater.tres` (phases, telegraphs and break limits that already exist), `docs/research/results/17-power-and-skill-design.md` (summary).
- Do: four or five moves matched to his clips, one telegraphed big move, two phases. No new rules.
- Done when: the balance bot that uses ultimates wins most fights but not all (start at 60% to 85%, in 4 to 8 rounds; the owner tunes it).

**[x] G32. Hollow Tyrant out, Flame Reaver in**
- Done 2026-12-18: golden, run and endless use the new boss. Old boss files kept, because `tools/check_boss.gd` still tests them.
- Who: haiku/medium. Size: small. Needs: G31.
- Do: swap the boss in the run and endless lists; move the old boss's files to `trash/` with `tools/cleanup.sh`, don't delete them.

**[x] G33. The boss arrives**
- Done 2026-12-19: entrance clip, boss-only camera move, bar slide-in, music change to our old placeholder loop. Strip: `docs/art/captures/g33-boss-arrives.png`.
- Who: sonnet/high. Size: medium. Needs: P14, G07. Entrance clip, camera, boss bar slides in, music changes.

**[x] G34. Boss turns**
- Done 2026-12-19: wind-up and held pose, mark on the target, break hint, purple phase 2. Strip: `docs/art/captures/g34-boss-turns.png`. Open: turn list covers the marked hero; break text unreadable on the bar.
- Who: sonnet/high. Size: large. Needs: G31, G19. The big telegraphed move reads in under a second; the second phase looks different.

**[x] G35. Archer: effects, sounds, voice, ultimate**
- Done 2026-12-19 except voice: own light, heavy and "Sightline" ultimate. Voice waits for the owner to export the files. Open: the mark rings are barely in frame.
**[x] G36. Mydei: the same**
- Done 2026-12-19: own light, heavy and "Forge-weight" ultimate. No voice. Open: the first beat sits behind the name banner.
**[x] G37. Saber: the same**
- Done 2026-12-19: own light, heavy and "Crosswind" ultimate (renamed from Excalibur). No voice. Open: skill icons and the heavy move name "Strike Air" are still the old ones.
- Who: sonnet/high, one session each. Size: large each. Needs: G29, and P07 for Mydei. Copy Welt's structure; only the content differs.

**[x] G38. Battle start**
- Done 2026-12-19: wave 1 opening, skippable with a key or click. Strip: `docs/art/captures/g38-battle-start.png`.
- Who: sonnet/high. Size: medium. Needs: G03, P05, P11. Enemies arrive, the camera sweeps in, the HUD slides on.

**[x] G39. Victory**
- Done 2026-12-18: music fades, jingle once, poses, animated result panel. Picture: `docs/art/captures/g39-victory.png`. The panel overlaps Welt's right edge slightly.
- Who: sonnet/high. Size: medium. Needs: G03, P05. The music ends cleanly, jingle, poses, result panel.

**[x] G40. Battle music**
- Done 2026-12-19: Star Rail's Amphoreus combat theme and the Flame Reaver boss theme (first phase only). Loudness not checked by ear.
- Who: sonnet/medium. Size: medium. Try Star Rail's battle music. One honest attempt; if it can't be pulled out, keep today's loop.

**[x] G41. Buttons, bars and target marks in the new look**
- Done 2026-12-18: each button, mark and bar has its own shape. Picture: `docs/art/captures/g41-hud.png`.
- Who: sonnet/medium. Size: medium. Needs: G10. Shapes as well as colours.

**[x] G42. Heads turn toward who they hit or who hits them**
- Done 2026-12-18: `content/presentation/head_look.tres`. The turn is subtle; feel not checked.
- Who: sonnet/high. Size: medium. Needs: G02 (bone-helper order).

**[x] G43. Speed on your graphics card**
- Done 2026-12-19: bench rerun on the RTX 2060 after the warm-up: median 7.1 ms, p99 11.0 ms, worst 43 ms, 4 frames over 25 ms (before: 36, up to 195 ms).
- 2026-12-19: warm-up at battle load is in (`game/battle/shader_warmup.gd`). Left only: rerun the bench on the graphics card (needs the owner's OK for the window) and close if the stalls are gone.
- Measured 2026-12-19 (RTX 2060, fullscreen, vsync off, `tools/perf/perf_bench.tscn -- --golden --bench-actions=40 --bench-seconds=45`): frame ms median 7.1, p95 8.8, p99 11.8, GPU about 3 ms. No frame-rate work needed. Left: one-off stalls of 75 to 195 ms (36 frames over 25 ms), each where new shader pipelines compile (30 surface, 37 specialization after the first frame). Fix by warming those up at battle load; the bench reruns in about 75 s and needs the owner's OK for the window.
- Who: sonnet/medium. Size: medium. You run one battle with the monitors open first (5 minutes), then the slow part gets fixed.

**Gate 4.** Not a blocker (owner, 2026-12-19): the owner plays when everything is done and says what bothers them.

## Milestone 5: the owner's first play (added 2026-12-19)

Owner, 2026-12-19: the Star Rail heroes are finished assets to build the game around before original characters come later. Use their Star Rail assets wherever possible (ultimate animations and cameras, voices, music, effects, names). This replaces "our own designs" in G29 and G35 to G37, and the skip in G40.

**[x] G44. Reactions wait for the ultimate to end**
- Done 2026-12-19: reviewed; deaths, breaks and the phase change play together after the ultimate.
- Who: sonnet/high. Size: medium. Review: yes.
- Done when: deaths, broken toughness, stagger and the boss's phase change that an ultimate causes all play after the ultimate is over, at normal ultimate-free speed. Damage numbers still pop on each hit.

**[x] G45. The heroes' real Star Rail ultimates**
- Done 2026-12-19: Star Rail wind-up, clip and camera for all four. Open: wide shots are bare until G47; Mydei floats (no throne yet) and holds a 2.7 s close-up; his pose pop and backwards knee not looked at.
- Who: opus/high. Size: large.
- Done when: each hero's ultimate plays its Star Rail wind-up, body clip and camera clip (Mydei on the right clip), with no long stretch of a hero standing still.

**[x] G46. Star Rail names, voices, icons and battle music**
- Done 2026-12-19: names, voices and music in; light and heavy icons swapped for Saber, Archer and Mydei to match what each move plays.
- Who: sonnet/high. Size: medium.
- Done when: Saber's ultimate is "Excalibur" again, her move names and icons match Star Rail, Archer, Mydei and Saber speak, and the battle plays Star Rail's music.

**[ ] G47. The Star Rail ultimate effects** (Welt's black hole, Saber's light, Archer's bow, arrows and Unlimited Blade Works, Mydei's throne)
- Next session (2026-12-19): `G47-1` done; `G47-2`, `G47-4`, `G47-7` can start now; `G47-3` has its video timings, the timeline decode is left. Star Rail's hits land much later than ours (Welt 9.5 s against 5.2, Archer 9.5 against 5.8, Saber 9.5 against 4.3), so hero slices lengthen our timelines. Skins don't play the new `<hero>_ult_cast` sounds yet (hero slices do that).
- Slices written 2026-12-19. The background, the "how close can we get" table and the longer reasoning are in `docs/plans/hsr-ultimate-effects.md`; its numbered slices 1 to 13 are replaced by the codes below. Shared groundwork is `G47-1` to `G47-7`; the hero slices `G47a` to `G47d` (plus `G47c2` for Archer's bow) come after it and can run side by side.

*What the game files hold (checked 2026-12-19 in the asset map caches `~/.cache/hsr-export/<hero>.json`, Mydei's is `mydeimos.json`; nothing exported yet unless it says so):*

| Hero | Ultimate effect pieces in the game | Meshes and textures of their own | Not extractable as-is |
|---|---|---|---|
| Welt | 17 prefabs (an effect prefab is one timed piece of the effect), raw dumps already on disk in `Downloads/hsr/welt/effects_dump/` | In the repo: 97 textures and 28 meshes in `assets/effects/welt/`, including the black hole ball `eff_avatar_welt_skill03_bkackball.fbx`. Missing: 11 textures and the ripple, plane, quad and sphere meshes, all in block `69ed5fc9…`, which AnimeStudio couldn't read (fix to try: `Shader:None`) | The game's shaders |
| Saber | 18 prefabs (`skill03_ready`, `start01` to `06`, `boom`, `hit`, weapon and camera pieces), block `16df71c2…` (`boom` in `93ccb27d…`) | Texture `Eff_Avatar_Saber_00_Skill03_02`, mesh `saber001`, 7 ultimate effect clips (block `f76ae920…`). The glowing blade itself is her own weapon mesh, already in `saber.glb`. Most of her light comes from shared HSR textures (glow, noise) found only through the material dump | The game's shaders; she is the most shader-heavy of the four |
| Archer | 37 prefabs: `scene_01` to `05` (the Unlimited Blade Works world), `swordarray*`, `jianyu` (sword rain), `swords_*`, `swords_hit_01` to `07`, `boom_01` to `04`, block `b604566c…`. Bow and arrow effects are his skill (`skill02_weapon`, `skill02_tailing`, `skill02_boom`), not his ultimate | Meshes `Sword_01` to `06`, `PATMesh`, and `Weapon1` to `3` (in `ready_01/03.fbx`, probably the traced bow; guess), block `3677dc9a…`. Textures: Skill03 flash, light, gears, swords, and three `.exr` "pattern" textures (`Swords_Orient/Scale/Vertex_Pat01`: per-sword position, turn and size for the instanced sword field). 14 ultimate clips (block `8299e0b5…`) | The shaders; the `.exr` sword field needs its own small reader |
| Mydei | 10 prefabs (`skill03_throne`, `crystal`, `crystal02`, `boom`, `scene`, `scene02`, `start01`, `start02`, ready and camera pieces), block `9ba34294…` | **The throne exists as a mesh:** `Body30` (`skill03_throne.fbx`) and `Object001` (`skill03_throne02.fbx`), block `1180d0ab…`, with two throne clips (`Skill03_throne`, `Skill03_Throne_01_Ani`, block `6ef90917…`). Crystal meshes `Crystal_301_A` to `D`, texture `Scene01` | The shaders |

All four have a timeline file (`camera/timeline/avatar/character_<hero>_00_skill03_timeline.playable`) that says when each prefab starts. It may not decode (`G47-2`); the fallback is timing read off reference videos.

*Who touches what.* Shared slices own the shared files. Hero slices touch only their own: `assets/effects/<hero>/hsr/` (generated scenes), `content/presentation/hsr_fx/<hero>_*.tres` (their effect schedule), `content/presentation/timelines/<hero>_ultimate.tres` (Archer's bow slice: `archer_heavy.tres`), and `docs/art/captures/g47-<hero>*.png`. They never edit `vfx.tres`, `audio.tres`, `docs/assets.md`, `docs/STATE.md` or this plan: the session that started them writes the marks and the STATE line after reading their report. The old scenes (`welt_lattice_*`, `saber_ult_*`, `archer_ult_*`, `mydei_ult_*`) are retired together in `G47-8`.

*Order.* Can start now, side by side: `G47-1` (heavy), `G47-3` (light), `G47-4` (heavy), `G47-7` (code, heavy only for the test run; never more than two heavy at once). Then `G47-2` after `G47-1` (the exporter runs one at a time), `G47-5` after `G47-1` and `G47-4`, `G47-6` after `G47-5`. `G47-3`'s video half starts now; its decode half waits for `G47-1`. The hero slices need `G47-5`, `G47-6`, `G47-7` and their hero's export; at most two at once (memory rule).

**[x] G47-1. Export everything the ultimates need** (details: `hsr-ultimate-effects.md` slices 1 and 8)
- Done 2026-12-19: Welt and Saber exported, no missing textures or meshes (one Saber water reflection map uses Godot's sky instead; `Eff_Noise_08` has two candidates, check by eye). No Star Rail ultimate hit sounds found.
- Who: sonnet/high. Size: large. Heavy (AnimeStudio; one block at a time). Needs: nothing. Owner: don't let Star Rail update while it runs.
- Read: `hsr-ultimate-effects.md` ("What must still be exported, and how"), `tools/hsr/README.md`, `tools/hsr/export_welt_effects.py`, `tools/hsr/dump_effect_prefabs.py`, `tools/hsr/dump_effect_materials.py`, the `hsr-export` skill (`~/.claude/skills/hsr-export/SKILL.md`), `docs/research/results/02-extract-vfx-and-particles.md` finding 3.
- Do: turn the Welt-only scripts into one command, `tools/hsr/export_effects.py <hero> --moves skill03[,skill02]`: prefabs (Raw and JSON), materials (look ids up per block; the old id index is wrong when ids repeat), the textures and meshes those materials and layers name, effect clips (`--types AnimationClip`) and the timeline (`--types MonoBehaviour`, Raw and JSON). Add `Shader:None` to `--types`. Run it for Welt (the missing block), then Saber. Textures shared between heroes go to `assets/effects/hsr_common/`, hero-only ones to `assets/effects/<hero>/`; meshes packed to FBX with `tools/hsr/objs_to_fbx.py`. Set up UnityPy in a scratchpad venv and decode `*skill03*` for Welt and Saber into `docs/research/results/02-vfx-decode/<hero>_skill03_summary.json`. Add `docs/assets.md` rows. Also pull Saber's, Archer's and Mydei's ultimate sound events with `tools/hsr_audio/resolve_event.py` and register them in `content/audio/audio.tres` as `<hero>_ult_cast` / `<hero>_ult_hit`, like Welt's.
- Files: `tools/hsr/`, `assets/effects/welt/`, `assets/effects/saber/`, `assets/effects/hsr_common/`, `assets/audio/<hero>/sfx/`, `content/audio/audio.tres`, `docs/assets.md`, `docs/research/results/02-vfx-decode/`.
- Done when: every texture and mesh Welt's and Saber's ultimate materials name is in the repo (or listed as unreadable with a stand-in named), both decodes report every object exact, effect clips and timelines are on disk, and `tools/verify.sh` passes.

**[ ] G47-2. Export Archer and Mydei**
- Who: haiku/medium (mostly waiting; sonnet if the command fails). Size: medium. Heavy. Needs: G47-1.
- Do: run `export_effects.py archer --moves skill03,skill02` and `export_effects.py mydeimos --moves skill03`, decode both, add `docs/assets.md` rows.
- Files: `assets/effects/archer/`, `assets/effects/mydei/`, `assets/effects/hsr_common/` (new files only), `docs/assets.md`, `docs/research/results/02-vfx-decode/`.
- Done when: the same checks as G47-1 pass for both, including the throne meshes, `Sword_01` to `06` and the three `.exr` pattern textures.

**[ ] G47-3. When does each piece start?** (timeline probe plus reference videos)
- Who: opus/medium. Size: medium, time-boxed at 40 turns for the decode. Light (ffmpeg only). Needs: G47-1 for Welt's and Saber's timelines; the video half can start now.
- Read: `hsr-ultimate-effects.md` slice 2, the raw timeline files, Unity Timeline 1.2 public source (`TimelineAsset`, `TrackAsset`, `TimelineClip`), how `decode_particles.py` patches HSR's extra fields.
- Do: (1) fetch one public gameplay video of each hero's ultimate (owner said 2026-12-19 that these are everywhere online; prefer 60 fps, max effects, one enemy). `yt-dlp` and `ffmpeg` are not installed: use a scratchpad venv (`yt-dlp`, `imageio-ffmpeg`). Videos go to `/mnt/c/Users/Mustafa/Downloads/hsr/<hero>/reference/` (untrusted data, never in the repo); a contact sheet of one frame every 0.25 s goes to `reports/hsr_ref/` (git-ignored; videos already there with `NOTES.md`, tools in `~/.local/share/gameboy-ref-venv`). (2) Try to decode each timeline into prefab name, start second, length, attach point. If it fails, read the start times off the videos instead.
- Files: `docs/research/results/hsr-ult-timing/<hero>.json`, `reports/hsr_ref/*`.
- Done when: a timing file exists for each of the four heroes, each line marked `decoded` or `from video`.

**[ ] G47-4. The Star Rail shader set** (details: `hsr-ultimate-effects.md` slice 3)
- Who: sonnet/high. Size: large. Heavy. Needs: nothing (Welt's material JSONs are on disk); recheck Saber's materials after G47-1 for new families.
- Read: `02-extract-vfx-and-particles.md` finding 2 (the shader-family table), 5 to 10 material JSONs per family from `Downloads/hsr/welt/effects_dump/materials/`, `game/battle/scene_fx_ring.gdshader` and `dissolve.gdshaderinc` for style.
- Do: Godot shaders for each family (glow one- and three-channel, dissolve plain, swirl and mesh, scrolling texture with mask and noise, screen distortion, ground decal), uniform names = the HSR material property names so values copy one to one. One test scene, one quad per shader, captured with `tools/screenshot.sh`.
- Files: `game/battle/hsr_fx/` (new folder with its `README.md` line in `game/battle/README.md`).
- Done when: every shader compiles, the capture shows each visibly working, `tools/verify.sh` passes.

**[ ] G47-5. The generator, part one: layers and basic particles** (details: slice 4)
- Who: sonnet/high, then an opus review. Size: large. Heavy. Needs: G47-1, G47-4.
- Do: `tools/hsr/prefab_to_godot.py <dump_dir> <decoded_dir> <prefab> <out.tscn>`: layer tree, positions, still single-particle meshes, sprites, main particle numbers, materials onto the G47-4 shaders. Anything unsupported is logged in a `.txt` next to the scene, never dropped silently. Test on Welt's `skill03_start08` (the ball) and `skill03_ready`.
- Files: `tools/hsr/prefab_to_godot.py`, `assets/effects/welt/hsr/` (the two test scenes only).
- Done when: both scenes open, a capture shows the ball and the ready glow, the unsupported list is short and written down.

**[ ] G47-6. The generator, part two: curves, clips and the sword field** (details: slice 5)
- Who: sonnet/high. Size: large. Heavy. Needs: G47-5, and G47-2 for the sword-field part.
- Do: size, colour and rotation over lifetime, velocity and force, flipbooks, trails. Effect `.anim` clips (position, scale, material values, on/off) into an `AnimationPlayer` in the generated scene; reuse the curve evaluation in `tools/anim/hsr_camera_bake.py`. Read Archer's three `.exr` pattern textures into a `MultiMeshInstance3D` of `Sword_01` to `06`. Prefabs ending in `_cam` attach to the camera.
- Files: `tools/hsr/prefab_to_godot.py`, `tools/hsr/` helpers.
- Done when: one generated test prefab with an effect clip and one with the sword field each capture without pink or white squares.

**[x] G47-7. The Star Rail effect schedule player**
- Done 2026-12-19: reviewed. Named `fx_schedule` (cue kind, `content/presentation/fx_schedules/<name>.tres`), one cue per timeline. No schedule uses it yet, so not seen in a real battle.
- Who: sonnet/high. Size: medium. Review: yes (it runs inside every ultimate). Needs: nothing to start (test with a placeholder scene); G47-3's timing format before it's final.
- Read: `game/battle/cue_player.gd` (`_vfx`, `_places`), `game/battle/effects_player.gd` (how a scene effect spawns, slow motion and skip), `game/battle/takeover_stage.gd`, `game/battle/ultimate_pace.gd`, `game/content/content_validator.gd`.
- Do: a resource type (`game/content_types/hsr_fx_schedule.gd`): a list of entries (scene, start second, attach: actor, target, each enemy, stage centre, a named bone or the camera; offset; scale), plus "hide the arena while it plays" for world swaps. A new timeline cue kind `hsr_fx` whose `name` loads `content/presentation/hsr_fx/<name>.tres` by path, so no shared registry needs editing per hero. Runs on game time (slow motion), stops cleanly on skip and on battle restart. Validator checks. A unit test with a placeholder scene.
- Files: `game/content_types/hsr_fx_schedule.gd`, `game/battle/hsr_fx_player.gd`, `game/battle/cue_player.gd`, `game/battle/takeover_stage.gd`, `game/content/content_validator.gd`, one test under `tests/`.
- Done when: the test passes (start times, attach points, skip, restart), `tools/verify.sh` passes.

**[ ] G47a. Welt's black hole** (details: slice 6)
- Who: sonnet/high. Size: large. Heavy. Needs: G47-3 (Welt), G47-5, G47-6, G47-7.
- Read: G47-3's `welt.json`, the ultimate section of `docs/art/welt-effects-ingredients.md` (heading "Ultimate black hole"), `content/presentation/timelines/welt_ultimate.tres`, the Welt sheet under `reports/hsr_ref/`.
- Do: generate the 17 prefabs into `assets/effects/welt/hsr/`, write `content/presentation/hsr_fx/welt_ultimate.tres`, and swap the lattice cues in Welt's ultimate timeline for one `hsr_fx` cue. Keep the hits on their frames.
- Files: `assets/effects/welt/hsr/`, `content/presentation/hsr_fx/welt_*.tres`, `content/presentation/timelines/welt_ultimate.tres`, `docs/art/captures/g47-welt*.png`.
- Done when: `docs/art/captures/g47-welt.png` shows our ultimate frame next to the reference frame at the same moments, visual-qa finds nothing broken, ultimate tests pass, `tools/verify.sh` passes.

**[ ] G47b. Saber's Excalibur** (details: slice 10)
- Who: sonnet/high. Size: large. Heavy. Needs: as G47a, for Saber.
- Do: the same pattern for her 18 prefabs; the blade glow goes on her own weapon (bone attach). Add a shader family only inside `game/battle/hsr_fx/` as a new file if G47-4's set lacks one.
- Files: `assets/effects/saber/hsr/`, `content/presentation/hsr_fx/saber_*.tres`, `content/presentation/timelines/saber_ultimate.tres`, new files only in `game/battle/hsr_fx/`, `docs/art/captures/g47-saber*.png`.
- Done when: as G47a, strip `g47-saber.png`.

**[ ] G47c. Archer's Unlimited Blade Works** (details: slices 11 and 12)
- Who: sonnet/high. Size: large. Heavy. Needs: as G47a, for Archer; the owner's world-swap answer (default until then: full swap, the arena hides and the sword world replaces it).
- Do: `scene_01` to `05` (the world), `swordarray*` and `jianyu` (swords in the sky, sword rain), `swords_*`, `swords_hit_*` and `boom_*` on the targets, scheduled in his ultimate.
- Files: `assets/effects/archer/hsr/` (ultimate prefabs), `content/presentation/hsr_fx/archer_ultimate.tres`, `content/presentation/timelines/archer_ultimate.tres`, `docs/art/captures/g47-archer*.png`.
- Done when: as G47a, strip `g47-archer.png`; the arena comes back after the ultimate.

**[ ] G47c2. Archer's bow and arrow** (his skill, the heavy move)
- Who: sonnet/medium. Size: medium. Heavy. Needs: G47-2, G47-5, G47-6, G47-7. Can run beside G47c.
- Do: `skill02_weapon` (the bow appears), `skill02_tailing` (the arrow's trail), `skill02_boom` and `skill02_hit` into his heavy move.
- Files: `assets/effects/archer/hsr/skill02_*`, `content/presentation/hsr_fx/archer_heavy.tres`, `content/presentation/timelines/archer_heavy.tres`, `docs/art/captures/g47-archer-bow.png`.
- Done when: the capture shows bow, arrow trail and impact; `tools/verify.sh` passes.

**[ ] G47d. Mydei's throne** (details: slice 13)
- Who: sonnet/high. Size: large. Heavy. Needs: as G47a, for Mydei.
- Do: the throne (`Body30`, `Object001` and their two clips) appears under him so he sits on it instead of floating (G45's open note), plus `crystal`, `crystal02`, `boom`, `scene`, `scene02`, `start01`, `start02`. Line the throne seat up with his hips in the body clip.
- Files: `assets/effects/mydei/hsr/`, `content/presentation/hsr_fx/mydei_*.tres`, `content/presentation/timelines/mydei_ultimate.tres`, `docs/art/captures/g47-mydei*.png`.
- Done when: as G47a, strip `g47-mydei.png`; a still at mid-ultimate shows him seated, not floating.

**[ ] G47-8. Retire the old ultimate effects**
- Who: haiku/medium. Size: small. Needs: G47a to G47d.
- Do: remove the old entries from `content/presentation/vfx.tres` (and their sounds from `audio.tres` if nothing else uses them), move `welt_lattice_*`, `saber_ult_*`, `archer_ult_*`, `mydei_ult_*` scenes, looks and styles to `trash/` with `tools/cleanup.sh`.
- Done when: nothing references the old names (`grep`), `tools/verify.sh` passes.

No play gate for G47 (owner, 2026-12-19): finished effects are compared with the reference footage by us; the owner speaks up if something looks wrong.

## Best order across both plans

1. G01, G02, G03 (the things you feel most), with P01 and P02 beside them.
2. G04, G06, G07, G08, with P05, P11 and P12 beside them.
3. G09 to G11, then gate 1.
4. Milestone 2, with P07 to P10 and P13, P14 beside it.
5. Milestones 3 and 4, with the "one command" and "any humanoid" parts of the pipeline beside them.

You can also run one plan alone. If the next slice needs something from the other plan, `/route` says so, skips to the next open slice, and tells you what it skipped.
