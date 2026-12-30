# Menus that feel like a finished game

> **Read this first**
> 1. In the polished games every press is answered within 2 frames (1/30 s), and then something big reacts a moment later: the character, the light, the lettering. Ours changes one button colour and nothing else.
> 2. One look for the whole game: a calm night sky with gold (the Star Rail side) cut by fast slanted shapes (the fighting-game side). Everything slanted leans by the same angle.
> 3. Slice 1 is the main menu plus the shared pieces (screen wipe, travelling highlight, living background, big lettering, sounds). Slices 2 to 7 put the same pieces on the other screens.

Words used here:
- **Highlight**: the mark on the entry that Enter would press now.
- **Wipe**: a shape that sweeps across the screen and hides the change from one screen to the next.
- **Focus**: Godot's word for which button the keyboard or gamepad is on.
- **Tween**: a value that slides from A to B over a set time instead of jumping.
- **Shader**: a small program that paints a surface on the graphics card; it can move without costing much.

Written 27 December 2026. The clips are in `inbox/ui_references/menu_clips/` with `SOURCES.md` (in the main
project folder). They were measured frame by frame, at 60 frames a second unless a line says otherwise.
Good Naruto Storm 4 footage could not be downloaded, so its successor by the same studio, Naruto Storm
Connections, stands in for it.

## What the real menus do

### Guilty Gear Strive (main menu)
| Moment | Time after the press |
|---|---|
| The highlight is on the next entry, and the line of explanation has changed | 1 to 2 frames (about 33 ms) |
| The big character picture starts to dim | about 33 ms |
| The old picture is gone | about 130 ms |
| The new picture is in, with a small slide | 250 to 300 ms |
| Everything is still | 350 to 400 ms, sometimes 220 |

Behind it stripes and chains never stop moving. Bands are slanted and red, light is teal and magenta.

### Street Fighter 6 (main menu)
- Coming in: background first (130 ms), a round wipe (130 to 330 ms), then the words, then the title lights up
  letter by letter (270 to 600 ms). All done in about 930 ms.
- Highlight: 170 to 330 ms. The chosen word grows and the walls change colour with the mode.

### Persona 5 Royal
- The slanted highlight box jumps at once. The camera then swings to another figure in 380 to 470 ms.
- Sounds are layered: the first comes 5 to 110 ms after the move, the tail lasts to about 490 ms.

### Honkai: Star Rail
- A pop-up: the whole screen darkens in the first frame, a dark band opens from the middle to full height
  (170 to 250 ms), then emblem, title (200 to 300 ms), text (400 ms), a line along the edges (450 to 550 ms).
  Closing takes about 350 ms.
- One page to another: the page dims to a dark card, then the new page appears in layers, the list first.
  About 350 ms out and 420 ms in.
- The phone menu (25 frames a second clip): the camera turns to a character shown from the waist up, very large.
- Changing character: 120 to 240 ms.

### Naruto Storm Connections
- A huge living character scene for each mode, brush lettering, a strip of paper with the explanation.
- Changing mode takes 0.6 to 1.6 s with a white fade. It is pretty but too slow; we don't copy the time.

### Sound
Wherever sound could be told apart from the music, every move of the highlight and every confirm had one. In Strive and
Street Fighter 6 the music hid them, so no times are given.

## What ours did before slice 1

| | Real games | Ours |
|---|---|---|
| Screen change | A shape with a colour and a sound | A plain fade to black, 0.18 s + 0.05 + 0.18, silent |
| Highlight | One mark that travels, then a big second reaction | Each button has its own box that turns on and off |
| Sound on keys and gamepad | Always | None (only the mouse had one) |
| Background | Always moving, colour follows the choice | Still gradient with a few dots |
| Character | Half the screen, cropped, close | Whole body, small, in a box |
| Lettering | Very large, heavy, slanted | One plain weight, small |

## The look, and why this one

**Night sky and gold, cut on a slant.**
- We already have the calm half: dark blue, gold, Star Rail characters. Going all the way to Strive's red metal
  would fight with the characters and the battle display, which follows Star Rail.
- Star Rail alone is quiet, though. What makes a menu feel quick is the fighting games' slanted, sharp movement.
- It is cheap: slanted flat shapes, one font we already own (Saira, which has heavy and narrow versions built
  in) and one shader. No painted art is needed, so nothing is copied.

Rules every screen follows:
1. **First answer within 2 frames**: highlight and sound. **Second answer within 0.3 s**: colour, big word, character.
2. **Never wait for a picture.** Presses count while things still move. A screen change blocks the mouse only while
   the screen is covered.
3. **One angle.** Highlight, wipe, background bands and big lettering all use the lean set in `UiStyle`.
4. **Gold means "this one".** Nothing else on a menu is solid gold.
5. **Things enter in order**: background, title, list, character. All still within 0.7 s.
6. Times, colours and sizes are in `content/ui/ui_style.tres`, never in a script.

## Shared pieces (built in slice 1)

| Piece | File | What it does |
|---|---|---|
| Wipe | `game/ui/ui_wipe.gd`, used by `UiNav.go` | Slanted dark band with a gold front edge covers the screen, the screen changes, the band leaves |
| Highlight | `game/ui/ui_highlight.gd` | One gold bar that travels to the focused entry of a list |
| Background | `game/ui/menu_backdrop.gd` + `.gdshader` | Moving slanted light; `set_tint(colour)` follows the choice |
| Big word | `game/ui/ghost_word.gd` | Huge faint lettering behind the character |
| Mouse and keys | `UiFx.focus_on_hover()` | Moving the pointer onto an entry highlights it; a resting pointer does not |
| Entrances | `UiFx.enter()` in `game/ui/ui_fx.gd` | Slides a list or a panel in, piece by piece, without moving its click area |
| Sounds | `game/ui/ui_sounds.gd` + `ui_*` lines in `content/audio/audio.tres` | A tick for every move by key or gamepad, a whoosh for a wipe |
| Lettering | `content/ui/display_font.tres` | Heavy, narrow, slanted Saira for titles and lists |

## Build slices

Each is one helper of at most 60 turns. Every slice also ends with: `test_screen_layout.gd` and
`test_menu_controls.gd` pass, the content check passes, and a before and after film of that screen.

**Slice 1: main menu and the shared pieces.** Files: the table above, `game/main/main_menu.*`, `content/ui/`.
Done when: every key press moves the bar and makes a sound, the background and big word follow, the character fills
the right half, and every screen reached from the menu opens through the wipe. Built with it: the question box
(`game/ui/choice_box.gd`) opens as a band from the middle.

**Slice 2: team select. Built 28 December.** Left over: a heavy hero (Gintoki, Jotaro) takes longer than 0.24 s to
arrive (the old one stands there meanwhile). The slow frame on the pick that fills the squad is repaired: that press
read three new sound files from disk while the picture waited. `AudioHub.warm()` now reads them in the background
beforehand (62 ms of work in that frame became 23 ms). Files: `game/main/team_select.*`, `game/ui/hero_view.gd`, `content/ui/team_select.tres`.
Use the highlight for the hero grid (a slanted gold frame that travels), tint the background with the hero's element,
put the hero's name behind the model as the big word, crop the model at the thighs, and swap heroes in 0.12 to 0.24 s with
a small slide (Star Rail's time). Today a big flat head picture shows for a moment before the 3D model appears when the hero
changes: hide it the way `hero_view.gd` `_show_standin` already does for the main menu. Replace every
`mouse_entered.connect(grab_focus)` (`game/main/squad_place.gd`, `game/ui/roster_grid.gd`, `filter_chips.gd`) with
`UiFx.focus_on_hover(button)`, so a pointer that only rests there can't steal the highlight. Done when: `tests/integration/test_team_select*.gd` pass, and holding a
direction key runs through the grid without the model making it stutter.

Shot table for slice 2 (made from the films of 27 December, before building; the real games are the notes at the top of this page):

| Moment | The real games | Ours before | Ours after |
|---|---|---|---|
| Arriving | The wipe leaves on a screen that is already there; its parts land one after another | The wipe leaves on plain dark for about 0.2 s, then everything fades up | Background and title stand there when the wipe leaves; grid, hero, panel and places slide in, still within 0.7 s |
| One step in the grid | One mark jumps to the next hero in the same frame, with a tick | Corner brackets switch off here and on there | One leaning gold frame travels: its front edge leads, its back edge follows, 0.1 s |
| The hero changes | The old one leaves while the new one slides in, 0.12 to 0.24 s, never a gap | Old hero gone at once, a flat head picture, then a small model | The old hero stays until the new one is built, then they swap with a short slide |
| Hero at rest | Head to thigh, the biggest thing on the screen, name huge behind | Whole body, a fifth of the screen high | Head to thigh, most of the height, name as the big faint word, background in the hero's element colour |
| Running through the grid | The mark never waits for a character | Each model costs a stop of 0.1 to 0.4 s | No model is built while the mark is running |
| Hero picked | The place answers with a hit of light | The portrait pops in | The same, and the frame on the tile flashes outward |

**Slice 3: pop-ups, options and pause. Built 28 December.** New shared piece: `game/ui/pop_sheet.gd`, the dark leaning
band or side sheet every pop-up stands on. Files: `game/main/options.*`,
`game/main/pause_menu.*`, `game/ui/look_picker.gd`. They open the way the question box does since slice 1; options rows use the travelling
highlight; a slider gives a tick for each step; pause slides in from the left over a darkened battle. Done when: opening and
closing have their own sounds, answers still work in the first frame (`test_menu_controls.gd` checks this), and
the tuning panel and battle display look unchanged.

Shot table for slice 3 (Star Rail's times: dark in the first frame, band open in 0.17 to 0.25 s, words by 0.4 s):

| Moment | The real games | Ours before | Ours after |
|---|---|---|---|
| A pop-up opens | The screen behind goes dark at once, a band opens from its middle | Options: a bordered box fades up on nearly black. Pause: a grey box in the middle | Options and questions: a leaning band opens in 0.2 s with a whoosh. Pause: a leaning dark sheet comes from the left, the battle in sight beside it |
| At rest | Few lines, big title, the choice is the only bright thing | Every button in its own box, small centred title | Big slanted title at the left, entries without boxes, one gold bar with dark lettering |
| One step in the list | One mark jumps on in the same frame, with a tick | One frame goes off, the next one on | The gold bar travels (0.1 s), over whole rows in the options, sliders included |
| A slider moves | A tick for each step | Silent | A tick for each step, dark knob on the gold bar |
| It closes | Shuts in about 0.35 s, the screen behind works | Gone in one frame | Snaps shut in 0.24 s over a screen that already takes keys, with its own sound |
| Choosing a look | A panel slides in beside the character | A bordered box with bordered rows | The panel slides in from its side with a gold edge, the gold bar travels over the looks |

**Slice 4: characters page. Built 28 December.** Left over: a heavy hero still takes up to about 0.7 s to arrive (the old
one stands there meanwhile), the outermost tips of Alice's hat and Kiana's wings run behind the filter chips and the info
panel, and the key line names "F looks" for heroes with a single look too (as in team select).
Files: `game/gallery/gallery.*`,
`game/ui/character_panel.*`. Same grid and model as slice 2; changing look flashes the model once and slides the new one in. Done when:
the menu tests pass and the page is recognisably the same game as team select.

Shot table for slice 4 (written before building, 28 December):

| Moment | The real games | Ours before | Ours after |
|---|---|---|---|
| Page opens | Parts slide in one after another over a coloured stage | Plain indigo page, rounded boxes, upright title | Team select's title, leaning buttons and entrance; stage in the hero's element colour with the faint big name |
| Moving to another hero | Frame jumps at once, old hero stays until the new one stands there | Frame travels, small whole-body hero is replaced | Same frame, large hero from the knees up, old one slides out as the new one slides in |
| Changing the look | A short flash of light, then the new outfit | The model is replaced | Both models flash white once while the new one slides in |
| Reading the kit | Picture, name and cost on one line, the text under it | One run-on line per move, then its text | A row per move: picture, slot and name, cost at the right, text below; stats in leaning boxes |
| Weapons tab | The same grid, the weapon's owner in view | Plain boxes with three lines, a portrait | Leaning weapon tiles with the same travelling frame, the owner large on the stage, the same kit rows |

**Slice 5: into and out of a battle. Built 28 December.** Files: `game/main/team_select.gd` (the start press), the result panel after a
battle (ask first who owns `game/battle/` that night). A team banner before the fight, big slanted result lettering, one
reward line after another, skippable by any key. Done when: a player pressing Enter fast is in the fight no later than now.

Shot table for slice 5 (made from our own film of 28 December, before building; the real games are the notes at the top of this page).
Start press to first turn, before building: first battle after opening the game, Enter pressed again and again, 10.3 s (loading
and first-time drawing work); a later battle the same way 2.4 s; a later battle with nothing pressed 5.0 s.

| Moment | The real games | Ours before | Ours after |
|---|---|---|---|
| Start pressed | The screen answers in the same frame and the chosen fighters are shown big, by name | The screen stands frozen until the battle is there | The first strip is in the next frame; the chosen heroes land on leaning strips one after another, all by about 0.2 s |
| While it loads | Loading hides behind the fighters | A frozen picture for up to 9 s the first time | The battle is read from disk while the player still picks; the banner stands over what is left |
| Into the fight | The picture breaks or wipes into the arena | The cracks start on the menu | The banner is the picture that breaks; a second press breaks it at once |
| The fight is won | Dark at once, a huge word lands letter by letter in 0.3 to 0.6 s | A small box fades in, gold "Victory" in its middle | The battle darkens, a dark leaning sheet stands on the right, a huge white slanted word lands on its edge letter by letter |
| The numbers | One line after another, each a leaning strip | Boxed rows fade in | The rows slide in from the right one by one, the best hero as a strip with the face |
| The fight is lost | The same layout, cold or red | The same box with a red edge | The same sheet, pale red word, red edge |
| The buttons | One bright choice | Three boxes, the chosen one with a cyan frame | The gold bar with dark lettering, as in pause |
| A key too early | The first press shows everything, the next one answers | The first press answers a panel that is still fading in | The first press shows the end state, the next one answers |

What was built: `game/ui/team_banner.gd` (the banner; look, times and face boxes in `content/ui/team_banner.tres`), `game/ui/stamp_word.gd`
(the word that lands letter by letter) and a rebuilt `game/battle/result_panel.gd`. Team select reads the battle and the
heroes' big pictures from disk in the background once it has stood for 0.8 s, one file at a time.
Start press to first turn, old and new way filmed on the same evening with the same script (`tools/capture/battle_in_out_film.gd`):

| Start pressed 2.7 s after team select opened | Old way | With the banner |
|---|---|---|
| First battle after opening the game, Enter pressed again and again | 7.5 s | 4.1 s |
| A later battle, Enter pressed again and again | 2.30 s (one run) | 2.33 s and 2.36 s (two runs; one to two frames more) |

Known limits: pressing start 0.8 to 1.6 s after team select first opens may be slower than before, because the background
reading has begun and must finish (worked out from the numbers, not measured). Heroes without a big picture (Mash,
Jotaro, Kenshiro, Kiana, the placeholder heroes) show their small square portrait, which is soft at that size.
Never call `load()` on a file that a thread is still reading: it froze the whole game once.

**Slice 6: run screens, shared look only.** Files: `game/run_ui/` (frozen: no new features). Check that the new
background, wipe and lettering sit well there, and use the travelling highlight on their lists. Done when: the run tests pass
unchanged.

**Slice 7: sound pass.** Files: the `ui_*` lines of `content/audio/audio.tres`, `docs/assets/shared-ui.md`. Two-layer confirm (a click and
a soft tail), a quiet hum under the main menu, music that dips during a wipe. Done when: the owner has listened to a film with all
menu sounds at normal volume and nothing sticks out.

**Slice 6: the run's screens. Built 28 December.** Look only (`game/run_ui/`, `content/ui/ui_theme.tres`;
stills `reports/morning/2026-12-28/run_screens_after.png` and `run_screens_1280x720.png`). Left over: text-heavy
weapon and hero cards stay upright because leaning edges cut their words; the travelling gold bar is only on the
difficulty list; the hub's 3D board panel is still a flat grey box; no new sounds were added.

Shot table for slice 6 (stills: `reports/morning/2026-12-28/run_screens_before.png`), most out of place first:

| Screen | Ours before | Ours after |
|---|---|---|
| Shop and weapon pop-ups | rounded grey box on a dim screen, plain buttons | the shared slanted sheet, shuts over the screen when closed; slanted title; leaning buttons and cards |
| Item shop | small plain heading, square cards, last card's text spills out | slanted title, leaning cards tall enough for their text, leaning buttons |
| Team hub and run map | square boxes, numbers floating on the background | numbers on a leaning dark strip, leaning map nodes, cards and buttons, gold marks the chosen one |
| Difficulty | centred stack of boxes | a list down the left like the main menu, slanted title, the travelling gold bar |
| Squad pick | four flat boxes | leaning cards: gold fill when picked, white frame on the one under the cursor |
| Reward and run over | plain centred text and boxes | slanted title, leaning buttons, summary on the dark strip |

## Not planned
- A live 3D scene per menu entry, as Storm Connections has. It would be the biggest step up, but each scene is days
  of work. Try one for the main menu after slice 5.
- Painted portraits. We have none of our own, and the models look good large.
