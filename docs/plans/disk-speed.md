# Getting the busy files onto the fast disk (31 December 2026)

> **Read this first**
> What this is: a plan to stop Godot jobs waiting on the slow hard disk. Verdict: the whole Linux system (299 GB) cannot move to C:, which has 26 GB free. What fits is a small second Linux disk on C: holding the 4 or 5 busiest helper folders.
> Next step: you run the six commands under "Option 1" once (about 15 minutes, needs an administrator window). Nothing was changed by writing this.

## Words used here

- **SSD**: a disk with no moving parts. Jumping between many small files costs it almost nothing. C: is one.
- **Hard disk**: a spinning disk with a moving head. When many programs read at once, the head jumps around and everything crawls.
- **WSL**: the Linux system that runs inside Windows. The helpers and their Godot jobs run in it.
- **Virtual disk** (a `.vhdx` file): one big Windows file that Linux treats as a whole disk. The Linux system lives in one.
- **Helper folder**: one of the separate copies of the project, `~/gameboy-work/helper-N`.
- **Godot's cache** (`.godot/imported`): Godot's converted copies of every model, picture and sound. It reads them each time the game loads.
- **Stall**: the share of time in which work stood still waiting for the disk (`/proc/pressure/io`, the "full" line).

## What sits where today

Measured at 23:44 on 31 December, with light commands only.

| Thing | Where | Disk | Size |
|---|---|---|---|
| Windows and programs | `C:` | SSD (Gigabyte, 112 GB, SATA) | 87 GB used, **26 GB free** |
| The project, main folder | `F:\Projects\gameboy` | hard disk | not measured |
| The Linux system's virtual disk | `F:\WSL\Ubuntu\ext4.vhdx` | hard disk | **299 GB file**, 294 GB used inside it |
| 19 helper folders (`helper-1` to `helper-19`), plus `check` and others | `~/gameboy-work/`, inside that virtual disk | hard disk | cache 2.8 GB each (measured on `helper-5`); the rest about 2.2 GB each (earlier measurement) |
| 44 `gameboy-*` scratch copies | `~/.cache/`, inside that virtual disk | hard disk | one was 4.1 GB (earlier measurement); total not measured |
| Linux Godot and Blender | `~/.local/opt`, inside that virtual disk | hard disk | 1.5 GB |
| Film copies for the graphics-card Godot | `C:\Caches\gameboy-gpu` and also `F:\Caches\gameboy-gpu` | one on each | not measured (the size check ran over a minute and was stopped) |

- `D:`, `E:` and `F:` are three parts of **one** hard disk (WD Purple, 3726 GB). So "move it to D:" gains nothing.
- The premise is right: everything the helpers touch is on the hard disk.
- Stall at 23:44, with a 25-minute sprint of reading helpers running: disk `full avg10=19.31 avg60=21.53 avg300=26.44`. Lower than tonight's 45%, still bad.
- **Memory is also short**: `/proc/pressure/memory` said `full avg10=10.63`, and Linux had 94 MB truly free. When memory is short, Linux throws away the files it was holding in memory and reads them from the disk again. Part of the disk stall is really a memory problem. A faster disk makes those re-reads cheap; it does not remove them.
- `.wslconfig` is two settings only: `memory=10GB`, `swap=4GB`.
- WSL is version 3.0.5.0, new enough for every command below.

## The options, best gain for effort first

| # | Option | Gain | Effort | Who |
|---|---|---|---|---|
| 0 | Fewer copies on the hard disk (share one cache between helper folders, delete unused scratch copies) | medium, helps all folders | 40 min | helpers, already planned |
| 1 | **Second small Linux disk on C:, holding the busiest helper folders** | large for those folders (reads were 10 to 30 times faster on C: in the earlier test), and it takes that load off the hard disk for the rest | 15 min once, then one command after each restart | **you**, then the coordinator |
| 2 | Same as 1 but done with a second small Linux install on C: | same | 1 to 2 hours, untested | you once, no administrator window |
| 3 | Move the whole Linux system to C: | would fix everything | **does not fit**: 299 GB into 26 GB | not possible today |
| 4 | Move the Windows-side project from F: to C: | small | not worth it | nobody |
| 5 | A bigger SSD (500 GB or more) | fixes everything | costs money | your call |

### Option 0: fewer copies (no settings change, no owner step)

This is "choice 3" in `docs/research/2026-12-31/godot-cache-on-ssd.md`: all helper folders share one copy of Godot's cache through hard links (one file on disk that shows up in several folders). I did not check whether it has been done yet. It stays worth doing whatever else happens, because Option 1 only has room if the folders on the SSD share one cache (see the sums below).

One addition to it: 44 scratch copies sit in `~/.cache/gameboy-*` and there are 19 helper folders. Every unused one that is deleted is less for the disk head to travel over and frees space. The coordinator can list which are unused; deleting is safe only for folders with nothing unsaved (`tools/worktree.sh remove` already refuses otherwise).

### Option 1: a second Linux disk on C: (my pick)

**What it is.** A new virtual disk file, `C:\WSL\gameboy-fast.vhdx`, that Linux sees as a real disk at `/mnt/wsl/gbfast`. Unlike reaching C: through `/mnt/c` (slow for small files, nothing kept in memory, as the earlier test found), this is a true Linux disk at full SSD speed.

**How much fits.** Keep 10 GB of C: free for Windows. That leaves 16 GB.
- Whole folders, each with its own cache: 5 GB each, so 3 folders.
- Folders sharing one cache by hard links: 2.8 GB once, plus 2.2 GB each, so **5 folders in about 14 GB**. That is the way to use it.

**Your steps (once, about 15 minutes).** Do them when no helpers are running. Open PowerShell with right-click, "Run as administrator".

1. Make the folder and the disk file (it starts tiny and grows up to 16 GB):
   ```
   mkdir C:\WSL
   "create vdisk file=C:\WSL\gameboy-fast.vhdx maximum=16000 type=expandable" | diskpart
   ```
2. Hand it to Linux as an empty disk:
   ```
   wsl --mount --vhd C:\WSL\gameboy-fast.vhdx --bare
   ```
3. Find its name in Linux. It is the new 15.6G line that has no folder next to it:
   ```
   wsl lsblk
   ```
4. Prepare it for files. **Replace `sdX` with the name from step 3. Check the size says 15.6G first: this command empties the disk it names, and `sdd` is the whole Linux system.**
   ```
   wsl sudo mkfs.ext4 -L gbfast /dev/sdX
   ```
5. Let go of it and attach it properly, under a fixed name:
   ```
   wsl --unmount
   wsl --mount --vhd C:\WSL\gameboy-fast.vhdx --name gbfast
   ```
6. Give your Linux user the folder:
   ```
   wsl sudo mkdir -p /mnt/wsl/gbfast/work
   wsl sudo chown mustafa:mustafa /mnt/wsl/gbfast/work
   ```

**After every Windows restart or `wsl --shutdown`** the disk is let go. One command in an administrator PowerShell brings it back:
```
wsl --mount --vhd C:\WSL\gameboy-fast.vhdx --name gbfast
```
(It can be made automatic later with a Windows scheduled task that runs at sign-in "with highest privileges". That is also your step.)

**Then the coordinator's steps (no settings, about 30 minutes, a helper can do them).**
1. Check the disk is really there: `mountpoint -q /mnt/wsl/gbfast || echo MISSING`. This check must come first every time. If the disk is missing, `/mnt/wsl` is held in **memory**, and a helper folder made there would eat memory and vanish on restart.
2. Make new helper folders on it. `tools/worktree.sh` already has the switch: line 12, `# WORKTREES=<folder> puts them somewhere else.` So: `WORKTREES=/mnt/wsl/gbfast/work tools/worktree.sh new fast-1`.
3. From the second folder on, share the first one's cache with hard links instead of copying (the Option 0 method; it works because they are on the same disk).
4. Give the busiest jobs (tests, imports, content checks) to those folders.
5. Time one content check in a hard-disk folder and in a fast folder, and write both numbers into the work list.

**What can go wrong.**
- Wrong disk name in step 4 would wipe a disk. The size check in the step is the guard. `mkfs.ext4` also refuses a disk that is in use, which protects the running Linux system.
- The disk is not attached after a restart, and a helper is sent there. Coordinator step 1 catches it.
- C: fills up. The file is capped at 16 GB, so Windows keeps 10 GB.
- Unsaved work in a fast folder is lost if the file is deleted. Saved work (commits) is safe: it is kept in the main project on F:, not in the helper folder.
- Other tools may assume `~/gameboy-work` (the job guard `tools/heavy.sh`, the film copy scripts, the list at `/mnt/f/Caches/gameboy-gpu/_lists/`). **Not checked.** A helper should search the `tools/` folder for `gameboy-work` before the first fast folder is used.
- Microsoft says `wsl --mount` needs an administrator window. Not tested on this PC.

**Undo.** Remove the fast folders the normal way (`WORKTREES=/mnt/wsl/gbfast/work tools/worktree.sh remove fast-1`), then in an administrator PowerShell: `wsl --unmount`, and delete `C:\WSL\gameboy-fast.vhdx`. Nothing else was touched.

### Option 2: a second small Linux install on C:

Same result without the administrator window: a tiny second Linux is installed with its disk on C: (`wsl --import`), and it shares its files with the main Linux through `/mnt/wsl`. It must be kept running, its disk file grows without a cap unless one is set, and none of it was tested here. Only worth trying if Option 1's "one command after each restart" becomes a nuisance. Steps not written out, because I could not test them and would be guessing.

### Option 3: move the whole Linux system to C: (not possible today)

The command exists and is simple (`wsl --shutdown`, then `wsl --manage Ubuntu --move C:\WSL\Ubuntu`). But the file is 299 GB and C: has 26 GB free. It would only work if the Linux system shrank below about 15 GB, and 294 GB is in use inside it. I did not look at what fills those 294 GB (that needs a heavy scan of the hard disk). Worth one look on a quiet day: if most of it is old scratch, a cleanup helps the hard disk too.

### Option 4: move the Windows-side project off F:

Not worth it. The main folder is used for the full check and for joining work, not by 19 helpers at once, and the film copies for the graphics-card Godot are already on `C:\Caches\gameboy-gpu`. It would also take the space Option 1 needs. One thing to look at: `F:\Caches\gameboy-gpu` also exists, on the hard disk. `docs/helper-brief.md` line 56 names `/mnt/f/Caches/gameboy-gpu/_lists/`. If film copies are still being written to F:, that is hard-disk load that was meant to be gone. Not checked further.

### Option 5: a bigger SSD

A 500 GB SSD would take the whole Linux system (Option 3's two commands, about 1 to 2 hours of copying) and end the problem. It costs money, so it is only listed. Your rule is to spend nothing.

## My pick

1. Option 0 now (helpers, no owner step): share one cache, clear unused copies.
2. Option 1 when you have 15 minutes: the small fast disk on C: for the 5 busiest folders.
3. Keep fewer heavy jobs running at once while memory is this tight. The memory stall above 10 says the PC is re-reading files it just threw away, and no disk move cures that.

Bottom line: the fast disk is too small for everything, so put only the five busiest helper folders on it and make the hard disk carry fewer copies.

## What only you may do

- Every command under "Your steps" in Option 1, and the one command after each restart.
- Deleting `C:\WSL\gameboy-fast.vhdx` to undo.
- Any edit to `C:\Users\Mustafa\.wslconfig`. None is needed for this plan.
- Buying a disk.

## Not checked

- No Godot job was timed on a fast disk. "10 to 30 times faster" is the earlier file-reading test, not a whole job.
- Whether `wsl --mount --vhd` and the `diskpart` line work on this PC as written. They come from Microsoft's documented commands, not from a run here.
- Whether the shared-cache step (Option 0) has already been done.
- What fills the 294 GB inside the Linux system, and the total size of `~/.cache/gameboy-*`.
- The size of `C:\Caches\gameboy-gpu` and `F:\Caches\gameboy-gpu`, and which one the film scripts write to now.
- Where WSL's 4 GB swap file (overflow memory kept on disk) and the Windows page file sit. If either is on the hard disk, that adds to the stall. The Windows question timed out.
- Which tools assume the path `~/gameboy-work`.
- The Windows version and Windows' free memory (same timed-out question).
- The size of a whole helper folder: the check on `helper-5` ran past 60 seconds and was cut off, so 2.2 GB for "the rest" is the earlier document's number.
