# Shot list

Opened by step 5, and by whoever fills the card. A **shot** is one unbroken piece of picture; a **cut**
is the jump to the next. **Field of view** is how wide the lens sees, in degrees: small = narrow lens,
flat calm face; big = wide lens, deep dramatic space. **BH** = body heights (1.7 m).

All shots are (untested) in our game. They come from measured Star Rail and film ranges.

## The angle rule

**Yaw** says where the camera stands around the fighter: 0 = behind the hero, 90 = at the side,
180 = in front of the hero. Only 0 to 180 is allowed. That keeps the hero on the left and the enemies
on the right in every shot ("the line" between them is never crossed).

In `shots.json` the tool counts the other way: **`angle` = 180 - yaw**, for hero and enemy shots alike.

## The shots

Copy the last five columns into `shots.json` as they are. `size` goes into `size_start` and `size_end`,
`fov` into `fov_start` and `fov_end`. `yaw` is the usual one; a template or card may give another.

| Shot | Shows | Distance | yaw | Typical length, frames | anchor | size | fov | height | look_height |
|---|---|---|---|---|---|---|---|---|---|
| EYES | eyes only | 0.7 BH | 160 | 30-55 | ACTOR, from_head | 5.67 | 14 | 0 | 0 |
| FACE | whole face | 1.4 BH | 150 | 40-100 | ACTOR, from_head | 2.83 | 14 | 0 | 0 |
| HANDS | hands or hilt | 1.4 BH | 110 | 30-50 | ACTOR | 2.83 | 14 | 1.1 | 1.1 |
| UPPER | head to ribs | 0.9 BH | 120 | 30-85 | ACTOR | 1.70 | 35 | 1.2 | 1.2 |
| HALF | head to hips, slightly from below | 1.3 BH | 150 | 30-75 | ACTOR | 1.21 | 35 | 1.0 | 1.2 |
| LENS_THRUST | hand or weapon huge at the lens | 0.6 BH | 160 | 45-90 | ACTOR | 1.21 | 65 | 1.1 | 1.1 |
| FULL | whole body | 1.9 BH | 150 | 55-100 | ACTOR | 0.74 | 40 | 1.0 | 1.0 |
| LOW_FULL | whole body from below | 1.9 BH | 150 | 35-100 | ACTOR | 0.74 | 40 | 0.5 | 1.0 |
| LONG_FULL | whole body, flat long lens | 3.8 BH | 175 | 90-110 | ACTOR | 0.74 | 20 | 1.0 | 1.0 |
| LOW_BEHIND | hero's back, camera near the floor | 3.1 BH | 20 | 60-90 | ACTOR | 0.34 | 51 | 0.3 | 1.0 |
| SIDE_WIDE | hero from the side, room around | 3.1 BH | 90 | 30-85 | ACTOR | 0.34 | 51 | 1.5 | 1.0 |
| HIGH_WIDE | floor around the hero from above | 3.1 BH | 60 | 60 | ACTOR | 0.34 | 51 | 3.2 | 0.2 |
| FAR_BEHIND | hero small, enemies far off | 8.6 BH | 15 | 50 | ACTOR | 0.12 | 51 | 3.0 | 1.0 |
| CRANE | whole arena from high up | 8.6 BH | 150 | 60-100 | ACTOR | 0.12 | 51 | 10.0 | 1.6 |
| PAST_ENEMIES | over the enemies' heads, up at a hero who floats 2.6 m high and 4 m before them | 4.7 BH | 170 | 60-110 | ACTOR, from_head | 0.34 | 35 | -3.7 | 0 |
| T_FACE | enemy's face | 0.6 BH | 30 | 30-50 | TARGET | 2.83 | 35 | 1.6 | 1.6 |
| T_HALF | enemy head to hips | 1.3 BH | 90 | 45-60 | TARGET | 1.21 | 35 | 1.2 | 1.2 |
| T_FULL | enemy whole body | 1.9 BH | 90 | 70-100 | TARGET | 0.74 | 40 | 1.5 | 1.2 |
| T_WIDE | enemy and the floor around | 3.1 BH | 90 | 55-100 | ENEMIES_CENTRE | 0.34 | 51 | 1.7 | 1.2 |
| T_HIGH | enemy group from above | 3.1 BH | 20 | 60 | ENEMIES_CENTRE | 0.34 | 51 | 3.4 | 1.2 |
| FAR_SIDE | the whole blast zone from the side | 8.6 BH | 90 | 55-120 | ENEMIES_CENTRE | 0.12 | 51 | 4.8 | 1.0 |
| FAR_LOW | figure high in the air, or a giant | 8.6 BH | 90 | 55-85 | ACTOR | 0.12 | 51 | 1.5 | 4.0 |

- `look_at` is always the same word as `anchor`, except in the "where they sit" table below.
- `from_head: true` measures height from the head and follows it, also when the hero rises. Other shots
  measure from the floor at the hero's **home** spot and do not follow a hero who moves.
- FAR_LOW: write anchor TARGET when the enemy is the one in the air.
- The fighters stand about 11.5 m apart, so SIDE_WIDE shows both only if the hero has moved up close.

## Where they sit in the picture

A shot aims at its anchor, so that fighter is in the middle. To push the hero to the left:

| Wanted | Add to the shot | For |
|---|---|---|
| hero at the left third | `"look_at": "ENEMIES_CENTRE", "look_share": 0.13` | SIDE_WIDE (untested) |
| hero far left, enemies in the middle | `"look_at": "ENEMIES_CENTRE", "look_share": 0.9` | LOW_BEHIND (untested) |
| hero at the right third | not possible yet | "aim offset" in the build list; use the middle |

The owner turned down an earlier ultimate because of framing: he wanted the wide shot from behind, very
low, hero far left and enemies visible on the right. Every shot on the card must say where both sit.

## Camera moves

| Word on the card | Fields in `shots.json` |
|---|---|
| `still` | start and end values equal |
| `push` (closer) | `size_end` = size x 1.15, ease `SINE_IN_OUT` |
| `pull` (away) | `size_end` = size x 0.85, ease `EXPO_OUT` |
| `orbit` (turn around the fighter) | `"orbit": true`, `angle_end` = angle - 25 (+ 25 if that is below 0), ease `CUBIC_OUT` |
| `rise` | `height_end` = height + 1.0, ease `CUBIC_OUT` |
| `follow` | FACE and EYES follow by themselves. Others: use `still` until "camera follows body" is built |
| `travel` | goes from the shot before to this one without a cut: every start value = the end value of the shot before; ends = this shot; `"orbit": true`; the ease on the card. The tool needs both shots to agree on `from_head` and `look_height`; if they differ, take both from the first of the two and stop if the card gives no height |

**Tilt** (`roll`): 0 for FACE and EYES. Up to 17 degrees anywhere else. 30 to 40 (with LENS_THRUST:
weapon at the lens, body on the diagonal) only if the owner's text asks for it.

## Cuts

A cut must jump two sizes or more on this ladder, or show exactly the same framing again.

EYES > FACE = HANDS = T_FACE > UPPER > HALF = LENS_THRUST = T_HALF > all FULL shots > all WIDE shots,
LOW_BEHIND, T_HIGH, PAST_ENEMIES > all FAR shots, CRANE

One exception: WIDE to FAR counts as two, because the picture grows 2.8 times.
