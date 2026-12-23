# Posing: plain words to recipe numbers

Opened by step 3. A word such as "crouch" or "claw" that is not below: [dictionary](dictionary.md).

A key is `[time, x, y, z, "ease"]` in degrees; for `..._curl` it is `[time, value]`; for
`..._pos` / `..._FootPos` it is in metres. Numbers **replace** the standing pose, they are not
added to it. `L_` is the character's left, `R_` the right.

Standing pose for the arms: `R_UpperArm -4,0,54`, `L_UpperArm -4,0,-54`, both `LowerArm -16,0,0`,
curl `0.25`.

A hand that must be at a particular spot (grip, sheath, face, clothes): do not use these arm
tables; place it by position, see [weapons](weapons.md).

## Upper arm (N = how many degrees up from hanging)

| Words | Right arm `[x, y, z]` | Left arm `[x, y, z]` |
|---|---|---|
| out to the side, N up | `0, 0, 54-N` | `0, 0, N-54` |
| forward, N up (N under 70) | `-N, 0, 54` | `-N, 0, -54` |
| forward, N from 70 to 180 (90 = level) | `53-N, 88, 0` | `53-N, -88, 0` |
| back, N (50 at most) | `N, 0, 54` | `N, 0, -54` |

Example: right arm straight ahead (N = 90): `-37, 88, 0`. Right arm high overhead (N = 160):
`-107, 88, 0`.

## Everything else

| Words | Numbers |
|---|---|
| elbow bent N | `LowerArm x = -N` (90 = square; 0 = straight) |
| lean forward N | `Spine`, `Chest`, `UpperChest` x = 35%, 35%, 30% of N (back: minus) |
| turn chest right N | the same three, y = minus those shares (left: plus) |
| look ahead while the body turns | `Neck` and `Head` y = half each of minus (Hips y + chest y) |
| nod down N / look up | `Neck` and `Head` x = half of N each (up: minus) |
| hips turn right / left | `Hips y` minus / plus |
| crouch | `Hips_pos y` minus (-0.1 bent knees, -0.2 deep) |
| weight forward / back | `Hips_pos z` plus / minus |
| step forward / back | `FootPos z` plus / minus (0.25 a step) |
| feet wider | `L_FootPos x` plus, `R_FootPos x` minus |
| foot turned out | `L_Foot y` plus, `R_Foot y` minus |
| fingers | curl `0.9` fist, `0.7-0.75` weapon grip, `0.25` relaxed, `0.05` open |

The **ease** word says how the body arrives at that key: `in` for a strike, `out` for a wind-up or
follow-through, `inout` for the rest. Not `linear`, not `hold`.

Do not key knees: put the feet with `FootPos` and lower the hips; the knees bend by themselves.

To move a move to the other hand: swap `L_` and `R_`, and flip the sign of every y and z (and of
x in `_pos`).

## Limits (the linter checks these)

| Part | Stay within |
|---|---|
| elbow (`LowerArm x`) | -145 to about 5 |
| wrist (`Hand`) | 60 each way |
| shoulder (`Shoulder`) | 40 |
| upper arm behind the body | 55 |
| back (Spine + Chest + UpperChest added) | forward 60, back 25, side 25, twist 35 |
| neck (Neck + Head added) | forward 40, back 35, side 30, twist 75 |
| one part, between two keys | under 180, better under 120 |

Need a bigger turn than the back allows: add it to `Hips y`.

## A good pose (untested)

- **Silhouette** (the pose as a solid black shape) is readable: arms away from the body.
- **Line of action**: one smooth curve from head to foot, not a straight post.
- In an idle or victory pose, hips and shoulders tilt opposite ways, weight on one leg.
- Head, chest and hips do not all face the same way.
