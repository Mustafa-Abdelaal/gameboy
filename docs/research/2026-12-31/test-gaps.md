# Rules that could break without any test noticing

> **Read this first:** the run's money, level and team rules are fairly well tested. How strong the enemies are, loading a damaged save, and several battle rules (enemies waiting to come in, two heroes falling at once) are not. No certain bug was found; five suspected ones are listed below.

## Words used here

- **Test:** a small program that sets up a situation and fails if the game does the wrong thing.
- **Check script:** a second kind of test in `tools/`. `tools/check_run.gd` (run rules) and `tools/check_boss.gd` (boss rules) run only as part of `tools/verify.sh`, the full check, and not with `tools/test.sh`, the quicker test-only command.
- **Run:** one play-through of the map, from the first node to the boss.
- **Node:** one stop on the map (a fight, a reward or the boss). A **layer** is one column of nodes.
- **Seed:** a starting number for the random rolls. The same seed gives the same rolls.
- **Pool:** the limited stock of hero copies the shop draws from.
- **XP:** experience points, which raise the player level.
- **Status:** a temporary effect on a fighter (stun, shield, damage every turn and so on).

"Harm" means what a player would see if the rule broke silently: **stops the run**, **wrong numbers** or **cosmetic**. "Partly" means a test touches the rule but not the case named.

Nothing was run for this report. It comes from reading the code and the tests. File and line numbers are from the main copy of 31 December, evening.

## Area 1: the run's rules (`game/run/`)

| # | Rule in plain words | Where | Test that covers it | Harm |
|---|---|---|---|---|
| A1 | Map has the chosen number of nodes, one boss at the end, every node reachable | `game/run/run_map.gd:20` | `test_run_state.gd` (map sizes and lone boss) | stops the run |
| A2 | First layer is fights only; a reward node is forced every 5 layers | `game/run/run_map.gd:20` | none | wrong numbers |
| A3 | Same seed gives the same run | `game/run/run_state.gd:110` | `test_run_state.gd` | cosmetic |
| A4 | Start with 3 heroes, taken out of the pool, 0 gold | `game/run/run_state.gd:134` | `test_run_state.gd`, `test_run_economy.gd` | wrong numbers |
| A5 | Only the nodes linked from where you stand can be chosen, and none while a node is open | `game/run/run_state.gd:266`, `:281` | none | stops the run |
| A6 | No fight can start with an empty front row | `game/run/run_state.gd:277` | `test_player_level.gd` | stops the run |
| A7 | A reward node pays gold, raises the rare-hero chance up to a cap, opens its item shop | `game/run/run_state.gd:308` | `test_run_economy.gd` | wrong numbers |
| A8 | A reward can be opened only once, and never on a fight node | `game/run/run_state.gd:308` | none | wrong numbers |
| A9 | Easy fights have 2 enemies, hard 3; one more every 15 layers, at most 6 | `game/run/run_state.gd:694` | partly (check script only asks for "some enemies") | wrong numbers |
| A10 | Enemies get stronger with each layer | `game/run/run_state.gd:701` | none | wrong numbers |
| A11 | Hard fights have stronger enemies than easy ones | `game/run/run_state.gd:704` | none | wrong numbers |
| A12 | The boss (only the boss) gets the boss health and attack boost | `game/run/run_state.gd:720` | none | wrong numbers |
| A13 | Helpers a boss calls in are scaled like other enemies | `game/run/run_state.gd:709` | none | wrong numbers |
| A14 | A win pays gold for the kind of fight | `game/run/run_state.gd:741` | partly: only the first layer's kind; hard and boss gold are never asserted on purpose | wrong numbers |
| A15 | A defeat ends the run and pays nothing; a boss win finishes it | `game/run/run_state.gd:741` | `test_run_state.gd`, `test_run_end.gd` | stops the run |
| A16 | Finishing a fight that is not over, or twice, pays nothing | `game/run/run_state.gd:742` | none | wrong numbers |
| A17 | Heroes are healed after a fight; with healing off, a fallen hero comes back at half health | `game/run/run_state.gd:768` | none | wrong numbers |
| A18 | A won fight gives XP; one big gain can raise several levels and keeps the rest | `game/run/run_state.gd:436` | `test_player_level.gd` | wrong numbers |
| A19 | 4 gold buys 4 XP; refused one gold short and at level 10 | `game/run/run_state.gd:450` | `test_player_level.gd` | wrong numbers |
| A20 | Team limit is 3 at level 1, one more per level | `game/run/run_state.gd:413` | `test_player_level.gd` (levels 1, 5, 10) | stops the run |
| A21 | 2 bonus team slots, 20 gold each, only in item shops | `game/run/run_state.gd:464` | `test_player_level.gd` | wrong numbers |
| A22 | A save from before the level system gets the lowest level that holds its board | `game/run/run_state.gd:423`, `:175` | `test_player_level.gd` | stops the run |
| A23 | Shop: buying costs gold, takes a pool copy, goes to the bench; refused with full bench or too little gold | `game/run/run_state.gd:371`, `:379` | `test_run_economy.gd` | wrong numbers |
| A24 | Refresh costs 1 gold; buying all offers or finishing a node refreshes for free | `game/run/run_state.gd:398`, `:297` | `test_run_economy.gd` | wrong numbers |
| A25 | Offers never exceed the copies left in the pool; an empty pool gives empty slots and no crash | `game/run/character_pool.gd:50` | partly: the "never exceed" case yes, a fully empty pool no | stops the run |
| A26 | 3 copies merge into a higher rank, up to rank 4; a board hero keeps its place | `game/run/run_team.gd:114` | `test_run_economy.gd` | wrong numbers |
| A27 | Selling pays price times the copies inside; the last hero cannot be sold; the copy does not return to the pool | `game/run/run_state.gd:474`, `:481` | partly: pay and last hero yes, "pool unchanged" no | wrong numbers |
| A28 | Selling or merging a hero gives its weapon back | `game/run/run_state.gd:481`, `:497` | `test_weapons.gd` | wrong numbers |
| A29 | Moving heroes: back row needs an assist move, support zone needs a support skill; taken slots swap | `game/run/board.gd:29`, `game/run/run_team.gd:90` | `test_run_economy.gd`, `test_hub_screen.gd` | stops the run |
| A30 | A hero's rank raises its fight numbers | `game/run/run_state.gd:344` | partly: health and speed, not attack or defense | wrong numbers |
| A31 | Weapons drop, merge, equip and give their bonus | `game/run/run_state.gd:506` to `:541`, `:610` | `test_weapons.gd` | wrong numbers |
| A32 | A weapon purchase is refused when the bag is full | `game/run/run_state.gd:563` | none (the test meant for it never checks the refusal) | wrong numbers |
| A33 | Saving and loading gives back the same run | `game/run/run_state.gd:155`, `:175` | `test_run_state.gd`, `test_weapons.gd`, check script | stops the run |
| A34 | A save of an old format, or naming an unknown hero or weapon, is thrown away | `game/run/run_state.gd:175` | check script, `test_weapons.gd` | stops the run |
| A35 | A damaged save (bad seed, impossible current node, garbage file) is thrown away without errors | `game/run/run_state.gd:175`, `game/run/save_store.gd:221` | none | stops the run |
| A36 | The run file is written at the hub and shops, deleted when the run ends | `game/run_ui/run_session.gd` | partly: write, load, delete in the check script; delete on run end in `test_run_end.gd` | stops the run |

Count: 36 rules. Covered 19, partly 6, none 11.

## Area 2: the battle rules (`game/combat/`)

| # | Rule in plain words | Where | Test that covers it | Harm |
|---|---|---|---|---|
| B1 | Faster units act first; ties go to the party | `game/combat/battle_sim.gd:1165`, `:1179` | `test_turn_order.gd` | wrong numbers |
| B2 | A speed change changes how long a unit waits | `game/combat/combatant.gd:238` | `test_stun_speed_layers.gd` | wrong numbers |
| B3 | Skill points are shared, spent, refused at 0, capped at 10 | `game/combat/battle_sim.gd:264`, `:1006` | `test_skill_points_and_energy.gd` | wrong numbers |
| B4 | An ultimate needs full energy, spends it, does not use the turn, fires before the queued move | `game/combat/battle_sim.gd:315`, `:421` | `test_skill_points_and_energy.gd`, `test_damage.gd` | wrong numbers |
| B5 | A queued action can be re-aimed only at a legal target, or cancelled at no cost | `game/combat/battle_sim.gd:405`, `:414` | none | wrong numbers |
| B6 | The action queue holds at most 20 | `game/combat/battle_sim.gd:588`, `:388` | none | cosmetic |
| B7 | A back-row hero takes assist turns (energy, no skill points); a stunned one does not act | `game/combat/battle_sim.gd:559` | partly: assist yes, stunned no | wrong numbers |
| B8 | A helping heal goes to the ally with the lowest health share; a helping attack prefers the enemy last attacked | `game/combat/battle_sim.gd:572` | none | wrong numbers |
| B9 | Swapping uses the turn; it is refused with a fallen back hero | `game/combat/battle_sim.gd:377` | partly: the swap yes, refusals no | wrong numbers |
| B10 | A fallen front hero is replaced for free from the back row | `game/combat/battle_sim.gd:385` | `test_back_row.gd` | stops the run |
| B11 | Two front heroes falling in one hit need two replacements before the turn ends | `game/combat/battle_sim.gd:421` (replace branch), `:1024` | none | stops the run |
| B12 | Damage over time that kills a front hero also asks for a replacement | `game/combat/battle_sim.gd:1107` | none | stops the run |
| B13 | With all front heroes down but back heroes alive the battle goes on; with all down it is lost | `game/combat/battle_sim.gd:968` | partly: plain defeat yes, with a back row no | stops the run |
| B14 | More than 5 enemies: the rest wait and step into a fallen enemy's place | `game/combat/battle_sim.gd:981` | none (two screen tests empty the waiting list) | stops the run |
| B15 | Victory comes only when no enemy stands and none is waiting | `game/combat/battle_sim.gd:969` | partly: the no-waiting case only | stops the run |
| B16 | Damage over time killing the last enemy wins the battle | `game/combat/battle_sim.gd:1107` | none | stops the run |
| B17 | A stunned unit loses its turn and the stun wears off | `game/combat/battle_sim.gd:762`, `:998` | `test_stun_speed_layers.gd` | wrong numbers |
| B18 | A hero with nothing usable skips; skipping is refused otherwise | `game/combat/battle_sim.gd:504` | `test_battle_flow.gd` | stops the run |
| B19 | Statuses count down on the holder's turns, not on the turn they landed | `game/combat/battle_sim.gd:1083` | `test_statuses.gd` | wrong numbers |
| B20 | A follow-up (extra) turn does not count statuses down or move the hero on the timeline | `game/combat/battle_sim.gd:1032` | check script (`check_boss.gd`), timeline part only | wrong numbers |
| B21 | Damage over time ticks at the holder's turn, is taken by shields first, ignores defense | `game/combat/battle_sim.gd:1107` | partly: ticks and defense yes, shield taking a tick no | wrong numbers |
| B22 | Healing over time never goes past full health and never revives | `game/combat/battle_sim.gd:1107` | partly: healing yes, not-past-full and no-revive not seen | wrong numbers |
| B23 | Shields: older one eaten first; damage reductions do not add up | `game/combat/combatant.gd:296`, `:307` | `test_shields.gd` | wrong numbers |
| B24 | Damage formula, critical hits, minimum damage, class and type strength | `game/combat/effect_context.gd:146` | `test_damage.gd`, `test_attributes.gd` | wrong numbers |
| B25 | Shield layers: broken enemies are delayed and take more, then refill | `game/combat/effect_context.gd:204`, `game/combat/battle_sim.gd:1058` | `test_attributes.gd`, `test_stun_speed_layers.gd` | wrong numbers |
| B26 | Heals are capped; energy stays between 0 and its maximum | `game/combat/effect_context.gd:225`, `:242` | `test_heal.gd`, `test_skill_points_and_energy.gd` | wrong numbers |
| B27 | Cleanse removes only bad statuses, oldest first | `game/combat/effect_context.gd:313` | `test_stun_speed_layers.gd` | wrong numbers |
| B28 | Enemies aim at the weakest hero or a random one, as their move says; taunt overrides | `game/combat/battle_sim.gd:762`, `:293` | partly: taunt yes, the two aiming rules no | wrong numbers |
| B29 | Boss: warning mark, breaking the charge, phases, summons | `game/combat/battle_sim.gd:808` to `:966` | `check_boss.gd` (check script) | stops the run |
| B30 | Support heroes charge and fire; their bonuses do not stack twice | `game/combat/battle_sim.gd:664` to `:760` | `test_support_zone.gd` | wrong numbers |

Count: 30 rules. Covered 16, partly 7, none 7.

## The 25 tests worth writing first

Run tests use `config`, `registry` and `_run()` as they already exist in the named file. Where a test changes a number, first do `run.config = run.config.duplicate()` so the shared data is not touched. Battle tests use `const F := preload("res://tests/helpers/combat_fixtures.gd")` and call `sim.start()` first. `run/` means `tests/unit/run/`, `combat/` means `tests/unit/combat/`. `test_run_fights.gd` is a new file.

"Open fight of kind K at layer L" means: `run.choose_node(run.available_nodes()[0].id)`, then set `run.current().kind = K` and `run.current().layer = L`.

| Rank | File | Test name | Setup | Action | Assert exactly |
|---|---|---|---|---|---|
| 1 | `combat/test_battle_flow.gd` | `test_a_waiting_enemy_takes_the_fallen_ones_place` | `b = F.balance()`, `b.enemy_field_size = 1`; one hero; enemies with hp 1 and 100000; keep `waiting = sim.enemy_queue[0]` | `sim.perform(hero.basic, sim.enemies[0])` | `sim.is_over()` false; `sim.enemy_queue` empty; `waiting` is in `sim.enemies` with `slot` 0 |
| 2 | `combat/test_back_row.gd` | `test_two_heroes_falling_at_once_need_two_replacements` | Two front heroes hp 1, two back heroes; one fast enemy whose only move is `F.damage_move(&"all", MoveData.Kind.BASIC, 0, 0, 0, true, 1.0)` | `sim.run_enemy_turn()`, then `queue_replacement` and `resolve_all` twice | Still needs a replacement after the first; not after the second; `sim.current_actor()` is a living party unit |
| 3 | `combat/test_back_row.gd` | `test_damage_over_time_killing_a_front_hero_asks_for_a_replacement` | Front hero hp 1 holding a damage-over-time status (apply as `test_statuses.gd` does); one back hero; a second front hero is not needed | End turns until that hero's turn starts | `sim.needs_replacement()` true; `sim.outcome` not DEFEAT; after replacing, `needs_replacement()` false |
| 4 | `combat/test_battle_flow.gd` | `test_damage_over_time_killing_the_last_enemy_wins` | One enemy hp 1 holding a damage-over-time status; hero with low attack skips or hits nothing else | End the hero's turn so the enemy's turn starts | `sim.outcome == BattleSim.Outcome.VICTORY` |
| 5 | `run/test_run_fights.gd` | `test_the_boss_alone_gets_the_boss_boost` | Open fight of kind BOSS at layer 0 | `sim = run.start_battle()` | `sim.enemies.size()` is 1; its `max_hp` is `maxi(roundi(run.boss.max_hp * EndlessRun.growth_factor(run.config.hp_growth, 1) * run.config.boss_hp_mult), 1)`; same for attack |
| 6 | `run/test_run_fights.gd` | `test_hard_enemies_are_stronger_than_easy_ones` | Open fight at layer 0; save `run._rng.state` | Start with kind EASY, restore the state, start with kind HARD | First enemy's `max_hp` within 2 of `easy.max_hp * run.config.hard_hp_mult`; attack likewise with `hard_attack_mult` |
| 7 | `run/test_run_fights.gd` | `test_enemies_grow_with_the_layer` | Copy config, `hp_growth = 2.0`, `attack_growth = 2.0`, `enemy_step_layers = 100`; save the rng state | Start at layer 0, restore, start at layer 1 | Second first enemy has a higher `max_hp` and `attack`, equal to the first times `EndlessRun.growth_factor(2.0, 2) / growth_factor(2.0, 1)` within 2 |
| 8 | `run/test_run_fights.gd` | `test_enemy_count_grows_with_layers_and_stops_at_the_cap` | Copy config, `enemy_step_layers = 1`, `enemy_cap = 4` | Start EASY at layers 0, 1 and 20 | `enemies.size() + enemy_queue.size()` is 2, 3, 4 |
| 9 | `run/test_run_fights.gd` | `test_a_summoned_enemy_is_scaled_like_the_others` | Copy config, `hp_growth = 2.0`; open fight at layer 2; `sim = run.start_battle()`; make a new `Combatant.from_enemy(F.enemy(&"s", 100, 10), 0, 99)` | `sim.summon_scaler.call(unit)` | `unit.max_hp == roundi(100 * EndlessRun.growth_factor(2.0, 3))` and `unit.hp == unit.max_hp` |
| 10 | `run/test_run_state.gd` | `test_hard_and_boss_fights_pay_their_own_gold` | Open fight, set kind HARD; a second run with kind BOSS | `_fight(run, BattleSim.Outcome.VICTORY)` | Returns `config.gold_hard` and `config.gold_boss`; `run.gold` equals it; boss run has `won` true |
| 11 | `run/test_run_state.gd` | `test_a_fight_pays_only_once_and_only_when_over` | Open fight; `sim = run.start_battle()` | `finish_battle(sim)` before setting an outcome, then set VICTORY and call twice | First returns 0 with `is_open()` true; second pays; third returns 0 and `gold`, `nodes_cleared`, `xp` are unchanged |
| 12 | `run/test_run_state.gd` | `test_only_linked_nodes_can_be_chosen` | New run | `choose_node` with an id from layer 2; then choose a legal one and call `choose_node` again | Both refused (false); `available_nodes()` empty while open |
| 13 | `run/test_run_state.gd` | `test_a_damaged_save_is_thrown_away` | `data = _run().to_dict()` | Load copies with `current_node` 999, with no `seed`, and with `{}` | `RunState.from_dict(copy, registry)` is null each time |
| 14 | `run/test_run_state.gd` | `test_a_reward_pays_once_and_never_on_a_fight_node` | Run with a chosen fight node; a second run with a node set to REWARD | `open_reward()` on each, the reward one twice | Fight: 0 and gold unchanged; reward: pays `reward_gold` once, then 0 |
| 15 | `run/test_run_economy.gd` | `test_an_empty_pool_leaves_empty_offers` | Run; `pool.remove` every character until count 0 | `gold = 10`, `refresh_shop()` | True, gold 9, every offer null, `can_buy_offer(i)` false for all |
| 16 | `run/test_run_state.gd` | `test_a_fallen_hero_comes_back_at_the_fallen_share` | Copy config, `restore_hp_after_fight = false`; open fight | In `sim`, set one party unit `hp = 0` and another to half; VICTORY; `finish_battle` | Their heroes' `hp_share` is `fallen_hp_share` and about 0.5 |
| 17 | `combat/test_battle_flow.gd` | `test_front_row_down_with_back_row_alive_is_not_a_defeat` | One front hero hp 1, one back hero; fast enemy | `sim.run_enemy_turn()` | `sim.is_over()` false; replace, let the enemy kill the newcomer (hp 1), then `outcome == DEFEAT` |
| 18 | `combat/test_battle_flow.gd` | `test_victory_waits_for_the_waiting_enemies` | As rank 1 with both enemies hp 1 | Kill the first, then the second | Not over after the first; VICTORY after the second |
| 19 | `combat/test_back_row.gd` | `test_a_queued_ultimate_can_be_reaimed_or_cancelled` | Single-target ultimate hero with full energy, two enemies | `queue_ultimate` on enemy 0; `retarget_next(enemy 1)`; `retarget_next(hero)`; `cancel_next()` | True then false; `next_queued().target` still enemy 1; after cancel no queued actions and energy unchanged |
| 20 | `combat/test_back_row.gd` | `test_swapping_to_a_fallen_back_hero_is_refused` | Front hero's turn; set the back hero's `hp = 0` | `sim.queue_swap(back)` and `sim.queue_swap(null)` | Both false; `has_queued_actions()` false |
| 21 | `combat/test_statuses.gd` | `test_a_shield_takes_damage_over_time_first` | Hero with a shield bigger than one tick and a damage-over-time status | Let the tick happen | `hp` unchanged; `shield_pool()` lower by the tick amount |
| 22 | `combat/test_battle_flow.gd` | `test_an_enemy_aims_at_the_hero_with_the_least_health` | Two front heroes, set one `hp = 10`; enemy move uses the default (non-random) aim rule | `sim.run_enemy_turn()` | The ACTION_USED event's `targets[0]` is the hero with 10 health |
| 23 | `combat/test_back_row.gd` | `test_a_stunned_back_hero_does_not_assist` | `F.with_assist` back hero, faster than all, holding a stun | `sim.run_enemy_turn()` | No ACTION_USED event with that hero as source |
| 24 | `run/test_run_economy.gd` | `test_selling_does_not_put_the_copy_back_in_the_pool` | Run with 3 heroes; note `pool.count(id)` | `sell_hero` on one | Count unchanged; gold up by `sell_value` |
| 25 | `run/test_weapons.gd` | `test_a_full_bag_refuses_a_weapon_purchase` | In an item shop with 1000 gold, fill every bag slot with different weapons | `can_buy_weapon_offer(0)` and `buy_weapon_offer(0)` | Both false; gold unchanged |

Rank 13 may fail today (see the third suspected bug). That would be the test doing its job.

## Suspected bugs (none certain)

1. **Suspected: a stunned hero can still fire its ultimate.** `game/combat/battle_sim.gd:315` (`can_ultimate`, the yes/no question "may this hero use its ultimate now") does not ask whether the hero is stunned, while `can_use` (`:264`, the same question for normal moves) does. `CONTEXT.md` says a stun makes the holder lose its turns, and an ultimate is not a turn, so this may be intended. The only stun on an enemy move found belongs to an enemy that is not in the run.
2. **Suspected: damage over time does not start a boss's next phase right away.** `game/combat/battle_sim.gd:1107` only runs the after-action checks when the tick kills. A boss pushed under a phase line by a tick changes phase after the next action instead.
3. **Suspected: a damaged run save can raise a script error instead of being thrown away.** `game/run/run_state.gd:233` onward reads each hero entry as a dictionary without checking; a number or text there errors. Related: `game/run/save_store.gd:212` writes straight over the save file, so a crash in the middle of writing leaves a broken file and the run is lost.
4. **Suspected, design question: a full bench refuses the third copy.** `game/run/run_state.gd:371` blocks a purchase when the bench is full, even if it would merge at once and free two places.
5. **Suspected, small: "one more enemy every 15 layers" almost never happens.** `game/run/run_state.gd:694` adds it from layer 16, which only a long map with mostly 2-wide layers reaches. There it also gives the boss a helper, although `boss_escorts` (helpers beside the boss) is 0.

**Not a bug, but worth knowing:** there is no `sell_share` setting anywhere in the code or data. Selling pays back the full price of every copy inside the hero (`game/run/run_state.gd:474`). If selling was meant to pay less, that rule has not been built.

## Queue rows to add

| Item | State | Model | Needs |
|---|---|---|---|
| T2 Tests for battle rules nothing checks: waiting enemies, two heroes falling at once, death by damage over time, defeat with a back row (ranks 1 to 4, 17, 18) | READY | Sonnet | nothing; table in docs/research/2026-12-31/test-gaps.md |
| T3 Tests for enemy strength in the run: boss, hard fights, layer growth, enemy count, summons (ranks 5 to 9) | READY | Sonnet | nothing; same file |
| T4 Tests for run money and map refusals, damaged saves included (ranks 10 to 16, 24, 25); make a damaged save load as "no save" if rank 13 fails | READY | Sonnet | nothing; same file |
| T5 The remaining battle tests: re-aim and cancel, swap refusals, shields against damage over time, enemy aim, stunned assist (ranks 19 to 23) | READY | Haiku | after T2; same file |
| T6 Decide two rules: may a stunned hero fire its ultimate, and may a full bench buy the copy that merges | FOR OWNER | Sonnet | suspected bugs 1 and 4 in the same file |
