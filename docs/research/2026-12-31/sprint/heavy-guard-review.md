# Review of the scripts every helper depends on (31 December 2026)

> **Read this first.** A code review, by reading only, of `tools/heavy.sh` (the guard that lets heavy programs such as Godot start only when memory allows), `tools/wait_for.sh`, `tools/join.sh`, `tools/worktree.sh` and `tools/agent_watch.sh`. Nothing was run and nothing was changed.
> **Verdict:** the memory logic is careful, but the guard is blind to a stalled disk, and while it holds the one "who may start now" lock it calls two Windows programs with no time limit. On a slow disk that makes the whole line crawl.
> **Next step:** do fixes 1 to 3 in the "Fix these first" list at the bottom (all small, none needs Godot to check).

Words used here:
- **Lock**: a file that only one program can hold at a time; the others wait for it.
- **Ticket**: the small file a waiting job leaves in the line so the oldest goes first.
- **Disk stall**: programs standing still because the disk can't keep up. Linux reports it in `/proc/pressure/io` as a number from 0 to 100 (`some avg10` = share of the last 10 seconds in which at least one program waited for the disk).

Every fix below is a proposal. Sizes: small = a few lines, medium = up to about 30 lines.

---

## A. `tools/heavy.sh` (the guard)

### A1. Windows programs are called with no time limit while holding the lock everyone needs (real bug, the likely cause of tonight's pile-up)

`tools/heavy.sh:179` and `:167`:

```bash
win_free() { powershell.exe -NoProfile -Command "[int]((Get-CimInstance Win32_OperatingSystem).FreePhysicalMemory/1024)" 2>/dev/null </dev/null | tr -dc '0-9'; }
...
g=$(tasklist.exe /FO CSV /NH 2>/dev/null </dev/null | awk ...
```

Both are called inside the `while :` loop after line 277 (`flock -w "$(left)" 9`), so the job holds `start.lock`, the one lock every job must take before it may even look at the memory. `powershell.exe` has to be loaded from the disk each time. Normally that is half a second. On a stalled disk it is many seconds, or it never returns. Every waiting job repeats this every 10 seconds (line 356), one after another through the same lock. So with ten jobs waiting, each look at the memory can cost a minute, and a job that could start sits behind nine that cannot. If one `powershell.exe` hangs, everybody ends with "BUSY: others are starting".

Fix (small, no Godot needed): a time limit, and keep the answer for a few seconds the way `game()` already does.

```bash
# before
win_free() { powershell.exe -NoProfile -Command "..." 2>/dev/null </dev/null | tr -dc '0-9'; }

# after
win_free() {
  local t="" f="" now; now=$(date +%s); { read -r t f < "$S/winfree"; } 2>/dev/null
  if [ $((now - ${t:-0})) -ge 5 ]; then
    f=$(timeout 8 powershell.exe -NoProfile -Command "..." 2>/dev/null </dev/null | tr -dc '0-9')
    echo "$now $f" > "$S/winfree.$$" && mv -f "$S/winfree.$$" "$S/winfree"
  fi
  echo "$f"
}
```

and in `game()` (line 167): `g=$(timeout 8 tasklist.exe /FO CSV /NH ...`. The answer must be dropped right after a job starts (`rm -f "$S/winfree"` next to line 319), or the next job would see memory that has just been given away.

### A2. The guard does not look at the disk at all (design gap)

`tools/heavy.sh:285-286` is the only pressure check:

```bash
press=$(awk '/^some/{sub("avg10=","",$2); print int($2)}' "${HEAVY_PRESSURE:-/proc/pressure/memory}" 2>/dev/null); press=${press:-0}
[ -z "$why" ] && [ "$press" -gt 10 ] && why="the machine is short of memory right now (pressure $press)"
```

When the disk is the hold-up, memory looks free, so the guard lets in one more Godot every 15 to 60 seconds. Each new one reads thousands of files and slows the others further. Films then run past their time limit (line 134-136) and their work is thrown away.

Fix (small, no Godot needed). Wait on disk stall only while another job of this line is running, so a stall caused by something else can never block the line for good:

```bash
# after line 286
io=$(awk '/^some/{sub("avg10=","",$2); print int($2)}' "${HEAVY_IO_PRESSURE:-/proc/pressure/io}" 2>/dev/null); io=${io:-0}
[ -z "$why" ] && [ "$io" -gt "${HEAVY_IO_MAX:-60}" ] && ls "$S"/jobs/*.job >/dev/null 2>&1 \
  && why="the disk is overloaded right now (stall $io of 100), and other heavy jobs still run"
```

60 is a first guess; log the number in the peaks list (a new last column) for one night, then set it from what was measured. `linux_jobs()` (line 174) is no use here because it skips Windows jobs, and those load the disk too.

### A3. A film stopped the hard way loses its exit code 124 (real bug)

`tools/heavy.sh:321` and `:350`:

```bash
exec timeout -k 15 "$max" "$@"
...
[ "$max" -gt 0 ] && [ $code = 124 ] && echo "STOPPED: this film ran over $max seconds. ..." >&2
```

`timeout -k 15` first asks the film to stop, and after 15 more seconds kills it. When it has to kill, `timeout` ends with 137, not 124. A Godot stuck on the disk is exactly the one that ignores the polite stop. The helper then sees 137 with no "STOPPED" line and cannot tell "film too long" from a crash.

```bash
# after
[ "$max" -gt 0 ] && [ $code = 137 ] && code=124
[ "$max" -gt 0 ] && [ $code = 124 ] && echo "STOPPED: ..." >&2
```

Small. Put it before the peaks list is written (line 347) so the list shows 124 too.

### A4. A newcomer beats a job that has waited for minutes (unfair ordering)

`tools/heavy.sh:356`:

```bash
flock -u 8; sleep 10; take_folder
```

A job that found no room sleeps 10 seconds and then looks again. A job that arrives fresh looks at once. So when memory comes free, the newcomer usually takes it. The rule that protects old jobs (`older_waits`, line 242) starts only after 480 seconds (`FAIR`), and only in every other 5-minute turn (line 243). Before that, order between folders is luck. Inside one folder there is a second hole: line 228 removes the ticket, and it is put back only after the 10-second sleep, so for those 10 seconds the old job is not in its folder's line at all and any job of the same folder, not only a smaller one, can pass it.

Fix (medium, no Godot needed): in `older_waits`, also give way to an older waiting job that would fit right now, whatever its age. It can start within 10 seconds, so nobody is held up for long:

```bash
# inside the for loop of older_waits, before the FAIR test (line 250)
[ $(( $(wsl_free) )) -ge $((n + 1000 + extra)) ] && [ "$n" -le "${linux_mb:-$mb}" ] && { echo "$p"; return; }
```

This must run in open turns too, so the early `return 0` on line 243 has to move below it. Check with two fake jobs and `HEAVY_MEMINFO` pointing at a made-up file.

### A5. The line cannot be seen (design gap)

`tools/heavy.sh:41`:

```bash
[ "$1" = --who ] && { running | cut -c1-200; exit 0; }
```

`--who` lists only the Godot and Blender programs that run. It does not show who waits, for how long, or why. Tonight nobody could see that jobs were piling up. The facts are all on disk already: `$S/jobs/*.job` (running, with folder and command), `$S/*.q/*` (waiting for a folder), `$S/needs/*` (waiting for memory, with the megabytes asked).

Fix (small): write the reason into the note, and print the three lists.

```bash
# line 301, before:  [ -n "$why" ] && : > "$note"
# after:             [ -n "$why" ] && echo "$why | $here | ${said:0:120}" > "$note"

# --who, after
[ "$1" = --who ] && { echo "RUNNING:"; cat "$S"/jobs/*.job 2>/dev/null | cut -c1-200
  echo "WAITING FOR MEMORY (oldest first):"; now=$(date +%s)
  for t in $(ls "$S/needs" 2>/dev/null | sort); do echo "  $((now - 10#${t%%.*}))s  $(cat "$S/needs/$t")"; done
  echo "WAITING FOR A FOLDER: $(ls "$S"/*.q 2>/dev/null | grep -c '^[0-9]')"
  echo "disk stall: $(sed -n '1p' /proc/pressure/io)"; running | cut -c1-200; exit 0; }
```

Note that `--who` must move below line 239 or build the paths itself. A job that waits for Windows memory has its note removed on line 317, so it would not be listed; write its reason to a second file if that matters.

### A6. Stopping `heavy.sh` leaves its Godot running (likely bug, not proven by a run)

`tools/heavy.sh:323`:

```bash
trap 'kill $pid 2>/dev/null' INT TERM
```

`$pid` is only the first program (for example `tools/test.sh`). Godot is its grandchild and does not get the signal. For films it works, because `timeout` stops its whole group. For tests, imports and Blender it does not: when a helper's command hits its time limit, `heavy.sh` dies, the folder lock is released, and Godot keeps running with its memory and its disk load, now invisible to the line except through `wsl_growing`.

```bash
# before
( echo 900 > /proc/self/oom_score_adj 2>/dev/null; ...; exec "$@" ) 6>&- 7>&- 8>&- 9>&- &
trap 'kill $pid 2>/dev/null' INT TERM
# after
setsid bash -c 'echo 900 > /proc/self/oom_score_adj 2>/dev/null; exec "$@"' _ "$@" 6>&- 7>&- 8>&- 9>&- &   # (keep the timeout branch)
trap 'kill -- -$pid 2>/dev/null' INT TERM
```

Medium, because `tools/heavy_watch.sh` (the watchdog, not read) finds the job by `$pid` and its start time; check it still does.

### A7. Short jobs get no place ahead of long ones (design gap)

Tickets sort only by the second they asked (line 210, `first()` on line 214). A 20-second content check that arrives one second after an 8-minute import in the same folder waits the 8 minutes. Suggested rule, with no starving: a long kind of job (film, full check, import, Blender) sorts as if it had asked 120 seconds later.

```bash
# before
ticket="$qdir/$(printf '%012d' "${HEAVY_SINCE:-$(date +%s)}").$me"
# after
late=0; { [ $film = 1 ] || [ $full = 1 ] || [ $imports = 1 ] || [ $other = 1 ]; } && late=120
ticket="$qdir/$(printf '%012d' "$(( ${HEAVY_SINCE:-$(date +%s)} + late ))").$me"
```

Small. Not urgent: films already have their own line per project copy.

### A8. Smaller things in `heavy.sh`

- **The copy step can eat the whole wait** (`:266-268`). `timeout "$t" capture_mirror.sh` may use all of the 540 seconds; the job then fails at once on line 277 with "BUSY: others are starting", which is not the real reason. Fix: say so (`why="the film's copy of the project took the whole wait"`).
- **`HEAVY_SINCE` is trusted as given** (`:210`, `:239`). A wrong value (0, or text) jumps the line or breaks `printf`. Fix: `case "${HEAVY_SINCE:-}" in *[!0-9]*|"") unset HEAVY_SINCE ;; esac`, and ignore values older than a few hours.
- **If Windows gives no answer, a Linux job starts anyway** (`:307`, `[ -n "$f" ] && ...`). After fix A1 a timed-out `powershell.exe` gives an empty answer more often. That is the safer choice for speed, but it skips the "leave Windows 500 MB" rule; at least print a warning.
- **"BUSY" goes to normal output, "STOPPED" and "REFUSED" to the error output** (`:225`, `:354` against `:56`, `:348`). A helper that keeps only one of the two loses half the story. Send all to the error output.
- **A command's own exit code 75, 76, 77 or 124 looks like the guard's.** Low risk; no fix proposed.

---

## B. `tools/wait_for.sh`

### B1. An old done-file gives a false "DONE" (stale state)

`tools/wait_for.sh:23-25` trusts any non-empty file. The recipe on line 11 says `rm -f` first, but a helper that forgets it gets "DONE exit=0" from the previous job at once and reports untested work as checked.

### B2. A job that died never wakes the waiter

If the background job is killed (the session ends, Linux runs out of memory), no done-file is ever written and every call says "STILL RUNNING" for ever.

One fix for both (small, no Godot needed): the recipe also writes the job's process number, and the waiter checks it.

```bash
# recipe, after
( echo $BASHPID > ~/.cache/helper-N-job.pid; tools/heavy.sh <command> > ~/.cache/helper-N-job.log 2>&1; echo $? > ~/.cache/helper-N-job.done ) &

# wait_for.sh, after line 23
pidfile="${1%.done}.pid"
if [ -s "$1" ] && [ -e "$pidfile" ] && [ "$pidfile" -nt "$1" ]; then echo "STALE: $1 is from an earlier job"; exit 3; fi
if [ ! -s "$1" ] && [ -s "$pidfile" ] && ! kill -0 "$(cat "$pidfile")" 2>/dev/null; then echo "GONE: the job ended without writing $1; read its log"; exit 4; fi
```

The first test must also sit inside the loop condition, or a stale file ends the wait early.

---

## C. `tools/join.sh` and `tools/worktree.sh`

### C1. Both assume the main folder is on the branch `main` (real gap)

`tools/join.sh:39,44,78` use the name `main`; `tools/worktree.sh:56` merges into whatever is checked out:

```bash
git -C "$MAIN" merge -q --ff-only "$branch" && echo "JOINED $branch: ..."
```

If the main folder is ever on another branch, the helper's work lands there, `join.sh` prints the hash of `main` (unchanged) and pushes the wrong branch, all with "JOINED".

```bash
# after, near join.sh line 28 and in worktree.sh join
[ "$(git -C "$MAIN" symbolic-ref --short -q HEAD)" = main ] || stop "$MAIN is not on the branch main"
```

Small.

### C2. Two joins at the same moment are not kept apart

`tools/join.sh:31-36` looks for `index.lock` and then works for many seconds; nothing stops a second `join.sh` in between. Git itself prevents damage, but the second run fails halfway with a raw git error. Fix (small): `exec 9>"$MAIN/.git/join.lock"; flock -w 120 9 || stop "another join is running"` at the top.

### C3. A failed listing of new files is read as "no new files"

`tools/join.sh:66`:

```bash
new="$(git -C "$dest" ls-files --others --exclude-standard | grep -vxF "${skip:-//}" | head -20)"
```

The exit code of `git` is lost in the pipe (the line has no `|| stop`, unlike line 65). If git fails here, for example on a locked index, `new` is empty and the join goes on. In practice `worktree.sh join` checks again with `saved` (line 24), so nothing is lost; still, take the list first: `all="$(git ... ls-files ...)" || stop "..."`, then filter. Small.

### C4. A helper folder that was interrupted while being made is stuck

`tools/worktree.sh:34` refuses when the folder exists. `new` takes about 8 minutes (longer tonight), and if it is stopped during the cache copy on line 46 the folder exists with half a cache. `new` says "already there", `next` accepts it and Godot re-imports everything. Fix (small): write a marker when done (`touch "$dest/.godot/.ready"` after line 46) and let `next` warn when it is missing.

### C5. The cache for a new folder may be copied from a helper that is importing right now

`tools/worktree.sh:43-45` takes the first `~/gameboy-work/*/.godot` in the alphabet, even when a Godot is writing into it. The copy can be half-written, and reading it adds load on a busy disk. Fix (small): try `~/.cache/gameboy-mirror-main/.godot` first, and skip a folder that `tools/heavy.sh --who` shows as running.

Not a bug, checked: the `[ -d ... ] && rsync` on line 40 cannot stop the script under `set -e`, and `join` returns non-zero when the fast-forward fails.

---

## D. `tools/agent_watch.sh`

### D1. A wrong or missing file name is never reported

`tools/agent_watch.sh:12`:

```bash
quiet=$(( (now - $(stat -L -c %Y "$f")) / 60 ))
```

If the file does not exist, `stat` prints nothing, the sum is a syntax error, and the loop goes on. That helper is then never reported as quiet. Fix (small): `m=$(stat -L -c %Y "$f" 2>/dev/null) || { echo "MISSING: $f"; exit 0; }`.

### D2. "Long-running" counts time spent waiting in line, and cannot tell stuck from slow

`tools/agent_watch.sh:15`:

```bash
hung=$(ps -eo pid,etimes,args | awk -v m=$((HANG_MIN * 60)) '$2 > m && /[G]odot|[v]erify\.sh|[t]est\.sh/ && !/awk/')
```

`etimes` is the age of the process. `heavy.sh tools/test.sh ...` that has stood in line for 30 minutes matches `test.sh` and is reported as hung, on exactly the nights when the line is long. And the watcher exits on the first report; started again, it reports the same process a minute later, waking the coordinator each time for nothing. It also never says whether the disk is the reason a helper is quiet.

Fix (small): skip the guard's own waiting processes, show the process state (`D` means waiting for the disk), and add the disk stall number to every report.

```bash
# after
hung=$(ps -eo pid,etimes,stat,args | awk -v m=$((HANG_MIN * 60)) '$2 > m && /[G]odot_v4|[G]dUnitCmdTool/ && !/heavy\.sh|awk/')
io=$(awk '/^some/{print $2}' /proc/pressure/io)
[[ -n $hung ]] && { printf 'LONG-RUNNING (disk stall %s):\n%s\n' "$io" "${hung:0:600}"; exit 0; }
```

and add `disk stall $io` to the QUIET line, so the coordinator can tell "stuck" from "the disk is slow".

---

## Fix these first

1. **Time limit and a short memory of the answer for `powershell.exe` and `tasklist.exe`** (A1, `tools/heavy.sh:167,179`). Small. Removes the crawl of the whole line on a slow disk.
2. **Hold new jobs back while the disk is stalled and other jobs run** (A2, `tools/heavy.sh:285`). Small. Stops the pile-up at its source.
3. **Show the line: `--who` lists who waits, how long and why, plus the disk stall number** (A5, `tools/heavy.sh:41,301`). Small. Lets the coordinator see a pile-up in one command.
4. **`wait_for.sh`: tell an old done-file and a dead job apart from a real result** (B1, B2). Small. Stops false "DONE" and endless "STILL RUNNING".
5. **`agent_watch.sh`: stop counting time in line as "hung", report a missing file, add the disk stall number** (D1, D2). Small. Fewer false alarms for the coordinator.
6. **Film stopped the hard way reports 124, not 137** (A3, `tools/heavy.sh:350`). Small.
7. **An older job that fits goes before a newcomer** (A4, `tools/heavy.sh:242-256,356`). Medium; test with fake memory numbers before use.

None of the seven needs Godot to check. `heavy.sh` must be replaced with `mv`, never edited in place (its own line 29), because running copies still read the file.

## Not checked

- Nothing was run. Every finding comes from reading the five scripts once; A6 (Godot left running after `heavy.sh` is stopped) in particular should be confirmed with a real run.
- `tools/heavy_watch.sh` (the watchdog that stops the newest job when memory runs out), `tools/capture_mirror.sh`, `tools/lib_capture.sh`, `tools/test.sh`, `tools/test_parallel.py` and `tools/heavy_games.txt` were not read.
- `docs/helper-brief.md` was not read, so whether it shows helpers a command that loses an exit code through a pipe (for example `tools/heavy.sh ... | tail`) is not checked.
- The long pattern that decides "is this the full check" (`tools/heavy.sh:49-54`) and the memory numbers per kind of job (`:59-120`) were read but not tested against example commands.
- Tonight's real numbers in `/proc/pressure/io` and `~/.cache/gameboy-heavy-peaks.tsv` were not looked at; the threshold of 60 in A2 is a guess.
- Whether Windows programs started from Linux show up to `pgrep` the way line 40 and line 284 expect.
