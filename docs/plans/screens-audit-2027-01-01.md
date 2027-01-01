# Screens audit, 1 January 2027

> **Read this first**
> The menus already look and move like a real game. What they don't do is **explain**: what a move does, what a status does, what a map stop pays.
> So the next sessions should add words and previews, not restyle. Start with jobs 1 to 4 in the plan at the end.

## How this was checked

- **By reading:** the scene files (`.tscn`, how a screen is laid out) and scripts (`.gd`) in `game/main`, `game/run_ui`, `game/gallery`, `game/battle` and `game/ui`.
- **By script:** every number in "Is it all one style?". The counts cover 199 files sitting directly in those five folders.
- **By picture:** twelve existing pictures, listed at the end with their dates. None was made tonight, so a later fix may not show in them.
- **Not done:** the game was not run, and nobody pressed a key. Movement, sound and feel are judged from code. The turn order strip, the buff choice window, the spoken-line subtitles, the collection's filters and the weapons window were not read in full.

Words used below:

- **Focus:** the highlight showing which button the keyboard or gamepad is on.
- **Tooltip:** a small text box that appears only while the mouse rests on something.
- **Theme:** one shared file that gives every button and label the same look.
- **Anchor:** the edge or corner a thing is pinned to, so it stays put when the window changes size.
- **On-screen display:** everything drawn over the fight, such as buttons, health bars and turn order (often called the HUD).
- **Stop:** one place on the run's map, such as a fight, a boss or a reward.

## 1. A walk through the game

Every menu read here works with mouse, keyboard and gamepad, sets focus when it opens, and shows key hints. Screens change with a wipe and a sound. That is already above student level, so only the gaps are listed.

### Main menu

- **Shows:** the title, a list of entries, one line explaining the chosen entry, and a hero behind it.
- **Good:** strong picture, clear focus, and it asks before quitting.
- **Student-like:** the title still reads "Untitled Roguelike RPG". In the picture, Battle came first and was highlighted, although the run is the main mode.
- **Missing:** "Continue" doesn't say where you were or how much gold you had. A save that can't load is explained in one small line that is easy to miss.

### Team select

- **Shows:** the hero grid, filters, the chosen hero in 3D, and the squad.
- **Good:** Tab opens full details. Starting with an incomplete squad gives a sound and a reason.
- **Student-like:** 22 small filter icons with no names unless the mouse rests on them. The key hints sit tight against the bottom edge and touch the squad cards.
- **Missing:** moves are listed by name and cost only. Once the squad is full, Back leaves for the main menu instead of returning to the grid (see the bugs).

### Collection

- **Shows:** each hero with a large model, their story, moves, looks and statistics.
- **Good:** the best-looking screen, and the only menu that shows the text of every move.
- **Student-like:** 32 tiny heads in one row with no names and no sign that the row goes on.
- **Missing:** words such as the class "Saber" are not explained. It can't be opened from inside a run, where a player needs it most.

### Run length

- **Shows:** the run lengths, a small map of the chosen one, and a colour legend.
- **Missing:** the legend names the kinds of stop but not what each one pays.

### Run squad pick

- **Shows:** the heroes you may start with, the focused hero, and your places.
- **Good:** Tab opens full details, as in team select.
- **Missing:** pressing Menu on a gamepad too early gives only an error sound. There are no filters and no button for changing a hero's look.

### Run hub

- **Shows:** the map on top, your placed heroes in the middle, the bench below, and a panel for the focused hero.
- **Good:** dragging, clicking and keys all work. Windows give focus back when they close, and selling asks first.
- **Student-like:** 15 bench boxes, 13 of them saying "Empty" in the picture. The "Reward + shop" label ran to the edge of its map button or past it. Stops further on were very dim.
- **Missing:** the hero panel lists move names and costs only. One sentence explains merging (three copies of a hero become one stronger hero), and the fight report then replaces it. The key hint mentions only selling.

### Hero shop

- **Shows:** hero cards with a price, and details of the focused one.
- **Good:** refusals come with a reason, and the cards look finished.
- **Student-like:** a large blank area at the bottom of each card in the picture.
- **Missing:** "0 of 3" is not explained (it means copies owned towards a merge). Moves are names only, with no way to open the full details before paying.

### Reward and item shop

- **Shows:** the reward gives gold, better odds for rare heroes, and the door to the weapon shop. That shop shows weapons, prices and who can use them.
- **Student-like:** in the picture, five weapons all had the same sword icon, including a fan and a cane. The content floated in the middle with empty space above and below.
- **Missing:** "Rarer heroes now show up more often" doesn't say how much or for how long. "Attack up" has no number. Nothing compares a weapon with the one the hero already has.

### Battle

- **Shows:** turn order, health and energy, skill points (the shared pool that stronger moves spend), move buttons with pictures, and status icons.
- **Good:** every move button has a picture, and only the picked move shows its target and number of hits.
- **Student-like:** much of it is symbols without words: the turn order numbers, the skill point diamonds, the small cost diamond, and "x1.2" beside an icon.
- **Missing:** keyboard and gamepad players never see what a move does. Nobody can find out what a status does. Refused moves give only a sound. The jump from the fight's last hit to the next screen is still a hard cut, as `docs/queue.md` also notes.

### Pause and settings

- **Good:** both are clean. Each entry has an explaining line, and Restart and Give up ask first.
- **Missing in pause:** a list of your squad's moves and active statuses.
- **Missing in settings:** changing keys, a separate voice volume, battle speed, and text size. None of these was found.

### Win, loss and run over

- **Good:** the result is revealed step by step with damage per hero, and a press skips ahead. Run over fits even with a full squad.
- **Student-like:** the "Y" of VICTORY stopped about 12 pixels from the screen's right edge in the picture.
- **Missing:** only damage is shown, so a healer looks useless. Run over has no statistics, doesn't say what beat you, and doesn't say that a win opens the next run length.

## 2. What a player can't find out

| Question | Today | Where to tell them |
|---|---|---|
| What does this move do? | Mouse tooltip only | A card beside the picked move |
| What does this status do? | Nowhere | The same card, and a list in pause |
| Why can't I use this move? | A sound | A short message |
| What does this stop pay? | Nowhere on the map | A card when the stop has focus |
| How many enemies are there? | Nowhere | The same card |
| Am I healed after a fight? | No screen seen says so | The result panel or the hub |
| What does this shop hero do? | Move names only | Full details on Tab |
| Is this weapon better than mine? | Nowhere | "Now" and "after" numbers |
| How does merging work? | One sentence, then gone | A first-time hint, and "0 of 3 copies" |
| How do I play at all? | No tutorial found | One short hint per screen, shown once |

Two facts make this cheaper than it looks:

- **The move texts exist.** All 228 move files in `content/moves` have a description. The fight just doesn't show it without a mouse.
- **The gold amounts exist.** `content/run/run.tres` holds 10 for an easy fight, 20 for a hard one, 50 for a boss and 25 for a reward stop.

Statuses are the opposite. `game/content_types/status_effect.gd` has no description field, so about 60 statuses need one sentence each.

## 3. Is it all one style?

Mostly yes. No player screen was found that skips the shared theme.

| Counted | Result |
|---|---|
| Font files | 1 (Saira) |
| Font sizes typed straight into files | 13 different, 26 places |
| Colours typed straight into files | 63 different, 114 places |
| Files that build their own box style | 20 |
| Files that apply the shared theme | 14 |
| Large fixed minimum sizes | 12 places |

- **Font sizes:** the 26 places are an undercount, because sizes passed to helper functions are not in it. There is no shared list such as "title, heading, body, small".
- **Colours:** many belong to fight effects, which is fine. The one to fix is the warm red for "you can't": it is typed by hand in 7 places across the shops and weapon windows.
- **Texts in code:** at least 47 lines in 20 files, with `team_hub.gd` the most at 10, plus 32 labels in the run screens. Only the result screen and settings were seen keeping their words in `content/`. `content/presentation/result_screen.tres` is the pattern to copy.
- **Other window sizes:** the game is drawn at 1920x1080 and shrinks evenly, so 1280x720 keeps its layout but small text gets smaller. The places to check on very wide or square-ish windows are the 12 fixed sizes, 7 of them in `main_menu.tscn`.
- **Keys:** only accept, back and pause are named actions in the menus. The rest (Q, E, F, T, Tab, Backspace) are typed into each script, so changing keys in settings needs that gathered first.
- **Sounds:** a refused purchase plays `ui_denied`, which is also the sound for taking a hero out of the squad. Refusals elsewhere mostly play `ui_error`.

## 4. Bugs found by reading

None was confirmed by playing.

1. **Back from a full squad leaves team select.** `game/main/team_select.gd:809-812`. Once the squad is full the screen shows the line-up, and Back goes straight to the main menu. *Fix:* if `_lined_up` is true, return to the grid; otherwise leave.
2. **Dead keys in that same view.** `game/main/team_select.gd:777-800`. T, F, Q, E and Tab do nothing and say nothing. *Fix:* hide their hints there, or play the refusal sound.
3. **Refused moves don't say why.** `game/battle/battle.gd:2943-2944`. A locked move or one you can't pay for plays only a sound. *Fix:* also call `_show_toast`, the short message that already exists at line 3517.
4. **Healing a full hero shows "+0".** `game/battle/battle.gd:1968`. The number is the health actually restored, and zero is not skipped. It also shows in a picture. *Fix:* skip the number when the amount is 0.
5. **Starting a run too early gives no reason.** `game/run_ui/run_squad_pick.gd:361-365`. *Fix:* show the button's own text as a note, as team select does at lines 290-292.
6. **Leaving the item shop with Escape is silent.** `game/run_ui/item_shop_screen.gd:190-193`. The other run screens play `ui_back`. *Fix:* play it here too.
7. **Refreshing the item shop is silent when it works.** Same file, `_on_refresh`, about line 165. *Fix:* play `ui_open`, as the hero shop does.
8. **A message that can never appear.** Same function: the "not enough gold" branch can't run, because the button is already off. *Fix:* remove the branch.
9. **"Start now" may bring back a hidden hero.** `game/main/main_menu.gd:414`. It checks your last squad against every starting hero, while the squad screen uses the filtered list. Low risk. *Fix:* wrap that list in `RosterGrid.offered(...)`.
10. **Renaming a menu entry breaks it quietly.** `game/main/main_menu.gd:14` and `:205`. The explaining line and colour are looked up by the button's visible text. *Fix:* look them up by the button's node name.

## 5. Plan for the next three sessions

Ordered by what a first-time player notices most per hour. The hours are **rough guesses for one helper, checks included**; nothing was measured.

Rules for every job:

- Gameplay numbers stay in `content/`. New texts, sizes and colours go in `content/` too.
- It must work with mouse, keyboard and gamepad.
- Don't copy another game's layout. Icons and splash art can wait.
- **Picture check:** `tools/screenshot.sh <out.png> res://<scene>.tscn`, at 1920x1080 and 1280x720. Run screens need a run in progress; see `docs/testing.md`.

### Session 1: explain the fight

Jobs 1, 2 and 3 all touch the fight's display, so do them one after the other. Job 4 can run beside them.

1. **Say why a move is refused, and hide "+0".** Bugs 3 and 4.
   - Files: `game/battle/battle.gd`.
   - Model: Sonnet. About 1 hour.
   - Check: a test that each refusal shows its message and that a zero heal shows no number.
2. **A move card in battle.** The picked move shows its name, cost, target and description, for every kind of input. It must not cover the fighters.
   - Files: `game/battle/action_button.gd`, `battle_hud.gd`, `battle.gd`, `content/ui/hud_theme.tres`.
   - Model: Opus, because the battle files are shared. About 3 hours.
   - Check: pictures of `res://game/battle/battle.tscn` with the longest description in `content/moves`.
3. **Words for every status.** Add a description field, fill about 60 files, make the content check refuse an empty one, and show name, effect and turns left for the chosen fighter.
   - Files: `game/content_types/status_effect.gd`, `content/statuses/`, `tools/validate_content.gd`, `game/battle/status_chips.gd`, `target_plate.gd`.
   - Model: Opus for the field, check and display; Sonnet for the sentences. About 4 hours.
   - Check: the content check passes, and each sentence matches what the status does. A picture with many statuses on one fighter.
4. **The small menu bugs.** Bugs 1, 2 and 5 to 9.
   - Files: `game/main/team_select.gd`, `main_menu.gd`, `game/run_ui/run_squad_pick.gd`, `item_shop_screen.gd`.
   - Model: Sonnet. About 2 hours.
   - Check: a test that Back from a full squad returns to the grid, and one for the quick-run filter.

### Session 2: explain the run

Jobs 5, 6 and 8 share the hub, so one helper at a time. Job 7 can run beside them.

5. **A card for each map stop.** Focus or hover shows the kind, gold, number of enemies and whether a weapon can drop. Later stops can be looked at but not entered. Showing *which* enemies wait is a separate Opus job, because the rules pick them only when the fight starts.
   - Files: `game/run_ui/run_map_view.gd`, `team_hub.gd`, `content/presentation/hub_presentation.tres`.
   - Model: Opus, because it changes how focus moves in the hub. About 3 hours.
   - Check: `tests/unit/run/test_hub_screen.gd`, and pictures of each kind of stop.
6. **Full hero details in the shop and hub.** Tab opens the same details as team select. Support and assist moves get a label.
   - Files: `game/run_ui/shop_modal.gd`, `hub_hero_panel.gd`, `team_hub.gd`.
   - Model: Sonnet. About 2 hours.
   - Check: `tests/unit/run/test_shop_windows.gd`; closing the details returns focus to the same card.
7. **An item shop that helps you choose.** Real numbers instead of "Attack up", now and after for the chosen hero, a line on what a signature weapon changes, and a layout that fills the screen.
   - Files: `game/run_ui/item_shop_screen.gd`, `weapon_card.gd`, `weapon_text.gd`.
   - Model: Sonnet. About 3 hours.
   - Check: pictures of `res://game/run_ui/item_shop_screen.tscn` with the longest weapon text.
8. **A calmer hub.** Empty bench places become faint outlines without words, map labels fit, "0 of 3" becomes "0 of 3 copies", and the key hints cover every key.
   - Files: `game/run_ui/team_hub.gd`, `hub_card.gd`, `run_map_view.gd`, `shop_card.gd`.
   - Model: Sonnet. About 2 hours.
   - Check: pictures with an empty and a full bench.

### Session 3: the finish

9. **First-time hints.** One short box per screen, shown once and remembered, with a switch in settings to see them again. Cover the fight, map, merging and weapons.
   - Files: a new small piece in `game/ui/`, its texts in `content/presentation/`, and `game/main/options.gd`.
   - Model: Opus for the shared piece, Sonnet for the texts. About 3 hours.
   - Check: a test that each hint shows once and never traps focus.
10. **End a fight without the hard cut.** A short closing moment before the result.
    - Files: `game/battle/battle.gd`, `result_panel.gd`, `content/presentation/battle_presentation.tres`.
    - Model: Opus. About 2 hours.
    - Check: a film of the last hit through to the result; the owner judges the feel.
11. **A richer ending.** Healing and shielding beside damage; run statistics, what beat you, and "next length unlocked" on run over. Move VICTORY off the screen edge.
    - Files: `game/battle/result_panel.gd`, `game/run_ui/run_over.gd`, `run_session.gd`, `content/presentation/result_screen.tres`.
    - Model: Sonnet, or Opus if the rules must record new totals. About 3 hours.
    - Check: pictures of `res://game/run_ui/run_over.tscn` for a win and a loss.
12. **Main menu details.** Continue shows the stop and gold, a broken save is explained clearly, and bug 10 is fixed.
    - Files: `game/main/main_menu.gd`, `main_menu.tscn`.
    - Model: Sonnet. About 1 hour.
    - Check: pictures of `res://game/main/main_menu.tscn` with a save, without one, and with a broken one.
13. **One place for sizes, the warning red and menu words.** Invisible to players, but it makes later screens cheaper.
    - Files: `content/ui/ui_style.tres`, its script in `game/ui/`, then the screens one by one.
    - Model: Opus. About 4 hours.
    - Check: pictures before and after look the same.
14. **More settings.** Voice volume and battle speed first. Changing keys comes later, once the typed-in keys are gathered into named actions.
    - Files: `game/main/options.gd`, `options.tscn`, and the sound settings.
    - Model: Opus, since battle speed touches the fight's timing. About 3 hours.
    - Check: a test that each setting is saved and applied.

### Two questions for the owner

Neither blocks the jobs above.

- **What is the game called?** The main menu shows "Untitled". Until there is a name, it stays.
- **Should the run be the first entry in the main menu?** My pick is yes, because it is the main mode. Without an answer, the order stays as it is.

## Older plans

These go deeper on single screens, and some of their jobs are already done: `docs/plans/ui-polish.md`, `ui-menus.md`, `ui-battle-hud.md`, `ui-run.md` and `ui-feel.md`. Check `docs/queue.md` before starting a job from them.

## Pictures looked at

All are in `F:\Projects\gameboy\reports\morning\`.

| Picture | Made |
|---|---|
| `2026-12-31\menus_new\main_menu.png` | 30 Dec, 12:59 |
| `2026-12-31\menus_new\team_select.png` | 30 Dec, 12:59 |
| `2026-12-31\battle_display\buttons_archer.png` | 30 Dec, 18:05 |
| `2026-12-31-day\run_check\14_reward_1920x1080.png` | 31 Dec, 11:47 |
| `2026-12-31-day\run_check\15_item_shop_1920x1080.png` | 31 Dec, 11:47 |
| `2026-12-31-day\run_check\16_fight_won_1920x1080.png` | 31 Dec, 11:48 |
| `2026-12-31-day\back_row\hub_level_05_1920x1080.png` | 31 Dec, 15:42 |
| `2026-12-31-day\back_row\shop_level_05_1920x1080.png` | 31 Dec, 15:42 |
| `2026-12-31-day\run-over\run_over_full_after.png` | 1 Jan, 05:02 |
| `2026-12-31-day\hashirama\battle_light.png` | 1 Jan, 07:00 |
| `2026-12-31-day\menu_tests\gallery_after.png` | 1 Jan, 13:49 |
| `2026-12-31-day\archer_buttons\archer_light_button_after.png` (one button icon) | 1 Jan, 14:48 |

Since those pictures, 7 of the 23 weapons have been given their own icon, and heroes without a finished model are hidden from the hero grid.
