# Digest: kinds of moves (C01-C04, C06-C08)

f = frame, 60 a second. HSR = Honkai: Star Rail. Wait = the still pose at the end of the wind-up (the pull back). Contact = the hit frame. Hold = staying almost still. Clip = one saved animation. Recipe = our JSON file of key poses. Lint = `tools/anim/lint_recipe.py`, the recipe checker. Travel = the game moving the whole fighter. "C01 R5" = report C01, rule 5. None of the new recipes has been watched in Godot.

## Top 10

1. **One rhythm for every attack:** idle, wind-up, wait 4-15 f, strike 3-5 f, dead stop, hold 14-46 f drifting 3-4%, return, idle (C01).
2. **Never slow the strike to show weight or power.** Every weapon strikes in 3-8 f. Add wait, hold (+12 f), stance width and arc instead (C06 W4, W10; C02).
3. **The way home is broken:** the hero glides backwards in the idle pose for 42 f at up to 26 m/s. Use a hop, vanish or camera cut (C04 F1). Needs a code change.
4. **The dash is broken too:** 12% pull-back, 35% of the distance in frame 1, 0.6-1.1 m overshoot, so planted feet skate (C04 F1). Move only while airborne or hidden, at even speed.
5. **Basics need hold time:** HSR first damage is at a median 23% of the clip (about f33), then 14-46 f nearly still (C01).
6. **A shot or spell** aims, goes still (hand moves under 1 cm), releases in 3-9 f, stops or kicks back, holds 28-44 f; the hand opens (C07 R5-R14).
7. **Bigger moves differ on one clear axis:** travel 30-77 cm, drop 20-67 cm, 1.5x turn, hands 20 cm above head, 1.5x speed, or stillness. They are not busier (C02).
8. **Weapon presets** (stance, hip drop, blade arc) are measured; Haiku can pick one by weapon name (C06 T1).
9. **A staggered enemy stands up to flinch:** it plays the standing hit, 67-121 degrees from the slumped pose. A `stagger_hit` moment fixes it, about 1 hour (C03).
10. **A character sheet with four number dials** turns personality words into timing without inventing poses (C08).

## Rules for MOVES

| Do this | Exact numbers | Moves | Script check | Source | Tried in our game? |
|---|---|---|---|---|---|
| Start and end on own idle | under 1 degree | all but defeat, stagger | first vs last frame (`C01-scripts/bones.py`) | C01, C08 R12 | yes (skill rule) |
| Basic length | 96-120 f (budget 72-120) | basic | lint | C01 | no |
| Skill length | 110-145 f; 160-180 max with hit freeze | light, heavy | lint | C02 R1 | no |
| First hit | frame 24-40 (20-35% of length) | basic | hit mark | C01 | no |
| Short strike, dead stop | rise (speeding up) 3-5 f, fall 0-3 f; heavy 5, small hits 3-4 | attacks | `C01-scripts/phases2.py` | C01, C02 | no |
| Body leads the arm | hips 2 f before arm, chest 1 before, head 1 after | attacks, casts | key times | C01, C07 R15 | no |
| Hold after hit | 14-46 f, drift under 1 degree a frame | attacks | lint "no held pose" | C01, C02 | partly |
| Stronger move | longer wait, more hits, longer hold and return; 1.3-1.7x length | light, heavy | lengths | C02, C08 R11 | no |
| Finishing pose far from idle | return 40 f or more | heavy | key times | C02 | no |
| Coil (twist back before the hit) | hips 34-45 degrees; back 35 max | heavy | lint | C02 | lint only |
| Hit mark | contact ±1 f; shot = launch + flight | all attacks | compare mark to key | C01, C07 R19 | no |
| Several hits (only if asked) | gaps 12-24 f, never under 8, last gap 1.5-2x, last hit biggest | light | marks | C02 | no |
| Weapon stance and arc | see Presets | melee | `C06-scripts/measure.py` | C06 W7-W9 | no |
| Two-handed grip | left fist 0.10 m behind right along blade; key every 45 degrees of turn or less | two-handed | `C06-scripts/check_twohand.py` | C06 W1-W2 | no |
| Fingers | close on contact (curl 1.0), open casting hand at release (curl 0.15); gun hand stays shut | all | read recipe | C06 W6, C07 R14 | no |
| Aim | arm 93-100% straight, within 5 degrees of target; side-on 60-72 degrees (bow, staff, spell), under 20 (gun, command) | ranged | `C07-scripts/c07_lib.py` | C07 R1-R3 | no |
| Other arm calm | 1-3.5 cm movement | one-arm casts | `C07-scripts/zoom.py` | C07 R25 | no |
| No skating | no planted foot moving over 0.2 m/s; at most 0.30 m travel a frame uncovered | travel | `C04-scripts/travel_check.py` | C04 R1, R4 | script only |
| Front foot lands first | 1-2 f before back foot and before contact | melee dash | eyes only | C04 R9 | no |
| Reactions snap at once | biggest move in frame 1; same lengths across cast | hits, stagger | lint | C03, C08 R3 | partly |
| Three attacks differ | 2 of 5 tags: swing direction, leading limb, footwork, hit count, height | basic, light, heavy | `C08-scripts/moveset_check.py` | C08 R10 | sheet test only |
| Shy character | keep feet 0.35 m+ apart; pull in elbows and head, never shrink whole body | all | `C08-scripts/paper_check.py` | C08 R9 | no |
| Vary repeats by sound only | 3 voice lines, hit sound pitch ±0.05; never random timing | basic | `game/audio/audio_hub.gd` | C01 | partly |

## Rules for ULTIMATE

Little applies.

| Do this | Numbers | Moves | Check | Source | Tried? |
|---|---|---|---|---|---|
| Long travel may leave the frame instead of being shown | Mydei: rise 8 f, then 10 m away in 3 f | ultimate | eyes only | C04 F4 | no |
| Charge in layers | layers start over 0-1.0 s; hit layers within 0.05 s | charges | read particle delays | C07 R22 | no |
| HSR ultimates are long holds | 8.0 s, strike starts 4.8 s, hold 57 f | ultimate | lengths | skill `timing.md` | no |

## Rules for EFFECTS

| Do this | Numbers | Moves | Check | Source | Tried? |
|---|---|---|---|---|---|
| Fix the charge glow to the hand or weapon tip | schedule `attach = BONE` or `WEAPON`, gather to release | spells, shots | eyes only | C07 R17 | code supports it |
| Launch from the same point | last fast frame ±1 | shots | frame compare | C07 R18 | Archer matches |
| Bolt flight | 9-12 f; beam 0 f, hit 0-2 f after release | ranged | schedule vs mark | C07 R19-R20 | Welt: 12 f |
| Instant spell: body's stop lands with the hit, not the launch | ±1 f | crush, explosion | frame compare | C07 R21 | no |
| Hit effect peaks at once | brightest in first quarter of its life | all | scene file | C07 R22 (second-hand) | no |
| Freeze only the target on shots | attacker 0 f | ranged | code: `battle.gd` `_hit_stop` | C07 R23 | no; today both freeze |
| Cover long fast travel | afterimages x3, 2-3 f apart, gone in 12; or vanish 3-6 f | dash over 4.8 m, home over 6.6 m | `travel_check.py` JUMP lines | C04 R5 | no |
| Roll the blade flat toward the camera | no number | cuts | eyes only | C06 W12 | no |

Hand effects need an effect schedule (`content/presentation/fx_schedules/`), not a `vfx` cue (C07 2.5).

## Presets and formulas

**Ready recipes** (under `docs/research/animation/results/`; "lint ok" only):

| File | What | Hit frame / length |
|---|---|---|
| `C01-scripts/recipes/C01BasicSword.json` | sword | 37 / 120 |
| `.../C01BasicFist.json` | fist | 26 / 96 |
| `.../C01BasicGun.json` | pistol, left hand (`"mirror": true` for right) | 30, 46 / 120 |
| `.../C01BasicMagic.json` | one-hand spell | release 39-40 / 120; hit = release + flight |
| `C02-scripts/C02SkillLunge.json` | heavy lunge: coil hips 34 degrees, lunge 30 cm, drop 22 cm | 43 / 127 |
| `C02-scripts/C02LightFlurry.json` | 4 hits | 26, 40, 54, 77 / 140 |
| `C06-scripts/C06_TwoHandCut.json` | two-handed downward cut | 30 / 72 |
| `C07-scripts/C07_PalmBolt.json` | palm bolt, effect table in C07 section 5 | release 38, hit 48 / 100 |
| `C03-scripts/recipes/C03_{StaggerStart,StaggerLoop,StaggerRecover,Defeat}.json` | reactions | 108 / 150 / 100 / 120 |
| `C04-example/C04_LeapIn.json` | leap in; travel linear 0.217-0.483 s | 36 |
| `C04-example/C04_HopBack.json` | hop home; travel linear 0.15-0.50 s | 54 |
| `C08-scripts/C08*.json` | personality variants of one slash | 19-33 |

Never copy `C02SpinSweep.json`.

**Ease words** (how a key is arrived at): wind-up `out`, strike `in` or `snap`, follow-through `out`, home `inout`.

**Weapon presets** (stance = feet gap ÷ height; drop = hips lowering ÷ height; arc = blade turn in strike). C06, measured on HSR:

| Weapon | Stance | Drop | Arc | Note |
|---|---|---|---|---|
| Sword, two hands | 0.70-0.81 | 0.12-0.29 | 101-140 degrees | fists 7-14 cm apart |
| Greatsword | 0.82-0.88 | 0.14-0.17 | 129-165 | HSR swings it one-handed; idle point down |
| Fists | 0.64-0.94 | up to 0.39 | - | big hip and chest twist |
| Cane | 0.11-0.15 | 0 | 42-66 | upright, no lunge |
| Twin short swords | 0.43-0.72 | 0.01-0.18 | - | |
| Dagger (guess) | 0.4-0.6 | - | - | strike 3-4 f |
| Spear / staff | - | - | - | fists 0.6 m apart; thrust closes to 0.1 m; spear, body, feet (guess numbers) |

**Ranged presets** (C07): pistol kicks 0.06 hm (about metres) back in 2 f, tips up 16 degrees by f10, home by f28. Spell shot: back over 8 f, home f29. Bow: drawing hand flies back 0.20 m in 7 f. Command spell (effect appears elsewhere): open-hand sweep 0.45-0.6 m in 11-20 f, hold 37-44 f. Throw: wind-up 16 f, whip 9 f, body starts 6 f before the hand's peak.

**Leap height:** h = 9.8 x T² ÷ 8. Air time 16 f = 0.09 m, 22 = 0.16, 30 = 0.31, 38 = 0.50, 54 = 1.00 (C04 F7).

**Draw and sheathe:** switch the sword to the hand on the key where `R_Blade` equals the hip direction in `weapons.json`; slide up to 0.07 m. Re-sheathe about 45 f, last shut 15 f (C06 W20-W21).

**Personality dials** (C08; ratios for speed from developers, the rest guesses): speed fast/standard/heavy = wind-up x0.7/1.0/1.6. Recovery brisk/normal/lazy = x0.8/1.0/1.4. Confident = hold +6 f; nervous = -8 f. Bold = hips turn, tilt, sink, stance x1.2 (back twist stays under 35).

**Words to beats:** fill the C08 section 2.9 sheet, then per move write: who moves, which limb, direction, hits or misses, what the enemy does, end pose. "Run at them" = leap or vanish dash (distances are too long to run, C04). "Unsheath slightly" = `weapons` slide. "Next moment behind them" = vanish 3-6 f, move, show (C04 F9). "Open-hand swings" = curl 0.05, strikes 8-16 f apart. "Kick them up, punch them away" = see Two bodies.

## Frame tables per kind of move

Freeze = the game's hit pause (`content/presentation/feedback.tres`: light 3, heavy 6, crit 8, kill 10; these look like 30-a-second counts, so double them here). s = f ÷ 60.

| Move | Wind-up + wait | Strike | Freeze | Follow-through + hold | Recovery | Source |
|---|---|---|---|---|---|---|
| Basic | 24-34 f (0.4-0.57 s), wait 4-13 | 3-5 f (0.05-0.08 s) | 6 (0.1 s) | 14-46 f (0.23-0.77 s) | 24-32 f (0.4-0.53 s) | C01 |
| Heavy, one target | 26 (0.43 s) + wait 14 (0.23 s) | 5 (0.08 s), contact 45 | 12 (0.2 s) | 9 to f54 (0.15 s), hold 28 (0.47 s) | 39 to f121 (0.65 s), ends 127 | C02 |
| Light flurry | 16 + 6 | 3-4 (0.05-0.07 s) x4 | 6,6,6,12 | hold 31 to f108 (0.5 s) | to 134-140 | C02 |
| Blast or slam (guess) | 30 (0.5 s), wait to 44 | contact 50 | 12 | hold to 90 | to 135, ends 140 | C02 |
| Area sweep (guess) | 26, wait to 40 | contacts 45, 56 | 12 | hold to 86 | to 125, ends 132 | C02 |
| Buff / heal (guess) | 18-20, wait to 24-28 | release 28 / 38 | 0 | hold 75 / 90 | to 110 / 125 | C02 |
| Gun | raise to f26-29 | shot f30, kick 2 f | target only | to f86 | f107-120 | C01 |
| Spell bolt | gather 12-24 f, hold 10-15 (0.17-0.25 s) | 3-9 (0.05-0.15 s); flight 9-12 | target only | 25-44 f (0.42-0.73 s) | 30 f (0.5 s) | C07 |
| Big cast | hold 30-80 f (0.5-1.33 s) | 5-20 | target only | 32-44 | no number | C07 |
| Light hit | none | frame 1; peak f13 | - | hold 6 (0.1 s) | ends f94 (1.57 s) | C03 (A08) |
| Heavy hit | none | frame 1; peak f26 | - | hold 32 (0.53 s) | ends f130 (2.17 s) | C03 |
| Stagger start / loop / recover | none | hips dip 5 f | - | sag f35-60; loop 150 (2.5 s) | 100 (1.67 s) | C03 |
| Defeat | struck f0-9, hang f10-35 | knee down f45-63 | kill 20 (0.33 s) | still by f96 | ends 117-120 (1.95-2 s) | C03 |

## Moves with two bodies

| Beat | Enemy does | Timing against attacker | Known? |
|---|---|---|---|
| Evade | back-dash 0.6-1.2 m, airborne whole way, then a 10-15 f step back | 11-21 f, airborne from its frame 1. No source says when it starts before the strike | frames second-hand (C04 F8, F10); distance guess |
| Light hit | hips back 0.07 m | starts on contact frame; 94 f | measured |
| Heavy hit | hips back 0.27 m | starts on contact; 130 f | measured |
| Block (no clip exists) | chest back 4-8 degrees, arms 10-15, slide 0.1-0.2 m over 6-10 f | about 80% of hit length; attacker's arm bounces 15-25 degrees in 3-5 f | borrowed from Guilty Gear |
| Stagger | start clip, loop, then recover on its turn | starts on contact | measured |
| Hit while staggered | 80 f: snap, lean back 18-28 degrees, settled by f45-60 | frame 1 on contact | HSR; not wired in |
| Killing blow | pushed 1.2 m, freeze 20 f, shake 0.08 m; heroes never lie flat, minions fall past 90 degrees | on contact | C03 |
| Knockdown | slides 4.9 m in 87 f, half by f27 | on contact | one other game (PGR); no get-up exists |
| Launch upward | only a flying death clip (`Ani_Die_Fly`) | - | **no launch timing** |
| Hit in the air, then fly far | - | - | **no data at all** |

For the owner's "kick up, air punch, fly away": evade and ground hit are covered. Launch, air hit and fly-away need new work. A starting guess: enemy rises on the kick's contact frame with the leap formula (22-38 f), punch lands near the top, then flies at even speed. Untested.

## Scripts worth adopting

Python.

| Script | Does | Plug in |
|---|---|---|
| `C04-scripts/travel_check.py` | skating feet and big jumps, recipe plus travel | `move.sh try` |
| `C08-scripts/moveset_check.py` | checks the character sheet | before any clip |
| `C08-scripts/persona_dials.py` | applies the four dials | recipe step |
| `C08-scripts/paper_check.py` | chest swing, hip turn, feet apart, sink | linter |
| `C06-scripts/check_twohand.py` | hand speed, blade turn, fist gap (straight-line estimate) | linter; covers hand-placed arms it skips today |
| `C01-scripts/phases2.py`, `bones.py` | strike rise/fall; start/end match | new check |
| `C07-scripts/holds.py`, `zoom.py` | stillness; hand frame by frame | checks |
| `C03-scripts/measure.py` | how well clips join | pose-pop check |

## What to change or delete in today's skill

- SKILL.md look list: "strike keys closer than 0.08 s flicker". Reports strike in 3-5 f (0.05-0.08 s), with keys 1-2 f apart. Change to a per-frame speed limit.
- SKILL.md allows light up to 3.5 s; C02 says clip 1.8-2.4 s, at most 3.0 s with freezes.
- `timing.md`: light and heavy rows (strike at 0.22/0.50 s) mix in map-exploring clips (C02). The stagger_start row misses the sag. The defeat row misses the 30 f hang-on.
- `timing.md`: "wait 0.08-0.15 s" is melee only; casts hold 0.5-1.3 s.
- `rules.md` "never dead-straight elbows": not for an aiming arm (C07) or a finishing punch (C01).
- `rules.md` "no fixed hips-then-hand order": recipes should still offset 1-2 f (C01, C07).
- SKILL.md: add moments `stagger_hit`; add evade, launch, fly-away once made.
- `tools/anim/recipes/Defeat.json` lies flat; HSR heroes end kneeling. The linter fails stagger_start with `hold_end` (use `--part`). `HeavySlash.json` is shorter and slower than the basic `Slash.json`.
- Game code wanted: real linear travel with no overshoot, pull-back in metres, fixed stop distance, hop home (C04); target-only freeze on shots (C07).

## Conflicts and doubts

- **Wait before the strike:** C01 says melee 4-13 f in a basic; C02 says basic 4-8, skill 10-18. Both measured HSR. Use 4-13 basic, 10-18 skill.
- **Basic length:** 96-120 f (C01) against HSR's real 117-172 f clips (C08), which include the walk home.
- **Greatsword:** real swords need two hands; HSR uses one. Follow HSR; two for a finisher (guess).
- **Light attack:** C02 makes it a 4-hit flurry; the owner wants one hit per move. Owner decides.
- **Body size:** C08's 0.8 shy dial is withdrawn by its own rule 9.
- Guesses, not evidence: 0.30 m per frame limit, leap frame counts, dodge distance, dagger/spear timing, C08 dial sizes, finger curl numbers, most C02 kinds except heavy and flurry.
- Gun, bow and throw each rest on one clip. Block numbers are from a 2D game.

## Not used

Web sources, per-hero tables, other games' frame data, sprint studies, weapon and archery history, acting theory, boss and hit-tier game data, full recipe key tables: background only or already covered.
