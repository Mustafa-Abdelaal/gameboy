# Menus and on-screen display: ranked fix list (31 December)

> **Read this first.** The main menu and the victory/defeat screens already look like a finished game; copy their habits everywhere.
> The weakest are the team screen of the run (the "hub") and the battle screen, where boxes cover each other.
> Judged from 36 still pictures, so nothing here says anything about movement, sound or how a press feels.

Words used below: the **on-screen display** is everything drawn over the game (health bars, turn order, buttons, numbers).
The **hub** is the run's main screen: the map on top, your team on a board, spare heroes (the **bench**) below.
**Hover** means what a button does while the mouse or the selection rests on it. A **toast** is a short message that appears and fades.
All pictures are under `F:\Projects\gameboy\reports\morning\`. Code files are inside the project folder.

## The ten fixes that would lift the whole game most

### 1. Stop battle boxes covering each other
- **Picture:** `F:\Projects\gameboy\reports\morning\2026-12-31-day\back_row\fight_10_back_1920x1080.png`, top right. Also
  `F:\Projects\gameboy\reports\morning\2026-12-31\battle_end\lose\lost_panel.png`, top right.
- **Wrong:** the "Easy fight, Node 1 / 20" box sits on top of the enemy's health box, and "Wave 1 of 2" stays on top of the word DEFEAT.
- **Fix:** give the top right one column: the fight label first (one line, 24 px high text), the enemy box 12 px under it. Hide the
  fight and wave labels as soon as the result panel or the "who steps in" question opens.
- **File:** `game/battle/wave_banner.gd`, `game/battle/target_plate.gd`, `game/battle/battle_hud.gd`, `content/presentation/battle_hud.tres`.
- **Size:** small. **Model:** Sonnet.

### 2. Give the hub one main thing to do
- **Picture:** `F:\Projects\gameboy\reports\morning\2026-12-31-day\back_row\hub_team_full_1920x1080.png`, the whole screen.
- **Wrong:** map, board, a permanent two-line rule, a huge yellow "Team full" message written across the heroes, a hero panel,
  a sell button and 15 bench slots all shout equally, and the only sign of "what next" is three tiny yellow triangles.
- **Fix:** (a) draw the three stops you can go to about 1.3 times bigger under the caption "Choose your next stop", and dim the rest;
  (b) show "Team full" as a toast just above the bench, never over a hero; (c) move "Sell for 1 gold" and "picked up" into the
  right-hand hero panel; (d) replace the merging rule with a small "?" button that shows it on hover; (e) put a coin beside the gold.
- **File:** `game/run_ui/team_hub.gd`, `game/run_ui/run_map_view.gd`, `game/run_ui/hub_hero_panel.gd`, `content/presentation/hub_presentation.tres`.
- **Size:** medium. **Model:** Opus (the screen also handles drag and drop, which must not break).

### 3. Make the hub's board look like a place, not coloured squares
- **Picture:** the same one, the middle; also `...\2026-12-31-day\run_check\07_hub_selected_1920x1080.png`.
- **Wrong:** flat green and dark squares with very small heroes and name tags floating above them look like an unfinished prototype.
- **Fix:** dark glass tiles with a thin pale edge and a soft glow under an occupied one; gold only on the picked tile and on tiles
  where you may drop; move the view closer so heroes are about twice as tall; a shadow under each; name and rank dots under the feet.
- **File:** `game/run_ui/hub_board_view.gd`, `content/presentation/hub_presentation.tres`.
- **Size:** medium. **Model:** Sonnet.

### 4. One look for "this is selected" and for buttons
- **Picture:** `...\2026-12-31-day\back_row\shop_level_05_1920x1080.png` (white frame on the first card),
  `...\2026-12-31-day\run_check\05_shop_no_gold_1920x1080.png` (the gold "Close"),
  `F:\Projects\gameboy\reports\morning\2026-12-31-demo\filter_button\collection\on.png` (thin grey frame).
- **Wrong:** selection is a white frame on shop cards, a gold fill on the bench and main menu and a grey line in the Collection,
  and "Close" sometimes looks like the main button.
- **Fix:** selected = gold 4 px edge, card lifted 6 px, a little brighter, the other cards at 70 % brightness. A solid gold button
  means only "the thing that moves you forward" (Start, Continue, Fight, Buy). Close and Back are always the quiet dark button, in
  the same corner (top left "Back", top right "Close" for pop-ups).
- **File:** `content/ui/ui_theme.tres`, `game/run_ui/shop_card.gd`, `game/run_ui/weapon_card.gd`, `game/run_ui/shop_modal.gd`,
  `game/run_ui/weapon_modal.gd`, `game/gallery/weapon_tile.gd`, `game/ui/character_panel.gd`.
- **Size:** medium. **Model:** Sonnet.

### 5. Make the battle's bottom and left readable at a glance
- **Picture:** `F:\Projects\gameboy\reports\morning\2026-12-31\battle_display\boss_target.png` (bottom right text on the glowing floor),
  `...\2026-12-31-day\run_faults\turn_order_battle_after.png` (left edge), the fight_10_back picture (the row of 10 spare heroes).
- **Wrong:** move names and the grey line "One enemy | 1 hit" disappear into the bright floor, the turn order is a column of faces with
  unexplained numbers ("0") and near-invisible faded ones, and the reserve row plus "Support: +10% attack" cover the heroes on the field.
- **Fix:** a dark fade behind the whole bottom strip; move names 22 px, detail line 20 px in the normal text colour; top entry of the
  turn order says "NOW" instead of 0 and the next entries are full strength (only a fallen or stunned one is faded, with a mark);
  shrink the reserve row to small round faces with a health ring, shown in full only while swapping (Tab).
- **File:** `game/battle/action_button.gd`, `game/battle/turn_entry.gd`, `game/battle/turn_rail.gd`, `game/battle/support_card.gd`,
  `game/battle/battle_hud.gd`, `content/presentation/battle_hud.tres`.
- **Size:** medium. **Model:** Sonnet.

### 6. Frame every hero's small picture the same way
- **Picture:** `...\2026-12-31-day\back_row\run_over_full_1920x1080.png` (the rows of faces),
  `F:\Projects\gameboy\reports\morning\2026-12-31\battle_end\win\win_one_fallen.png` (Madara),
  `F:\Projects\gameboy\reports\morning\2026-12-31\collection\archer_overview.png` (the circles on top).
- **Wrong:** one face fills its box, the next is tiny, one is cut at the eyes, Madara is a black shape and some heroes are only a letter.
- **Fix:** one head-and-shoulders picture per hero with the eyes at the same height (about 40 % from the top), on a backing in the
  hero's element colour, used by every small box, circle and card. (The Gintoki and Madara cases are already queued as R13; this
  is the same rule for everyone.)
- **File:** `game/ui/character_icon.gd`, the portrait and face-position fields of each skin in `content/`.
- **Size:** medium. **Model:** Sonnet.

### 7. Real weapon pictures instead of flat cut-outs
- **Picture:** `...\2026-12-31-day\back_row\item_shop_extra_slot_1920x1080.png` and `...\2026-12-31-day\run_faults\weapons_cane_after.png`.
- **Wrong:** every weapon is a one-colour paper-cut sword, gun or shield, so three-star loot looks like a placeholder.
- **Fix:** take one picture of each weapon's real 3D model, tilted 45 degrees, with a see-through background, and show it large
  (about half the card) with a glow in the star colour. Keep the drawn shape only as a small type mark in a corner.
  R13 fixes wrong shapes (a fan drawn as a sword); this replaces the shapes.
- **File:** `game/run_ui/weapon_glyph.gd`, `game/run_ui/weapon_card.gd`, a capture script in `tools/`.
- **Size:** large. **Model:** Sonnet.

### 8. Calm the hero select, and use the same one for the run
- **Picture:** `F:\Projects\gameboy\reports\morning\2026-12-31-demo\team_select\pick_view.png`; compare
  `...\2026-12-31-day\run_check\03_squad_picked_1920x1080.png`.
- **Wrong:** 17 unnamed filter icons, a giant faded name behind the model, small dense numbers and the key hints crowding the squad
  slots; and the run uses a second, different hero select.
- **Fix:** put the filters behind one "Filter" button (the Collection already has it); hide or much dim the faded name here; numbers
  and move text at 20 px or more; make "Details" and "Looks" real buttons away from the hero's feet; 48 px free at the bottom for
  key hints; the picked-but-not-focused tile gets a gold number badge, the focused tile the gold edge. Then give the run's squad pick
  the same grid size, tile look and button places.
- **File:** `game/main/team_select.gd` and `.tscn`, `content/ui/team_select.tres`, `game/ui/filter_chips.gd`, `game/run_ui/run_squad_pick.gd`.
- **Size:** medium. **Model:** Sonnet.

### 9. Shop cards that sell the hero
- **Picture:** `...\2026-12-31-day\back_row\shop_level_05_1920x1080.png`, the cards and the three text lines under them.
- **Wrong:** the bottom third of every card is empty while the facts that decide a purchase sit in small centred lines below.
- **Fix:** picture about 70 % of the card, name 28 px, stars and class under it, "owned 1 of 3" as three dots large enough to count;
  the selected card's four moves as four labelled chips (Basic, Light, Heavy, Ultimate) in one row; "Buy - 1" written on the focused
  card; a card that would complete a merge gets a gold "Merge!" mark. Keep the red "Not enough gold", which already works well.
- **File:** `game/run_ui/shop_modal.gd`, `game/run_ui/shop_card.gd`, `content/presentation/hub_presentation.tres`.
- **Size:** medium. **Model:** Sonnet.

### 10. An end-of-run screen that feels like an ending
- **Picture:** `...\2026-12-31-day\back_row\run_over_full_1920x1080.png`.
- **Wrong:** 27 equal face boxes and a paragraph of weapon names read like a stock list, not the end of a run.
- **Fix:** show the four strongest heroes as large 3D figures or large portraits, the rest of the team as a small single row, leave
  the bench out, weapons as icons with a count, and count the gold and stops up one after another (the victory screen already does this).
- **File:** `game/run_ui/run_over.gd`, `content/presentation/hub_presentation.tres`.
- **Size:** medium. **Model:** Sonnet.

## Remaining findings, screen by screen

**Main menu** (`2026-12-31\menus_new\main_menu.png`; `game/main/main_menu.tscn`). The best screen. Left: the title is "UNTITLED"
(a name is the owner's call, not a fix); the faded word "BATTLE" competes with the hero; the hero's name at the bottom right is small
and lost among the key hints. The "Developer" entries only show when developer mode is switched on; switch it off for the demo.

**"Which battle?"** (`2026-12-31-demo\navigation\which_battle.png`; `game/main/main_menu.gd`, `game/ui/choice_box.gd`). The hero stands
high on the left with an empty right half; the title is much smaller than other screens' titles; "Back" is bare text; the card not
selected is so dark it looks locked; no key hints.

**Pause and options** (`2026-12-31-demo\options_pause\1280\`; `game/main/pause_menu.gd`, `options.gd`). Good. The "off" switch nearly
vanishes on the gold row; the help line sits far from its setting. The mannequins in the pause squad are already covered by R11.

**Collection** (`collection\archer_overview.png`, `archer_moves.png`, `filter_button\collection\on.png`, `sheet_on.png`;
`game/gallery/gallery.gd`, `hero_page.gd`). The hero page is clean. The filtered grid leaves most of the screen empty, its name and tags
float without a panel, and the Filter button touches the top edge. The filter pop-up covers the hero, its icons have no names, and its
square grey corners match nothing else. On the moves page the hero hangs mid-jump; move icons are tiny. A hero with no signature weapon
gets one line in an empty screen (that picture is older than the weapons work, so check it first).

**Run difficulty** (`2026-12-31-day\run_check\01_difficulty_1920x1080.png`; `game/run_ui/run_difficulty.gd`). Locked choices are tiny
grey text; the map preview tells fight types by colour only; the three boss names run on as one long sentence; no key hints.

**Weapons and selling** (`run_faults\weapons_cane_after.png`, `sell_question_after.png`; `game/run_ui/weapon_modal.gd`). The stat
changes on the hero cards are very small (15 px in the settings file) although they decide the choice. The sell question is clear and
rightly defaults to "Keep".

**Reward and item shop** (`run_check\14_reward_1920x1080.png`, `back_row\item_shop_extra_slot_1920x1080.png`;
`game/run_ui/run_reward.gd`, `item_shop_screen.gd`). The reward screen is good: one big number, one button. Its team strip of 13 tiny
faces with rank dots adds noise. In the item shop the "ITEM SHOP" title and gold sit at the far edges, away from the content, and
there is no key hint.

**Fight won, fight lost** (`battle_end\win\win_one_fallen.png`, `lose\lost_panel.png`, `run_check\16_fight_won_1920x1080.png`;
`game/battle/result_panel.gd`). Very good; the model for other screens. Rows of zeros are from short test fights. In the run's version
"Gold won" and "Gold" should read as one line that counts up.

**Battle, normal turn** (`battle_display\buttons_archer.png`, `aim_madara.png`). Strong. The energy circle on a hero card is easy to
read. Enemy health bars over heads are thin and small; the grey status squares above the hero cards are tiny.

**Battle, ultimate and hits** (`battle_display\aiming_ultimate.png`, `mash_splash_20.png`, `run_faults\turn_order_battle_after.png`).
The full-screen ultimate splash is excellent. Its "Skip >>" box is a plain grey rectangle in a different style. While aiming, the
ultimate button overlaps a hero. Damage numbers are small beside a boss; make the biggest hit of a move clearly larger. The enemy
move name ("Rake") is a box floating over the enemy; give it one fixed place under the boss bar.

**Question in battle and wave banner** (`battle_end\ask_hero.png`, `2026-12-31-demo\battle_display\wave_plate.png`;
`game/battle/battle_choice.gd`, `wave_banner.gd`). The wave banner is good and in the house style. The "who steps in?" question keeps
the wave banner above it and shows its one card very small.

## Rules for one visual system

Based on the main menu, the result screen and the battle display, and matching the style table already in `docs/plans/ui-menus.md`.

- **Font:** Saira everywhere. Slanted heavy capitals only for screen titles, main menu entries and Victory/Defeat.
- **Text sizes at 1920x1080:** title 40, heading 32, body and buttons 24 (main button 30), captions 20. Nothing below 20.
- **Spacing:** 8, 12, 16, 24, 32 or 48 px; 48 px margin to the screen edge; 48 px kept free at the bottom for key hints.
- **Colours:** dark navy panels with a thin pale-blue edge. Gold = selected, or the one button that moves you forward.
  Green = better or ally, red = worse or enemy, grey = quiet. Never colour alone: add an arrow, a word or an icon.
- **Buttons:** slanted like the main menu. Three kinds only: main (solid gold), quiet (dark), disabled (40 % strength plus a line
  saying why). At least 56 px tall.
- **Cards:** one corner shape, one edge width; rarity tints the inside, never the selection edge.
- **States:** rest, hover or focus (slightly bigger, brighter, gold edge), pressed (darker), chosen (gold edge stays plus a mark).
- **One main thing per screen:** it is the biggest or brightest; when something is selected, the rest dims.
- **Places:** title top left, gold with a coin top right, Back or Close always in the same corner, key hints on every screen.
- **Backgrounds:** today there is a red-brown one (menu), a blue streaked one (run) and plain black (some battles). Keep one family
  and change only its colour by place.

## Screens with no picture, or not judged

- Anything that moves: hover and press answers, screen changes, numbers popping, health bars draining, merge and level-up moments.
- The run's "you won" screen (a picture exists, `run_check\19_run_won_1920x1080.png`, not opened).
- Pause during a run, save and continue, the controls list, boss warning, stunned and healing numbers, endless mode's end.
- Loading or waiting screens, controller (gamepad) prompts, and how the small 1280x720 size holds up on most screens.

## Queue rows to add

UX2, UX3, UX4, UX8, UX9 and UX10 touch the run's screens, so start them after "Run faults seen in the pictures" and R13 are joined,
one helper at a time. Each is done when new stills show the change and the screen's tests pass.

| Item | State | Model | Needs |
|---|---|---|---|
| UX1 Battle boxes stop covering each other | READY | Sonnet | nothing; small |
| UX2 The hub has one main thing: next stops big, "Team full" off the heroes, sell in the hero panel | READY, after R13 | Opus | medium |
| UX3 The hub's board looks like a place: glass tiles, bigger heroes, names under feet | READY, after UX2 | Sonnet | medium; same screen |
| UX4 One look for selection, main button, Back and Close | READY, after R13 | Sonnet | medium; do before UX9 |
| UX5 Battle bottom strip and turn order readable | READY, after UX1 | Sonnet | medium |
| UX6 Every small hero picture framed the same way | READY | Sonnet | medium; after R13's two face faults |
| UX7 Weapon cards show the real weapon | READY, after R13 | Sonnet | large; takes pictures, so a heavy job |
| UX8 Hero select calmed; the run's squad pick matches it | READY, after UX4 | Sonnet | medium |
| UX9 Shop cards that sell the hero | READY, after UX4 | Sonnet | medium |
| UX10 The end-of-run screen feels like an ending | READY, after UX6 | Sonnet | medium |

Details for each row: `docs/research/2026-12-31/menu-and-display-audit.md`, the fix with the same number.
