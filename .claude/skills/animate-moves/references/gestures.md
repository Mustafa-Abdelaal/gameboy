# Gestures by hand: flick, boop, point, snap, palm, cast

Opened by step 3, only for beats done with the hands while the body stays put. A whole attack is never
made this way: a few hand-written joints look like a standing doll waving one arm.

**You do not write the recipe. `plan` does**, from the form. You check it, and change one number if the
pictures ask for it.

## What `plan` can write

| The form's pose sentence or `SENTENCE` line says | Gesture |
|---|---|
| flick, fingers snap open, fingers spring open | finger flick |
| boop, poke, nudge, tap, gentle push | one finger pushes |
| point | one finger points |
| snaps her (his, two) fingers | finger snap |
| open palm, palm push, stop | the palm pushes |
| the verb `cast`, no weapon | hands meet at the chest, then are pushed apart |
| shades her eyes (a `gesture` row after the strike) | the hand goes to the forehead |

A strike led by `L_hand` or `L_finger` is made with the left hand. The `lean` field tilts the back.
A cast followed by another gesture gives two recipes, `<Name>_hand` and `<Name>_hand2`. Copy the names
from the printout.

`plan` prints `MISSING ... gesture missing`: there is no pose for it (a wave, a salute). Stop and report
"gesture missing: <words>". The main session adds poses in `tools/anim/move_limits.json`, not you.

## What is in the recipe

- It starts **already in the gathered pose** and ends in the held pose (`"hold_end": true`). The blend
  before it is the raise, the blend after it is the way home. So no key for either.
- Each line under `"keys"` is one body part. A **key** is `[seconds, x, y, z, "ease"]`: a pose in degrees
  at one time. The **ease** word says how the body gets there: `in` slow then fast (strike), `out` fast
  then slow (follow), `inout` soft (the rest).
- `"gesture"`: tells the checker this is a small hand move. It then prints "strike too slow" and
  "no wind-up" as `NOTE`. Leave notes alone.

## Fingers: named hands

`"R_hand_shape": [[0, "flick"], [0.1, "flick"], [0.167, "open", "in"]]` moves all five fingers. `L_hand_shape`
is the left hand. The names: relaxed, open, claw, fist, grip, point, flick, pinch, cup, flat. `plan` copies
them from the form's `H` rows. One finger alone: `R_Index_curl` (also Thumb, Middle, Ring, Little), 0 is
straight, 1 is bent.

## Feet

In the join file, a recipe part has `"legs": "imported/<the idle clip>"` when all its feet fields are
`planted`. The legs then stand as in the idle, so the feet do not slide. Keep that line.

## If a picture is wrong

Change one thing in every key of that pose, then try again.

| You see | Change |
|---|---|
| the hand bends too far toward the palm | `R_Hand` z 10 lower |
| the hand bends too far back | `R_Hand` z 10 higher |
| left hand | the same on `L_Hand`, with higher and lower swapped |
| the arm is in the way, or in the body | [symptoms](symptoms.md), "The beat is a recipe" |

The wrist bend is `z`. The `x` of a hand turns the forearm; leave it.

To bring a hand to a spot (a sword grip, a sheath) use `HandPos`, not angles: [weapons](weapons.md).
