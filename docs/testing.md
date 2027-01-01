# Testing

One command runs every automated check: `tools/verify.sh`, run in the main folder only (a work folder runs chosen test files). It must end
with `RESULT: PASSED`.

## Four levels

1. **Static checks** (automatic, in verify.sh): headless import of the project, then
   `tools/check_scripts.gd` loads every `.gd` and `.tscn` under `game/`, `tests/`, `tools/` and
   `content/`. Catches parse errors and broken scene references. `tools/validate_content.gd`
   checks the data in `content/` (ids, required skills, stats, skins, encounters; the checks are in
   `game/content/content_validator.gd`). `tools/check_magic_numbers.sh` fails if the code in `game/combat`,
   `content_types`, `battle`, `run` or `meta` contains gameplay numbers (see the `content-authoring` skill).
2. **Logic tests** (automatic): GdUnit4 tests of plain classes, such as the combat rules.
   Fast, no rendering. This is where most tests should be.
3. **Scene and integration tests** (automatic): GdUnit4 tests that load a scene and check its
   nodes, or use GdUnit4's scene runner. Note: in headless mode Godot does not deliver input
   events, so tests that click UI may not work headless.
4. **Visual checks**: `tools/screenshot.sh` saves a PNG of a scene. The `visual-qa` agent looks at
   stills (one pass, reduced size) for BROKEN things only: T-pose, missing material, overlap,
   cut-off text, nothing on screen. It cannot judge timing, hit-stop, easing or sound sync. The
   owner judges feel by playing.

**Passing tests don't prove it looks right.** A scene can load cleanly and still have a
character off screen or text overlapping. Visual changes need one visual-qa still check.

## Writing tests
- Files go in `tests/`, named `test_*.gd`, and `extends GdUnitTestSuite`.
- Test methods are named `test_*`. Use `auto_free()` on nodes you create.
- Example: `tests/unit/test_smoke.gd`. Scene example: `tests/integration/test_battle_scene.gd`
  loads the battle, sets `autoplay_actions` and a large `autoplay_time_scale`, and waits for
  the `battle_finished` signal; it plays a whole battle in about a second, headless. Combat tests are in `tests/unit/combat/`; they build
  their own data with `tests/helpers/combat_fixtures.gd` so shipped balance changes don't break them.
- Run one file: `tools/test.sh res://tests/unit/test_smoke.gd`.
- Run several files or folders in one call: `tools/test.sh res://tests/unit/test_smoke.gd res://tests/integration/test_battle_hud.gd`.
  Prefer this over one call per file: Godot loads the whole game once instead of once per file, and you stand in line once.
  Measured 31 Dec 2026 on three files: 30 seconds together, 60 seconds as three calls, and no more memory than one file.
  A failure in one file does not stop the others. A name that doesn't exist stops the call before it starts (exit code 2).
  A Linux path inside the project is turned into a `res://` path (Godot's name for a path inside the project). If zero tests ran, the call
  fails (exit code 3).
- **Quick run:** `tools/test.sh --fast` runs every test file except those in `tools/test_slow.txt`, in one Godot process;
  `VERIFY_TIER=fast tools/verify.sh` is the full check with this list as its test step. It does not replace the full run.
  The list names the slow files, not the quick ones, so that a new test is never left out just because nobody listed it.
- Balance simulator (headless, not in verify.sh): `tools/balance_sim.sh --mode=endless|run --runs=N --seed=S [--difficulty=short] [--max-waves=30]` plays many bot battles and prints win/wave stats.

## Running the tests in parts

`tools/test.sh` with no argument (main folder only) runs the test files in up to 4 Godot processes at the same time
(`tools/test_parallel.py`). With folders or files (one or several) it runs one process. On this PC on 23 Dec
2026 a full run took 7 to 9 minutes in 2 parts, against 14 in one process. After adding a new
`class_name`, run `tools/godot.sh import` first (`tools/verify.sh` does).

- **Number of parts:** as many as the free memory holds (WSL keeps 3000 MB, Windows 1500 MB),
  at least 1. A split that needs no more memory than one process would is always allowed.
  `TEST_PARTS=2 tools/test.sh` forces it. `tools/test_parallel.py --dry-run` shows
  the parts without starting Godot.
- **Kept apart:** each part has its own report folder and its own `user://` folder (the game's
  private data folder; it starts as a copy of yours, so tests never write to your real saves).
- **Run alone, after the parts:** the two files that rewrite a committed file while they run
  (the `SOLO` list in the script). A new test that does this must be added there.
- **Nothing goes missing:** the run fails if any test file or `test_*` function on disk has no
  result, or if a part crashes or passes its time limit.
- Times and the memory one part needs are measured on each run and saved in
  `reports/parallel/timings.json`, next to each part's `godot.log`.

## Taking turns with heavy programs

Several Claude sessions share this PC, and Godot and Blender use a lot of memory. Start every heavy
command through `tools/heavy.sh <command...>`. It waits until the command fits in memory and lets the
job that has waited longest go first. `tools/heavy.sh --who` lists what runs now. Exit code 75 means
"still busy, try again later". The header of the script lists its settings.

- **Exit code 76 means "stopped to save the PC".** A watchdog (`tools/heavy_watch.sh`, started by itself) looks at
  the memory every 2 seconds. When Linux is nearly out, it stops the newest heavy job. Try that job again
  later, alone. What it did is in `~/.cache/gameboy-watchdog.log`.
- **Exit code 77 means "refused".** A full check (`tools/verify.sh`, `tools/test.sh` with no path or with
  the whole `res://tests` folder, or `tools/test_parallel.py`) may not start from a helper's work
  folder (`~/gameboy-work/...`): it needs most of the PC's memory. The coordinator runs it in the main folder. Trying again does not help.
- **The guard's own tests:** `python3 tools/_test/test_heavy.py` (about 2 minutes). They use a waiting line of their own and never start Godot.
- **A big job that waits long holds the others back for 5 minutes at a stretch, no longer.** A job that has waited 8 minutes for Linux
  memory goes before every younger one. The clock is cut into turns of 5 minutes: in one turn younger jobs wait for it, in the next one
  whatever fits may start past it, and so on. The big job keeps its place. Why it still starts one day: see `FAIR` and `HOLD` in the script.
- **What each job really used** is in `~/.cache/gameboy-heavy-peaks.tsv`. Correct the numbers in
  `tools/heavy.sh` from there. The last three columns say when a job asked for its turn, how many seconds it waited,
  and what the command was (older lines end before that).
  Windows jobs have no peak there (a dash): only Linux memory is measured.
- **While a big game runs on Windows** (names in `tools/heavy_games.txt`) only Linux jobs that ask 2800 MB or less start, one at a time:
  one test file, the content check or the Linux Blender. Several test files in one call, imports and scripts of your own wait.
- **What each kind of job asks for** (set on 31 December 2026 from measured peaks). It starts when this much and 1000 MB more is free.
  The numbers are at the top of `tools/heavy.sh`; `tools/heavy.sh --plan <command>` says what a command would ask.

| Job | Asks, on the Linux Godot |
|---|---|
| One test file | 2400 MB |
| Several test files or folders in one call | 3100 MB |
| Content check (`validate_content.gd`) | 2800 MB |
| Import | 2500 MB |
| Full check, or all tests | 5500 MB (Windows Godot: 7000 MB of Windows memory) |
| Linux Blender | 1700 MB (Windows Blender: 2000 MB in both memories) |
| Sheet of stills (`tools/anim/sheet.sh`), face sheet, film on the processor | 4200 MB |
| Film on the graphics card | 2100 MB of Windows memory |
| Anything else, such as your own script | 3000 MB |

## Why GdUnit4 (and its version)
GdUnit4 6.2.3, the newest release, officially lists Godot up to 4.7.1. It was tried on
Godot 4.8-stable on 11 Dec 2026: tests ran headless, a failing test gave exit code 100 and
a test file with a parse error gave exit code 105. So it works; if a 4.8 problem shows up,
upgrade to the next GdUnit4 release that lists 4.8.

GdUnit4 exit codes: 0 pass, 100 test failures, 101 warnings (orphan nodes or flaky tests,
treated as failure), 105 script errors in tests.

## Visual capture (no window on the desktop)

Agents look at the game with screenshots and contact sheets. Both run the Linux Godot 4.8 in a
virtual display (`xvfb-run`, 1920x1080), so nothing appears on the owner's Windows desktop and no
window steals keyboard focus. Rendering is the normal Forward+ renderer on mesa's software Vulkan
(lavapipe): same look as the real game, just slow. That is the **software route** (the processor draws). Films use the **graphics-card
route** instead ("Filming with the graphics card" below), and a film now refuses to start on the software route.

### Film size: small for review rounds, full for the owner

A **film** is a recording of many pictures; a **still** is one screenshot.

- **Small:** put `FILM_SIZE=small` in front of the command. The film is 960x540, the `move_video` scripts record 30 pictures a second, and
  anti-aliasing (the smoothing of jagged edges) is 2x instead of 4x. The move keeps its timing, only fewer pictures are saved. Use it for
  every film that only the video judge (`tools/watch_film.sh`) or an "is anything broken" check looks at. Stills are not touched.
  Example: `FILM_SIZE=small HEAVY_WAIT=3000 tools/heavy.sh tools/move_video.sh /abs/a.avi archer heavy 1.0 8 --enemy=aml_minion02`
- **Full (leave it out):** the final film for the owner in `reports/morning/`, and any check that reads small on-screen text (health bars
  and buttons, subtitles, cut-off text).

| Command | What it does | Time |
|---|---|---|
| `tools/screenshot.sh <out.png> [res://scene.tscn] [frames] [--autoplay=<n>]` | One 1920x1080 PNG. Same command twice gives a byte-identical file (fixed 30 fps, `--seed=1`, nothing drawn until the last 3 frames; add `--skipdraw=0` to draw every frame) | about 11 s with `CAPTURE_MIRROR=keep`, 15 s with the refresh (first run ever 1 min: it builds the copy) |
| `tools/capture_clip.sh <sheet.png> [action] [cells]` | Plays the battle by itself, records action number `action` from the moment it starts until it ends (cap 180 game frames, 30 per second), saves ONE grid PNG of `cells` numbered frames (default 16, 4 wide, 1920x1080). Prints which game frame and second each number is | about 30 s |
| `tools/move_strip.sh <out.png> [hero] [move] [game_frames]` | One move (rehearsal: a hero against the training dummy) as ONE PNG of 12 numbered frames spread over `game_frames` (default 180), 4 wide; prints the game frame and second of each number. Example `tools/move_strip.sh /tmp/s.png saber heavy 120` | about 20 s |
| `tools/move_video.sh <out.avi> [hero] [move] [slow=0.25] [seconds=12]` | One move filmed with Godot's own movie writer: an AVI (MJPEG, 30 pictures a second) and a small MP4 beside it. `--enemy=<id>` puts a real enemy there instead of the training dummy, `--boss=<move>` films a boss's move; both film 60 pictures a second (`--fps=30` for 30; 30 with `FILM_SIZE=small`). See "Films of a move" below | minutes |
| `tools/capture_clip_script.sh <script.gd> [args]` | Runs your own film script (extends SceneTree) on the graphics card; start it through `tools/heavy.sh`. Never wrap `capture_run` yourself: that is the software route, which now refuses films | 1 to 2 min |
| `tools/capture_clip_script.sh tools/capture/menu_film.gd --scene=<res://menu.tscn> --out=<abs folder> --keys=40:right,70:tab --shots=60:hero --frames=120` | Films a menu while it presses the keys for you (frame:key), and saves single pictures. `--film=1` keeps every frame, `CAPTURE_RES=1280x720` in front of the command sets the window. Start it through `tools/heavy.sh` | about 65 s |
| `tools/move_frames.sh <out_dir> [hero] [move] [game_frames] [step]` | Same move as full-size numbered PNGs (`frame_0000.png` ...) plus `sheet.png`; use if the video does not suit | about 30 s |
| `tools/pipeline_probe.sh [frames] [extra args]` | Counts shader pipeline compiles (canvas, surface, specialization) per frame in a battle, with the same invisible capture and `--fixed-fps 30`; default is Welt's basic hit in rehearsal (hit at frame 34), `400 --autoplay=4` is a normal fight. Printed by `_run_pipelines` in `game/boot/screenshot_tool.gd`. Surface and canvas compiles on the hit frame are the ones that can hitch; specialization compiles run in the background. Add `--times=1` for every frame's milliseconds (software renderer: only compare runs with each other) | about 3 min |
| `tools/check_pose_cover.sh [--wash] [hero] [move]` | The effects-cover-the-pose check (below). Default Saber's basic hit; exit 0 passes, 1 fails | about 2 min |
| `python3 -I tools/check_content_fast.py [files or folders]` | A quick first look at `content/` without Godot: broken files, missing linked files, undeclared or repeated ids, misspelt field names. Not a replacement for the content check (`validate_content.gd`); its header lists what it leaves out. `--warnings` lists harmless oddities | 2 to 25 s, longer with a busy disk |
| `tools/screenshot.sh --windowed ...` | For the owner only: Windows `Godot.exe` in a real window (steals focus). Refused (exit 2) without a real terminal, see below | fast |

- **The times in this table are old.** Measured 31 December 2026: one small 6-second film took about 200 seconds to record, plus its wait
  in line. The cause is not yet known.
- **No picture, no success.** `tools/screenshot.sh` and `tools/capture_clip.sh` fail when no picture file was written.
- **Windows on the owner's desktop.** `tools/godot.sh run`, `tools/godot.sh editor` and `tools/screenshot.sh --windowed` refuse (exit 2)
  without a real terminal, and so does anything built on `run` (`tools/viewer.sh`, `tools/make_icons.sh`, `tools/anim_sheet.sh`). A helper
  uses the invisible route instead: `tools/screenshot.sh` without `--windowed`; for face pictures
  `tools/heavy.sh tools/capture_clip_script.sh tools/make_icons.gd --out=/abs/folder ...` (header of `tools/make_icons.sh`); for a sheet of
  one animation clip `tools/anim/sheet.sh`. `OWNER_AT_KEYBOARD=1` is for the owner only: never set it.
- One-time setup: the Linux binary `Godot_v4.8-stable_linux.x86_64` (same version as the Windows
  one) in `~/.local/opt/godot/`, or point `GODOT_CAPTURE_BIN` at it. Needs `xvfb` and
  `mesa-vulkan-drivers` installed.
- Speed: the project sits on the Windows drive, which reads about 10 MB/s cold; a battle loads
  600 MB, which was 50 s of the old 60 s. `tools/capture_mirror.sh` keeps a copy on the Linux disk
  (`~/.cache/gameboy-capture-mirror-<folder name>`, refreshed with rsync on every capture, 4 s; `CAPTURE_MIRROR=keep` skips the
  refresh, `=off` uses the real folder). Captures read the copy, so edit the real files as usual.
- Same picture every time: `--fixed-fps 30` (game time, not wall time), `--seed=1` seeds the random numbers.
  `effects_player.gd` takes its shader time and damage-number stagger from its own game-time counter, not the wall clock.
  `tools/check_capture_determinism.sh` runs a still and a strip twice each and fails if the PNGs differ (about 1 min).
- Frames are deterministic (`--fixed-fps 30`); the ScreenshotTool autoload (`game/boot/screenshot_tool.gd`)
  does the recording and the grid (digits drawn in the corner).
- Differences from windowed: none seen in the picture. Timings are slow because everything is
  computed on the CPU. Run captures in parallel only if you have cores to spare.
- `verify.sh` stays headless with the Windows binary; captures are not part of it.

### Films of a move (`tools/move_video.sh`)

Start it through `tools/heavy.sh`, so it uses the graphics card. Give the full path of the AVI; the MP4 lands beside it.

- Hero against a real enemy that reacts:
  `HEAVY_WAIT=3000 tools/heavy.sh tools/move_video.sh <path>.avi archer heavy 1.0 8 --enemy=aml_minion02`
- A boss's move:
  `HEAVY_WAIT=3000 tools/heavy.sh tools/move_video.sh <path>.avi --boss=flame_reaver_heavy` (normal speed, 16 s; change with two more
  words, `<speed> <seconds>`)

Enemy ids are the file names in `content/enemies/`; `--enemy=a,b` puts two there. The enemy keeps its real HP and shield layers and never
acts. `--enemyhp=1` makes the next hit defeat it, `--enemylayers=1` makes the next hit break it. `--fps=30` halves the filming work.
Any other `--x=y` is passed on to the game. `tools/capture_clip.sh` (a sheet of pictures) takes `--rehearse=<hero> --enemy=<id>` too.

### Reviewing a move (`tools/move_video_review.sh`)

`HEAVY_WAIT=3000 tools/heavy.sh tools/move_video_review.sh <abs out dir> <hero> <move> [<hero> <move> ...]`

For each move it writes `<hero>_<move>_clean` (the normal film without the developer's strip, key hints and "Rehearsal" chip),
`<hero>_<move>_plain` (the body alone), both as MP4 (the much bigger AVI is removed) at 60
pictures a second (30 with `FILM_SIZE=small`, which is what a review round uses) and normal speed, and `<hero>_<move>_sheet.png`: wind-up, peak, up to 4 hits, follow-through and last pose, with the
time since the move began, first from the clean film, then from the plain one. Options of `move_video.sh` pass through (`--enemy=<id>`,
`--fps=30`); `--plain-yaw=<deg>` (0 = from the side) and `--plain-zoom=<x>` change the plain film's camera.

- **Plain** (`move_video.sh --plain`, `tools/capture/film_review.gd`): a still camera (framed on where the hero went in the clean film,
  `--frame-from=<its moments json>`), no effects, lights, dimming, bars, text or
  shake. The clip, walking, hit freezes and slow motion stay. Things a hero holds that the effect files draw (Archer's bow) stay; things
  a timeline shows with a `prop` cue stay too.
- **Times** (`move_video.sh --moments`): `<film>.moments.json` holds the pictures where the move started, each hit landed and it ended.
  Wind-up and peak come from the timeline: the peak is where its first strike beat (`release`, `strike`, ...; list in
  `tools/move_sheet.py`) starts, the wind-up halfway there. A timeline without such a beat gets 0.2 s before the first hit. A move
  without a timeline has no moments, so no sheet.
- **Before and after:** `tools/move_sheet.sh compare <before>.mp4 <after>.mp4 <out>.mp4` (no Godot, run it directly). Left is before,
  right is after, both from the move's start, sound of the film after. Each film needs its `.moments.json` beside it.

### Filming with the graphics card (`CAPTURE_GPU=1`)

Put `CAPTURE_GPU=1` in front of the same command and the Windows Godot films with the RTX 2060. It runs on a second
Windows desktop that is never shown, so no window appears, nothing takes the keyboard, and no sound plays.
Example: `CAPTURE_GPU=1 HEAVY_WAIT=3000 tools/heavy.sh tools/move_strip.sh /tmp/s.png welt heavy 120`

- Works for `screenshot.sh`, `capture_clip.sh`, `move_strip.sh`, `move_frames.sh`, `fx_bench.sh`, `fighter_fx_bench.sh`.
  Same arguments, same output files. `tools/heavy.sh` sets it by itself for scripts under `tools/`.
- **A film never starts on the software route** (one needs 5.7 to 7.5 GB, which has crashed the PC). Without `CAPTURE_GPU=1`, which is what
  you get when you run a film script without `tools/heavy.sh` or through a wrapper script of your own, `tools/lib_capture.sh` prints
  `capture: NOT FILMED` and stops. `ALLOW_SOFTWARE_FILM=1` overrides it. It is already set where the software route is still needed:
  `tools/check_capture_determinism.sh`, `tools/motion_test/render_clip.sh`, and the films inside `tools/anim/move.sh ... build` and
  `tools/ult/ult.sh ... watch` (`tools/heavy.sh` has no graphics-card route for those two yet). Stills may use either route.
- `check_pose_cover.sh`, `pipeline_probe.sh`, `face_sheet.sh`, tests and imports ignore it when started through `tools/heavy.sh`.
  `heavy.sh` looks at the command's name: start the film script itself, not a script of your own around it.
- Measured 27 Dec 2026: a still or a 12-picture strip 20 to 25 s (the very first one 56 s). Windows memory at most
  2051 MB, graphics memory about 2.4 GB
  (desktop included), the card at most 51 degrees.
- Alice's heavy filmed both ways looks the same, except three things. The explosion's shape differs, but it also differs
  between two films on the card. Subtitles and mouths sit at other frames, because voices follow the real clock.
  So judge by eye, not by comparing pixels.
- `tools/heavy.sh` asks for 2100 + 1000 MB of Windows memory and lets one such film run at a time on the whole PC.
  A software film may run beside it when both fit.
- **Why one at a time** (looked up on 31 Dec 2026, and not tried with two): the limit was set for the card's own memory. The card has
  6 GB, one full-size film takes about 1.9 GB of it, and that was never measured with two. Two more things would have to change
  first: every film shares one settings folder (`_user`: the save file, the shader caches), and Windows must have 5200 MB free for
  two (on the afternoon of 31 December it had 3400).
- The copy of the project is `C:\Caches\gameboy-gpu\<work folder>` (3.5 to 4.5 GB each, 8 GB for the main folder). C: is the
  fast drive (an SSD, a drive with no spinning disk). A work folder gets a new copy there only while C: has 15 GB free; otherwise
  it goes to `F:\Caches\gameboy-gpu` as before (`capture_gpu_dir` in `tools/lib_capture.sh`). Nothing deletes old copies.
  First time 8 minutes or more (measured on F:), then 2 s
  (`tools/capture_mirror.sh` keeps a list of what it sent in `_lists`). Import new files first (`tools/godot.sh import`).
  `tools/heavy.sh` makes this copy **before** the job takes the film place, so the card films for others meanwhile (until
  31 December the copy held the place: the first film of 11 new work folders took 6 to 18 minutes, and 4 hit their time limit).
- **A film is much slower while Linux jobs run beside it.** Measured on the night of 31 December: under 2 minutes with one Linux job
  beside it, over 5 minutes with three. A time limit that fits a quiet PC (`HEAVY_MAX=360`) cut off films that were only slow.
- **A film waits while the disk is stuck.** Before a film starts, the script reads the disk stall figure (`full avg10` in
  `/proc/pressure/io`: the share of the last 10 seconds, in percent, in which programs stood waiting for the disk). Above 60
  it waits and looks again, for up to 3 minutes, then films anyway and prints a warning. `CAPTURE_STALL_LIMIT` and
  `CAPTURE_STALL_WAIT` change the two numbers. Stills don't wait. The wait counts against the film's time limit.
- Its settings, saves and shader caches live in `_user` beside the copies, never in the owner's own game folder.
- `tools/capture/hidden_desktop.ps1` starts and stops Godot. When the caller stops or dies, or after 900 s
  (`CAPTURE_GPU_MAX`), Windows ends Godot, so nothing stays running unseen.

## Effects cover the pose check (B24)

`tools/check_pose_cover.sh` fails a move whose effects wash out too much of the fighters.
Headless cannot render, so it is a tool script (invisible capture, with a timeout,
`CHECK_POSE_COVER_TIMEOUT` seconds, default 900), not part of `verify.sh`.

- It plays the move in rehearsal, then every few frames freezes the game clock and takes three
  pictures of that one instant: everything, effects hidden (SceneFx and weapon trail), and a mask
  of the fighters only. A fighter pixel is washed out when its brightness changed by more than
  `washed_threshold`. The share of washed pixels must stay under `max_washed_share` (30%), except
  for a flash lasting at most `flash_grace_seconds`. All the numbers are in
  `content/presentation/pose_cover.tres` (`PoseCoverConfig`).
- The maths is `PoseCover` (`game/battle/pose_cover.gd`, plain static functions), tested with
  made-up images in `tests/unit/battle/test_pose_cover.gd`. The probe that takes the pictures is
  `game/battle/pose_cover_probe.gd`, started by `--cover` in `ScreenshotTool`.
- `--wash` adds a deliberately washed-out effect (`tests/fixtures/pose_cover_wash.tres`, a huge
  bright white quad in front of the camera) to prove the check can fail. Expected: exit 1.
- `CHECK_POSE_COVER_DUMP=<folder>` keeps the three PNGs of every sample.
- Measured 2026-12-17 on a practice hero who has since been removed, basic hit: worst 7.9% at 0.50 s, PASSED. With `--wash`: worst
  98% at 0.10 s, FAILED.

## Balance log (Run mode, 2026-12-12)

The smart bot (buys cheapest, merges, equips weapons) won 100% of Short runs once the hub economy
and weapons arrived. Retuned in `content/run/run.tres` only, 30 runs each, seed 1
(`tools/balance_sim.sh --mode=run --runs=30 --seed=1 --difficulty=...`):

| Setting | Before | After |
|---|---|---|
| stat_bonus_per_rank | 0.2 | 0.3 |
| hp_growth / attack_growth | 1.05 / 1.04 | 1.035 / 1.025 |
| enemy_step_layers (extra enemy every N layers) | 6 | 15 |
| hard_hp_mult / hard_attack_mult | 1.3 / 1.2 | 1.9 / 1.5 |
| boss_hp_mult / boss_attack_mult | 1.0 / 1.0 | 5.2 / 2.6 |

Results: Short 14/30 (47%), Normal 12/30 (40%), Long 4/30 (13%). Gold unspent at the end: 38 / 40 / 24.
Kiana is in nearly every run (29 of 30), so winners and losers both have her; win rate with her matches the
overall rate. Fights before the boss are almost always won (HP lost: easy 4-7%, hard 12-15%); the boss is the wall.
The sim now prints the average unspent gold. Note: extra enemies in a boss fight come from enemy_step_layers,
so a small step made long runs hit a cliff; keep it high.
