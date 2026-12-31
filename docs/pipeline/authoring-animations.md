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
- `pipeline/<id>/recipes/<Name>.json` one character's own recipes (optional folder). Loaded on top
  of the shared ones when the model is in `assets/characters/<id>/`, so `--recipes all` includes
  them; on the same name the character's recipe wins. Other characters are not affected. Ready-made
  starting points: `.claude/skills/animate-moves/templates/`.
- `tools/anim/stances/<name>.json` a resting pose recipes start from (`stance_relaxed`)
- `tools/anim/bonemaps/*.json` bone-name tables for rigs that do not use humanoid names (UE names)
- `tools/anim/pose_lib.gd` and `tools/anim/hand_ik.gd` the shared math. Do not re-derive it elsewhere.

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
- `interp`: `cubic` (smooth, default), `linear`, `smooth` (extra-dense linear), or `eased` (see "Easing" below).
- `side`: which hand the clip was written for (`right`, `left`, `none`).
- `mirror` true flips the whole clip left/right. `--mirror-variants` on the build also saves `<Name>_Mirror`.
- `base`: stance the pose starts from. At t=0 and t=length every channel is implicitly back at base unless `hold_end`.
- `keys`: channel -> list of `[time, x, y, z]` (degrees). Exceptions: `Hips_pos` and `L_FootPos`/`R_FootPos` are meters (scaled to the model's size); `L_curl`/`R_curl` are `[time, 0..1]` finger curl.

Channels: `Hips_pos`, `Hips`, `Spine`, `Chest`, `UpperChest`, `Neck`, `Head`, and for `L_` and `R_`:
`Shoulder`, `UpperArm`, `LowerArm`, `Hand`, `Foot` (absolute world rotation), `Toes`, `curl`, `FootPos` (leg IK, ankle offset).
Hands can be placed the same way: `R_HandPos`, `L_HandPos`, `R_Blade`, `L_Blade` (see "Placing the hands").
Legs are solved by IK from the foot position, so use FootPos for steps and kicks, not leg rotations.
Required bones in a model: Hips, Spine, Head, and both sides' upper/lower arm, hand, upper/lower leg, foot. Chest, neck, shoulders, toes and fingers are optional.

## Placing the hands (easier than arm angles)

Instead of guessing shoulder and elbow angles, say **where the hand goes**; the builder works out
the arm. Say **where the blade points**; the builder turns the wrist. Use these whenever a hand has
to be at a particular spot (a hilt, the face, a guard).

| Channel | Key | Meaning |
|---|---|---|
| `R_HandPos`, `L_HandPos` | `[time, "anchor", x, y, z, ease?]` | the middle of the fist (where it grips), at anchor + offset |
| `R_Blade`, `L_Blade` | `[time, x, y, z, ease?]` | the way the held weapon points, from grip to tip |
| any of the four | `[time, "free", ease?]` | this arm goes back to its angle channels |

Offsets are metres in the character's own directions (x = its left, so **its right is negative
x**; y = up; z = forward), scaled to its size. Blade directions use the same three: `[0,0,1]`
forward, `[-1,0,0]` straight to its right, `[0,1,0]` up. Blade length does not matter.

Anchors are spots that move with the body:

| Anchor | Where it is (at zero offset) | Moves with |
|---|---|---|
| `chest` | just in front of the breastbone | chest |
| `front` | a forearm ahead of the lower chest | chest |
| `head` | just in front of the face | head |
| `hip_l` | just in front of the left hip, where a sword hilt sits | hips |
| `hip_r` | the same on the right | hips |
| `over_r_shoulder` | above the right shoulder | chest |
| `over_l_shoulder` | above the left shoulder | chest |
| `low_front` | at hip height, ahead of the belly | hips |

- The anchor can be left out of a key and set once: `"anchors": {"R_HandPos": "front"}` (default `chest`).
- The elbow bends the natural way by itself. To force it: `"elbows": {"R_HandPos": [-1, 0, 0]}` (the way the elbow sticks out).
- Between two hand keys the hand swings in an arc round the shoulder, bent forward where it would
  cross the head or torso. Before the first key and
  after the last, the arm eases from and back to its angle pose (`hold_end` keeps the last key).
- Never put `UpperArm` or `LowerArm` angles on an arm for the same time as its `HandPos`; the
  position wins. `Shoulder` and `curl` still work. `Hand` angles work until a `Blade` key takes over.
- The wrist bends at most 70 degrees. The build prints `WARNING ... wrist clamped` or `... out of
  reach`. Fix a clamp by moving the hand (a fist pointing forward holds a blade sideways or up
  easily, but not along its own forearm). Fix "out of reach" by moving the target closer or turning
  the Spine toward it.
- The blade also swings round the body where a clear way exists. Asked to point the opposite way, it
  goes over the top; add a key in the middle to choose another way.
- The builder picks the elbow and wrist for the whole clip at once (`tools/anim/arm_path.gd`), so
  they never flip, whatever you ask. A request the arm cannot meet comes out as a near miss with a
  warning. A "very fast move" from the QA script then means the keys are too close together.
- Body clearance leaves hand-placed arms where you put them, so look at the strip for an arm cutting
  through the chest. Reaching across the body, turn `Spine` and the `Shoulder` toward the target.
- "Where the fist holds" and "which way the blade points" come from the character's `weapons.json`
  (its first weapon); without one, the palm and a forward-pointing blade are assumed.

**Worked example A: the right hand grabs the hilt at the left hip** (Gintoki, numbers tested: the
fist lands on the wooden sword's grip, and the sword is in the hand from 0.6 s with no visible jump).

```json
"keys": {
  "Spine":      [[0.35, 10, 24, 0, "out"], [0.6, 10, 24, 0]],
  "R_Shoulder": [[0.35, 0, 22, 5, "out"], [0.6, 0, 22, 5]],
  "R_curl":     [[0.3, 1.0]],
  "R_HandPos":  [[0.35, "hip_l", 0.03, -0.045, 0.05, "out"], [0.6, "hip_l", 0.03, -0.045, 0.05]],
  "R_Blade":    [[0.35, 0.035, -0.43, -0.9, "out"], [0.6, 0.035, -0.43, -0.9]]
},
"weapons": {"bokuto": [[0.0, "hip"], [0.6, "right_hand"]]}
```

The `R_Blade` direction is the `tip` of the sword's `hip` place in `weapons.json`, which is what
makes the change from hip to hand invisible.

**Worked example B: the blade held straight out to the right.** The hand is in front of the right
side of the chest with the forearm pointing forward, and the blade points to the right.

```json
"keys": {
  "R_curl":    [[0.2, 1.0]],
  "R_HandPos": [[0.3, "chest", -0.3, -0.12, 0.2, "out"], [0.9, "chest", -0.3, -0.12, 0.2]],
  "R_Blade":   [[0.3, -1, 0, 0, "out"], [0.9, -1, 0, 0]]
}
```

## Easing (holds, snaps, overshoot)

A "key" is one pose at one time. "Easing" means how the speed changes on the way from one key to
the next. You can name an ease as one extra word at the end of a key: `[time, x, y, z, "snap"]`,
or `[time, value, "snap"]` for finger curl. It shapes the move that **arrives** at that key.

| Ease | What it does | Use for |
|---|---|---|
| `linear` | same speed all the way | mechanical motion |
| `in` | slow start, fast end | the strike |
| `out` | fast start, slow end | settling down |
| `inout` | slow, fast, slow (the default in an eased recipe) | normal moves |
| `snap` | very fast, then creeps in; most of the way in the first quarter of the time | impacts, sudden poses |
| `over` | goes about 10 percent past the target and comes back ("overshoot") | bouncy, lively stops |
| `hold` | does not move, then jumps on this key's time | freezes and instant pose changes |

A recipe is "eased" as soon as one key has an ease word, or with `"interp": "eased"`. Then:

- keys without a word use `inout`;
- two identical keys in a row stay perfectly still (a true hold). In the default `cubic` mode they
  drift, because the curve is also shaped by the keys on either side;
- the clip is "baked" (worked out ahead of time and stored) 60 times per second with straight lines
  in between, so what is calculated is what plays.

Recipes with no ease words build exactly as before. Body clearance (below) can still add a small,
gradual turn to the arms on top.

Example: wind up, freeze, strike with a little overshoot, settle.

```json
"R_UpperArm": [
  [0.20, -20, 30, -60, "out"],
  [0.35, -20, 30, -60],
  [0.45, -40, 70, -10, "over"],
  [0.80, 0, 0, -54, "out"]
]
```

The arm eases into the wind-up, stays frozen from 0.20 to 0.35 seconds, whips to the strike and
passes it slightly, then settles.

## Motion (in-between movement made by code, only when a move asks)

Without it, every joint goes from one key pose to the next at the same time. A move that asks for "motion" gets:
a pose that is only passed through is not stopped at; a pose he rests on is eased into and out of; the body moves in
order (hips, then chest, shoulder, elbow, wrist, the head a few frames late); a fast stop swings a little past its
pose and settles; a wrist typed as arm angles travels on a curve round the shoulder, not on a straight line.

**How a move asks.** A move that does not ask is built exactly as before (`tests/unit/animation/test_motion_unchanged.gd`).

- A recipe: add `"motion": true`. Leave out `"interp"` and the old ease words where you want the new in-betweens.
- A joined move (`.move.json`): add `"motion": true` next to `"parts"`. The changes between its parts then start in
  body order. The recipe named in `"over"` asks for itself, in its own file.
- A hero's own script: `Motion.load_data()`, then `Motion.eval(keys, t - Motion.delay(m, "Head", t, length), m, PoseLib.ease_amount)`.
- Other numbers for one move only: `"motion": {"order_frames": {"Head": 8}, "hand_curves": false}`.
- **A blow (punch, kick, swing): write `"motion": {"on_time": "LowerArm"}`.** The part named in `on_time` keeps the typed times. With the
  usual `"Chest"` the fist lands 4 frames (0.07 s) after the hit time you typed; with `"LowerArm"` the body leads and the fist is on time.
  Write the part with no `R_` or `L_` in front: an unknown name is refused, and the checker warns about an attack left on `"Chest"`.
- **Two joined-move cases ignore "motion" without any message:** a move made of one single whole clip (there is no change between parts),
  and a change between two parts that stand on the same footprints where one of them borrowed its legs (`"legs"`).

**One word on a key** says how the change INTO that key feels: `[0.9, 0, 88, 0, "heavy"]`.

| Word | What it does | Use for |
|---|---|---|
| (none) | slow out of a rest, slow into a rest, straight through a pose that is only passed | most keys |
| `snap` | leaves at once, arrives fast, swings about 10 percent past and settles in 3 frames | a head turn, a flick |
| `drift` | fast first, then floats in and stops softly | winding back, settling down |
| `heavy` | starts slowly, lands at full speed, a small deep swing past, settles slowly | the blow of a heavy hit |

`drift` and `heavy` are refused on hands placed by position and on blades (`R_HandPos`, `L_HandPos`, `R_Blade`, `L_Blade`); the old
words work there. For a recipe with "motion" the recipe checker skips its speed, sudden-jump, wind-up and hold checks, and says so.

The old words (`linear`, `in`, `out`, `inout`, `over`, `hold`) keep their old shape. Every number (the frames each
body part is late, how far a swing goes past, what counts as fast) is in `tools/anim/motion.json`: change it there,
never in a script. To see what it does to a recipe, `tools/anim/motion_demo.gd` builds it twice (old way, new way)
into one library; make a sheet of each with `tools/anim/sheet.sh`.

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

## Body clearance

A character with a wide skirt or dress, or narrow shoulders, easily ends up with arms and hands
inside the body: a recipe written for a slim figure puts the hand where the skirt is. Body
clearance (`tools/anim/body_clearance.gd`) fixes this while the clip is baked, so it costs nothing
in the game.

- **The outer layer.** From the model's own mesh in its rest pose it takes every vertex that belongs
  to the body, the skirt or the legs (not arms, hands, hair, head, wings, weapons or things hanging far
  behind) and stores the body's outline in 5 cm high slices around the hips-to-head line. Each slice
  follows the bone it is skinned to (hips, spine, chest, legs), so the layer bends with the body.
- **Big heads.** When the head is much bigger than a human one (Sonic: the head, from the neck up, is
  0.83 of the hips height; human characters are 0.24 to 0.37), the head and neck join the layer and
  move with the head. Only the forearm, wrist and knuckles are kept out of it (a big head sits right
  over the shoulders, so the upper arm always touches it). Hands in front of the face, outside the
  head, are fine. This switches on by itself above 0.5 (`HEAD_BIG_RATIO`); normal heads stay out, as
  before. The build log's `body layer:` line says which it chose.
- **The test.** At 30 frames a second it checks five points per arm: the middle of the upper arm,
  the elbow, the middle of the forearm, the wrist and the knuckles. A point counts only when it is
  *inside* the layer (each point allows for the arm's thickness), so a hand held in front of the
  belly or resting on the hip is left alone.
- **The fix.** A point that is inside is pushed out by turning the upper arm at the shoulder (and,
  for big turns, the forearm at the elbow). The turns fade in and out over 0.15 s so nothing pops,
  and only the upper-arm and forearm keys change.
- **When it runs.** On every path that bakes clips for a character: `build_library.gd` (recipes,
  `pipeline.sh anims`), `import_clip.sh` (imported clips, and the stock clips of `pipeline.sh stock`)
  and `import_vmd.sh` (dances, `pipeline.sh shared`). Turn it off with `--no-clearance`. Every clip
  prints a `clearance` line with how many frames had an arm inside before and after. `qa_library.gd`
  warns `arm inside body: N of M frames` for any clip that still has it ("in head" marks the head).
- **After changing it.** `pipeline.sh stock <id>` and `pipeline.sh shared <id>` notice a changed
  `body_clearance.gd` and bake those clips again. Recipe clips need `pipeline.sh anims <id>` (or
  `build_library.gd` straight, which leaves the model scene alone).
- **Limits.** The push is capped, so a very deep pose can keep a frame or two inside (the QA line
  says which). Arms against each other, and the arm against a normal-size head or the chest in
  front, are not checked. The tuning numbers are at the top of `body_clearance.gd`.

## Weapons built into a model (props)

Some models arrive with their weapons as part of the body mesh (Gintoki: swords stuck to his
wrists). `pipeline/<id>/weapons.json` turns them into props that clips can put at the hip or in
either hand. The file says which meshes to hide, which meshes make each weapon, where the fist
holds it, and where it sits in each place (metres and directions in the character's own axes, arms
as in the model's rest pose).

After editing that file run `tools/anim/weapons.sh <id>`. It writes the prop meshes, puts their
nodes into the model scene (`pipeline.sh model` and `anims` keep them), and adds default prop
tracks to clips that have none.

A recipe places them with a `weapons` block, `[time, place, metres the blade is slid out]`:

```json
"weapons": {
  "bokuto": [[0.0, "hip"], [0.23, "right_hand"]],
  "katana": [[0.0, "hip"], [0.3, "hip", 0.07], [0.45, "right_hand"]]
}
```

- Places: `hip`, `right_hand`, `left_hand`, `none` (not shown). A place change is instant.
- The slide is only used at the hip. It moves smoothly from one key to the next (no eases), and a
  key without a number means 0. The katana's sheath always stays at the hip.
- Every clip of such a character keys every prop at time 0 (default: all at the hip), so a new clip
  never inherits a drawn sword. `build_library.gd`, `import_clip.sh` (also stock clips and dances)
  and `join_clips.gd` add this by themselves. A joined clip loses its parts' own weapon keys.
- After changing a clip's `weapons` block, rebuild that clip. `weapons.sh` only fills in missing
  tracks, so it never overwrites them.
- Curl the hand that holds a weapon (`R_curl` / `L_curl` 1.0). `sheet.sh` shows the props.

## Our move against the game's own clip (elbows included)

For a move built from a game's clip, don't judge it by eye alone. This prints, at matching moments, the angles of elbows, knees,
head and trunk and the places of head, elbows, hands and feet in our clip and in the source clip, biggest difference first:

    tools/heavy.sh tools/anim/clip_diff.sh archer Archer_Heavy_Shot <folder>/Avatar_Archer_00_Ani_Skill02_C01.anim --time 0-0.35=0-0.35

- The source is a clip name of the hero (`imported/Ani_Skill02`) or a raw exported `.anim` that is not imported yet (converted in
  `.godot/clip_diff/` and deleted again; no game file is written).
- `--time A-B=C-D[,...]` matches our seconds A to B with the source's C to D (for a cut or retimed move). `--json out.json` keeps the numbers.
- Elbow and knee: 180 = straight. Places are from the hips, along the way the hips face, in percent of body height, so where the
  hero stands does not matter; how far he is turned is its own row, "body facing".
- A clip against itself gives zero. Test of the maths: `python3 tools/anim/_test/test_clip_diff.py`.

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
