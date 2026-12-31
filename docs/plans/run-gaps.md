# What the run is still missing (row R3, the list only)

31 December 2026. Every line of the run's specs (the written design documents) checked against the code.
This is a list. Nothing here has been built or changed. The screens themselves are in `ui-run.md`.

- **built**: the code does what the line says.
- **differs**: it does something else, or only part of it.
- **missing**: nothing does it.

"Checked" means read in the code and the data, not played. Tests that cover the rules are in `tests/unit/run/`.

## The short answer

3 lines are **missing** and 6 **differ**.

| # | Line | State | In plain words |
|---|---|---|---|
| 1 | Drag a hero between bench and board | missing | Only click a hero, then click where it goes. |
| 2 | A signature move has its own animation | missing | The move works; no hero has an animation for it. |
| 3 | A won fight shows which weapon dropped | missing | The weapon lands in the bag without a word. The specs say it drops; row R9 needs it shown. |
| 4 | Real weapon models in the hand | differs | Spec 05 says they are still to do: a plain stick or box stands in (queue row R4). |
| 5 | Every hero has run stats | differs | 15 have them, placeholders included; several real heroes have none (queue row R1). |
| 6 | A run starts with a random squad | differs | A squad pick screen chooses, with a Random button. Kept from spec 03 on purpose. |
| 7 | Moving heroes by keyboard or gamepad | differs | Hero cards and board places take no keyboard focus, so only the mouse can move or swap them. |
| 8 | Ranks on screen | differs | Cards show dots, but the top text and the run over screen use stars, which also mean rarity in the shop. |
| 9 | A full weapon bag | differs | A drop that does not fit is lost and the screen says nothing (the loss itself is spec 05's written guess). |

The queue's note that "a bench hero cannot swap with a full board slot" is true only for keyboard and
gamepad. With the mouse the swap works (`game/run/run_team.gd`, tested by
`test_swapping_with_a_taken_board_slot_is_allowed`).

## Spec 04: hub, character shop, merging

| Line | State | File that shows it |
|---|---|---|
| A run starts with 0 gold | built | `content/run/run.tres` (`gold_start`) |
| A random squad of 3, on the board | differs (row 6) | `game/run_ui/run_squad_pick.gd`, `game/run/run_state.gd` |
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
| The screens say "rank" | differs (row 8) | `game/run_ui/run_session.gd` (`hero_text`), `hub_card.gd` |
| Own run stats per hero; Kiana is 3 star and much stronger | differs (row 5) | `content/run/`, `content/meta/meta.tres` |
| Easy and hard fight nodes; fights drop a weapon | built | `run.tres`, `run_state.gd` |
| Reward node replaces rest node; extra gold | built | `game/run/` map and node classes |
| Some reward nodes hold an item shop, marked "+ Item shop" | built: chance 0.5 | `run.tres` (`reward_item_shop_chance`), `RunNode.map_label` |
| Item shop on its own screen behind a button, gone on leaving, fresh offers | built | `game/run_ui/item_shop_screen.gd`, `run_reward.gd` |
| Reward nodes raise the odds of rare offers, permanent, capped | built: +10, cap 40 | `run.tres`, `run_state.gd` |
| Boss from a pool (Hollow Tyrant, Time Eater) | built (placeholder bosses, queue row R2) | `run.tres` |
| The old shop node is gone | built | `game/run/` |
| Hub: map on top with next choices highlighted | built | `game/run_ui/run_map_view.gd` |
| Hub: team seen from a higher camera, front, back, support | built | `game/run_ui/hub_board_view.gd` |
| Hub: bench of 10 | built | `team_hub.gd` |
| Drag between bench and board, or board slots | **missing** (row 1) | `team_hub.gd`, `hub_board_view.gd` |
| Shop button opens a window on top; gold always visible | built | `team_hub.gd`, `shop_modal.gd` |
| A bench hero can swap with a full board slot | differs for keyboard and gamepad (row 7); built for mouse | `run_team.gd`, `hub_card.gd` (`focus_mode`) |
| No item tab in the character shop | built | `shop_modal.gd` |
| Play test with the balance bot | built as a tool that drives a run; not run for this list | `tools/balance_sim.gd` |

Two rules in the code that the spec does not say: the back row needs a hero with an assist move and the
support slot a hero with a support skill (`RunTeam.can_place`), and an empty front row is filled from
the bench by itself (`ensure_front_fighter`).

## Spec 05: weapons

| Line | State | File that shows it |
|---|---|---|
| Every hero has a weapon class | built | `content/characters/`, `content/run/` |
| Classes of the first ten heroes as in the table | built | `content/characters/` |
| Each weapon is one hero's signature weapon | built: 15 weapons, each with an owner | `content/weapons/` |
| Anyone can equip anything: class gets the normal effect, owner the signature move | built | `game/run/run_state.gd` (`_apply_weapon`) |
| Stat bonuses for every wielder | built | `content/weapons/`, `run_state.gd` |
| Signature move is an extra battle button | built | `game/battle/` HUD |
| It has its own special animation | **missing** (row 2): the slot exists, no hero fills it | `game/battle/animation_resolver.gd`, `content/animation_map/` |
| One weapon per hero | built | `run_state.gd` |
| Each won node drops one weapon | built (fight and boss nodes, not reward nodes) | `run_state.gd`, `run.tres` (`weapon_drops_per_node`) |
| The player sees what dropped | **missing** (row 3) | `run_state.gd` keeps `last_weapon_drops`; only `tests/unit/run/test_weapons.gd` reads it |
| Three copies merge to the next rank | built: 3 copies, rank 4, times 1.0, 1.4, 1.8, 2.4 | `run.tres`, `game/run/weapon_bag.gd` |
| Item shop sells extra copies | built: 5 offers, prices 4, 8, 15, refresh 2 | `run.tres`, `item_shop_screen.gd` |
| Selling works any time; buying only inside an item shop | built | `weapon_modal.gd`, `item_shop_screen.gd` |
| Reward nodes raise rare weapon odds | built | `run_state.gd` |
| Drawn at random by rarity, no limited stock | built (spec's default) | `run_state.gd` |
| A merged hero keeps the board copy's weapon | built (spec's default) | `run_team.gd` |
| Full bag: the drop is lost | differs (row 9): silent | `weapon_bag.gd`, `run.tres` (`weapon_bag_size`) |
| Equip screen in the hub | built | `game/run_ui/weapon_modal.gd` |
| The model holds the weapon | differs (row 4): placeholder shapes | `content/weapons/` |

## Spec 02: the run (only what spec 04 did not replace)

| Line | State | File that shows it |
|---|---|---|
| Node map, 2 to 3 nodes a layer, 1 to 2 links, one boss last | built | `game/run/` (`RunMap`) |
| 12, 20 or 30 nodes by difficulty | built | `content/run/run.tres` |
| Gold from fights | built | `run_state.gd` |
| Defeat ends the run; nothing carries over (only wins and last squad) | built | `run_state.gd`, save store |
| Random starting heroes | differs (row 6) | `run_squad_pick.gd` |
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
| Squad pick from the fixed roster, with Random | built, but the roster is four placeholders (row R1) | `content/meta/meta.tres` |
| Exactly the starting squad size is picked | built | `run_squad_pick.gd` |
| The run shop sells the whole run roster | built | `run_state.gd` |
| The smoke test uses a fresh profile that is not saved | built | `game/run_ui/run_session.gd` |
