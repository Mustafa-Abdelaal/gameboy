# Where the working day loses time (audit, 31 December 2026)

> **Read this first.** Everything sits on one spinning hard drive, and heavy jobs waited 84 hours in line while they ran 52.
> Cheapest wins: stop one big job from freezing the line, ask for the right amount of memory, and make work folders share files.

## Words used here

- **Helper**: an AI agent that does one job in its own copy of the project (a "work folder").
- **Guard**: `tools/heavy.sh`, the script that makes heavy programs (Godot, the game engine; Blender, the 3D program) wait until memory is free.
- **Ask**: how much memory the guard wants free for a kind of job. It adds 1000 MB of spare on top.
- **Peak**: the most memory a job really used. **Median**: half were below it. **p90**: 9 in 10 were below it.
- **Import**: Godot reading new models and pictures and turning them into its own files.
- **Watchdog**: a small script that kills the newest heavy job when memory runs out (the job ends with code 76).

## How this was measured

- The guard's list of past jobs, `~/.cache/gameboy-heavy-peaks.tsv` (4,444 rows; 31 December up to about 17:15). Hours below are added
  up over jobs ("job-hours"), so they are larger than clock time.
- Git history of 31 December, the results pages, the queue and the scripts. Nothing heavy was run.
- A few read-only looks at the PC: disk types, disk pressure, one timed `git status`.
- Not measured: how long a join plus push takes, how often helpers hit their turn limit, and whether the fixes marked "untested" work.

| 31 December | Waited in line | Ran |
|---|---|---|
| Whole day so far | 84 job-hours | 52 job-hours |
| From 13:00 (day shift) | 30 | 13 |
| Films on the graphics card, whole day | 28 | 12 |
| Films on the graphics card, from 13:00 | 3.0 | 2.5 |

The last two lines show that this afternoon's film fix worked: the wait that 9 films in 10 stayed under fell from 1744 to 586 seconds.

## Findings, biggest first

### 1. One spinning hard drive holds everything, and parallel jobs slow each other 2 to 7 times

**Today.**
- Linux (WSL) lives in a file at `F:\WSL\Ubuntu`. That holds all work folders. The project (`F:\Projects\gameboy`) and the film
  copies (`F:\Caches\gameboy-gpu`, 23 entries) are on F: too.
- F: (and D: and E:) is one physical disk, a WD Purple, which is a spinning hard drive made for security cameras.
- The only fast disk (SSD) is C:, 112 GB with **7 GB free**.
- While this audit ran, Linux's "disk pressure" (`/proc/pressure/io`) said every busy program was stuck waiting for the disk 44% of the
  last 5 minutes (`full avg300=44`).
- `git status` took 8.9 seconds in the main folder on F: and 0.25 seconds in a work folder.
- Median run time by how many other Linux jobs ran beside it (31 December, successful jobs):

| Job | alone or 1 beside | 2 to 3 beside | 3 or more beside |
|---|---|---|---|
| One test file | 21 s (6 jobs) | 85 s (7) | 140 s (10) |
| Content check (validates game data) | 94 s (4) | 102 s (23) | 193 s (20) |
| Several test files (different files each time, so rough) | 82 s (6) | 201 s (22) | 158 s (24) |

**Likely reason (not proven).** Each work folder has its own copy of the game files (`.godot` 2.9 GB and `assets` 1.4 GB; the two
`.godot` files compared were separate files with one link each). Linux keeps recently read files in memory, but only per file, so
eight folders cannot share it. A battle loads about 600 MB (`tools/capture_mirror.sh`, header comment).

**Fixes, cheapest first.**

| Fix | File and change | Size | Model | Risk |
|---|---|---|---|---|
| a. Work folders share identical files by "hard links" (two names for one file on disk, so it is read and cached once) | `tools/worktree.sh`, `new` and `next`: link `.godot/imported` and `assets` to one master copy (`rsync --link-dest`) instead of copying | Medium | Opus | **Untested.** If Godot rewrites a file in place, the change shows up in every folder. Test on two folders first: time a cold content check, then import a changed model in one and confirm the other did not change. Git itself replaces files, which is safe |
| b. Fewer Godots at once when the disk is stuck | `tools/heavy.sh`: beside the memory-pressure check, hold a new job when `/proc/pressure/io` `full avg10` is above a limit and 3 jobs already run | Small | Opus | A limit set too low leaves the PC idle. Measure before choosing it |
| c. Move the Linux disk to an SSD | Owner: buy an SSD, or free about 60 GB on C: (not enough room today), then export and import WSL | Owner | none | Costs money or deleting things. This is the owner's call. The likely biggest gain of all, not measured |

### 2. One job that can never fit freezes the whole line

**Today.** From 16:15 to 16:48 nine jobs stood still behind one full check. The guard asks 7000 MB (plus 1000) for it
(`tools/heavy.sh:52`, carried to Linux by line 74). After 480 seconds a waiting job goes before all younger ones (`older_waits`,
lines 198 to 215). The only "could it ever fit" test is against the PC's total memory, 9946 MB, so 8000 passes. Cost: roughly
4 to 5 job-hours in one half hour. The rule in `docs/helper-brief.md:46` is only words.

**Fix.** In `tools/heavy.sh`: (1) refuse a full test run started from `~/gameboy-work/helper-*` with a clear message; (2) let an old job
block younger ones for at most 5 minutes, then let them through for 5; (3) lower the full-check ask (table below). Add a test to the
guard's own test file. **Size** small. **Model** Opus. **Risk**: with (2) a big job may wait longer; run the full check at a quiet time.

The same problem in a smaller form: two helpers ran their own loop of many Godot starts inside ONE guarded call, so those starts skipped
the line. Fix: scripts that loop must guard each start themselves (`tools/storm/`, the callers of `tools/godot.sh`). Small, Sonnet.

### 3. Memory asks are too low for most Linux jobs, too high for the full check and Blender

**Today.** On 31 December the peak was above the ask in 62 of 63 content checks, 33 of 40 single test files, 178 of 233 "other" jobs
(helpers' own scripts) and 34 of 102 several-file test runs. The watchdog killed 27 jobs (code 76); those runs (1.3 job-hours) were lost
and then stood in line again. The content check grew from a median of 1933 MB (all days) to 3035 MB after 13:00 as the game grew, while
`CONTENT_MB` stayed 1900 (`tools/heavy.sh:44`). `tools/anim/sheet.sh`, which today's handoff tells helpers to use for stills, is not
listed in the guard, so it asks 2000; one killed run held 4004 MB.

**Fix.** Set the numbers in the table below and add `*anim/sheet.sh*` to the film-like list (ask 4200). Better, as a second step: the
guard works out each ask itself from the p90 of the last 30 successful runs of that kind, between a floor and a ceiling. Also write the
command itself into the peaks list, because "other" is a third of all jobs and nobody can tell what they were.
**Size** small (numbers), medium (self-adjusting). **Model** Sonnet, checked by Opus. **Risk**: higher asks let fewer jobs start at once.
Given finding 1 that costs less than it seems.

#### Right-sized memory asks (MB, before the 1000 spare)

Peaks from successful runs on 31 December unless noted. The peak adds up every process of a job, so shared memory can be counted twice.

| Kind of job | Jobs measured | Median | p90 | Biggest | Asks now | Suggested ask |
|---|---|---|---|---|---|---|
| One test file | 39 | 2305 | 2429 | 3047 | 2000 | 2400 |
| Several test files in one call | 91 | 2509 | 3197 | 3469 | 2450 to 2700 | 3100 (raise the cap `TESTS_MAX_MB` from 2700) |
| Content check | 63 | 2303 | 3042 | 3283 | 1900 | 2800 |
| Import | 62 | 795 | 2489 | 3102 | 2100 | 2500 |
| Other (helpers' own scripts) | 218 | 2486 | 4258 | 7521 | 2000 | 3000, and name the big ones (`sheet.sh` 4200) |
| Blender (Linux) | 40 | 598 | 1702 | 2380 | 2000 | 1700 |
| Battle test file alone (all days) | 63 | 2029 | 2042 | 2411 | 2100 | 2400 |
| Content registry test alone (all days) | 49 | 1932 | 1969 | 2304 | 2000 | 2200 |
| Face sheet (all days) | 11 | 3808 | 3868 | 3893 | 4200 | 3900 |
| Full check or all tests, Linux (all days) | 11 | 4508 to 4957 | 4660 to 4987 | 6633 | 7000 (8000 with spare) | 5500 (6500 with spare). The one 6633 run relies on the watchdog |
| Film on the processor (all days, a film now refuses this route) | 37 | 5755 | 6703 | 7457 | 4200 | 6700 if anyone still uses it |
| Film on the graphics card (Windows memory) | not measured by this list | | | 2051 (27 December, `docs/testing.md`) | 2100 | keep |

### 4. A large share of running time ends in failure

**Today.** Of 52 job-hours run on 31 December, about 20 ended with an error code. Some of that is useful (a test that finds a fault).
The clear waste: 28 jobs hit a time limit (3.5 job-hours, of which 21 graphics-card films took 3.2 hours of the one film place), 27 were
killed for memory (1.3), 26 were cancelled (2.4).

**Fix.** (a) Finding 3 should remove many of the memory kills. (b) For films, `tools/heavy.sh` should set the limit from what else is running, and the
film recorder should run at normal priority (already queued). (c) A cheap first step before any Godot job: check that the named scripts
parse and the files exist, so a typing slip fails in seconds and not after a 2-minute load. **Size** small to medium. **Model** Sonnet.
**Risk** low. I did not read the failed jobs' logs, so how much of the 20 hours is avoidable is unknown.

### 5. After a join, every folder has to import again

**Today.** A freshly joined hero must be imported in each checkout before its tests can load it. The main folder's import waited from
16:25 to about 17:20 (results page). Imports after 13:00 waited a median 1078 seconds and ran about 190.

**Fix.** (a) The join script (below) queues the main folder's import at once. (b) `tools/worktree.sh next` also copies the freshly
imported files from the main folder's `.godot/imported` before the helper starts, so Godot finds them done (`worktree.sh new` already
copies a cache this way, lines 41 to 46; `next` does not). **Size** small. **Model** Sonnet. **Risk**: untested for a new hero; if it
fails, Godot just imports as before. Fits well with finding 1a.

### 6. The coordinator does many steps by hand, against a slow disk and long files

**Today.** 257 commits on 31 December; 59 are joins or merges and 72 are "Queue" or "Morning page" commits. `docs/queue.md` is
120 KB (about 30,000 tokens, the pieces of words a model is billed for, each time it is read whole). Each git step in the main folder reads the slow disk (`git status` 8.9 s).
A join plus push was reported at over 2 minutes; I did not time it.

**Fix.** The scripts listed below; move DONE rows and old sections of the queue into `docs/queue-done.md`; try
`git config core.untrackedCache true` in the main folder (git remembers which folders had no new files). **Size** small each.
**Model** Sonnet. **Risk**: low. The config change is to the owner's repo settings, so say so on the results page.

### 7. Helpers hand in late and hit turn limits

**Today.** Repo helper types stop at 70 turns (`.claude/agents/implementer.md:8`, `implementer-hard.md:8`), while the brief plans for
about 60. One helper stopped at 14:05 with its build script edited but never run. Helpers start jobs with `HEAVY_WAIT=3000` (50
minutes, `docs/helper-brief.md:39`), and reports wait behind the line. From 14:03 to 14:18 and longer, none handed in.

**Fix.** In `docs/helper-brief.md`: commit and write a short "where I am, next command" note by turn 50; if a job is still waiting and
there is no other work, report right away with the command (line 30 already says this; make the wait there 10 minutes, not 50). Keep the
70 limit: a fresh helper is cheaper than a very long one. **Size** small. **Model** Sonnet. **Risk**: the coordinator runs more commands.

### 8. Small friction: the same settings typed in every command

**Today.** Each helper must set five settings again in every command (`docs/helper-brief.md:39-43`); forgetting `GODOT_BIN` means the
job asks for Windows memory and never starts.

**Fix.** `tools/heavy.sh`: when started inside `~/gameboy-work/<name>` and `GODOT_BIN` is unset, use the Linux Godot, and set
`CAPTURE_MIRROR_DIR` from the folder name. **Size** small. **Model** Sonnet. **Risk**: low.

## Coordinator steps one command could do

| Command | Does |
|---|---|
| `tools/join.sh <folder>` | `worktree.sh join`, `git push`, then queue the main folder's import in the background (keeping its place in line), and report the joined commit |
| `tools/status.sh` | For each folder: unsaved files, commits not in main, what it has waiting or running in the guard, usage line, free memory, disk pressure |
| `tools/queue_set.sh <row> <state> "<note>"` | Changes one queue row's state without reading the whole file, and commits it |
| `tools/page_add.sh <section> "<text>"` | Adds lines to today's results page and commits it together with the queue |
| `tools/start_folder.sh <folder>` | `worktree.sh next` (or merge main if it holds unfinished work), copy imported files, print the lines the helper's brief needs |

## Where the helper brief and the manual disagree or repeat

| Subject | `docs/helper-brief.md` and other pages | Manual (`.claude/skills/night/SKILL.md`) | Suggestion |
|---|---|---|---|
| How many helpers | Today's handoff and this audit's brief: up to 16 | "At most ten" (line 31); `docs/workflows.md` also says ten | One number, in the manual |
| Which model first | Handoff: "the strongest model first"; the queue's 13:47 note: the cheapest that does it well | "Smallest that gets it right" | Delete the handoff's table after the shift |
| Turns per run | "About 60" (line 13); helper types stop at 70 | "About 60" | Say "stop at 60, hard limit 70" |
| Owner's unsaved files | Lists five files "on 27 December" (line 33); the main folder had no unsaved files at the start of this audit, so the list bans work for no reason | "Named in every brief" | Delete the dated list; each job lists them |
| Waiting | "Don't sit waiting on a queue" (line 30) beside `HEAVY_WAIT=3000` (line 39) | "No helper waits on a queue" | One rule with a number of minutes |
| Film length | "About 25 seconds each" (line 53) | (none) | Measured median 156 seconds across 31 December, 57 after 13:00. Correct it |
| Full check memory | "The guard asks 8000 MB" | (none) | The owner's private memory notes say 4700 MB; the guard says 7000 + 1000. Fix the guard (finding 2) |
| Repeated in both | Two runs, about 8 films, small review films, tests once at the end, exit codes 75, 76, 124, lessons page | Same | Keep them in the brief; the manual points to it |

## Queue rows to add

The queue already has a row for the stuck line (F11); the first row below widens it, so replace F11 with it. F12 and up are unused.

| Item | State | Model | Needs |
|---|---|---|---|
| F11 The memory guard's line stands still behind one big job, and its asks are wrong | READY | Opus | One helper on `tools/heavy.sh`. Refuse a full check in a helper folder; an old job blocks younger ones 5 minutes at most; new asks from `docs/research/2026-12-31/workflow-audit.md`; list `tools/anim/sheet.sh`; write the command into the peaks list. Done when the guard's tests pass, with one new test for the stuck line |
| F12 Work folders share their game files | READY | Opus | First a test on two folders (cold content check time before and after; an import in one must not change the other). Then `tools/worktree.sh`. Done when two folders share the files and the times are written down |
| F13 One command to join, push and import | READY | Sonnet | `tools/join.sh`; `tools/worktree.sh next` copies the main folder's imported files. Done when one real join runs through it |
| F14 The guard holds back when the disk is stuck | READY, after F11 | Opus | Measure `/proc/pressure/io` against job run times first, then choose the limit. Done when the limit and its measurement are in `tools/heavy.sh` |
| F15 Helper brief and manual agree | READY | Sonnet | The "disagree or repeat" table in the audit. Done when each subject is said once |
| F16 Scripts set their own settings and guard each Godot start | READY, after F11 | Sonnet | Default `GODOT_BIN` and `CAPTURE_MIRROR_DIR` in work folders; looping scripts in `tools/` guard each start |
| F17 Short queue | READY | Haiku | Move DONE rows and past sections to `docs/queue-done.md`, keep every open row. Done when `docs/queue.md` is under 40 KB |
| F18 A faster disk for Linux | LOCKED (needs the owner) | none | Everything runs from one spinning disk; C: (the fast one) has 7 GB free. The owner decides: buy an SSD, or free space on C: |
