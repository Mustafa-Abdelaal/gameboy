# Body profiles

One small file per character that says how its skeleton is built (in metres, at rest),
plus a short list of named body types. The import step can use them so a move made on one
body fits another better (P17 of `docs/plans/character-pipeline.md`).

## How to measure

```
tools/anim/measure_bodies.sh                 # every pipeline/<id> character that has a model
tools/anim/measure_bodies.sh kiana sonic     # only these
tools/anim/measure_bodies.sh --dry-run       # print the table, write nothing
```

It loads the character's model scene headless, reads the rest pose and writes
`content/body_profiles/<id>.tres` (class `BodyProfile`, `game/content_types/body_profile.gd`).
Measure again after a model changes; the validator says so when a stored type no longer
matches the thresholds.

## What is in a profile

All lengths are in metres, at rest pose, in world space. The floor is the lowest point of
the mesh the feet carry (the sole), not the lowest bone.

| Field | What it is |
|---|---|
| `height` | floor to the highest point the Head bone carries (hats and hair tied to the head count) |
| `hips_height` | floor to the Hips bone |
| `hip_joint_height` | floor to the thigh joints (average of both) |
| `ankle_height` | floor to the ankle joints |
| `leg_length` | thigh + shin, averaged over both sides |
| `arm_length` | upper arm + forearm, averaged over both sides |
| `hand_length` | wrist to the farthest finger joint |
| `shoulder_width` | distance between the two upper-arm joints |
| `hip_width` | distance between the two thigh joints |
| `torso_length` | Hips to Neck |
| `head_height` | Neck to the top of the head |
| `body_type` | the type from `body_types.tres` (written by the measuring tool) |
| `floor_offset`, `floats` | how far the view lowers the model, see "Floor offset" |

## Floor offset

A character stands with its soles on the floor. `floor_offset` is how high the soles are above the
model scene's y = 0 in the first frame of the idle clip (negative: below). The battle view and the
workshop (both use `CombatantView`) lower the model by it. `floats = true` marks a body that hovers on
purpose (the silver fighter, `aml_minion03`): offset stays 0 and the check skips it.

```
tools/anim/measure_soles.sh               # table with the offsets applied (how it looks in battle)
tools/anim/measure_soles.sh --no-offset=1 # table of the models as their scenes place them
tools/anim/measure_soles.sh --write=1     # measure and store floor_offset in every profile
```

Run `--write=1` after a model or idle clip changes; `tools/validate_content.gd` fails when the soles
are more than 1 cm off.

Why they were off: Godot multiplies a clip's hips position by the skeleton's `motion_scale`. Some
clips already store real metres, so on Kiana (1.145), Raiden Mei (1.212), Kenshiro, Saber, Welt and
others the hips move by that factor. Alice, La Signora and Raiden Shogun are different: their model
already sits below the floor at rest.

**Known limit:** the error from `motion_scale` grows with hip height, and the offset is one number.
Standing poses land right; lying poses end too low (Kiana's and Raiden Mei's defeat). Fixing that
means correcting `motion_scale` or the hips tracks, not the offset.

## Body types

The thresholds live in `content/body_profiles/body_types.tres` (class `BodyTypes`, a list of
`BodyTypeRule`). The first rule that matches wins. The shares divide by `hips_height`, not by
`height`, because headwear makes `height` unreliable.

| Type | Rule (as of P17) | Why it matters for shared moves |
|---|---|---|
| `small` | hips below 0.7 m | everything is scaled down; reach and travel faults (Sonic) |
| `broad` | shoulder share (shoulders / hips height) 0.32 or more | arms meet the chest sooner; split two-hand grips (Gintoki, Kenshiro) |
| `standard` | shoulder share 0.26 or more | the Star Rail male skeleton most moves are made on |
| `slim` | everything else | narrow shoulders; arms cut across the body (Kiana, Saber) |

## Every character

| Character | Hips (m) | Hip joints (m) | Leg (m) | Arm (m) | Shoulders (m) | Shoulder share | Arm share | Height (m) | Type |
|---|---|---|---|---|---|---|---|---|---|
| alice | 1.050 | 1.050 | 0.912 | 0.470 | 0.229 | 0.218 | 0.448 | 1.956 | slim |
| aml_minion02 | 1.046 | 1.046 | 0.948 | 0.487 | 0.315 | 0.301 | 0.466 | 2.032 | standard |
| aml_minion03 | 1.046 | 1.046 | 0.948 | 0.487 | 0.315 | 0.301 | 0.466 | 1.865 | standard |
| archer | 1.046 | 1.046 | 0.948 | 0.487 | 0.315 | 0.301 | 0.466 | 1.829 | standard |
| gintoki | 1.045 | 0.952 | 0.861 | 0.486 | 0.352 | 0.337 | 0.465 | 1.824 | broad |
| kenshiro | 1.069 | 1.048 | 0.943 | 0.457 | 0.394 | 0.368 | 0.428 | 1.800 | broad |
| kiana | 1.226 | 1.187 | 1.103 | 0.483 | 0.253 | 0.206 | 0.394 | 1.943 | slim |
| lasignora | 1.087 | 1.087 | 0.940 | 0.495 | 0.229 | 0.210 | 0.455 | 2.047 | slim |
| mydei | 1.046 | 1.046 | 0.948 | 0.487 | 0.315 | 0.301 | 0.466 | 1.834 | standard |
| raiden_mei | 1.212 | 1.181 | 1.088 | 0.433 | 0.225 | 0.186 | 0.357 | 1.816 | slim |
| raiden_shogun | 1.019 | 1.018 | 0.868 | 0.436 | 0.229 | 0.224 | 0.428 | 1.779 | slim |
| saber | 0.944 | 0.945 | 0.832 | 0.419 | 0.197 | 0.209 | 0.443 | 1.603 | slim |
| sonic | 0.437 | 0.438 | 0.299 | 0.209 | 0.145 | 0.331 | 0.478 | 0.931 | small |
| welt | 1.045 | 1.045 | 0.948 | 0.487 | 0.315 | 0.301 | 0.467 | 1.818 | standard |

Welt, Archer, Mydei and both AML minions share one Star Rail skeleton, so their numbers match.
The exact values are in each `.tres`.

## Which body types a clip suits

One place: `content/body_profiles/clip_suits.tres` (class `ClipSuits`). Chosen over the
per-character `clips.json` / manifest files so marks for every character sit in one file
and the validator can check them against the type list.

- Key: `"<character the clip was made on>/<clip name>"`, for example `"welt/Welt_heavy"`.
- Value: the body type ids it suits, for example `["standard", "broad"]`.
- No entry means the clip suits only the type of the character it was made on.
- It starts empty; add marks as moves get tried on other bodies.

## Using profiles when importing

Off by default; nothing changes for an import without the flag.

```
tools/anim/import_clip.sh kiana file.glb --use-profile                 # source measured from the file
tools/anim/import_clip.sh kiana file.glb --use-profile --source-profile welt   # source from welt.tres
```

With `--use-profile`:

1. **Hips travel**: the up/down and forward movement of the hips is scaled by the ratio of
   hip-joint heights (ours / the file's), and measured from our own rest hips height. Before,
   it was scaled by hips-over-lowest-ankle, which hats, shoes and rig quirks skewed.
2. **Arms and shoulders**: each hand's place relative to the shoulders is scaled to our body
   (sideways by shoulder-plus-arm reach, up and forward by arm length), turned with our chest,
   and the arm is solved to reach it (two-bone, keeping the elbow's bend side and the
   arm's twist). The hand keeps its own turn. The log prints how far hands moved.
3. If `--source-profile` is not given, the source skeleton is measured from the file on the
   spot (the same measuring code).

The arm-in-body fix (clearance) still runs after this unless `--no-clearance` is given.
`--fit-body` does all of the above and then fixes feet, two-handed grips and hands in the body
with capped IK instead of the old clearance: `docs/pipeline/fit-body.md`.

## Proof (scratch copies only)

The P16 combinations (`docs/pipeline/shared-moves-faults.md`), each imported twice into
scratch libraries under `reports/p17/libs/` (git-ignored), once as before and once with
`--use-profile`, then measured with the motion meter (`docs/pipeline/motion-meter.md`).
Scripts: `reports/p17/compare.sh` (imports) and `reports/p17/meter.sh` (meter). No committed
library was touched.

**Raw, without the arm-in-body fix (`--no-clearance`)**: shows what the profile change itself does.

| Move on body | Arm depth inside body (m) before / after | Hips travel (m) before / after | Two-hand gap, closest (m) before / after | Faults before / after |
|---|---|---|---|---|
| Welt heavy on Kiana | 0.486 / 0.466 | 0.86 / 0.81 | 0.45 / 0.47 | 2 / 2 |
| Welt basic on Kiana | 0.471 / 0.445 | 0.63 / 0.60 | 0.47 / 0.43 | 1 / 1 |
| Welt heavy on Gintoki | 0.000 / 0.002 | 0.66 / 0.59 | 0.53 / 0.51 | 1 / 1 |
| Welt heavy on Sonic | 0.055 / 0.052 | 0.08 / 0.11 | 0.22 / 0.22 | 2 / 2 |
| Saber basic on Gintoki | 0.123 / 0.178 | 0.00 / 0.00 | 0.14 / 0.06 | 3 / 3 |
| Saber heavy on Gintoki | 0.025 / 0.051 | 0.92 / 0.81 | 0.15 / 0.10 | 3 / 3 |
| Saber heavy on Sonic | 0.310 / 0.424 | 0.12 / 0.16 | 0.01 / 0.04 | 3 / 3 |
| Saber basic on Sonic | 0.173 / 0.152 | 0.00 / 0.00 | 0.05 / 0.03 | 2 / 2 |

**With the arm-in-body fix (the normal import)**: arm depth before / after, faults before / after.
Welt heavy on Kiana 0.001 / 0.004, 1 / 1. Saber heavy on Gintoki 0.021 / 0.002, 3 / 2.
Saber basic on Gintoki 0.017 / 0.086, 2 / 3. Saber heavy on Sonic 0.333 / 0.303, 3 / 3.
Saber basic on Sonic 0.225 / 0.214, 2 / 2. The rest are unchanged.

What this says, honestly:

- **Hips travel now follows the body.** Welt's heavy travels 0.65 m on Welt. On Gintoki
  (hip joints 0.91 of Welt's) it now travels 0.59 m, which is what the ratio predicts; before
  it was 0.66. On Kiana it drops from 0.86 to 0.81 m.
- **Arm depth improves a little for Welt moves on slim Kiana** (0.49 to 0.47, 0.47 to 0.45),
  not enough to drop the fault; the arm-in-body fix still does the real work there.
- **Saber's two-hand grip comes closer on Gintoki** (0.15 to 0.10 m on heavy, 0.14 to 0.06 m
  on basic; on Saber herself it is 0.02 m), because the hands are now placed for Gintoki's
  wider shoulders and longer arms.
- **It makes some arm depth worse**: Saber moves on Gintoki and Saber heavy on Sonic push the
  arms deeper into the body (0.31 to 0.42 m raw on Sonic). Scaling hand positions by reach
  ignores that a broad chest or Sonic's big head takes up the space the hands move into.
  This is why `--use-profile` stays off by default.

## Limits

- `height` and `head_height` include hats and hair on the head (Alice, La Signora, Kiana,
  the tall AML minion). Types do not use height for this reason.
- Foot sliding is not addressed here, and the arm fit only moves hands toward a scaled
  target; it does not hold a two-hand grip together. Both are `--fit-body` (`docs/pipeline/fit-body.md`).
- The thresholds were picked to match the 14 bodies we have; a new body near a border
  (shoulder share around 0.26 or 0.32) may need a look.
