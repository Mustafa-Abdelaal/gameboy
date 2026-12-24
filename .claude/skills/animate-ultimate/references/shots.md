# Shot list

For whoever fills or repairs an S row. A **shot** is one unbroken piece of picture; a **cut**
is the jump to the next. **Field of view** is how wide the lens sees, in degrees: small = narrow lens,
flat calm face; big = wide lens, deep dramatic space. **BH** = body heights (1.7 m).

Measured on Star Rail and films. Seen in our game so far: FACE, CRANE, PAST_ENEMIES, FAR_SIDE, T_WIDE.

## Cameras the set brings

`SET:<view>` instead of a shot name and yaw: `S | -344>-288 | cut | SET:castle | travel, stand=14 | ...`. A set can hold its own cameras:
two markers in its scene, `<view>_from` and `<view>_to`. `still` stands at the second, `travel` goes from the first to the second. Use it
for details of a world and for the picture of the whole world. A wrong name: `card` lists the views there are. The storybook has
`castle works whole charge held blast`. The hero does not need a size there; say where she stands in the picture.

## The angle rule

**Yaw** says where the camera stands around the fighter: 0 = behind the hero, 90 = at the side,
180 = in front of the hero. Only 0 to 180 is allowed. That keeps the hero on the left and the enemies
on the right in every shot ("the line" between them is never crossed).

## The shots

Before `FACE`, `EYES` or `HALF`, look at one picture of the hero's head. Helmet, mask, goggles or hair over the eyes: no such shot, report it.
Free eyes but **a face that cannot move**: allowed when something else in the shot changes (the light, a hand, where he looks), `FACE` and `EYES` for 54 frames at most, `HALF` for 90. F rows only `neutral` and `cold`.
The card names a shot and a yaw, like `FACE@160`; the commands know the rest (`tools/ult/shots.json` holds the numbers below).
`size` = how many screen heights a body fills. **hero at least** = the share of the picture's height she must fill: `card` and
`watch` check it. `yaw` is the usual one; without `@` it is taken.

| Shot | Shows | Distance | yaw | Typical length, frames | anchor | size | fov | height | look_height | hero at least |
|---|---|---|---|---|---|---|---|---|---|---|
| EYES | eyes only | 0.7 BH | 160 | 36-55 | ACTOR, from_head | 5.67 | 14 | 0 | 0 | - |
| FACE | whole face | 1.4 BH | 150 | 40-100 | ACTOR, from_head | 2.83 | 14 | 0 | 0 | - |
| HANDS | hands or hilt | 1.4 BH | 110 | 36-50 | ACTOR | 2.83 | 14 | 1.1 | 1.1 | - |
| UPPER | head to ribs | 0.9 BH | 120 | 36-85 | ACTOR | 1.70 | 35 | 1.2 | 1.2 | - |
| HALF | head to hips, slightly from below | 1.3 BH | 150 | 36-75 | ACTOR | 1.21 | 35 | 1.0 | 1.2 | - |
| LENS_THRUST | hand or weapon huge at the lens | 0.6 BH | 160 | 45-90 | ACTOR | 1.21 | 65 | 1.1 | 1.1 | - |
| FULL | whole body | 1.9 BH | 150 | 55-100 | ACTOR | 0.74 | 40 | 1.0 | 1.0 | 55% |
| LOW_FULL | whole body from below | 1.9 BH | 150 | 36-100 | ACTOR | 0.74 | 40 | 0.5 | 1.0 | 55% |
| LONG_FULL | whole body, flat long lens | 3.8 BH | 175 | 90-110 | ACTOR | 0.74 | 20 | 1.0 | 1.0 | 55% |
| LOW_BEHIND | hero's back, camera near the floor | 3.1 BH | 20 | 60-90 | ACTOR | 0.34 | 51 | 0.3 | 1.0 | 25% |
| SIDE_WIDE | hero from the side, room around | 3.1 BH | 90 | 36-85 | ACTOR | 0.34 | 51 | 1.5 | 1.0 | 25% |
| HIGH_WIDE | floor around the hero from above | 3.1 BH | 60 | 60 | ACTOR | 0.34 | 51 | 3.2 | 0.2 | 20% |
| FAR_BEHIND | hero small, enemies far off | 8.6 BH | 15 | 50 | ACTOR | 0.12 | 51 | 3.0 | 1.0 | 9% |
| CRANE | the hero from above, off-centre, the arena opening behind | 2.7 BH | 85 | 60-100 | ACTOR, from_head | 0.38 | 51 | 2.6 | -0.6 | 25% |
| PAST_ENEMIES | from low behind the dark enemies up at a hero who floats 3.4 m high and 4.5 m before them | 4.7 BH | 167 | 60-110 | ACTOR, from_head | 0.55 | 22 | -4.3 | -0.35 | 45% |
| T_FACE | enemy's face | 0.6 BH | 30 | 36-50 | TARGET | 2.83 | 35 | 1.6 | 1.6 | - |
| T_HALF | enemy head to hips | 1.3 BH | 90 | 45-60 | TARGET | 1.21 | 35 | 1.2 | 1.2 | - |
| T_FULL | enemy whole body | 1.9 BH | 90 | 70-100 | TARGET | 0.74 | 40 | 1.5 | 1.2 | - |
| T_WIDE | enemy and the floor around | 3.1 BH | 90 | 55-100 | ENEMIES_CENTRE | 0.34 | 51 | 1.7 | 1.2 | - |
| T_HIGH | enemy group from above | 3.1 BH | 20 | 60 | ENEMIES_CENTRE | 0.34 | 51 | 3.4 | 1.2 | - |
| FAR_SIDE | the whole blast zone from the side | 8.6 BH | 90 | 55-120 | ENEMIES_CENTRE | 0.12 | 51 | 4.8 | 1.0 | - |
| FAR_LOW | figure high in the air, or a giant | 8.6 BH | 90 | 55-85 | ACTOR | 0.12 | 51 | 1.5 | 4.0 | 9% |

- **ACTOR** = the hero, **TARGET** = the enemy who is hit, **ENEMIES_CENTRE** = the middle of all enemies: who the camera looks at.
- `from_head` measures height from the hero's head and follows it, also when the hero rises. Other shots
  measure from the floor at the hero's **home** spot and do not follow a hero who moves, unless the row says so (below).
- The fighters stand about 11.5 m apart, so SIDE_WIDE shows both only if the hero has moved up close.

## Making her big

- **She is the subject of every shot she is in.** A speck beside a grand arena is a wasted shot.
- Tight close-up, forehead to collar: `FACE@160 | still, size=6.5 height=0.02 look_height=0.02`. Plain FACE shows head and shoulders.
- PAST_ENEMIES: she towers only if the `G` rows bring her close: 7 m forward (4.5 m before the enemies), 3.4 m high. Put
  something bright behind her, like a halo.
- Something grows or happens in her hands: it must be at least 6% of the picture's height, and never on the line
  between the camera and her face. From below: hold it at the waist, not at the chest.

- **A big thing falls on the enemies: cut to `FAR_SIDE@70 | still, size=0.2 look_height=2.6` while it hangs above them** and stay
  there through the hit and the shatter. Hero, thing, enemy and floor are all in one picture. In PAST_ENEMIES it is close to the
  camera, fills the screen and leaves it at the bottom.

## Where they sit in the picture

The two "on screen" fields do it. The one the camera looks at is put there: `left` and `right` = a bit past the third of the
picture, `top` and `bottom` the same way up and down. The other one stands where the yaw leaves him; `watch` tells you whether that fits
the card. `not seen` hides the body for the whole shot.

The owner turned down an earlier ultimate because of framing: he wanted the wide shot from behind, very
low, hero far left and enemies visible on the right. Every shot on the card must say where both sit.

## Camera moves

| Word | What it does |
|---|---|
| `still` | stands |
| `push` / `pull` | 15% closer, soft / away, quick then gliding |
| `orbit` | 25 degrees round the fighter (`turn=40` for another amount) |
| `rise` / `drop` | 1 m up / down |
| `travel` | goes from the shot before to this one without a cut. Only with `runs on` |

Words that may follow, in any order:

| Word | Meaning |
|---|---|
| `from_head` | height counts from her head and the camera rises with her. On a shot whose row in the table above does not say from_head, write `height=` and `look_height=` too, counted from the head (-0.3 = chest) |
| `follow` | keeps up with her body wherever it goes |
| `follow=R_hand` (or `L_hand hips body`, or a prop of the card like `follow=seal`) | keeps up with that part or thing |
| `look=seal` | the camera stays where it is and only turns to watch it |
| `slow_start` | starts slowly, ends fast: a crash toward something |
| `slow_end` | rushes off, then glides: reveals, pull-backs |
| `smooth`, `even` | soft at both ends, steady |
| `hold=20` | stands 20 frames before it moves |
| `stand=14` | arrives early and stands the last 14 frames: the small finish of a detail, the look at a whole world |
| `end=1.6 end_height=1.4` | with `push` or `pull`: the size and the camera's height at the end of the shot |
| `height= look_height= size= fov= yaw= tilt=` | another number than the table's. Only the card's writer uses these |

**Tilt** (fifth field): 0 for FACE and EYES. Up to 17 degrees anywhere else. 30 to 40 (with LENS_THRUST:
weapon at the lens, body on the diagonal) only if the owner's text asks for it.

## Cuts

A cut must jump two sizes or more on this ladder, or show exactly the same framing again.

EYES > FACE = HANDS = T_FACE > UPPER > HALF = LENS_THRUST = T_HALF > all FULL shots > all WIDE shots,
LOW_BEHIND, T_HIGH, PAST_ENEMIES > all FAR shots, CRANE

One exception: WIDE to FAR counts as two, because the picture grows 2.8 times.
