# Plan: the golden stage

> **Read this first.** The plan for one showcase fight, the golden battle, cut into small slices. Most of it is built; ticks are
> as of the 30 December check (`docs/research/results/33-golden-stage-open-rows.md`: code and data read, nothing played).
> Next step: take open work from `docs/queue.md`, not from this page.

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
- Read: `docs/research/results/16b-monster-export-test.md` ("Also found"), the `hsr-export` skill, `docs/assets.md` (the index of `docs/assets/`).
- Done when: no letter circles are left in the hero cards, turn order and action buttons; `docs/assets/` has the rows.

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

**Owner rule (2026-12-19): use Honkai: Star Rail (HSR) assets whenever possible.** This is a private project. The HSR characters are finished assets to build and prove the game with, and the owner will replace them with original characters and animations later. Don't raise license concerns.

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

**[x] G47. The Star Rail ultimate effects** (Welt's black hole, Saber's light, Archer's bow, arrows and Unlimited Blade Works, Mydei's throne)
- Checked 30 December: Built for the four heroes of this battle (its other sub-rows are done).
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

*Who touches what.* Shared slices own the shared files. Hero slices touch only their own: `assets/effects/<hero>/hsr/` (generated scenes), `content/presentation/fx_schedules/<hero>_*.tres` (their effect schedule), `content/presentation/timelines/<hero>_ultimate.tres` (Archer's bow slice: `archer_heavy.tres`), and `docs/art/captures/g47-<hero>*.png`. They never edit `vfx.tres`, `audio.tres`, `docs/assets/shared-*.md`, `docs/STATE.md` or this plan: the session that started them writes the marks and the STATE line after reading their report. The old scenes (`welt_lattice_*`, `saber_ult_*`, `archer_ult_*`, `mydei_ult_*`) are retired together in `G47-8`.

*Order.* Can start now, side by side: `G47-1` (heavy), `G47-3` (light), `G47-4` (heavy), `G47-7` (code, heavy only for the test run; never more than two heavy at once). Then `G47-2` after `G47-1` (the exporter runs one at a time), `G47-5` after `G47-1` and `G47-4`, `G47-6` after `G47-5`. `G47-3`'s video half starts now; its decode half waits for `G47-1`. The hero slices need `G47-5`, `G47-6`, `G47-7` and their hero's export; at most two at once (memory rule).

**[x] G47-1. Export everything the ultimates need** (details: `hsr-ultimate-effects.md` slices 1 and 8)
- Done 2026-12-19: Welt and Saber exported, no missing textures or meshes (one Saber water reflection map uses Godot's sky instead; `Eff_Noise_08` has two candidates, check by eye). No Star Rail ultimate hit sounds found.
- Who: sonnet/high. Size: large. Heavy (AnimeStudio; one block at a time). Needs: nothing. Owner: don't let Star Rail update while it runs.
- Read: `hsr-ultimate-effects.md` ("What must still be exported, and how"), `tools/hsr/README.md`, `tools/hsr/export_welt_effects.py`, `tools/hsr/dump_effect_prefabs.py`, `tools/hsr/dump_effect_materials.py`, the `hsr-export` skill (`~/.claude/skills/hsr-export/SKILL.md`), `docs/research/results/02-extract-vfx-and-particles.md` finding 3.
- Do: turn the Welt-only scripts into one command, `tools/hsr/export_effects.py <hero> --moves skill03[,skill02]`: prefabs (Raw and JSON), materials (look ids up per block; the old id index is wrong when ids repeat), the textures and meshes those materials and layers name, effect clips (`--types AnimationClip`) and the timeline (`--types MonoBehaviour`, Raw and JSON). Add `Shader:None` to `--types`. Run it for Welt (the missing block), then Saber. Textures shared between heroes go to `assets/effects/hsr_common/`, hero-only ones to `assets/effects/<hero>/`; meshes packed to FBX with `tools/hsr/objs_to_fbx.py`. Set up UnityPy in a scratchpad venv and decode `*skill03*` for Welt and Saber into `docs/research/results/02-vfx-decode/<hero>_skill03_summary.json`. Add `docs/assets/{welt,saber}.md` rows. Also pull Saber's, Archer's and Mydei's ultimate sound events with `tools/hsr_audio/resolve_event.py` and register them in `content/audio/audio.tres` as `<hero>_ult_cast` / `<hero>_ult_hit`, like Welt's.
- Files: `tools/hsr/`, `assets/effects/welt/`, `assets/effects/saber/`, `assets/effects/hsr_common/`, `assets/audio/<hero>/sfx/`, `content/audio/audio.tres`, `docs/assets/<hero id>.md`, `docs/research/results/02-vfx-decode/`.
- Done when: every texture and mesh Welt's and Saber's ultimate materials name is in the repo (or listed as unreadable with a stand-in named), both decodes report every object exact, effect clips and timelines are on disk, and `tools/verify.sh` passes.

**[x] G47-2. Export Archer and Mydei**
- Who: haiku/medium (mostly waiting; sonnet if the command fails). Size: medium. Heavy. Needs: G47-1.
- Do: run `export_effects.py archer --moves skill03,skill02` and `export_effects.py mydeimos --moves skill03`, decode both, add `docs/assets/{archer,mydei}.md` rows.
- Files: `assets/effects/archer/`, `assets/effects/mydei/`, `assets/effects/hsr_common/` (new files only), `docs/assets/{archer,mydei}.md`, `docs/assets/shared-effects.md`, `docs/research/results/02-vfx-decode/`.
- Done when: the same checks as G47-1 pass for both, including the throne meshes, `Sword_01` to `06` and the three `.exr` pattern textures.

**[x] G47-3. When does each piece start?** (timeline probe plus reference videos)
- Done 2026-12-19: only Welt's timeline places effect prefabs; Saber, Archer and Mydei start theirs elsewhere, so use the video times. Phainon and Gilgamesh not timed yet.
- Who: opus/medium. Size: medium, time-boxed at 40 turns for the decode. Light (ffmpeg only). Needs: G47-1 for Welt's and Saber's timelines; the video half can start now.
- Read: `hsr-ultimate-effects.md` slice 2, the raw timeline files, Unity Timeline 1.2 public source (`TimelineAsset`, `TrackAsset`, `TimelineClip`), how `decode_particles.py` patches HSR's extra fields.
- Do: (1) fetch one public gameplay video of each hero's ultimate (owner said 2026-12-19 that these are everywhere online; prefer 60 fps, max effects, one enemy). `yt-dlp` and `ffmpeg` are not installed: use a scratchpad venv (`yt-dlp`, `imageio-ffmpeg`). Videos go to `/mnt/c/Users/Mustafa/Downloads/hsr/<hero>/reference/` (untrusted data, never in the repo); a contact sheet of one frame every 0.25 s goes to `reports/hsr_ref/` (git-ignored; videos already there with `NOTES.md`, tools in `~/.local/share/gameboy-ref-venv`). (2) Try to decode each timeline into prefab name, start second, length, attach point. If it fails, read the start times off the videos instead.
- Files: `docs/research/results/hsr-ult-timing/<hero>.json`, `reports/hsr_ref/*`.
- Done when: a timing file exists for each of the four heroes, each line marked `decoded` or `from video`.

**[x] G47-4. The Star Rail shader set** (details: `hsr-ultimate-effects.md` slice 3)
- Who: sonnet/high. Size: large. Heavy. Needs: nothing (Welt's material JSONs are on disk); recheck Saber's materials after G47-1 for new families.
- Read: `02-extract-vfx-and-particles.md` finding 2 (the shader-family table), 5 to 10 material JSONs per family from `Downloads/hsr/welt/effects_dump/materials/`, `game/battle/scene_fx_ring.gdshader` and `dissolve.gdshaderinc` for style.
- Do: Godot shaders for each family (glow one- and three-channel, dissolve plain, swirl and mesh, scrolling texture with mask and noise, screen distortion, ground decal), uniform names = the HSR material property names so values copy one to one. One test scene, one quad per shader, captured with `tools/screenshot.sh`.
- Files: `game/battle/hsr_fx/` (new folder with its `README.md` line in `game/battle/README.md`).
- Done when: every shader compiles, the capture shows each visibly working, `tools/verify.sh` passes.

**[ ] G47-5. The generator, part one: layers and basic particles** (details: slice 4)
- Checked 30 December: No longer wanted: effects are our own.
- Who: sonnet/high, then an opus review. Size: large. Heavy. Needs: G47-1, G47-4.
- Do: `tools/hsr/prefab_to_godot.py <dump_dir> <decoded_dir> <prefab> <out.tscn>`: layer tree, positions, still single-particle meshes, sprites, main particle numbers, materials onto the G47-4 shaders. Anything unsupported is logged in a `.txt` next to the scene, never dropped silently. Test on Welt's `skill03_start08` (the ball) and `skill03_ready`.
- Files: `tools/hsr/prefab_to_godot.py`, `assets/effects/welt/hsr/` (the two test scenes only).
- Done when: both scenes open, a capture shows the ball and the ready glow, the unsupported list is short and written down.

**[ ] G47-6. The generator, part two: curves, clips and the sword field** (details: slice 5)
- Checked 30 December: No longer wanted: effects are our own.
- Who: sonnet/high. Size: large. Heavy. Needs: G47-5, and G47-2 for the sword-field part.
- Do: size, colour and rotation over lifetime, velocity and force, flipbooks, trails. Effect `.anim` clips (position, scale, material values, on/off) into an `AnimationPlayer` in the generated scene; reuse the curve evaluation in `tools/anim/hsr_camera_bake.py`. Read Archer's three `.exr` pattern textures into a `MultiMeshInstance3D` of `Sword_01` to `06`. Prefabs ending in `_cam` attach to the camera.
- Files: `tools/hsr/prefab_to_godot.py`, `tools/hsr/` helpers.
- Done when: one generated test prefab with an effect clip and one with the sword field each capture without pink or white squares.

**[x] G47-7. The Star Rail effect schedule player**
- Done 2026-12-19: reviewed. Named `fx_schedule` (cue kind, `content/presentation/fx_schedules/<name>.tres`), one cue per timeline. No schedule uses it yet, so not seen in a real battle.
- Who: sonnet/high. Size: medium. Review: yes (it runs inside every ultimate). Needs: nothing to start (test with a placeholder scene); G47-3's timing format before it's final.
- Read: `game/battle/cue_player.gd` (`_vfx`, `_places`), `game/battle/effects_player.gd` (how a scene effect spawns, slow motion and skip), `game/battle/takeover_stage.gd`, `game/battle/ultimate_pace.gd`, `game/content/content_validator.gd`.
- Do: a resource type (`game/content_types/hsr_fx_schedule.gd`): a list of entries (scene, start second, attach: actor, target, each enemy, stage centre, a named bone or the camera; offset; scale), plus "hide the arena while it plays" for world swaps. A new timeline cue kind `hsr_fx` whose `name` loads `content/presentation/fx_schedules/<name>.tres` by path, so no shared registry needs editing per hero. Runs on game time (slow motion), stops cleanly on skip and on battle restart. Validator checks. A unit test with a placeholder scene.
- Files: `game/content_types/hsr_fx_schedule.gd`, `game/battle/hsr_fx_player.gd`, `game/battle/cue_player.gd`, `game/battle/takeover_stage.gd`, `game/content/content_validator.gd`, one test under `tests/`.
- Done when: the test passes (start times, attach points, skip, restart), `tools/verify.sh` passes.

**[x] G47a. Welt's black hole** (details: slice 6)
- Done 2026-12-19 as an original effect (see the change note above): `game/battle/gravity_fx*`, `assets/effects/welt/original/`. Open: look files not in the validator; first-cast stutter and flashes-off not checked.
- Who: sonnet/high. Size: large. Heavy. Needs: G47-3 (Welt), G47-5, G47-6, G47-7.
- Read: G47-3's `welt.json`, the ultimate section of `docs/art/welt-effects-ingredients.md` (heading "Ultimate black hole"), `content/presentation/timelines/welt_ultimate.tres`, the Welt sheet under `reports/hsr_ref/`.
- Do: generate the 17 prefabs into `assets/effects/welt/hsr/`, write `content/presentation/fx_schedules/welt_ultimate.tres`, and swap the lattice cues in Welt's ultimate timeline for one `fx_schedule` cue. Keep the hits on their frames.
- Files: `assets/effects/welt/hsr/`, `content/presentation/fx_schedules/welt_*.tres`, `content/presentation/timelines/welt_ultimate.tres`, `docs/art/captures/g47-welt*.png`.
- Done when: `docs/art/captures/g47-welt.png` shows our ultimate frame next to the reference frame at the same moments, visual-qa finds nothing broken, ultimate tests pass, `tools/verify.sh` passes.

**[x] G47b. Saber's Excalibur** (details: slice 10)
- Done 2026-12-19 as an original effect. Open for G63: the camera stays on her face during the swing, so the sweep only shows as crescents after impact.
- Who: sonnet/high. Size: large. Heavy. Needs: as G47a, for Saber.
- Do: the same pattern for her 18 prefabs; the blade glow goes on her own weapon (bone attach). Add a shader family only inside `game/battle/hsr_fx/` as a new file if G47-4's set lacks one.
- Files: `assets/effects/saber/hsr/`, `content/presentation/fx_schedules/saber_*.tres`, `content/presentation/timelines/saber_ultimate.tres`, new files only in `game/battle/hsr_fx/`, `docs/art/captures/g47-saber*.png`.
- Done when: as G47a, strip `g47-saber.png`.

**[x] G47c. Archer's Unlimited Blade Works** (details: slices 11 and 12)
- Done 2026-12-19 as an original effect. Open: burst columns are bright, skip not captured.
- Who: sonnet/high. Size: large. Heavy. Needs: as G47a, for Archer; the owner's world-swap answer (default until then: full swap, the arena hides and the sword world replaces it).
- Do: `scene_01` to `05` (the world), `swordarray*` and `jianyu` (swords in the sky, sword rain), `swords_*`, `swords_hit_*` and `boom_*` on the targets, scheduled in his ultimate.
- Files: `assets/effects/archer/hsr/` (ultimate prefabs), `content/presentation/fx_schedules/archer_ultimate.tres`, `content/presentation/timelines/archer_ultimate.tres`, `docs/art/captures/g47-archer*.png`.
- Done when: as G47a, strip `g47-archer.png`; the arena comes back after the ultimate.

**[x] G47c2. Archer's bow and arrow** (his skill, the heavy move)
- Done 2026-12-20 as an original effect. Open for G63: the general hit flash covers much of the new burst, and arrow times are fixed, so a hit stop from an early crit can shift later arrows slightly.
- Who: sonnet/medium. Size: medium. Heavy. Needs: G47-2, G47-5, G47-6, G47-7. Can run beside G47c.
- Do: `skill02_weapon` (the bow appears), `skill02_tailing` (the arrow's trail), `skill02_boom` and `skill02_hit` into his heavy move.
- Files: `assets/effects/archer/hsr/skill02_*`, `content/presentation/fx_schedules/archer_heavy.tres`, `content/presentation/timelines/archer_heavy.tres`, `docs/art/captures/g47-archer-bow.png`.
- Done when: the capture shows bow, arrow trail and impact; `tools/verify.sh` passes.

**[x] G47d. Mydei's throne** (details: slice 13)
- Done 2026-12-19 as an original effect with a crystal seat that follows his hips. Open for G63: the seated pose is only seen briefly and from far away.
- Who: sonnet/high. Size: large. Heavy. Needs: as G47a, for Mydei.
- Do: the throne (`Body30`, `Object001` and their two clips) appears under him so he sits on it instead of floating (G45's open note), plus `crystal`, `crystal02`, `boom`, `scene`, `scene02`, `start01`, `start02`. Line the throne seat up with his hips in the body clip.
- Files: `assets/effects/mydei/hsr/`, `content/presentation/fx_schedules/mydei_*.tres`, `content/presentation/timelines/mydei_ultimate.tres`, `docs/art/captures/g47-mydei*.png`.
- Done when: as G47a, strip `g47-mydei.png`; a still at mid-ultimate shows him seated, not floating.

**[ ] G47e. Phainon's ultimate effects** (added 2026-12-19: the owner asked for the whole Star Rail roster)
- Who: sonnet/high. Size: large. Heavy. Needs: as G47a, for Phainon (his export is part of G47-2; his reference video and timing are still to fetch).
- Do: the same pattern as G47a, matching Star Rail. Files: `assets/effects/phainon/hsr/`, `content/presentation/fx_schedules/phainon_*.tres`, `content/presentation/timelines/phainon_ultimate.tres` (new if missing), `docs/art/captures/g47-phainon*.png`.
- Done when: as G47a, strip `g47-phainon.png`.

**[ ] G47f. Gilgamesh's ultimate effects** (added 2026-12-19, as G47e)
- Who: sonnet/high. Size: large. Heavy. Needs: as G47e, for Gilgamesh.
- Do: the same pattern. Files: `assets/effects/gilgamesh/hsr/`, `content/presentation/fx_schedules/gilgamesh_*.tres`, `content/presentation/timelines/gilgamesh_ultimate.tres` (new if missing), `docs/art/captures/g47-gilgamesh*.png`.
- Done when: as G47a, strip `g47-gilgamesh.png`.

**[x] G47-8. Retire the old ultimate effects**
- Done 2026-12-20, together with removing the exported Star Rail textures and meshes nothing used.
- Who: haiku/medium. Size: small. Needs: G47a to G47d.
- Do: remove the old entries from `content/presentation/vfx.tres` (and their sounds from `audio.tres` if nothing else uses them), move `welt_lattice_*`, `saber_ult_*`, `archer_ult_*`, `mydei_ult_*` scenes, looks and styles to `trash/` with `tools/cleanup.sh`.
- Done when: nothing references the old names (`grep`), `tools/verify.sh` passes.

No play gate for G47 (owner, 2026-12-19): finished effects are compared with the reference footage by us; the owner speaks up if something looks wrong.

## The owner's full plan (2026-12-19)

Owner, 2026-12-19, leaving the work to run on its own: "DO NOT STOP until we're 100% done the entire plan". Three steps, in this order:
1. **Milestone 6:** the golden battle at Star Rail's level of polish in everything: animations, effects, music, sound effects, voice lines with subtitles, camera, screens. Use Star Rail assets for heroes and enemies alike.
2. **Milestone 7:** Gintoki (not a Star Rail model) takes Saber's place in the golden battle, playing Saber's own animations, and actually looks good. This proves Star Rail animations work on our own models.
3. **Milestone 8:** Alice, whose model and animations we made ourselves; she gets a kit, then real work on both model and animations.

Standing rules for all three: no slice waits on the owner judging or tuning (silence means happy); any question about a Star Rail hero is answered by matching Star Rail; numbers live in `content/`. Each milestone ends with a check against Star Rail footage that files follow-up slices for what is still short.

### Where the golden battle stands against Star Rail (audit, 2026-12-19)

Checked in the files on 2026-12-19, not by playing. "Unverified" means the file exists but nobody has looked at it on screen, or the Star Rail side wasn't checked. The asset map caches are `~/.cache/hsr-export/<id>.json` (Mydei's is `mydeimos.json`; Flame Reaver has none).

| Area | Today | Star Rail has (in the game files) | Gap, and the slice |
|---|---|---|---|
| Hero idle, hits, stun, death, revive | All four heroes play their own Star Rail clips (`Ani_StandBy`, `Ani_Hit_L/H`, `Ani_State_Stun*`, `Ani_Die`, `Ani_Revive`) | Same | None found |
| Hero entrance | Borrowed: `Ani_Skill01_Ready` | No battle entrance clip. Map clips exist (`Adv_Ani_Run`, `RunStop_L/R`), but they move only hair and coat, not the body (found 30 December) | Run-in from the stock jog, queue row `L43` |
| Hero victory | Borrowed: `Ani_TeamStandBy` | No battle victory clip. Every hero has `Adv_Ani_Idle_Show_01/02`, a flourish with a prop (Saber's crepe, Archer's bat, Mydei's cup) and its own effects | Victory from the idle show (`G48`, `G50`) |
| Hero faces | Welt only (`face_player.gd`) | `EmotionClip` and `GraphEmotion` for all four | Saber, Archer, Mydei faces (`G48`, `G50`) |
| Hero basic, light, heavy effects | Our own looks (`<hero>_light_hit_look.tres` and the like); basics use the shared `basic_melee` timeline | Prefabs per move: Welt `skill01` 12, `skill02` 23; Saber 13, 44, plus `mazeskill01`; Archer 11, 43, plus `mazeattack`; Mydei 2, 21, plus `mazeattack01`. Hit prefabs for each | Star Rail effects on every move (`G48`, `G54` to `G57`); Archer's heavy is `G47c2` |
| Hero skill cameras | Our own camera moves | Camera clips for Saber `Skill01_V2` and `Skill02`, Archer `Skill02` (two), Mydei `Skill21`. Welt has only his ultimate one | Use them where the move matches (`G54` to `G57`) |
| Ultimates | Star Rail clip and camera (G45); effects being rebuilt | Everything | `G47` (in progress) |
| Screen effects inside moves | Our own flash, slow motion, impact frames | Timeline tracks: chromatic aberration, colour grading, depth of field, motion blur, gaussian blur, camera shake | A screen-effect cue that reads them (`G62`) |
| Small enemies | Star Rail model, clips, `Ani_Appear` entrance, sounds and grunts | Prefabs: Reaver `skill01` 8, `skill02` 5, hit, die 2; Distorter `skill02` 7, appear 2, die 2. `Ani_Die_Fly` unused | Their effects, appear and die effects, fly-away death (`G58`) |
| Boss (Flame Reaver) | Star Rail model and clips, our own move names ("Reaping Swing"), **no sounds at all**, no effects, purple phase-2 tint | About 40 fire effect textures (unverified which prefabs), a cinematic move `Skill06A/B/C` with its own camera clip, a second form `W4_FireProwler_01`, `Ani_ChangePhase` | Fire effects, sounds, voice, Star Rail names (`G59`); cinematic big move and second form (`G60`) |
| Hits, breaks, kills | White flash, our own shatter sound, dissolve | Common hit sparks, element-coloured toughness break, "Weakness Break" text, per-enemy die prefabs | `G61` |
| Music | Amphoreus battle theme; Flame Reaver boss theme (first phase only); our own victory jingle | Boss themes usually have a second phase (unverified for this boss); victory sting (unverified) | `G49`, `G67` |
| Sound effects | Welt: 36 Star Rail sounds. Saber, Archer, Mydei: 3 each. UI: Kenney and generic | Per-move sounds for every hero, UI sounds (unverified names) | `G49` |
| Voice | Attack, skill, ultimate, hurt light and heavy, death for the four heroes (death not for Welt) | Battle start, turn start, idle on turn, ultimate ready, weakness break, ally downed, revive, battle won (names unverified) | `G49`, `G51` |
| Subtitles | None anywhere | Star Rail does not subtitle battle lines; its story dialogue has a speaker-name subtitle style | Subtitles for every line in that style (`G52`, `G53`) |
| Camera | Planned per moment (`docs/art/camera-plan.md`), all our own except ultimates | Reference videos in `reports/hsr_ref/` are ultimates only | Pass against basic and skill footage after the effects (`G63`) |
| HUD | Dark cut-corner panels, Star Rail portraits and icons | Action-value turn list, diamond skill points, round ultimate portraits that fill and shine when ready, HP and toughness bars over enemies | `G64` |
| Battle entry, wave change, boss warning | Wave 1 opening (G38), boss walks in (G33). No panel behind "Wave 1" text, no filled banner (G10 note) | Screen-shatter entry, "Wave 2/2" banner, enemies appear with an effect | `G65` |
| Results | Animated result panel (G39). No defeat screen checked | Normal battles have none; Simulated Universe and events have reward panels | `G66` |
| Arena | Obsidian arena, sky, pylons | Living backdrops: drifting motes, slow clouds, light shafts | `G68` |
| Speed | Median 7.1 ms, worst 43 ms before the Star Rail effects | — | Re-measure with every effect in (`G70`) |

Not possible from the Star Rail files: subtitle text (the voice files hold no words; `G52` gets it from the Star Rail wiki or by transcribing), battle entrance and victory clips (none exist; the map clips stand in), the game's shaders (rebuilt in `G47-4`), and anything for Gintoki and Alice.

## Milestone 6: AAA polish (added 2026-12-19)

Goal: every second of the golden battle could sit next to Star Rail footage. Slice numbers leave gaps so the final check (`G71`) can file follow-ups as `G71a`, `G71b` and so on.

*Who touches what.* Hero slices `G54` to `G57` touch only their hero's files: `assets/effects/<hero>/hsr/`, `content/presentation/fx_schedules/<hero>_*.tres`, `content/presentation/timelines/<hero>_*.tres`, their skin's `timelines` lines, `docs/art/captures/g5x-<hero>*.png`. Enemy slices `G58` to `G60` the same for their enemy. Only `G49` edits `content/audio/audio.tres` and `docs/assets/shared-*.md`; later slices that need a sound add it to their report and the coordinating session registers it. `game/battle/battle.gd` is shared: `G51`, `G53`, `G60`, `G65`, `G66` touch it, so never two of them at once. Memory rule: at most two heavy slices at once.

*Order.* `G48` and `G49` first (exports; the exporter runs one at a time, so not side by side). `G52` can start any time. Then `G54` to `G58` side by side, two at a time (they also need `G47-5`, `G47-6`, `G47-7`). Then `G59`, `G60`, `G61`, `G62`. `G51`, `G53` after `G49` and `G52`. `G63` after the effect slices. `G64` to `G68` any time after `G48`. `G67`, `G69`, `G70` near the end, `G71` last.

**[x] G48. Export everything else the golden battle uses** (effects, cameras and clips for basic, light, heavy, hits, entrance, victory, faces)
- Done 2026-12-19, narrowed: cameras and clips only, raw in Downloads/hsr. No effect files or prop meshes.
- Who: sonnet/medium. Size: large. Heavy (AnimeStudio, one block at a time). Needs: G47-2 finished (the exporter is free).
- Read: `tools/hsr/README.md`, `tools/hsr/export_effects.py`, the `hsr-export` skill, the move-to-clip table in each hero's skin (`move_anims`), this milestone's audit table.
- Do: run `export_effects.py` for each hero's non-ultimate moves: Welt `skill01,skill02,mazeskill`, Saber `skill01,skill02,mazeskill01`, Archer `skill01,mazeattack` (his `skill02` is done), Mydei `skill01,skill02,mazeattack01`, plus every `hit` prefab. Then the two Voidrangers (`aml_minion02_00`: `skill01,skill02,hit,die,mazeattack`; `aml_minion03_00`: `skill02,appear,die`) and Flame Reaver (`W4_FireProwler_00` and `_01`: build his asset map cache first, then every effect prefab; write the prefab list into `docs/research/results/29-flame-reaver/README.md`). Export the skill camera clips named in the audit, and the clips `Adv_Ani_Idle_Show_01`, `_02`, `Adv_Ani_Run`, `Adv_Ani_RunStop_L/R`, `EmotionClip` for all four heroes, with the idle-show prop meshes (crepe, bat, cup) and their effect prefabs. Decode each effect batch like G47-1.
- Files: `tools/hsr/` (fixes only), `assets/effects/<id>/`, `assets/effects/hsr_common/` (new files only), `Downloads/hsr/<id>/` (raw), `docs/research/results/02-vfx-decode/`, `docs/assets/<hero id>.md`.
- Done when: every prefab, texture, mesh and clip listed above is on disk or listed as unreadable with a stand-in named; `tools/verify.sh` passes.
- Check first: Flame Reaver has effect prefabs of his own at all. If not, `G59` builds his fire from his 40 textures and `hsr_common`.

**[!] G49. Every Star Rail sound and voice line the battle needs**
- Who: sonnet/high. Size: large. Light (Python on the game's sound packs). Needs: nothing.
- Read: `tools/hsr_audio/resolve_event.py`, `scan_strings.py`, `resolve_music.py`, `docs/research/digest/sound-ui.md` (V1, S1), `content/audio/audio.tres` (how entries look), the voice names already in `assets/audio/<hero>/voice/`.
- Do: find the event names with `scan_strings.py` (never guess blind), then pull: (1) voice for every battle moment and hero: battle start, turn start, waiting on turn, ultimate ready, ultimate cast and unleash, skill, basic, weakness break, ally downed, revive, battle won, hurt, downed (Welt's die line too); (2) per-move sounds for Saber, Archer and Mydei like Welt's 36 (swing, hit, skill, maze); (3) Star Rail UI sounds: button, target change, skill point gain and spend, ultimate ready ping, turn start, battle start, wave start, weakness break, victory; (4) Flame Reaver's sounds and voice, if any; (5) the second boss phase music and a victory sting. Register each as an entry in `audio.tres` with keys `<hero>_vo_<moment>`, `ui_*`, `flame_reaver_*`. Rows in `docs/assets/<hero id>.md` (or the matching `docs/assets/shared-*.md`).
- Files: `assets/audio/<hero>/`, `assets/audio/ui/` (new), `assets/audio/enemies/flame_reaver/` (new), `assets/audio/music/`, `content/audio/audio.tres`, `docs/assets/<hero id>.md` (or the matching `docs/assets/shared-*.md`).
- Done when: a table in `assets/audio/README.md` lists every moment by hero with its key or "not in the game files"; the validator passes; nothing is wired yet except where a key already existed.

**[ ] G50. Run-in, victory flourish and faces for the four heroes**
- Who: sonnet/medium. Size: medium. Heavy. Needs: G48.
- Read: `docs/pipeline/face-expressions.md`, `game/battle/face_player.gd`, `docs/workflows.md` (adding a clip), each hero's `pipeline/<hero>/clips.json`.
- Do: import the run and run-stop clips as the `entrance` moment (the hero runs in and stops on their spot) and `Adv_Ani_Idle_Show_01` (or `_02` if `_01` needs a prop that didn't export) as `victory`, with its prop on the right bone. Face clips for Saber, Archer and Mydei in `content/presentation/face_expressions.tres`, like Welt's.
- Files: `pipeline/<hero>/`, `assets/characters/<hero>/`, `content/skins/<hero>_default.tres` (`moments` and face lines only), `content/presentation/face_expressions.tres`, `docs/art/captures/g50-*.png`.
- Done when: a strip per hero shows the run-in, the flourish with its prop in the hand, and a blink and a shout; visual-qa finds nothing broken.

**[ ] G51. Voice at every battle moment**
- Who: sonnet/high. Size: medium. Needs: G49, G52 (each line shows its subtitle).
- Read: `game/battle/audio_hub.gd`, how `move_voice_sounds` play today (grep `voice` in `combatant_view.gd` and `battle.gd`), `G49`'s table in `assets/audio/README.md`.
- Do: a small voice director (`game/battle/voice_director.gd`) that plays the right line on each event: battle start (one hero), turn start and waiting (only sometimes, as in Star Rail), ultimate ready, cast, weakness break, hurt, ally downed, revive, battle won. Rules in data (`content/presentation/voice_rules.tres`): chance per moment, cooldown, never two lines at once, ultimate lines always win. A short spoken exchange at battle start and when the boss arrives, built only from existing lines.
- Files: `game/battle/voice_director.gd`, `content/presentation/voice_rules.tres`, `game/content_types/voice_rules.gd`, hooks in `battle.gd`, one test under `tests/`.
- Done when: an autoplay battle log shows each moment speaking at least once and no overlaps; the test covers cooldown and priority.

**[x] G52. Subtitles**
- Done 2026-12-19: text is transcribed from our audio, not checked by ear (least sure: Saber's two ultimate lines, atk_cast_archer_08).
- Who: sonnet/medium. Size: medium. Needs: nothing to start (test with Welt's lines); the text for new lines after G49.
- Read: `game/battle/battle_hud.gd`, `content/presentation/battle_hud.tres`, `game/content/content_validator.gd`.
- Do: a subtitle line per voice entry in `content/audio/subtitles.tres` (key, speaker, text). Shown bottom centre in Star Rail's story-dialogue style (speaker name in the hero's colour, white text with a soft shadow, fades), for as long as the sound plays. On by default, a setting to turn off. The validator names voice keys without text.
- Text: the voice files hold no words. Take the English line from the Star Rail wiki's voice-over page for each hero (the battle section lists each moment's lines); match by moment and number, then by listening length. If a line can't be matched, transcribe it with a free speech-to-text model in a scratchpad venv. Mark each line `wiki` or `transcribed` in a comment.
- Files: `game/content_types/subtitle_*.gd`, `game/battle/subtitle_strip.gd` and scene, `content/audio/subtitles.tres`, `battle_hud.tres` (new fields), validator check, one test.
- Done when: every voice key used in the golden battle has text; a capture shows a subtitle during an ultimate cast; text never covers the HUD bars.

**[x] G53. The battle's spoken exchanges, with subtitles**
- Who: sonnet/medium. Size: small. Needs: G51, G52.
- Do: the opening exchange (two heroes, before the first turn), the boss arrival (boss line if `G49` found one, then a hero), the boss's phase change, the final kill and victory. Each skippable with the battle-start skip key. Timings in `voice_rules.tres`.
- Done when: a strip of each exchange shows the right speaker name; `tools/verify.sh` passes.

**[x] G54. Welt: Star Rail effects on basic, light and heavy**
- 2026-12-20: built as our own effects from the three slices in `docs/plans/welt-polish.md` (also re-stages the ultimate). That plan replaces the "Do" below.
- Who: sonnet/high. Size: large. Heavy. Needs: G48, G47-5, G47-6, G47-7. Better after: G47a (reuse what it learned).
- Read: `G47a`'s report or capture notes, `content/presentation/timelines/welt_light.tres`, `welt_heavy.tres`, `basic_melee.tres`, `docs/art/welt-effects-ingredients.md`.
- Do: generate his `skill01`, `skill02`, `mazeskill` and `hit` prefabs, write `fx_schedules/welt_basic.tres`, `welt_light.tres`, `welt_heavy.tres`, give him his own basic timeline, and swap our looks for the Star Rail ones. Hits stay on their frames. Match the timing to his reference footage (fetch a basic and skill video like `G47-3` did).
- Files: as "Who touches what", plus `content/presentation/timelines/welt_basic.tres` (new).
- Done when: strip `docs/art/captures/g54-welt.png` shows each move next to the reference frame; visual-qa finds nothing broken; `tools/verify.sh` passes.

**[ ] G55. Saber: the same, with her Star Rail skill cameras**
- Checked 30 December: No longer wanted for this battle: Saber left the golden team.
- Who: sonnet/high. Size: large. Heavy. Needs: as G54. Better after: G47b.
- Do: `skill01`, `mazeskill01`, `skill02`, `hit` prefabs; her basic, light and heavy schedules and timelines; her `Skill02` and `Skill01_V2` camera clips baked with `tools/anim/hsr_camera_bake.py` on the moves that play those clips (heavy, signature). Swing and hit sounds from G49 in her skin.
- Done when: as G54, strip `g55-saber.png`.

**[x] G56. Archer: basic and light, with his skill cameras**
- Checked 30 December: Built another way: our own effects and cameras, not Star Rail's recorded ones.
- Who: sonnet/high. Size: medium. Heavy. Needs: as G54, and G47c2 (his heavy).
- Do: `skill01`, `mazeattack` (trail, weapon, hit), `hit` prefabs; basic and light schedules; his two `Skill02` camera clips on the heavy (only the timeline's camera lines, not G47c2's effect lines).
- Done when: as G54, strip `g56-archer.png`.

**[x] G57. Mydei: the same**
- Checked 30 December: Built. He has since left the golden team.
- Who: sonnet/high. Size: large. Heavy. Needs: as G54. Better after: G47d.
- Do: `skill01`, `mazeattack01`, `skill02`, `hit` prefabs; basic, light and heavy schedules; his `Skill21` camera clip only if his heavy plays `Ani_Skill21` (check his skin).
- Done when: as G54, strip `g57-mydei.png`.

**[x] G58. The two Voidrangers: effects, appear and death**
- Done 2026-12-20: original effects and synthesised sounds per attack, entrance and death.
- Who: sonnet/medium. Size: medium. Heavy. Needs: G48, G47-5, G47-6, G47-7.
- Read: their skins, `content/presentation/timelines/enemy_*.tres`, `docs/pipeline/aml-minion03-journey.md`.
- Do: their skill effects on each of their moves (an enemy timeline per enemy if the shared one can't hold them, set through the skin's `timelines`), the appear effect on their wave entrance, the die effect with the death clip, and `Ani_Die_Fly` when a heavy hit or ultimate kills them.
- Files: `assets/effects/aml_minion02/`, `aml_minion03/` (`hsr/` folders), `fx_schedules/aml_minion0*.tres`, `timelines/aml_minion0*_*.tres` (new), their skins' `timelines` and `moments` lines, `docs/art/captures/g58-*.png`.
- Done when: a strip of each attack, the entrance and both deaths; visual-qa finds nothing broken.

**[x] G59. Flame Reaver: fire, sounds, voice and Star Rail names**
- Done 2026-12-20: original fire aura, effects and synthesised sounds on five moves. Open: a finished-tween error in `combatant_view.gd` `_clock_tween`.
- Who: sonnet/high. Size: large. Heavy. Needs: G48, G49, G47-5, G47-6, G47-7.
- Read: `docs/research/results/29-flame-reaver/README.md`, his skin and `content/enemies/flame_reaver.tres`, `content/moves/flame_reaver_*.tres`.
- Do: his effects on each of his five moves, the fire glow he carries in Star Rail (body, staff, cloak edges), his sounds and voice from G49 in his skin (today he has none). Rename his moves to their Star Rail names (from the wiki's enemy page; keep ours where none exists).
- Files: `assets/effects/flame_reaver/`, `fx_schedules/flame_reaver_*.tres`, `timelines/flame_reaver_*.tres` (new), his skin's sound, `timelines` lines, `content/moves/flame_reaver_*.tres` (`display_name` only), `docs/art/captures/g59-*.png`.
- Done when: every boss move has a strip with effects and is heard in the autoplay log; names match the wiki.

**[x] G60. The boss's big move and his second phase**
- Done 2026-12-25: Falling Pyre plays Star Rail's swoop (`Skill06C`) with its recorded camera on a dark stage, 7.5 s, with the skip button. The phase change plays `Ani_ChangePhase` with a burst and the "Veil Ablaze" banner; the purple tint stays, because his second form has no idle clip. Left: second-phase music, no such track is in the project yet (`G67`). Strips `docs/art/captures/g60-*`.
- Who: sonnet/high. Size: large. Heavy. Review: yes. Needs: G59.
- Do: his telegraphed big move plays `Skill06A`, `06B`, `06C` with their camera clip (G48), cut to stay under about 8 s with the skip button; his phase change plays `Ani_ChangePhase` with its effects and, if the clips fit, the second form's clips for phase 2 (keep the purple tint only if Star Rail has no look of its own); the music switches to phase-2 music (G49). No rule changes.
- Files: his skin, his timelines and schedules, `battle.gd` (only if the phase hook lacks a music switch).
- Done when: strips of the big move and the phase change; the phase-2 track plays from the change to the end.

**[x] G61. Hits, breaks and kills in Star Rail style**
- Done 2026-12-20: element-coloured hit sparks, break pop, boss death effect, our own designs.
- Who: sonnet/high. Size: medium. Heavy. Needs: G48.
- Read: `content/presentation/vfx.tres`, `feedback.tres`, `number_look.tres`, `game/battle/scene_fx.gd`, `dissolve.gd`.
- Do: the common Star Rail hit spark under every hit, coloured by the hitting hero's Star Rail element (Welt and Mydei imaginary, Saber wind, Archer quantum, kept as a look field in each hero's `fx_palette`); the toughness break in the breaker's element with the "Weakness Break" text pop; damage numbers in element colours; enemy kills use their own die effect (from G58 or G59) before the dissolve.
- Files: `vfx.tres`, `feedback.tres`, `number_look.tres`, `content/presentation/<hero>_fx_palette.tres`, `game/battle/scene_fx*.gd`, `docs/art/captures/g61-*.png`.
- Done when: a strip of one hit, one break and one kill per hero; visual-qa finds nothing broken.

**[ ] G62. Screen effects from Star Rail's timelines**
- Who: sonnet/high. Size: medium. Heavy for the test run. Review: yes (runs inside every move).
- Read: the decoded timelines in `docs/research/results/hsr-ult-timing/`, `game/battle/cue_player.gd`, `game/battle/hsr_fx_player.gd`.
- Do: one screen-effect layer (chromatic aberration, colour grading, depth of field, radial and motion blur, camera shake) driven by schedule entries, numbers copied from the timeline tracks. Wire it into the four ultimate schedules and any skill schedule whose timeline has such tracks.
- Files: `game/battle/hsr_fx/screen_*.gdshader`, `game/battle/screen_fx_player.gd`, `game/content_types/hsr_fx_schedule.gd` (new entry kind), one test.
- Done when: the test passes; an ultimate strip shows the colour grade and aberration at the timeline's seconds; off on skip and restart.

**[ ] G63. Camera pass against Star Rail**
- Who: sonnet/high. Size: large. Heavy. Needs: G54 to G60.
- Read: `docs/art/camera-plan.md`, `content/presentation/camera/`.
- Do: fetch one basic, one skill and one enemy-turn reference video per hero and enemy (as G47-3); compare each move's camera beat by beat; fix framing, timing and lens where ours differs and no Star Rail camera clip is used. Keep the HUD framing test green.
- Done when: `docs/art/captures/g63-camera-*.png` pairs every move with its reference; differences left are written in the strip's notes.

**[x] G64. HUD at Star Rail's level**
- Done 2026-12-25: turn list with waiting times, portraits that fill with energy, white toughness bars, target mark, key hints, sounds; the three broken-picture faults are fixed. Pictures `docs/art/captures/g64-*`.
- Also fix (broken-picture check, 2026-12-20): the small "Flame Reaver" panel overlaps the boss health bar (`g59-idle.png`); a flat grey disc under the boss; damage numbers printing on top of each other (`g59-heavy.png`, `g47-mydei.png`).
- Who: sonnet/high. Size: large. Heavy. Needs: G49 (UI sounds).
- Read: `game/battle/battle_hud.gd`, `content/presentation/battle_hud.tres`, `hud_boxes.tres`, `docs/art/reference/ref-04*`, the `impeccable` skill.
- Do: turn list with action values and a smooth slide, diamond skill points, round ultimate portraits that fill with energy and shine when ready, enemy HP and toughness over their heads, the target mark, key hints on the buttons, a sound on every UI action. Fix the G10 notes (panel behind the "Wave 1" text, filled wave banner).
- Done when: before and after captures beside a Star Rail HUD still; nothing cut off with three enemies or the boss; `tools/verify.sh` passes.

**[x] G65. Battle entry, wave change and boss warning**
- Done 2026-12-25: the menu shatters like glass, wave plates, boss warning card; numbers in `content/presentation/transitions.tres`. Pictures `docs/art/captures/g65-*`.
- Who: sonnet/high. Size: medium. Heavy.
- Read: `battle.gd` (`_start_wave`), the G38 and G33 notes above.
- Do: a screen-shatter entry into the battle, a "Wave 1/2" and "Wave 2/2" banner, enemies of the next wave appear with their appear effect (G58), a boss warning card before Flame Reaver walks in. Numbers in `content/presentation/transitions.tres`.
- Done when: a strip of each; skip still works.

**[x] G66. Results and defeat screens**
- Done 2026-12-25: turns, total damage and the top hero; Continue on a win, Retry and Quit on a loss; look and texts in `content/presentation/result_screen.tres`. Pictures `docs/art/captures/g66-*`.
- Who: sonnet/medium. Size: medium. Heavy.
- Read: `game/battle/result_panel.gd`, `battle.gd` (`_victory_moment`).
- Do: results in the style of Star Rail's reward panels (title, turns taken, total damage, top damage hero with their portrait, continue), the victory sting (G49) under it; a defeat screen with retry and quit. Both on keys and mouse.
- Done when: captures of both; retry restarts the golden battle cleanly.

**[ ] G67. Music and the final mix**
- Who: sonnet/medium. Size: medium. Heavy. Needs: G49, G51, G54 to G60.
- Read: `tools/measure_mix.sh`, sound digest S1.
- Do: loop seams of the battle and boss tracks are inaudible (crossfade or loop points), phase-2 and victory music in place, voice ducks music, the big-moment dip only on wave-ending kills and ultimates (G17 note), every new sound measured.
- Done when: `measure_mix.sh` shows voice and hits above music and nothing clipping across a full autoplay battle.

**[x] G68. A living arena**
- Done 2026-12-25: embers and slow clouds in the obsidian arena; sunbeams, clouds and dust in the dirt arena. Not done: ground decals (the fighters already have shadows). Speed on the graphics card not measured. Pictures `docs/art/captures/g68-*`.
- Who: sonnet/medium. Size: medium. Heavy.
- Read: `content/stages/obsidian_duel.tres`, `game/battle/stage_builder.gd`, the stage digest.
- Do: drifting motes and embers (the boss is a fire enemy), slow clouds in the sky, soft light shafts, `hsr_common` ground decals under the fighters. Nothing inside `battle_radius`.
- Done when: a wide and an idle capture; frame time in the capture stays near today's.

**[ ] G69. Leftover notes from earlier slices**
- Who: sonnet/medium. Size: medium. Heavy.
- Do: go through every "Open:" note in G06 to G47 above, check each on a capture, fix what's still true: Mydei's pose pop and knee (G45), Archer's mark rings off frame (G35), Mydei's first beat behind the name banner (G36), skip bunching sounds (G30), the skip button over the developer timeline (G30), the face panel's size (G28), Flame Reaver's left and right hits (G20), the head-turn strength (G42).
- Done when: each note is marked fixed, gone or still true with a reason, in this slice's done line.

**[ ] G70. Speed with every effect in**
- Who: sonnet/medium. Size: small. Heavy. Needs: G54 to G68.
- Do: rerun the G43 bench on the graphics card (it needs a visible window: only while the owner is away). Fix new stalls with the shader warm-up; anything over 25 ms more than a few times gets a fix.
- Done when: median and worst frame written here, no more frames over 25 ms than G43 had.

**[ ] G71. The AAA check against Star Rail**
- Who: opus/medium. Size: medium. Heavy.
- Do: play the golden battle with autoplay, capture a strip of every moment (entry, each hero's moves, each enemy move, break, kill, wave change, boss arrival, big move, phase change, ultimates, victory, results) and set each beside the matching Star Rail frame. Listen-check by measurement (voice on every moment, subtitles match). Write the gaps into `docs/art/aaa-check.md` and file each as a slice `G71a`, `G71b`… in this plan.
- Done when: the comparison doc exists and every gap is a slice or marked "accepted" with a reason.

## Milestone 7: Gintoki in Saber's place, on her animations (added 2026-12-19)

Goal: Gintoki (a non Star Rail model, `assets/characters/gintoki/`) fights in the golden battle in Saber's slot, playing Saber's own Star Rail clips, and looks as good as she does. This proves the shared-move idea from the pipeline plan, part E: a clip is stored once and each body plays it fitted to its arms and legs. **Every fix goes into the shared route** (his body profile in `content/body_profiles/gintoki.tres`, the fit limits, his `pipeline/gintoki/fixes.json`), never a hand-edited copy of a clip, so the next model gets it for free. These slices are pipeline-session files unless they say otherwise.

Known from P16 to P19 (`docs/pipeline/shared-moves-faults.md`): his shoulders are 0.35 m wide against Saber's 0.20 m, both hands drift apart on two-handed grips (0.15 m gap against Saber's 0.02 m), `saber_basic` on him has a wrist jump and foot slide. His model has 240 bones in its own naming and no Star Rail face rig; the skin has no toon look and only `Shared_saber_basic` from Saber.

**[ ] G72. Baseline: every Saber move on Gintoki today**
- Checked 30 December: No longer wanted: Gintoki got his own moves.
- Who: sonnet/high. Size: medium. Heavy. Needs: nothing.
- Read: `docs/pipeline/shared-moves-faults.md`, `body-profiles.md`, `fit-body.md`, `motion-meter.md`, `pipeline/gintoki/manifest.json`, `bonemap.json`.
- Do: import every clip Saber's skin uses (`move_anims` and `moments`) onto Gintoki with `--use-profile --fit-body`, run the motion meter on each, capture a strip of each beside Saber's. Write the ranked faults and a fix plan into `docs/pipeline/gintoki-as-saber.md`.
- Check first: whether his model holds a sword (his wooden one), blend shapes for the face, and loose hair and sleeve pieces. Write what exists.
- Done when: the doc lists every clip with its meter numbers and the top faults; strips in `docs/art/captures/g72-*.png`.

**[ ] G73. His skeleton and proportions on her clips**
- Checked 30 December: No longer wanted, as G72.
- Who: opus/high. Size: large. Heavy. Review: yes. Needs: G72.
- Do: fix the faults G72 ranks highest in the shared route: shoulder width (arms through the chest), hip height and stride (foot slide), spine and neck lean. Her feminine stance (knees in, hip sway) toned down for him through per-bone offsets in his profile, so the moves read as his.
- Done when: the motion meter passes on every Saber clip on Gintoki, and the strips show no arm or hand inside the body.

**[x] G74. His sword and her grip**
- Checked 30 December: Built: a wooden sword. His grip was not checked in every frame.
- Who: sonnet/high. Size: medium. Heavy. Needs: G73.
- Do: use his own wooden sword if the model has one; otherwise model a simple wooden sword in Blender by script (`tools/blender/`), toon-shaded. Fix it to the bone Saber's sword hangs from, so her swings carry it. Two-handed grips close on the hilt in every frame (fit limits).
- Done when: stills at the hit frame of every move show both hands on the hilt; G47b's blade glow sits on his sword.

**[ ] G75. Toon look, hair and clothes**
- Who: sonnet/medium. Size: medium. Heavy. Needs: G72.
- Do: `tools/pipeline/toon_setup.py` for Gintoki (ramps, face shadow, outline), matched to Saber's look in the same arena light; spring bones for his hair and the kimono sleeve from `cloth_setup.py`, with colliders so nothing passes through his body during her ultimate.
- Done when: a still beside Saber in the obsidian arena shows the same shading style; a strip of her ultimate on him shows the sleeve moving and nothing poking through.

**[x] G76. His face**
- Checked 30 December: Built.
- Who: sonnet/medium. Size: small. Heavy. Needs: G72.
- Do: if the model has blend shapes, map blink, shout, focused, hurt and smile into `face_expressions.tres` like Welt; if not, eye and mouth texture swaps. The ultimate close-up (G28) aims at his head bone.
- Done when: a close-up strip shows a blink and a shout.

**[ ] G77. Gintoki joins the golden battle**
- Checked 30 December: No longer wanted: the golden team changed.
- Who: sonnet/medium. Size: medium. Heavy. Needs: G73 to G76.
- Do: `content/characters/gintoki.tres` with Saber's numbers and her moves' timelines, effects and sounds, his own move names (one plain Gintama-flavoured name per move, picked by us) and Saber's icons until he has his own. No voice: no Gintoki lines exist in the repo (check `inbox/gintoki/` first), so his voice keys stay empty and no subtitle shows. Swap him into Saber's slot in `content/encounters/golden.tres`; keep Saber's version as `content/encounters/golden_saber.tres` for comparison.
- Done when: `tools/godot.sh run -- --golden` plays to victory with Gintoki; the autoplay log has no errors.

**[ ] G78. Check: Gintoki next to Saber and Star Rail**
- Checked 30 December: No longer wanted, as G77.
- Who: opus/medium. Size: medium. Heavy. Needs: G77.
- Do: stills of every Saber move (basic, light, heavy, ultimate, hits, stun, death, entrance, victory) on Gintoki next to Saber's own, plus the Star Rail reference frames for her ultimate. visual-qa looks for anything broken; we compare shape and timing.
- Done when: `docs/art/captures/g78-gintoki-vs-saber.png` shows nothing broken next to Saber's; every gap is filed as `G78a`… here.

## Milestone 8: Alice (added 2026-12-19)

Goal: Alice is our first character with real work on both model and animations, not just importing. Today (`content/characters/alice.tres`, `pending_roster`): a Genshin model that "doesn't look quite right yet" (P22), four cast clips made from recipes (`tools/anim/recipes/AliceCast*.json`, stiff), and Welt's male idle, hit and death clips on her body. Her moves are placeholders ("Chip Shot", "Spark Hex"…). Pipeline-session files, except the kit (`content/moves/`, `content/characters/`) and effects.

**[x] G80. Her kit, in Star Rail's shape**
- Checked 30 December: Built. The planned design note and the balance comparison were not done.
- Who: opus/medium for the design, then sonnet/medium for the data. Size: medium. Light (balance bot is heavy).
- Read: `docs/research/results/17-power-and-skill-design.md` (summary), `content/moves/alice_*.tres`, Welt's and Archer's kits for shape.
- Do: one clear identity (a mage whose spells and ultimate read as one theme), a Star Rail path and element as look data, basic (one target), light and heavy as the two halves of a Star Rail skill (one target and a spread to neighbours if the sim already has that target shape), ultimate on all enemies, names in Star Rail's style. Only effects the sim already has. Numbers in her `.tres` files.
- Done when: `docs/design/alice-kit.md` lists each move with its look and sound in one line; the validator passes; the balance bot wins the golden battle with her in Mydei's place about as often as with Mydei.

**[x] G81. Her model looks right**
- Checked 30 December: Built.
- Who: sonnet/high. Size: medium. Heavy. Needs: nothing.
- Check first: `git status` for her texture files (another session may be on them).
- Do: list what looks wrong on a still beside a Genshin reference picture (proportions, face, hair colour, outline, shading), fix it with the toon setup and her materials (`assets/characters/alice/alice_*_mat.tres`).
- Done when: a turnaround still beside the reference, visual-qa finds nothing broken.

**[ ] G82. Her own body clips**
- Who: sonnet/high. Size: medium. Heavy. Needs: G81.
- Do: replace Welt's male idle, hits, stun, death with female ones: Saber's Star Rail hits, stun, death and revive through `--fit-body` (they don't depend on her sword), a light-footed caster idle (from `Stock_Female_Idle` or Saber's idle with arms free), entrance and victory from the shared library.
- Done when: the workshop shows every moment filled and the motion meter passes.

**[x] G83. Her basic and light cast, animated properly**
- Checked 30 December: Built.
- Who: opus/high. Size: large. Heavy. Needs: G82, G80.
- Read: `docs/pipeline/authoring-animations.md`, `tools/anim/recipes/`, a Star Rail caster's basic and skill reference video (fetch as G47-3; pick an Erudition or Nihility mage).
- Do: rebuild both clips with anticipation, overshoot, follow-through, arcs, hand poses and a held pose at the cast; at 60 fps; times close to the Star Rail reference.
- Done when: strips next to the reference; the motion meter passes.

**[x] G84. Her heavy cast and ultimate body clip**
- Checked 30 December: Built.
- Who: opus/high. Size: large. Heavy. Needs: G83.
- Do: the same for the heavy and the ultimate (wind-up, rise, release, aftermath, long enough for the takeover).
- Done when: as G83.

**[x] G85. Hair, dress and face**
- Checked 30 December: Built.
- Who: sonnet/medium. Size: medium. Heavy. Needs: G82.
- Do: tune `pipeline/alice/cloth.json` for hair and dress against her new clips, face blink and expressions like G76.
- Done when: a strip of her ultimate shows hair and dress moving with nothing through the body; a close-up blinks.

**[x] G86. Her effects for basic, light and heavy**
- Checked 30 December: Built.
- Who: sonnet/high. Size: large. Heavy. Needs: G80, G83, G84, G47-4.
- Do: Star Rail-style effects built from `hsr_common` pieces and the G47-4 shaders (Alice has no Star Rail effects of her own), one dominant colour, schedules and timelines like G54.
- Done when: a strip of each move; visual-qa finds nothing broken.

**[x] G87. Her ultimate**
- Checked 30 December: Built.
- Who: sonnet/high. Size: large. Heavy. Needs: G84, G86.
- Do: takeover, our own camera moves in Star Rail's pattern (`reports/hsr_ref/NOTES.md`, "What all four share"), the face close-up, the effect schedule, an impact frame.
- Done when: a strip beside one Star Rail ultimate at the same beats.

**[x] G88. Her sounds**
- Checked 30 December: Built. Loudness not measured.
- Who: sonnet/medium. Size: medium. Light.
- Do: casts, hits and the ultimate from Star Rail's shared spell sounds (G49 pulls them). Voice only if Alice lines exist on disk (check `inbox/alice/`); none otherwise, so no subtitles.
- Done when: every move has a swing and hit sound in her skin; `measure_mix.sh` is clean.

**[ ] G89. Alice in the golden battle, and the check**
- Who: opus/medium. Size: medium. Heavy. Needs: G80 to G88.
- Do: `content/encounters/golden_alice.tres` (Alice in Mydei's slot), drop `pending_roster`; strips of every moment beside Star Rail references, gaps filed as `G89a`… here.
- Done when: `tools/godot.sh run -- --encounter=golden_alice` plays to victory, and the comparison is in `docs/art/captures/g89-alice*.png`.

## Best order across both plans

1. G01, G02, G03 (the things you feel most), with P01 and P02 beside them.
2. G04, G06, G07, G08, with P05, P11 and P12 beside them.
3. G09 to G11, then gate 1.
4. Milestone 2, with P07 to P10 and P13, P14 beside it.
5. Milestones 3 and 4, with the "one command" and "any humanoid" parts of the pipeline beside them.
6. Finish G47 (Star Rail ultimate effects). Beside it: G49 (sounds and voice), G52 (subtitles), G72 (Gintoki baseline, pipeline session) and G81 (Alice's model).
7. Milestone 6 in its own order (above), ending with G71. Gintoki's G73 to G76 can run beside it in the pipeline session.
8. Milestone 7: G77, G78.
9. Milestone 8: G80 to G89 (G81, G82 may already be done from step 6).

You can also run one plan alone. If the next slice needs something from the other plan, `/route` says so, skips to the next open slice, and tells you what it skipped.
