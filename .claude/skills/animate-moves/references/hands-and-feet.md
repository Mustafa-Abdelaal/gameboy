# Hands and feet

Opened from [symptoms](symptoms.md), or when a recipe moves a foot or closes a hand. Frames are 60 a
second. Channel names (`R_curl`, `L_FootPos`) are lines under `"keys"` in a recipe.

## How far closed is the hand

`curl` is 0 for a straight hand, 1 for a crushed fist.

| Hand | `curl` |
|---|---|
| open palm, just let go | 0 to 0.1 |
| relaxed, hanging | 0.15 to 0.25 |
| loosely holding | 0.35 |
| weapon grip | 0.7 to 0.75 |
| fist | 0.9 |

- On the hit, squeeze 0.05 to 0.1 more, then let go again.
- Punch: 0.3 at 12 frames before the hit, 0.65 to 0.95 at 6 before, 1.0 on it.
- Cast: 0.6 at 6 before, 0.4 on the release, 0.1 or less 6 after.
- A small change (0.2 to 0.4) takes 9 frames, a big one 15. Change the grip during the wait, never
  during the strike.
- Two hands on one sword: about 0.7 and 0.75 in the wind-up, 0.85 and 0.9 on the hit.

## Wrist

Limits: 20 degrees toward the thumb, 30 toward the little finger (50 in a sword cut), 50 bent in, 60 bent
back. To turn a sword, change `R_Blade`, not the roll of `R_Hand`.

## Feet that stay down

- A foot on the floor has **the same numbers in every key**. It may slide 2 cm at most.
- To move it: lift 0.03 to 0.05 m first, travel, then put it down. A foot flat on the floor turns 10
  degrees at most.
- In a strike the back heel comes up 15 to 35 degrees; the front foot lands heel first and is flat 4
  frames later.
- Lowering the hips bends the knees by itself. Do not key knees. The wider the feet, the lower the hips
  must be, or the legs snap straight. With d = metres each foot is forward or back of the hips and x =
  metres it is further out: `Hips_pos y` at least `0.02 + 0.8 d² + 0.5 x²` down. Example: a step of 0.3 m,
  nothing sideways: 0.02 + 0.072 = 0.09, so `-0.09`.

## Heel and toe

Turning the foot alone pushes it into the floor. Add this to its `FootPos` y and z:

| Heel up (`Foot` x) | add y, z | Toe up (`Foot` x) | add y, z |
|---|---|---|---|
| +10 | +0.02, +0.02 | -10 | +0.01, -0.02 |
| +20 | +0.04, +0.05 | -20 | +0.015, -0.04 |
| +30 | +0.05, +0.08 | | |

These do not fit Alice, La Signora, Raiden Shogun or Sonic: their shoes are different. Leave their feet flat.

## Landing

Hips drop 0.05 to 0.15 m in 3 to 6 frames, knees bend 20 to 28 degrees, then rise slowly.

## Who starts first in a strike

Hips and feet 2 frames before the arm, chest 1 frame before. On the way home the head goes 6 frames early.
