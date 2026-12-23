# F06 scripts: reading timing off a video

Standard Python 3 with `opencv-python-headless`, `numpy`, and for two scripts `scenedetect` and `mediapipe`
(`python3 -m venv v && v/bin/pip install opencv-python-headless numpy scenedetect mediapipe`; on Linux MediaPipe also
needs `libegl1`). `ffmpeg` and `ffprobe` must be on the path. Run Python with `-I`.

| Script | What it does |
|---|---|
| `strip.sh video centre out.jpg` | 5 frames (centre-2..centre+2) side by side with their frame numbers, to look at |
| `cut_finder.py video [CUT] [RETURN]` | Shot changes, impact/flash frames and possible dissolves (labels; "look" = check with `strip.sh`) |
| `flow_split.py video out.tsv [hud_bottom_px] [hud_top_px]` | Per frame: camera move (shift, zoom %, turn) and character motion with the camera taken out, brightness |
| `beats.py flow.tsv --scale S --start F [--still --fast --flash]` | Beat list from `flow_split.py`: still/move/fast runs, camera runs, flashes, in game frames at 60 |
| `motion_curve.py video out.tsv` | Plain whole-frame change per frame (camera and character mixed; shown in the report as what NOT to use) |
| `pose_track.py model.task video out.tsv overlay_dir [frames]` | MediaPipe Pose on every frame (`POSE_IMAGE=1` for no tracking), overlays for listed frames |
| `pose_quality.py`, `pose_windows.py`, `pose_compare.py` | Health checks of a pose track (upside-down torso, left/right swaps), per window |
| `pair_diff.py a.mp4 b.mp4` | Where two renders of the same move differ (used to find the planted fault) |
| `make_cut_test.py`, `make_camera_test.py` | Build the two test videos with a known answer from `tools/motion_test/` clips |
| `sd_test.py video` | Runs five PySceneDetect detectors at their defaults |

`test-output/` holds every result the report quotes (beat lists, cut lists, camera truth and estimate, pose health).
The test videos are not stored; rebuild them with the two `make_*` scripts.
