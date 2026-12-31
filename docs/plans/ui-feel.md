# Menus that feel like a finished game: the job list for U2 to U7

Made on 30 December 2026 for queue row U1. Ours was compared, picture by picture, with Honkai: Star Rail (counts most) and Naruto
Storm 4. Star Rail's films, pictures and where they came from: `F:\Projects\gameboy\inbox\ui_references\hsr_menus\` (`SOURCES.md`
in it). Ours beside theirs: `F:\Projects\gameboy\reports\morning\2026-12-31\ui_audit\`.

Checked against films of the game on 30 December (second run of U1), after keyboard and gamepad support (U8) was joined.
**The pictures named in each job** are in `/mnt/f/Projects/gameboy/reports/morning/2026-12-31/menus/` (in Windows:
`F:\Projects\gameboy\reports\morning\2026-12-31\menus\`). "menus/x.jpg" below means that folder. A number in the corner of a
sheet of small pictures is the film picture number; 30 of them are one second. The films have no sound.

**The one big difference.** Star Rail's heroes stand in a place: a sky, a floor that catches light, a horizon, a shadow under the
feet. When you choose something the *camera* moves and the lists fade. Our heroes are pictures cut off at the thighs, fading out at the
bottom, floating on a flat colour, and a dark sheet wipes everything away for every screen. Moving faster or adding more stripes doesn't fix that. The
place does, so it comes first.

## How to use this list

- A job says what to build, in which files, with which numbers, and when it is done. Nothing is left to choose. When a number
  looks wrong in a film, change the number, note it in "What changed" at the end, and go on.
- Jobs are in order of how much they add. Do them in that order and stop where the run ends.
- **Every time, size and colour below goes into `content/ui/`** (or `content/presentation/` for the battle), never in a `.gd`
  file. New fields get the names given here. Run `tools/check_magic_numbers.sh` after each `.gd` change.
- Keyboard and gamepad support is joined. Every new thing you can press must work with mouse, keyboard and gamepad. Use
  `UiFx.press_on` for the press movement and `UiNav.keep_focus_row` for rows of choices; don't make second ones.
- Not in this list: the run screens (`game/run_ui/`) and the developer screens (`game/animation_ui/`). They keep today's look;
  check with one still each that U2 didn't break them.
- **Words used:** *ease-out* = starts fast and settles softly. *Fade* = goes from invisible to visible. *Fov* = how wide the
  camera sees, in degrees. *Tint* = the colour a screen leans towards. *Overlay* = a second skin of colour drawn over a model.
  *Frame* = one picture of the running game.

### How to film a screen

`tools/capture/menu_film.gd` plays keys, mouse and gamepad presses and saves the pictures. Its first lines list every option
(`--keys`, `--mouse`, `--click`, `--pad`, `--squad`, `--back`, `--do=<frame>:<win|lose|reward|replace>`). Use only the Linux Godot
(`--squad` overwrites the saved team), give it an empty `XDG_DATA_HOME` folder (a saved run adds a "Continue" entry and shifts
every key), and film a battle only when you must: it takes 7 GB of memory. Run it through `tools/heavy.sh` as
`docs/helper-brief.md` says. Film each change of screen, cut the film into pictures 0.1 s apart, and look at them: that is how the
times below were measured.

---

## U2. The shared look and the changes between screens

This is two runs: jobs 1 to 3 first (they carry everything else), then 4 to 9.

**1. `MenuPlace`: one place behind the menus.** *Theirs:* a starry sky, a bright misty floor, a glowing horizon, a shadow under
each hero, and heroes at different depths. *Ours:* a flat colour with leaning bands.
- New `game/ui/menu_place.gd` (`class_name MenuPlace extends CanvasLayer`, layer -10). One lives on the root window and is reused,
  exactly as `UiWipe.run` does it: `MenuPlace.get_place(tree)`. In it a full-screen `SubViewportContainer` and `SubViewport` with
  its own 3D world and `MSAA_4X`.
- Sky and floor: the shaders `game/battle/backdrop_sky.gdshader` and `backdrop_ground.gdshader`, built the way
  `BackdropPlayer._build` does. Stars 1.0, clouds 0.35, floor grain 0.5, light pool on the floor 5 m wide, behind the hero.
- Colours: sky top `bg_top`, sky middle halfway between top and horizon, horizon = the tint x 0.55, floor (0.02, 0.025, 0.05), far
  floor = the horizon colour, light pool = the tint x 0.45. `set_tint(color)` moves them all in 0.35 s (`tint_time`).
- Light: `PreviewStage`'s two lights, plus a third from behind (rotation -25, 205, 0, strength 0.6, in the tint's colour) so the
  outline of the hero glows. Under each hero a soft dark spot on the floor (a flat square 1.1 x 0.7 m, black 55% in the middle to
  nothing at the edge).
- Four places to stand, in metres (left-right, up, depth): (-1.5, 0, -0.4), (-0.5, 0, 0), (0.5, 0, 0), (1.5, 0, -0.4).
- Camera spots, measured from the place of the hero they look at. All with fov 28:

| Spot | Left-right, height, distance | Looks up | Shows |
|---|---|---|---|
| `menu` | -0.70, 0.55, 4.5 | 5.2 degrees | whole hero, right of the middle |
| `pick` | -0.18, 0.95, 3.3 | 4.0 degrees | from the thighs up |
| `page` | 0.00, 0.55, 4.5 | 5.2 degrees | whole hero in the middle |
| `line_up` | 0.00, 0.60, 6.6 (from the middle of the four) | 4.3 degrees | all four, feet included |

- `go_to(spot, place)` moves the camera in 0.5 s, ease-out (cubic). When nothing is pressed the camera drifts 0.04 m left and
  right, once every 9 s, so no screen is ever a still picture.
- `put(place, model)`, `clear(place)`, `turn(place, degrees)`. A place asked for the hero who already stands there does nothing.
- `rest()` hides it and stops its drawing. The way into a battle calls it, and it lets go of its heroes, so a battle pays nothing
  for it.
- All numbers go into a new `content/ui/menu_place.tres` (`game/content_types/menu_place_config.gd`), checked in
  `tools/validate_content.gd` (times above 0, four places).
- Done when: a still of each spot with Archer, Mash and Jotaro shows sky, horizon, floor and shadow, no head or foot cut off at
  `menu`, `page` and `line_up`, and a battle still starts with no error and no menu hero in memory.
- Picture: `menus/main_menu.jpg`, `menus/team_select.jpg`.

**2. A hero arrives as a figure of light.** *Theirs:* the new hero is a blue-white shape at once, gets their colours in 0.4 s, the
last light is gone at 0.65 s. *Ours:* two half-clear heroes slide over each other, or the stage is empty for a moment.
- `HeroView` gets `place: MenuPlace` and `place_index`. When set, `_build` calls `place.put(...)` instead of making its own
  picture; the loading in the background stays as it is. `_gui_input` and the right stick call `place.turn`.
- In `MenuPlace.put`: draw an overlay (`material_overlay`, unshaded) of (0.75, 0.88, 1.0) over every mesh. The old hero goes to
  full light in 0.06 s and is taken away in the same frame the new one appears, full of light. The new one's light fades in 0.40
  s, ease-out. The shadow stays. Keep a mesh's own overlay and give it back after (weapons use it).
- While the next model still loads, the old hero stays as they are. Never an empty stage.
- With flashes switched off in Options: no light, the old one is swapped for the new one in one frame.
- Done when: a film of five quick changes shows no empty stage, no two heroes at once and no stretched arms in any frame.
- Picture: `menus/hero_change.jpg` (in the Collection, Archer and Gilgamesh are both half there).

**3. Between menus the camera moves and nothing is wiped.** *Theirs:* going from the team to one hero takes 0.6 s: old words out
by 0.2, camera there by 0.2 to 0.4, new list in from 0.4 to 0.6. *Ours:* a dark sheet covers everything for half a second.
- In `UiNav.go`: when both the open screen and the next one are the main menu, team select or Collection, use a new
  `game/ui/ui_drift.gd` instead of `UiWipe`. In this order: the old screen fades out and slides 40 px (0.12 s); the scene is
  changed; wait 2 frames; the new screen calls `go_to` with its spot, and its pieces come in with `UiFx.enter`, first the title
  and the list (from 0.05 s), then the side columns (from 0.20 s), then the key hints (from 0.30 s). All still at 0.75 s. The
  mouse is blocked until the scene is changed. It keeps `UiWipe`'s rule that the newest request wins.
- Going back is the same with the slide the other way, and faster: the camera takes 0.4 s.
- Measure the longest frame while the scene changes (print it in the film). Above 0.10 s for a screen: load that screen's scene
  file once, in the background, as soon as the main menu stands still, and measure again.
- The wipe stays for everything else: battle results, run screens, developer screens.
- Done when: the film of main menu, team select, back, Collection, back shows the same hero standing the whole time while the
  camera moves, and no single-colour frame.
- Picture: `menus/screen_change.jpg` (the striped sheet takes about half a second each way).

**4. Behind a pop-up you see the world, blurred.** *Theirs:* the live scene stays, strongly blurred, under every list and
question. *Ours:* almost black, and the game seems switched off.
- In `game/ui/pop_sheet.gd`: a full-screen `ColorRect` with a new `game/ui/screen_blur.gdshader` that reads the screen
  (`hint_screen_texture`, `filter_linear_mipmap`) at mipmap level 3.5, averages 9 points 6 px apart, and mixes in `bg_top` at 45%.
  Blur and mix grow from 0 in `dialog_open_time`, and go back in `dialog_close_time`.
- The band and the side sheet themselves become 78% see-through navy; the gold lines stay.
- Done when: in stills of Options, "Which battle?", Quit and Pause you can still recognise the hero or the fight behind.
- Picture: `menus/which_battle.jpg`, `menus/options_in_battle.jpg`. Opening Options from Pause also shows the two titles on
  top of each other for a moment: the blur and the 78% sheet must not make that worse.

**5. The sound pass** (left over from `ui-polish.md`). All in `content/audio/audio.tres`, only real game sounds.
- Two-layer confirm: `ui_confirm` gets `layers = [&"ui_confirm_tail"]`; the new entry `ui_confirm_tail` plays
  `Ev_sfx_ui_click_battlePass_lightCone_select_01.ogg` (0.48 s) at -14 dB, bus `UI`, no random pitch.
- Changes of screen: music goes down 6 dB in 0.10 s when the change starts and comes back in 0.6 s when the new screen is in. New
  `AudioHub.dip_music()`, called by `UiDrift` and `UiWipe`; numbers in `audio.tres` beside `duck_db`.
- A quiet hum under the main menu: a real Star Rail ambience, exported with `tools/hsr_audio/resolve_event.py`
  (`docs/plans/real-sounds.md` says how), looped, at -26 dB, only while a menu place is shown. Our own music must stay clearly
  louder. If the pack has no ambience of 5 s or longer, leave the hum out and say so. Add its row to `docs/assets/shared-ui.md`.
- `UiDrift` plays `ui_screen` at its start; going back plays `ui_back` only.
- Done when: a film with sound through all three menus has no two loud clicks on one press, measured (nothing in it above -3 dB),
  and the film is on the morning page for the owner to listen to.
- Picture: none, the films have no sound. Nothing about today's sounds was checked.

**6. Fewer boxes.** *Theirs:* words sit straight on the picture; a panel is a barely visible shade with one thin line. *Ours:*
every group has a frame. In `content/ui/ui_theme.tres` and `ui_theme.gd`: panels lose their borders (`panel_border_width` 0),
their back is navy at 55% on the outer side fading to 0% on the side towards the hero; rows are parted by a 1 px line of white at
12%. **One filled button per screen**, the one that goes on (Start battle, Wear, Resume); every other button is words and an icon
with no box until it is chosen, then the gold bar. Done when: a still of each screen shows no frame except around the chosen
thing, and one filled button at most.
- Picture: `menus/team_select.jpg`, `menus/battle_choose.jpg`.

**7. Key hints as keys.** *Theirs:* bottom right, a small key picture and one word each. *Ours:* a dim sentence (it already changes between keyboard and gamepad words; keep that). Make `KeyHints`
an `HBoxContainer` that reads its text as groups. Three or more spaces part the groups; inside a group two spaces part the pieces,
the last piece is the word and the ones before it are keys ("Q  E  heroes or weapons" = two keys, one word). The two texts in
`main_menu.tscn` use a colon: rewrite them this way. It draws each key in a cap with the battle's numbers (`key_cap_color`,
`key_cap_text_color`, `key_cap_padding` in `battle_hud.tres`), words 20 px, 24 px between pairs. Move the drawing from
`battle_hud.gd` `_key_cap` into `game/ui/key_cap.gd` and let both use it. `show_texts` stays. Done when: stills on every screen,
keyboard and gamepad, no text cut off at 1280x720.
- Picture: `menus/main_menu.jpg`, `menus/team_select.jpg`.

**8. No more hard cuts.** `battle.gd` `_on_change_squad_pressed` and `_on_menu_pressed` jump straight to the next screen: use
`UiNav.go`. (`_continue_run` belongs to the run screens: leave it.) Unpause the game first. Done when: a film of result to team
select and result to main menu shows the wipe on both.
- Picture: `menus/result_to_team_cut.jpg` (one picture the result, the next one team select).

**9. No wasted first picture.** The first pictures of the game show the background, the hero's name and the explaining line
alone; the list and the hero arrive over the next 0.4 s. Build the place and ask for
the leader's model before the main menu's pieces start to come in, and let the first picture fade up from black in 0.35 s. Done
when: the first film frame that isn't black shows sky and floor.
- Picture: `menus/first_pictures.jpg`.

---

## U3. Main menu

**1. Your hero stands in the place.** Take out `MenuBackdrop`, `MenuEmblem` and the `%LeaderSlot` picture; the leader stands in
place 1 at spot `menu`. No saved squad: the first finished hero of the roster (`RosterGrid.is_finished`). The highlighted entry's
colour (`entry_tints`) tints the place. The big faint word stays, at 6% instead of 9%, behind the menu words but over the sky.
Files: `game/main/main_menu.gd`, `.tscn`. Done when: stills of all five entries, hero's feet on the floor, nothing over the face.
- Picture: `menus/main_menu.jpg`.

**2. Choosing "Battle" brings the squad.** *Theirs:* the team stands together before a fight. While the "Which battle?" question
is open the camera goes to `line_up` (0.5 s) and heroes 2, 3 and 4 of the saved squad arrive as figures of light, 0.12 s apart,
each when their model is ready. Cancel: they leave in 0.2 s and the camera goes back. Going on to team select: they simply stay.
Start reading their models when "Battle" is highlighted for 0.3 s. Done when: a film from the menu through the question to team
select shows the same four standing the whole way.
- Picture: `menus/which_battle.jpg`.

**3. "Which battle?" says what each battle is.** *Ours:* a dark band with a gold bar "Golden battle" and the plain words "Endless waves"; nothing says what either is. Two leaning cards side by side, 520 x 300 px,
40 px apart, in the lower half so the squad is seen above: a picture on top (a still of the arena with that battle's boss for the
golden battle, one with three small enemies for endless waves, made with `tools/screenshot.sh`, saved as
`assets/ui/battle_golden.png` and `battle_endless.png`), the name in 34 px, one line in 22 px ("Two waves, then the Flame Reaver."
and "Waves without end. How far do you get?" with the best result under it). Chosen: gold frame, picture brighter (x 1.15) and 4%
bigger in 0.12 s. The other: 55% dark. In at 0.05 and 0.10 s, sliding up 60 px in 0.28 s. Files: `game/ui/choice_box.gd` (an
optional picture and line for each choice; other callers stay as they are), `main_menu.gd`. Done when: stills of both chosen, and
mouse, keyboard and gamepad all work.
- Picture: `menus/which_battle.jpg`.

**4. The hero is alive.** *Theirs:* the hero looks at you and raises a phone. After 6 s without a press, and then every 14 s, the
leader plays one clip once and goes back to idle with a 0.3 s blend: their victory clip, or nothing when they have none. It stops
at once when a press moves the camera. Done when: a 12 s film shows it for Archer and Mash with no jump at either end.
- Picture: `menus/main_menu.jpg` (the hero only breathes).

**5. Calm the words.** Name and element of the leader: bottom right above the hints, name 40 px, element icon left of it, no
longer under the legs. The line that explains the entry stands directly under the list instead of in its own strip in the corner.
"Animations" and "Rehearsal" move to the bottom left, 20 px and dim, so developer things don't look like part of the game. Done
when: one still with developer mode on and one with it off.
- Picture: `menus/main_menu.jpg`.

---

## U4. Team select

**1. The finished squad stands together.** *Theirs:* four heroes in one place, names on the ground beside them. *Ours:* four small
rectangles; you never see your team together. The screen gets two views:
- **Pick view** (today's screen): camera at `pick` on the place being filled. The hero you highlight stands there.
- **Line-up view**: opens when the squad is full, 0.25 s after the last pick, and at once when you come in with a full saved
  squad. Roster, filters and info panel fade out in 0.15 s, the camera goes to `line_up`, all four stand there. Under each: number
  and name (28 px) and element icon. Bottom right the one filled button "Start battle", focused. Bottom left "Battle: golden" and
  the back row and support places as they are.
- From line-up, left and right choose a hero (gold line under the feet, 0.1 s). Enter, A or a click on a hero goes back to the
  pick view on that place: camera 0.5 s, roster in from 0.25 s. Escape or B goes to the main menu.
- In the pick view an empty place is a thin circle on the floor, 0.9 m wide, with a plus.
- Files: `game/main/team_select.gd`, `.tscn`, new `game/main/squad_line_up.gd` for the names and the choosing. `team_select.gd` is
  already long: put new things in the new file. Existing tests that press the start button or a tile must still pass; change a
  test only where the full squad now opens the line-up, and say which.
- Done when: a film picks four heroes, sees them together, swaps the second one, and starts, first with keys, then with the
  gamepad, then with the mouse.
- The chosen "Start battle" must not look like the unchosen one: a 4 px white frame and 4% bigger (today it is a yellow box
  either way, and the highlight on it is hard to see).
- Picture: `menus/team_select.jpg`.

**2. Unfinished heroes leave the shop window.** Eleven of the 25 tiles are grey dummies or a letter on a colour (Sonic too): the strongest
"student project" sign on the whole screen. Show only heroes for whom `RosterGrid.is_finished` is true; developer mode
(`AnimationMapStore.developer_mode()`) still shows all. A saved squad that holds a hidden hero keeps working. The filter in
`RosterGrid.set_heroes`' caller, not in the grid, because the Collection and the tests use the grid too. Fourteen heroes in 5
columns make three rows. Done when: a still with developer mode off has no dummy and no letter.
- Picture: `menus/team_select.jpg`.

**3. The roster arrives once.** The tiles still pop in after the change of screen. With the new change they come in together: the
whole grid slides 40 px and fades in 0.25 s (`pop_total` 0). *Theirs* does the same: the list is one piece. Done when: no tile
moves by itself in the film.
- Picture: `menus/screen_change.jpg` (pictures 134 to 138).

**4. Picking feels like something.** On a pick: `ui_confirm`, the hero's battle line (it exists), the hero flashes in light (job 2
of U2, 0.25 s) and plays their battle-ready clip once, and their number stamps onto the tile (from 1.6 times its size to normal in
0.12 s). Removing: the figure turns to light and is gone in 0.15 s, with `ui_denied`. Done when: film of pick and remove with
sound.
- Picture: `menus/team_select.jpg`.

**5. Quieter filters.** About 20 tiny icons in one row become one button "Filter" (a small button where the icons are now, reached
by moving up from the top row as today, and with the key `T`; every gamepad button is taken already) that opens a small sheet
under it with two labelled rows, Element and Class, icons 44 px. The chosen filter stands beside the button as an icon with an x.
Files: `game/ui/filter_chips.gd` (Collection uses it too). Done when: works with all three devices on both screens.
- Picture: `menus/team_select.jpg`.

**6. Leaving the screen for the fight.** The team banner's four strips: heroes without a big picture (Mash, Jotaro, Kenshiro,
Kiana) are blurry. Take their picture from the menu place instead: one still per hero at spot `pick`, 1024 px high, saved as an
asset with `tools/make_icons.gd`'s way of working, and their face boxes in `content/ui/team_banner.tres`. Done when: a still with
these four has four sharp faces.
- Picture: not filmed today; this job rests on the first run's reading of the code and pictures. Check it before building.

---

## U5. Collection

**1. A hero's page is the hero.** *Theirs:* whole body in the middle of the place, six words with icons on the left, facts on the
right, no boxes. *Ours:* the team select layout again: the grid, a big hero who spills over the
filter row (Alice), and a tall panel of numbers. Two steps instead:
- **Shelf**: the grid (finished heroes only, like U4 job 2; 5 columns) on the left, the hero at spot `pick`, name in 56 px and
  class and element under it on the right. Nothing else.
- **Page** (Enter, A, or a click on the hero): the grid leaves in 0.15 s, the camera goes to `page`. Left, a list of four:
  Overview, Moves, Looks, Weapon (30 px words with an icon, chosen in gold with a thin line under it, no bar). Top: a row of small
  round portraits, the current one in a gold ring; Q and E, or LB and RB, go to the next hero. Right: the chosen part, 480 px
  wide, no box.
- Files: `game/gallery/gallery.gd`, `.tscn`, new `game/gallery/hero_page.gd`; the texts come from `game/ui/hero_info.gd`, split by
  part. The Weapons tab of today becomes a second shelf, as it is.
- Done when: stills of all four parts for Archer and Mash, and nothing overlaps the hero's body.
- Picture: `menus/collection.jpg`.

**2. Hero first, words after.** *Theirs:* the hero is there at 0.3 s, the columns by 0.5 s. When the page opens: camera 0 to 0.5
s, list from 0.15 s, right column from 0.30 s, each fading in 0.2 s and sliding 24 px. Changing hero: words out in 0.10 s, figure
of light, new words from 0.20 s. Changing part: old out in 0.13 s, new in by 0.27 s. Done when: the times in the film are within 2
frames.
- Picture: `menus/hero_change.jpg`.

**3. Each part has its own view.** Overview: `page`. Moves: the camera goes 0.5 m to the left, so the hero stands right of the
middle, and the hero plays the highlighted move's body clip once when it has been highlighted for 0.4 s (`play_clip` exists; no
effects). Looks: `pick`, turned 20 degrees. Weapon: 1.6 m from the right hand. Files: two more spots in `menu_place.tres`. Done
when: a film goes through all four parts for Archer without the hero leaving the picture.
- Picture: `menus/collection.jpg`. The Details page, Looks and Weapons were not filmed today.

**4. Moves are easy to read.** One move at a time: the list of moves as icon and name; the chosen one opens under it with energy
and skill-point cost as icons and its text at 24 px, 420 px wide. Numbers in the text in gold. Done when: Archer's longest text
fits without scrolling at 1920x1080.
- Picture: `menus/collection.jpg` (the move names today).

**5. Small mends.** The "Weapons" tab and the "All" filter button lie on top of each other at 1280x720: give each its own
room (`game/gallery/gallery.tscn`). The `F looks` hint shows only for heroes with more than one look. The faint name behind the hero is gone on
the page (the name is on the right). Done when: stills of a hero with one look and one with four.
- Picture: `menus/collection.jpg` (top middle). Done when also: a still at 1280x720 shows the whole word "Weapons".

---

## U6. Options and pause

**1. Pause shows the fight and your squad.** *Theirs:* the battle display leaves, the world is blurred behind the menu. *Ours:* the
turn list already leaves, but hero cards, move buttons, key strip, wave sign and target plate stay, half dark. On pause: `hide_hud()` with a 0.12 s fade and the blur of U2 job 4;
on resume it comes back in 0.15 s. Right of the menu, top to bottom: "Wave 1 of 2" (44 px, from `WaveBanner.wave_words`; nothing
when empty), then the four heroes in a row: portrait 150 px, name 24 px, HP bar and number, the fallen ones grey. They enter from
the right, 0.04 s apart, 60 px, from 0.10 s. Files: `game/main/pause_menu.gd`, new `game/main/pause_squad.gd`, `battle.gd` only in
`_open_pause` and `_close_pause`. Done when: stills early, with one hero fallen, and film of open and close.
- Picture: `menus/pause.jpg`.

**2. The music steps back.** Opening pause: `set_ducked(true)` and the music as if through a wall (the hub has a muffled bus);
resuming undoes both in 0.4 s. Battle sounds and voices stop and go on where they were. Done when: a film with sound, measured:
music at least 8 dB lower while paused.
- Picture: `menus/pause.jpg`; sound not checked.

**3. Options gets tabs.** *Theirs:* one subject at a time, icon tabs on top, wide calm rows. *Ours:* settings in a left column, the
table of controls in a right column, small text, and it opens with "Close" chosen, at the bottom. Four tabs: Picture, Sound, Comfort, Controls (the existing `ControlsTable`). The first setting is chosen on opening. Q and E, LB and RB, or a click change them (old out 0.08 s, new in 0.17
s, 24 px slide in the direction you go). Tabs 28 px, chosen in gold with a line under it that travels in 0.12 s. Rows: 1100 px
wide, 64 px high, name left at 26 px, value right, a 1 px line between, the gold bar on the chosen row. Under the rows one line
explains the chosen setting (22 px). It opens on the tab used last in this session. Files: `game/main/options.gd`, `.tscn`; texts
in `game/content_types/options_config.gd`'s resource. Done when: stills of each tab, everything works with all three devices,
Reset and Close included.
- Picture: `menus/options_in_battle.jpg`.

**4. A setting answers.** Sliders play `ui_tick` at the new volume while they move; the value counts with them. Switches slide in
0.12 s. "Sharper picture" and window size change at once behind the blur. Done when: film with sound.
- Picture: `menus/options_in_battle.jpg`; sound not checked.

**5. Questions look like the rest.** "Quit the game?" and "Give up?": title 40 px, one line that says what happens ("Your squad is
saved."), the safe answer chosen, both answers side by side, 320 px wide, 60 px apart. Files: `choice_box.gd`, `pause_menu.gd`.
Done when: stills of both.
- Picture: `menus/questions_older_picture.jpg` (from the first run; no film today reached these two questions).

---

## U7. Battle display, wave plates, win and defeat

**1. Winning is a moment of its own.** *Theirs, from the last hit:* the enemy turns to sparks; small "Battle over" 1 s; dark for
0.6 s; then the big gold words shrink from twice their size in 0.25 s with a streak of light, hold 0.45 s, move up in 0.3 s; the
rows come after. *Ours:* the letters of VICTORY drop in
one by one (0.27 s) over a sheet that is already there, the row follows about 0.4 s later, its number counts up and the buttons
are in by 0.45 s. There is no moment where the word stands alone. Keep our victory camera and poses
(`_victory_moment`), and stage the result (`game/battle/result_panel.gd`, `_show_at`; numbers in `ui_style.tres`):

| Seconds after the panel opens | What happens |
|---|---|
| 0.00 | VICTORY alone in the middle of the screen, twice its size, shrinking to normal by 0.22, ease-out. A white line of light, 6 px high, shoots across the screen behind it and is gone at 0.45 |
| 0.22 to 0.65 | it stands still |
| 0.65 to 0.95 | it moves to its place on the sheet while the sheet comes in |
| from 0.85 | the rows, 0.06 s apart; the numbers count up as today |
| from 1.25 | the buttons; the first press before that shows everything at once, as today |

Done when: film, and the word never covers a hero's face at its rest place.
- Picture: `menus/win_arrives.jpg`.

**2. Losing feels different.** *Ours:* the same picture with another word. Before the panel: 0.8 s in which the colours drain
(`LightingDirector.set_grey` from 0 to 0.75), the music goes down with `silence_music(0.8)`, the camera moves back 0.6 m, the
display fades in 0.2 s. DEFEAT comes with no streak and no gold: normal size, fading in over 0.5 s, letters in cool grey (0.72,
0.76, 0.84). Restart puts grey back to 0. Giving up from pause skips the 0.8 s. Files: `battle.gd` (new `_defeat_moment`, beside
`_victory_moment`), `result_panel.gd`. Done when: film; and after Restart the colours are normal.
- Picture: `menus/defeat_older_picture.jpg` (from the first run: today's forced defeat came out with other questions on top).

**3. The result honours all four.** All four heroes, highest damage first: portrait 84 px, name, damage counting up, and a bar as
long as their share of the best one. The best has the gold line and "Most damage". The fallen are grey. Today's single large row
goes. Files: `result_panel.gd` `_add_hero`, `content/presentation/result_screen.tres`. Done when: stills with four living and with
one fallen, and no name cut off.
- Picture: `menus/win_arrives.jpg`.

**4. The display gets out of the way.** *Theirs:* when a move starts, all buttons and cards you can't use leave in 0.15 to 0.3 s
and the hero has the picture; they are back 0.2 s before the next choice. *Ours:* the move buttons and key hints
already leave; hero cards, turn list and wave sign stay over the action. While a move plays: the wave sign fades out, the hero cards go 60 px down and to 35%, the turn list 40
px left and to 35%; the move buttons keep leaving as they do today; all back in 0.18 s when the next hero can choose, or when an ultimate is ready to be pressed. An ultimate
hides them fully. Files: `game/battle/battle_hud.gd` (one new method `set_quiet(level)`), numbers in `battle_hud.tres`. The
ultimates of heroes stay clickable: at 35% they still answer. Done when: film of a basic, a heavy and an ultimate.
- Picture: `menus/battle_move.jpg`.

**5. One place for the boss's health.** The boss bar on top and the plate at the right show the same thing. When the target has
the boss bar, the plate shows only weaknesses and status, no name, no number (`target_plate.gd` already has `no_hp`). The numbers
on the boss bar 24 px instead of the smallest size. Done when: stills with the boss and with a small enemy as target.
- Picture: `menus/battle_choose.jpg` (a small enemy; the boss and wave 2 were not filmed).

**6. Move names on one line.** `action_name_width` 150 to 190; a name that still doesn't fit goes down to
`action_font_size_small`, then onto a second line, never a third. Done when: stills of all heroes' buttons, none with three lines.
- Picture: `menus/battle_choose.jpg` ("Field Test: Prototype B" and "Oops, Too Much Powder" take two lines).

**7. Words don't sit on faces.** Damage numbers and words such as "Shield" overlap faces and panels in Mash's and Madara's moves.
Numbers start 0.25 m above the head bone; when the place on screen is inside the face box (the head bone, 0.28 m around it) they
go to the side with more room. Words of the same moment stack 40 px apart. In a close-up camera (head larger than a quarter of the
screen height) numbers and the move's name are hidden. They stay 24 px away from cards, plate and turn list. Files:
`game/battle/number_spread.gd` (it picks the free spot; give it these forbidden boxes), `following_number.gd`, `effects_player.gd`
where they are made, numbers in `content/presentation/number_look.tres`. Done when: films of Mash's heavy and ultimate and
Madara's basic with none over a face.
- Picture: `menus/battle_move.jpg` (words over the enemy; Mash's and Madara's faces were not filmed today).

**8. The wave plate says something.** *Ours:* a small "Wave 1 of 2" in the middle, just above the heroes' heads, for about 1.5 s; the sound is said to come
too early (not checked). Keep the plate but at 14% of the height instead of about 22%, add a second line in 22 px (how many enemies, or the boss's name in gold
on the last wave), and let its sound land with it: `banner_sound = &"wave_start"` in `content/presentation/transitions.tres`, and
`_start_wave` in `battle.gd` plays `wave_start` itself only when `WaveBanner.title` is empty (today it plays up to a second before
the plate). Done when: film of both waves, no head behind the plate.
- Picture: `menus/wave_plate.jpg`.

**9. The two old questions get the look.** "Who steps in?" and "Wave cleared: pick a reward" are plain boxes on a dimmed
screen; the chosen one only has a thin blue-green edge. Both become a
`PopSheet` band with cards: 300 x 200 px, 28 px apart, title 26 px, text 20 px; for heroes the portrait and an HP bar, for rewards
the icon of what they change. In one after another, 0.05 s apart, 60 px from below, 0.28 s. Chosen like U3 job 3. Take them out of
`battle.gd` into `game/battle/battle_choice.gd`; numbers in `ui_style.tres`. Same functions called when chosen
(`_answer_replacement`, the reward's own). Done when: stills and film with all three devices; the tests for both still pass.
- Picture: `menus/two_questions.jpg` (the reward cards; the second title on top comes from forcing both questions in one film.
  The "Who steps in?" buttons were not filmed).

**10. The battle speaks gamepad.** With a gamepad in use, the key strip at the bottom, the letters on the move buttons and the
numbers on the hero cards still show the keyboard. They change to the gamepad's names (the table in Options, Controls) on the last
device used, the way `KeyHints` does in the menus. Files: `game/battle/battle_hud.gd`, texts and numbers in `battle_hud.tres`.
Done when: stills of the same turn after a key press and after a gamepad press.
- Picture: `menus/battle_choose.jpg` (keyboard names; the gamepad case comes from the note left with the gamepad work and was not
  filmed).

---

## The five that add most

1. The place behind the menus, with the hero standing in it (U2 jobs 1 and 2).
2. The camera moves between menus and nothing is wiped away (U2 job 3).
3. The squad standing together, from "Battle" to the start (U3 job 2, U4 job 1).
4. Unfinished heroes out of sight (U4 job 2): a small change, and the dummies are the most visible fault on team select.
5. Winning and losing as moments of their own (U7 jobs 1 and 2).

## What changed while building

(Each run adds a line: which number, from what to what, and why.)

- U1 run 2 (30 December): checked against films. Fixed: the wave sign is above the heads, not over them; move buttons already
  hide during moves; the result does not arrive all at once; "Which battle?" is not two empty boxes; Options opens on "Close".
  Added U7 job 10 (gamepad names in battle). "Unfinished heroes out of sight" joins the top five; the hero's page leaves it.
- U2 run 1 (30 December): the light pool's radius is 2.5 m (`pool_metres`), for the 5 m width the spec asks for. The change
  between menu screens got its own small times in `content/ui/ui_style.tres` (group "Drift"): 0.12 s out, 0.012 s between
  pieces, 0.30 s for a piece to come in, so all is still by 0.75 s.
- U2 run 2 (30 December), jobs 4 to 9. The small faults run 1 left are fixed: smaller, calmer stars; the big name is now part of
  the 3D place, so it stands behind the hero; the horizon fades into the sky; the team select spot moved to (-0.29, 0.5, 5.3) so the
  whole hero is free of the squad row; heroes with no portrait get their element's colour.
  Job 4 done (the dim sheet is replaced by blur; blur numbers in `ui_style.tres`, group "Blur").
  Job 5 partly: two-layer confirm and the music dip are in; the quiet hum under the main menu was not tried, and no film with
  sound was made or measured (the menu film tool records pictures only).
  Job 6 partly: the leaning buttons have no box (plain buttons and panels keep their frames), the information panel fades towards the hero, and only Start battle and Wear
  are filled. Left out: the 1 px lines between rows, and icons on the plain buttons.
  Job 7 done. Not checked at 1280x720 (the capture came out 1848x1040). Job 8 is coded (the result screen now leaves a battle
  through the same change as other screens) but not proven on film: the test film stayed on the team banner before the battle
  and never reached the result screen. Job 9 done (the picture fades up from black).
- U6 run 1 (30 December), jobs 1 to 5. The numbers live in `content/options/options.tres` (not in `content/ui/`), because
  `ui_style.gd` was being changed by another run. Differences: "Reset to defaults" and "Close" stand side by side under the
  rows; the list of controls uses 20 px words so the tab fits; on that tab, which has no setting, "Close" is chosen. The
  thin lines and small pictures the queue asked for are on the pause rows, the Options rows and the tabs (drawn by
  `game/main/menu_glyph.gd`). A question gets its explaining line and side-by-side answers only when its text is listed in
  `question_lines` in `options.tres`; "Abandon the saved run?" is listed too. The pause muffling is a filter on the music
  itself (the muffled bus would follow the effects slider); its return time is `pause_release` in `audio.tres`. The music was
  measured, not filmed with sound.
  Still to be looked at: stills of the four options tabs and both questions, and closing pause (run 1 ran out of turns; `tools/capture/pause_film.gd`). Measured in a run without a window: music -30.4 dB before pause, -43.6 dB paused, -30.5 dB after.
- U6 last look (31 December): the four Options tabs, both questions, pause and its closing looked at 1280x720, nothing
  broken. Options opens on the first setting (Close only on the Controls tab, which has none), and rows have their thin
  lines and pictures. The 1920x1080 film ran over its 600 second limit twice on a busy machine, so that size is not looked at.
- U7 run 1 (30 December), jobs 1, 2, 3 and 9. Job 1: the word crosses the middle with a white line, then the sheet, rows from
  0.85 s, buttons from 1.25 s. Job 2: 0.8 s of grey (`LightingDirector.set_grey`), quiet music and a camera 0.6 m further back
  (`CameraDirector.stand_back`, new). Job 3: the rows under the word got lower (42 px) so four heroes of 84 px fit in 1080.
  Job 9: the cards are cut square (not leaning), with the status pictures as reward icons; Rest and max HP share one picture.
- U5 run 1 (30 December): the Collection is a shelf (grid, hero, name) and a hero's page with four parts and round portraits.
  The looks panel is no longer used here: F or Y opens the page's Looks part. New numbers: `content/ui/collection.tres`, two camera
  spots (`moves`, `weapon`). The weapon view looks a little down at the hand, so no view is from below. The Weapon view stands 3.3 m from the hand, not 1.6 m (closer framed only the hips and chest), and a hero with no signature weapon is not zoomed at all.
- U7 jobs 4, 5, 6 and 10 (30 December):
  Job 4: `set_quiet` in `battle_hud.gd`. The cards stay at 35% while a move plays even when an ultimate is ready; they
  come back when the next hero can choose or an ultimate is being aimed.
  Job 5: with the boss as target the right plate shows only weaknesses and statuses and is only as wide as they are. The
  boss bar is 30 px tall with 24 px numbers.
  Job 6: the move buttons stand 190 px apart (was 156) so two long names don't run into each other.
  Job 10: the names follow the last key, mouse button or gamepad press; the strip drops its mouse column on a gamepad.
  Also: Mash's splash carries `has_title`, and the hero-name bar stays away while such a card shows.
- U3 run 1 (30 December), jobs 1 to 5. The `line_up` camera spot changed from height 0.6 m, 6.6 m away, tilt 4.3 to
  0.95 m, 7.1 m, tilt -3.7, and "Which battle?" moved to the top of the screen, because the cards covered the squad's legs
  and the words sat over them. The camera is still at hip height, not low. The idle movement uses each skin's own victory
  clip. The quiet hum was skipped: there is no real game sound for it in `assets/`. The change from main menu to team
  select took at most 0.108 s on a calm film (0.856 s on one made while the machine was loaded); the limit is 0.10 s.
  Team select shows only the highlighted hero, so the other three squad heroes stay standing behind its panels (U4).
- U4 run 1 (30 December), jobs 1 to 4, not yet looked at in any picture; job 6 only in part (no stills yet for Jotaro,
  Kenshiro, Kiana; Mash's face box is a guess). `hero_place` changed from 1 to 0, so the squad stands 1, 2, 3, 4 from left
  to right with the main menu's leader first. Heroes without a "ready" clip only flash when picked. The roster comes in
  with the screen change's own numbers (`enter_slide`, 150 px), not 40 px. The team banner gives up waiting after 8 s
  (`wait_limit`). Mash's victory clip moves exactly like her idle (same bone positions), so the main menu shows no change;
  it needs a new movement, which the owner has to approve.
- U4 run 2 (31 December): focus walk goes through the line-up and passes; Mash plays her victory clip when picked; a saved
  hero with no body takes no place when developer mode is off. Still nobody has seen the screen: the films, the banner
  pictures (`tools/make_icons.gd --banner`) and a last content check gave no output before their time limits (600 s for the
  banner pictures, 140 s for the content check), cause not found.
- U7c (31 December), jobs 7 and 8 and the leftovers. Numbers start 0.25 m above the head bone and keep off every face (0.28 m
  round that bone), the target plate (24 px) and the tags over the fighters; with a head box over a quarter of the screen high
  there are no numbers and no move name (`content/presentation/number_look.tres`). The wave sign sits at 14% of the height with
  a second line (enemy count, or the boss's name in gold), sounds when it appears, and is taken away when the result opens.
  While the buttons show, the subtitle is 760 px wide and ends at x 1180, left of Swap. Move names stay at 184 px
  (at 170 the name of Madara's heavy was cut). "One enemy | 2 hits" has a dark plate. Blood drips are 8 cm dark red drops (`vfx.tres`, `bleed_drop_*`).
