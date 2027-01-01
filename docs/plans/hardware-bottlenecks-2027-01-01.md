# Why the PC held up the work tonight, and how to fix it (1 January 2027)

> **Read this first**
> The C: drive filled up at about 20:21. That broke the fast disk, then Linux's overflow memory, and killed Claude at 20:28. It can happen again: C: has 1.9 GB free.
> Do owner steps 1 to 3 below before the next long session (about 15 minutes). Nothing on your PC was changed to write this.

## Words used here

- **WSL**: the Linux system that runs inside Windows. Claude, the helpers and the Linux Godot run in it.
- **vmmem**: the Windows process that holds all of WSL's memory. To Windows, WSL is this one big program.
- **Swap**: a file on disk that Linux uses as overflow when its memory is full. Yours sits on C:.
- **Page cache**: files Linux keeps in spare memory so that it need not read them again. Linux calls it "available", but Windows still sees it as used.
- **Worktree** (work folder): a separate copy of the project for one helper, tied to the same git history.
- **Virtual disk** (a `.vhdx` file): one Windows file that Linux treats as a whole disk. It starts small and grows as it fills.
- **Film copy**: the copy of the project that the Windows Godot reads when it films with the graphics card.

"Measured" means I read it from a log or a command. "Inferred" means it is my conclusion.

## What happened tonight, minute by minute

All measured, from the Linux system log, file times and Claude's own session files.

| Time | What happened |
|---|---|
| 20:13 | First import in `fast-1` joins the line |
| 20:21:09 | Last change to the live swap file on C: (996 MB) |
| 20:21:17 | Last change to the fast disk's file on C: (10,340 MB) |
| 20:21:18 | Windows refuses reads and writes on the fast disk |
| 20:21:29 | Linux switches the fast disk off ("Device offlined") |
| 20:24:21 | "Write-error on swap-device": the swap fails too |
| 20:26 | A helper sees C: 100% full |
| 20:28:50 | `claude` is killed by "fatal signal 7" |
| 21:40 | Claude is started again |
| 21:45 | The stuck `fast-1` import is stopped |

Both files stopped growing within ten seconds of each other. Both can only grow while C: has room.

## Was the crash caused by the full C: drive?

**Almost certainly yes.** The time was 20:28:50, not 20:22. At 20:22 the main session had only finished a turn; helpers kept writing until 20:28:46.

- Signal 7 means "this piece of memory cannot be read back". That is what a program gets when its memory was moved to swap and the swap file fails.
- The log holds 1,560 swap write errors from 20:24:21 on.
- I found no sign that Linux killed Claude for using too much memory. That leaves a different line in the log.
- Not proven: Windows wrote no "disk full" event that I could find. The proof of the full drive is the helper's reading at 20:26 and the two files that stopped growing.

## What filled C:

C: is a 112 GB drive. On 31 December at 23:44 it had 26 GB free.

| On C: now | Size |
|---|---|
| Fast disk file, may grow to 15.6 GB | 10.3 GB |
| Film copy `helper-12` | 4.8 GB |
| Film copy `check` | 4.2 GB |
| **Old swap file from 31 December** | 4.1 GB |
| Live swap file, may grow to 4 GB | 1.0 GB |

- The old swap file belongs to an earlier WSL start. The live one is in another folder.
- The film tool (`tools/lib_capture.sh`) starts a new copy on C: when 15 GB is free and keeps updating it down to 2 GB. It does not know that the fast disk and the swap still have to grow.
- Those two can still ask for about 8 GB (5.3 + 3.1). C: has 1.9 GB. **So the same crash is waiting.**

## Why Windows starved while Linux had memory free

Linux memory goes back to Windows late, or not at all while Linux is busy.

**Tonight's numbers, at 22:19 (measured):**

| | MB |
|---|---|
| Windows has in total | 16,306 |
| vmmem holds | 10,258 |
| Windows and your programs (the rest) | about 3,090 |
| Free in Windows | 2,958 |
| One film asks (2,100 + 1,000 reserve) | 3,100 |
| A full check on Windows asks (7,000 + 1,000) | 8,000 |

At that moment Linux itself used only 5,126 MB and called 4,819 MB "available". Much of that was page cache.

- **A film missed its place by 142 MB**, with nothing else wrong.
- **The Windows full check can never fit** while vmmem is full. It is not a matter of waiting longer.

`.wslconfig` has only `memory=10GB` and `swap=4GB`. Your WSL is 3.0.5.0. Microsoft's page lists `autoMemoryReclaim` with `dropCache` as the default, so giving cache back should already be on. Inferred: it did not help because it acts when Linux is quiet, and Linux was never quiet.

### The best setting

**Set `memory=8GB`.** It is the one setting that guarantees Windows room.

| | 10 GB (now) | 8 GB (my pick) |
|---|---|---|
| Windows free, as at 22:19 | 3.0 GB | about 5.0 GB |
| One film fits | no | yes |
| Windows full check fits | no | no |
| Big Linux checks at once | 2, slowly | 1, plus one small test |

The honest limit: **one Windows Godot and three Linux Godots do not fit in 16 GB.** A content check peaked at 4,067 MB tonight. Plan for one film, one big Linux check and one small test.

On the worst reading tonight (600 MB free in Windows), 8 GB would have given about 2.6 GB. A film would still have waited then. Closing the browser helps in that case.

## What broke `fast-1`

The folder was made correctly. The disk under it died at 20:21:29.

- Every read now gives "Input/output error", also on the `.git` file that ties the folder to git. That is why git says "not a git repository".
- The import could not finish: its disk was gone eight minutes after it asked for a turn. It then held a place in the line until 21:45.
- Linux logged up to 1.9 million disk errors every five seconds until 21:45. Inferred: this also slowed every other job.
- Saved commits are safe, because they live in the main project on F:. Unsaved files in `fast-1` and `fast-2` may be lost.
- **Nobody should run `git worktree prune`** before the disk is repaired. Git already lists both folders as removable.

**Using it properly:** free C: first, repair the disk, test that a file can be written, then fill it with one folder at a time while the hard disk is quiet. Keep it to two or three folders.

## How the final check can run when Windows is starved

Give `tools/verify.sh` a Linux mode that runs in one fixed folder, `~/gameboy-work/check`.

- **It is known to work in pieces.** Full test runs with the Linux Godot passed on 1 January at 08:34 (peak 3,774 MB). A full `verify` on 31 December peaked at 6,633 MB.
- **It must go one step at a time.** Today three checks run side by side, and each needs about 4 GB. In sequence the biggest step is about 4.1 GB, so it asks for 4,500 + 1,000 MB. That fits in 8 GB when little else runs.
- **Time:** tonight the import, scripts, content, run, boss and roster steps took under two minutes together in `helper-5` (22:15:10 to 22:16:58). The test step comes on top, and I did not time it.
- The guard must allow the full check in that one folder and still refuse it in the others.

## Pictures without the single graphics-card place

| Way | Memory | Verdict |
|---|---|---|
| Still drawn by the processor in Linux | 4.2 GB planned | Use for stills when the card is busy |
| Film drawn by the processor | 5.5 to 6.6 GB today | Last resort, nothing beside it |
| Smaller film (960x540) | not measured | Use for reviews: less drawing |
| Second film on the card | 2.1 GB more | **Not now**: Windows lacks the room |

- A smaller picture mostly saves time. Most of the memory is the loaded game (inferred).
- The card has 6 GB and one film takes about 1.9 GB of it. So Windows memory is the limit, not the card.
- On 31 December, 206 film jobs waited 2,065 minutes in total, and 35 hit their time limit. Filming several moments in one job saves more than a second place would.

## Ranked list of changes

### Your steps, in this order

Stop all helpers first. Use PowerShell opened with "Run as administrator". I ran none of these commands.

**1. Free about 13 GB on C:.**
```
Remove-Item -Recurse "C:\Caches\gameboy-gpu\check","C:\Caches\gameboy-gpu\helper-12"
Remove-Item -Recurse "$env:TEMP\20410490-D62A-496A-A73C-28FE2B64976A"
```
- What it does: deletes two film copies and the old swap file. Windows refuses to delete a swap file that is in use.
- Undo: none needed for the film copies; the film tool makes them again. The old swap file cannot come back and holds nothing useful.
- Risk: low. Check the folder names before pressing Enter.

**2. Give Windows 2 GB more.** Make `C:\Users\Mustafa\.wslconfig` read exactly:
```
[wsl2]
memory=8GB
swap=4GB

[experimental]
autoMemoryReclaim=dropCache
```
Then run `wsl --shutdown` and open Linux again.
- What it does: caps WSL at 8 GB. The last line only writes down what should already be the default.
- Undo: put back `memory=10GB`, remove the last two lines, run `wsl --shutdown`.
- Risk: medium. The shutdown stops everything in Linux, and big Linux checks must then run one at a time.

**3. Repair the fast disk.** Do this after step 1, or it breaks again.
```
wsl --shutdown
wsl --mount --vhd C:\WSL\gameboy-fast.vhdx --bare
wsl -u root blkid -L gbfast
```
The last line prints a name such as `/dev/sdd`. Put that name in the next line:
```
wsl -u root e2fsck -f -y /dev/sdX
wsl --unmount
wsl --mount --vhd C:\WSL\gameboy-fast.vhdx --name gbfast
```
- What it does: attaches the disk without opening it, repairs its file list, and attaches it normally.
- Undo: a repair cannot be undone. Saved commits are on F: and are not touched.
- Risk: medium. Use only the name that `blkid` prints. If it prints nothing, stop there.

**4. Only when films wait and Linux is idle:** `wsl -u root sysctl vm.drop_caches=3`
- What it does: makes Linux forget its page cache, so Windows can get that memory back without a restart.
- Undo: none needed. Risk: low; the next jobs read from disk again. How much Windows gets back is not tested.

### Tool changes a helper can build

Hours are rough guesses for one helper, tests included.

| # | Change | Hours |
|---|---|---|
| 1 | Guard stops when C: is low or a disk is dead | 1.5 |
| 2 | Film copies leave C: room and clean up | 2 |
| 3 | Full check in Linux | 2.5 |
| 4 | Correct memory numbers | 0.5 |
| 5 | Stills fall back to Linux | 1.5 |

1. **Guard for C: and dead disks.** Files: `tools/heavy.sh`, `tools/line.py`. Start nothing new when C: has under 5 GB free, and say so in the line view. Refuse a job whose folder cannot be read and written. Test: a made-up "free space" value and an unreadable folder must each give a clear refusal.
2. **Film copies.** Files: `tools/lib_capture.sh`, `tools/capture_mirror.sh`. Before using C:, subtract what the fast disk and the swap can still grow, and keep 5 GB over. Otherwise use F:. Remove a copy unused for two days, never one that a film is reading. Test: made-up sizes must choose F:, and an old copy must go while a locked one stays. Until this is built, a new copy can land on C: again once 15 GB is free.
3. **Full check in Linux.** Files: `tools/verify.sh`, `tools/heavy.sh`, `docs/testing.md`. Add `VERIFY_LINUX=1`, allowed only in `~/gameboy-work/check`, one step at a time, tests in one part. It must print which commit it checked. Test: `--plan` shows Linux memory there and refusal code 77 in `helper-1`; then one real run.
4. **Memory numbers.** File: `tools/heavy.sh`. A content check asks for 2,800 MB but peaked at 3,744 to 4,067 tonight. The run, boss and roster checks ask for 3,000 and peaked at 3,826 to 3,989. Ask for 4,100 for each. This is why two of them were let in together and crawled. Test: `--plan` shows the new numbers.
5. **Stills in Linux.** Files: `tools/heavy.sh`, `tools/screenshot.sh`. When a still has waited five minutes for Windows memory and Linux has 5.2 GB free, draw it there. Test: with made-up memory values, a still switches and a film does not.

## Three changes that would have saved the most tonight

1. **Room on C:** no crash, and no lost time from 20:28 to 21:40.
2. **A full check that runs in Linux:** no crawling test step and no checks pieced together by hand.
3. **8 GB for WSL plus correct memory numbers:** films get a place, and big checks stop fighting each other.

## What I did not check

- Whether the fast disk can be repaired. I only read from it.
- How many hours the single film place cost tonight; the guard's log does not split that out cleanly.
- Whether `dropCache` is really active on this PC. Microsoft's page says it is the default.
- The total size of the film copies on F: (about 20 folders). F: has 855 GB free, so they are not urgent.

Bottom line: keep C: from filling up, give Windows 2 GB more, and run the full check in Linux.
