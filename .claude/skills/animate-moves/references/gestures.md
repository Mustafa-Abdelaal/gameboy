# Gestures by hand: flick, boop, point, wave

Opened by step 3, only for a beat done with a hand or finger while the body stays put. A whole attack
is never made this way: a few hand-written joints look like a standing doll waving one arm.

A recipe is a JSON file. Each line under `"keys"` is one body part. A **key** is
`[seconds, x, y, z, "ease"]`: a pose in degrees at one time. The **ease** word says how the body arrives
there: `in` slow then fast (strike), `out` fast then slow (follow), `inout` soft (everything else).

## The trick that makes it smooth

Do not write the gather or the way home. Start the recipe **already in the gathered pose**, end it in the
held pose, and let the join file blend in and out. The blend is the raise and the settle.

- `blend` of the idle part before it = frames of the `gather` row / 60.
- `blend` of the recipe part = frames of the `settle` row / 60, at most 0.6. The rest of the settle is
  the last idle part's `to`.
- `"hold_end": true` in the recipe, so it ends in the held pose.

## Block 1: finger flick (right hand)

Passed the recipe checker; not yet built or watched (untested). Beats: wait 0 to 0.10 s, flick
0.10 to 0.17, follow to 0.30, hold to 0.52. The body moves 1 to 4 degrees, so she looks lazy, not frozen.

```json
{"name": "<Name>_hand", "length": 0.52, "loop": false, "hold_end": true,
 "interp": "eased", "side": "right", "base": "stance_relaxed",
 "keys": {
  "Hips_pos":   [[0, -0.03, -0.02, -0.01], [0.10, -0.03, -0.021, -0.01, "inout"], [0.17, -0.03, -0.02, 0, "in"], [0.52, -0.03, -0.02, 0, "inout"]],
  "Spine":      [[0, -3, -4, 0], [0.10, -3.5, -4, 0, "inout"], [0.17, 0, 1, 0, "in"], [0.52, 1, 1, 0, "inout"]],
  "Chest":      [[0, -3, -4, 0], [0.10, -3.5, -4, 0, "inout"], [0.17, 0, 2, 0, "in"], [0.52, 1, 2, 0, "inout"]],
  "Head":       [[0, 2, 4, 12], [0.10, 2, 4, 13, "inout"], [0.17, 0, -2, 12, "in"], [0.52, 1, -2, 11, "inout"]],
  "R_UpperArm": [[0, -22, 20, 48], [0.10, -21, 20, 47, "inout"], [0.17, -27, 20, 47, "in"], [0.30, -34, 16, 43, "out"], [0.52, -35, 16, 43, "inout"]],
  "R_LowerArm": [[0, -125, 0, 0], [0.10, -127, 0, 0, "inout"], [0.17, -112, 0, 0, "in"], [0.30, -106, 0, 0, "out"], [0.52, -105, 0, 0, "inout"]],
  "R_Hand":     [[0, -10, 0, 0], [0.10, -12, 0, 0, "inout"], [0.17, 25, 0, 0, "in"], [0.30, 12, 0, 0, "out"], [0.52, 10, 0, 0, "inout"]],
  "R_curl":     [[0, 0.7], [0.10, 0.7], [0.17, 0.05, "in"], [0.52, 0.1, "inout"]],
  "L_curl":     [[0, 0.3], [0.52, 0.3]]
 }}
```

The join file for it: idle part, recipe part, idle part. See [worked-example](worked-example.md).

## Change block 1 into another gesture

Change only the lines named here. All are untested.

| The form says | Change |
|---|---|
| boop, poke, gentle push | `R_LowerArm` x at 0.17: `-95`; at 0.30 and 0.52: `-93`. `R_Hand` x at 0.17: `10`. `R_curl`: `0.6` in all keys |
| point | as boop |
| finger snap | `R_curl` at 0.17: `0.3`; `R_Hand` x at 0.17: `5` |
| open palm, "stop", casting push | arm as boop; `R_curl` 0.6 at 0, 0.4 at 0.17, 0.1 at 0.52; `R_Hand` x at 0.17: `-35` |
| left hand instead | swap every `R_` and `L_`; flip the sign of every y and z, and of x in `Hips_pos` |

Another gesture (a wave, shading the eyes): no block yet. Report "gesture missing: <words>".

## Fit the times to the form

The seconds in block 1 are: wait end, strike end, follow end, hold end. Replace them with yours. Time 0
is the first frame of the `wait` row; seconds = (frame - that frame) / 60. Change a time in **every**
line that has it, and `length` to the last one.

## Limits today

- In these blocks the hand has one number, `curl`: 0 open, 1 fist. So a flick looks like the whole hand
  springing open. Write this in the report. If `plan` wrote the hands by itself, finger by finger, keep
  what it wrote.
- The checker warns "strike too slow" and "no wind-up" for a flick. Expected: only the wrist moves, and
  the wind-up is in the blend. If they come as `FIX` lines, stop and report.
- To bring a hand to a spot (a sword grip, a sheath) use `HandPos`, not angles: [weapons](weapons.md).
