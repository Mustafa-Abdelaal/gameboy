# What makes the work faster

> **Read this first.**
> Sessions are fast (about 2 items per active hour). The slow feel comes from 9 to 20 hour gaps between sessions, because every item is started by hand, and from the long list still ahead (about 61 agent hours of D items by BUILD-ORDER sizes).
> The best buys are: chain the next items so they run back to back, redo the "same picture every time, skip the lead-in" capture change (the saved patch no longer applies), then make the F10 tuning panel replay on its own after every slider move.
> Next step: the capture change (about 2 agent hours), because every later item uses captures.

Terms. "Capture" is the invisible screenshot or clip route in `tools/screenshot.sh` and `tools/capture_clip.sh`. "Lead-in" is the first frames a capture renders only to let the scene settle. "F10 panel" is the in-battle tuning panel (`game/battle/tuning_panel.gd`). "Agent hours" is what BUILD-ORDER.md calls size. "Results 24, 25, 26, 29, 30" are the files in `docs/research/results/`.

## Where the time goes today

Measured from git history (commits B01 to D01, 14 to 17 December):

- 26 items landed in about 65 hours of wall clock. That is about 2.5 hours per item.
- The commits cluster in five bursts totalling about 13 active hours. That is about 0.5 hour per item, about 2 items per active hour.
- The gaps between bursts are about 20 h, 16 h and 9 h. These idle gaps are the biggest block of time.
- Added lines B01 to D01 outside docs/research: game 4,446, tests 3,318 (43% of game plus tests), content 1,422, tools 684, assets 1,001. Single items such as B25 were 531 game lines plus 553 test lines.
- Left to do: D02 to D15, about 61 agent hours by BUILD-ORDER sizes (D02=2, D03=6, D04=4, D05=3, D06=1, D07=4, D08=8, D09=5, D10=8, D11=2, D12=4, D13=4, D14=2, D15=8), plus the owner's tuning steps O1 and O3.
- Every fresh session reads `docs/STATE.md`: 39 KB, 17 lines over 1,000 characters (about 10k tokens, a guess).
- A still capture takes about 41 s, a clip about 50 s (result 24; software drawing is 265 to 440 ms per frame). Pose-cover and pipeline checks take about 2 and 3 minutes.

BUILD-ORDER sizes (B22=6, B24=8, B25=8) are far above the 14 to 34 minute commit spacing. Either sizes overstate, or sessions overlap. Treat sizes as relative, not hours.

## Ranked build items

Ranked by time saved per hour spent. Items 1 and 2 are my own judgement, not from the results.

| # | Name | In plain words | Files | Size | Done-check | Check first |
|---|---|---|---|---|---|---|
| 1 | Chained item runs | Start the next shot-list item as soon as the last commits, so no 9 to 20 hour gap | `production-director` skill, `docs/workflows.md` | 1 | Two items land back to back overnight | Owner agrees to unattended runs (question 1) |
| 2 | Deny the sweeping git commands | Block `git add -A`, `git add .`, `git commit -a` (commit `1f3f14e` swept 215 files; two sessions share the folder) | `.claude/settings.json` | 0.2 | Command is refused | None |
| 3 | Same picture every time, skip the lead-in | Seed the random numbers, use game time not wall-clock, switch the viewport off during the lead-in. Stills about 41 s to about 8 s, clips about 50 s to about 28 s, pixel-identical in result 24 | `game/boot/screenshot_tool.gd`, `game/battle/effects_player.gd`, `game/battle/placeholder_motion.gd`, `game/audio/audio_hub.gd`, `tools/screenshot.sh`, `docs/testing.md` | 2 | Same still twice gives 0 differing pixels; skipped still equals fully drawn still | Redo by hand, the patch fails (see below) |
| 4 | F10 auto-replay and loop | After a slider release replay the move; loop; solo or mute by cue kind. Replay already takes 19 to 27 ms (result 30) | `tuning_panel.gd`, `battle.gd:453-463` (R key calls `_rehearsal_run` then `restart()`) | 8 h (about 1 day) | Release a slider, move replays within 0.1 s | Owner's O3 hour is where it pays |
| 5 | F10 undo, compare with last, show only changed | Undo through `UndoRedo` with `MERGE_ENDS` (so one drag is one step); a compare toggle | `tuning_panel.gd`, `tuning_fields.gd` | 12 h (1.5 days) | Drag, undo, value returns | Result 30 tested undo only in scratch |
| 6 | Quiet fast verify | Add `--fast` and `--only` to `tools/verify.sh` | `tools/verify.sh` | 0.5 | `--only tests` runs only tests | Time `tools/verify.sh` first (not measured) |
| 7 | F10 file watch | Reload when a `.tres` changes on disk, 1 s resolution, 0.03 ms per poll | `tuning_panel.gd` or `battle.gd` | 4 h | Edit a `.tres` in an editor, battle updates | Do after 4 and 5 |
| 8 | Two settings in `project.godot` | `gui/common/auto_focus_strategy=1`, `input_devices/joypads/ignore_joypad_on_unfocused_application=true` (result 29) | `project.godot` | 0.25 | Arrow keys move menu focus; tests pass | Walk each menu |
| 9 | Four missing geometry tests | HUD inside screen, text inside its box, T-pose, missing material (3.3 s, result 24). Framing test already exists (B20) | `tests/` | 2 | Tests fail on a broken scene | Production-director says no visual tests, decide |
| 10 | Fix stale text | See section "Out of date" | skills, docs | 0.75 | Grep finds no old names | None |
| 11 | Slim STATE.md | Short current page plus a log file | `docs/STATE.md` | 0.5 | Under 8 KB | Check nothing else reads the long lines |
| 12 | Two sessions in worktrees | Gameplay and model sessions stop sharing one folder | `.gitignore` | 0.25 plus 26 s cold import | `git worktree list` shows two | Windows git and WSL paths (question 5) |

## Detail for the top items

### Item 3: same picture, skip the lead-in

Source: result 24. The saved patch `docs/research/results/24-scratch/24-lab.patch` does not apply: `git apply --check` fails on the `effects_player.gd` hunk (old line 568) and the `screenshot_tool.gd` hunk (old line 19). `screenshot_tool.gd` is now 409 lines with new `cover`, `pipelines` and `shot` modes. Only the new test files under `tests/scratch24/` would apply. Redo these by hand:

1. Wall-clock reads to game time: `effects_player.gd:696` (shader `t` from `Time.get_ticks_msec()`), `effects_player.gd:1037` (damage-number stagger; the skip is only pixel-identical after this moves to game time). Also `audio_hub.gd:107` and `:122` (music ducking).
2. Seed the global random generator and fix particle seeds. Unseeded reads: `effects_player.gd:450, 477, 1043`, `placeholder_motion.gd:22`, `audio_hub.gd:148, 149, 165` (pitch, volume, sound pick), `battle.gd:679` (`_run_seed = randi()`). Take a `--seed=N` flag.
3. In `screenshot_tool.gd`, set `RenderingServer.viewport_set_update_mode(viewport_rid, RenderingServer.VIEWPORT_UPDATE_DISABLED)` for the lead-in frames, and `VIEWPORT_UPDATE_ALWAYS` again 2 frames before the grab. In clip mode use `VIEWPORT_UPDATE_ONCE` only for kept frames. `render_loop_enabled=false` did not help (result 24).
4. `tools/screenshot.sh` passes no `--fixed-fps` today (only `capture_clip.sh` passes 30). Pass `--fixed-fps 30 --seed=1`.
5. Update `docs/testing.md` (it says frames are deterministic and gives 50 s and 80 s).
6. Also speeds `check_pose_cover.sh` and `pipeline_probe.sh`, and makes before and after captures comparable.

### Items 4, 5, 7: the F10 panel (result 30)

Today the panel has the effects colour pickers and palette dropdowns (B24) and the lighting group (D01), but no undo, compare, presets, auto-replay or file watch. The number walker (`tuning_fields.gd`) still reads only int and float; enums, bools and vectors are skipped. The census found about 1,496 numbers, 455 colours, 848 vectors, 298 enums; the panel reached about 9%. For the golden stage widen only what Welt's basic attack and ultimates need. Warning from result 30: saving through `ResourceSaver` rewrites ids and drops default-valued fields, so diffs get noisy; check the first Save diff before trusting it. Do not adopt an addon.

### Item 2 and 6: hooks and rules (result 25)

`.claude/settings.json` has only an allow list and the `Read(docs/archive/**)` deny. Add the three deny rules. `verify.sh` already prints a short failure summary (B01), so the 35k-token dump result 25 complained about is solved. Postpone the Stop hook and the content hook (files under `25-agent-workflow-files/`, only tested with a fake Godot): while another session is running, a Stop hook would see its half-written files.

### Item 12: worktrees for two sessions

Steps from result 25: add `.claude/worktrees/` to `.gitignore`; start with `claude -w ui`; in the worktree `git rebase main`; in the main folder `git merge --ff-only worktree-ui`. WSL git is 2.53, so `worktree.useRelativePaths` works there. The Windows git version is unknown. Only one worktree exists today (the main one). The cost: the owner sees UI work only after it merges.

## Out of date since 14 December, and contradictions

- The capture patch no longer applies (see above).
- Result 25 says `verify.sh` dumps 35k tokens. B01 fixed that.
- Result 30 says the first panel step is "widen the walker to colours, enums, bools, vectors". B24 did effects colours and palettes only.
- `.claude/skills/content-authoring/SKILL.md:18` and `:29` still say `content/skills/` and `SkillData`.
- `docs/workflows.md:71` still describes visual-qa rounds P0 to P3, three rounds.
- `.claude/agents/visual-qa.md:4` says Sonnet; BUILD-ORDER.md line 13 says Haiku.
- `docs/testing.md` still says frames are deterministic. They are not until item 3.
- `production-director` still sends noisy jobs to a Haiku `test-runner` (result 25 says retire it for plain verify runs), and says do not write tests for visuals, while recent commits added many camera, trail and pose tests (30% of added lines are tests).
- Result 24 says keep captures out of git. `docs/research/captures/` is 33 MB and committed. CLAUDE.md says nothing belonging to the game is ever ignored, so the owner decides.
- Result 25 wants motion builders to look at one clip sheet; CLAUDE.md says visual-qa checks stills only.
- `git ls-files -s tools/capture_clip.sh` shows mode 100644 (not executable in git); harmless on /mnt/f, but a fresh clone on Linux would fail.
- Result 24's video and loudness route needs `ffmpeg`, which is not installed in WSL.
- Results 26 and 29 disagree mildly on the graphics driver; 29 says leave it alone.

## Tested versus guessed

- Result 24: timings measured on one cloud machine with no GPU; the skip was checked pixel by pixel (0 differ). Fuzzy diff tools missed a 6% brightness change, so use exact match. Solid.
- Result 25: hooks tested only with a fake Godot, never in a live session. Worktree steps are from docs, partly tried. Medium.
- Result 26: file counts and sizes real (zip 145 MB, 123 MB with compressed textures); frame times were not measured. Target hardware unknown. Load-on-demand saving (about 2 s boot, 320 MB) is a measurement on the bench, still valid: `skin_data.gd:10` is a hard `PackedScene` reference and `content_registry.gd:37` loads everything.
- Result 29: headless tests T1 to T5 passed. `project.godot` has no `[gui]` or `[input_devices]` section yet, so both settings are still new.
- Result 30: scratch tests T1 to T8 passed; effort numbers (tools 1 to 4 about 6 days, tool 5 about 3 days) are guesses.
- Me: I checked every file location by search and ran `git apply --check`. I did not run Godot (not allowed), so no timing here is new. The pace numbers come from git commit times, and idle gaps may include the owner sleeping or playing.

## Drop or postpone for a golden-stage-only focus

- Windows export and the bench (result 26): only matters when a friend needs a build. Do the 5 minute owner step O2 (GPU time) when convenient.
- Load models on demand: nothing hurts yet with one battle; do it with the second character.
- Golden stills (exact-match image tests): the look is still changing, they would break every commit.
- Presets and the full panel widening: only what Welt's moves need.
- Stop hook and content hook: wait until sessions are separated.
- `/doctor prompt-audit`: nice but not on the path.
- Movie Maker video and loudness list: pick up when D09 sound work starts (and install ffmpeg then).
- Any addon for tuning: result 30 says no.
