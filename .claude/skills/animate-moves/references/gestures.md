# Gestures by hand

Opened by step 3, only for beats done with the hands while the feet stay put. A whole attack is never
made this way.

**You do not write the recipe. `plan` does**, from the form. You check it, and change one number if the
pictures ask for it.

## What `plan` can write

The poses are read from real Star Rail clips. The pose sentence of the `A` row picks the gesture:

| Gesture | Words that ask for it |
|---|---|
| **One hand, a strike** | |
| flick, snap, boop | fingers spring open; snaps her fingers; pokes, taps, nudges |
| flick_beside | flicks beside her shoulder, cheek or face: the hand stays out to the side, the face stays free |
| palm, point | open palm, pushes; points |
| lob, throw | lobs, tosses, underhand; throws, hurls, overarm |
| tip_off | tips, rolls it off the open palm: the wrist does it, the arm hardly moves |
| sweep, chop | sweeps, swipes, brushes aside; chops, edge of the hand |
| raise, press_down | raises the hand high, to the sky; presses down, palm down |
| pull, beckon, blow_kiss | grabs, yanks, pulls; beckons, come here; blows a kiss |
| tap_across | taps it up, across, over (to the other hand) |
| **Both hands, a strike** | |
| cast | the verb `cast`, no weapon: hands meet at the chest, then apart |
| clap, spread | claps, hands together; spreads her arms, arms wide |
| overhead, slam | hands above the head, then down; slams, smashes, fists down |
| **Holds and endings** | |
| hand_on_hip, chin | hand on her hip; hand to her chin, thinks |
| hold_up, receive | holds it up, on the raised palm; catches, into the open palm |
| hat_nudge, shade | nudges, tips her hat; shades her eyes |
| wave, finger_wag, salute | waves; wags a finger, tuts; salutes |
| shrug, bow, arms_crossed | shrugs, palms up; bows, curtsies; crosses her arms |

- Endings such as `s`, `ed`, `ing` do not matter. The longest phrase wins: "tap" is a boop, "taps up" is tap_across.
- **Each hand gets its own.** "Taps the orb off the left fingertips into the open right palm" gives left
  tap_across, right receive. A piece that names no side is about the hand that leads the row. "Loose" or "by the
  hip" means that arm rests.
- One-hand gestures exist for the left and the right hand.
- Several gestures in a row (snap, then tap across) become one recipe that flows from one to the next. A step or a
  cast between them starts a new one: `<Name>_hand`, `<Name>_hand2`. Copy the names from the printout.

`form` and `find` print a `GESTURE` line for each recipe beat. No gesture fits: `form` prints `FAIL gesture missing`
with the two nearest, and `plan` prints `MISSING`. Stop and report the line. The form's writer picks other words, or
the main session adds a pose (`gestures` in `tools/anim/move_limits.json`). You never do.

## Made to measure for each hero

- **Fit**: where a hand touches something (the other hand, hip, chin, hat, upper arm), `plan` bends the arm so that it
  gets there on this hero. It uses the hero's own arm lengths, in `tools/anim/bodies/<id>.json`.
  `NOTE ... not measured`: run `move.sh <id> reindex` once, then `plan`.
- `"touch"` in the recipe: the seconds in which the hand rests there. The step that pushes arms out of clothes leaves
  that arm alone then. Keep that line.
- The height in the pose sentence counts: "at her waist", "chest high", "at head height".
- **The face**: `form` and `plan` print `WARN ... hides the face` before any picture is made. The fight camera stands on
  the hero's left, so a left hand at the head is the usual cause. The form's writer picks the other hand or a lower
  height. You report it.

## The body comes with it

`plan` moves the whole body too, with sizes measured on real Star Rail casters. You write nothing for it:

- Before the strike: weight on the hip of the acting hand, that shoulder back, knees a little bent.
- Strike: the hips go first, then chest, then hand. The body goes a little too far and comes back.
- Hold: weight on the other hip, chest curved over it, slowly swaying. The free arm answers.
- The head keeps looking where the form's `F` row says, with its tilt ("tilts 12 degrees to her right").

How big it is comes from the form:

| The form says | The body |
|---|---|
| `FEEL`: calm, lazy, cool, gentle... | small |
| `FEEL`: playful, cheeky, happy, crisp... | middle (also when no word is known) |
| `FEEL`: huge, angry, power, fierce... | big |
| `KIND`: heavy, ultimate | bigger still |
| `lean` field | the back tilts that way |
| "weight on the back hip", "turned a little off", "leans in", "a small bounce back" | that part gets bigger |
| "two small waves" in the settle row | the hand waves on its way down (`"wave"` in the join file) |

The first known word in `FEEL` wins. Too big or too small? Do not change the form: report it.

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
`planted`. The feet then stay where the idle has them and the knees bend with the hips. Keep that line.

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
