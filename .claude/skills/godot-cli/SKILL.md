---
name: godot-cli
description: How to run Godot for this project from the command line - the tools/godot.sh wrapper, tools/verify.sh, tests, screenshots, reading Godot errors, and gotchas actually hit. Use before running Godot, writing tests, or debugging a failing check.
---

# Godot from the command line (Godot 4.8-stable)

Everything here was tried on 11 Dec 2026 with the Linux Godot 4.8-stable binary.

## Finding Godot
`tools/godot.sh` uses `$GODOT_BIN`, else `godot` or `godot4` on PATH, else stops with exit 127
and a message. On WSL with a `.exe` it converts the project path with `wslpath -w`.

On Windows (WSL calling Godot.exe):
- Point `GODOT_BIN` at the console build, `Godot_v4.8-stable_win64_console.exe`, not the plain
  `Godot_v4.8-stable_win64.exe`. The plain exe may not send its output back to WSL, and
  `tools/verify.sh` scans that output for `SCRIPT ERROR` / `ERROR:` lines, so errors could slip
  through. `tools/godot.sh` warns when `GODOT_BIN` is a `.exe` without "console" in its name.
- `timeout` in WSL (used by `tools/verify.sh` for each step) may leave `Godot.exe` running on
  Windows when it fires. Check with `tasklist.exe | grep -i godot`, stop it with
  `taskkill.exe /IM <name from tasklist> /F`.

| Command | Runs |
|---|---|
| `tools/godot.sh editor` | `godot --path <project> --editor` |
| `tools/godot.sh run [args]` | `godot --path <project> [args]` (the game, in a window) |
| `tools/godot.sh headless <args>` | `godot --headless --path <project> <args>` |
| `tools/godot.sh import` | `godot --headless --path <project> --import` (imports, then quits) |

Run a headless script: `tools/heavy.sh tools/godot.sh headless --script res://tools/check_scripts.gd`.
The script must `extends SceneTree`, do its work in `_initialize()`, and call `quit(code)`.

## The checks
- Start all of these through `tools/heavy.sh` (the memory guard: it makes heavy programs wait until the PC has memory). In a work
  folder run only chosen test files: a full check there is refused (exit 77). Exit 75: busy, try again. Exit 76: stopped for
  memory, run again alone.
- `tools/verify.sh`: import, load every script and scene, content validation, tests. Prints a
  PASS/FAIL line per step and `RESULT: PASSED` or `RESULT: FAILED` (exit 1). On failure it prints
  that step's full output. Each step has a 600 s time limit (`VERIFY_STEP_TIMEOUT` to change).
- `tools/test.sh [res://tests/... ...]`: GdUnit4 only. With no argument it runs the files in a few
  Godot processes at once (docs/testing.md, "Running the tests in parts"). Several files or folders go in ONE call
  (`tools/test.sh res://a.gd res://b.gd`): one Godot start and one turn in the queue instead of one per file.
  Exit codes: 0 pass, 2 a named file doesn't exist (nothing was run), 100 test failures,
  101 warnings (orphan nodes or flaky tests), 105 a test script has errors. Reports go to
  `reports/` (git-ignored).

## Screenshots
`tools/heavy.sh tools/screenshot.sh <out.png> [res://scene.tscn] [frames]` starts the game with user args after
`--` (`--screenshot=`, `--scene=`, `--frames=`). The `ScreenshotTool` autoload
(`game/boot/screenshot_tool.gd`) opens the scene, waits the frames, saves the viewport, quits.
- Invisible by default: runs the Linux Godot (`~/.local/opt/godot/` or `$GODOT_CAPTURE_BIN`) under
  `xvfb-run` with Forward+ on lavapipe (software Vulkan). No window on the owner's desktop, so no
  focus stealing. About 50 s per shot. `--windowed` (first arg) is the old real-window route.
- Headless cannot render, so this is not part of verify.sh.
- The PNG is 1920x1080 (the script passes `--resolution 1920x1080`; the Windows window override
  of 1280x720 only applies to the windowed route).
- Motion: `tools/heavy.sh tools/capture_clip.sh <sheet.png> [action] [cells]` makes one numbered contact sheet of
  autoplay action number `action` (see docs/testing.md, "Visual capture").
- Open the PNG with the Read tool to look at it.
- A battle mid-fight: add `--autoplay=<n>` after the frames, e.g.
  `tools/heavy.sh tools/screenshot.sh /tmp/mid.png res://game/battle/battle.tscn 2 --autoplay=5`. The battle
  plays n actions by itself (fast; the last one at normal speed), the tool waits for its
  `autoplay_finished` signal, then waits the frames. Few frames (2) keep the last damage
  numbers on screen. A large n (1000) plays to the end screen.

## Visual capture gotchas
- Never run the Windows `Godot.exe` windowed for captures; use the Linux binary under `xvfb-run -a`.
- Harmless noise in the output: `TU: error ... freedreno ... VK_ERROR_INCOMPATIBLE_DRIVER` (Vulkan
  probing a GPU that is not there; lavapipe is chosen anyway), `libasound`/`libpulse` missing and
  "falling back to the dummy driver", and "ObjectDB instances were leaked" at exit.
  `tools/lib_capture.sh` filters the audio ones. The line to check is
  `Vulkan ... Forward+ - Using Device #0: ... llvmpipe`.
- The Linux binary does not rewrite `*.import`, `*.uid` or `project.godot` (checked with
  `git status` before and after).
- Clip frames need `--fixed-fps 30` (the script sets it); the last autoplayed action runs at normal
  speed, earlier ones are time-scaled and not recorded.
- A clip drawn by the processor uses every core (about 80 s); don't start two at once.

## Reading Godot errors
- `SCRIPT ERROR: Parse Error: <message>` followed by `at: GDScript::reload (res://path.gd:LINE)`:
  a syntax or type error. The file and line are in the `at:` line.
- `ERROR: Failed to load script "res://..." with error "Parse error".`: the same error, seen by
  whatever tried to load the script.
- `handle_crash: Program crashed with signal 11` plus a `GDScript backtrace`: the engine crashed;
  the backtrace's last line shows the GDScript line that triggered it.
- **Godot often exits 0 even when scripts have errors.** That is why verify.sh also scans output
  for `SCRIPT ERROR`, `Parse Error` and `ERROR:`. Never trust the exit code alone.
- Import (`--import`) does NOT parse scripts: a broken `.gd` still passes the import step. The
  scripts step is what catches it.

## Gotchas actually hit
- **A script that reloads itself hangs or crashes Godot.** `tools/check_scripts.gd` first loaded
  every `.gd` including itself with `CACHE_MODE_IGNORE`; Godot 4.8 hung (and once crashed with
  signal 11). It now skips its own path. Any future checker script must do the same.
- **Don't pass `-d` (debug) to GdUnit4.** GdUnit4's own `runtest.sh` uses
  `-d --remote-debug tcp://127.0.0.1:0` to avoid an interactive `debug>` prompt on parse errors,
  but that prints `ERROR: Remote Debugger: Unable to connect`, which the verify error scan
  would flag. Without `-d` there is no prompt and a parse error gives exit code 105. So
  `tools/test.sh` calls `GdUnitCmdTool.gd` directly without `-d`.
- GdUnit4 needs `--ignoreHeadlessMode` to run under `--headless`. Input events are not
  delivered headless, so UI-click tests may not work there.
- Godot 4.8 creates a `.uid` file next to every script. Commit them (and `*.import` files);
  `.godot/` is the cache and is git-ignored.
- After adding a new `class_name`, run `tools/godot.sh import` (verify.sh does) so the global
  class list updates before tests use it.
- When killing a stuck Godot, don't `pkill -f <script name>`: it can match your own shell command.
  Kill by the binary name or process id.
