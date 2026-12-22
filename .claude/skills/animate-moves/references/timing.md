# Timing: seconds for each kind of move

A recipe uses **seconds**. 60 frames = 1 second, so seconds = frames / 60.
(Wind-up = pull back before the strike. Burst = the fast part. Settle = slowing down and coming
back. Hold = staying still.)

## What real Star Rail clips do (measured; middle value, lowest-highest in brackets)

| Moment | Length | Strike starts at | Strike lasts | Settle | Hold | Upper arm, degrees a frame |
|---|---|---|---|---|---|---|
| basic | 2.7 s (2.0-3.7) | 0.48 s (0.13-2.1) | 8 frames (3-16) | 12 frames | 19 frames | 32 (10-80) |
| light | 3.5 s (2.2-4.2) | 0.22 s | 4 frames (1-37) | 10 frames | 3 frames | 35 (15-56) |
| heavy | 3.8 s (2.2-4.8) | 0.50 s | 3 frames (2-13) | 9 frames | 4 frames | 30 (11-61) |
| ultimate | 8.0 s | 4.8 s | 1 frame | - | 57 frames | camera work, not for this skill |
| light_hit | 1.6 s (1.0-2.2) | 0 | 4 frames (1-10) | 26 frames | 6 frames | 14 (5-89) |
| heavy_hit | 2.2 s (1.3-4.1) | 0 | 3 frames (1-15) | 10 frames | 32 frames | 26 |
| stagger_start | 1.8 s | 0 | 2 frames | 40 frames | - | - |
| stagger_loop | 2.5 s | loops, almost still | | | | |
| stagger_recover | 1.7 s | 0.4 s | slow | | | 3 (2-8) |
| revive | 1.5 s | 0.43 s | slow | | | 4 (3-6) |
| idle | 2.0 s (1.7-4.0) | loops, still | | | | 0 |
| defeat | 2.0 s (1.4-2.1) | - | 3 frames | - | 30 frames | hips end 0.6 m lower |
| victory | 2.0 s (1.7-2.3) | loops, still | | | | 0 |
| entrance | 1.5 s | - | slow | | | 4 |

## Key times to use for an attack (from the table above)

| Beat | Seconds from start | Ease on that key |
|---|---|---|
| Wind-up pose reached | 0.35 to 0.45 | `out` |
| Wind-up pose again (the wait) | 0.08 to 0.15 after | none or `out` |
| Strike pose | 0.05 to 0.12 after the wait | `in` or `snap` |
| Follow-through (a little further) | 0.08 after | `out` |
| Same pose again (the hold) | 0.3 (basic), 0.1 or more (light, heavy) after | `out` |
| Back to standing | at least 0.4 after the hold | `inout` |

Stronger move: a longer wait and a longer way back, **not** a slower strike.

## Hit reaction

| Beat | Seconds | Ease |
|---|---|---|
| Jolt pose | 0.07 (light), 0.09 (heavy) | `snap` |
| Still in that pose | 0.2 (light), 0.36 (heavy) | `out` |
| Back to standing | 0.75 (light), 1.7 (heavy) | `inout` |

## Ease words (they shape the move **arriving** at that key)

| Word | Does |
|---|---|
| `in` | starts slow, hits fast (strike) |
| `out` | starts fast, slows down (wind-up, landing) |
| `snap` | almost all the way at once (jolt) |
| `inout` | soft start and end (going home; the default) |
| `over` | goes a bit past, comes back (cheerful pose) |
| `linear` | same speed all the way (avoid) |
| `hold` | stays, then jumps (almost never) |

To hold a pose, write the **same numbers in two keys** and give the recipe at least one ease word
(without one, repeated keys drift a little).
