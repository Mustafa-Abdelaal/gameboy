# Digest: tools and checks (what the machine does so Haiku does not have to)

Sources (`../results/`): E01 LLM writes poses, E02 polish by script, E03 AI motion, E04 automatic checks, E05 reusing clips, E06 Blender/Cascadeur, F06 reference video. "R6", "T2", "§2" are rule, test, section numbers inside them. f = frames at 60 per second (6 f = 0.1 s).
Words: **recipe** = JSON file of key poses. **Ease** = how fast the body arrives at a key. **Contact** = the frame the hit lands. **Blend** = smooth change between clip pieces. **SR** = Star Rail.
Tested column: **headless** = run in Godot without a picture; **data** = computed from repo files outside Godot; **no** = untried. Nothing was watched in the running game.

## Top 10

1. A script that reads a recipe back as words and compares it with the intended card caught 46 of 61 planted mistakes, all 38 that moved a hand 30 cm or more. The linter FAILed only 3 (E01 X1).
2. `polish_recipe.py` offsets body parts and adds settle keys. On a slash the hand's frame-to-frame step ratio fell 7.4 to 1.8; hips/chest speed at contact 1.00 to 0.55/0.34 of top (SR 0.60/0.65) (E02).
3. Haiku must not invent joint angles. Order: ready clip or template, hand targets in body words, words turned into numbers from the posing table (within 6 deg), raw angles last (E01).
4. Same-clip pieces joined with the default 0.15 s blend freeze for 9 f. Use `"blend": 0` (E05 T2).
5. `hold` is a dead freeze. A piece at speed 0.3 to 0.4 stays alive (E05 T7).
6. Retime attacks only 0.85 to 1.3. At 1.5, 4 of 10 strikes drop under 3 f (E05 T1).
7. A paired check against the source clip caught 49/49 robotic, 47/48 mushy, 49/50 slowed versions (E04 R9).
8. The meter's 60 deg limit (at 30 fps) fails 21 of 28 real SR attacks and passes a planted 30 deg glitch. Use spike and snap tests (E04).
9. No single smoothness number grades a move (jerk scores reward mush). A video model found 1 of 6 faults (E04).
10. Reference video becomes a beat table by script: contact = first brightness rise over 4 of 255, else where motion stops; 6/6 within 0.5 f (F06).

## Rules for MOVES

| Do this | Numbers | Moves | Script check | Source | Tested |
|---|---|---|---|---|---|
| Write a pose card in words before numbers | per key | recipes | `pose_words --expect` | E01 | data |
| Arm numbers from `posing.md`; grips with `R_HandPos`/`R_Blade` | 6 deg | recipes | words (not HandPos) | E01 | data |
| Right = negative x; no mirrored arms in attacks | | attacks | words, lint | E01 | data |
| Chest turn word changes wind-up to strike | 15 deg edge | attacks | words | E01 | data |
| Each attack key moves hips, back, head | | attacks | new lint | E01 | no |
| One change per round, keep best, give exact FAIL lines | 3 rounds max | all | tool | E01 | no |
| Body leads arm: hips, chest, then head and free arm | Presets | one-hit attacks | polish script | E02 §2 | data |
| Arm, neck, head go past then settle; torso does not | peak +3 to 6 f, rest +13 to 22 f | attacks | polish script | E02 T4b | data |
| `over` ease on follow-through, not strike | 10% past | attacks | new lint | E02 | data |
| Never filter or spring an attack curve | a filter cut hand 26.5 to 19.7 m/s | attacks | ban | E02 T5,T8 | data |
| Retime range | attack 0.85 to 1.3; walk, idle 0.8 to 1.2 | imported | lint `.move.json` | E05 T1 | data |
| Change length on wind-up, wait, return; strike ±6 f stays 1.0 | | attacks | lint | E05 | data |
| Same-clip pieces: blend 0, next `from` = last `to` + speed/60 | | imported | frozen-frame count | E05 T2 | headless |
| Waits drift, never freeze | speed 0.3 to 0.4 | attacks | repeat check | E05 T7 | headless |
| Trim on a still frame | hand under 10% of top, gap under 0.2 m | imported | new tool | E05 | data |
| Join different clips by hand gap | under 0.2 m: 5 to 9 f; to 0.5: 9 to 15; over: bridge clip | imported | measure gap | E05 T4 | data |
| Exaggerate only back, chest, neck, head, shoulders, upper arms | x1.15 to 1.5 | imported | no tool | E05 T5 | data |
| Same body type shares clips (Welt, Mydei, Phainon, Archer, Gilgamesh, aml_minion02); Saber differs | 0.0000 m error | ports | guess limits: hands 3 cm, speed 15%, contact height 10% | E05 T6 | data |
| Redo the hit mark after retime, trim, polish | moved 24 f in one example | attacks | `detect_hits --write` | E05, E02 | no |
| Idle breathes and loops | 144 f, in-breath 60 f | idle | seam check | E02 T9 | data |
| No stagger on hit reactions (heavy: head 2 f after chest) | | hits | | E02 | no |

## Rules for ULTIMATE

| Do this | Numbers | Script check | Source | Tested |
|---|---|---|---|---|
| Prefer game data over video | | eyes | F06 | - |
| Check real frame rate | `ffprobe -count_frames`, `mpdecimate` | yes | F06 | no |
| Convert time | game f = (video f - start) x 60 / fps x playback speed | yes | F06 | no |
| Remove camera motion before measuring the body | error 0.2 px | `flow_split.py` | F06 | data (synthetic) |
| Contact frame | brightness +4 of 255 (6 missed a +5.2 hit), else motion stops | `beats.py` | F06 | no |
| Hit-stop (freeze on impact) = still run after contact; subtract earlier ones | light 6 f | `beats.py` | F06 | data |
| Still / fast, 4x slowed 720p | under 1.5 / 12+ px per video f (1x: 6 / 48, guess) | `beats.py` | F06 | no |
| Camera moving | over 1.5 px, 0.3% zoom or 0.2 deg (guess) | `flow_split.py` | F06 | no |
| Impact frame (flash picture, 1 to 4 f) | old picture returns within 4 f | `cut_finder.py` | F06 | no |
| Confirm cuts on a 5-frame strip | 2 to 4 false alarms | `strip.sh` | F06 | data (synthetic) |
| No body tracker or video model for strike frames | arm lost 6/6 | | F06 | data |
| Two passes: every 6th frame, then all; crop HUD | 90 px bottom, 60 top at 720p | yes | F06 | no |
| Checks must allow cinematic motion | 175 deg/f turns are real; glides can be meant | no turn limit | E04 | data |

## Rules for EFFECTS

| Do this | Numbers | Moves | Script check | Source | Tested |
|---|---|---|---|---|---|
| Stretch arm one frame before contact (punch, kick, thrust across screen; not with a trail) | x1.2 long, x0.91 thick | fast strikes | auto if upper arm >45 deg/f (guess) | E02, A04 | scratch project |
| Wobble head and chest on hit, at run time, frozen with hit-stop | head 10 deg light f5, 18 heavy f9; chest 4 / 8 | hit reactions | code | E02 T10 | no |
| Read flashes from brightness | >4 of 255 | reference | `beats.py` | F06 | no |

## Presets and formulas

- **Stagger** (g = arm's gap, wait to contact; counts are frames before contact). Wait keys: hips g+7; spine, chests g+3; neck g+2; head, free arm g+1. Contact keys: hips -2, spine/chest -1, head/free arm +1; torso ease `inout`. After contact: follow-through +3 to +6, hold end +2 to +6; going home torso/head 3 to 6 f early, arm 1 to 4 late.
- **Settle** (peak f / rest f, share): upper arm 4/19 .15; forearm 6/20 .15; head 4/17 .10; neck 5/15 .10; shoulder 5/13 .10; free arm 5/15 .10; wrist 3/14 0. `farthest = held + share*(held-before)`. If hand speed drops over 25%, halve torso lead (guess).
- **`over`** sizes: s=1.1653 is 5% past, 1.70158 (ours) 10%, 2.1643 15%, 2.5924 20%.
- **Breathing:** deg/delay f: spine x -.35/0, chest x -.45/3, upper chest x -.40/5, neck x +.35/7, head x +.30/10, shoulders z +.6/9, -.6/12, upper arms z +.8/15, -.8/19, forearms x -.6/18,22; hips sway 0.7 cm. Keys: `../results/E02-scripts/out/breath_layer_keys.json`.
- **Jitter cleaner (imports):** One Euro filter, min cutoff 1 Hz, beta 5 to 20, forward and backward averaged (80% jitter gone, speed kept).
- **Join without freeze** (158 f; hit mark 64 to 88):
```json
{"blend":0.0,"parts":[
 {"clip":"imported/Ani_Skill01","to":0.85,"speed":0.8},
 {"clip":"imported/Ani_Skill01","from":0.8558,"to":0.95,"speed":0.35},
 {"clip":"imported/Ani_Skill01","from":0.9667,"to":1.25},
 {"clip":"imported/Ani_Skill01","from":1.2717,"speed":1.3}]}
```
- **Slash card (f):** 0 stance, 23 wind-up, 33 hold, 37 contact, 44 follow-through, 69 hold, 102 home.
- **SR Mydei basic (f):** wind-up/dash 0-26, strike 27-38, contact 38.5, hit-stop 39-43, recoil -50, hold -70, return -111.

## Scripts worth adopting

Under `../results/`. None was run by this digest.

| Script | Does | Needs | As is? |
|---|---|---|---|
| `E01-scripts/tool/pose_words.py` | recipe to words; `--write-expect`/`--expect` | NumPy, parent's `posewords.py`, `recipe.py`, rig readers | usage given; upper body only |
| E01 `x1_*`, `x2_table` | mistake tests | NumPy, `GAMEBOY_REPO` | research |
| `E02-scripts/tool/polish_recipe.py in out` (`--driver`, `--no-stagger`, `--no-settle`) | stagger, settle | plain Python | yes on 4 templates; needs ease words |
| E02 `polish`, `measure`, `recipe`, `t1b`-`t5` | rebuild, ease/spring/filter tests | NumPy | research |
| E02 `t6_eases`, `t7_holds`, `t8_denoise` | eases, holds, cleaners | SciPy | port t8 |
| E02 `t9_breath`, `t10_hit_spring` | breathing keys, wobble maths | NumPy | numbers only |
| `E03-scripts/bonemaps/*.json` | Kimodo, 100STYLE bone maps | `import_clip.sh --fit-body --segments` | used in report |
| E03 `fix_bvh_hips_rest`, `auto_table_sim` | fix motion file; bone matching | plain Python | unknown |
| E03 `kimodo_sample_to_bvh`, `mlib_attack` | convert AI motion | Kimodo, PyTorch, SciPy, bvhio; ONNX model | only with those |
| `E04-scripts/quality_checks.py char clip moment` (`--fault=pop`) | checks on imported clips | NumPy, `GAMEBOY_REPO`, `E04_OUT`, `python3 -I` | reference; port to Godot |
| E04 `clipdata`, `metrics`, `experiments`, `summarize`, `sweep` | measure, tune limits | NumPy | research |
| `E05-scripts/t1`-`t7`, `common.py`, `dump_pose.gd` | retime, join, mirror, splice, exaggerate, compare | NumPy; Godot 4.8 | **no**: hardcoded `/home/user/e05` |
| `E06-scripts/arm_raise`, `t2_roundtrip`, `t2_check` | Blender tests | `tools/blender/run_blender.sh` | research |
| `F06-scripts/strip.sh`, `cut_finder`, `flow_split`, `beats` | strips, cuts, camera, beats | ffmpeg, OpenCV, NumPy | run on demo/synthetic video |
| F06 `pose_track/quality/windows/compare` | body tracking | mediapipe, libegl1 | skip |
| F06 `sd_test`, `pair_diff`, `motion_curve`, `make_*_test` | tests | scenedetect, OpenCV | skip |

Plug-in points (`tools/anim/`): `move.sh try` (lint, build, QA, pictures), `lint_recipe.py`, `move_clip.gd`, `qa_library.gd`, `compare_clips.gd`, `motion_meter.gd` with `content/clip_marks/motion_limits.tres`.

## Build list (ranked by quality per building hour; ranking is my judgement)

| # | Build | From | Plugs into | Size | Saves |
|---|---|---|---|---|---|
| 1 | Required pose card and words check | E01 `pose_words.py` | `move.sh try` | S | wrong-direction poses |
| 2 | Auto polish of attack recipes | E02 `polish_recipe.py` | before build | S | hand-tuning offsets |
| 3 | `.move.json` lint: speed, same-clip blend, `hold`, hit mark | E05 numbers | `move.py` | S | frozen, rushed moves |
| 4 | Auto blend 0 and `from` offset | E05 `t2_join` as spec | `move_clip.gd` | S | arithmetic Haiku gets wrong |
| 5 | Auto redo hit marks | `detect_hits.gd` | `move.sh keep` | S | damage on wrong frame |
| 6 | Paired timing check | E04 `quality_checks.py` | `compare_clips.gd` | S-M | robotic, mushy, slow results |
| 7 | Spike, snap, shake, repeat, glide, home, seam checks | same | `qa_library.gd`, `motion_meter.gd` | M | missed glitches, false alarms |
| 8 | Idle breathing layer | E02 `t9` keys | recipe or `move.py` | S-M | dead idles |
| 9 | Reference video to beat sheet | F06 four scripts | new `tools/anim/ref/` | S | frame counting for ultimates |
| 10 | Run-time hit wobble | E02 `t10` | reserved squash slot, `combatant_view.gd` | M | weight on every hit, all characters |
| 11 | One-frame arm stretch | A04 numbers | clip bake | M | punchier strikes |
| 12 | Jitter cleaner; mirror/exaggerate imports | E02 `t8`, E05 `t3`,`t5` | `import_clip.gd`, `move_clip.gd` | M | reuse across characters |
| 13 | AI motion (Kimodo) | E03 | import | L | little: attacks untested; mocap 10-15 m/s vs SR 32-63 |

Skip: agent keying in Blender or Cascadeur. The same arm raise needs different numbers per rig, and Cascadeur cannot run without its window (E06).

## Thresholds

"SR" = calibrated on 104 real SR clips, 9 characters; limits tuned on those same clips, so expect more false alarms. Clean clips: 0 FAIL on 80 moves (21 warnings), 24 quiet clips (5 warnings) (E04 X2). Turns are degrees per 60 fps frame; "quiet" = idle-type clips.

| Check | Limit | Source | Calibrated | False alarms / catches |
|---|---|---|---|---|
| Spike | (turn in+out)/turn across >8 and sum >16; FAIL only if other main bones <12 within 6 f (quiet: always) | E04 R1 | SR | calmest real snap 15.9, spikes from 18 |
| Snap | one step >8 and >10x both neighbours, same calm test | R2 | SR | spike+snap FAIL 66 and 58 of 80 |
| Attack turn speed | no limit | R3 | SR | real up to 175 |
| Quiet turn speed | warn 1.5, fail 4 | R14 | SR (max .72) | |
| Shaking (share of reversing turns) | >.12 moving, >.02 quiet | R4 | SR (.067/.002) | jitter 80/80 |
| Repeated frames (<0.02 deg change) | >5% of moving | R5 | SR (2.2%) | stepped 80/80 |
| Glide (planted toes) | >0.2 m/s and >.05 m; fail quiet, warn moves | R6 | SR | one real glide .30 m |
| Quiet foot slide | >.02 m | R7 | SR (0) | |
| Attack foot drag | never fail (2.0 m/s warning stays) | R8 | SR | 21/24 real strikes drag |
| Paired timing | burst (hand over 1/4 top speed) 3+ f longer, or top speed -20% | R9 | SR, planted faults | 0-5 of 50 other faults |
| Burst alone | warn >10 f or peak ratio <8 | R10 | SR | flags 33% of good strikes |
| Ends at home | hips within 0.1 m | R13 | SR, in meter | 24/24 glides |
| Loop seam | 1 deg; speed corner warn .15, fail .30 | R15 | SR (to .23) | 5/24 real loops over .15 |
| Dead bone in attack | <0.5 deg | R24 | SR | trips 1/28 |
| Pose words | 7.5 cm, elbow 15, chest 7.5, lean 4.5 deg | E01 X1 | Saber only | 3/160 at ±5 deg noise, 94/160 at ±10 |
| Retime speed | .85 to 1.3 | E05 T1 | our clips | unknown |
| Flash/contact | brightness +4/255 | F06 | demo video, not real SR | 6/6 found |
| Lint: pop, strike, hold | forearm 108; upper arm min 10; hold 2 f | `lint_recipe.py` | SR (185 clips) | unknown |

## What to change or delete in today's `animate-moves`

- "raise speed (up to 1.6)": 0.85 to 1.3, wind-up and return only. Recheck `real-clips.md` picks at 1.6.
- Default `blend` 0.15 and "snap: blend 0.05": same-clip pieces need blend 0 plus offset. Keep 0.08 to 0.25 only between different moving clips.
- "Freeze a pose" (`hold 0.7`), "FROZEN 0.5 to 0.8 s", and `timing.md` "same numbers in two keys": use slow drift.
- Recipe step: card, `pose_words --expect`, `polish_recipe.py`, lint.
- `rules.md` "offset only if it looks like a doll" and `symptoms.md` "Hips 0.03 s earlier, Hand later": replace with the polish script.
- `rules.md` "follow-through 5 to 15 deg": use settle shares, none on torso.
- After retime or polish run `detect_hits --write`, not only report times.

## Conflicts and doubts

- **Biggest: polish against the paired check.** Polish slows the hand 32% on the chop, 42% on the punch (E02); E04 R9 fails a 20% drop. Exempt polished clips or cap the drop (E02's 25% rule). The polished punch (13.6 m/s) is also far under SR (about 27). Watch it in game before making it automatic.
- Retime: older +48%/-36% limits (E04) against 0.85 to 1.3 (E05). E05 is better: our clips.
- `over` on strike key (`authoring-animations.md`) against follow-through (E02). E02 measured it.
- "Recipes cannot ease per key" is out of date: seven eases verified (E02, E06).
- Loop seam warn .15 (older) against real loops to .23 (E04).
- "Foot slide matters more than dropped frames" (older) is not shown by its paper (E04).
- E01 wants strike keys 5+ f apart; SR strikes last 3 to 4 f. Treat E01's as a hand-writing rule, and doubt it.
- Guess only: 25% halving, settle share for arms, stretch auto-trigger, port limits, that polished looks better. No small model (Haiku) was run on any of this.

## Not used

- Outside model studies (E01), Godot curve types (E02), licences and hardware (E03), perception studies (E04): they only back rules above or concern dropped routes.
- Mirroring maths (E05), Blender API notes (E06; only: set 60 fps, not 24), losing detectors (F06).
- Not read: ends of the source lists in E02 to E04; script code line by line.
