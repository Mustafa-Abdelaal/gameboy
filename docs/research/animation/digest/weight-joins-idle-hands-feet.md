# Digest: frame rate, weight, joins, idle, hands, feet (A07-A10, D03, D04)

f = frames at 60 a second. Clip = one saved movement. Recipe = our JSON file of key poses. Join or blend = the short change from one clip into the next. Freeze (hit-stop) = both fighters stop on the hit. Curl = finger bend, 0 flat, 1 fist. Reach = how far a leg can stretch. "R" = recipe metres (scaled to each body).

## Top 10

1. **A weapon hand is not a fist.** Use curl 0.7-0.75 (0.6-0.75 range), not 1.0. 1.0 sinks the fingers 2-9 mm into Saber's hilt. Saber's blade should also leave the fist at 60-70 deg (a `weapons.json` file); without it the wrist bends about 20 deg extra (D03).
2. **Lift every foot that moves.** 51 of 62 recipes slide a planted foot. The slash template drags 67 cm; fixed it drags 1 cm. A script (`leg_check.py`) finds it (D04).
3. **Keep the hips low enough for the feet:** `Hips_pos y <= -(0.02 + 0.8 d² + 0.5 x²)` (d = front/back foot distance, x = sideways). Above it, feet float and knees snap (D04).
4. **Skating dash and gliding way home are battle code**, not clips. Move the body only while airborne or hidden (C04, D04; see "Skating and gliding").
5. **The hit enemy does not flinch during the freeze.** First hurt pose shows at about f16 on a heavy hit, not f4. On a frozen hit, advance the hit clip 4 f once (A08; code reading, not watched).
6. **Total push is doubled** (clip 0.23-0.58 m plus game 0.5-1.2 m). Set totals: light 0.15-0.25, heavy 0.5-0.8, crit 0.8-1.0, kill 1.2-1.5 m (A08).
7. **Keep the clip-switch fade; fix pose gaps.** Under 0.2 m is good, over 0.5 m reads badly. Phainon's basic goes 0.909 to 0.005 m from its ready loop (the waiting pose before attacking) by giving him that loop (A09).
8. **Idles: small, hips still, parts out of step.** Chest 0.7-3 deg, hips under 1 cm, at most 30% of parts peaking within 3 f. Our Idle recipe swings 5 deg. All idles start at time 0 and breathe in step (A10).
9. **Use ease words in every recipe.** Without them the feet wander up to 4.6 cm between keys; none of the 20 game recipes has them (D04).
10. **Keep 60 new poses a second.** Do not step (hold frames) the whole game. Star Rail holds none in 10,055 moving frames (A07).

**Proof character warning (Alice):** no toe bone and heels, so the foot-roll numbers below float her feet 0.4-4.2 cm; her finger bones were not checked; `AliceCastSigil` asks legs for 108% of length (D03, D04).

## Joining pieces

"Gap" = distance in metres between the farthest-apart of 7 body points in the two poses. "Fade" = the game's clip switch (`PoseInertializer`): new clip starts at once, old difference dies out. "Join blend" = the `blend` value inside a `.move.json` file.

| Join | Blend (s / f) | Pose limit | Past the limit |
|---|---|---|---|
| Idle to attack, game fade | 0.1 + 0.35 x gap, clamp 0.1-0.5 s (6-30 f) | gap <0.2 m good; >0.5 m fix (guess) | start from the hero's own ready loop; use Star Rail's in-between clip; hold first key pose until after the fade |
| Idle to attack, join blend | 0.15-0.25 / 9-15 | no number; 0.08 s leaves up to 0.37 m pop | longer blend, or closer first pose |
| Attack to attack | 0.08-0.15 / 5-9 | speed in join >=0.9 of the slower side; extra pop <0.05 m | 0.25 s halves the speed: put the jump inside a clip, or use the in-between clip (`Skill01toSkill02`) |
| Attack to idle | 0.25-0.45 / 15-27; game fade >=0.4 / 24 | last pose within 0.05 m of idle | add a recover clip (`Ani_Skill02toStandby`, `recover_clips`) |
| Deliberate snap (cut) | 0.05 / 3 | none given | only as a choice |
| Into a freeze (game hit-stop) | 0; game stops on the contact frame. Never build it into the clip | none | none |
| Out of a freeze (game) | 0; resumes. Target shows hurt pose by advancing 4 f while frozen | none | none |
| Out of a held pose in a move file | snap 0.05 / 3 into a strike, else as attack to attack (my mapping) | no report gives one | |
| Same hit again | 0.43 m typical, about 0.25 / 15 | restart with `play()`+`seek(0)`, never `stop()` | |
| Into defeat | about 16 f (0.48 m typical) | none | |
| Vanish | hidden 3-6 f, 3 afterimages 2-3 f apart, gone in 12 f (C04) | any gap, it is hidden | use when dash >4.8 m or home >6.6 m. No report says if the fade must be skipped on reappearing: check |

Game fade by gap: 0.1 m 8 f, 0.3 m 12, 0.65 m 20, over 1.14 m 30.

## Rules for MOVES

Code = report and section. "Tested": yes = built in our game or Godot; script = Python copy of our code or clip reading; no.

| Rule | Numbers | Moves | Script check | Source | Tested |
|---|---|---|---|---|---|
| Curl by job | open 0, relaxed 0.15, rest 0.25, loose 0.35, grip 0.6-0.75, fist 0.9 | all | read keys | D03 H2 | script |
| One curl value in an idle | 0.25 | idle | read keys | D03 H1 | script |
| Weapon grip stays; tiny squeeze on the hit | +0.05 to +0.1 | weapon hits | keys near hit | D03 H3 | script |
| Punch closes into the hit | 0.3 at -12 f, 0.65-0.95 at -6, 1.0 on hit | punches | keys | D03 H4 | script |
| Cast opens on release | 0.6 at -6 f, 0.4 at 0, <=0.1 at +6 | casts | keys | D03 H5 | script |
| Curl change takes time | 0.2-0.4: 9 f; over 0.4: 15 f | all | key spacing | D03 H6 | script |
| Re-grip in the wait | loosen 0.05-0.1 over 3 f, back over 3 | weapon hits | keys | D03 H7 | yes, not watched |
| Wrist bend limits (deg) | thumb side 20, little side 30 (50 in sword cut), flex 50, extend 60 | all | `t8_example.py` on built clip | D03 H11 | yes |
| Turn hands with `Blade`, not `Hand` roll | `Hand` y <=45; forearm roll <=90 | all | lint (allows 60 today) | D03 H12, H13 | script |
| Two hands on a handle | 0 "out of reach" warnings; `L_Blade` = `R_Blade` | two-handed | build log | D03 H15, H16 | yes, not watched |
| Planted foot keeps the same numbers | slide <0.2 m/s, <2 cm per plant; back toe may drag in the strike | all | `leg_check.py` SLIDE | D04 r1 | script |
| Lift, don't drag; rise first | mid-step 0.03-0.05 R; first 3 f about 1.2 cm up, ease `inout`; land `in` | steps | SLIDE | D04 r2, r3 | script |
| Don't turn a flat foot | under 10 deg | all | SLIDE | D04 r4 | script |
| Hips under the formula; never over reach | Top 3; legs <=98% when hips move | all | REACH (fail), stretch | D04 r9, r10, r14 | script |
| No `over`/`snap` on hips near straight legs | legs >=97% | settles | read keys | D04 r12 | script |
| Roll a foot with the ankle | see Presets; halfway key over 20 deg | lunges, jumps | SINK, FLOAT | D04 r5, r6 | script |
| Take-off on balls, tuck in air | heels 20-30 deg over last 2-3 f; feet y >= hips rise + 0.02 | jumps, hops | REACH | D04 r17, r18 | script |
| Land bent, then sink | knees 20-28 deg at touch; hips drop 5-15 cm over 3-6 f (reported) | landings | REACH; eyes | D04 r16 | no |
| Attack ends at home | hips travel 0 | all | lint "do not return" | D04 r20 | script |
| Fast hand, then slowing body | hand top speed 3 f before hit (0-6); chest turn 10 f after is 35% (14-75%) of before; hand nearly still by 9 f | strikes | speed per frame | A08 §2.7 | script |
| Follow-through arm | 50-70% of strike angle over 7-12 f, ease `out`; hold light 14-20, heavy 24-36 f | hits | key read | A08 §2.7 | script |
| Weight to front foot | 50-60% (85% lunge) | hits | eyes | A08 | no |
| Recoil only against an unmovable target | weapon arm back 15-25 deg in 3-5 f, hips 0.02-0.05 m | hits | eyes | A08 §2.8 | no |
| Hit clip: jolt early | jolt key 0.067-0.083 s `snap` (lint fails after f10, warns after f4) | hit reactions | lint | A08 §3b | script |
| Hit clip direction | head blow: neck +10-16, head +6-10 deg, knees give 0.05-0.12 m; body: back +6-11 deg | hit reactions | key read | A08 §2.6 | no |
| Hit clip hips travel small | <=0.10 m (guess); light 94 f, heavy 130 f | hit reactions | hips range | A08 §2.4-2.5 | script |
| Idle size | chest 0.7-3, head 0.5-3, arms 0.5-3 deg, hips <1 cm (relaxed: chest <=3, arms <=8) | idle | range per bone | A10 §3 | script |
| Idle rhythm | breath 100-144 f (calm 216-270), in = 40-45%; loop 100-288 f | idle | length, keys | A10 §2.4, §2.7 | script |
| Idle offsets | chest 0-3 f after spine, shoulders 9, upper arms 15, forearms 18; over 10 key times | idle | peak times | A10 §2.6 | script |
| Idle seam | 1 deg, 0.01 m, 0.15 deg/f; last step <=2x usual | idle | lint seam | A10 §2.7 | script |
| Idle breaks | none in the base loop; 3+ break clips every 10-25 s | idle | move file | A10 §2.4 | no |
| Stun is big | chest 4.7-6.8 deg, 150 f | stagger | range | A10 §2.4 | script |

## Rules for ULTIMATE

These reports say little about cutscenes.

| Rule | Numbers | Moves | Script check | Source | Tested |
|---|---|---|---|---|---|
| Stepping, if wanted, is per move, listed in content | hold by time 1/30 or 1/20 s; new pose on first and every hit frame; ones in strike, twos slow, threes long holds | ultimate | list check | A07 §3, §5 | no |
| Never hold the hips' travel or the camera | smooth always | all | code read | A07 F6, F7 | no |
| Cut-scene ArcSys uses 15 poses a second | reference only | ultimate | | A07 F1 | no |
| Keep fists out of close-ups | thumb misses by 4.6-7.6 cm | close shots | eyes | D03 H19 | script |
| Close shots show feet and grips | run all foot and grip checks | ultimate | `leg_check.py`, `t2_grip.py` | D04, D03 | script |

## Rules for EFFECTS

| Rule | Numbers | Moves | Script check | Source | Tested |
|---|---|---|---|---|---|
| Stepped particles only on purpose | `fixed_fps` 30 or 20, `interpolate` off (default 30) | stepped effects | scene read | A07 F7 | no |
| Trail attached to a held pose leaves a gap | 1 m blade: 3.6 / 7.9 / 14.3 cm | stepped moves | eyes | A07 F7 | script |
| Shake starts full size, flips side every 1/30 s | today reads as a lean on 30 fps | hit freeze | code read | A08 §2.9 | script |
| Attacker shake | none, or <=1/5 of target's | hits | content read | A08 §3a | no |
| Don't freeze the attacker on a projectile | | ranged | code read | A08 §2.11 | no |
| Squash upper body, keep small (game squashes 8-22%) | 5/8/10/10% (light/heavy/crit/kill), stretch 3-5% for 4 f, settle by f8 | hits | content read | A08 §2.10 | no |
| Bosses move less | push 1/3 to 1/2 | hits | content read | A08 §3b | no |

## Presets and formulas

**Already built, don't rebuild** (A08 §2.2), light/heavy/crit/kill/ult: freeze 6/12/16/20/16 f; shake 0.02/0.05/0.07/0.08/0.06 m at 25/s; push 0.15/0.5/0.8/1.2/0.3 m over 10/16/16/20/16 f, home over 20 f.

**Game fade:** `T = clamp(0.1 + 0.35*gap, 0.1, 0.5)` seconds (A09 §F6/F8).

**Foot roll** (add to the flat foot's `FootPos`; `Toes x` = minus the heel lift). Not for Alice, La Signora, Raiden Shogun, Sonic: run `roll.py`.

| Roll | Keys | FootPos y, z |
|---|---|---|
| heel up 10 / 20 / 30 deg | `Foot x` +10/20/30 | +0.02,+0.02 / +0.04,+0.05 / +0.05,+0.08 |
| toe up 10 / 20 deg | `Foot x` -10/-20 | +0.01,-0.02 / +0.015,-0.04 |

**Back foot in strikes:** heel 15-35 deg (measured median 21). **Front foot:** heel first (`Foot x -10`), flat 4 f later.

**Stretch table** (standard Star Rail body, feet under): hips y -0.012 = 98.7%, -0.02 = 98%, -0.05 = 95%, -0.10 = 90%.

**Two-handed cut frames** (D03 §5, Saber, built, not watched): 0 stand curl 0.25; 9 guard R 0.75 / L 0.80; 24 loosen 0.68/0.72; 26 squeeze 0.81/0.86; 27-30 cut, hit f30 at 0.85/0.90; 34-51 hold; 52-72 home to 0.25.

**Examples to copy** (paths under `docs/research/animation/results/`):
- `D04-example/D04_SlashFeet.json`: clean feet on 7 bodies.
- `D04-example/D04_VictoryFixed.json`: hips -0.035, ease `out` not `over`.
- `D04-example/D04_HopBackRolled.json`: way-home hop, rolled take-off.
- `D03-scripts/D03_TwoHandCutHands.json` with `D03-scripts/saber_weapons_test.json`.
- A08 §5.3: heavy overhead hit reaction, 2.2 s, lint pass, not built.
- A09 §5 example B: join file for a slash (idle blend 0.2, slash blend 0.45, idle; 111 f).
- A10 §5.1: calm idle, 4.8 s, chest 2 deg, lint pass, not built. §5.2: Gintoki lazy idle join file.

**Idle start offset** (A10 §5.3): `seek(fposmod(hash(key)*0.618034, 1.0)*length)` when no paired clip.

## Skating and gliding

- **Feet skating inside recipes:** dragged steps (lift them), a foot turned while flat, `out` ease on lift-off, no ease words. All four are checkable.
- **Dash skate:** the game moves the body while feet are planted. No clip fixes it. Code: travel only while airborne or hidden, at even speed.
- **Gliding home in the idle pose:** code must play a hop (`D04_HopBackRolled.json`; travel linear 0.15-0.50 s), or vanish, or cut. The script passes it with 5.7 m travel (0 sliding frames). Not watched. The clip still asks too much reach for 6 f just before landing.
- C04's LeapIn also over-reaches at take-off: give it the same heel roll.

## Scripts worth adopting

| Path (under `results/`) | Does | Runs as is? | Plugs into |
|---|---|---|---|
| `D04-scripts/leg_check.py <recipe>` | SLIDE, REACH, SINK, FLOAT, SNAP | yes, `python3 -I`, report says | `move.sh try`; lint: REACH and SINK fail, rest warn |
| `D04-scripts/roll.py` | foot-roll numbers for odd bodies | per report | recipe writing for Alice |
| `D04-scripts/make_example.py` | exact roll positions | per report | a future `L_Roll` one-number channel |
| `D03-scripts/t2_grip.py` | do fingers wrap the handle (aim ±5 mm) | built for Saber, Phainon, Welt | new-weapon check |
| `D03-scripts/t6_handle_angle.py` | blade angle in fist | per report | skin check |
| `D03-scripts/t8_example.py` | built wrist, curl, hand gap | needs built clip | clip check |
| `tests/unit/animation/test_clip_switch_fade.gd` | one-frame jump limit 0.150 m | in repo | keep |

Code changes named (none done): build all leg recipes at 60 f (one line in `pose_lib.gd`); per-finger curl plus wrapping thumb (error 14% to 7% of hand); knee aim uses foot direction; give Phainon `ready_loop` = `imported/Ani_Skill01_Ready_Loop`; idle start offset; fix `--loop` closing jump (Mix_Idle arm 2.2 deg).

## What to change or delete in today's skill

- `references/hands-and-weapons.md`: delete "Curl any hand that holds a sword to 1.0"; use 0.7. `posing.md` curl line: "weapon grip 0.9-1.0" becomes 0.6-0.75.
- `posing.md` limits: wrist "60 each way" becomes the four numbers above.
- `posing.md`/`symptoms.md` feet: "lift y 0.05" becomes the step recipe (0.03-0.05, rise first). Add hips formula and roll table. "Soft joints, never straight knees" (`rules.md`): straight standing legs are fine while hips stay still.
- `symptoms.md` "Idle looks dead/busy": use idle size numbers; fix "`Hips_pos y` 0.008" so the top stays <= -0.02.
- `templates/`: idle too big and in lockstep; slash drags feet; victory and overhead_chop over-reach; `hit_heavy.json` moves hips 0.34 m.
- `SKILL.md`: "Between two attacks 0.15 to 0.25" becomes 0.08-0.15. "Up to 0.6" longer blend: not between two moving parts.
- `timing.md`: a heavy jolt at 0.09 s is not seen until the freeze ends.

## Conflicts and doubts

- **Grip:** skill and A01-A06 say 1.0 on contact; D03 measured 0.6-0.9 and little change at the hit. Trust D03 (finger thickness a guess; ±0.1).
- **Fade into hits:** A08 wants it shorter (2-4 f); A09 says keep the fade. Try the flinch fix first.
- **Straight legs:** A01 <=98% when standing; D04: Star Rail stands 99.3-100% with still hips. Trust D04; no viewer test.
- **Freeze 16-20 f** vs "no whole-body freeze over 12 f" (A01-A06). The game freeze shakes, so both can stand.
- **Holds:** A08 14-20 / 24-36 f; earlier 15 / 28 / 40. Close; use A08's ranges.
- **Foot slide:** 0.2 m/s (D04, C04) vs import fault 2.0 m/s vs 4 cm (A01). Deliberate slides exist (B02, B04). At battle distance 2 cm is 2-3 px.
- **Opinion or guess only:** pose-gap thresholds, hit hips <=0.10 m, squash sizes, "H18 don't mirror hands", landing frames, idle chest upper limit 3 deg (A02 says about 1).
- Nothing in A07, A09 examples, or D04 was watched in Godot.

## Not used

- A07 survey of other studios, and the stepped hold helper code (A07 §5): only if stepping is chosen.
- A08 other games' freeze lengths: ours are built.
- A09 Godot blend-node options: fade already better.
- A10 human blink and sway research: beyond blink 11-19/min (100-400 ms), head 1-3 deg.
- D03 twist-bone and skinning study: builder already handles it.
- D04 engine foot-IK survey (Unreal, Unity, Valve): we have no run-time foot IK.
- D04 root motion: every clip is in place; leave `root_motion_track` empty.
