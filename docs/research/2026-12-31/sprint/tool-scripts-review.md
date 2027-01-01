# Review of the scripts in `tools/` (31 December 2026 sprint)

> **Read this first.** A read-only review of the shell and Python scripts directly in `tools/`, looking for real bugs. Nothing was changed and nothing was run, so every finding comes from reading the code.
> Verdict: the scripts are careful overall (paths are quoted, exit codes mostly kept). The real risks are few: a benchmark shot that asks the game for something it does not seem to understand, one shared project copy that two helpers overwrite, three ways an agent can open a visible Godot window, and stale pictures reported as new.
> Next step: apply the seven small fixes listed at the end. Only the first one needs Godot to confirm.

Words used here:
- **Exit code**: the number a script hands back when it ends. 0 means "it worked", anything else means "it failed". Other scripts and helpers trust it.
- **The project copy** (the scripts call it the mirror): a fast copy of the game that `tools/capture_mirror.sh` keeps on a quicker disk, so pictures do not wait for the slow `F:` drive.
- **Software route / graphics-card route**: a picture drawn by the processor inside Linux, or by the graphics card through the Windows Godot on a hidden desktop.
- **Helper's work folder**: a second checkout of the repo that one helper works in (made by `tools/worktree.sh`).

## Findings, worst first

### 1. `tools/look_set.sh` asks for a fight with `--encounter=golden`, and the game does not seem to know that word

- Where: `tools/look_set.sh:19-20`
  ```
  "idle_team_bright| still | dirt_duel     | --encounter=golden  | 90"
  "idle_team_run   | still | marsh         | --encounter=golden  | 90"
  ```
- What I checked: the battle scene's own list of arguments has `const GOLDEN_ARG := "--golden"` (`game/battle/battle.gd:24`), and `tools/move_video.sh:45` uses `"--golden"`. A search for `--encounter` in `game/battle`, `game/core` and `game/run` found nothing. Other folders under `game/` were not searched.
- How it fails: Godot ignores arguments it does not know. The two "team" benchmark pictures would be taken of whatever battle starts by default, not the golden team, and the script would still say `saved`. Before and after would both be the wrong shot, so nobody notices. This script has never made a real picture, so this has never been seen.
- Fix (small, needs Godot once to confirm the picture shows the golden team):
  ```
  before:  "idle_team_bright| still | dirt_duel     | --encounter=golden  | 90"
  after:   "idle_team_bright| still | dirt_duel     | --golden            | 90"
  ```
  Same change on line 20. The rest of `look_set.sh` read correctly: the arena names `obsidian_duel`, `dirt_duel` and `marsh` exist in `content/stages/`, a failed shot never replaces an older picture (lines 68-84), and the item name cannot contain a slash (line 44).

### 2. One shared project copy for every work folder on the software route: a helper can photograph another helper's game

- Where: `tools/capture_mirror.sh:18` and `:24`
  ```
  DEST="${CAPTURE_MIRROR_DIR:-$HOME/.cache/gameboy-capture-mirror}"
  full_copy() { rsync -rt --delete --delete-excluded ... "$ROOT/" "$DEST/" >&2; }
  ```
- How it fails: the graphics-card route gives each work folder its own copy (line 15 adds `$(basename "$ROOT")`), but the software route uses one folder for everyone. Two helpers taking stills at the same time both copy their own, different code into it, each deleting what the other just wrote. A helper's picture can show the other helper's branch, or a half-copied mix. `tools/capture_clip_script.sh:18` also puts a fixed file name, `film_script_tmp.gd`, into that copy, so the second helper's sync deletes the first helper's film script while it runs.
- Why it matters: a picture that shows the wrong code makes a visual check worthless, and it looks like a random failure.
- Fix (small, no Godot needed; costs one extra copy on disk per work folder):
  ```
  before:  DEST="${CAPTURE_MIRROR_DIR:-$HOME/.cache/gameboy-capture-mirror}"
  after:   DEST="${CAPTURE_MIRROR_DIR:-$HOME/.cache/gameboy-capture-mirror}/$(basename "$ROOT")"
  ```
  If the disk space is a worry, the other fix is a lock held from the copy until Godot exits (`flock`, a tool that lets one script at a time hold a file).

### 3. Three ways a helper can open a visible Godot window on the owner's desktop

- Where:
  - `tools/screenshot.sh:21` `if [[ "${1:-}" == "--windowed" ]]; then WINDOWED=1; shift; fi`, then line 42 `"$ROOT/tools/godot.sh" run "${ARGS[@]}"`.
  - `tools/lib_capture.sh:34` tells the reader to do exactly that: `(Use --windowed for the old route.)`.
  - `tools/viewer.sh:31` `exec tools/godot.sh run res://tools/viewer/viewer.tscn ...`, and its header (line 4) advertises `--shot=<out.png>` "for testing", which is something a helper would try. `tools/workshop.sh:8` is the same.
  - `tools/godot.sh:73` and `:79`: `editor` and `run` open a window for whoever calls them.
- How it fails: a helper whose invisible capture fails reads the hint, adds `--windowed`, and a window pops up and steals the keyboard while the owner types. The project rule is that this never happens.
- Fix (small, no Godot needed): let `godot.sh` open a window only when a person is at a terminal. A helper's shell has no terminal, the owner's does.
  ```
  before:  editor)   "$GODOT" --path "$PROJECT_PATH" --editor "$@" ;;
  after:   editor)   need_person; "$GODOT" --path "$PROJECT_PATH" --editor "$@" ;;
  ```
  with, above the `case`:
  ```
  need_person() { [[ -t 1 || "${ALLOW_WINDOW:-0}" == 1 ]] || { echo "godot.sh: this would open a window on the desktop; only the owner does that (ALLOW_WINDOW=1 to force)." >&2; exit 2; }; }
  ```
  and the same `need_person;` at the start of `run)`. Also delete the `--windowed` hint from `tools/lib_capture.sh:34`.

### 4. `tools/screenshot.sh` and `tools/capture_clip.sh` say nothing went wrong when no picture was made, and an old picture passes for a new one

- Where: `tools/screenshot.sh:52-53` and `tools/capture_clip.sh:27-29`
  ```
  capture_run "$GAME_ROOT" "--fixed-fps 30" "${ARGS[@]}"
  exit $?
  ```
- How it fails: Godot often ends with exit code 0 even when a script error stopped it before the picture was saved (`tools/verify.sh:11` says so itself). Neither script checks that the file exists. If a picture from an earlier run is already at that path, the caller looks at the old picture and believes it is the new one. `tools/move_strip.sh` inherits this. `tools/move_video.sh:69` checks the file exists but has the same old-file hole when Godot crashes with any code other than 2.
- Fix (small, no Godot needed), in both scripts:
  ```
  before:  capture_run "$GAME_ROOT" "--fixed-fps 30" "${ARGS[@]}"
           exit $?
  after:   rm -f "$OUT_ABS"
           capture_run "$GAME_ROOT" "--fixed-fps 30" "${ARGS[@]}"; code=$?
           [[ -s "$OUT_ABS" ]] || { echo "screenshot: no picture was written (exit $code)" >&2; exit $(( code ? code : 1 )); }
           exit $code
  ```
  In `move_video.sh` add `rm -f "$OUT_ABS"` before line 65. (`look_set.sh` already protects itself this way.)

### 5. `tools/test.sh` can report a pass when it ran no tests

- Where: `tools/test.sh:21` and `:38-39`
  ```
  if [[ -z "$target" || ! ( -e "$ROOT/${target#res://}" || -e "$target" ) ]]; then
  ...
  if [[ $code -eq 0 ]]; then
    grep -aE '^(Overall Summary|Executed test)' <<<"$CLEAN"
  ```
- How it fails: the check accepts a plain Linux path such as `/mnt/f/Projects/gameboy/tests/unit/test_x.gd` or `tests/unit/test_x.gd`, then hands it to GdUnit4 unchanged. The script's own comment on line 18 says GdUnit4 "only logs a file that isn't there and runs the rest". The Windows Godot cannot open a `/mnt/f/...` path, so zero tests run, the exit code is 0, and the last line reads `GdUnit4 exit code 0`. A helper reports "tests pass". Whether GdUnit4 resolves a bare `tests/...` path was not checked.
- Fix (small, needs one Godot test run to confirm): turn every target into a `res://` path, and fail when nothing ran.
  ```
  before:  TARGETS+=(-a "$target")
  after:   [[ "$target" == res://* ]] || target="res://$(realpath --relative-to="$ROOT" "$target")"
           TARGETS+=(-a "$target")
  ```
  ```
  before:  grep -aE '^(Overall Summary|Executed test)' <<<"$CLEAN"
  after:   grep -aE '^(Overall Summary|Executed test)' <<<"$CLEAN" || { echo "tools/test.sh: no test summary in the output, so no test ran. Log: $LOG" >&2; exit 3; }
  ```

### 6. `tools/cleanup.sh empty --yes` deletes the trash for good, and any helper can type it

- Where: `tools/cleanup.py:523-527`
  ```
  if "--yes" not in args:
      ...
  for i in items:
      shutil.rmtree(i) if os.path.isdir(i) else os.remove(i)
  ```
- How it fails: the project rule is that only the owner empties `trash/`. The only guard is the word `--yes`, which the script prints as a ready-made command on line 524. A helper told to "free disk space" can run it, and the owner's trashed models are gone with no way back. Everything else in `cleanup.py` that I read moves files and refuses to overwrite (`_move`, lines 113-116), which is right.
- Fix (small, no Godot needed):
  ```
  before:  if "--yes" not in args:
  after:   if "--yes" not in args or not sys.stdin.isatty():
  ```
  and change the message to say that emptying only works from the owner's own terminal. (Add `import sys` if the file does not have it; not checked.)

### 7. A step that runs out of time can leave a Windows Godot running in the background

- Where: `tools/verify.sh:32` `timeout "$STEP_TIMEOUT" "$@" >"$log" 2>&1`, `tools/smoke_run.sh:8`, `tools/measure_mix.sh:10`, `tools/fx_bench.sh:30`.
- How it fails: `timeout` stops the Linux side. When the program is the Windows `Godot.exe`, stopping the Linux side does not always stop the Windows program. A hung Godot (the case line 21 of `verify.sh` describes) can stay alive holding several GB of the 16 GB, and the next heavy command no longer fits. This is reasoning from how WSL works, not something I saw happen here.
- Fix (medium, needs a Windows check): after exit code 124, list headless Godot programs and print them, so the coordinator can stop them by process id:
  ```
  before:  [[ $code -eq 124 ]] && echo "$name: timed out after ${STEP_TIMEOUT}s" >>"$log"
  after:   if [[ $code -eq 124 ]]; then
             echo "$name: timed out after ${STEP_TIMEOUT}s" >>"$log"
             powershell.exe -NoProfile -Command "Get-CimInstance Win32_Process -Filter \"Name like 'Godot%'\" | Where-Object CommandLine -like '*--headless*' | Select-Object ProcessId,CommandLine" >>"$log" 2>&1 || true
           fi
  ```
  Print only. Killing by name could close the owner's own editor.

### 8. `tools/capture_mirror.sh` deletes everything in a folder it is pointed at

- Where: `tools/capture_mirror.sh:18`, `:20`, `:24` (the `rsync ... --delete --delete-excluded` line quoted in finding 2).
- How it fails: `CAPTURE_MIRROR_DIR` and `CAPTURE_GPU_DIR` are taken as given. Set either to a folder that holds other things (a typo, or `~/.cache` itself) and the sync deletes every file there that is not part of the game. Nobody has to do anything unusual besides one wrong setting.
- Fix (small, no Godot needed): after line 20, refuse a folder that is neither empty nor already a copy:
  ```
  after line 20:  [[ -f "$DEST/project.godot" || -z "$(ls -A "$DEST")" ]] || { echo "capture: $DEST holds other files; refusing to sync into it" >&2; exit 1; }
  ```

### 9. Smaller things

- `tools/fx_bench.sh:27` `for n in ${NAMES//,/ }; do rm -rf "${OUT:?}/$n"; done`: the names come straight from the first argument. A name of `..` deletes the whole bench folder, `../..` deletes `~/.cache`. Fix: skip any name that is not letters, digits and `_` (`[[ "$n" =~ ^[a-z0-9_]+$ ]] || continue`). Small.
- `tools/measure_mix.sh:10` `timeout 120 ... | grep -aE '^duck|ERROR' || true`: Godot's exit code and a time-out are thrown away. The script then deleted last time's results on line 7 and reads whatever is there. It likely fails in the Python step, but the message will not say "Godot timed out". Fix: run Godot into a log file, keep its code, then grep the log. Small.
- `tools/screenshot.sh:51`, `tools/capture_clip.sh:26`, `tools/move_video.sh:64`: `GAME_ROOT="$(capture_mirror.sh)"` with no `|| exit 1`. On the graphics-card route a failed copy gives an empty path and then the confusing message "films only a copy in ..., not ". `tools/capture_clip_script.sh:17` already has `|| exit 1`; copy that. Small.
- `tools/capture_mirror.sh:25` `full_copy || { echo "$ROOT"; exit 0; }`: when the copy fails (a full disk), the software route quietly captures from the real project folder instead. `capture_clip_script.sh` then writes and deletes `film_script_tmp.gd` in the real project. Fix: print a warning to the error stream at least. Small.
- `tools/move_video.sh:65` `"--fixed-fps $FPS --write-movie $OUT_ABS --quit-after $FRAMES"`: this text is split on spaces later (`tools/lib_capture.sh:46`, `$engine_args` unquoted on purpose), so an output path with a space in it breaks the film. Outputs normally go to `/tmp` or `reports/`, so this is unlikely. Fix: refuse a path with a space up front. Small.
- `tools/verify.sh:19` `LOG_DIR="$(mktemp -d)"` and `tools/test.sh:32` `LOG="$(mktemp --suffix=.log)"`: never removed, also after a pass. Each run leaves files in `/tmp`. Fix in `test.sh`: `rm -f "$LOG"` in the passing branch. Small.
- `tools/verify.sh`: `CLAUDE.md` says it "is refused in a helper's work folder". There is no such check in `verify.sh` or `godot.sh`. It may live in `tools/heavy.sh`, which I was told to skip. If not, a helper can start the full 7000 MB check directly.
- `tools/godot.sh:77`: when the import before `run` fails, it prints one line and starts the game anyway. Fine for the owner; just know that `run` never reports a broken import through its exit code.
- `tools/night.sh:8` `cd "$(dirname ...)/.."` has no `|| exit 1`, and line 10 answers a bad argument with `exit 0` (looks deliberate, so the Windows starter does not loop; worth one comment). Small.

## The seven to fix first

1. `tools/look_set.sh:19-20`: `--encounter=golden` to `--golden`, then take one real picture to prove the script (finding 1).
2. `tools/godot.sh`: refuse `editor` and `run` without a terminal; remove the `--windowed` hint in `tools/lib_capture.sh:34` (finding 3).
3. `tools/capture_mirror.sh:18`: one project copy per work folder (finding 2).
4. `tools/screenshot.sh`, `tools/capture_clip.sh`, `tools/move_video.sh`: delete the old output first, fail when no file is written (finding 4).
5. `tools/test.sh`: turn targets into `res://` paths and fail when no test ran (finding 5).
6. `tools/cleanup.py:523`: `empty --yes` only from a real terminal (finding 6).
7. `tools/capture_mirror.sh` after line 20 and `tools/fx_bench.sh:27`: refuse to sync into, or delete, a folder that is not ours (finding 8 and the first small item).

## Not checked

- Nothing was run: no Godot, no tests, no git. Every finding is from reading.
- `tools/heavy.sh`, `tools/join.sh`, `tools/worktree.sh`, `tools/wait_for.sh`, `tools/agent_watch.sh` (another helper has them), and `tools/heavy_watch.sh`.
- `tools/check_run.gd` and `tools/check_sound_onsets.py`: not read, I ran out of time. Also not read: `tools/test_parallel.py`, `tools/watch_film.py`, `tools/cleanup.py` beyond lines 105-118 and 512-529, the other `.gd` and `make_*.py` files.
- Shell scripts only skimmed by search, not read line by line: `cloth_film.sh`, `fighter_fx_bench.sh`, `move_video_review.sh`, `check_pose_cover.sh`, `check_magic_numbers.sh`, `pipeline_probe.sh`, `make_character.sh`, `balance_sim.sh`, `move_frames.sh`, `anim_sheet.sh`, `motion_check.sh`, `make_icons.sh`, `pipeline.sh`, `move_sheet.sh`, `watch_film.sh`, and the rest of `fx_bench.sh`.
- `tools/capture/hidden_desktop.ps1`, the Windows script that films on the hidden desktop (a subfolder), including whether it cleans up its job files in `F:\Caches\gameboy-gpu\_runs`.
- Whether `--encounter=` is read somewhere outside `game/battle`, `game/core` and `game/run`.
- Whether GdUnit4 accepts a bare `tests/...` path (finding 5), and whether a timed-out Windows Godot really stays alive on this PC (finding 7).
- Hero ids in the `look_set.sh` table (`alice`, `welt`, `archer`, `madara`, `acheron`): my quick look in `content/heroes` matched nothing, which may only mean the heroes live in another folder. Worth one glance before the first real run.
