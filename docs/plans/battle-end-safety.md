# Battle end safety: build plan

> **Read this first.** Do step 0 before anything else, or a test can overwrite the owner's real saved run.
> Join `work/helper-16` first. All `battle.gd` changes go to one helper (Helper A).
> Line numbers are from main on 2026-12-31. `battle.gd` does not move with helper-16; `run_state.gd` moves down about 8 lines after line 347.

## Words used here

- **Run**: the roguelike mode, a path of fights and shops. **Endless**: waves of enemies until you fall. **Golden fight**: the one fixed fight with a set number of waves.
- **Sim**: the rules code (`game/combat/`). It works out a whole action at once; the screen then shows it over the next seconds. So a fight is **decided** (`sim.is_over()` is true) before the player sees the last blow.
- **Signal**: a "finished" message the code waits for. **Tween**: a timed movement or fade. A tween that is stopped early never sends "finished".
- **Frame**: one screen redraw.

All paths are under `/mnt/f/Projects/gameboy/`.

## Step 0: protect the real save

`tests/integration/test_battle_end_screens.gd` sets no save folder of its own. Its test `test_a_run_fight_keeps_the_gold_and_offers_continue` (about line 140) starts a run and wins a fight. Once fault 1 is fixed, that would write over `user://run_save.json`.

Add to that file, the same way `tests/unit/run/test_run_end.gd` does it:

- `before_test`: `SaveStore.path_override = "user://test_battle_end_tmp.cfg"` (the run save then goes to `..._tmp_run.json`, the profile to `..._tmp_profile.json`).
- `after_test`: `SaveStore.delete_run()`, `SaveStore.delete_profile()`, and only then `SaveStore.path_override = ""`.

Every new test below does the same, with its own file name. A scripted or hand-driven check of a run must set `path_override` too, before the run starts.

## Fault 1: a won run fight can be lost

**The player sees:** they beat a map fight, the victory screen shows, they press "Main menu", then "Continue", and have to fight it again. The gold and XP are gone.

**Cause:** `run_state.finish_battle(sim)` is only called in `_show_run_end` (`game/battle/battle.gd:3399`), and nothing saves the run after it. `finish_battle` is at `game/run/run_state.gd:741`.

**Fix**

1. `game/run/run_state.gd`, `finish_battle`: add a parameter `clear_statuses := true`. Call `sim.clear_all_statuses()` only when it is true. (Statuses are things like burn or shield. They are not saved, and the screen is still showing the last action.)
2. `battle.gd`, new function next to `_show_run_end`:
   ```gdscript
   ## Books and saves a run fight the moment the sim has decided it, before the ending is shown.
   func _settle_if_decided() -> void:
   	if run_state == null or sim == null or not sim.is_over() or not run_state.is_open():
   		return
   	_run_gold = run_state.finish_battle(sim, false)
   	RunSession.save()
   ```
3. Call it as the first line of `_play(events)` (line 1656), before any `await`.
4. In `_show_run_end`, replace line 3399 with `_settle_if_decided()`. `_run_gold` is already filled.
5. `_update_wave_label` (line 3430; helper-16 changes this line to "Stop %d / %d"): `nodes_cleared` now goes up before the ending plays, and this label can refresh mid-playback (line 1998, when a new enemy walks in). Use `run_state.nodes_cleared + (1 if run_state.is_open() else 0)`.
6. `reload_content` (line 1380, the F9 key): if `run_state != null and not run_state.is_open()`, the fight is already booked. After reloading, call `_continue_run()` instead of `restart()`.

A lost fight or a beaten boss ends the run: `finish_battle` then sends `ended`, which deletes the save and records the result. `RunSession.save()` already skips a finished run. So this also stops the player escaping a loss by leaving during the death animation.

**Test first** (`tests/integration/test_battle_end_screens.gd`): start a run as the existing run test does (`RunSession.start_demo(5)`, choose a fight node, open the battle). Empty `sim.enemy_queue`, set every enemy but one to `hp = 0` and the last to `hp = 1`. Confirm an attack on it. **Without waiting for the ending**, assert `SaveStore.load_run()["nodes_cleared"] == 1` and that the end screen is not shown yet. Then wait for the end screen and assert the gold label is still right and the gold was paid once.

**Risk:** medium. Anything during playback that reads "is the node open" or `nodes_cleared` now sees the new value. `tests/unit/run/test_run_end.gd` must still pass.

## Fault 2: "Give up" turns a win into a loss

**The player sees:** in the golden fight the last boss is falling, they open pause and press "Give up", and get the defeat screen.

**Cause:** `_give_up` (`battle.gd:3357-3375`) never asks whether the fight is already decided. It stops the animation (`_stop_move`) and calls `run.abandon()`.

**Fix:** in `_give_up`, right after `_close_pause()` and before `_stop_move()`:

```gdscript
if run_state == null and sim != null and sim.is_over():
	if sim.outcome != BattleSim.Outcome.VICTORY or (run.encounter != null and run.is_final_wave()):
		return  # decided: let the ending play
	run.record_wave_result()  # a cleared endless or middle wave counts, then give up as usual
```

Check the exact name of `outcome`'s enum against `finish_battle`. `record_wave_result` does nothing the second time, so giving up from the reward screen still works.

In a run fight, "Leave" needs no change: with fault 1 fixed, the result is already saved, so going to the menu cannot alter it.

**Test first** (same file): golden fight on its last wave, one enemy left at 1 hp. Confirm the attack, call `battle._give_up()` at once, wait for the end screen, assert it reads victory. Second case: an endless wave cleared, `_give_up()` during the kill, assert `waves_cleared` counts that wave.

**Risk:** low.

## Fault 3: the battle screen can wait forever

**The player sees:** after an attack the buttons never come back. Only quitting helps.

**Cause:** the screen waits on counters and signals with no time limit. Example: `_drain_hits` (`battle.gd:2525-2529`) waits until `_pending_hits` is 0. Another: `move_to` (`game/battle/combatant_view.gd:2224`) returns a tween that is stopped if the same fighter is moved again, and then "finished" never comes.

**Fix**

1. `game/content_types/battle_presentation_config.gd`: add `@export var wait_limit_seconds := 0.0` (the longest the screen waits for one animation step before moving on).
2. `content/presentation/battle_presentation.tres`: set `wait_limit_seconds = 20.0`. Long ultimates must fit inside it.
3. `tools/validate_content.gd` (the loop at line 385): report it if it is 0 or less.
4. New file `game/battle/wait_limit.gd`, a small static helper used by both `battle.gd` and `cue_player.gd`:
   - `until(node, done: Callable, limit, label)`: one frame at a time until `done.call()` is true or the limit is spent.
   - `for_signal(node, sig, limit, label)`: connect a one-shot flag to the signal, then `until` the flag is set.
   - `for_call(node, work: Callable, limit, label)`: for waits on another function (such as `fx.hit`). A wrapper awaits it and sets the flag.
   - Count only frames where the tree is **not paused**. Per frame add `clampf(delta / maxf(Engine.time_scale, 0.01), 1.0 / 240.0, 0.25)`. This ignores slow motion, still moves if time is frozen, survives film capture, and a single disk stall cannot use up the limit.
   - On time-out: `push_warning("battle wait timed out: %s" % label)` and return. The caller carries on. Keep the existing `_generation` checks (the counter that cancels old waits after a restart).
5. `battle.gd`, use it at every wait below:
   - Loops: `_drain_hits` 2528, `_wait_for_mark` 2509, `_finish_ultimate` 1738, `_play_together` 1764, BATTLE_ENDED 2115, `_start_after_arrival` 1262.
   - Signals: `_lunge` 2670, `_return_lunger` 2686, `flash().finished` 1992 and 2351, `play_defeat` 2149, `tween.finished` 2207, `came_forward.finished` 2096.
   - Other functions: 1253 (warm-up), 2248 (ultimate cinematic), 2559 (`fx.hit`).
6. When `_drain_hits` times out, set `_pending_hits = 0`. At the two places that subtract one (`_marked_hit` about 2520, `_fall_beside_the_move` about 2160) use `maxi(_pending_hits - 1, 0)`.
7. `game/battle/cue_player.gd`, same helper: `_until` 338, `let_body_finish` 412, `hit` 475, `_wait_for` 582, 609, 872, 939/949, 974/984, 1050, 1085, 1120, `await player.finished` 1300, the `move_to` waits 1472/1481, 1499 (`fx.hit`), 666.

Plain `_wait(seconds)` calls (line 3532) stay: they always finish.

**Test first** (new `tests/unit/battle/test_wait_limit.gd`): no save is touched. Call `until` with a condition that is never true and a limit of 0.2; assert it returns. Same for a signal nobody sends, and check that a condition that becomes true returns early. Then in `test_battle_end_screens.gd` (own save folder): copy the config with `duplicate()`, set a small limit, set `battle._pending_hits = 1`, await `_drain_hits()`, assert it returns and the count is 0.

**Risk:** medium-high. It touches many waits. A limit that is too short would cut a long ultimate. After the change, run a few full fights and check the log has no time-out warnings.

## Fault 4: slash effects skip the flash limiter

**The player sees:** Kiana's or Raiden Mei's quick slashes flash bright more than 3 times a second, even with "flashes off".

**Cause:** the limiter is `game/battle/flash_limiter.gd` (`FlashLimiter`); effects ask it through `_claim_flash` (`game/battle/effects_player.gd:588`). `_slash` (same file, lines 524-545) draws a bright crescent without asking it or checking `SaveStore.flashes_on()`.

**Fix** (only inside `_slash`, so all its callers are covered: the slash, bite and cross-slash effects):

```gdscript
var strength := 1.0
if not SaveStore.flashes_on():
	strength = _soft_strength()
elif not _warming and not _claim_flash(style.slash_time):
	strength = FlashLimiter.soft(<feedback.flash_repeat_strength, null-guarded as in _soft_strength>)
color.a *= strength
```

Put this before `_mat(color, ...)`. `_warming` is the hidden pre-draw at battle start and must not take the slot.

**Test first** (`tests/unit/battle/test_effects_player.gd`, use its `_player()` helper): `FlashLimiter.reset_for_test()` and a fake `FlashLimiter.clock`. Call `_slash` once, wait a frame, call it again: the first crescent is full strength, the second is at the repeat strength. With flashes off, the first is faint too. Turn flashes off only after setting `path_override = "user://test_slash_tmp.cfg"`, and reset the limiter and the override afterwards.

**Risk:** low for code. The look changes (see the question below). Slash trails and ribbons are not limited and are left alone here.

## Fault 5a: pause "Restart" asks nothing

**The player sees:** one slip on the gamepad and a long endless fight starts again from wave 1.

**Cause:** `game/main/pause_menu.gd:55` connects the button straight to `restart_requested.emit`.

**Fix:** add `_ask_restart()` shaped like `_ask_give_up` (lines 183-190): `ChoiceBox.ask(self, "Restart this battle from the start? Your progress in it is lost.", ["No", "Restart"])`. On answer 1 emit `restart_requested`, otherwise give the focus back to the Restart button. Connect line 55 to it. The Restart button on the end screen stays as it is (nothing to lose there).

**Test first** (`tests/integration/test_menu_controls.gd`, which already has its own save folder): the test `test_give_up_asks_and_restart_starts_over` (line 110) expects an instant restart. Change it: press Restart, assert a question box is up and the battle is unchanged; press "No", still unchanged; press again, choose "Restart", assert it restarted.

**Risk:** low.

## Fault 5b: "Continue" silently deletes a broken save

**The player sees:** they press "Continue", the menu just reloads, and the Continue button is gone for good.

**Cause:** `RunSession.resume()` (`game/run_ui/run_session.gd:80-90`) logs a warning and calls `SaveStore.delete_run()`. `_on_continue_pressed` (`game/main/main_menu.gd:429-433`) then reloads the menu. A removed hero or item also lands here, not only a damaged file.

**Fix**

1. `game/run/save_store.gd`: add `static func keep_broken_run() -> String`. Copy `_run_path()` to `_run_path().get_basename() + "_broken_<date and time>.json"` with `DirAccess.copy_absolute`. Return the new path, or "" if the copy failed.
2. `run_session.gd`, `resume()`: call it before `delete_run()`. Delete only if the copy worked. Keep the path in a static `broken_copy` so the menu knows what happened.
3. `main_menu.gd`, `_on_continue_pressed`: on failure, do not reload. Show `ChoiceBox.ask(self, "Your saved run could not be opened. A copy of the file was kept.", ["OK"])`, remove `ContinueButton` and focus the Run button. If the copy failed, say "Your saved run could not be opened. The file was left where it is."

Not checked: a file that is valid JSON but holds wrong types might crash `RunState.from_dict` (`run_state.gd:175`) before it returns null. The builder should try one case in the test.

**Test first** (`tests/unit/run/test_run_end.gd`, which has its own save folder): write `not json` to `SaveStore._run_path()`, call `RunSession.resume()`, assert false, the run save is gone, and a `_broken_` file holds the same text. Delete that copy afterwards. In `tests/integration/test_main_menu.gd`: with a broken save, press Continue and assert the message box shows and the menu did not reload.

**Risk:** low.

## Fault 6: F9 in endless restarts at wave 1

F9 is the developer key that reloads all game data and restarts the battle.

**The player sees:** on wave 7, tuning a number and pressing F9 sends them back to wave 1.

**Cause:** `reload_content` (`battle.gd:1380-1390`) calls `restart()`, which builds a new `EndlessRun` (lines 1007-1032), so the wave is 0 again.

**Fix**

1. `game/run/endless_run.gd`:
   - Keep `taken` (ids of the upgrades picked; `apply_card`, line 221, adds them).
   - At the top of `start_wave`, before it uses the random generator, fill `wave_start`: `wave`, `rng.state`, `waves_cleared`, `enemies_defeated`, a copy of `taken`, and for each hero in the three zones: id, share of HP left, energy, support charge.
   - Add `resume_from(snapshot)`: rebuild the three zones by hero id from the new data, re-apply the upgrades by id from the new upgrade list (skip any that are gone), set HP as the share of the new maximum (0 stays 0), energy no higher than the new maximum, restore the counters and generator state, and set `wave = snapshot.wave - 1` so `start_wave` replays it.
2. `battle.gd`: give `restart` an optional `resume := {}`, applied to `run` just before `_start_wave()` (about line 1031). In `reload_content`, copy `run.wave_start` first, only when `run_state == null`, `_rehearse_id == &""` and `run.encounter == null`, and pass it in.

The golden fight still restarts from its first wave, and so do both Restart buttons.

**Test first** (new `tests/unit/run/test_endless_resume.gd`; no save is touched): play an `EndlessRun` to wave 3 with one upgrade and a hurt hero, take `wave_start`, call `resume_from` on a fresh run with the same seed, call `start_wave`. Assert the same wave number, same enemies, same HP, attack and energy. Also check `test_battle_scene.gd` lines 84 and 115, which call `reload_content`.

**Risk:** medium. Anything else that changes a hero between waves and is not in the snapshot is lost (for example a transformation). The builder should read `Combatant` and `adopt_party` once and add what persists.

## Fault 7: Alice's face close-up leaves error lines

**The player sees:** nothing. Test runs with no window print 3 `material is null` lines each time Alice is removed (`docs/queue.md`, row F25).

**Likely cause (not proven):** `_show_through` (`game/battle/face_close_up.gd`, about lines 67-90) puts copied materials on her face pieces and never puts the originals back.

**Fix:** before each `set_surface_override_material`, store `[mesh, surface, mesh.get_surface_override_material(surface)]`. In `_exit_tree()`, restore each one where `is_instance_valid(mesh)`, then empty the list. If this node is ever moved to another parent, the effect would be lost; check that it is not.

**Test first** (`tests/unit/battle/test_face_close_up.gd`): note each piece's override, create the close-up, free it, assert the overrides are back. Then run `tools/test.sh res://tests/unit/battle/test_face_cue.gd` and count the error lines. If they are still there, the cause is elsewhere: report it, do not guess further. No save is touched.

**Risk:** low.

## Build order

**Helper A** (the only one that edits `battle.gd`), one commit per step:

1. Step 0.
2. Fault 1.
3. Fault 2 (relies on 1 for run fights).
4. Fault 6.
5. Fault 3 (last: widest change; also `cue_player.gd`, the presentation class and `.tres`, the validator).

**Helper B** (no `battle.gd`, can run at the same time): fault 4, fault 5a, fault 5b, fault 7. It does not edit `test_battle_end_screens.gd`.

At the end, the main folder runs `tools/verify.sh`.

## Question for the owner

**Should fast slashes look fainter?** To stay under 3 bright flashes a second, a slash that comes too soon after another flash will be drawn at 30% strength. It shares one limit with the other big flashes, so some screen flashes right after a slash will also be held back.

- **A (my pick):** do that. It is the safety rule the rest of the game already follows.
- **B:** make slashes dimmer all the time, so none of them counts as a flash. They would look weaker, and someone would have to judge how dim is safe.

If you do not answer, the builder does A.
