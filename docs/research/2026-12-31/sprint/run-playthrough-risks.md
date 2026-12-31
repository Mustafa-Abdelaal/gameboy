# Risks in a whole run, traced in the code (31 December, 23:50)

> **Read this first**
> A reading-only walk through the run (the map mode with fights, shops and a boss). Nothing was played, no test was run.
> Verdict: I found no place where the player gets stuck or the game crashes on the main path. I found three rule holes and one annoyance; none of them stops a run.
> Next step: decide whether leaving a fight should cost something (finding 1); tonight it is your free retry against the unfair boss.

About 12 minutes of reading went into this, so the list is short and the "Not checked" list at the end is long. Faults already in the play guide or in the 22:45 review are left out.

## New faults, ranked

### 1. A lost fight never has to end the run: leave before the defeat panel and the run comes back whole (rule hole, medium)

- **Where:** `game/battle/battle.gd:3368` (the pause menu's Give up) and `game/battle/battle.gd:3555` (the pause menu's Main menu).
- **The code:**
  ```
  if run_state != null:
      _on_menu_pressed()  # leaving a run's fight: the menu, and Continue brings the run back as saved at the hub
      return
  ```
  The run is only marked lost inside `finish_battle()` (`game/run/run_state.gd:745`, `over = true`), and that is called only when the result panel opens (`battle.gd:3399`). The save file (the copy of the run on disk) was last written on the team screen before the fight (`game/run_ui/team_hub.gd:50`).
- **Steps:** start any fight, let it go badly, press Esc, choose Give up or Main menu, then Continue in the main menu.
- **What the player sees:** the team screen as it was before the fight, same gold and heroes, the same stop still open to pick. "One lost fight ends the run" (what the play guide says) is not true in practice.
- **Why it matters:** the run has no real risk. It is also the only way to retry the boss tonight, so it helps the demo.
- **Fix:** an owner decision, since it changes a core rule. Options: leave it (retry is allowed), or write the save when a fight starts and count leaving as a loss. Size: small either way. Needs Godot to check.

### 2. Restart in the pause menu replays a run fight for free, against a newly drawn enemy group (rule hole, small)

- **Where:** `game/battle/battle.gd:222-224` (Restart calls `restart()`), which calls `run_state.start_battle()` again at `battle.gd:1197`.
- **The code:** `game/run/run_state.gd:696`, `var enemy := EndlessRun.pick_from_pool(config.pool, depth, _rng)`. The run's dice (`_rng`, its random number source) have already moved on, so the second draw differs.
- **Steps:** in a run fight press Esc, then Restart. It asks nothing (the play guide already says so).
- **What the player sees:** the fight starts over with full health, possibly against different enemies. Repeat until the draw is easy.
- **Fix:** hide Restart in run fights, or keep it and rebuild the same enemies. Small. Needs Godot.
- **Guess, not traced:** if the pause menu can still open while the victory or defeat panel is up, Restart there replays a stop that is already closed. `finish_battle()` then returns 0 (`run_state.gd:742`, `if not _node_open or not sim.is_over(): return 0`), so the panel would say "Gold won: 0". No gold is paid twice.

### 3. One press of Esc (or B on a controller) on the team screen saves and leaves to the main menu, with no question (annoyance, small)

- **Where:** `game/run_ui/run_screen.gd:72-79` (`_on_back()` presses the button named "Quit") and `game/run_ui/team_hub.gd:144-149` (that button is "Save and quit").
- **Steps:** close the shop with Esc or B, then press it once more by habit.
- **What the player sees:** the main menu. Nothing is lost: the run is saved first (`RunSession.save()`), and Continue brings it back. It looks like the run was thrown away.
- **Fix:** ask "Save and quit?" first, with the same question box the reward stop uses (`ChoiceBox.ask`). Small. Needs Godot.

### 4. Refreshing the hero shop can be made free (rule hole, tiny)

- **Where:** `game/run/run_state.gd:388-389`:
  ```
  if shop.all_taken():
      shop.refresh(pool, _rng, rarity_boost)
  ```
  and `content/run/run.tres:393`, `sell_share = 1.0` (selling pays the full price back).
- **Steps:** buy all five offers, get the free new set, sell the five heroes back for what they cost.
- **What the player sees:** a new set of offers for 0 gold instead of 1. Each loop also removes five copies from the pool for good (a sold copy "does not go back to the pool", `run_state.gd:478`).
- **Fix:** none needed tonight; the gain is 1 gold. Later: lower `sell_share` in `content/run/run.tres`. Small, no Godot needed for the number.

## What I traced and found sound

- **Empty front row:** picking a fight with nobody in the front row is refused with a message (`run_state.gd:284`, `team_hub.gd:634-636`). No stuck state: every stop stays clickable after you place a hero.
- **Last hero:** can't be sold (`run_state.gd:483`), checked both in the rules and on the screen.
- **Win and loss:** a loss or a boss win deletes the save and records the win at that moment, whichever button is pressed next (`run_session.gd:94-99`).
- **Reward stop:** the gold is paid once. Coming back from the item shop or from a saved run pays 0 (`run_state.gd:310`). The save is written right after paying (`run_reward.gd:10-11`).
- **Esc inside windows:** the shop, sell, weapon, options and question windows each take Esc themselves, so it does not fall through to "Save and quit".
- **Change squad button:** it sits on the result panel and is hidden in a run (`game/battle/result_panel.gd:227-230`, the run only gets Continue and Main menu), so it cannot pull you out of a run.
- **Buying XP:** stops at level 10 and refuses without gold (`run_state.gd:445-446`). The level table and the XP table have matching lengths (10 and 9 in `content/run/run.tres:377-378`).
- **Selling from the keyboard:** the highlight goes back to a slot that still exists after the sale (`team_hub.gd:526-531`).

## Safe path for tonight

1. Main menu, Run, a **new** run, Short.
2. On the team screen: open Shop, buy, close it with its Close button. Put at least one hero in the front row before clicking a fight.
3. In a fight that is going badly: Esc, **Give up**, then **Continue** in the main menu. You are back before the fight with nothing lost. This works for the boss too.
4. After a won fight press **Continue** on the victory panel (already in the play guide). Don't close the game window on that panel either: the win is only saved once the team screen shows.
5. In a run fight, press **Restart** only if you want the fight again with a new enemy draw.
6. On the team screen, press Esc only once after closing a window. A second press saves and goes to the main menu; Continue brings you back.
7. At a reward stop, visit the item shop before pressing Continue. It is gone once you leave (the game asks first).

## Not checked

- Nothing was run: no Godot, no tests, no pictures.
- The run-length screen and the starting-squad screen (`game/run_ui/run_difficulty.gd`, `run_squad_pick.gd`).
- The map drawing and its keyboard and controller movement (`game/run_ui/run_map_view.gd`).
- The weapon window and weapon merging (`game/run_ui/weapon_modal.gd`, `game/run/weapon_merge.gd`), and the item shop's buy rules.
- Moving heroes by drag or by controller between rows and bench (`game/run_ui/hub_board_view.gd`, `game/run/board.gd`); only the move rule in `game/run/run_team.gd:90-109` was read.
- The end-of-run screen beyond its two buttons (`game/run_ui/run_over.gd`).
- Whether the pause menu opens while the result panel is up (the guess in finding 2).
- What happens when the hero pool or the offer list runs empty (`game/run/character_shop.gd`, `character_pool.gd`).
- The save file reader for damaged files (`game/run/save_store.gd`).
- Controller-only play from start to end.
