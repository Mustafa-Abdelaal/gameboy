# F02 scripts

Scripts for [`../F02-cinematic-camera.md`](../F02-cinematic-camera.md). Python 3, no extra packages. They only read
`.tres` text (Star Rail's baked ultimate cameras and our camera moves) and run nothing from it. Run from the repo root.

| Script | What it does | Example |
|---|---|---|
| `shots.py` | Measures every shot of a baked camera track (T1). `--json` saves the table | `python3 -I docs/research/animation/results/F02-scripts/shots.py content/presentation/camera/tracks/saber_ultimate.tres` |
| `cuts.py` | What changes across each cut; speed shape per shot (T1) | same arguments |
| `ease_fit.py` | Which of our eases best copies each shot's travel (T3) | same arguments |
| `face_lens.py` | Face distortion at each field of view (T2) | no arguments |
| `lint_camera.py` | Checks rules C1 to C6 on tracks and moves (T4); exit code 1 if a rule breaks | `python3 -I .../lint_camera.py content/presentation/camera/moves/*.tres` |
| `shotlist_to_move.py` | Turns a shot list (JSON) into a `CameraMove` `.tres` (T5) | `python3 -I .../shotlist_to_move.py example_sword_ult.json out.tres` |

`example_sword_ult.json` and `example_sword_ult.tres` are the report's worked example (not used by the game).
`shots.json` is T1's output for Archer, Mydei and Saber.
