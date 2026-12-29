# Mash's basic ("Shield Bash") and light ("Combat Technique"): shot tables

Written before building (29 December). Seconds count from the start of the move; `h` = the hit. The shield is on her RIGHT arm, there is no
sword. The body comes from her fights in Fate/Grand Order: `c4` / `attack_gen` for the basic, `c3` / `attack_q` for the light.

**Is it hard for her? A little.** She is a trained but gentle girl with a shield taller than herself. She has to put her hips and feet behind
it, and it drags her along when it swings. No shaking arms, no fear, no anger: effort and care.

## Basic, 2.4 s, hit at 1.73 s

**Chain:** she dashes, leaps flat behind the shield, her feet plant and throw up dust, the shield swings on past her and that swing becomes
the wind-up (long end behind her, hips low), the enemy sees it and braces, back leg and hips drive the shield round and flat into its chest,
ring and sparks, the enemy bends and skids 0.4 m while she stays in the lunge, then she is back in her place.

| Time | Body | Camera | Effect and light | Two of three | Enemy | Sound |
|---|---|---|---|---|---|---|
| 0.00-0.50 dash | low run, shield close behind her right shoulder | swings to her right side and runs along | none | body + camera | idle | none |
| 0.50-0.93 leap | one flat leap, about 5.5 m, front knee up | runs along, starts to pass her | thin speed lines | body + camera | turns to her | air |
| 0.93-1.20 plant | front foot down, hips drop, shield swings on: long end to the rear | glides on until it stands a little in front of her | dust at her feet | body + effect | guard up | foot thud |
| 1.20-1.57 **wound up** | hips keep sinking, chest turns away to her right, eyes on the enemy | last 0.3 m of the push, slowly | none | body + camera; "now it comes" | leans away | nothing |
| 1.57-1.73 the blow | rear leg, hips, shoulder, shield, in that order | goes along with the shield | none | body + camera | starts to bend | heavy air, "Hah!" |
| 1.73 `h` | long deep lunge, shield face-on, long end slanted down (the "X" of `attack_gen`) | small kick | ring 0.75 m, silver sparks 0.35 m, light on both | all three | gives 0.15 m, then all stop 0.1 s | metal, low thud under it |
| h to +0.27 **she stays behind it** | presses 0.1 m on | settles | sparks and dust fade | enemy + effect | skids to 0.4 m on both feet | rattle fades |
| +0.27 to +0.6 | blinks home, stands | eases back to the battle view | none | camera | upright again | none |

A boss is too heavy to skid: he only rocks (the game gives heavy bosses a smaller push by itself).

## Light, 2.5 s, hits at 1.5 s and 1.9 s

**Chain:** she dashes in, plants, jabs the shield's long end into the enemy like a ram, it flinches, the shield rebounds and she lets that
throw it up and over behind her, hips turn and the whole shield sweeps round into the enemy, harder, it skids 0.45 m, she draws the shield
in front of her, a thin light pattern closes round her: her own defence is up.

| Time | Body | Camera | Effect and light | Two of three | Enemy | Sound |
|---|---|---|---|---|---|---|
| 0.00-0.87 dash and short leap | as in the basic, quicker | same side, further from the enemy's face | dust when she lands | body + camera | idle, then turns | air |
| 0.87-1.40 first wind-up | deep crouch, shield beside her, long end already pointing at the enemy, drawn back | last bit of the push | none | body + camera | guard up | none |
| 1.40-1.50 jab | long low lunge, arm straight | along | thin trail | body + camera | bends | air |
| 1.50 `h1` | very deep lunge (`attack_q` frames 13-18) | tiny kick | ring and sparks, small | all three | flinch, 0.1 m | light metal, "Hmph!" |
| 1.53-1.77 the rebound | rises, hips turn right, shield wheels over: long end up, then behind her | steps back 0.4 m for the bigger blow | none | body + camera | still bent | air |
| 1.77-1.90 sweep | hips, chest, arm, shield, all the way round | goes along | white-blue trail along the shield's end | all three | starts to bend | heavy air |
| 1.90 `h2` | wide lunge, shield far through (`attack_q` 36-41) | bigger kick | bigger ring, sparks, light on both | all three | gives at once, then freeze | heavy metal and thud, "Yaaah!" |
| +0.03 to +0.30 | follow-through, then the shield comes in front | settles | dust under the enemy | enemy + body | skids 0.45 m | rattle |
| +0.20 to +0.43 | stands behind the shield | holds both | thin pattern, 0.9 m, closes round her | effect + body | catches itself | crystal chime |
| to 2.5 s | blinks home, stands | battle view | none | camera | upright | none |

## What the references show

| Sheet | What we take |
|---|---|
| `c4` / `attack_gen` | the shield goes to the REAR with its long end first; low wide stance; then suddenly face-on, slanted like an X, held about 10 pictures |
| `c3` / `attack_q` | hit 1: very long lunge, long end level at the enemy. Upright for a moment. Hit 2: wide lunge, the shield thrown all the way through |
| `c1` game film | broad white-cyan trails follow the shield's end; the burst sits on the enemy; little dust |

What was wrong with the old basic (film of 29 December): a stiff wait of 0.55 s with the shield standing upright in front of her body, and at the hit
the camera looked at the shield's narrow edge, so the big thing that hits was a thin line. The enemy moved only after the freeze.

## What changed while building

All numbers now live in `build.py` beside this file; run it to write the timelines, camera moves, effects and shield holds.

- Basic: the freeze is 4 frames (0.13 s), the leap is 0.65 m high, no speed lines (the run read without them).
- Light: the ram's trail was dropped, the shield hid it. The sweep has its own thin crescent (`sweep_arc`) in place of the ready-made blade trail.
- Light: the pattern is a band of thin hexagons round her, 1.35 m high, 0.25 s long; it ends exactly at the cut home.
- Film both against `aml_minion02` with `--enemyhp=900`: it stands on the ground, and that option takes its guard layers away, so the
  second hit cannot break its guard (the shared break shot would cover it). `aml_minion03` hangs in the air.

## Round 2 (29 December), after watching round 1 with Gemini

The tables above give the plan; where they differ, `build.py` is right. In a freeze her body stops while camera and effects run on.

| What was weak | Now |
|---|---|
| The shield was a flat blue shape | it wears the game's drawn shading (`pipeline/mash/shield_look.py`): grey-violet metal, pale toothed disc, silver edges and ornaments, blue gems |
| Basic: short freeze, soft release | 0.23 s freeze. She coils back 0.2 m until 1.60 s, then covers 0.95 m in 0.1 s |
| Basic: the enemy only slid | he is tipped back and pushed first, frozen in that bent pose, then thrown and skids to 0.4 m |
| Basic: flat leap, cut home out of the pose | the leap is 0.9 m high and the camera stays lower. After the blow she pulls herself up behind the shield, then the cut |
| Basic: dull sound | two long metal rings from Saber's sword clashes over the thud; soft footsteps in the run |
| Light: first hit too short, sweep without a kick | freeze 0.17 s; at the sweep the view jumps up, down and settles, with a small tilt |
| Light: slow dash, little turn in the second wind-up | the first hit lands at 1.43 s; hips and shoulders turn back 78 degrees together (was 54) |
| Light: the second number, flash and freeze came before the shield did | the gap between the hits is 15 film frames (10 of her own and 5 of the first freeze): second hit at 1.93 s, cut home at 2.3 s, end at 2.47 s |
| Both: she stood still at home | she lands at home in a low crouch behind the shield and rises into her stance |
