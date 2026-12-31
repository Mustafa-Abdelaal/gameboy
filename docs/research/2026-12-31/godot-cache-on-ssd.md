# Should Godot's cache move to the SSD? (31 December 2026)

> **Read this first**
> Asked: would putting the big, mostly-read files on the fast disk (C:) speed up Godot jobs, and what is the cheapest safe way?
> Answer: yes for reading (10 to 30 times faster in the test), but C: only has room for about 5 helper folders' caches. Better first step: let all helper folders share ONE copy of the cache.
> Next step: a helper runs the 10-minute safety test under "Exact steps", step 1. You do not have to do anything.

## Words used here

- **SSD**: a disk with no moving parts, so jumping between files costs almost nothing. C: is one.
- **Hard disk**: a spinning disk with a moving head. Many programs reading at once make the head jump around, and it slows to a crawl. D:, E:, F: and the whole Linux system are on it.
- **Godot's cache** (`.godot/imported`): Godot converts every model, picture and sound into its own format once and keeps the result here. It reads them when the game loads.
- **Helper folder**: one of the separate copies of the project, `~/gameboy-work/helper-N`.
- **Hard link**: one file on disk that appears in several folders. It takes space once.
- **Page cache**: Linux keeps recently read files in spare memory, so a second read does not touch the disk.

## What was measured

| Thing | Number |
|---|---|
| Disk "stall" (share of the last 10 seconds in which work was stuck waiting for the disk) | 45% at the start, 77% during the test, 43% at the end |
| One helper's cache | 2.8 GB, 12,624 files, 9,719 of them under 64 KB |
| The rest of that helper folder | 2.2 GB |
| Files with the same name and size in a second helper folder | 12,196 of 12,624 (2.6 of 2.9 GB) |
| Free space on C: | 26 to 27 GB of 112 GB |
| Free space inside Linux | 664 GB (but that sits on the hard disk) |
| Linux system's disk file | `F:\WSL\Ubuntu\ext4.vhdx`, 320 GB, on the hard disk. The premise is right. |
| One film copy already on C: | 4.4 GB |
| Memory one test run or content check uses | about 3.3 GB, and it had read about 1 GB from disk |

Reading the same 953 cache files (301 MB), not held in Linux memory:

| From | Run 1 | Run 2 | Run 3 |
|---|---|---|---|
| Hard disk (where helpers are now) | 183 s (1.6 MB per second) | 75 s (4.0) | 88 s (3.4) |
| SSD (C:, reached from Linux) | 5.7 s (52) | 7.8 s (39) | 6.9 s (44) |
| Already in Linux memory | 0.08 s | | |
| SSD, read a second time straight away | 5.0 s | | |

How far to trust this:
- The hard disk was busy with other jobs. That is the real situation, but it is why the runs differ so much.
- Linux's memory was cleared for these files before each run (no special rights needed; the counters show the reads really reached the disk).
- Windows' own memory could not be cleared, and the files had just been written to C:, so the SSD numbers may be a bit kind.
- The second SSD read took almost as long as the first: files on C: reached from Linux are **not** kept in Linux memory.
- No Godot job was run with the cache moved. All "faster" claims for whole jobs are estimates. At the speeds above, 1 GB takes 4 to 11 minutes from the busy hard disk and 20 to 25 seconds from C:.

## The candidates

| Choice | What it means in practice | Risk | Set-up time |
|---|---|---|---|
| 1. Link a helper's cache to a folder on C: | Godot still looks in the same place, but the files live on the SSD. | Room for about 5 folders only (keep 10 GB of C: free). The copy scripts skip linked folders (see below). Small files are slow through the Windows-to-Linux bridge, nothing stays in memory, and writing during an import through it is untested. | 30 to 45 min, no administrator |
| 2a. Second virtual disk on C:, attached with `wsl --mount --vhd` | A file on C: that Linux treats as a real disk, at full SSD speed. | Microsoft's instructions say attaching needs an administrator window, so **you** would run it, again after every restart. Not tested here. Same room limit. | 30 to 60 min |
| 2b. A second small Linux (WSL "distro") installed on C:, its disk shared with the main one | Same speed as 2a, usually with no administrator rights. | More moving parts; it must be kept running; untested here. Its disk file grows and does not shrink by itself. Same room limit. | 1 to 2 hours |
| 3. **All helper folders share one cache (hard links)** | Each file exists once on the hard disk. When one job has read it, the next job in another folder finds it in memory. New helper folders get their cache in seconds instead of minutes. Frees roughly 30 GB. | If something overwrites a shared file in place, every folder sees the change. Must be tested first. Does not speed up the very first read. | 10 min test, about 30 min to apply |
| 4a. Film copies on C: | Films are made by the Windows Godot, which reads C: directly at full speed. | **Already being done** (work list item F23, `helper-6`). 4.4 GB used so far. Each further copy costs about the same. | in progress |
| 4b. Fewer disk-hungry jobs at once | A spinning disk gets far less done in total when many read at once. The job guard would hold new jobs back while the stall is high. | Jobs wait in line instead of crawling. Already on the work list (F14, F24). | in progress |
| 4c. Move the whole Linux system to a bigger SSD | Fixes everything. | Costs money: the disk file is 320 GB, so it needs a new SSD of 500 GB or more. | your call |

A single shared cache **folder** (every helper linked to the same directory) is not on the list on purpose: helpers have different versions of models and sounds, and they would overwrite each other's files.

## My pick: choice 3, then look again

- It is free, needs nothing from you, and helps **every** helper folder, not just five.
- It attacks the cause: the disk now holds and reads 15 separate copies of nearly the same 2.8 GB.
- It uses memory better. Today 15 copies compete for about 4 to 5 GB of spare memory; one copy has a chance of staying there.
- What it has not shown yet: how many minutes a job saves. Time the content check before and after.
- Films go to C: anyway through F23, which is already running.

If jobs are still slow after that, try choice 2b for up to 5 of the busiest folders. Hard links only work within one disk, so those 5 would share their own copy on the SSD. Choice 1 is the quick trial, but I would not keep it.

## Exact steps

All of these are for a **helper** (no sudo, no Windows settings). The owner does nothing.

**1. Safety test (10 minutes).** Godot normally saves a file by writing a new one and then swapping the names, which leaves the other folders' copy alone. That is from knowledge of how Godot works, not tested here. Use two idle helper folders, A and B:

1. Keep B's cache aside: `mv B/.godot/imported B/.godot/imported.own`
2. Share A's: `cp -al A/.godot/imported B/.godot/imported` (`-al` makes hard links, not copies).
3. For one file of each kind (`.ctex`, `.scn`, `.sample`, `.oggvorbisstr`), note its number with `stat -c %i <file>` and its checksum with `sha1sum <file>`.
4. In B, force Godot to redo those files (delete B's matching `.md5` files, then `tools/heavy.sh tools/godot.sh import`).
5. **Pass:** in B each redone file has a new number, and in A number and checksum are unchanged. **Fail** (same number in B): stop, delete `B/.godot/imported`, rename `imported.own` back, and drop choice 3.

**2. Apply (about 30 minutes, only after a pass).**
- Pick one up-to-date folder as the master (for example `check`).
- For each other helper folder, only while no job runs in it: delete `.godot/imported`, run `cp -al <master>/.godot/imported <folder>/.godot/imported`, then run its import once through `tools/heavy.sh`. Godot redoes only what differs, and those files stop being shared.
- In `tools/worktree.sh`, under `new)`: copy `.godot` without `imported`, then `cp -al` the `imported` folder when the source is on the Linux disk. From `/mnt/f` (a different disk) keep the plain copy.
- Do not use the `hardlink` program for the first pass: it compares file contents, which means reading about 39 GB from the busy disk.
- Never write into these files with `cp` or a script that overwrites in place. `rsync`, as the scripts use it today, is safe.
- Time `validate_content` in one folder before and after, and note both in the work list.

**Undo.** In any folder, while no job runs: `cp -a .godot/imported .godot/own && rm -rf .godot/imported && mv .godot/own .godot/imported`. That makes a private copy again. Or delete the folder and run an import.

**If someone tries choice 1 anyway** (one idle folder):
- `rsync -rt .godot/imported/ /mnt/c/Caches/gameboy-imported/helper-N/`
- `mv .godot/imported .godot/imported.hdd && ln -s /mnt/c/Caches/gameboy-imported/helper-N .godot/imported`
- Undo: `rm .godot/imported && mv .godot/imported.hdd .godot/imported`
- Trap: `tools/capture_mirror.sh` and `tools/worktree.sh` copy with `rsync -rt`, which **skips linked folders**. The film copy would get no cache unless they also get `--copy-dirlinks`.

## Also worth a later look

There are 18 more project copies used for test pictures in `~/.cache/gameboy-mirror-*` (one measured 4.1 GB), also on the hard disk. If choice 3 works, they can share files the same way or be deleted when unused.

## Not done

Nothing was changed except this document. The 300 MB test folder on C: was deleted.
