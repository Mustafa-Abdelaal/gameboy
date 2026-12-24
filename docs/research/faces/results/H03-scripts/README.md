# H03 scripts

| File | What it does |
|---|---|
| `example_thinks_then_sees.json` | The worked example of the report: an eye track a script can load |
| `recipes.json` | Shock, aiming, shy and menace as eye tracks |
| `check_gaze.py` | Checks an eye track against the limits. `python check_gaze.py track.json --rig alice --frames 0,46,120 --selftest`. No packages |
| `eye_gaze.gd` | Plays an eye track in the game. **Not yet run in Godot**; only its grammar was checked (`gdparse`) and the same arithmetic in Python |
| `add_star_shape.py` | Writes a copy of a `.glb` in which the eye light can shrink and grow (needs `numpy`, and `glb.py` beside it) |
| `recipe_check.py` | Repeats the arithmetic of `eye_gaze.gd` on Alice's model and prints how many millimetres the iris moves |
| `poses.png` | Test renders of Alice's eyes in eight eye poses, plus today's `surprised` |
| `example_strip.png` | The worked example at 14 frames |
| `measure/` | The scripts behind the measured numbers (paths inside them point at the machine they ran on: `/root/w/repo` is this repo, `/root/w/s` is this folder) |

`measure/`: `limits.py` and `combo.py` how far the iris may turn and grow; `lidfollow.py` and `shapes.py` how far each lid shape moves the lid; `render.py` + `sheet.py` the pictures (Blender as a Python package, `bpy`); `gaze.py`, `jumps.py`, `heads.py`, `srtracks.py` the eye movement in the Star Rail clips; `l2d.py`, `l2dpup.py`, `l2dgaze.py` the eye movement in Live2D's own sample motions (github.com/Live2D/CubismWebSamples, commit b7d5a30).
