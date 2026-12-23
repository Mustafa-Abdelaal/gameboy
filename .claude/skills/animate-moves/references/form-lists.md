# The move form: rows and allowed words

Shared by `describe-move` (fills the form) and `animate-moves` (builds from it). The checker,
`tools/anim/check_form.py`, is the judge: if it and this page disagree, the checker is right.
Real filled forms: `pipeline/alice/forms/` and `docs/animation/examples/`.

## Reading the numbers

- 60 frames are one second. **Frame 0 is the main contact** (the hit, or the buff reaching the ally).
- `-32>-26` means from frame -32 to frame -26. Before the hit is minus.
- The short freeze on impact is not on this clock. The game adds it.
- The owner writes 30 frames a second. To convert: double his frame, subtract twice his contact
  frame, and after the hit also subtract the freeze.
- The game's timeline counts 30 a second: form frame divided by 2.

## Rows

The form is one fenced block that starts with ` ```form `. First these lines, all needed: `MOVE HERO
KIND TARGET SENTENCE FEEL REFERENCE MUST_READ_AS MUST_NOT WEAPON COLOUR`. `MUST_READ_AS` has at most 3
points, split by `;`.

| Row | Fields, split by a vertical bar | Needed |
|---|---|---|
| `A` hero's body | frames, verb, lead, way, stance, lean, feet, speed, pose sentence, source clip | always |
| `E` other body | frames, verb, sentence | always |
| `C` contact | frame, what touches, where, kind, gap in metres, level, freeze (`-` = the level's own), effect, sound | always |
| `G` places | frame, hero x, enemy x, enemy height, hero height, in metres | always |
| `F` face | frames, expression, eyes on, head | if a face is seen |
| `H` hands | frames, right, left | bare hands, casters |
| `P` prop | frames, name, state, place or path, size, note | if there is one |
| `V` effect | frames, shelf name and picks, colour role, place, size | one or more |
| `M` camera | frames, shot, move, amount, what must be in frame | at most 4 |
| `W` surroundings | frames, what changes, note | rare |
| `T` time | frames, speed, note | slow motion only |
| `D` loose parts | frames, part (hair, coat), what it does | one or more |

Effect names come from [effects](effects.md), section 3. **An enemy that dodges, flies, falls or gets
launched**, and a hero who leaves the ground: pick a name such as `V_LEAN` or `H_LAUNCH_HIGH` from
[two-bodies](two-bodies.md). It starts the row's sentence, and the row's verbs and frames come from there.

## Lists

- **KIND**, whole length: `basic` 1.5 to 3 s; `light`, `heavy`, `followup` 2 to 4 s; `ultimate` 5 to 8 s
  (not for animate-moves). Guidelines: the checker only warns.
- **Lead**: R_hand, L_hand, both_hands, R_finger, L_finger, R_foot, L_foot, blade, body, head, none.
- **Way**: forward, back, up, down, left, right, up_forward, down_forward, left_forward, right_forward,
  none. Left and right are always the **character's own**.
- **Stance**: upright, bent, deep, kneel, air, lying. **Lean**: back, none, slight, lean, deep, flat.
- **Feet**: planted, step_L, step_R, run, slide, off_floor, hidden.
- **Face**: neutral, half_smile, wide_smile, grin, focused, cold, angry, pain, surprised.
  **Eyes on**: target, hand, prop, ally, up, down, camera, closed.
- **Hands**: relaxed, open, claw, fist, grip, point, flick, pinch, cup, flat.
- **Prop states**: appear, grow, rattle, spin, held, fly, open, hover, lock, burst, fade.
  **Places and paths**: R_hand, L_hand, between_hands, straight, low_arc, high_arc, above_target,
  around_target, on_target, floor, behind_hero.
- **Shots**: neutral, hand, shoulder, low_wide, wide, target, face, behind, high.
  **Camera moves**: still, push, pull, follow, whip, orbit, cut, return, shake.
- **Contact kinds**: `hit`, `miss`, `give` (a buff arrives), `release` (the thing leaves the hand).
  **Where**: head, chin, chest, waist, legs, floor, body.
- **Level**: none, L1 light, L2 heavy, L3 finisher, L4 last hit of an ultimate.

## Hero verbs: allowed frames and the speed word each needs

| Verb | Frames | Speed | Verb | Frames | Speed |
|---|---|---|---|---|---|
| ready | 6-60 | any | hold | 10-60 | drift |
| draw | 6-30 | any | gesture | 12-60 | any |
| gather | 8-40 | build or ease | rise | 8-30 | rise |
| wait | 6-30 | drift | air | 4-60 | any |
| cast | 12-60 | any | hover | 12-200 | drift or ease |
| run | 16-90 | even | fall | 8-40 | fall |
| step | 10-24 | any | land | 3-12 | any |
| pounce | 6-20 | even | sheathe | 16-60 | any |
| vanish | 2-10 | even | settle | 20-60 | ease |
| strike | 3-8 | burst | home | 20-60 | ease |
| toss | 6-14 | burst or ease | follow | 6-16 | brake |

All speed words: build, burst, brake, drift, ease, even, rise, fall, freeze.

## Other body: allowed frames

- **Enemy**: stand 1-400, unaware 6-60, notice 6-30, brace 6-40, sway 8-24, duck 8-24, hop_back 11-24,
  jolt 4-30, stagger 30-90, skid 8-30, launch 12-32, hang 4-24, fly 14-40, tumble 10-40, lie 10-400,
  recover 16-70, dissolve 20-60.
- **Ally**: stand, notice, receive 8-40, power_up 20-80.

## Rules the checker applies

1. `A` rows touch end to start, with no gap. `E` rows too. Both lanes start and end together.
2. The main `hit` or `give` is at frame 0.
3. A `hit` has a gap of 0.05 m or less, and an enemy reaction row (jolt, stagger, skid, launch, fly,
   tumble) starts on that frame. Before the first hit the enemy never reacts.
4. A `miss` has a gap of 0.08 to 0.25 m and level `none`. The dodge starts 3 to 14 frames before it.
5. A `give` needs `receive` or `power_up` starting on that frame.
6. A `release` needs a `P` row with state `fly` starting on that frame. The hit of a thrown thing needs
   that `fly` row to end on it.
7. The lead of the strike row is the thing that touches in the `C` row.
8. Hero and enemy travel at most 0.30 m a frame, and 0.45 in `launch`, `fly` and `tumble` rows. The hero never travels on `planted` feet.
9. No `wait` between `gather` and `strike`: a warning. Add one.
