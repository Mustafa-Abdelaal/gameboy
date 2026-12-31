# How the day shift worked, and what to change (31 December 2026, measured about 19:15)

> **Read this first.** Helpers spent far longer waiting for Godot (the game engine) than running it, and about half of the running time
> ended in a failure or a stop. Finished work also sat 4 to 128 minutes before joining the game. Cheapest first fix: every helper folder
> uses the newest memory guard.

This page adds to `workflow-audit.md` (same folder, written earlier today). That one covers the slow disk and shared files between
folders; this one covers the shift itself.

## Words used here

- **Helper**: an AI agent that does one job in its own copy of the project, its **work folder**.
- **Branch**: that folder's own line of saved changes. A **commit** is one saved step. **Main** is the copy of the game you play.
- **Join**: adding a branch into main. A **clash** is when both sides changed the same lines and someone has to choose by hand.
- **Guard**: `tools/heavy.sh`, the script that makes heavy programs wait until memory is free.
- **Job-hour**: one job waiting or running for one hour. Ten jobs waiting for an hour are ten job-hours, so these exceed clock time.
- **Film**: a short video of the game, recorded to check a move. **Import**: Godot reading new files and converting them.

## Where the time went

### The line for heavy programs, 13:00 to 19:13

From the guard's list of finished jobs, `~/.cache/gameboy-heavy-peaks.tsv`.

| Kind of job | Jobs | Waited (job-hours) | Ran | Half waited under | 9 in 10 waited under | Ended non-zero |
|---|---|---|---|---|---|---|
| Other (mostly helpers' own scripts) | 79 | 15.1 | 7.6 | 7 min | 30 min | 36 |
| Several test files | 40 | 10.8 | 3.6 | 13 min | 40 min | 24 |
| Import | 19 | 5.8 | 1.0 | 18 min | 38 min | 1 |
| Blender (the 3D program) | 14 | 4.3 | 0.6 | 14 min | 37 min | 2 |
| Film on the graphics card | 63 | 3.6 | 3.0 | 31 s | 11 min | 11 |
| Content check (checks the game data) | 18 | 2.1 | 0.9 | 9 min | 12 min | 9 |
| One test file | 2 | 0.1 | 0.2 | 8 min | 8 min | 1 |
| **All** | **235** | **41.8** | **16.8** | **6 min** | **30 min** | **84** |

- "Picture" jobs have no kind of their own in this list up to now; they sit inside "Other".
- "Ended non-zero" includes real test failures, which are useful results. The next table separates the pure waste.
- More than half the jobs (134 of 240, counted a few minutes later) waited over 5 minutes. That is how long a waiting helper's saved
  conversation lasts before loading it again costs usage.
- Whole day, for comparison: 796 jobs, 95.6 job-hours waiting, 55.2 running. Films were 28.7 of that waiting, but only 3.6 since 13:00.
  **The day-shift page's "a film is the slowest step" is no longer true.** Since 13:00 the one film place was busy 12 to 57 minutes an hour.

### Jobs that were stopped, 13:00 to 19:13

| Why it stopped | Jobs | Running time thrown away |
|---|---|---|
| Memory ran low and the guard's watcher stopped it (code 76) | 26 | 2.9 h |
| Ran past its time limit (code 124) | 11 | 1.5 h |
| Ended by a stop signal (code 143) | 7 | 0.8 h |
| **All stops** | **44** | **5.2 h of 16.8 (31%)**, after 10.2 job-hours in line |

- One job (`tools/pipeline.sh hsr jingliu ...`, the script that brings a hero in) asked for 2,100 MB and held **8,269 MB** at 19:15.
- Times refused as "busy" (code 75) or "not allowed in a helper folder" (code 77): **not measurable**, the guard writes neither down.
- Since the guard was improved at 18:47, 3 of 15 jobs were stopped for memory. Too few to judge.
- **11 of 18 helper folders still run an old copy of the guard**, because each runs its own (I left out `helper-18`, still being made).
  Only 5 of today's 802 rows say which command ran, for the same reason, so "Other" cannot be broken down.

### Joins

"Sat" is the time from the branch's last own commit to the join. A commit is the earliest I can prove work was finished.

| Joined | Folder | Own commits, first to last | Sat |
|---|---|---|---|
| 15:49 | helper-2 | 03:51 to 15:06 | 43 min |
| 16:15 | helper-15 | 15:29 to 15:34 | 41 min |
| 17:09 | helper-10 | 15:09 to 16:35 | 34 min |
| 17:14 | helper-2 | 15:56 to 17:13 | 1 min |
| 17:32 | helper-16 | 14:22 to 17:24 | 8 min |
| 17:33 | helper-6 | 13:48 to 17:28 | 5 min |
| 17:41 | helper-16 (again) | same commits | 17 min |
| 18:46 | check | 17:59 to 18:41 | 5 min |
| 18:48 | helper-15 | 16:40 (one commit) | 128 min |
| 19:08 | helper-17 | 19:04 | 4 min |

Together 286 minutes; half sat under 13 minutes.

| Hour | 13 | 14 | 15 | 16 | 17 | 18 | 19 (to 19:14) |
|---|---|---|---|---|---|---|---|
| Commits now in main, by the hour they were made | 10 | 9 | 9 | 10 | 14 | 19 | 6 |
| Joins | 0 | 0 | 1 | 1 | 5 | 2 | 1 |

### Clashes if each open branch were joined now (19:16)

13 of the 18 open branches join cleanly. Five clash:

| Branch | Behind main (commits) | Clashing files |
|---|---|---|
| helper-5 (Jingliu) | 83 | `content/run/run.tres`, `content/meta/meta.tres`, `docs/assets.md`, `tests/integration/test_hidden_heroes.gd` |
| helper-14 | 220 | three hero skin files (Kenshiro, Sonic x2), `docs/animation/flow-and-impact.md`, `docs/assets/kenshiro.md`, `docs/assets/sonic.md` |
| helper-1 (from 30 December) | 348 | `content/skins/shirou_default.tres` |
| helper-3 (from 30 December) | 364 | `docs/assets.md` |
| helper-8 | 7 | `.claude/skills/animate-moves/SKILL.md` |

No file clashes in more than two open branches, so the fix is by type of file:

| File | How to stop the clash for good |
|---|---|
| `docs/assets.md` (2 branches; 4 open branches edit it) | Delete the hero list (the folder `docs/assets/` already is the list), or have a script write it |
| `content/run/run.tres`, `content/meta/meta.tres` | One small file per hero (stats, price, weapon, "in the run", "in the starting list") that the game reads from a folder. Changes code |
| `tests/integration/test_hidden_heroes.gd` | Work out "finished heroes" as all heroes minus the short unfinished list, so a new hero needs no edit |
| `docs/animation/flow-and-impact.md` | One lessons file per hero; the main page holds only shared rules |
| Hero skin files and hero asset lists | One helper per hero at a time, and join or drop old branches the same day |
| `pipeline/board.json` (no clash now; 3 folders hold unsaved copies) | It is built by `tools/pipeline/board.py`: helpers never commit it, the join step rebuilds it |

Among today's 64 joins, the files where the result differed from both sides most often (some were combined automatically) were
`game/content/content_validator.gd` (4), `content/run/run.tres` (3), `game/run_ui/run_screen.gd` (3) and three more at 3 each.

### Folder age (19:16)

Unsaved = lines of `git status --short`; one line can be a whole new folder.

| Folder | Behind | Own commits not joined | Unsaved |
|---|---|---|---|
| helper-3 / helper-1 | 364 / 348 | 3 / 3 | 0 / 0 |
| helper-14 | 220 | 5 | 3 |
| helper-9 / helper-7 | 128 / 122 | 3 / 1 | 0 / 0 |
| helper-12 | 83 | 10 | 31 |
| helper-13 | 83 | 2 | 52 |
| helper-5 | 83 | 3 | 47 |
| helper-10 | 47 | 1 | 10 |
| helper-6 | 37 | 2 | 4 |
| helper-16 | 29 | 1 | 5 |
| check | 10 | 1 | 0 |
| helper-4 / helper-8 / helper-2 / helper-15 | 8 / 7 / 7 / 7 | 12 / 11 / 0 / 0 | 0 / 10 / 5 / 0 |
| helper-11 | 2 | 5 | 0 |
| helper-17 | 1 | 0 | 12 |
| helper-18 | 1 | 0 | being made (12,093 lines, not real changes) |

Helpers were still working while this was measured, so some of these are only minutes old.

## The five changes that would save the most time next shift

| # | Change | Where | What it would have saved today | How hard |
|---|---|---|---|---|
| 1 | **Every folder uses main's guard**: run `/mnt/f/Projects/gameboy/tools/heavy.sh` from inside the work folder. Fixes then reach helpers at once, and every job records its command | `docs/helper-brief.md`, both shift manuals | Not exact. 11 of 18 folders missed today's fixes, including the higher memory ask for still pictures. Part of the 26 memory stops (2.9 h running) | Easy. Try one job first |
| 2 | **Right memory asks for hero-import scripts** (`pipeline.sh`, `import_clip.sh`) and record busy and refused turns too | `tools/heavy.sh` | "Other" jobs: 15.1 job-hours waiting, 12 memory stops. One asked 2.1 GB and held 8.3 GB | Easy to medium |
| 3 | **One join command, run as soon as a helper hands in**: take main into the branch, rebuild `board.json`, run the content check and the run's tests, join, push, import | new `tools/join.sh` (queue row F13), `.claude/skills/night/SKILL.md` | Up to 286 minutes of finished work sitting (13 min typical, 128 at worst). Also a test that has failed on main since 17:14 | Medium |
| 4 | **Cap helpers that need Godot at about 6**; extra helpers only read, plan and write | both shift manuals, "Lanes" | Much of 41.8 job-hours in line. It adds no finished work, but saves usage on reloading after waits over 5 minutes (134 of 240 jobs). 6 is my guess, not measured | Easy |
| 5 | **Shared lists become automatic or per hero** (table above) | `docs/assets.md`, `test_hidden_heroes.gd`, then `run.tres` and `meta.tres` | Clash-solving time is **not measurable** from disk. It would remove 4 of 4 clashes on the Jingliu branch | Two easy, one medium |

## Rules that today's numbers show to be wrong, missing or too slow

| File | Rule | Problem | Better |
|---|---|---|---|
| Day handoff | "A film is the slowest step", "Three helpers at most on film work" | Was true overnight. Since 13:00 the typical film waited 31 s; several tests waited 13 min | Limit Godot-using helpers as a whole (change 4) |
| Day handoff | "Up to 16 helpers" | At 14:18 about 15 heavy jobs stood in line while 2 or 3 ran | Change 4 |
| `night/SKILL.md` | "At most ten helpers" | The handoff says 16; neither is based on how many Godot jobs fit (about 3) | One number, in one place |
| `night/SKILL.md`, finish an item | Join gate is "test files its changes touch" | A run test broke on main when Acheron and Kafka joined: a data change broke a test nobody had touched | Any change to hero data also runs `tests/unit/run` |
| `night/SKILL.md`, finish an item | The coordinator runs the tests again before joining | The helper already ran them; a test call typically waited 13 min | Run again only if main changed the same area since |
| `helper-brief.md` | "Never merge" | Branches were up to 364 commits behind, and clashes land on the coordinator at the end | A safe `tools/worktree.sh catchup` helpers may run before reporting |
| `helper-brief.md`, shared files | Lists only sound, subtitle and asset files | `run.tres`, `meta.tres`, `docs/assets.md`, the hidden-heroes test are the ones clashing | Name them, until change 5 |
| `helper-brief.md`, report | The report exists only as the helper's last message | Several were reported as never arriving (not provable from disk) | Also save it as `HANDBACK.txt` in the work folder, which the coordinator reads |
| `helper-brief.md`, heavy programs | Set four settings again in every command | Easy to forget; the wrong memory pool then applies | Work folders set them by default (queue row F16) |
| All three | Nothing about old branches | Two branches from 30 December still hold 3 commits each | At the start of a shift, join or write off every branch older than a day |

## Not measured

- Reports that never reached the coordinator: nothing on disk records them.
- When a helper really finished (commit times stand in), and time spent solving clashes by hand.
- Refused or "busy" turns, and waiting before a retry: the list only counts the final try's wait, so waiting is **undercounted**.
- What the "Other" jobs were: the command is missing for almost all of them.
- No Godot was run, so no change above has been tried.

## Work rows

| id | What to do | State | Size | Done when |
|---|---|---|---|---|
| WF1 | Helpers call main's `tools/heavy.sh` (change 1) | READY | Small | The brief and both manuals say so, and a job from a work folder shows its command in the list |
| WF2 | Memory asks for import scripts; write down busy and refused turns | READY | Small | The script that held 8.3 GB either asks for that much or is split into steps that each fit their ask; a test shows a "busy" row being written |
| WF3 | `tools/join.sh` (extends queue row F13): catch up, rebuild `board.json`, checks, join, push, import | READY | Medium | One real join goes through it with no hand steps |
| WF4 | `tools/worktree.sh catchup` for helpers, and the brief allows it | READY, after WF3 | Small | A branch behind main takes it in; on a clash it stops and changes nothing |
| WF5 | One limit on Godot-using helpers in both manuals; drop the outdated film sentence | READY | Small | The number stands in one place |
| WF6 | Join gate: hero data changes also run `tests/unit/run` | READY | Small | Written in the manual, or done by `tools/join.sh` |
| WF7 | `docs/assets.md` without a hero list; hidden-heroes test without a finished list | READY | Small | Adding a hero touches neither file |
| WF8 | One file per hero instead of the shared lists in `run.tres` and `meta.tres` | READY, after today's hero branches are joined | Medium | Two new heroes on two branches join with no clash |
| WF9 | Helpers save their report as a file in their folder | READY | Small | The brief says so, the manual reads it, and the file is never committed |
| WF10 | Join or write off the old branches (`helper-1`, `helper-3`, `helper-14`, `helper-7`, `helper-9`) | READY, coordinator | Small | Each is joined, or listed in the queue with why it stays |
