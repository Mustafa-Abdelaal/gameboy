# Battle rules review (31 December 2026)

> **Read this first.** A read-through of the battle rules code (`game/combat/`, about 2,100 lines) looking for real bugs. Nothing was run; this is from reading only.
> Verdict: I found **no bug that can freeze or wreck a run tonight**. The rules code guards its loops and limits well. I found 6 small real mistakes and 3 things I could not finish checking.
> Next step: apply fixes 1 and 2 (two one-line guards), then check suspicion A (a transformed hero staying transformed in the next fight) by playing two fights in a row.

Words used here:
- **The sim**: `BattleSim` in `game/combat/battle_sim.gd`, the code that holds the battle rules.
- **Wait**: each fighter's countdown to its next turn (`action_value` in the code). Lowest goes next. It starts at 10000 divided by speed.
- **Status**: an effect that sits on a fighter for some turns (stun, poison, shield).
- **Telegraphed attack**: a boss attack that is announced one turn ahead, so the player can interrupt it by doing enough damage.
- **Ultimate**: the big move a hero fires when its energy bar is full. It does not use up a turn.

## What I checked and found fine (so nobody re-checks it tonight)

- **Battle that never ends.** Every loop has an exit: the queue runner stops after 20 actions (`resolve_all`, line 478), a stunned or move-less fighter always skips (`_skip`, line 1020), a fighter killed by poison at its turn start passes the turn on (line 1178-1180), victory and defeat are checked after every action (`_after_action`, line 990).
- **Statuses ticking twice or never ending.** Poison and healing-over-time tick once per turn even when an ultimate pushes that turn back (`ticked_turn`, line 1143). A stun that lands during the victim's own turn still counts that turn (line 1026-1028). Extra turns skip the countdown on purpose (line 1060).
- **Energy and skill points.** Both are clamped at both ends (`change_energy`, effect_context.gd line 244; `_change_skill_points`, line 1034). A move you cannot afford is refused before paying (line 270).
- **Dead fighters.** Damage, healing and statuses all refuse a dead target (effect_context.gd lines 147, 226, 287). Turn order only uses the living (line 1204). Leftover hits move to a living enemy (line 54-68).
- **Speed changes.** A slow or haste re-times the wait at once (`rescale_wait`, effect_context.gd line 299, and at expiry line 1130), with one exception: finding 3.
- **Stunned fighters and ultimates.** `can_ultimate` refuses a stunned hero (line 318), checked again when the queued ultimate comes up (line 437). Enemies have no ultimate in the sim; a stunned enemy loses its whole turn (line 785).
- **Damage formula.** Order is: crit, defense, flat cut, shield-layer or broken multiplier, class and type multipliers, one rounding, then the minimum. It matches its own comment (effect_context.gd line 141-145). One rounding only, so no drift.

## Findings, ranked by harm to a player tonight

### 1. A "skip" can be left waiting and later eat a hero's turn (small, real, rare)
- **Where:** `game/combat/battle_sim.gd:510-516`, `skip_turn()`.
- **Code:** `if actor == null or not actor.is_party() or not usable_actions().is_empty(): return []` then it queues a skip.
- **What goes wrong:** while the battle waits for the player to pick a replacement for a fallen front-row hero, every move counts as unusable (line 268, `or needs_replacement()`). So `skip_turn()` thinks the hero has no moves and queues a skip. The skip cannot run yet (line 429), so it sits in the queue. Example: a new wave starts with front-row hero B already dead and back-row hero C alive, and the first turn is hero A's. The scene asks to skip (battle.gd lines 1816 and 3016 call `skip_turn()`), the skip waits; the player sends C in; then the stale skip runs and A loses the turn without the player choosing anything.
- **How sure:** sure about the sim code. Not checked whether the battle scene ever calls `skip_turn()` in that moment, so it may never show.
- **Fix:** add `or needs_replacement()` to that first check. Small. Needs a Godot test run to confirm.

### 2. Back-row heroes and supporters can fire an ultimate as far as the rules are concerned (small, real)
- **Where:** `game/combat/battle_sim.gd:317-322`, `can_ultimate()`.
- **Code:** `if is_over() or needs_replacement() or unit == null or not unit.is_alive() or unit.is_stunned() or not unit.is_party(): return false`
- **What goes wrong:** there is no check for `unit.in_back_row` or `unit.in_support`. A back-row hero earns energy from its assist move (line 664), so with a full bar `queue_ultimate(back_hero)` is accepted. The scene uses exactly this check to light up the ultimate button (battle.gd lines 904 and 3092).
- **How sure:** sure about the code. Whether that is wanted is a design choice; another helper is working on the back-row rule right now, so tell them instead of fixing it twice.
- **Fix:** if not wanted, add the two checks. Small. Needs Godot.

### 3. A boss that speeds up in a new phase does not move up the turn order at once (small, real)
- **Where:** `game/combat/battle_sim.gd:943`, `_start_phase()`.
- **Code:** `boss.speed = maxi(roundi(boss.speed * phase.speed_mult), 1)`
- **What goes wrong:** every other speed change re-times the wait straight away. This one does not. Example: boss speed 100, 80 left on its wait, the phase multiplies speed by 1.5. It should now have about 53 left; it keeps 80, so its first turn in the new phase comes late and the turn-order strip is briefly off. From its next turn on it is correct.
- **How sure:** sure.
- **Fix:** read `boss.effective_speed()` before the change and call `boss.rescale_wait(that_value)` after it. Small. Needs Godot.

### 4. A telegraphed boss attack that hits everyone would fire with no warning (small, not live in what I checked)
- **Where:** `game/combat/battle_sim.gd:818`.
- **Code:** `if chosen.telegraphed and target != null:`
- **What goes wrong:** a move that needs no picked target (an attack on the whole front row) has `target == null`, so the warning turn is skipped and it fires at once.
- **How sure:** sure about the code. Hollow Tyrant's telegraphed move "Drowning Slam" is single-target (`pick = 1`), so it is fine. Flame Reaver's and Time Eater's telegraphed moves: not checked.
- **Fix:** drop `and target != null` (the mark is chosen separately in `_start_charge`, line 832). Small. Needs Godot.

### 5. Leftover hits ignore taunt (tiny, real)
- **Where:** `game/combat/effect_context.gd:59-63`, `begin_hit()`.
- **Code:** `picked = alive[rng.randi_range(0, alive.size() - 1)]`
- **What goes wrong:** taunt means "you must aim at me". When a 3-hit move kills its target on hit 1, hits 2 and 3 go to any living enemy, even if another one is taunting. Barely visible.
- **Fix:** pick from the taunters when there are any. Small. Needs Godot.

### 6. A supporter's charge bar can fire without limit in one move (latent, not live)
- **Where:** `game/combat/battle_sim.gd:759-760`.
- **Code:** `while supporter.charge >= skill.charge_needed: _fire_support(supporter, events)`
- **What goes wrong:** a supporter is a hero in the support zone whose skill fires by itself when its bar fills. If a skill ever filled from damage dealt (one point per point of damage) a 50,000-damage hit with a bar of 100 would play the skill 500 times in a row, which would look like a freeze. Today's content only fills from hits landed and light attacks used (`charge_source = 1` and `3`, bars of 3, 9 and 10), so the worst case is a handful of fires. No change needed tonight; `tools/validate_content.gd` could warn on the damage-dealt source with a small bar.

## Suspicions (not verified end to end)

- **A. A transformed hero may stay transformed in the next fight.** `adopt_party()` (battle_sim.gd lines 130-151), which puts the same hero objects into the next fight, does not reset `transformed` or the changed move list, and `game/run/run_state.gd:735` and `game/run/endless_run.gd:149,157` call it without resetting either. The comment on the field says "until the battle ends" (combatant.gd line 50). Not checked: whether the run builds fresh hero objects for each fight (then it is fine). Check by playing two fights in a row with a hero that transforms.
- **B. Breaking the enemy whose turn it is can give almost nothing.** When an ultimate breaks the current enemy's shield layers, the enemy is pushed back a quarter turn (`break_delay = 0.25`). If nobody else is due sooner, it comes straight back and its layers refill at once (`_delay_current`, line 1096-1104), so the 1.4x damage window never opens. This follows the written rule, so it may be intended; it will feel like a wasted break.
- **C. Ultimates never earn the extra turn for interrupting a boss.** Only a normal turn move does (`_turn_mover`, lines 446 and 902). Looks intended; say so in the kit text if players ask.

## Not checked

- The battle scene (`game/battle/battle.gd`): whether it can stall while waiting, for example for a replacement pick.
- The effect classes themselves (damage, stun, shield, poison data classes): only the sim and `effect_context.gd` were read, so `refresh()` (how stacks and durations renew) and `amount_for()` are unread.
- `game/combat/README.md`, `CONTEXT.md`, the decision records under `docs/adr/`, and the tests: skipped for time.
- The run code beyond three `adopt_party` call lines; how hit points and dead heroes carry between fights.
- Flame Reaver's and Time Eater's move files.
- Follow-up attacks and the back-row rule (another helper is building them).
- Nothing was run in Godot. Every fix above needs one test run before it counts as done.
