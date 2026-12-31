# Battle screen review (31 December 2026 sprint)

> **Read this first.** A read-only hunt for bugs in the battle screen (`game/battle/battle.gd` and its helpers). Nothing was run; every finding comes from reading the code, in about ten minutes.
> Verdict: the main loop is careful (restarts cancel old animations, the turn hand-over looks sound). Three real bugs found, all small to fix; none of them freezes a normal fight.
> Next step: fix finding 1 (Give up while the "who steps in?" prompt is open), it is three lines.

Words used: the **sim** is the rules code (`BattleSim` in `game/combat/`). The **screen** is `battle.gd`, which only plays back what the sim decided. **Playback** is the seconds of animation after a choice. All paths are under `/mnt/f/Projects/gameboy/`. Line numbers are from the main folder at 23:45 on 31 December.

The waits that can hang (the "fault 3" list in `docs/plans/battle-end-safety.md`) are not repeated here. I only checked that the two I suspected most do end by themselves, see "Checked and found fine".

## Verified findings (ranked by harm to someone playing tonight)

### 1. Give up while the "who steps in?" prompt is open leaves the prompt alive, and the fight can go on under the defeat screen

- **Where:** `game/battle/battle.gd:3357-3375` (`_give_up`, the pause menu's Give up button).
- **The code:** `_give_up` cleans up a lot, but never closes the replacement prompt (the band of hero cards that appears when a front-row hero falls and a back-row hero must step in):
  ```gdscript
  func _give_up() -> void:
  	_close_pause()
  	_stop_move()
  	...
  	_stop_aiming()
  	_reward_screen.visible = false
  ```
  The only places that close it are the start of a wave (`_start_wave`, line 1149), opening it again (3257) and answering it (3281). The prompt's answer function has no "is the fight still going" check:
  ```gdscript
  func _answer_replacement(back_unit: Combatant) -> void:
  	if _replace_prompt == null or not sim.needs_replacement():
  		return
  	_hide_replacement_prompt()
  	if sim.queue_replacement(back_unit):
  		_fire_queued()
  ```
- **When it happens:** endless mode or the golden fight (not a run fight, which leaves for the menu). A front hero falls, the prompt shows, the player presses Escape (pause opens: `_close_pause` at line 3352 even has a branch for "the prompt is up", so this is an expected state) and picks Give up.
- **What the player sees:** the defeat screen, with the hero cards of the prompt probably still on screen. Clicking one (or pressing its key, if it still holds the focus) makes the hero step in and the battle play on behind the result screen, which can then end a second time.
- **How sure:** the code path is certain. Whether the result screen fully covers the prompt and blocks the mouse was not checked (the prompt sits just under the pause menu in the node order).
- **Fix (small, 2 to 3 lines):** call `_hide_replacement_prompt()` in `_give_up` next to `_reward_screen.visible = false`, and add `or _end_screen.visible` to the guard in `_answer_replacement`. Needs Godot only for the test (`tests/integration/test_battle_end_screens.gd` is the place).

### 2. The ultimate glow says "ready" in more cases than the rules allow (not only for a stunned hero)

- **Where:** `game/battle/hero_card.gd:200` against `game/combat/battle_sim.gd:317-322`.
- **The code:** the card decides its own glow from two numbers:
  ```gdscript
  ult_ready = _shown_hp > 0 and ult != null and _shown_energy >= ult.energy_cost
  ```
  The sim asks for much more:
  ```gdscript
  if is_over() or needs_replacement() or unit == null or not unit.is_alive() or unit.is_stunned() or not unit.is_party():
  	return false
  var ult := ultimate_of(unit)
  return ult != null and unit.energy >= ult.energy_cost and skill_points + ult.skill_point_change >= 0 \
  		and not valid_targets_for(unit, ult).is_empty()
  ```
- **When it happens:** besides the known stunned case, the card glows and does nothing when (a) the ultimate costs skill points (the shared pool for stronger moves) and the team has too few, (b) the "who steps in?" prompt is open, (c) the ultimate has no valid target, (d) the fight is already decided.
- **What the player sees:** a glowing card. A key press gives the error sound (`_call_ultimate`, line 904); a mouse click gives nothing at all (`_try_ultimate`, line 3092, returns silently).
- **This is also the screen working out a rule by itself**, which the project forbids: "energy is at least the cost" is a rule, and it lives in `hero_card.gd`.
- **How sure:** certain for the mismatch. Case (a) only matters if some hero's ultimate has a negative `skill_point_change`; not checked in `content/`.
- **Fix (small to medium):** let `battle.gd` tell each card `sim.can_ultimate(unit)` whenever it refreshes the cards (after each played event and at turn start), and have the card glow only when both are true. One fix covers the stunned case too. Because the sim runs ahead of the playback, keep the card's own "shown energy" test as well, so the glow does not light before the energy bar visibly fills. Needs Godot for the test.

### 3. F9 (reload all game data and restart the battle) works for every player, at any moment

- **Where:** `game/battle/battle.gd:596-598`.
- **The code:**
  ```gdscript
  if key != null and key.pressed and not key.echo and key.keycode == KEY_F9:
  	reload_content()
  	get_viewport().set_input_as_handled()
  ```
  It is the first branch of the key handler, so it wins over everything, and unlike the F6, F7 and F8 clock keys (which `game/battle/README.md` says are "developer mode only") it has no developer-mode check. `reload_content` (line 1380) always ends in `restart()`.
- **When it happens:** a slip of the finger on F9 during any fight, or on the reward or result screen.
- **What the player sees:** in endless mode the fight jumps back to wave 1 (already written up as fault 6 in the safety plan). In a run fight it is a free retry of a fight that is going badly, as often as wanted. It is also the cheapest way for tonight's demo to lose progress by accident.
- **How sure:** certain that there is no guard. Not checked: what a run fight looks like after the restart.
- **Fix (small, 1 line):** add `and AnimationMapStore.developer_mode()` to the condition, the same check the clock keys use. Does not need Godot beyond the usual test run. Note: developer mode is on by default when the game is run from the editor build, so the owner keeps F9.

## Suspicions (not proven, cheapest to check first)

1. **A lunge at a target that has no body on screen.** `battle.gd:2665`: `var dest := actor_view.home_position.lerp(views[target.key].home_position, fraction)`. The attacker is checked with `views.has(...)` three lines above, the target is not. If any move can target a unit without a view (a supporter, or an enemy whose body was already removed), this line is a script error and that move's playback stops there. Not checked: whether views of defeated enemies are ever erased from `views` mid-wave. Fix is one `views.has` guard (small).
2. **A swap that the rules refuse leaves the buttons in the wrong state.** `battle.gd:3052-3055`: `_do_swap` sets `_swap_mode = false` and then does nothing if `sim.queue_swap(back_unit)` says no. The Swap button would still look pressed and the rings (the circles under units that can be picked) would still show the swap choices. Only reachable if the screen offers a swap the sim then refuses, which I could not show. Fix: on refusal call `_select_skill(_selected_skill)` (small).
3. **Cancelling an aimed ultimate resets the player's half-made choice.** `battle.gd:3132-3145`: `_cancel_aim` ends in `_next_turn`, which calls `_begin_player_choice`, which selects the first usable move again. If the player had picked the heavy attack and a target, then pressed an ultimate and took it back, they are back on the basic attack. An annoyance, not a break. Fix: remember the move and target before `_begin_aim` (small).
4. **Pause while slow motion or a hit-stop runs.** `BattleClock.punch` (`game/battle/battle_clock.gd:103`) counts its slow motion down somewhere I did not read. If it counts on real time while the tree is paused, the kill slow motion is used up inside the pause menu (harmless). If the clock node does not run while paused, nothing is wrong. Not checked.

## Checked and found fine

- **A restart in the middle of a hit does not leave the next battle waiting forever.** `_start_wave` resets the counters the waits depend on (`battle.gd:1149-1152`: the prompt, `_lunging`, `_pending_hits = 0`, `_late_kills.clear()`), and `_stop_move` (line 1095) bumps the generation counter (the number that tells old animations they belong to a dead battle), ends the slow motion (`_clock.end_punch()`), brings the HUD and music back.
- **A hit mark later than the clip's end cannot hang `_wait_for_mark`.** `CombatantView.clip_position` (`game/battle/combatant_view.gd:1175`) returns infinity when that clip is no longer the current one, so the wait ends when the clip does.
- **Double actions.** `_play` sets `_choosing = false` before its first wait (`battle.gd:1659`), and every input path that starts an action checks `_choosing` first (`_on_action_button` 3060, `_on_view_clicked` 3205, `_confirm_selected` 3230, the Enter branch at 624). I found no way to act twice in one turn.
- **Ultimates pressed during playback** are only queued (`_try_ultimate`, 3101: it aims at once only when `_choosing and _aiming == null`), and `_fire_queued` asks `sim.can_ultimate` again before aiming (1779).
- **Leaving the battle** unpauses the tree and resets time scale and audio speed (`_exit_tree`, 486-495; `BattleClock._exit_tree`, 183).

## Not checked

- `game/battle/cue_player.gd`, `effects_player.gd`, `camera_director.gd`, `fx_schedule_player.gd`, `world_stop.gd` and every other helper script: not read at all. The "stopped time" cue and the effect schedules are the likeliest places for things left behind after a fight.
- `_present` itself (`battle.gd:1827-2130`), the boss phase, break and telegraph playback, the victory and defeat moments, the reward screen and the run end screen.
- The pause menu opened during an ultimate: only read as far as `_open_pause` / `_close_pause`; how it shares the "HUD was hidden" list with the ultimate's own HUD hiding was not traced.
- Sounds and timers left behind after a fight.
- Wrong targets shown (rings, target plate, `_default_target`, `_cycle_target`): not read.
- Rehearsal mode, autoplay and the debug command-line switches.
- Nothing was run in Godot, and no test was run.
