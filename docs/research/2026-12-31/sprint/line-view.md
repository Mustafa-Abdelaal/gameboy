# A one-screen view of the line for heavy programs (`tools/line.sh`)

> **Read this first.** `tools/line.sh` is a new read-only command that shows, in one second, which heavy jobs (Godot, Blender, films) are running, which are waiting and for how long, and whether memory or the disk is the hold-up.
> Verdict: it works on the live machine (tested 23:47 on 31 December 2026: 2 jobs running, 21 waiting, disk stalled).
> Next step: add the proposed line at the bottom to the night manual, so the coordinator looks at it before handing out Godot work.

## Why it exists

Up to 17 helpers (background agents, each in its own copy of the project under `~/gameboy-work/<name>`) queue for heavy programs through the guard script `tools/heavy.sh`. Tonight jobs waited one to two hours and the coordinating session could only piece the line together by hand from `ps` (the Linux list of running programs).

## How to run it

| Command | What you get |
|---|---|
| `tools/line.sh` | One screen. Took 1.0 second with 21 jobs waiting. |
| `tools/line.sh --windows` | Also asks Windows how much memory is free. Took 4.2 seconds tonight (it gives up after 5), so it is off unless asked for. |
| `tools/line.sh --json` | The same facts as JSON (a text format programs read), for scripts. |
| `tools/line.sh --watch 30` | Prints the screen again every 30 seconds until Ctrl+C. |

Files: `tools/line.sh` (a three-line wrapper) and `tools/line.py` (the program). It only reads `/proc` (the folder where Linux describes every running program) and the small notes `tools/heavy.sh` keeps in `/dev/shm/gameboy-queue` (a folder held in memory). It writes nothing, takes no lock, sends no signal, and scans no folder on the disk.

## One real output (31 December 2026, 23:47)

```
Heavy-program line at 23:47:43
Memory: Linux 5704 of 9946 MB available, swap 3855 MB free
Memory pressure: busy (6% of the last 10 s lost waiting for memory, 22% over a minute)
Disk stall:      stalled (44% of the last 10 s lost waiting for the disk, 45% over a minute)

RUNNING (2)
  helper-17              model pipeline (Blender, then import)   44 min   3026 MB now, peak 3357
  check                  film on the graphics card               10 min     12 MB now, peak 33

WAITING (21), longest first
  helper-15              test run (2 files or folders)           72 min  too little Linux memory: needs 3100 + 1000 MB
  helper-13              Godot script check_import.gd            59 min  another job of its own folder runs first
  helper-15              test run (2 files or folders)           56 min  another job of its own folder runs first
  helper-18              test run (7 files or folders)           48 min  too little Linux memory: needs 3100 + 1000 MB
  helper-12              content check                           46 min  too little Linux memory: needs 2800 + 1000 MB
  ...s/814705318188/scra Godot script record.gd                  42 min  too little Linux memory: needs 3000 + 1000 MB
  helper-11              content check                           41 min  too little Linux memory: needs 2800 + 1000 MB
  helper-11              Godot script check_boss.gd              41 min  another job of its own folder runs first
  helper-13              Godot script ready_check.gd             36 min  too little Linux memory: needs 3200 + 1000 MB
  helper-16              content check                           36 min  too little Linux memory: needs 2800 + 1000 MB
  helper-16              test run (one file or folder)           36 min  too little Linux memory: needs 2400 + 1000 MB
  helper-5               import                                  33 min  too little Linux memory: needs 2500 + 1000 MB
  helper-19              model pipeline (Blender, then import)   19 min  too little Linux memory: needs 4200 + 1000 MB
  helper-2               import                                  13 min  too little Linux memory: needs 2500 + 1000 MB
  helper-13              film                                    10 min  the one film place on the graphics card is taken
  helper-6               still picture                            8 min  the one film place on the graphics card is taken
  helper-2               test run (7 files or folders)            8 min  too little Linux memory: needs 3100 + 1000 MB
  helper-2               test run (4 files or folders)            8 min  too little Linux memory: needs 3100 + 1000 MB
  ...1000/s/814705318188 Blender                                  8 min  too little Linux memory: needs 1700 + 1000 MB
  helper-10              balance simulation                       7 min  too little Linux memory: needs 3000 + 1000 MB
  helper-8               Godot script build_library.gd            1 min  too little Linux memory: needs 3000 + 1000 MB

Advice: disk stalled: start no new Godot work, it would only slow the 2 running and 21 waiting jobs.
```

With `--windows` the memory line also said `Windows 2115 MB free`.

## What that output tells us about tonight (the finding worth acting on)

1. **Only 2 jobs ran while 21 waited, and 5704 MB of Linux memory was available.** A content check asks for 2800 + 1000 MB, so by the memory rule alone it fitted. So memory was not the real hold-up at that moment. The likely causes, not proven here: the guard's own rules (it refuses to start anything while memory pressure over the last 10 seconds is above 10, `tools/heavy.sh:286`; after each start nobody else starts for 15 to 60 seconds, `tools/heavy.sh:140`; in every other 5-minute turn old jobs hold younger ones back, `tools/heavy.sh:243`; and it adds 1000 MB to every ask while swap, the disk space Linux uses when memory is full, is nearly used up, `tools/heavy.sh:162`, though swap had 3855 MB free here), on top of a disk so overloaded (44% stall) that each job that does start takes very long to load. Fix size: medium, and it needs a look at the guard with real timings, not Godot.
2. **helper-17's model pipeline had run 44 minutes.** A pipeline normally takes minutes. On a stalled disk one long job keeps memory that the whole line waits for.
3. **Several helpers queue three or four jobs at once** (helper-2: four, helper-13: three, helper-11, helper-15 and helper-16: two each). Jobs of one folder mostly run one after another, so the extra ones only make the line longer.

## How it classifies jobs

**Running** comes from the note `tools/heavy.sh` writes when it starts a job (`/dev/shm/gameboy-queue/jobs/<process number>.<start time>.<pool>.job`, written at `tools/heavy.sh:327`). The note holds the helper folder and the command. The tool checks that the process is still the same one (same number and same start time, as the guard does), then adds up the memory of that process and everything it started. "peak" is the highest the guard's watchdog saw. A Godot or Blender that belongs to no such note is listed too, marked "started outside the guard"; its folder comes from its `--path` or its working directory.

**Waiting** is every `heavy.sh` process that has not started its job. Its folder is its working directory. How long it has waited comes from the guard's notes, so a job that retries with `HEAVY_SINCE` keeps its true waiting time. Why it waits:

| What the tool finds | What it prints |
|---|---|
| A ticket in a folder's line (`folder_....lock.q/`) | "another job of its own folder runs first" |
| A ticket in the graphics-card line | "the one film place on the graphics card is taken" |
| A note in `needs/` (written when the guard last found too little Linux memory) | "too little Linux memory: needs N + 1000 MB" |
| None of these | "about to start, or waits for Windows memory, a big game to close, or its turn to start" |

**Kind of job** is read from the command text: full check, content check, test run (with the number of files), model pipeline, Blender, import, sheet of still pictures, still picture, film, film on the graphics card, balance simulation, or "Godot script <name>".

**Verdicts.** Memory pressure (the share of time programs lost waiting for memory): calm up to 3, busy up to 10, stalled above 10, because 10 is where the guard stops starting jobs. Disk stall (the same, for the disk): calm up to 10, busy up to 25, stalled above 25. The disk limits are my guess from tonight's numbers (31 to 45 all evening), not measured against job run times.

**Advice**, first match wins: memory stalled; disk stalled; jobs already waiting for Linux memory; no room for the smallest job; otherwise "room for ..." the biggest kind of job that fits in available memory minus the 1000 MB reserve.

## What it can't see

- **The exact reason for a memory wait.** The guard writes a note the first time it finds too little memory and keeps it while the job waits. It writes nothing when it then holds the job back for another reason (pressure above 10, an older job going first, others starting, a big game on Windows, too little Windows memory). So "too little Linux memory" means "it was short of memory when last noted". The guard prints the true reason only to the helper's own log. A small change to `tools/heavy.sh` (write `$why` into the note file) would fix this; not done, because the brief said not to change it.
- **Windows programs.** A film on the graphics card runs in the Windows `Godot.exe`, so its memory shows as about 12 MB (only the Linux side). Windows free memory needs `--windows`.
- **Memory a job still has to grow.** The guard subtracts what loading Godots will still take (`wsl_growing`, `tools/heavy.sh:159`); this tool shows plain available memory, so its "room for" is a little optimistic right after a start.
- **Which helper agent** owns a job whose folder is not a helper folder (a scratch folder shows as a shortened path).
- **Whether a running job is stuck.** It shows minutes and memory, not progress.

## Proposed line for the night manual

> Before handing any helper Godot work (tests, imports, checks, films), run `tools/line.sh` and read its last line. If it says the disk is stalled or jobs already wait for memory, give out only work that needs no Godot (reading, planning, writing content files, briefs), and tell each helper to queue one heavy job at a time. Run it again every 10 minutes while helpers wait.

## Not checked

- No run with zero jobs on the real queue (jobs were always running). Tested instead by pointing it at a queue folder that does not exist: it printed without error.
- `--watch 2` was run for 5 seconds only (it printed two screens); not left running for a long time.
- Jobs on the Windows Godot in the main folder (`pool=win` tests): none ran tonight, so their display is untested.
- The disk verdict limits (10 and 25) are not tuned against real job durations.
- Why 21 jobs waited with 5704 MB available: causes above are read from the guard's code, not confirmed in its logs.
- No git, no Godot, no tests were run, as the sprint rules say. The two new files are not committed.
