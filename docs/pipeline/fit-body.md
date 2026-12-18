# Body fit at import (`--fit-body`)

When a move made for one body (say Welt's) is put on another (Gintoki, Kiana, Sonic), the feet
skate or float, a two-handed grip comes apart and hands sink into a broad chest or a big head.
`--fit-body` corrects that **while the clip is imported** and saves the corrected keys into the
clip, so nothing extra runs in the battle. It is slice P18 ("feet on the floor, hands in place")
of `docs/plans/character-pipeline.md`.

```
tools/anim/import_clip.sh gintoki reports/p16/src/welt_heavy.glb --fit-body
tools/anim/import_clip.sh gintoki file.glb --fit-body --source-profile welt
```

`--fit-body` turns on `--use-profile` (`docs/pipeline/body-profiles.md`: hips travel and hand
placement scaled to our body) and then runs three passes (`tools/anim/fit_body.gd`). It works on
`.glb`, `.gltf` and `.fbx` files; shared `.json` clips ignore it (the log says so, and the plain
arm clearance runs on them instead, as on any import without `--fit-body`). The log prints one line per pass
and side (lines starting `fit feet`, `fit grip`, `fit hands`).

## The three passes

1. **Feet.** A foot of the *source* clip is planted when its ankle is low (below `plant_height_m`
   above its rest height) and slow (below `plant_speed_mps`) for at least `plant_min_seconds`.
   On our body that foot is held where it touched down (plus the source's own slow creep, scaled
   by the hips travel ratio, so a source foot that stands still stands still on ours), and the leg
   is bent to reach it with two-bone IK (hip, knee, ankle; the knee keeps its bend side, the foot
   keeps its turn). The lock fades in and out over `foot_blend_seconds`. On every frame the
   ankle's height above the floor is the source's height scaled by the leg-length ratio and by the
   skeleton's motion scale (the same factor the hips get when played, see "Hips at the size they play"), so the
   feet stand on our floor. A low source foot moving faster than `drag_speed_mps` skates along the
   floor; it is lifted at least `drag_lift_m` into a small step instead. With `--no-root-motion` or
   `--in-place` the feet are not pinned (the hips no longer travel, pinned feet would drag); they
   still get the floor height. With `--loop` a planted stretch at the end of the clip and one at
   its start count as one (the foot stays where it is across the seam) and the fades, and the
   hands-out push fades, run across the seam too, so a looping idle has no foot pop when it restarts.
2. **Two-handed grip.** If the source's wrists are closer than `grip_gap_max_m` on at least
   `grip_min_share` of the frames, the clip is two-handed. On those frames (faded over
   `grip_blend_seconds`) the other hand is put at the source's offset from the main hand
   (`grip_main_side`), turned with our main hand and scaled by hand length, and the arm is solved
   with two-bone IK. The hand also takes the source's turn relative to the main hand.
3. **Hands out of the body.** The body's outer layer is the one `tools/anim/body_clearance.gd`
   builds from the mesh. When a point of the arm (upper arm, elbow, forearm, wrist, hand) is inside,
   the hand is pushed out along the layer's outward direction (at most `clear_max_push_arm_share`
   of the arm length) and the elbow is swung round the shoulder-to-wrist line (at most
   `clear_max_elbow_roll_deg`), then the arm is solved with two-bone IK. If the upper arm would
   turn more than `clear_max_arm_turn_deg` from where the clip put it, the whole correction is
   scaled back until it does not. Corrections fade in and out over `clear_blend_seconds`.
   `--no-clearance` skips this pass and the guard below.

After the three passes, a **guard** runs (when `guard_on`): the old clearance is run on the
fitted clip, so any frame where an arm is still inside gets pushed out. On a clip the capped pass
already cleared it changes nothing ("fit guard <clip>: arms clear after the fit"). If it had to
turn an arm more than `guard_warn_turn_deg`, the log prints a WARNING: look at that clip's strip.
This is how the fit can never leave hands deeper in the body than a plain import.

## Loose cloth is not body

Hands brushing a wide skirt or a coat tail are fine, so loose cloth is left out of the body
layer, both in the fit and in the motion meter's "inside" number (so before and after compare
the same thing). What counts as loose cloth (`tools/anim/body_exempt.gd`):
- the names listed for the character in `body_exempt` in `fit_limits.tres`. A name matches a bone,
  a mesh node or a material (`*` and `?` allowed, but only after at least 4 letters). Kiana's feathered skirt has no bones of its
  own (it is skinned to the hips and legs), so it is listed by its three materials;
- when `body_exempt_cloth` is on, the first bone of every chain in the character's
  `content/presentation/<id>_cloth.tres` (Saber's skirt, for example) and every bone under it.

The validator (`tools/validate_content.gd` with `FitLimits.validate()`) refuses a pattern that is
empty, starts with a wildcard in its first 4 letters, or matches a humanoid body bone name (the
`body_named` list in `fit_limits.tres`), the real body bones of that character's skeleton, or a
material listed for it in `body_named_materials` (Kiana's body materials). It does not check every
mesh node and material automatically; add a body material to `body_named_materials` when you add
a pattern for a new character.

The import log prints `fit body: left out of the body (loose cloth): ...` with the vertex count.

## Hips at the size they play

Godot multiplies a clip's hips keys by the skeleton's `motion_scale` when it plays (Sonic's is
about 0.44). The fit and the old clearance now read the hips at that played size; before, the old
clearance measured Sonic's arms about 5 cm away from where they really were. The importer still
writes the hips keys unscaled (unchanged, older behaviour), so Sonic's played hips travel is 0.44
times the written keys.

## The numbers

All in `content/clip_marks/fit_limits.tres` (class `FitLimits`, `game/content_types/fit_limits.gd`,
checked by `tools/validate_content.gd`). Each field is explained in the class file.

Order on a two-handed clip: hands-out for the main hand, then the grip, then hands-out for the
other hand on the frames where it is not holding the grip.

## Proof run (2026-12-18, second round)

Welt's moves imported onto a tall body (Kiana, hips 1.23 m, slim with a wide skirt), a medium
broad body (Gintoki, hips 1.05 m) and a short body (Sonic, hips 0.44 m). "Before" is a plain
import (old clearance on), "after" is `--fit-body`. Slide is the motion meter's worst grounded
foot speed (fault only above 2.0 m/s for 0.1 s); inside is the deepest arm point in the body,
loose cloth left out on both sides.

| Move on body | slide before / after (m/s) | inside before / after (m) | meter faults before / after |
|---|---|---|---|
| basic on Gintoki | 3.49 (fault) / 1.10 | 0.008 / 0.000 | 1 / 0 |
| heavy on Gintoki | 7.91 (spike) / 1.48 | 0.000 / 0.000 | 1 / 1 (source head jump) |
| ult on Gintoki | 1.98 / 1.63 | 0.008 / 0.007 | 0 / 0 |
| basic on Sonic | 1.05 / 0.49 | 0.006 / 0.000 | 0 / 0 |
| heavy on Sonic | 1.93 / 0.53 | 0.008 / 0.004 | 1 / 1 (source head jump) |
| ult on Sonic | 0.53 / 0.37 | 0.009 / 0.009 | 0 / 0 |
| basic on Kiana | 0.00 / 0.00 | 0.002 / 0.003 | 0 / 0 |
| heavy on Kiana | 0.00 / 0.00 | 0.000 / 0.007 | 1 / 1 (source head jump) |
| ult on Kiana | 0.00 / 0.00 | 0.000 / 0.000 | 0 / 0 |

Saber's two-handed moves (grip proof, first round): the other wrist ends within 0.008 m of the
source's grip offset (0.009 to 0.087 m before). Foot slide on Saber heavy and ult on Gintoki drops
from 24.8 and 6.7 m/s to 3.8 and 0.14.

What still fails:
- Welt heavy's head turns 69 degrees in one frame in the source itself; no fit touches it.
- Gintoki heavy's worst foot speed is 1.48 m/s (first round 1.29) now that the feet follow the
  hips at their played size; one frame has the right foot 1.3 cm out of the leg's reach. Under
  the 2.0 m/s fault line.

## Checking a result

Import into a scratch library (`--model ... --out-lib res://reports/<x>/lib.res --no-record`),
then measure it with the motion meter (`docs/pipeline/motion-meter.md`) and look at a contact
sheet (`tools/anim/sheet.sh`). Tests of the maths: `tests/unit/tools/test_fit_body.gd`.
