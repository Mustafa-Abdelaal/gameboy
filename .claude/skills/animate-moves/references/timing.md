# Timing: how long each beat lasts

Opened by `describe-move` to fill the frames of the `A` and `E` rows. animate-moves copies the form and
does not need this page. Frames are 60 a second.

## Attacks (from Star Rail clips; the way they are split into beats is our choice)

| Move | wind-up | wait | strike | contact at | hold | way home | whole move |
|---|---|---|---|---|---|---|---|
| basic, light | 16 | 6 | 4 | 26 | 15 | 26 | 80, plus any step in |
| heavy | 26 | 14 | 5 | 45 | 28 | 39 | 127 |
| finisher, last of a string | 34 | 21 | 5 | 60 | 36 to 40 | 40 | 158 |

- After the strike comes a `follow` of 7 (light), 9 (heavy) or 12 (finisher).
- In Star Rail basics the first hit lands 24 to 40 frames after the move starts.
- Stronger move = longer wait, longer hold, longer way home. **Never a slower strike.**
- The owner's lengths win: basic 1.5 to 3 s, light, heavy and follow-up 2 to 4 s. A character may break
  them on purpose.
- Vary the beats: the longest is at least 4 times the shortest.

## A string of blows (heavy, up to about four beats)

- Gaps of 12 to 24 frames between blows that land, never under 8. Misses: 28 or more apart, passing 0.08 to
  0.25 m away, so the dodge can finish.
- The last gap is 1.5 to 2 times the others, and the last blow is the biggest.
- One main hit: put it at frame 0. The others are smaller.

## Casting, throwing, shooting

| Move | Beats |
|---|---|
| small spell or throw | gather 12 to 24, wait 10 to 15, release 3 to 9, flight 9 to 12, hold 25 to 44, home 30 |
| big spell | the same with a wait of 30 to 80 |
| gun | raise until 26 to 29, shot at 30, kick for 2 |
| buff on an ally | gather 18 to 20, release at 28 to 38, hold to 75 to 90, end 110 to 125 (untested) |

## Hit reactions

| Reaction | Frames | Size |
|---|---|---|
| light | jolt done at 4, whole reaction 94 | hips back 0.07 m |
| heavy | jolt done at 5, still 22 to 32, whole reaction 130 | hips back 0.27 m |
| stagger | sag 35 to 60, then a loop of 150, then 100 to recover | chest rocks 5 to 7 degrees |
| defeat | 117 to 120, still from 96 | heroes end kneeling |

In a form, the reaction may end sooner: `jolt` 4 to 30, then `recover`.

## Freeze on impact (the game adds it)

L1 6 frames, L2 12, L3 20, L4 16.

## Ease words, for recipes

The ease word shapes the movement **arriving** at that key.

| Beat | Ease |
|---|---|
| wind-up | `out` |
| wait, hold, way home | `inout` |
| strike | `in` |
| follow-through | `out`; `over` for a cheerful bounce past |

`linear` looks like a machine. `hold` stays, then jumps. Use neither.

## The closing pose

Follow done, then 12 frames into the pose with the hips 0.10 to 0.15 m back, hold 24 with a drift of 0.5 to
1 degree, then home in 36 to 46. The head turns home 6 frames before the body.
