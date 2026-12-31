# What the run is still missing (row R3): the list, after building

31 December 2026. Every line of the run's specs (the written design documents) checked against the code, then updated the same day after
the missing parts were built. The screens themselves are in `ui-run.md`.

- **built**: the code does what the line says.
- **differs**: it does something else, or only part of it.
- **missing**: nothing does it.

"Checked" means read in the code and the data, or covered by a test; not played. Tests that cover the rules and the hub are in `tests/unit/run/`.

## The short answer

No line is **missing**. 1 **differs**, on purpose (the squad pick).

| # | Line | State | In plain words |
|---|---|---|---|
| 1 | Drag a hero between bench and board | built | Drag and drop, including swaps; clicking still works (`test_hub_screen.gd`). |
| 2 | A signature move has its own animation | built for every hero with a spare or fitting clip | Kenshiro, Sonic and Kiana now point at a clip they already had. It is shared with another of their moves, because they have no unused one. |
| 3 | A won fight shows which weapon dropped | built | The hub says the gold and the weapon that dropped. The last boss goes straight to the run over screen, which does not. |
| 4 | Real weapon models in the hand | built | Done by queue row R4. |
| 5 | Every hero has run stats | built | Done by queue row R4: 19 real heroes. |
| 6 | A run starts with a random squad | differs, **kept on purpose** | A squad pick screen chooses, with a Random button. Kept from spec 03. |
| 7 | Moving heroes by keyboard or gamepad | built | Hero cards and board places take focus; confirm picks and places, back drops the pick. |
| 8 | Ranks on screen | built | Dots everywhere. Stars mean rarity only. |
| 9 | A full weapon bag | built | The drop is still lost (spec 05's written guess) and the hub now says which one. |

Still not reachable by keyboard or gamepad: the cards inside the shop window and the weapon window (only their buttons are). That is the
"keys only can equip, sell" item of `ui-run.md`.

## Spec 04: hub, character shop, merging

| Line | State | File that shows it |
|---|---|---|
| A run starts with 0 gold | built | `content/run/run.tres` (`gold_start`) |
| A random squad of 3, on the board | differs, kept on purpose (row 6) | `game/run_ui/run_squad_pick.gd`, `game/run/run_state.gd` |
| Every won node pays gold, hard pays more | built: easy 10, hard 20, boss 50 | `content/run/run.tres`, `game/run/run_state.gd` |
| Sell for what it cost; merged = price times copies | built | `run_state.gd` (`sell_value`) |
| Cannot sell the last hero; sold copies do not return | built | `run_state.gd` |
| Price 1 (one star) and 3 (three star) | built | `content/run/` hero rows |
| Reward nodes pay extra gold | built: 15 | `content/run/run.tres` |
| Full heal after every fight, no heal item | built | `run.tres` (`restore_hp_after_fight`) |
| Shop always open from the hub | built | `game/run_ui/team_hub.gd`, `shop_modal.gd` |
| 5 random offers from the pool, rare ones less often | built: weights 90 and 10 | `run.tres`, `game/run/` shop classes |
| Buying moves a copy to the bench and empties the slot | built | `run_state.gd`, `shop_modal.gd` |
| Free new offers after every node and after buying all 5 | built | `run_state.gd` (`finish_node`) |
| Extra refresh costs 1 gold | built | `run.tres`, `shop_modal.gd` |
| Full bench blocks buying | built | `run_state.gd`, `shop_modal.gd` |
| Three copies merge by themselves | built | `game/run/run_team.gd` (`merge`) |
| Rank 4 is the top, pool of 27 copies | built | `run.tres` (`pool_copies`) |
| Each rank adds a stat bonus from content | built: 0.3 | `run.tres` (`stat_bonus_per_rank`) |
| Merged-away copies do not return to the pool | built | `run_team.gd` |
| The screens say "rank" | built: rank dots | `game/run_ui/run_session.gd` (`hero_text`), `hub_card.gd` |
| Own run stats per hero; Kiana is 3 star and much stronger | built (queue row R4) | `content/run/`, `content/meta/meta.tres` |
| Easy and hard fight nodes; fights drop a weapon | built | `run.tres`, `run_state.gd` |
| Reward node replaces rest node; extra gold | built | `game/run/` map and node classes |
| Some reward nodes hold an item shop, marked "+ Item shop" | built: chance 0.5 | `run.tres` (`reward_item_shop_chance`), `RunNode.map_label` |
| Item shop on its own screen behind a button, gone on leaving, fresh offers | built | `game/run_ui/item_shop_screen.gd`, `run_reward.gd` |
| Reward nodes raise the odds of rare offers, permanent, capped | built: +10, cap 40 | `run.tres`, `run_state.gd` |
| Boss from a pool (Flame Reaver, Cocolia, Voidranger: Overlord) | built (placeholder bosses, queue row R2) | `run.tres` |
| The old shop node is gone | built | `game/run/` |
| Player levels 1 to 10; team limit 3 at level 1, one more per level (12 at level 10) | built | `run.tres` (`team_limits`) |
| Gold buys XP, heroes or a shop refresh; a won fight gives a little XP | built | `run.tres` (`xp_buy_cost`, `xp_per_win`), `shop_modal.gd` |
| Item shop sells 2 bonus team slots (14 heroes at most) | built | `run.tres` (`bonus_team_slots_max`), `item_shop_screen.gd` |
| Hub: map on top with next choices highlighted | built | `game/run_ui/run_map_view.gd` |
| Hub: team seen from a higher camera, front, back, support | built | `game/run_ui/hub_board_view.gd` |
| Hub: bench of 15 | built | `team_hub.gd` |
| Drag between bench and board, or board slots | built (row 1) | `team_hub.gd`, `hub_board_view.gd` |
| Shop button opens a window on top; gold always visible | built | `team_hub.gd`, `shop_modal.gd` |
| A bench hero can swap with a full board slot | built (row 7) | `run_team.gd`, `team_hub.gd`, `hub_board_view.gd` |
| No item tab in the character shop | built | `shop_modal.gd` |
| Play test with the balance bot | built as a tool that drives a run; not run for this list | `tools/balance_sim.gd` |

Two rules in the code that the spec does not say: the back row needs a hero with an assist move and the
support slot a hero with a support skill (`Board.can_place`). The front row is not filled by itself: a fight starts only with at least
one hero in it.

## Spec 05: weapons

| Line | State | File that shows it |
|---|---|---|
| Every hero has a weapon class | built | `content/characters/`, `content/run/` |
| Classes of the first ten heroes as in the table | built | `content/characters/` |
| Each weapon is one hero's signature weapon | built: 19 weapons, each with an owner | `content/weapons/` |
| Anyone can equip anything: class gets the normal effect, owner the signature move | built | `game/run/run_state.gd` (`_apply_weapon`) |
| Stat bonuses for every wielder | built | `content/weapons/`, `run_state.gd` |
| Signature move is an extra battle button | built | `game/battle/` HUD |
| It has its own special animation | built (row 2) | `content/skins/` (`move_anims`) |
| One weapon per hero | built | `run_state.gd` |
| Each won node drops one weapon | built (fight and boss nodes, not reward nodes) | `run_state.gd`, `run.tres` (`weapon_drops_per_node`) |
| The player sees what dropped | built (row 3) | `team_hub.gd` (`_fight_report`) |
| Three copies merge to the next rank | built: 3 copies, rank 4, times 1.0, 1.4, 1.8, 2.4 | `run.tres`, `game/run/weapon_bag.gd` |
| Item shop sells extra copies | built: 5 offers, prices 4, 8, 15, refresh 2 | `run.tres`, `item_shop_screen.gd` |
| Selling works any time; buying only inside an item shop | built | `weapon_modal.gd`, `item_shop_screen.gd` |
| Reward nodes raise rare weapon odds | built | `run_state.gd` |
| Drawn at random by rarity, no limited stock | built (spec's default) | `run_state.gd` |
| A merged hero keeps the board copy's weapon | built (spec's default) | `run_team.gd` |
| Full bag: the drop is lost | built (row 9): lost and said | `run_state.gd` (`last_lost_drops`), `team_hub.gd` |
| Equip screen in the hub | built | `game/run_ui/weapon_modal.gd` |
| The model holds the weapon | built (queue row R4) | `content/weapons/` |

## Spec 02: the run (only what spec 04 did not replace)

| Line | State | File that shows it |
|---|---|---|
| Node map, 2 to 3 nodes a layer, 1 to 2 links, one boss last | built | `game/run/` (`RunMap`) |
| 12, 20 or 30 nodes by difficulty | built | `content/run/run.tres` |
| Gold from fights | built | `run_state.gd` |
| Defeat ends the run; nothing carries over (only wins and last squad) | built | `run_state.gd`, save store |
| Random starting heroes | differs, kept on purpose (row 6) | `run_squad_pick.gd` |
| Endless mode stays; Run is its own main menu button | built | `game/main/main_menu.gd` |
| Saves at every map screen and after buying | built | `user://run_save.json`, save store |
| Continue on the menu; "Abandon the saved run?"; save deleted on win or loss | built | `game/main/main_menu.gd` |
| Quitting mid fight resumes at the map | built | `run_state.gd` |
| A save with an unknown id is thrown away with a warning | built | `run_state.gd` |
| Enemies from the endless pool, scaled by depth | built | `run_state.gd`, `content/endless/` |
| Easy pays less than hard | built | `run.tres` |
| Health restored after a fight | built | `run.tres` |
| Run over screen with nodes cleared, gold, back to menu | built | `game/run_ui/run_over.gd` |

## Spec 03: what was kept

| Line | State | File that shows it |
|---|---|---|
| Saved profile with wins per difficulty; Long and Normal unlock in turn | built | `user://profile.json`, `run_difficulty.gd` |
| Locked difficulties greyed with a hint | built | `run_difficulty.gd` |
| Last picked squad remembered | built | `run_squad_pick.gd` |
| Squad pick from the fixed roster, with Random | built (19 real heroes) | `content/meta/meta.tres` |
| Exactly the starting squad size is picked | built | `run_squad_pick.gd` |
| The run shop sells the whole run roster | built | `run_state.gd` |
| The smoke test uses a fresh profile that is not saved | built | `game/run_ui/run_session.gd` |
