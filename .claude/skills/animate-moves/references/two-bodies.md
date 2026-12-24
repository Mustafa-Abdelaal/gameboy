# Two bodies: dodge, launch, air hit, fly away, land, go home

For moves where the enemy does more than flinch, or the hero leaves the ground. The form's writer picks
a **name** from these tables and writes it first in the row: `E | 0>12 | launch | H_LAUNCH_HIGH: ...`.
In an `A` row the name starts the pose sentence.

**Building it (animate-moves):** `tools/anim/move.sh <id> wire <form>` (a step of `build`) writes them. The paths come
from the `G` rows (where each body is, in metres), the reactions from the `E` verbs, hiding from `vanish`.
So write the travel in the `G` rows: a name below with no movement there does nothing. In a timeline by hand:
- Frames here are 60 a second, a timeline's are 30: halve them.
- Heights and distances here are in BH: times 2 gives metres. A path takes metres.
- Every path ends with `"<frame> home"`, also after `L_BOUNCE` or `lie`.

Example, `H_LAUNCH_HIGH` on the enemy: `path = PackedStringArray("6 up 1.8 away 0.5 rise", "26 up 1.7 away 0.5",
"32 away 0.5 fall", "56 home in_out")`, with `react` `launch` at frame 0 and `get_up` at frame 32.
Still `needs game code`: a body that tips over (the "Body tips" column) without a clip that does it. No skin has a
launch clip yet, so the enemy flies in its heavy-hit pose. Still animate the hero's own poses, in place.

Nothing here was watched in our game. Numbers come from our Star Rail minion clips, except those marked
(untested): guesses, or read by eye from anime. BH = the victim's standing height, about 2 m.
Frames are 60 a second. The impact freeze is not counted.

## Default choices

- Heavy hit that launches: `H_LAUNCH_HIGH`. Light hit that launches: `H_LAUNCH_LOW`.
- Getting there: `E_DASH`. Going home: `X_HOP`; `X_BLINK` when the move is too long.
- Coming down: `L_BOUNCE`. Bodies never slide home, and feet never slide while the body travels.

## The hero

| Name | Use when | Rows to write (verb, frames) | Feet | Numbers |
|---|---|---|---|---|
| `E_POUNCE` | runs in like a hunter | gather 8, air 30, land 6 | planted, off_floor, planted | arc 0.15 BH high; stops 0.6 BH short; chest forward 50 (untested) |
| `E_DASH` | plain melee | gather 8, air 32, land 6 | the same | arc 0.1 BH; stops 0.6 BH short |
| `E_VANISH` | ninja, teleport | vanish 4 | hidden | then already 0.6 BH short |
| `A_LEAP_UP` | follows a launched enemy | gather 8, rise 12 | planted, off_floor | ends 0.1 BH under the enemy |
| `A_AIR_HOLD` | after an air hit | hold 20 | off_floor | strike pose stays (untested) |
| `A_FALL` | after that hold | fall 12, land 8, settle 20 | off_floor, planted, planted | down to the floor |
| `X_HOP` | goes home | gather 8, air 32, land 8 | planted, off_floor, planted | arc 0.55 BH |
| `X_BLINK` | goes home fast | vanish 4, settle 20 | hidden, planted | |

`X_HOP` was measured with a crouch of 6 frames, but the form allows 8 at least. `A_FALL` ends with a
rise of 12 frames, but `settle` needs 20.

## The enemy dodges a miss

`C` kind `miss`; "start" is before the frame the hand passes.

| Name | Against | Start | Rows to write | Size |
|---|---|---|---|---|
| `V_LEAN` | a swing at the face | -8 | sway 14, recover 16 | upper body back 25 degrees, feet stay (untested) |
| `V_DUCK` | a high sweep | -10 | duck 20, recover 16 | hips down 0.2 BH (untested) |
| `V_HOPBACK` | a big swing, a lunge | -10 | hop_back 24, recover 16 | back 0.5 BH, up 0.12 BH; sizes (untested) |
| `V_SIDE` | a straight thrust | -10 | hop_back 24, recover 16 | sideways 0.4 BH, up 0.08 BH (untested) |

One rule here, in [timing](timing.md) and in `form`: the dodge starts 3 to 14 frames before the miss, the hand passes
0.08 to 0.25 m away, misses are at least 28 frames apart. After `V_HOPBACK` or `V_SIDE` the hero must step to the new spot before the next swing.

## The blow lands

Starts at the contact frame. Copy the freeze into the `C` row.

| Name | Use when | Freeze | Rows to write | Height | Distance | Body tips |
|---|---|---|---|---|---|---|
| `H_BLOCK` | the enemy guards | 6 | jolt 8, recover 16 | 0 | back 0.08 BH | chest 6 degrees (another game's number) |
| `H_LAUNCH_LOW` | small uppercut | 12 | launch 12, hang 24, tumble 10 | 0.35 BH | back 0.15 BH | 40 degrees |
| `H_LAUNCH_HIGH` | big kick upward | 12 | launch 12, hang 20, hang 20, tumble 12 | 0.9 BH (untested) | back 0.25 BH | 60 degrees |
| `H_AIRHIT` | an enemy already in the air | 16 | jolt 16, hang 20 | dips 0.04 BH in 3 frames, then up 0.05 | back 0.08 BH | 18 degrees more |
| `H_BLAST` | the finishing hit | 16 | fly 36, tumble 10 | 0.3 BH above the hit, 1.2 BH at most | 4 BH back | flat, 90 degrees |
| `H_SWEEP` | a leg sweep | 12 | launch 12, tumble 12 | 0.2 BH | 1 BH (untested) | flat (untested) |

- Going up is fast then slowing; the hang is almost still; coming down is slow then very fast.
- `H_BLAST`: 60% of the way in the first 12 frames, 25% in the next 24, the rest in the fall. The checker
  allows 0.45 m a frame inside launch, fly and tumble rows, and 0.30 everywhere else.
- `H_LAUNCH_LOW` was measured with 8 frames up and 30 of hang; the form allows 12 at least and 24 at most.
- An air hit needs the enemy in a `hang` row, at least 20 frames after the launch. End the hang row there.
- Never above 1.2 BH: higher, the enemy leaves the picture.
- There is no wall in our arena, so no wall hit.

## The enemy comes down

| Name | Use when | Rows to write | Numbers |
|---|---|---|---|
| `L_BOUNCE` | always, unless below | tumble 22, lie 24, recover 40 | bounces 0.07 BH in 12 frames, then 0.035 BH in 10; gets up a bit too high, then settles |
| `L_SKID` | a low, fast flight | tumble 12, skid 30, lie 24, recover 40 | slides 1 BH, dust (untested) |
| `L_HOME` | after either | recover 46 | hops back to its place, 0.55 BH high |

Two `tumble` rows in a row may be written as one, up to 40 frames.

**The enemy is still down when the hero is done.** The form's two lanes must end together: end the `E`
lane there with `lie`, and write "gets up after the move" in its sentence.

## Two ready combinations

- **Kick up, punch away** (heavy): `E_DASH`, `H_LAUNCH_HIGH`, `A_LEAP_UP`, `H_AIRHIT` left out, `H_BLAST` on
  the punch, `A_AIR_HOLD`, `A_FALL`, `L_BOUNCE`, `X_BLINK`. The punch is frame 0.
- **Swing dodged, then hit** (light): `E_DASH`, `V_LEAN`, one strike with a plain `jolt`, `X_HOP`.

Too long? In this order: `X_BLINK` instead of `X_HOP`; end while the enemy is down; drop one missed swing.
