# Move templates

Eight ready-made recipes (a recipe is one small JSON file that describes one animation; format:
`docs/pipeline/authoring-animations.md`). Copy one, change the numbers in its knobs table, build, look.

## How to use one

1. Copy `<template>.json` to `pipeline/<id>/recipes/<Name>.json` (`<id>` is the folder name under
   `assets/characters/`). Only that character gets it.
2. Change the `"name"` line to `<Name>`. A name equal to a shared recipe (`Slash`, `Idle`, ...)
   replaces the shared one for this character.
3. Build into a scratch library, check, look (never overwrite a committed `.res`):

```
tools/godot.sh headless --script res://tools/anim/build_library.gd -- --model res://assets/characters/<id>/<id>_model.tscn --out res://pipeline/<id>/work/test.res --recipes <Name>
tools/godot.sh headless --script res://tools/anim/qa_library.gd -- --model res://assets/characters/<id>/<id>_model.tscn --lib res://pipeline/<id>/work/test.res
tools/anim/sheet.sh res://assets/characters/<id>/<id>_model.tscn res://pipeline/<id>/work/test.res <Name> /tmp/<Name>.png 8 front,side --from=0 --to=1.2
```

Speed numbers (compare with `docs/research/animation/first-pass/our-clips-measured.md`):
`tools/godot.sh headless --script res://tools/anim/measure_clips.gd -- --model=<scene> --lib=<library.res>`

## Reading the files

- A key is `[time in seconds, x, y, z, "ease"]` (finger curl: `[time, value, "ease"]`). The ease word
  shapes the move that **arrives** at that key.
- **Every channel (body part) in a file has keys at the same times.** So one "pose" is the column of
  keys sharing a time. To move a pose in time, change that time in **every** line.
- Frames below are 1/60 of a second (time x 60). The clip starts and ends on the standing stance.
- To scale a move, change the numbers named in the knobs table in **all** the poses listed there.
- A QA line `very fast move` on a strike is expected. `FAIL` is not.
- `tools/anim/lint_recipe.py` warns about wrist angles over 60 on `slash` and `overhead_chop` (the blade needs
  them), and QA may report one slash frame with the elbow 2 cm inside the body. Both looked fine in the strips.

All are right-handed; add `"mirror": true` for left-handed. Strips are front and side views on
Gintoki, who holds a sword in each hand. Pictures: `strips/<template>.png`.

## idle (2.4 s, loops)

A loose ready stance, one foot forward, slow breathing.

| Frames | What happens |
|---|---|
| 0 to 66 | breathe in: chest lifts, shoulders up, hips sink a little |
| 66 to 144 | breathe out, back to the first pose |

| To | Change |
|---|---|
| Breathe deeper | time 1.1 key: `Chest` x lines (`Spine`, `Chest`, `UpperChest`) more negative, `Hips_pos` y lower (-0.042 to -0.05) |
| Breathe faster | `length` and every 2.4 key time smaller (2.0), 1.1 to 0.9 |
| Wider stance | `L_FootPos` x and z up, `R_FootPos` x and z more negative (all keys) |
| Crouch lower | `Hips_pos` y more negative (all keys) |

Weak: it is calm and symmetrical in the arms; give the character its own hand pose.

## slash (2.0 s)

Raises the weapon by the head, holds, cuts down across the body with a step, holds, returns.

| Frames | Time | What happens |
|---|---|---|
| 0 to 23 | 0.38 | wind-up: weapon up, body turns right |
| 23 to 33 | 0.55 | hold, sinking slightly deeper |
| 33 to 37 | 0.62 | cut: contact (**hit lands on frame 37**) |
| 37 to 44 | 0.74 | follow-through across the body |
| 44 to 69 | 1.15 | hold the end pose, completely still |
| 69 to 102 | 1.7 | return |
| 102 to 120 | 2.0 | still |

| To | Change |
|---|---|
| Heavier, slower wind-up | add the same amount to every time from 0.55 on, and to `length` |
| Faster cut | 0.62 and 0.74 closer to 0.55 (not under 0.05 s after it: the hand jumps too far) |
| Bigger wind-up | `R_UpperArm` z at 0.38 and 0.55 more negative (-74 to -85); `Hips`, `Spine`, `Chest`, `UpperChest` y more negative |
| Wider follow-through | `R_UpperArm` y at 0.74 and 1.15 larger (108 to 120) |
| Longer step | `L_FootPos` z at 0.62, 0.74, 1.15 (0.2 to 0.3) and `Hips_pos` z (0.12 to 0.18) |
| Blade angle at the end | `R_Hand` z at 0.62, 0.74, 1.15 |

Weak: the lunge is modest and the off hand does little. The cut is very fast, so it needs a weapon trail effect to read.

## overhead_chop (2.4 s)

Both hands go overhead, the back arches, holds, then slams down into a deep crouch.

| Frames | Time | What happens |
|---|---|---|
| 0 to 30 | 0.5 | lift overhead, lean back |
| 30 to 47 | 0.78 | hold, arching a bit more |
| 47 to 52 | 0.86 | slam: contact (**hit lands on frame 52**) |
| 52 to 58 | 0.97 | sink |
| 58 to 90 | 1.5 | hold low |
| 90 to 126 | 2.1 | stand up |
| 126 to 144 | 2.4 | still |

| To | Change |
|---|---|
| Heavier | add to every time from 0.78 on, and to `length` |
| Deeper crouch | `Hips_pos` y at 0.97 and 1.5 (-0.22 to -0.3) |
| More arch / more bend | `Spine`, `Chest`, `UpperChest` x: negative at 0.5 and 0.78, positive at 0.97 and 1.5 |
| Higher lift | `R_UpperArm` and `L_UpperArm` x at 0.5 and 0.78 more negative (-108 to -115) |
| Longer step | `L_FootPos` z at 0.86, 0.97, 1.5 |

Weak: written for a two-handed grip, but the hands are not locked together, so check they meet on your model. The low pose reads less clearly from the front than the wind-up.

## punch (1.6 s)

Pulls the right fist back, holds a beat, drives it straight forward with a step, holds, returns.

| Frames | Time | What happens |
|---|---|---|
| 0 to 15 | 0.25 | load: fist back, other hand guards |
| 15 to 22 | 0.36 | hold, coiling |
| 22 to 25 | 0.41 | punch: contact (**hit lands on frame 25**) |
| 25 to 28 | 0.47 | push through |
| 28 to 48 | 0.8 | hold, completely still |
| 48 to 78 | 1.3 | return |
| 78 to 96 | 1.6 | still |

| To | Change |
|---|---|
| Stronger wind-up | `Hips`, `Spine`, `Chest`, `UpperChest` y at 0.25 and 0.36 more negative |
| Longer reach | `L_FootPos` z and `Hips_pos` z at 0.41, 0.47, 0.8 |
| Aim more left or right | `R_UpperArm` y at 0.41, 0.47, 0.8 (smaller = toward his right) |
| Uppercut-like | `R_UpperArm` x at 0.41, 0.47, 0.8 more negative (-37 to -70) |
| Faster | 0.41 closer to 0.36, not under 0.04 s |

Weak: the wind-up is small from the front; the arm straightens with little shoulder drive. With a weapon in the hand it reads as a jab with the hilt.

## cast (2.4 s)

Curls in with hands at the chest, holds, then opens and throws the right palm forward.

| Frames | Time | What happens |
|---|---|---|
| 0 to 30 | 0.5 | gather: crouch, hands in |
| 30 to 51 | 0.85 | hold, curling tighter |
| 51 to 59 | 0.98 | release (**spell leaves on frame 59**) |
| 59 to 93 | 1.55 | hold, arm drifts up |
| 93 to 126 | 2.1 | return |
| 126 to 144 | 2.4 | still |

| To | Change |
|---|---|
| Longer charge | add to every time from 0.85 on, and to `length` |
| Curl in more | `Spine`, `Chest`, `UpperChest` x at 0.5 and 0.85 (bigger); `Hips_pos` y lower |
| Open the chest more | same lines at 0.98 and 1.55, more negative |
| Cast higher (sky) | `R_UpperArm` x at 0.98 and 1.55 more negative (-37 to -100) |
| Sharper release | ease at 0.98 from `"out"` to `"snap"` |

Weak: in a straight front view the arm points at the camera and can hide the face; a three-quarter camera looks better. It needs a glow effect to read as magic.

## hit_light (1.2 s)

A sharp flinch backward from the first frame, then settles.

| Frames | Time | What happens |
|---|---|---|
| 0 to 4 | 0.07 | snap back |
| 4 to 12 | 0.2 | body goes a little further, arms swing forward late |
| 12 to 30 | 0.5 | rebound slightly forward |
| 30 to 45 | 0.75 | back to stance |
| 45 to 72 | 1.2 | still |

| To | Change |
|---|---|
| Stronger hit | `Head`, `Neck`, `Spine`, `Chest`, `UpperChest` x at 0.07 and 0.2 more negative; `Hips_pos` z more negative |
| Hit from a side | the `y` numbers of `Head`, `Neck`, `Spine` at 0.07 and 0.2 (flip the sign for the other side) |
| Shorter | make 0.5, 0.75 and `length` smaller; never move 0.07 |

Weak: subtle from the front, since the movement is mostly toward the back.

## hit_heavy (2.2 s)

Thrown back, staggers into a bent crouch, holds, straightens up.

| Frames | Time | What happens |
|---|---|---|
| 0 to 5 | 0.09 | snap back |
| 5 to 22 | 0.36 | stagger a step back, fold forward |
| 22 to 57 | 0.95 | stay bent |
| 57 to 81 | 1.35 | rise |
| 81 to 102 | 1.7 | step back to the start |
| 102 to 132 | 2.2 | still |

| To | Change |
|---|---|
| Thrown further | `Hips_pos` z at 0.36 and 0.95 (-0.34 to -0.45), `R_FootPos` z with it |
| More pain | `Spine`, `Chest`, `UpperChest` x at 0.36 and 0.95 bigger; `Hips_pos` y lower |
| Longer daze | add to 0.95 and every later time, and to `length` |
| Bigger first flinch | `Head` and `Chest` x at 0.09 more negative |

Weak: the arms barely spread, so from the front it reads more as a doubling over than a blow. The feet slide during the step back. It is a stagger, not a knockdown.

## victory (2.0 s, holds the last pose)

Dips, then pops up with the right fist in the air and stays there.

| Frames | Time | What happens |
|---|---|---|
| 0 to 18 | 0.3 | dip, fist to chest |
| 18 to 33 | 0.55 | rise with a small overshoot |
| 33 to 54 | 0.9 | settle |
| 54 to 120 | 2.0 | completely still |

| To | Change |
|---|---|
| Bouncier | `Hips_pos` y at 0.3 lower (-0.12 to -0.2) |
| Fist higher / to the side | `R_UpperArm` x (higher = more negative) and y (smaller = more to the side) at 0.55 and 0.9 |
| Cockier | `Hips` z and `Head` z at 0.55 and 0.9 bigger |
| Slower reveal | add to 0.55, 0.9 and `length` |

Weak: a generic fist pump; the best victory poses are written for the character. The held pose does not breathe.
