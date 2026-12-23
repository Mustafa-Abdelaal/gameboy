# F05 scripts

Scripts behind `../F05-cinematic-sync.md`. All of them only read the repo's files. Run each from the repo root
with `python3 -I docs/research/animation/results/F05-scripts/<script>`; the `.out` file next to each is its
output on 2026-12-23 (repo `main` at `d77c3d5`). `sync_check.py` needs `ffprobe` for sound lengths.

| Script | What it does |
|---|---|
| `sync_check.py [timeline ...]` | Puts a party ultimate on one clock and lists what can drift (hit-stop on a playing clip, effects on another clock, long sounds). |
| `clock_replay.py` | Replays Welt's ultimate's four clocks with Godot 4.8's timer rules at 30, 60, 144 Hz, short replay and skip. A model, not a Godot run. |
| `retime_history.py` | Counts how many cue numbers changed in each git version of `welt_ultimate.tres`. |
| `one_sheet.py [timeline]` | Prints a party ultimate's cues, effect entries and blows on one clock, by beat. |
| `hsr_tracks.py` | Counts track kinds in Star Rail's decoded ultimate timelines. |
| `resolve_sheet.py <sheet.json>` | The anchored sheet format: turns "beat+n" items into frames and refuses errors. Exit code 1 on errors. |
| `F05_WeltSheet.json` | Welt's ultimate written as an anchored sheet. |
| `retime_test.py <sheet.json>` | Cost of making one beat 42 frames longer: anchored sheet against today's files. |
