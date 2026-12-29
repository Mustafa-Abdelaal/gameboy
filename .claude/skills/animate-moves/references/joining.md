# Joining pieces of clips

The join file is `pipeline/<id>/recipes/<Name>.move.json`.

## What a part can hold

| Field | What it does |
|---|---|
| `clip` | `imported/<clip>`, `custom/<kept move>`, or the name of a recipe of this character |
| `from`, `to` | play only this piece, in seconds of that clip |
| `speed` | 1.2 = a bit faster, 0.5 = half speed |
| `blend` | seconds of smooth change into the NEXT part; 0.15 if left out |
| `swap` | `true` when a sword is taken out or put away in that blend |
| `hold` | freezes the last moment. Do not add it: use a slow part (below). `"drift": true` with it keeps the pose moving slowly |
| `legs` | recipe parts only: the idle clip whose footprints she keeps; the knees bend when the hips move. `plan` writes it |
| `floor` | the clip is a step: the lower foot stays on the floor, so she steps and does not hop. `plan` writes it |
| `wave` | the hand waves in the blend after this part. `plan` writes it |
| `arms` | a recipe such as `Arms_Back` holds the arms while the clip moves the legs. `plan` writes it. "arms back" in a leap row takes `Arms_Back`, "sword low" in a `run` or `step` row takes `Arms_SwordLow` (only the sword arm) |
| `weapons` | where each weapon is in this part. `plan` writes it from the `WEAPON` line |
| `at_home` | the clip walks or jumps away by itself; it is kept over the hero's spot, because the form's path moves him. `plan` writes it |

A run is a loop: `plan` cuts it to whole steps, so the same clip may stand there twice. Leave its `speed`.

For the whole move: `"loop": true` (idles only), `"hold_end": true` (defeat only).
`"over": "<recipe>"`: a hand-keyed recipe laid on top of the finished move, for breath and a slow shift of weight in
moves made of real clips. Its times are seconds of the finished move. It may only have keys for `Hips_pos`, `Hips`,
`Spine`, `Chest`, `UpperChest`, `Neck` and `Head`. Only what it changes from its own first key counts, and the feet stay put.
Let it end close to its first key, or the way into the idle jumps. Example: `Alice_Ultimate_StorybookRewrite_breath`.
It cannot move an arm or slide a foot. A script that could is in git (`git show b0a56861:pipeline/archer/heavy/overlay_clip.gd`).
Ask first whether the move is hard for this character: the owner turned down Archer's recoil and shaking ("exerting
himself way too much"). The file as it is now joins two real clips on a camera cut and only changes their pace; use
that one for a calm master. `measure.gd` beside it prints where hands, hips and feet are.

**The blend adds time.** A part lasts (`to` - `from`) / `speed`, and then its `blend` comes on top.
Move length = all parts + all blends except the last part's.

## Which blend

| Change | `blend` in seconds |
|---|---|
| idle into the first beat | 0.15 to 0.25; start with 0.2 |
| next piece of the **same** clip | 0 (up to 0.034 is fine if `plan` wrote it) |
| one attack into another attack | 0.08 to 0.15; start with 0.12 |
| last beat back to idle | 0.25 to 0.45; start with 0.4 |
| a gesture recipe back to idle | 0.6, or the whole settle row less 0.03 if that is shorter (32 frames: 0.5). `plan` writes it, leave it |
| a step into a gesture recipe | about 0.08, taken out of the step row, so the foot is down when that row ends. `plan` writes it |
| a snap on purpose (lightning cut) | 0.05 |
| idle into a gesture recipe | the length of the gather beat (0.03 less if the form has no `ready` row) |

If `try` reports a pop, raise the blend by 0.1. Between two moving pieces stop at 0.15: more makes both
look slow. Elsewhere stop at 0.6.

## Holding a pose without freezing

A living body is never perfectly still. Play a tiny piece of the clip slowly: it drifts 1 to 2 degrees.

1. Find the moment to hold, for example 0.95 s in the clip.
2. Seconds you need = frames of the `wait` or `hold` row / 60. Say 15 frames, so 0.25 s.
3. Piece of clip = seconds needed x 0.35. So 0.25 x 0.35 = 0.09 s.
4. The part runs from 0.86 to 0.95 with `"speed": 0.35`.

## One clip, four speeds

This is the normal shape of an attack: wind-up, wait, strike and way back come from one clip. The
numbers are one clip's; yours come from `plan`.

```json
{"parts": [
  {"clip": "imported/Shared_welt_idle", "to": 0.1, "blend": 0.2},
  {"clip": "imported/Ani_Skill01", "to": 0.85, "speed": 0.9, "blend": 0},
  {"clip": "imported/Ani_Skill01", "from": 0.856, "to": 0.95, "speed": 0.35, "blend": 0},
  {"clip": "imported/Ani_Skill01", "from": 0.967, "to": 1.25, "speed": 1.0, "blend": 0},
  {"clip": "imported/Ani_Skill01", "from": 1.272, "to": 2.0, "speed": 1.3, "blend": 0.4},
  {"clip": "imported/Shared_welt_idle", "to": 0.2}
]}
```

Next `from` = last `to` + `speed` / 60, using the next part's speed. That skips the repeated picture.

## Speed limits

- A game clip: 0.85 to 1.3. Its strike, and 6 frames each side, stay at 1.0. Too long? Shorten the
  wind-up or the way back.
- A recorded free clip (`Stock_`, `Mix_`): people move slower than game heroes. Wind-up 0.85 to 1.0; for
  the strike, use only 0.2 s before to 0.2 s after the contact time `find` prints, at speed 3
  (allowed 2.5 to 4, untested).
- `wait` and `hold`: 0.3 to 0.4.

## Where to cut

- Cut where the hands are slow: just before a wind-up, in a wait, or at the end of a hold.
- Never cut in the middle of a strike.
- The next piece should start in a similar pose. Far apart (hands more than 0.5 m away): put a slow
  piece of a stance clip in between.
- Use as few different clips as you can. Two per move is good; pieces from three heroes look like
  three people.
- The clip never carries the hero across the floor. Going there and back is the game's work.

## Vanishing

Hold the take-off pose for 6 frames or more, hide for 3 to 6, then show the end pose. `wire` hides
him: animate the two poses and join them with `"blend": 0.05`.
