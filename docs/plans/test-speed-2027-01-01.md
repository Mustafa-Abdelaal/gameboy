# Making the full check fast and steady (1 January 2027)

> **Read this first**
> Tonight's check failed because the PC was busy loading models from the slow hard disk, not because the game broke.
> Cheapest big wins: let tests wait by counting frames instead of seconds, and give each kind of job the memory it really needs.
> Nothing was changed by writing this page. The jobs to hand out are in part 3.

## Words used here

- **Test suite**: all the automatic tests together. Today: 241 files, about 1,850 test cases.
- **Full check** (`tools/verify.sh`): reads in the project, loads every script, checks the data, then runs the test suite.
- **Autoload**: a script Godot starts by itself every time, before anything else.
- **Flaky test**: a test that sometimes fails although nothing is broken.
- **Tier**: a smaller or bigger version of the check, picked to fit what changed.
- **Frame**: one step of the game, like one picture of a film. Normally 60 a second.
- **Booking**: the memory `tools/heavy.sh` (the script that makes big programs wait their turn) keeps free for a job.
- **Half**: the full test run is split over two Godot programs that run side by side.

## 1. Where the time and memory go

### What happened tonight (measured, from the logs of the 19:27 run)

| What | Quiet PC, 31 December | Tonight |
|---|---|---|
| First battle in the first half | 5 seconds | 5 min 38 s |
| First battle in the second half | 17 seconds | 7 min |
| All tests | 12 minutes, all passed | stopped, unfinished |

- After the first battle, later ones in the same program took 4 to 20 seconds. So the cost is the first load of the models.
- Both halves load the same battle models at the same moment, from the same hard disk, into two separate copies in memory.
- Two tests failed, both in `tests/integration/test_battle_end_screens.gd`. Each gives up after 60 real seconds.
- In the first one the battle **had been won**: the screen already said "Victory". Only the numbers below it were not filled in yet when
  the 60 seconds ran out. I infer that one long load ate the whole minute.
- One test in that file, `test_retry_gives_a_fresh_battle`, wrote 8,610 error blocks, a 17 MB log. Line 132 asks the test tool whether a
  list contains a fighter, and the tool compares every detail of every fighter. It takes 14 seconds on a quiet PC; similar tests there take 1 to 2.

### The slowest twenty files

Measured in the last complete full run (31 December, 00:33, quiet PC). All files together: 1,145 seconds, shared by two halves.
The top 5 are 40% of the time and the top 20 are 83%. Of 185 files, 127 took under one second.

| File (under `tests/`) | Seconds |
|---|---|
| `unit/battle/test_ultimate_timeline.gd` | 123 |
| `integration/test_hero_theme_battle.gd` | 99 |
| `unit/animation/test_clip_switch_fade.gd` | 90 |
| `integration/test_walk_home.gd` | 71 |
| `integration/test_locked_moves.gd` | 70 |
| `integration/test_ultimate_aftermath.gd` | 66 |
| `integration/test_battle_end_screens.gd` | 60 |
| `integration/test_body_cues_battle.gd` | 57 |
| `integration/test_battle_scene.gd` | 46 |
| `integration/test_screen_layout.gd` | 37 |
| `integration/test_world_stop_battle.gd` | 36 |
| `integration/test_content_registry.gd` | 30 |
| `integration/test_prop_cues_battle.gd` | 29 |
| `integration/test_rehearsal.gd` | 29 |
| `integration/test_battle_controls.gd` | 22 |
| `integration/test_stage_cues_battle.gd` | 21 |
| `unit/animation/test_pose_hand_ik.gd` | 20 |
| `integration/test_ult_focus.gd` | 18 |
| `integration/test_focus_walk.gd` | 16 |
| `unit/battle/test_impact_frame.gd` | 15 |

- Three single tests are a quarter of everything: every hero's ultimate (103 seconds), Shirou's music (94) and the switch between
  animations (88). The ultimate test plays each one on the clock at double speed, so it grows with every new hero.
- **56 files are newer than that run and have no time in it.** In helper folders some were slow on their latest run:
  `test_hidden_heroes` 1,172 seconds, `test_weight_recipes` 534, `test_run_messages` 406. Other runs of the first and third took
  1 and 7 seconds, so that is loading on a busy disk, not work.

### Why a test run needs so much memory

- There are two autoloads: a screenshot tool (small) and `Content` (`game/content/content.gd`), which owns all game data.
- **One thing in the brief is out of date.** Until last night, every Godot start loaded all data and, through it, every hero: 2.4 GB even for
  an empty test. Since 00:22 on 1 January, a Godot without a window loads each file only when something asks for it.
- The bookings were never changed to match. Measured on 1 January after 05:00, Linux Godot, in MB:

| Job | Books | Middle job used | Most used |
|---|---|---|---|
| Battle rules tests (`unit/combat`) | 2400 to 3100 | **279** | 618 |
| Import (reading in changed files) | 2500 | **811** | 1498 |
| Run screens tests | 2400 to 3100 | 3469 | 3674 |
| Tests with a battle | 2400 to 3100 | **3917** | 4321 |
| Content check | 2800 | **3951** | 4067 |
| Fast tests (`--fast`) | 5500 | 3805 | 3805 |

- So small jobs wait for memory they don't need, and big jobs start when there is not enough. Since 30 December the memory guard had to stop
  about 80 jobs to save the PC.
- What fills the memory is pictures. Without a window, Godot keeps every loaded picture in ordinary memory. An earlier study counted about
  1 GB of pictures stored as plain pixels (`docs/research/2026-12-31/less-memory-per-godot-job.md`).
- **It is growing fast.** The content check, which loads everything, needed about 1.8 GB on 27 December and 4.0 GB on 1 January.
- 30 of the 241 files name the battle scene file directly; a few more reach it another way. Only the 27 files for rules, tools and small screen parts are truly light, and they take 4
  seconds together.

### Which tests depend on the real clock

**Group A: these compare a real duration, or a short real limit, with a number.** They can fail just because the PC is busy.

| File | Lines | What it expects |
|---|---|---|
| `unit/battle/test_ultimate_timeline.gd` | 253, 257, 269 | blows on time, gaps within 0.05 s |
| `integration/test_options_tabs.gd` | 137, 139 | music back within 0.9 s |
| `unit/battle/test_impact_frame.gd` | 443, 452 | real time between flashes |
| `unit/battle/test_hit_reaction.gd` | 59, 62 | settled within 8 s |
| `unit/battle/test_toon_look.gd` | 70 | flash gone within 8 s |
| `unit/audio/test_audio_map.gd` | 126 | second track within 3 s |

The blow-timing test has failed 4 times in the helper reports still on disk, more than any other test.

**Group B: these give up after 20 to 120 real seconds.** They fail when one load takes longer than the limit, as tonight.

| File (`integration/` unless named) | Line of the limit |
|---|---|
| `test_battle_end_screens.gd` | 28 |
| `test_battle_scene.gd` | 35, 65, 358 |
| `test_battle_controls.gd` | 25, 172 |
| `test_battle_hud.gd` | 296 |
| `test_battle_left.gd` | 21 |
| `test_focus_walk.gd` | 202, 314, 398 |
| `test_gamepad_battle.gd` | 34 |
| `test_hero_theme_battle.gd` | 50 |
| `test_hud_sounds.gd` | 26 |
| `test_locked_moves.gd` | 34, 109 (109 waits up to 10 minutes) |
| `test_menu_controls.gd` | 70 |
| `test_ult_focus.gd` | 20 |
| `test_ultimate_aftermath.gd` | 126, 163 |
| `unit/battle/test_battle_entry.gd` | 33 |
| `unit/battle/test_impact_frame.gd` | 178, 193, 313, 359 |

**Group C: these wait a fixed moment (0.1 to 3 seconds), then look.** Mostly safe, because the wait and the thing waited for slow down
together. They can still fail when sound or background loading is involved (my judgement, not measured).

| File | Lines |
|---|---|
| `integration/test_battle_hud.gd` | 245 |
| `integration/test_battle_scene.gd` | 83, 114, 119 |
| `integration/test_collection.gd` | 152, 157 |
| `integration/test_hero_looks.gd` | 177 |
| `integration/test_locked_moves.gd` | 65, 73 |
| `integration/test_options_tabs.gd` | 63, 99, 128, 132 |
| `integration/test_screen_layout.gd` | 130, 174, 176 |
| `unit/audio/test_audio_map.gd` | 110, 122 |
| `unit/audio/test_hero_theme.gd` | 55 |
| `unit/battle/test_effects_player.gd` | 27, 47, 75, 107, 110, 127, 130, 144 |
| `unit/battle/test_face_mouth.gd` | 190 |
| `unit/battle/test_weight_recipes.gd` | 256, 337, 353 |
| `unit/run/test_run_end.gd` | 135 |
| `unit/run/test_run_end_layout.gd` | 80, 82 |
| `unit/test_grid_mark.gd` | 21 |
| `unit/test_hero_view.gd` | 30, 53, 106 |

## 2. The options

| Option | Saves | Risk | Work |
|---|---|---|---|
| Waits that count frames too | tonight's failures | low | small |
| Right bookings | waiting, stopped jobs | low | small |
| A steady game clock | flaky timing tests, some minutes | medium | medium |
| One half for battles, one for the rest | about half the memory | slower on a quiet PC | small |
| Tiers picked from the changes | most of the run, most times | something slips through until night | medium |
| Full check on the Linux Godot | a way out when Windows is full | low | small |
| Smaller pictures | up to 0.75 GB a job | looks may change | medium |
| Retry a flaky test once, alone | a wasted rerun | can hide a real fault | small |
| One Godot that stays open | start-up time | old state leaks in | large |
| Load only when asked | done last night | none left | done |
| Split by measured time | done already | none left | done |

**Waits that count frames too.** A shared wait gives up only when the seconds are over **and** the game has had, say, 3,000 frames to get
there. A long load is only one or a few frames (I infer this from the logs), so it can no longer eat the limit. A battle that is truly stuck still fails.

**A steady game clock.** Godot has a start option, `--fixed-fps 60`. Every frame then counts as exactly one sixtieth of a second, however
long it really took, and Godot does not wait between frames. Our film scripts already use it.
- It fixes the blow-timing test at the root, and the ultimates would play as fast as the processor can go.
- It does not touch code that reads the PC's own clock: the sound hub, the flash limiter and the voice rules. The last two already let a test
  hand them another clock; the sound hub does not.
- Sound keeps playing at real speed, so the music tests stay outside (a short list in the runner).
- The test tool's own time limits run on the game clock too, so some would end early and need a bigger number.

**One half for battles, one for the rest.** Battles in one program means one copy of the models, not two. On a quiet PC two battle halves are
faster, so the runner should pick: two battle halves when 9 GB or more is free, otherwise one.

**Tiers.** There is already a fast tier: `tools/test.sh --fast`, 172 files, 320 seconds and 3.8 GB when a helper measured it. It is too big
for a data change and it is not chosen for you. Of 1,778 commits since 25 December, 667 touched only documents and 394 touched game data but no code.

| What changed | What runs | Roughly |
|---|---|---|
| Documents only | nothing | seconds |
| Data in `content/` only | quick data check, content check, content tests | 2 to 4 minutes |
| Battle rules (`game/combat`) | rules tests, content check | 2 to 4 minutes |
| Battle, screens, sound | above, plus files that use what changed | 10 minutes |
| Shared tools, or before the morning join | everything | 12 minutes or more |

The times are guesses from measured parts (a content check runs 104 seconds in the middle case). **The full run stays the gate once a night.**

**Full check on the Linux Godot.** `tools/heavy.sh` refuses a full check in every work folder, including `~/gameboy-work/check`, the folder kept
for checks. It needs an exception for that one folder, and the folder should sit on the fast disk.

**One Godot that stays open.** I advise against it. Calling many files in one go already gives most of the gain, and a program that stays open
keeps old scripts and growing memory.

**Retry once, alone.** Only for the files in group A, and the report must say "passed on the second try". For any other test a retry hides faults.

## 3. My pick: the jobs, best saving first

"Saved" is my estimate for a busy night; only the numbers in part 1 are measured. Helper times are for an AI helper: the writing takes
minutes, and nearly all the rest is Godot runs (a full run takes 12 minutes on a quiet PC) plus the line.

1. **Waits that count frames, and the 17 MB log.** Saves a whole failed check, 30 to 60 minutes each time the PC is busy.
   - Files: new `tests/helpers/waits.gd`; the files in group B; `test_battle_end_screens.gd` line 132 (compare with `is_same` in a loop),
     and the same pattern in `unit/battle/test_impact_frame.gd` line 556.
   - Proof: the files in two calls, all passing, no "is_inside_tree" line in the log, and `test_retry_gives_a_fresh_battle` under 5 seconds.
     Also a made-up wait that never comes true must still fail.
   - Model: Sonnet. About 0.75 hours.
2. **Right bookings in `tools/heavy.sh`.** Saves part of the line: on 1 January after 05:00 imports waited 7.7 hours and tests 6.5 hours, all helpers added up.
   - Rules tests 700 MB, import 1600, content check 4100, tests with a battle or run screens 4200, `--fast` 4200. Any other test file keeps today's number.
   - Honest cost: two battle jobs will no longer start side by side. Today they do, and then the PC crawls or the guard stops one.
   - Files: `tools/heavy.sh`, `tools/_test/test_heavy.py`, the table in `docs/testing.md`.
   - Proof: the guard's own tests; `--plan` for each kind; the next night's list shows fewer jobs stopped (exit code 76) and shorter waits.
   - Model: Opus. About 0.5 hours.
3. **Tiers picked from the changes.** Saves 5 to 10 minutes for each small join.
   - Files: new `tools/check_change.sh` (already on the queue as one ticket for import, tests and content check), `docs/testing.md`, `docs/helper-brief.md`.
   - It lists the files a branch changed, prints the tier and the reason, then runs it. Anything it does not know gets the full tier.
   - Proof: a dry run over the last 50 joins, showing the tier of each; then one real run per tier, timed.
   - Model: Opus, because a wrong choice here hides faults. About 1 hour.
4. **One half for battles when memory is short, and the full check in the check folder.** Saves about 4 GB at the worst moment.
   - Files: `tools/test_parallel.py`, `tools/heavy.sh` (the exception for `~/gameboy-work/check` only).
   - Also let it stop early: if the first battle takes over 3 minutes, say "the PC is too busy" and quit, in place of crawling on.
   - Proof: one full run each way, with the peak memory and minutes of both, and the same number of test cases.
   - Model: Opus. About 1 hour. After job 2, since both edit `tools/heavy.sh`.
5. **The steady game clock.** Saves the flaky timing failures and perhaps 2 to 4 minutes a run.
   - Files: `tools/test.sh`, `tools/test_parallel.py` (the option and the list of sound tests without it), then the tests that need a change.
   - First try it on three files only: `test_ultimate_timeline`, `test_walk_home`, `test_ultimate_aftermath`. If they are not faster, stop and report.
   - Proof: the blow-timing test passes five times while an import runs beside it; a full run before and after with the same number of cases.
   - Model: Opus for the runner, Sonnet for converting tests. About 2 hours.
6. **Retry group A once, alone.** Saves one rerun, 12 minutes or more, on a night with a flaky failure. Skip it if job 5 makes them steady.
   - Files: `tools/test_parallel.py` and a short list beside it. Proof: a test made to fail once is reported as "second try", and one that always fails still fails.
   - Model: Opus. About 0.5 hours.
7. **Smaller pictures.** Saves up to 0.75 GB on every battle test, content check and the game itself, and slows the growth.
   - 1,236 picture settings under `assets/` still say "plain pixels". Start with two heroes, and make before and after pictures for the owner.
   - Proof: peak memory of the content check, and the owner seeing no difference. Leave the light maps alone: their colours steer the cartoon shading.
   - Model: Opus. I have no basis for the hours: re-reading that many pictures was never timed.

Do 1 and 2 first, side by side: they touch different files and need no decision from the owner.

## What I did not check

- I ran no Godot and no test. Causes marked "I infer" come from reading the logs and the code.
- The Windows Godot's memory is not in the list of peaks. The 4.2 GB per half tonight comes from the coordinator.
- One Godot running every battle file was not measured since last night's change. On Linux I expect 4 to 5 GB.
- Helper times for slow files come from a shared, busy PC, so they show the worst case, not the work in the test.
