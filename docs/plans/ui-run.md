# The run's screens: what to build (rows R6 to R9)

31 December 2026, row R5. Every screen of the node-map run was pictured at 1920x1080 and 1280x720 with
`tools/capture/run_screens.gd`, plus a short film walking through a run. Nothing in the game was changed.

Pictures: `F:\Projects\gameboy\reports\morning\2026-12-31-demo\run_screens\`. The names below are the file
names. The heroes and enemies in them are often placeholders; that is being fixed elsewhere and is not
judged here. The film is `walk_through_a_run.avi` (49 seconds) in the same folder. At 1280x720 the whole
screen is shrunk evenly: nothing new is cut off, but the weapon cards' text gets very small.

## The one big difference

The menus now feel like a game. The run still feels like a form: rows of text, flat grey boxes, and you
work it by reading. In Teamfight Tactics and in Star Rail's Currency Wars mode you **see** your team,
**grab** it, and the game **answers** every move. What makes theirs satisfying (the feeling, not the layout):

- A hero is a big face or body with a colour for how rare it is, readable without reading.
- You drag it. The places it can go light up, it snaps in with a sound, and a wrong place says why.
- The shop shows what a purchase would do for you: "this is your third copy" glows before you buy.
- Three copies becoming one is a moment: flash, sound, the hero visibly stronger.
- Winning hands you something you can see: gold counting up, the item that dropped.

## How to use this list

- Jobs are in order of **gain**: the first changes the most.
- Every time, size and colour goes into `content/ui/` or `content/presentation/` (mostly
  `hub_presentation.tres`), never into a `.gd` file. Run `tools/check_magic_numbers.sh`.
- Every control works with mouse, keyboard and gamepad. Use `UiFx.press_on` (press feedback),
  `UiNav.keep_focus_row` (focus stays in its row) and `UiNav.go` (the screen wipe), as the menus do.
- Use the shared look (`game/ui/ui_theme.gd`) and the menu sounds through `AudioHub`.
- Words: **bench** = heroes waiting below the board. **Board** = the team places. **Focus** = the
  highlight that the keyboard or gamepad moves. **Drag and drop** = hold, move, let go.
- **Stars mean rarity, dots mean rank** (how often a hero was merged). Today both are stars in places.

## Order and shared files

| Order | Job | Row |
|---|---|---|
| 1 | Hub: grab and move your team (mouse, keyboard, gamepad) | R7 |
| 2 | Hub: a board and a map you can read | R7 |
| 3 | Shop: cards that sell the hero | R8 |
| 4 | After a fight: show what you got | R9 |
| 5 | Weapons and item shop: less text, clear choices | R8 |
| 6 | Squad and difficulty: see who you pick | R6 |
| 7 | Run over and the way back | R9 |

Shared files, so these jobs must not run at the same time:

- `game/run_ui/hub_card.gd` (the one hero card): jobs 1, 3 and 6. **Job 1 goes first** and makes the card
  good enough for the shop and the squad pick to reuse.
- `team_hub.gd` and `hub_board_view.gd`: jobs 1 and 2. One helper should do both, one after the other.
- `run_screen.gd` and `content/presentation/hub_presentation.tres`: almost every job. Add, don't rename.
- `run_session.gd` (`hero_text`, the squad line): jobs 4 and 7. One helper for both.
- Jobs 4 and 5 can run side by side, apart from the weapon wording in `weapon_text.gd`.

## Job 1 (R7). Grab and move your team

**Theirs:** drag a hero; good places light up; drop it on the shop area to sell.
**Ours:** click a card, then click a tile (`07_hub_selected`). Only a small text on the right says what to
do. Hero cards and board tiles cannot be focused, so **keyboard and gamepad cannot move a hero at all**.
Pressing right from the map lands on a map node you cannot reach yet (`08_hub_keyboard`).

- Drag from bench or board to any tile or slot; the hero follows the pointer. Click-click stays.
- While carrying: legal tiles light up, the others dim, a swap shows both ends. Drop sound and a small
  bounce; a wrong drop shows the reason beside the tile (the text already exists).
- Cards and tiles take focus: confirm picks up, confirm drops, back cancels. Up and down go between map,
  board and bench. Unreachable map nodes take no focus.
- A merge gets a flash on the hero, a sound and the new dot popping in, not only the word "Merged!".
- Selling shows the price on the button before and a gold count-up after.

Files: `game/run_ui/team_hub.gd`, `hub_card.gd`, `hub_board_view.gd`, `run_map_view.gd`,
`content/presentation/hub_presentation.tres`. No rules change (`RunTeam.move` already swaps).
**Done when:** a film shows a hero dragged to a tile, two swapped, and one sold; the same three things
work with keys only; all numbers are in content; the run tests pass.

## Job 2 (R7). A board and a map you can read

**Ours** (`06_hub_full`): the heroes are tiny in a large flat grey box. A front hero's weapon name lies
across the hero behind and is cut off ("Valewing Spe..."). Map nodes lie on top of each other
("+ Item shop" is half hidden) and the map uses only part of the width.

- Heroes clearly bigger (camera closer and lower), a floor with some depth instead of the grey box.
- Under each hero: name, rank dots, a small weapon icon. Weapon name only on hover or focus. Nothing
  overlaps at 1280x720.
- A side or hover panel for the focused hero: face, health, attack, moves, weapon (reuse
  `game/ui/hero_info.gd`). Show which heroes are one copy from merging.
- Map: nodes of one layer never overlap, uses the full width, an icon per kind, the boss larger. Move the
  node colours out of `run_map_view.gd` into content.
- One strong "you can fight this" mark on the next nodes, different from focus.

Files: `hub_board_view.gd`, `team_hub.gd`, `run_map_view.gd`, `hub_presentation.tres`.
**Done when:** stills at both sizes with a full board and a 20-node map show no overlap and no cut text.

## Job 3 (R8). Shop cards that sell the hero

**Ours** (`09_shop`, `10_shop_bought`): small face, four lines of text, every card the same. A hero with
no picture is a letter. Nothing says what the hero does or that buying would merge.

- Large portrait or body filling the card, a frame colour per rarity, price as a coin in the corner.
- Attribute badge (`game/ui/attribute_badge.gd`) and one line of role; details on hover or focus.
- "2 of 3" copy dots, and a glow when this buy merges.
- Can't afford or bench full: the card dims and says why. Buying flies the face to the bench, gold counts
  down. Refresh turns the cards over.
- The character shop only. No item tab, no heal item.

Files: `game/run_ui/shop_modal.gd`, `hub_card.gd`, `hub_presentation.tres`.
**Done when:** stills of a fresh shop, a merge offer and no gold; a film of one buy and one refresh;
keys only can buy, refresh and close.

## Job 4 (R9). After a fight, show what you got

**Ours** (`16_fight_won`): gold and damage, then the map. Every won fight drops a weapon and **no screen
says so**. The reward node (`14_reward`) is three sentences, and its top bar lists the whole squad over two
lines.

- The fight's end panel shows the weapon that dropped (name, rarity stars, class) from
  `RunState.last_weapon_drops`, and "Bag full, lost" if it did not fit. The rules keep the list; the screen
  only reads it (if it does not record a lost drop, add only that).
- Gold counts up with a sound.
- Reward node: a big coin amount, the item shop as a large choice with a picture, the raised rare odds as
  a short badge. Replace the squad names in the top bar by small faces.
- A reward node is focused on Continue already; keep that, but let the item shop be the eye-catcher.

Files: `game/battle/battle.gd` (`_show_run_end`) and its result panel, `game/run_ui/run_reward.gd`,
`run_screen.gd`, possibly `game/run/run_state.gd`.
**Done when:** a still of a won run fight shows the dropped weapon; a test covers the lost-drop record if
one was added.

## Job 5 (R8). Weapons and item shop

**Ours** (`13_weapons_picked`, `15_item_shop`): walls of small text, "(placeholder)" on many names and
effects, Archer's hero card overflows its box, rank dots and rarity stars mixed, the last row cut off.
The item shop leaves the bottom third empty.

- A weapon is an icon or its model, name, rarity frame, rank dots. Stats and effect in one detail panel
  for the focused weapon only.
- Heroes as faces; on picking a weapon each shows one mark: signature, class effect, stats only, and the
  stat change.
- Item shop uses the same card, the price on the card itself (no separate button row), centred.
- Drag a weapon onto a hero; click-click and keys stay.
- Remove "(placeholder)" from the text the player sees (names are content).

Files: `game/run_ui/weapon_modal.gd`, `item_shop_screen.gd`, `weapon_text.gd`, `hub_presentation.tres`,
names in `content/weapons/` and `content/statuses/weapon_*.tres`.
**Done when:** stills at 1280x720 with a full bag show nothing overflowing; keys only can equip, sell,
buy and leave.

## Job 6 (R6). Squad and difficulty

**Ours** (`02_squad_empty`, `01_difficulty`): four name boxes on an empty screen; no face, model or kit.
On arrival the **greyed "Start run" button holds the focus frame**. The difficulty screen's right half is
empty.

- Squad pick like the team select: roster of portraits, the focused hero large in 3D with attribute,
  moves and rarity (`game/main/team_select.gd` and `game/ui/hero_info.gd` show how), picks filling three
  numbered places.
- Focus starts on the first hero; the greyed button cannot take it. "Start run" becomes gold when full.
- Difficulty: on the right, the chosen length drawn as a small map, the boss, and the gold you start with.
  Locked ones show a lock.

Files: `game/run_ui/run_squad_pick.gd`, `run_difficulty.gd`, `hub_card.gd`, `hub_presentation.tres`.
**Done when:** stills at both sizes of an empty and a full pick; keys only can pick and start.

## Job 7 (R9). Run over and the way back

**Ours** (`18_run_lost`, `19_run_won`): the squad is a paragraph of names with stars that wraps and leaves
a lone star and comma.

- The squad as a row of faces with rank dots, board heroes first, then the bench smaller.
- Nodes cleared as a bar along the run's map; gold and weapons found.
- Won and lost look clearly different (title, colour, sound).
- Two buttons: "New run" (to the difficulty screen) and "Main menu". Check "Save and quit" and Escape land
  on the menu with the wipe, and that Continue brings the same hub back.

Files: `game/run_ui/run_over.gd`, `run_session.gd`, `hub_presentation.tres`.
**Done when:** stills of won and lost at both sizes with 15 heroes show no wrapped names.
