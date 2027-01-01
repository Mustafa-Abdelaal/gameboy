# Menus and on-screen display audit (31 December 2026)

> **Read this first.** An audit of the menus and the battle display, from reading code and seven existing pictures. Nothing was run.
> Verdict: the menus already have the right skeleton (shared sweep between screens, travelling highlight, key hints, Back on every screen). What still reads as "student project" is the battle display (the player is told too little), three screen changes that cut instead of sweep, missing hero faces, and key hints that are absent or cut off on the run screens.
> Next step: job 1 in the build order (explain the battle display), then jobs 2 and 3, which are small.

Time was short (about ten minutes of reading). Every finding says how sure it is. "Seen in code" means the quoted line was read; "seen in picture" means only the picture shows it.

## Findings, ranked by how much the player notices

### 1. The battle does not tell the player what things mean (information)
- **Status icons have no explanation.** Seen in picture `reports/morning/2026-12-31-day/run_faults/turn_order_battle_after.png`: rows of small round icons (flame, snowflake, sun, skull) sit over enemies and under the boss's bar, with no words anywhere. A status is an effect on a unit, such as a burn. A search of `game/battle/action_button.gd` and `game/battle/battle_hud.gd` for `tooltip_text` finds it only on move buttons (`action_button.gd:167`, `tooltip_text = move.description ...`). `status_chips.gd`, `status_icon.gd` and `target_plate.gd` were not opened, so a hover text may exist there. A hover text does not help a controller anyway.
  - Fix: when a target is chosen, the plate that names it (`game/battle/target_plate.gd`) lists each status as "icon, name, turns left, one line". Size: medium. Touches shared battle code: yes. Needs Godot to check: yes.
- **The turn order is hard to read.** Same picture, top-left: eight small, faded portraits with a number beside each ("0", "0", "23", "23"...). Nothing says what the number is, and two enemies show the letters "A" and "B" instead of a face. "Who acts next" is the main question in this kind of game.
  - Fix: a small caption for the number (or drop it), full brightness for the next three, names on the current one. Size: small to medium, in `game/battle/turn_rail.gd` and `turn_entry.gd`, sizes in `content/presentation/battle_hud.tres`. Shared battle code: yes. Needs Godot: yes.
- **Enemies labelled "A" and "B".** Same picture: two enemies carry "A" and "B" over their health bars while the boss is "FLAME REAVER". This is on purpose, not a leftover: `game/battle/unit_status.gd:3` says "a letter for twins (no name)", and `battle_hud.gd:485` gives two enemies with one name a letter each in the turn order. To a newcomer it still reads as unfinished, because the enemy's name is shown nowhere. Fix: show "Name A" and "Name B". Size: small. Shared battle code: yes (`unit_status.gd:94-96`).
- **Move descriptions exist only as mouse hover text** (`action_button.gd:167` and `:251`). A controller or keyboard player never sees what a move does during a fight. Fix: show the picked move's one-line description above the button bar (a move is picked first and used on the second press, so there is a natural moment). Size: medium. Shared battle code: yes.
- **Why a move button is disabled is not said in words, as far as was seen.** `action_button.gd:185-192` catches a click on a disabled button and knows the cause (`elif disabled and _unaffordable:`); what it then shows was not read. Fix: one line such as "Needs 1 skill point" in the same place as the description, shown on focus and not only on a click. Size: small once the line above exists.

### 2. Three screen changes cut hard instead of sweeping (missing transition)
The shared rule (`game/ui/README.md:11`) is "call `UiNav.go(get_tree(), path)`; never change scene directly". The sweep is a leaning sheet that covers the old screen and uncovers the new one. These skip it:
- `game/battle/battle.gd:3422` and `:3424`: `get_tree().change_scene_to_file(RunSession.OVER_SCENE)` and `...(RunSession.MAP_SCENE)`. This is the most-used change in a run: every fight ends with a hard cut, and a freeze while the hub loads its 3D board.
- `game/main/main_menu.gd:84` and `:328` go straight to the battle, but only for developer start-up flags (`--golden`, rehearse). Low priority.
- Fix: replace the two lines in `battle.gd` with `UiNav.go`. Size: small. Shared battle code: yes (two lines). Needs Godot: yes, one run-through, because the battle is paused or mid-effect at that moment.

### 3. Heroes without a face picture show a big letter (layout, looks unfinished)
- Seen in pictures: Acheron shows a purple square with "A" and Kafka with "K" on the squad screen (`run_faults2/03_squad_picked_1920x1080.png`); Kafka is a white box with "K" on the victory panel (`run_faults2/16_fight_won_1920x1080.png`) and a purple "K" on the run-over screen (`run_faults2/18_run_lost_1920x1080.png`). The letter is the intended fallback (`game/ui/README.md:39`, "a coloured square with the first letter when there is no icon"), so the icons were never made for these two.
- Fix: run `tools/make_icons.sh acheron kafka` and commit the pictures; check every other hero in `content/` has `icon` set. Also the victory panel's fallback is white where the others are purple. Size: small. Shared battle code: no. Needs Godot: yes (the icon tool is a heavy program).

### 4. Key hints are missing or cut off on the run screens (navigation)
A key hint is the small line that shows a key and what it does.
- **Cut off:** `run_faults2/03_squad_picked_1920x1080.png` shows only the top few pixels of four white key caps at the very bottom edge (y about 1075 of 1080). The hint line of the starting-squad screen (`game/run_ui/run_squad_pick.gd`) is pushed off the screen by the big squad strip. Fix: give the bottom row less height or move the hints up beside "Picked 3 of 3". Size: small. Needs Godot: yes.
- **Hub says one key only:** `run_faults2/08_hub_keyboard_1920x1080.png` shows "Drag, or pick and place" and "Backspace sell". Nothing tells a keyboard or controller player how to open Shop or Weapons, how to start a fight on the map strip, or that Escape saves and leaves. Built at `game/run_ui/team_hub.gd:173` (`var keys := KeyHints.new()`).
- **Five run screens have no hint line at all.** A count of `KeyHints` in each file gives 0 for `game/run_ui/shop_modal.gd`, `weapon_modal.gd`, `item_shop_screen.gd`, `run_reward.gd` and `run_over.gd`. The shop picture (`run_faults2/09_shop_1920x1080.png`) confirms it: no "buy", "refresh" or "close" keys.
- **Victory panel:** only "Space choose" (`16_fight_won`), no Back hint, although Back does something there (`game/ui/README.md:77`).
- Sound: hint lines do switch to controller names (`game/ui/key_hints.gd:12`, `return gamepad_text if _on_pad else keyboard_text`), as long as each screen fills in `gamepad_text`. One catch: `key_hints.gd:21` starts in controller mode whenever a controller is merely plugged in (`_on_pad = not Input.get_connected_joypads().is_empty()`), so a keyboard player with a pad connected sees controller names until a key is pressed (the rest of that script was not read).
- Fix for all: one helper adds a full hint line (move, choose, back, and the screen's own keys) to hub, shop window, weapons window, reward, item shop, run over and victory panel. Size: medium. Shared battle code: only the victory panel (`game/battle/result_panel.gd`).

### 5. Wording that reads like developer text
- **"Nodes"** (a node is one stop on the run's map). Still in the main folder's code: `game/run_ui/team_hub.gd:201` and `game/run_ui/run_screen.gd:144` (`"Nodes cleared: %d / %d"`), `game/run_ui/run_difficulty.gd:48` (`"%s  (%d nodes)"`) and `:129` (`"%s run - %d nodes"`). The pictures and `run_over.gd:69` already say "Stops cleared", so a fix exists somewhere and may not be joined into the main folder yet. Check before building. Size: small.
- **"+1 point" / "-1 point"** for what a move costs (hub hero panel and squad screen, both pictures). The player is never told a "point" is a skill point from the shared pool. Fix: "+1 skill point", or the diamond icon the battle already uses. Size: small.
- **"(placeholder)" is stripped in five places** rather than removed from the data: `game/run_ui/hub_hero_panel.gd:68` and `:83`, `weapon_text.gd:14`, `shop_modal.gd:190`, `game/battle/action_button.gd:164` and `:249`. Any screen that forgets the strip shows the word. Fix: remove the tag from the `.tres` names in `content/`, then delete the strips. Size: small to medium. Shared battle code: two lines.
- **"Rarity 1"** next to a star on the squad screen, and a bare gold "1" in a circle on shop cards (the price). Fix: "1 gold" or a coin icon. Size: small.
- **The hub's help text is a long grey sentence** ("Merging: 3 copies of the same character at the same rank (bench or board) make one copy of the next rank.", `team_hub.gd:165`). It is small and low contrast on the dark blue. Fix: shorter ("3 of a kind merge into the next rank"), brighter. Size: small.
- **Ten bench cards that each say "Empty"** (`team_hub.gd:249`, `["Empty"]`). Fix: leave empty slots blank and dimmer. Size: small.

### 6. Layout risks at other window sizes
- The project scales the whole picture with the window (`project.godot:29-30`: `stretch/mode="canvas_items"`, `aspect="expand"`, base 1920x1080). So fixed pixel sizes do not shrink wrongly, but on a window that is not 16:9 the screen gets wider or taller and anything placed by fixed position can drift. `game/main/window_fit.gd` exists for this and was not read. No pictures at other sizes were found in the folders looked at (all are `_1920x1080`).
- In the battle picture the four hero cards touch the bottom edge and the health number "145" is nearly on it. Fix: a bottom margin in `content/presentation/battle_hud.tres`. Size: small. Needs Godot: yes.
- The run-over screen prints eleven weapon names as one wrapped line of text (`18_run_lost`, `run_over.gd:111-122`). Readable, but a wall. Fix: icons with stars, as the weapons window draws them. Size: small.

### 7. Sound and motion on focus and press
- Good news: menus get tick, click and press-dip from one place (`UiTheme.apply`, `game/ui/README.md:20-21`), and the battle display calls it too (`game/battle/battle.gd:214`, `battle_hud.gd:138`, `battle_choice.gd:32`, `pause_menu.gd:145`).
- `battle_hud.gd:138`, `battle_choice.gd:32` and `pause_menu.gd:145` pass `false` as a second argument. That only switches off the fade-in (`game/ui/ui_theme.gd:38`, `static func apply(node: Node, fade := true)`); the sound listener is still attached (`ui_theme.gd:42`, `UiSounds.listen(node)`). No fault here.
- No loading sign: a search for "loading" in `game/ui`, `game/main`, `game/run_ui` finds only code comments. The team banner covers the wait before a fight (`game/ui/team_banner.gd`); the wait from a fight back to the hub has nothing (see finding 2).

### 8. Navigation: what looked sound
- Every screen has a Back route on paper (`game/ui/README.md:58-77`), and `ui_cancel` (Escape or controller B) is handled in every run window: `run_screen.gd:66`, `shop_modal.gd:64`, `weapon_modal.gd:73`, `sell_modal.gd:65`, `item_shop_screen.gd:167`.
- Inconsistency: the squad screens also treat the controller's View button and Tab as special (`team_select.gd:764`, `:797`; `run_squad_pick.gd:342`, `:366`). What they do was not read. Worth one look for "same button, different meaning".
- Focus on the run windows relies on one shared guard, `FocusKeeper`; `shop_modal.gd`, `weapon_modal.gd`, `sell_modal.gd` and `item_shop_screen.gd` never set a starting highlight themselves. It works in the picture (`09_shop` shows a white frame on a card), but it is one point of failure. Not tested with a controller.

## Build order: ten jobs, one helper each

| # | Job | Done-check | Battle code? |
|---|---|---|---|
| 1 | Target plate lists each status: icon, name, turns left, one line | A still of a burning enemy chosen as target shows the words; test for the plate passes | yes |
| 2 | Fight end sweeps to the hub and run-over screen (`battle.gd:3422`, `:3424` use `UiNav.go`) | A filmed fight end shows the sweep, no cut; run tests pass | yes, two lines |
| 3 | Make face pictures for Acheron and Kafka, and list every hero with no `icon` | Squad, victory and run-over stills show faces, no letters | no |
| 4 | Full key-hint line on hub, shop, weapons, reward, item shop, run over; un-cut the squad screen's hints | One still per screen with the hint line fully inside the picture | no |
| 5 | Picked move shows its description and, when disabled, why | Still with a move picked shows the line; one with 0 skill points shows the reason | yes |
| 6 | Turn order readable: bright next three, caption or no number, twin enemies shown as "Name A" and "Name B" | Still of a fight start: a newcomer can say who acts next | yes |
| 7 | Wording pass: "nodes" to "stops", "point" to "skill point", "Rarity 1", price "1" to "1 gold", shorter merge help, blank empty bench slots | Search of `game/run_ui` and `game/main` for `"[^"]*[Nn]odes` finds only code comments; stills of hub and shop | no |
| 8 | Remove "(placeholder)" from names in `content/`, delete the six strips | Search for `placeholder` in `content/` names and in `game/` strings is empty; content check passes | two lines |
| 9 | Controller pass over every screen: hints name controller buttons, View/Tab mean one thing, highlight never lost | A written table per screen (confirm, back, extra keys) plus a controls test | victory panel only |
| 10 | Other window sizes: stills of menu, hub, shop and battle at 1280x720, 1920x1200 and 2560x1080; fix what is cut or drifts; bottom margin for hero cards | The twelve stills, each looked at, nothing cut | sizes in `battle_hud.tres` |

Jobs 1, 2, 5 and 6 all edit the battle display, so run them one after another or give each its own file (1: `target_plate.gd`; 2: `battle.gd`; 5: `action_button.gd`, `battle_hud.gd`; 6: `turn_rail.gd`, `turn_entry.gd`). Jobs 3, 4, 7 and 8 can run side by side with them; 4 and 7 both touch `team_hub.gd`, so join them or run them in order.

## Not checked

- Nothing was run: no Godot, no tests, no controller. Focus and key behaviour is from reading only.
- Not opened: main menu, options, collection (gallery), look picker, pause menu, battle choice box, `docs/art/target.md`, `docs/plans/ui-polish.md`, any `.tscn` scene file, the theme files (`ui_theme.gd`, `content/ui/ui_style.tres`).
- Not opened in the battle: `status_chips.gd`, `status_icon.gd`, `target_plate.gd`, `turn_rail.gd`, `skill_pips.gd`, `hero_card.gd`, `result_panel.gd`. Findings about them come from two pictures.
- The battle picture `reports/morning/2026-12-31-day/placeholders_out/test_battle_real_heroes.png` shows no turn order, no skill points and no move buttons. It may have been taken before the display finished appearing; not confirmed either way.
- What a click on a disabled move button shows (`action_button.gd:185-192`).
- Whether "Stops cleared" (in the pictures) against "Nodes cleared" (in the main folder's code) means an un-joined fix.
- Only seven pictures were opened (limit was twelve): hub, shop, squad pick, victory, run over, two battles.
