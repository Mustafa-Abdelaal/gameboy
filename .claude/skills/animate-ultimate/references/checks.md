# Every check, with its limit

Opened by steps 2, 5, 6 and 11. Run from the repo root. `R` = `docs/research/animation/results`.
"To build" = do it by eye or by hand and write "by hand" in the report. An `X` row on the card excuses a line.

## On the card (step 2)

| Check | Limit | How |
|---|---|---|
| normal rows | no FAIL line | script exists: `tools/anim/check_form.py` (command in step 2) |
| S rows without a hole | each starts where the one before ends; first and last = the A rows' | to build |
| total length | 300 to 480 frames, freeze included | script exists: same as row one (it warns) |
| number of shots | 4 to 8 | to build |
| shot length | 30 to 200 frames; inserts 5 to 21 | to build |
| yaw | 0 to 180 | to build |
| cut size | two steps on the ladder in [shots](shots.md), or same framing; `runs on` is not a cut | to build |
| camera still | 40% of the time or more | to build |
| moving shots in a row | 2 at most | to build |
| main hit | exactly one L4, at frame 0 | to build |
| unbroken picture | 48 frames or more around frame 0, no cut inside | to build |
| after the hit | 90 frames or more; last shot still | to build |
| flash or drawing | one of them, once | to build |
| slow motion | one stretch before the hit | to build |
| tilt | up to 17 degrees; up to 40 with the owner's words | to build |
| B rows | every named file exists | `ls <file>` |

## On the built files (steps 5 and 6)

| Check | Limit | How |
|---|---|---|
| camera file | see below | script exists: `python3 -I $R/F02-scripts/lint_camera.py <file>` |
| all game data | no error | script exists: `tools/godot.sh headless --script res://tools/validate_content.gd` |
| sounds and effects against the hit | no line about a sound off its frame | script exists: `python3 -I $R/F05-scripts/sync_check.py <id>_ultimate` |
| body clip | PASS | script exists: `tools/anim/move.sh <id> try <Name> --moment ultimate` |

What `lint_camera.py` says: C1 shot under 30 frames; C2 field of view outside 9.5 to 78; C3 tilt over 17;
C4 cut too small; C5 line crossed; C6 close-up with a wide lens. Allowed: **C4 with `angle 0 deg, size x1.00`
at a `runs on` row** (it is no cut), and `eye` lines (check by hand). Anything else is a fail.

## On captured frames (step 11)

| Check | Limit | How |
|---|---|---|
| nothing broken | the seven questions (six in step 6, one in step 11) | `tools/move_frames.sh`, by eye |
| body hidden by effects | 30% at most, unless 6 frames or less | script exists: `tools/check_pose_cover.sh <id> ultimate` (4 minutes) |
| what fired when | every cue within 1 game frame (1/30 s) of the card | script exists: `tools/godot.sh headless --fixed-fps 30 res://tools/measure_ultimate.tscn -- --hero=<id> > pipeline/<id>/work/ult_log.txt` |
| flashes | 3 or fewer in 60 frames, 20 frames apart | script exists: `python3 -I $R/F04-scripts/flash_check_frames.py <folder>`; needs 60 pictures a second, our capture makes 30: **capture to build** |
| red | no full-screen strong red (red share of a pixel's colour under 0.8) | same script |
| one effect alone: blown to white | 25% of its pixels at most | script exists: `python3 -I $R/G03-scripts/fx_score.py <frames> --bg <picture without it>`; **the capture without it is to build** |
| same: pale | 55% at most | same |
| same: crisp edges | 35% or more | same |
| same: strongest moment | in the first 35% of its life | same |
| hero where the card says | left, middle or right third | to build |
| arena clean afterwards | last picture = a picture from before the move | to build |
| whole project | all green | script exists: `tools/verify.sh`: 11 to 14 minutes; the coordinator runs it once per batch, not you |
