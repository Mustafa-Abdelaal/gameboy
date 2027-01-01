# Holes in the two battle-rule plans, found by reading them against the code on main

> **Read this first**
> 1. What this is: an adversary's read of `docs/plans/follow-ups-and-back-row.md` and `docs/plans/next-battle-rules.md` against `game/combat/` on main. Nothing was run.
> 2. Verdict: the chain rule does end, but four things will bite: a full back row out-damages the front row for free, "unlimited" is written as 99, a stacked slow can freeze the fight for good, and nobody says when a back-row ultimate fires relative to follow-ups.
> 3. Next step: give findings 1 to 6 to the helper building follow-ups before its steps 1 and 6 are joined, and run the checklist at the end on the finished build.

Words used: a **follow-up** is an extra attack a hero fires by itself. The **sim** is `BattleSim` in `game/combat/battle_sim.gd`, the class that runs the rules with nothing on screen. An **event** is one line it returns for the screen to play. A **stack** is one copy of a timed effect that piles up. The **validator** is `game/content/content_validator.gd`, the data check. "Plan A" is the follow-ups and back-row plan, "plan B" is next-battle-rules.

Sizes: small = under an hour, medium = a few hours. "Needs Godot" = the fix can only be proven by running tests.

## Findings, biggest first

### 1. A full back row is a free, unhittable second squad (balance, plan A step 1)
- **Plan:** A line 230, `timeline_units` "Returns `all_units()`", and line 423, back row has "10 places in a run". Wait after a back-row turn is 1.5 (line 234).
- **Code:** `battle_sim.gd:194` `return enemies if unit.is_party() else party`: enemies can only ever hit the front row. `battle_sim.gd:175`: today only heroes with an assist move take back-row turns, and the assist is weak (Welt's is 0.42 times attack, plan A line 47).
- **Scenario:** 4 heroes in front, 10 behind, equal speed. Per round the back row takes 10 / 1.5 = 6.7 turns of full light or heavy moves, for no skill points, and can't be hurt. The front row takes 4 turns and pays for its moves. So about 60% of the squad's damage now comes from heroes the enemy cannot touch, and the player watches about 7 turns play by themselves between each of their own. It also feeds every "any hero attacked" counter: Cyrene's 12-point ultimate (plan B line 280) fills in about one round, Himeko Nova's 4-point follow-up (plan A line 468) fires about three times a round.
- **Cheapest fix:** before joining step 1, run the balance tester (`tools/balance_sim.gd`, the program that plays fights by itself) with a bench of 0, 3 and 10 and compare win rates. If it is lopsided, raise `assist_turn_delay_multiplier` in `content/balance/balance.tres` (data only). Whether only some back-row places should act is the owner's call: flag it, don't decide it. Size: small. Needs Godot.

### 2. "Unlimited" is written as 99, against the owner's rule (plan B line 291)
- **Plan:** B line 291, "My pick: 99. It already works".
- **Code:** `game/content_types/status_effect.gd:50` `active.stacks = mini(active.stacks + 1, max_stacks)` and `:83` "status max_stacks must be at least 1".
- **Scenario:** a 5-hit light that adds one stack per hit reaches 99 on turn 20 and then silently stops growing. The owner asked for truly unlimited.
- **Fix:** `max_stacks = 0` means no limit: in `refresh`, add 1 when `max_stacks <= 0`, else keep the `mini`. Validator: allow 0, refuse negatives. Test `test_zero_max_stacks_never_stops` (apply 150 times, expect 150). Size: small. Needs Godot.

### 3. Stacked slows and "takes less damage" can freeze or lock a fight (plan B rule 1, and today's code)
- **Code:** `combatant.gd:261-262` `total += change.share * s.stacks` then `maxf(base * (1.0 + total), 0.0)`, and `battle_sim.gd:1190` `balance.action_value_base / unit.effective_speed()`.
- **Scenario A (speed):** a slow of -0.2 with five stacks gives speed 0. The wait becomes infinite, the boss never acts again (fight is trivial), and damage over time on it never ticks because ticks run at the start of its own turn (`battle_sim.gd:1137`). If every living fighter is at speed 0, subtracting infinity from infinity gives "not a number" and the turn order is undefined.
- **Scenario B (damage):** plan B line 83 only checks that one share "must stay above -1". "Takes 20% less" at five stacks is a multiplier of 0. Direct hits still do `balance.minimum_damage` (`effect_context.gd:164`), but the damage-over-time tick (`battle_sim.gd:1159`) has no minimum, so it does 0. A boss that stacks it on itself is close to unbeatable.
- **Fix:** no cap on stacks; put a floor on the result instead. One new number in `balance.tres` for the lowest speed share (for example 0.1 of base), used in `effective_speed()`; the plan's "never below 0" for damage multipliers becomes "never below a small data number". Tests `test_stacked_slow_still_gets_a_turn`, `test_stacked_damage_cut_still_lets_damage_through`. Size: small. Needs Godot. Not checked: the body of `effective_speed()`.

### 4. Nobody says when back-row ultimates fire relative to follow-ups (plan A steps 1 and 6 disagree by silence)
- **Plan:** A line 229, a back-row ultimate fires "after each action". But the new `_after_action` in A lines 357-362 holds only `_settle`, `_run_follow_ups` and the replacement notice. The ultimate step is missing from it.
- **Scenario:** Welt's heavy fills a back-row hero's energy and Himeko's follow-up points. Which fires first? Does the automatic ultimate give `ULTIMATE_USED` points to Jing Yuan (A line 469)? Does a follow-up that kills the last enemy stop the ultimate? A builder rewriting `_after_action` in step 6 can also simply drop step 1's ultimate call.
- **Fix (rule sentence):** "After an action: settle, then follow-ups, then back-row ultimates in slot order; after each ultimate settle and run follow-ups again; repeat until nothing is ready." Test `test_back_row_ultimate_fires_after_follow_ups_and_can_trigger_them`. Validator: an ultimate may not give its own user energy equal to its cost, or this loop never ends. Size: small. Needs Godot.

### 5. Back-row ultimates that cost skill points, or cost a counter, break the "fires when full" test
- **Code:** `battle_sim.gd:321` `unit.energy >= ult.energy_cost and skill_points + ult.skill_point_change >= 0`.
- **Scenario A:** the owner said the back row spends no skill points. Plan A line 232 stops the spending, but `can_ultimate` still refuses when the pool is 0 and the ultimate costs 1. The ultimate sits full and never fires.
- **Scenario B:** plan B line 220 gives counter ultimates `energy_cost = 0`. If the automatic rule is written as "energy is enough", Cyrene in the back row fires her ultimate after every single action.
- **Fix:** one helper `_back_row_ultimate_ready(unit)` that ignores skill points and is the single place plan B adds `counter_cost`. Tests `test_back_row_ultimate_ignores_skill_points`, and in plan B `test_counter_ultimate_in_back_row_waits_for_its_points`. Size: small. Needs Godot.

### 6. The plan's chain rule is stricter than what the owner said
- **Owner:** "no cap, and a follow-up can't trigger itself." **Plan:** A line 196 also blocks it through another hero (Himeko sets off Blade, Blade may not set off Himeko again).
- This is what makes the chain end, and I checked the plan's own counts by hand (2 heroes give 3, as A line 325 says). But it is a rule change the owner has not seen, and their taste is wacky combos.
- **Fix:** one line to the owner with the Himeko and Blade example. No code. Until answered, keep A.

### 7. Multi-hit follow-ups multiply; the content check only catches the 1-point case
- **Plan:** A line 303 warns only when one trigger fills the bar in one go.
- **Scenario:** four heroes, each `HIT_LANDED` by any hero, needs 5, each follow-up has 5 hits. A's follow-up gives B 5 points, so B fires; that gives C 5, and so on, and each return lets the earlier ones fire again: dozens of full move animations after one click, several minutes of watching. Nothing is broken, the screen just can't keep up.
- **Fix:** test `test_four_multi_hit_follow_ups_end` that asserts the exact count, plus a validator warning when a follow-up's hit count is at least another hero's `points_needed` on a `HIT_LANDED` any-hero trigger. Screen: play follow-ups past the third in one action at a faster speed (a number in `battle_presentation.tres`). Size: small for the test, medium for the screen.

### 8. The player can still click a back-row ultimate the computer now fires
- **Code:** `game/battle/battle.gd:904` and `:3092-3097` let a click call `sim.queue_ultimate(unit, target)` for any hero that `can_ultimate`. Plan A step 3 doesn't touch this.
- **Scenario:** the click queues an ultimate, the sim fires it by itself first, and the queued one is quietly refused at `battle_sim.gd:437`. Safe in the rules, but the button glows and does nothing, and `tools/balance_sim.gd:92-97` does the same for the tester.
- **Fix:** `queue_ultimate` refuses back-row heroes; the hero card shows no "ready" glow for them. Test `test_player_cannot_queue_a_back_row_ultimate`. Size: small. Needs Godot.

### 9. A back-row hero whose move has no valid target may skip forever
- **Code:** `battle_sim.gd:568` skips the turn when `valid_targets_for(actor, move).is_empty()`. Plan A line 228 only falls back when a move is locked (missing).
- **Scenario:** a healer's light targets an ally. If the "light, heavy" switch only flips when a move is used, she tries the same move every turn and skips every turn.
- **Fix (rule sentence):** "no valid target counts as locked: try the other move, then the basic; the switch flips even on a skip." Test `test_back_row_move_without_a_target_falls_back`. Also `allies_of` (`battle_sim.gd:190`) returns the front row only, so a back-row healer can never heal itself or the bench: say so in the glossary. Size: small.

### 10. Things that happen in the middle of a chain
- **Code:** `_after_action` (`battle_sim.gd:1000-1013`) starts boss phases and brings in waiting enemies. Plan A moves all of that into `_settle`, which now runs between every two follow-ups.
- **Scenario:** Himeko's follow-up kills a soldier, a new one steps in, and Blade's follow-up hits it in the same instant, while its walk-in is still playing. Or a boss phase starts between two follow-ups.
- **Fix:** tests `test_follow_up_can_hit_an_enemy_that_just_entered` and `test_boss_phase_starts_once_inside_a_chain`, plus one still picture of each. Size: small. Needs Godot.

### 11. Smaller ones
- **Start of a wave:** `adopt_party` (`battle_sim.gd:130-151`) never runs `_after_action`, so a back-row ultimate kept full from the last wave, or banked follow-up points, wait until the first action ends. Fine, but write it down and test it (`test_full_ultimate_carried_into_a_wave_fires_after_the_first_action`).
- **After a replacement:** the `REPLACE` branch (`battle_sim.gd:463-471`) doesn't run follow-ups either. Same note.
- **Statuses and waves:** with `keep_statuses` false, `adopt_party` clears every status (`:144`). A counter built as a stacking status would be lost between waves, against the owner's rule. Plan B keeps counters on the fighter, which is right: add `test_counter_is_kept_between_waves` for both wave paths (`keep_statuses` true and false).
- **Stunned heroes and counters:** plan B doesn't say whether a stunned hero collects counter points. Plan A says follow-up points do. Use the same answer.
- **Hoarding:** no maximum (B line 215) plus 0.2 per point (B line 196): 30 saved points make Navia's heavy 7.9 times attack. The owner likes this; just make the tester report the biggest single hit so it is seen.
- **Tester's choices:** `tools/balance_sim.gd` picks moves by damage now. It will not break a shield to feed Himeko, and it will fire an emptying heavy at 0 points. Win rates for these heroes will read too low. Note it in the tester's output; don't rebuild it.
- **Same status from two heroes:** `status_effect.gd:45` `return active.effect == self`. Two heroes using the same status file share one stack and overwrite each other's amount; two different files add up. "Bonuses from two heroes add up" needs `test_two_heroes_with_the_same_buff_file_add_up`.
- **Saved numbers:** `KitTrigger.Event` positions are already used in plan B's sample (`event = 1`, `event = 3`). If the builder reorders the list, those files mean something else. Add a test that pins the numbers.
- **Order of commits:** between plan A's step 1 (rules) and step 3 (screen), every back-row hero plays full moves while invisible (A line 86). Don't join step 1 to main alone.

## Checklist for the reviewer of the finished build

1. Two heroes that trigger each other: the call returns, exactly 3 follow-ups. Four: exactly 15. Four with 5-hit moves: a fixed count, and the test takes under a second.
2. A follow-up never fires with no living enemy, after `BATTLE_ENDED`, or from a dead, stunned or back-row hero. Exactly one `BATTLE_ENDED`, nothing after it.
3. With a fixed seed, two runs give the same event lines. The recorded old fight is unchanged, line for line.
4. Order after one action: the action, follow-ups in front slot order, back-row ultimates in slot order, then one replacement notice, then the next turn.
5. Back row: light then heavy; skill points never move; no valid target or a locked move falls back; a stunned hero skips and keeps its ultimate; a 0-point pool doesn't block its ultimate; a click on it is refused.
6. Front row all down with a living back row: the fight waits for the replacement, no back-row turn or ultimate slips in.
7. Tester win rate with a bench of 0, 3 and 10 is written down and not absurd.
8. Between waves: energy, follow-up points and counters are kept; a new fight starts them again; a defeated hero goes back to its start number.
9. A status with no limit reaches 150 stacks. Five slows don't stop a fighter for good. Five "takes less" stacks still let damage through.
10. A stunned enemy, a boss in the middle of charging its big attack included, fires nothing.
11. Screen: a film of a follow-up, a back-row turn and an automatic back-row ultimate, each with the hero visible; three follow-ups in a row don't hide the turn list; an enemy that just walked in can be hit without a glitch.
12. New entries sit at the end of every fixed list (`MoveData.Kind`, `BattleEvent.Type`, `StatChangeEffect.Stat`, `HealEffect.ScaleWith`), and no number other than 0 and 1 was typed in `game/combat/`.

## Not checked

- Nothing was run: no tests, no Godot. No git, so I did not see the Opus helper's work in progress; everything is against main.
- `docs/helper-brief.md` could not be opened (the read failed for lack of memory); I followed the sprint rules instead.
- `docs/plans/rules-new-kits-need.md` and `docs/plans/battle-end-safety.md` were not read, for lack of time. Some findings may already be covered there.
- `_track_charge_damage`, `_resolve_enemy_turn` and `_resolve_charge_turn` (whether a stunned charging boss still fires), `effective_speed()`, and `can_ultimate` beyond its first lines.
- `game/battle/battle.gd` beyond four search hits; `ultimate_pace.gd`; `game/run/run_state.gd` (the claim that each fight makes new fighters, plan A line 342); save files.
- The "10 places" in the back row comes from plan A line 423, not from the run's data.
