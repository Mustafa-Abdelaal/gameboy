# Where the shift's time went, and what the next shift should do (31 December 2026)

> **Read this first.** This counts every heavy job (a Godot, Blender or film start) logged on 31 December: 944 of them.
> Verdict: they stood in line for 141 hours and ran for 71; 29% ended in an error. The line is long because each helper stands in it three or four times per change, and each job runs 2 to 5 times longer on the stalled hard disk.
> Next step: let a helper's import, tests and content check go through the line as ONE job, and make the guard (`tools/heavy.sh`) look at the disk, not only at memory.

## Words used here

- **Heavy job**: one command started through `tools/heavy.sh`, the guard script that decides who may start. Each ends as one line in `~/.cache/gameboy-heavy-peaks.tsv`.
- **Waiting**: the time between asking the guard and being started (the log's `waited_s` column).
- **Disk stall**: the share of the last 10 seconds in which every program was stuck waiting for the disk (`full avg10` in `/proc/pressure/io`). At 23:47 tonight it read 40%.
- **Content check**: `tools/validate_content.gd`, the script that checks the game's data files.
- **Film**: a recorded test clip, made on the graphics card, one at a time on the whole PC.

## 1. The day in numbers

Source: `~/.cache/gameboy-heavy-peaks.tsv`, the 944 lines dated 31 December (scripts: `/tmp/claude-1000/s/814705318188/scratchpad/sprint/shift-throughput/a.py` and `b.py`).

**Totals.** 141 hours waiting, 71 hours running: two hours in line for each hour of work. 672 jobs ended well, 272 (29%) did not.

**Per hour** (jobs that ended in that hour; "side by side" is running minutes divided by 60):

| Hour | Ended | Failed | Typical wait | Side by side |
|---|---|---|---|---|
| 02-05 | 43-50 | 9-19 | 1.5 to 3.5 min | 2.4 to 4.8 |
| 06-07 | 40-42 | 7-10 | 6 to 8 min | 4.0 to 4.5 |
| 08 | 80 | 19 | 2 min | 3.7 |
| 09-11 | 40-76 | 10-19 | 1 to 5 min | 2.9 to 3.9 |
| 12-13 | 4-13 | 3-7 | under 1 min | quiet (shift change) |
| 14-17 | 37-62 | 13-19 | 3 to 11 min | 2.0 to 3.7 |
| 18 | 18 | 6 | 30 min | 2.0 |
| 19 | 36 | 13 | 24 min | 4.4 |
| 20-22 | 26-40 | 6-9 | 6 to 15 min | 3.1 to 3.4 |
| 23 (to 23:39) | 15 | 3 | 19 min | 2.0 |

So the PC never ran more than about 4 to 5 heavy jobs at once, whatever the number of helpers (up to 17). From 18:00 on, the typical wait went from minutes to half an hour while the number of finished jobs halved.

**By kind, whole day:**

| Kind | Jobs | Failed | Typical wait | 1 in 10 waited over | Typical run | Hours in line |
|---|---|---|---|---|---|---|
| "other" (helpers' own scripts, `pipeline.sh`, `godot.sh headless`) | 304 | 109 | 3 min | 23 min | 2.7 min | 39 |
| Film on the graphics card | 206 | 39 | 5 min | 32 min | 3.4 min | 34 |
| Several test files in one call | 131 | 67 | 3.5 min | 33 min | 2.8 min | 22 |
| Import (Godot reading in new files) | 94 | 1 | 5 min | 33 min | 53 s | 17 |
| Content check | 87 | 24 | 4.6 min | 27 min | 2.4 min | 14 |
| Blender | 60 | 7 | 3 min | 27 min | 47 s | 7.5 |
| One test file | 53 | 22 | 1.7 min | 25 min | 1.4 min | 5.4 |

**Evening only (19:00 to 23:39, 111 jobs, the only ones with the command recorded):** typical run times were content check 4 min (1 in 10 over 7.6 min), import 1.6 min (over 8 min), one test file 4 min, several test files 7.4 min (over 13 min), film 6 min (over 15 min). That is 2 to 3 times the day's typical times. Only 0.9 to 2.4 Linux Godot jobs ran at once, and the film place was busy only 20 to 51% of each hour, while 13 helpers stood in line.

**Refused and restarted.**
- Exit codes: 71 times `1` (script error), 56 times `100` (a test failed), 42 times `124` (a film cut off at its time limit), 36 times `76` (the memory watchdog stopped it), 27 times `143` (killed from outside), 21 times `2`.
- 30 of the 111 evening jobs waited over 30 minutes; the longest wait is 3009 seconds, which is the `HEAVY_WAIT=3000` limit. **A job that gives up waiting (exit 75) or is refused (exit 77) writes no line**: `tools/heavy.sh:225`, `:354` and `:56` exit before the log line at `:347`. So "waited 1 to 2 hours" means two or three 50-minute waits in a row, and the log under-counts the waiting.
- In the evening, 30% of all running minutes (188 of 619) went into jobs that ended in an error.

## 2. The three biggest causes of lost time

### Cause 1: every helper stands in line three or four times for one change

- Evidence: `docs/helper-brief.md:47` tells a helper to "Run an import, the content check, and `tools/test.sh`", and line 49 to 51 forbids putting them in one guard call. That is three tickets. With a typical wait of 5 to 20 minutes each in the evening, one change costs 15 to 60 minutes of standing still before any work is judged.
- Then the coordinator does it again: `.claude/skills/night/SKILL.md:141` ("Run the test files its changes touch (in its folder...") repeats the helper's tests, and `tools/join.sh` checks once more. Imports (94), content checks (87) and test calls (184) are 365 of the day's 944 jobs.
- Each Godot start pays the same loading cost again. `tools/heavy.sh:65`: "The empty smoke test alone takes 2285 [MB]: nearly all of it is loading the game". On the stalled disk that loading is the 4 minutes.
- Fix: one script that runs import (only when files were added), the chosen tests and the content check one after another, under one ticket (rule 3b, change 4a). Size: medium. Needs Godot to check.

### Cause 2: the guard measures memory, but the disk was the limit

- Evidence: `tools/heavy.sh:285-286` reads only `/proc/pressure/memory`. Nothing reads `/proc/pressure/io`. The results page says the disk was the cause (`docs/morning/2026-12-31-day-shift.md:334`: "No battle film has finished since 17:32, because the hard disk is overloaded, not memory", and line 339: stalled "85 to 96% of the time").
- Effect: the guard kept letting jobs in whenever memory fitted. On one spinning disk, jobs reading side by side make its head jump back and forth, so each one slows the others. Films then loaded past their limit: 42 films ended with exit 124, and `docs/morning/...:341` says they "hit their time limits (360 or 600 seconds) while still loading". Each of those held the one film place for 6 to 10 minutes for nothing.
- Also 36 jobs stopped by the memory watchdog (exit 76) and the last lines of the log show only 880 MB left at the lowest point: memory was full as well, so only about 2 Linux jobs fitted.
- Fix: a disk gate in the guard (change 4b). Size: small. Needs one evening of use to prove; the effect on total throughput is an estimate, not measured.

### Cause 3: three in ten jobs fail, and failures are paid for at full price

- Evidence: 272 of 944 jobs ended in an error. 67 of 131 several-test calls and 22 of 53 one-test calls failed; 109 of 304 "other" jobs failed. A helper that waits 20 minutes, runs 7 minutes, sees one failing test, fixes it and stands in line again loses about an hour per round.
- Part of this is helpers using the test run as their first check of a script. A script with a typing mistake fails the same way after 20 minutes in line as after 20 seconds of a text check.
- Fix: cheap checks first (rule 3e), and a failed test call re-runs only the failed file, not the batch. Size: small. No Godot needed for the rule itself.

## 3. Rules for the next shift

**a. How many Godot jobs at once.** While the game sits on the mechanical disk: at most **2 Linux Godot jobs plus the 1 film**. When the disk stall is under 20%, 3. This is a little below what the day reached (2.0 to 4.8), on purpose: the evening shows that more side by side meant slower each. Helpers that need Godot: **4 at most** (the manual says 6 at `.claude/skills/night/SKILL.md:35`); every other helper gets work that needs no Godot.

**b. What goes into one Godot start, and one ticket.**
- Import, all the test files and the content check of one change: one ticket, run back to back (change 4a).
- All test files in one `tools/test.sh` call (already the rule; keep it, up to 8 files).
- Stills: several moments in one film script call, never one call per picture.
- At the join: the coordinator joins 3 or 4 finished items first, then runs ONE test call over all their test files in the main folder, instead of one call per item in each helper folder.

**c. Order.** Shortest first inside each kind: Blender and imports (under a minute) before test calls (3 to 7 minutes) before sheets of stills (8 minutes, 4.8 GB). Jobs that unblock a join go before jobs that start new work. Films only after their import has finished.

**d. When the coordinator stops starting Godot work.** Any one of these, checked before each new helper:
- disk stall (`full avg10` in `/proc/pressure/io`) over 50;
- more than 6 jobs waiting (`ls /dev/shm/gameboy-queue/needs | wc -l`);
- the last five lines of the log show waits over 900 seconds.
Then start only helpers whose job needs no Godot (research, plans, data, kits, text), and spend the coordinator's own turns on joining what is finished. Start Godot work again when all three are back under the line.

**e. Checks that can be cheaper.**
- Before any test call: `tools/check_magic_numbers.sh` (seconds, already in `docs/helper-brief.md:70`).
- A change that touches only `.md` files or only tools under `tools/` that the game does not load: no Godot check at all.
- A change to data only (`content/*.tres`): the content check alone, no test call, unless a test names that file.
- No "import" job when no new file was added: 94 imports ran today, and an import with nothing new still costs a line ticket.
- Not checked: whether a text-only check of `.tres` files without Godot exists or is worth writing.

## 4. Proposed changes (not applied)

### 4a. One ticket for a helper's whole check: new `tools/check_change.sh` and `docs/helper-brief.md`

New script, about 15 lines: `tools/check_change.sh [--import] res://tests/a.gd ...` runs, one after another, the import (only with `--import`), `tools/test.sh` with the files, then the content check; stops at the first failure and says which step. In `tools/heavy.sh` it gets its own line next to line 81 so it asks `TESTS_MAX_MB` (3100 MB) on Linux and is logged as kind `check_change`.

`docs/helper-brief.md:66-67`, before:
> Checks that don't depend on each other (one call with all your test files, the content check) go out together in one message, each through `tools/heavy.sh` (with `HEAVY_ALONE=0` when it only reads the project). It lets in what fits.

After:
> Your import, tests and content check are ONE job: `tools/heavy.sh tools/check_change.sh [--import] res://tests/a.gd res://tests/b.gd`. You stand in line once and the steps run back to back. Add `--import` only when you added a new file. Run `tools/check_magic_numbers.sh` first; it takes seconds and needs no line. If one test fails, fix it and re-run only that file.

`docs/helper-brief.md:47-48`, before:
> Run an import, the content check, and `tools/test.sh` with the folders or files your change touches, about 8 files per call at most.

After:
> Run `tools/check_change.sh` (below) with the test files your change touches, about 8 at most.

### 4b. A disk gate in `tools/heavy.sh`

After line 286 (the memory pressure line), add:
```bash
  # The disk: on one spinning disk, jobs that load side by side slow each other more than they gain (31 Dec 2026: films ran past
  # their time limit while still loading). When it is stalled, at most IO_JOBS Linux jobs run, and no film starts.
  io=$(awk '/^full/{sub("avg10=","",$2); print int($2)}' "${HEAVY_IO:-/proc/pressure/io}" 2>/dev/null); io=${io:-0}
  if [ -z "$why" ] && [ "$io" -gt "${HEAVY_IO_MAX:-50}" ]; then
    if [ $gpu = 1 ]; then why="the disk is stalled ($io%): a film would run out of time while loading"
    elif [ "$(linux_jobs)" -ge "${HEAVY_IO_JOBS:-2}" ]; then why="the disk is stalled ($io%) and ${HEAVY_IO_JOBS:-2} jobs already run"; fi
  fi
```
The wording does not start with "Windows", so the waiting-note logic at line 317 is untouched. Risk: a film may wait long on a bad evening; that is the point, since it would have timed out. `HEAVY_IO_MAX=100` switches it off.

### 4c. Log the jobs that gave up, in `tools/heavy.sh`

Lines 225 and 354 (`exit 75`) and line 56 (`exit 77`) write nothing. Before each exit, append one line to the peaks file with kind `$what`, exit 75 or 77, `waited_s`, and the reason `$why` in the command column. Without this the next review cannot see refusals at all.

### 4d. The night manual, `.claude/skills/night/SKILL.md`

Line 35, before:
> **At most 6 helpers at once may need Godot** (the game engine: tests, checks, imports, still pictures, films), however many helpers there are.

After:
> **At most 4 helpers at once may need Godot** (the game engine: tests, checks, imports, still pictures, films), however many helpers there are. Before starting one, look at three numbers: the disk stall (`full avg10` in `/proc/pressure/io`), how many jobs wait (`ls /dev/shm/gameboy-queue/needs | wc -l`), and the waits in the last five lines of `~/.cache/gameboy-heavy-peaks.tsv`. Over 50, over 6, or over 900 seconds: start only helpers that need no Godot, and join what is finished. (31 December: 17 helpers, 141 hours in line against 71 running.)

Line 141, before:
> Run the test files its changes touch (in its folder, through `tools/heavy.sh`; never a full check there).

After:
> Don't repeat the helper's tests in its folder when its report shows them passing on its last commit. Join three or four finished items, then run ONE `tools/heavy.sh tools/test.sh` call in the main folder with all their test files together, plus the content check. If it fails, the failing file names the item.

## Not checked

- No Godot job was run; every "would be faster" is an estimate from the log.
- Whether 2 jobs side by side really finish more per hour than 4 on this disk: the log shows slower runs at busy hours, not a clean test.
- Whether a missing-row count explains the gap between the 944 logged jobs and "1 to 2 hours" waits (jobs that gave up are not logged).
- `tools/join.sh`, `tools/test.sh`, `tools/heavy_watch.sh` and `docs/testing.md` were not read.
- `docs/research/2026-12-31/godot-cache-on-ssd.md` was only skimmed (its pick: all helper folders share one cache); `workflow-audit.md` was not read.
- Jobs before 19:00 have no command recorded, so which exact scripts fill the 304 "other" jobs is known only for the evening.
- The exit-code meanings for `1`, `2`, `100`, `143` are the usual ones, not confirmed from the scripts.
