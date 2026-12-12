# Authoring animations

One animation = one small JSON file (a "recipe"). A script turns the recipe into a Godot
animation for any humanoid model. You never write keyframe code and you never do rotation math.

## What a recipe is

A recipe lists, for each body part ("channel"), a few key poses over time. Rotations are
written as degrees in the character's own directions, not in the bone's private axes, so the
same recipe fits every humanoid. The builder converts them for the model it is given.

Files:
- `tools/anim/recipes/<Name>.json` the recipes (Idle, Hit, Defeat, Slash, Shoot, HeavySlash,
  HeavyHeadshot, Victory, Block)
- `tools/anim/stances/<name>.json` a resting pose recipes start from (`stance_relaxed`)
- `tools/anim/bonemaps/*.json` bone-name tables for rigs that do not use humanoid names (UE names)
- `tools/anim/pose_lib.gd` the shared math. Do not re-derive it elsewhere.

## Schema

```json
{
  "name": "Slash",
  "length": 0.9,
  "loop": false,
  "hold_end": false,
  "interp": "cubic",
  "side": "right",
  "base": "stance_relaxed",
  "mirror": false,
  "keys": {
    "Hips_pos":   [[0.0, 0, 0, 0], [0.3, 0, -0.05, 0.04]],
    "Spine":      [[0.0, 0, 0, 0], [0.3, 5, -20, 0]],
    "R_UpperArm": [[0.3, -30, 40, -112]],
    "R_curl":     [[0.3, 1.0]]
  }
}
```

- `length` seconds. `loop` true means the end must match the start (Idle).
- `hold_end` true means the last key stays (Defeat, Victory, Block). Otherwise the pose returns to the base.
- `interp`: `cubic` (smooth, default), `linear`, or `smooth` (extra-dense linear).
- `side`: which hand the clip was written for (`right`, `left`, `none`).
- `mirror` true flips the whole clip left/right. `--mirror-variants` on the build also saves `<Name>_Mirror`.
- `base`: stance the pose starts from. At t=0 and t=length every channel is implicitly back at base unless `hold_end`.
- `keys`: channel -> list of `[time, x, y, z]` (degrees). Exceptions: `Hips_pos` and `L_FootPos`/`R_FootPos` are meters (scaled to the model's size); `L_curl`/`R_curl` are `[time, 0..1]` finger curl.

Channels: `Hips_pos`, `Hips`, `Spine`, `Chest`, `UpperChest`, `Neck`, `Head`, and for `L_` and `R_`:
`Shoulder`, `UpperArm`, `LowerArm`, `Hand`, `Foot` (absolute world rotation), `Toes`, `curl`, `FootPos` (leg IK, ankle offset).
Legs are solved by IK from the foot position, so use FootPos for steps and kicks, not leg rotations.
Required bones in a model: Hips, Spine, Head, and both sides' upper/lower arm, hand, upper/lower leg, foot. Chest, neck, shoulders, toes and fingers are optional.

## Axis cheat sheet (model space, from real tests)

Model space: x = character's left (+) / right (-), y = up, z = forward. Rotation order is z, then y, then x.

- Arms rest 37 deg below horizontal. Left upper arm: `z=0` is that rest, negative z lowers (base z-54 is arms straight down), positive z raises (about +127 is straight up). The right arm is the mirror image, so its z signs are flipped.
- On a hanging arm, x negative swings the arm forward, x positive swings back. y sweeps the arm around the vertical (y +/-88 points it forward).
- Lower arm: x negative bends the elbow, forearm goes forward/up (x-60 is forearm up).
- Spine, Chest, Neck, Head: x positive leans forward, x negative leans back or looks up; y twists (negative = turn right); z tilts sideways.
- Hips_pos: y negative = crouch, z positive = forward (meters).
- FootPos: z negative = foot behind, x positive = left foot outward (meters).
- Foot: toes out/in is y.

## Mirroring

Left/right swap flips the sign of y and z on rotations and x on positions. Write a right-handed Slash once, set `"mirror": true` (or build `_Mirror` variants) for the left-handed one. Weapons are not part of recipes, so any weapon works.

## Workflow (max 3 rounds)

1. Write or edit `tools/anim/recipes/<Name>.json`.
2. Build: `tools/godot.sh headless --script res://tools/anim/build_library.gd -- --model res://assets/characters/kiana_model.tscn --out res://assets/characters/kiana_rigged_std_anims.res [--recipes Slash,Hit] [--library-name custom] [--mirror-variants]`
3. Check numbers: `tools/godot.sh headless --script res://tools/anim/qa_library.gd -- --model <scene> --lib <library.res>` (FAIL = fix, WARN = look).
4. See it: `tools/anim/sheet.sh <model_scene> <library.res> <Clip> <out.png> [frames=8] [views=front,side]` (needs a display; views: front, side, sideL, back, three).
5. Look at the PNG, adjust the numbers, repeat. Stop after 3 rounds and report what is still off.

## Craft tips

- Anticipation: a small move the opposite way before the main move. Then the hit, then a settle.
- Leading with the hips and spine makes arm swings feel heavy. Start the twist in Hips, then Spine, then arm.
- Few keys beat many. 3 to 6 per channel; cubic smooths between them.
- Keep the head on target: counter-rotate Head a little against Spine twists.
- Fast attacks 0.3 to 0.9 s; ends should return to the idle stance so clips chain.
- QA WARN on foot sink under about 0.05 m is normally fine for crouches.

## Worked example 1: a Cheer (victory hop)

Goal: crouch, spring up, both fists up, hold. Keys:
`Hips_pos [[0.2,0,-0.1,0],[0.5,0,0.08,0]]`, `Spine [[0.2,15,0,0],[0.5,-8,0,0]]`,
`L_UpperArm [[0.5,-10,0,112]]`, `R_UpperArm [[0.5,-10,0,-112]]`, `L_curl`/`R_curl [[0.5,1]]`, `hold_end true`.
Build, run QA, render `Cheer` with the sheet, look, and adjust.

## Worked example 2: a Dodge (lean away)

Goal: quick sidestep and return. `Hips_pos [[0.15,0.15,-0.04,0],[0.4,0,0,0]]`, `Spine [[0.15,0,0,-15],[0.4,0,0,0]]`,
`Head [[0.15,0,0,8]]`, `L_FootPos [[0.15,0.12,0,0]]`. No hold_end, so it returns to idle. Length 0.4.

Existing recipes (Victory, Block, Slash) are the best reference for style. Known weak spot: Block's arms flare out in the front view; tune its UpperArm y/z if you want a tighter guard.
