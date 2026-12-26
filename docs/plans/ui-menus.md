# Menus: what is wrong and what to build

> **Read this first.** Team select does not fit the screen (Start, Back and the look button are below the bottom edge), a gamepad cannot press or go back in any menu, and you cannot see a hero's model while choosing.
> The new team select is one screen with no mode switches: pick four, press Start. Looks are one key away (`F`, gamepad `Y`) and never a step.
> Build order is in "Slices" near the end; the first three are small and fix what hurts most. The battle display is in `ui-battle-hud.md`.

Words used here:
- **Focus**: the one thing on screen that the keyboard or gamepad acts on right now (it has the bright border).
- **Canvas**: the size the screen is laid out in before it is stretched to the window. It is 1920x1080 or bigger.
- **Look** (also "skin"): another appearance for a hero. It plays the same moves with the same numbers.

## How this was checked

Every menu screen was drawn without opening a window, from main at commit `4c95a315` with a fresh save, and looked at.
The pause, results, reward and run pictures were reached by forcing those states, so ignore the camera and numbers in them.
`23_run_item_shop.png` came out as the map screen: the item shop was not checked. A 1280x720 picture of team select was
queued but never got a turn; the canvas is only scaled at that size, so the 1920x1080 pictures should match it.
The pictures are in `F:\Projects\gameboy\reports\ui_audit\menus\`. Keyboard and gamepad were checked by reading the
focus and the input table from the running game, not with a real gamepad. Sound and feel were judged from the code.

While this was written, another helper was already making every screen scale with the window and adding
`tests/integration/test_screen_layout.gd`, which checks that all buttons and text stay inside the window at seven sizes.
The new screens below must pass that test.

## Findings

Worst first. Picture names are files in `F:\Projects\gameboy\reports\ui_audit\menus\`.

### All menus

**A. A gamepad can move the highlight but cannot press anything or go back.** The input table of the running game has no
gamepad button for "confirm" (`ui_accept` is Enter and Space only) or "back" (`ui_cancel` is Escape only).
Why it hurts: with a gamepad you cannot get past the main menu. Fix: bind `A` to confirm and `B` to back in the
project's input settings. (No picture: read from the running game.)

### Team select

**1. The screen is taller than the window.** Its content is about 1375 px tall on a 1080 px canvas. `Start`, `Back`, the
support place and the look button are below the bottom edge, and the title, the first row of heroes and the hero's name are
cut off at the top. Why it hurts: this is "I can't see start or back". It happens at every 16:9 window size, because the
whole canvas is scaled. Fix: the scroll area another helper is adding stops the clipping; the real fix is the new layout
below, where nothing needs scrolling except the roster. (`03_team_empty.png`, `05_team_full.png`)

**2. Nothing is highlighted when it opens.** A keyboard or gamepad player starts with no focus, and the first arrow press
can land on an empty squad place. `WASD` does nothing. Why it hurts: it feels broken before the first choice. Fix: focus
on open and `WASD`, see "Focus order". (`03_team_empty.png`)

**3. You choose a hero from a tiny square.** There is no model. 10 of 24 heroes are a plain letter or blank square and
6 more are one-colour dummies. The right side is one long block of text. Why it hurts: the best art in the game is not on
the screen where you pick. Fix: a large model of the highlighted hero, and short move lines with the long text behind
`Details`. Jotaro has a drawn portrait (`assets/icons/jotaro.png`) but his card is a blank white square: check that file
is picked up. (`04_team_half.png`)

**4. Every card shows four numbers.** 96 numbers on one screen. Why it hurts: names and faces drown, and the numbers are
already in the info panel. Fix: tiles show face and name only. (`03_team_empty.png`)

**5. Two "mode" switches decide what a click does.** "Clicking a hero picks for the back row" and the same for support.
Why it hurts: the same click does different things, and a switch left on is easy to miss (the support one is off screen).
Fix: pick a place first or let the next empty place fill; no switches. In support mode some heroes turn grey with no
reason given. (`04_team_half.png`)

**6. A picked hero is shown by tinting the whole card.** The portrait turns green, blue or orange, and the badge
("FRONT 1") is about 14 px. The places under the grid are text buttons ("1: Mash"). Why it hurts: the tint spoils the art
and the squad is hard to read at a glance. Fix: gold border plus a big number on the tile; places with portraits.
(`04_team_half.png`)

**7. Leaving loses your picks.** The squad is saved only when you press `Start`. Why it hurts: `Back` to check something
and four choices are gone. Fix: save when leaving the screen. (Read from the code.)

**8. Small wording faults.** A move that uses a point reads "-1 skill points"; the stats line breaks between "Speed" and
"95"; long names are cut ("Brann Oakholl..."). (`04_team_half.png`)

### Look switcher (team select and Collection)

**9. Looking is choosing.** Each arrow press saves the look, and `Esc` means the same as `Done`. Why it hurts: you cannot
just browse and back out. Fix: preview first, `Space` wears it, `Esc` puts the old one back. (`07_looks_second.png`)

**10. It does not say how many looks there are.** No small pictures and no "2 of 4"; the arrows cannot be reached with the
keyboard's focus; the model sits small in its frame. On team select the button that opens it is off screen. Fix: the looks
panel below. (`06_looks_default.png`, `08_looks_third.png`)

**11. To check, not a menu fault:** Mash's "Full Armour" cloak has ragged edges that look like a model problem.
(`08_looks_third.png`)

### Main menu

**12. The battle being polished cannot be started from here.** It needs a launch flag; `Start (endless)` plays endless
waves. Why it hurts: the best part of the game is hidden. Fix: see question 1 at the end. (`01_main_menu.png`)

**13. Player buttons and building tools are mixed.** `Animations` is always shown, `Rehearsal` in developer mode.
Names like `Run` and `Start (endless)` do not say what you get. Two thirds of the screen is a faint spinning emblem, the
key hints are 17 px, and `Quit` leaves without asking. Fix: see "Main menu" below. (`01_main_menu.png`)

### Results

**14. The polished battle's result is a dead end.** A win offers only `Continue`; a loss only `Retry` and `Quit`. Endless
battles offer `Play again`, `Change squad` and `Main menu`. Why it hurts: you cannot change your squad and try again.
Only the top hero is shown. (`18_results_victory.png`, `17_results_run_over.png`)

**15. A different highlight colour.** Results fill the focused button in pale blue; menus use a gold border. Why it hurts:
the player has to learn "where am I" twice. Fix: the shared style sheet. (`17_results_run_over.png`)

### Pause

**16. `Give up` acts on one press.** It asks nothing. There is no restart and no list of controls, and the battle's
subtitle line can show through around the panel. Fix: see "Pause" below. (`16_pause.png`)

### Options

**17. Three things look highlighted.** The two checkboxes have gold borders like the focus, while the real focus is on
`Close`. Fix: gold only for focus and selection. The checkbox marks are about 14 px and the unchecked one is nearly
invisible. (`02_options.png`)

**18. The controls text is a short, old paragraph** between window size and the volume sliders, and it lists `F9` (a
building tool). Sliders show no number, and the `Close` button sticks out of its panel a little. (`02_options.png`)

### Collection

**19. Only about 13 of 24 heroes are visible and the unfinished ones come first** (sorted by internal name). The gold
focus mark and the hero shown on the right can differ, so it is unclear who you are looking at. Fix: the same roster grid
and model view as the new team select, finished heroes first. (`14_collection_mash.png`)

**20. Weapons tab, plain faults only (frozen with the run):** the player reads "PLACEHOLDER weapon" and "PLACEHOLDER
numbers", a large empty box says "(No 3D model yet.)", and names are cut off. (`15_collection_weapons.png`)

### Wave reward and run screens (frozen, plain faults only)

- Wave reward: none of the three cards is highlighted, so keyboard and gamepad have no starting point. (`19_wave_reward.png`)
- Run squad pick: the greyed `Start run` button carries the gold focus border. (`21_run_squad_pick.png`)
- Run over: the squad line wraps and leaves a lone star and comma on a new line. (`24_run_over.png`)

## The new team select

### What we copy, and from where

| Idea | Seen in |
|---|---|
| Roster grid on one side, the highlighted hero shown large | Marvel vs. Capcom: Infinite, BlazBlue (pictures in `inbox/ui_references/menus/`) |
| Picks fill numbered places in order; order matters | Dragon Ball FighterZ (team of three) |
| Four places, a one-press quick setup, move text on demand | Honkai: Star Rail's team setup (from text guides and memory) |
| Outfit chosen on the character, with a preview, then "use" | Honkai: Star Rail's outfit tab (text guides) |
| Costume changed on the select screen without leaving it | Street Fighter 6 (a tab on the picked fighter), Guilty Gear Strive (left and right), Smash Ultimate (shoulder buttons), Tekken 8 (one face button), all from text guides |

Jump Force (team of three, first pick leads) was read about only; no picture of its select screen was found.

### Layout on the 1920x1080 canvas

```
 x=0                                                                        1920
 +--------------------------------------------------------------------------------+  y=0
 |  < Menu     TEAM SETUP                               [All][element chips later] |
 +----------------------------+-----------------------------+---------------------+  96
 |  ROSTER  5 across          |                             |  MASH               |
 |  [  ][  ][  ][  ][  ]      |                             |  class . type       |
 |  [  ][  ][  ][  ][  ]      |      live 3D model of       |  HP   ATK  DEF  SPD |
 |  [  ][  ][  ][  ][  ]      |      the highlighted hero   |                     |
 |  [  ][  ][  ][  ][  ]      |                             |  Basic    name  +1  |
 |  [  ][  ][  ][  ][  ]      |                             |  Light    name  -1  |
 |  tiles 132x148, gap 12     |                             |  Heavy    name  -1  |
 |                            |        MASH                 |  Ultimate name  120 |
 |                            |        (o)(o) elements      |  Assist / Support   |
 |                            |        [F  Looks 4]         |  [Tab  Details]     |
 +----------------------------+-----------------------------+---------------------+  912
 | [1 Mash  ][2 Saber ][3  + ][4  + ]    BACK [ ][ ]  SUPPORT [ ]    [  START  ]  |
 +--------------------------------------------------------------------------------+ 1048
 |  Space add or remove   Backspace undo   F looks   Tab details   Esc back       | 1080
 +--------------------------------------------------------------------------------+
   roster x 48..756        model x 780..1368            info x 1392..1872
```

| Part | Position and size on the canvas |
|---|---|
| Top bar | full width, 0 to 96. Back button 160x56 at (48, 20), title 40 px |
| Roster grid | (48, 120), 708 wide, 788 tall; tiles 132x148 (portrait 116x116, name 20 px); 25 heroes without scrolling, then it scrolls |
| Model view | (780, 96), 588x816; grows with the window |
| Info panel | (1392, 120), 480x788 |
| Squad places | four of 248x128 from (48, 920), gap 12: portrait, number, name, element icons |
| Back row | two of 112x112 from x 1108 |
| Support | one of 112x112 at x 1360 |
| Start | 320x104 at (1552, 932) |
| Key hints | one line at y 1052, 20 px; swaps to gamepad names when a gamepad is used |

A tile shows: portrait, name, element icons in the top left corner (nothing while there is no data), and a number
badge `1` to `4`, `B` or `S` when the hero is in a place. No tinting of the whole tile: a picked tile gets a gold border
and its badge. Stats leave the tiles; they are in the info panel.

Back row and support are the game's existing places; they stay small and empty is normal. They are only filled by
selecting that place first. A hero with no support move is greyed out while the support place is selected, with the
words "No support move" under the model.

### Picking

1. The first empty front place is the **target**: it pulses softly.
2. `Space` on a hero puts them there and the target moves on. The same key on a picked hero takes them out.
3. Selecting a place (click it, or move down to it and press `Space`) makes it the target; `Space` on a filled place empties it.
4. When the four are filled, focus jumps to **Start**. One more press starts the battle.
5. The squad is saved when the screen is left, not only on Start.

From the main menu with a saved squad it is **two presses** to a battle (`Battle`, then `Start`, which already has the focus).
From nothing it is six: `Battle`, four heroes, `Start`.

### Buttons

| What it does | Mouse | Keyboard | Gamepad |
|---|---|---|---|
| Move the highlight | hover | `W A S D` or arrows | left stick, d-pad |
| Add or remove the highlighted hero | left click | `Space`, `Enter` | `A` |
| Remove from a place | right click the place or tile | `Backspace` (last one added) | `X` |
| Looks panel | click `Looks` | `F` | `Y` |
| Full move text | click `Details` | `Tab` | `View` (the small left middle button) |
| Jump between roster and places | click | `Q`, `E` | `LB`, `RB` |
| Start the battle (four picked) | click `Start` | `Enter` on `Start` | `Menu` (right middle button) from anywhere |
| Back to the main menu (or close a panel) | `Back` button | `Esc` | `B` |

`Tab` is Godot's "next control" key by default; this screen has to take it over. Gamepad `A` and `B` are not bound in menus today (finding A): slice 1 adds them.

### Focus order

- On opening: a full saved squad puts focus on **Start**; otherwise on the first hero who is in the squad, else the first tile.
- The grid wraps left to right inside a row. Right from the last column goes to `Looks`, then `Details`.
- Down from the bottom row of tiles goes to the squad places. Along the bottom: places 1 to 4, back row, support, Start.
- Up from a place goes back to the tile last highlighted.
- A panel on top keeps the focus to itself and gives it back to where it came from.
- Mouse hover moves the focus (one highlight, never two), as the results panel already does.

### The model and the information

- The name, stats and moves change **at once** when the highlight moves.
- The model changes after the highlight has rested 0.15 s, fading over 0.18 s, so running across the grid does not load
  24 models. Until then the big portrait (or the hero's splash art, the large drawing in `assets/ui/*_ult_splash.png`) stands in.
- The model plays its idle movement and faces the player; drag with the mouse or the right stick to turn it.
- Info panel rows: move kind, move name, skill point change or energy cost, all from the data. The long text is behind `Details`,
  which opens a panel over the model with today's full `CharacterPanel` text, scrollable with up and down.
- Stats in four boxes. `Energy` moves next to `Ultimate`.

### Elements, class, combat type (coming soon)

The plan for them is `docs/plans/attributes.md`. Places are reserved and take no space when the data is empty:
- element icons (one or two of Fire, Water, Earth, Wind, Lightning, Ice, Light, Dark, Cosmic, Arcane): under the name and on tiles and places;
- class and combat type (Physical or Magical): one line under the hero's name in the info panel;
- tags: small pills under the class line;
- filter chips in the top bar (All, then elements, then classes), shown only when at least one hero has the data;
- later, a line over the squad places: "Enemies are weak to" with their element icons, as Star Rail shows before a fight.

### Movement and sound

| Moment | Movement | Sound (keys already in `content/audio/audio.tres`) |
|---|---|---|
| Screen opens | tiles pop in 0.02 s apart (0.3 s in total at most), model fades in | menu music (already there) |
| Highlight moves | tile grows to 1.04 in 0.12 s | `ui_hover`, for keyboard and gamepad too |
| Hero added | the place pops from 0.96 in 0.12 s, badge appears | `ui_click`, then the hero's `battle_start` voice line if they have one (Japanese, with subtitle) |
| Hero removed | badge fades | `ui_back` |
| Not allowed (squad full, no support move) | tile shakes 6 px, a line says why | `ui_error` |
| Squad full | Start brightens once | `ui_confirm` |
| Start | today's glass-break entry into the battle | `ui_confirm` |
| Panel opens or closes | slides 18 px and fades in 0.18 s | `ui_click`, `ui_back` |

### Other window shapes

The project already stretches the screen with the window and the canvas is never smaller than 1920x1080. So:
- Top and bottom bars stick to their edges, the roster to the left, the info panel to the right. **The model view takes all extra space.**
- **4:3** (canvas 1920x1440): the roster shows seven rows, the model view gets taller.
- **Ultrawide** (canvas 2560x1080): the model view grows to about 1230 wide.
- **Tiny** (640x360): everything is a third of its size. Nothing gets cut off, but 20 px text becomes 7 px. Set a smallest
  window of 960x540 (`DisplayServer.window_set_min_size`, in `game/main/window_fit.gd`).
- Nothing may make the screen taller than the canvas: any list that can grow sits in a scroll area.

## The looks panel

Optional, one key away, never part of the normal flow.

```
 +------------------------------+----------------------------------+
 |                              |  LOOKS  Mash                     |
 |     live model, updates      |  > Default           (wearing)   |
 |     as you move down         |    Gauntlets                     |
 |     the list                 |    Full Armour                   |
 |                              |    Ringmaster                    |
 |                              |  Same moves and numbers.         |
 |                              |  [Space wear]      [Esc cancel]  |
 +------------------------------+----------------------------------+
```

- Opens with `F` or `Y` for the highlighted hero (or the one in the highlighted place), from team select and Collection.
  A hero with one look shows no `Looks` button.
- It takes the place of the info panel; the roster dims; the model stays where it was and changes live.
- Each row: that look's portrait (80x80), name without the hero's name ("Gauntlets", not "Mash (Gauntlets)"), and "wearing".
- Up and down (or left and right) preview. `Space`, `A` or a click **wears and saves** it. `Esc` or `B` closes and puts the
  old one back. Either way focus returns to the exact tile, place or button it was opened from.
- The tile, the squad place, the portrait and the battle all use the worn look (`HeroLooks` already does the saving).
- Mash is the test case: four looks, all must preview, save, survive a restart and reach the battle.
- Shirou is to get a look later that **changes some moves**. That is not a look as the game defines it today. The panel is
  ready for it: such a row would carry a "changes moves" mark and the info panel would show the changed moves. How the rules
  treat it is a question for the owner (below).

## The other screens

### Main menu
- Rename `Start (endless)` to `Battle`, with "Endless waves" small under it. `Run` gets "Map and shop" under it.
- A box beside the list explains the highlighted entry in one line (BlazBlue does this).
- Right side: the saved squad's first hero as a live model (or splash art) in place of the empty emblem.
- `Animations` and `Rehearsal` are tools for building the game: move them under a small `Developer` heading, only in developer mode.
- Bottom right: key hints that match the device in use.
- `Quit` asks once.

### Options
- Sections with headings: Display (fullscreen, window size), Sound (three sliders, subtitles), Comfort (flashes), Controls.
- Sliders show their number (`80 %`).
- Controls: a two-column table of every key and gamepad button for menus and battle, built from the same place the game
  binds them, so it cannot go stale. `F9` leaves the player's list.
- A `Reset to defaults` button.
- Focus goes down the list in order; left and right change a slider or size; `Esc` closes.

### Collection
- Same parts as team select: the roster grid (5 across), the model view, the info panel with `Looks` and `Details`. Build
  them once and use them in both.
- The `Weapons` tab belongs to the frozen run: only fix plain faults.

### Pause
- Add `Restart battle` and `Controls`. `Give up` asks "Give up this battle?" with `No` focused.
- Show the squad's portraits and the wave number, so the screen says where you are.
- Gamepad `Menu` button opens and closes pause; `B` closes it.

### Results
- Every result offers `Play again` (or `Retry`), `Change squad` and `Main menu`, in this order, for the fixed golden battle too.
- Show the four heroes with their damage, highest first, not only the top one.
- Keyboard focus starts on the first button; hints at the bottom.

## Shared style sheet

One look for menus and battle. The battle display already uses the Saira font (`content/ui/hud_font.tres`) and dark navy
panels with pale blue borders; the menus use Godot's default font and gold borders. Use **Saira and the navy panels everywhere,
and gold only for "this is selected"**.

All values live in data: colours and times in `content/ui/ui_style.tres` (class `UiStyle`, `game/ui/ui_style.gd`), panel and
button shapes in `content/ui/ui_theme.tres`, the team select's sizes in a new `content/ui/team_select.tres` (a Resource class
like `ResultScreenConfig`). No look number in a new script.

| Colour | Value | Used for |
|---|---|---|
| Back, top and bottom | `#121424` to `#211C33` (today's `bg_top`, `bg_bottom`) | screen background |
| Panel | `#0E121A` at 92 % (the battle display's) | panels, cards, tiles |
| Panel border | `#9ECCF2` at 45 %, 1 px | every panel |
| Selected | `#F5CC73` (today's `accent`), 3 px border | focus, picked, chosen tab |
| Text | `#EDF0FA` | normal text |
| Quiet text | `#9EA6C2` | captions, hints |
| Good, bad | `#73DB94`, `#EB5C52` | results, warnings, give up |

| Text | Size at 1920x1080 |
|---|---|
| Screen title | 40 |
| Hero name in the model view | 56 |
| Headings | 32 |
| Body and buttons | 24 (main buttons 30) |
| Captions and hints | 20, **never smaller** (today there is 14 and 17) |

- **Panels:** corner radius 12, inside padding 16. **Buttons:** radius 8, at least 56 tall (today's values).
- **Spacing:** steps of 4: 8, 12, 16, 24, 32, 48. Screen edge margin 48.
- **Button states:** rest (panel), focus and hover (the same look: scale 1.04, brighter, gold border), pressed (darker),
  selected or toggled (gold border that stays, plus a mark, never colour alone), disabled (40 % and a line saying why).
- **Times** (already in `ui_style.tres`): highlight 0.12 s, screen fade 0.18 s, panel in 0.28 s, list stagger 0.045 s.

## Slices

One helper each, in this order. Every slice: run its tests, `validate_content.gd`, `tools/check_magic_numbers.sh`, the layout
test once it has joined, and look at one picture per changed screen.

| # | Slice | Files | How to check |
|---|---|---|---|
| 1 | **Menus work without a mouse.** Gamepad `A` confirms and `B` goes back everywhere. Team select: focus on open (Start when the saved squad is full), `WASD`, `Space`, `Backspace`, gamepad `Menu` starts, hover sound when the highlight moves by key, squad saved on leave. Build on the scroll area the scaling helper is adding. | `project.godot` (input), `game/main/team_select.gd`, `game/audio/audio_hub.gd` | new tests: confirm and back have a gamepad button (battle still takes one press per action); something has focus on open; four `Space` presses and `Enter` start a battle; `test_menu_screens.gd` |
| 2 | **Plain faults on the other screens.** Options: new controls table without `F9`, slider numbers. Main menu: names, `Developer` heading, quit asks. Pause: give up asks, `Restart battle`. Results: `Change squad` and `Main menu` on the golden battle. | `game/main/options.*`, `main_menu.*`, `pause_menu.gd`, `game/battle/battle.tscn` (pause only), `result_panel.gd`, `battle.gd` | `test_battle_end_screens.gd`, `test_menu_screens.gd`, one picture each |
| 3 | **One look.** Saira and navy panels in the menu theme, no text under 20 px, smallest window 960x540. | `content/ui/ui_theme.tres`, `ui_style.tres`, `game/ui/character_panel.gd`, `game/main/window_fit.gd` | picture of every screen before and after |
| 4 | **Shared parts:** roster grid, hero view (model loaded after a short rest, turnable), short info panel with `Details`. | new `game/ui/roster_grid.gd`, `hero_view.gd`, `hero_info.gd`; `preview_stage.gd` | a test per part; 30 heroes scroll; no hitch list in the log |
| 5 | **New team select** from those parts: layout above, places, target, key hints, sounds. | `game/main/team_select.*`, new `content/ui/team_select.tres` and `game/content_types/team_select_config.gd`, `content_validator.gd` | layout test, pick tests, pictures empty, half, full and at 4:3 |
| 6 | **Looks panel** replaces the old switcher. | `game/ui/look_picker.gd`, `team_select.gd` | `test_hero_looks.gd`; all four Mash looks: preview, wear, cancel, focus back, survive a restart |
| 7 | **Collection** on the shared parts. | `game/gallery/*` | menu tests, pictures |
| 8 | **Elements, class, combat type** on tiles, view and info; filter chips. After the rules in `docs/plans/attributes.md` exist. | `roster_grid.gd`, `hero_info.gd`, `hero_view.gd` | looks right with data and with none |
| 9 | **Main menu picture** (squad leader, explanation box). | `game/main/main_menu.*` | one picture, layout test |

Slices 1 to 3 do not depend on the redesign and can be done first, by different helpers only if their files don't overlap
(1 and 2 are separate; 3 goes after both).

## Only the owner can answer

1. **Which battle should the main menu start?** The battle being polished (two waves and a boss, the "golden battle") can
   only be opened with a launch flag today. The `Start` button plays endless waves. My pick: `Battle` opens team select, and a
   two-way switch over the Start button chooses `Golden battle` (default) or `Endless`. Until you say, nothing changes.
2. **Shirou's future look that changes moves.** A look today never changes moves. My pick: keep it in the looks panel with a
   "changes moves" mark. The other way is to make it a separate hero in the roster.
3. **Back row and support on team select** are frozen systems but already on the screen. My pick: keep them as three small
   optional places. The other way is to hide them until the golden battle is finished.

## Sources

Text read on 26 December 2026. Several sites refused automated reading (the Star Rail wiki, Game8, Siliconera,
Gematsu), so those points rest on search summaries or memory and are marked.
- [Star Rail outfit and cosmetics guide](https://www.icy-veins.com/honkai-star-rail/cosmetics-and-character-customization)
- [Star Rail team setup, four slots and quick setup](https://game8.co/games/Honkai-Star-Rail/archives/410932) (search summary only)
- [Street Fighter 6 costumes and colours](https://www.windowscentral.com/gaming/street-fighter-6-how-to-unlock-costumes-and-colors)
- [Guilty Gear Strive colours on the select screen](https://www.gfinityesports.com/guilty-gear-strive/how-to-unlock-colors-in-guilty-gear-strive)
- [Tekken 8 default looks at character select](https://www.gameskinny.com/tips/tekken-8-how-to-use-alternate-colors/)
- [Smash Ultimate costume buttons](https://twinfinite.net/guides/smash-bros-ultimate-change-outfit-color-character/)
- [Dragon Ball FighterZ team of three and assists](https://www.gematsu.com/2020/02/dragon-ball-fighterz-season-three-to-add-z-assist-select-system) (search summary only)
- [Jump Force team order](https://news.xbox.com/en-us/2019/02/11/jump-force-tips-and-tricks/) (search summary only)
- Pictures: `F:\Projects\gameboy\inbox\ui_references\menus\SOURCES.md`
