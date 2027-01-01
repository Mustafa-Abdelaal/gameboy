# Results page, the evening shift (1 January 2027)

> **Read this first** (started 18:43 on 1 January; the demo is at about 22:00): this shift checks the whole game once, finishes the
> three jobs the last shift paused, and adds what a person playing tonight would notice. Nothing is joined yet.
> The record of 31 December 13:15 to 1 January 17:40 is `docs/morning/2026-12-31-day-shift.md`.

## 1. Watch this

Nothing yet.

## 2. Joined the game this shift

- **The memory guard can no longer hang on a slow Windows (joined 19:22).** The memory guard is `tools/heavy.sh`, the script every
  heavy program (Godot, tests, films) starts through. Each question it asks Windows is now cut off after 8 seconds and a fresh
  answer is reused for 5, and a job that gives up waiting is written to the log with how long it waited. An Opus review passed it
  after two fixes, both applied: the rule that held new jobs while the disk is stalled above 80 was taken out (the reviewer measured
  88 to 97 tonight, so it would have held everything), and one line makes the guard recognise a work folder that lives on the fast
  disk. The script's 27 tests pass. Not run: a real Godot job through the new copy before the join (jobs started after 19:22 use it).

- **A one-page demo guide (joined 19:34):** `docs/morning/2027-01-01-demo-guide.md`: how to start, a 10-minute route, what to steer
  around. It found that hidden heroes (Silver Wolf, Train) are not offered in a run; only the team screen under Battle lists them.
- **The lost bone maps are back and saved in git (joined 19:41).** A bone map says which bone of a skeleton is the hip, the knee and
  so on. 35 maps now live in `pipeline/<hero>/bonemaps/`, and `python3 -I tools/pipeline/check_bonemaps.py` checks them (0 problems
  on main). Not fixed: the movement files themselves (`.glb` under `reports/port_pack/`) are gone for 21 entries, so copying those
  movements in again still stops with an error; and `tools/anim/port_pack.py` was changed to write new maps to the saved folder
  without being run.

## 2a. The full check of main: stopped at 19:55, to run alone at the end

Started 18:54. Passed: import, every script loads, the Godot data check, the run check, the boss check, the roster check, no
gameplay numbers in code. The test step then crawled: in 27 minutes its two halves finished about three test files, and the only two
failures were time-outs in `tests/integration/test_battle_end_screens.gd` ("the battle never reached its end screen" after 7 minutes).
The cause was the PC, not the game: the two Windows Godot programs held 8.4 GB and Linux 10.3 GB on a 16 GB machine, Windows had
664 MB free, and seven helper jobs waited in line behind it. I stopped it to let the helpers work. It runs again alone, on the final
main, when the helpers are done.

## 2b. Read and found clean

- **Today's unchecked run and menu changes (Opus, reading only, back 19:12): nothing found.** The reviewer walked the player's path
  through the code: new run, shop, merge, weapon, fight, win, reward, loss, run-over screen, Continue. One optional safety net it
  suggests, not built: at the end of `restart()` in `game/battle/battle.gd`, go back to the map when the run has no open fight.
- **Today's unchecked battle changes (Opus, reading only, back 19:21): nothing found.** Checked: Sonic's running animation fix,
  giving up, the "who steps in?" question, enemy status effects, weapon trails, Archer's one-hit heavy, Lancer, and every sound name
  used by skins and moves (856 uses against 748 sounds, none missing). Worth trying by hand, because reading proves least there: a
  repeating attack animation (Sonic Rush) settling back to standing; two heroes falling in one enemy turn; the pause box opened
  right after the last enemy falls.

## 2c. Built, not joined on purpose

- **Tool scripts pick their own Godot and refuse to start it outside the memory guard (`helper-11`, commits `58fad124`,
  `6e91b1de`, Sonnet).** Its 22 tests pass, but it never ran with a real Godot and it changes the scripts every check goes through
  (`tools/godot.sh`, `tools/screenshot.sh`, six more). Held until after the demo. The commands that prove it are in
  `~/gameboy-work/helper-11/reports/HANDBACK.txt`. Its second half (right memory figures for hero imports) is a patch file,
  `docs/queue-notes/WF2-heavy.patch` in that folder, not applied.

## 3. Not good enough yet, and open warnings

- The open warnings of the last shift still stand: section 3 of `docs/morning/2026-12-31-day-shift.md`.

## 4. Questions for you

You answered the eight handoff questions at 19:25; the answers and what follows from each are at the top of `docs/queue.md`
("New on 1 January, 19:25"). Two things are left for you:

1. **Do you own Jujutsu Kaisen: Cursed Clash on Steam?** FModel (the program that opens that game's files) has nothing to open: the
   game is not on this PC. Gojo's, Yuji's and Sukuna's bodies are already converted, but their own animations are inside the game. If
   you install the game, a helper can try to get the clips out; if not, they can be built with moves borrowed from similar fighters.
2. **Attaching the fast disk by itself after a restart.** Paste this once into an administrator PowerShell. It makes a Windows
   scheduled task that runs the attach command each time you sign in (not tested on this PC):
   `schtasks /Create /TN "gameboy fast disk" /TR "wsl.exe --mount --vhd C:\WSL\gameboy-fast.vhdx --name gbfast" /SC ONLOGON /RL HIGHEST /F`
   To remove it again: `schtasks /Delete /TN "gameboy fast disk" /F`. It does not cover `wsl --shutdown` without signing out; the
   coordinator checks `mountpoint -q /mnt/wsl/gbfast` before using the disk either way.

## 5. What is running (as of 19:00)

| Where | Job | Model |
|---|---|---|
| main folder | The full check (import, scripts, data, every test). The first one, started 18:47, was killed when Linux restarted at 18:49; started again 18:54 | none (a script) |
| `helper-2` (read only) | Review of the memory guard change before it joins | Opus |
| `helper-10` | Enemies grow stronger along the run: run its checks, fix, review (started 19:11) | Opus |
| `helper-15` | Hit-weight effects for every shared move: first Godot run, fix, before and after pictures (started 19:11) | Opus |
| `helper-17` | Hidden heroes (Silver Wolf, Train and the others) no longer offered when picking a run's team; three owed menu pictures | Sonnet |
| `helper-12` | Madara's voice list matches the game; Phainon's heavy and ultimate sounds; Lancer's first sounds | Sonnet |
| `helper-19` | Sounds for the heroes that are silent in a fight | Sonnet |
| `helper-16` | Sasuke as a new hero with his own Naruto Storm animations | Sonnet |
| `helper-4` | Himeko: shorter light and heavy, the ultimate's second strike back in | Sonnet |
| `helper-5` | Real skill pictures on the move buttons, Star Rail heroes first | Sonnet |
| `helper-11` | Tool scripts set their own Godot path and guard each Godot start; right memory figures for hero imports (no Godot) | Sonnet |
| read only | Two reads of today's 14:08 to 17:36 joins (nineteen of twenty had no Godot check): one of the run and menus, one of the battle | Opus |

## 6. The fast disk

You ran the six commands of `docs/plans/disk-speed.md` at about 18:50: a 16 GB Linux disk on the C: SSD, at `/mnt/wsl/gbfast`. It
is attached and empty. **Nothing uses it yet.** I started copying three work folders onto it at 18:55 and stopped at 19:10: with
eleven helpers reading the same hard disk, the copy moved 75 MB in nine minutes and stalled everything else (98% of the time lost
waiting for the disk). The half-made copy is removed and the three folders are where they were. The move needs a quiet disk: the
first job after the demo, before any helper starts. After a Windows restart the disk must be attached again with the one command
in that plan.

## 7. Usage

Start, 18:39: 58% of the week used, 33% of the 5-hour window (it resets at 19:40). No usage stop tonight (your words at 18:43).
