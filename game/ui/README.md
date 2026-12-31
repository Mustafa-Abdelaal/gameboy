# Shared UI and gallery (game/ui, game/gallery)

Moved from `docs/architecture.md` on 2026-12-13 (split by folder). Index: `docs/architecture.md`.

## The shared menu pieces (how every menu should move, since 27 December 2026)
Plan and the measured times of real games: `docs/plans/ui-polish.md`. Every time, color and size is in
`content/ui/ui_style.tres`. The main menu (`game/main/main_menu.gd`) is the example to copy.

| Piece | What it does | How a screen uses it |
|---|---|---|
| `UiNav.go` / `UiWipe` | a leaning sheet sweeps over the old screen and off the new one; going to the main menu sweeps the other way | call `UiNav.go(get_tree(), path)`; never change scene directly. It reads the new screen from disk while the sheet sweeps in, and faint bands drift over the closed sheet (`wipe_band_*` in `ui_style.tres`) |
| `UiHighlight` | one gold bar that travels to the chosen entry | place it behind the list, call `track(buttons)`, or `add_row(focus, row, words)` for a row with a slider or list in it, give the buttons the `MenuEntry` theme type |
| `PopSheet` | what a pop-up stands on: blurs the screen behind and opens a leaning band or a sheet from the left | `PopSheet.make(content, shape)` as the pop-up's first child; `leave(screen)` when it closes, `open()` if it is only hidden in between |
| `KeyHints` / `KeyCap` | the hint line drawn as keys with a word each; `KeyCap` is also the battle's key cap | an `HBoxContainer` with the script; three spaces part groups, two spaces part keys from the word |
| `SlantButtonMain`, `SidePanel` (theme types) | the one filled button of a screen; a panel that fades out towards the hero | set `theme_type_variation`; every other button has no box until chosen |
| `MenuBackdrop` | the moving sky | `UiTheme.swap_background(self)` returns it; `set_tint(color)` and `nudge(-1 or 1)` when the choice changes |
| `GhostWord` | a huge faint word behind the hero | `show_word(text, side)` |
| `UiFx.enter` | things slide in one after another | `UiFx.enter(nodes, Vector2(-150, 0))`; usable from the first moment |
| `UiFx.focus_on_hover` | a moving pointer highlights an entry, a resting one doesn't | built into `MenuEntry`; call it on other buttons |
| `UiSounds` | the one focus helper: direction keys and gamepad tick, and a lost highlight comes back on the next press | comes with `UiTheme.apply` (one node under the tree root) |
| `UiFx.press_on` / `bump` | a pressed button dips for a moment (`press_scale`, `press_time` in ui_style.tres) | buttons get it from `UiTheme.apply`; call it for a control that is no button |
| `SlantStrip`, `Slant` | the leaning dark strip and the leaning shape itself | put a Label in the strip; `Slant.fill`, `.frame`, `.picture` and `.slice` inside `_draw`, `Slant.has` in `_has_point` |
| `GridMark` | one gold frame that travels over a grid | lay it over the grid in the same box, `go_to(tile)`, `flash()` when picked |
| `SlantButton`, `SlantButtonOff` | leaning button that turns gold when chosen; the second for one that can't be pressed yet | set as `theme_type_variation` |
| `HeroView.closeness` | the hero stands closer, from the knees up | set it above 1 before `show_hero` |
| `HeroView.swaps` | the old hero stays until the next is ready, then they change places; the model is made in the background | set it before `show_hero`; `swap_side` says which way |
| `StampWord` | a huge leaning word whose letters land one after another | set `word`, `color`, `echo`; its owner sets `time` and calls `queue_redraw()` (the result panel does) |
| `TeamBanner` | the chosen heroes on leaning strips while the battle is read from disk | `TeamBanner.open(screen, battle_path, front, rest)`; call `read_ahead` earlier so nobody waits. Values: `content/ui/team_banner.tres`, with a face box per hero that has a big picture |

Three things to know. A `MenuEntry` button has no look of its own when it is highlighted: without a
`UiHighlight` nobody sees which entry is chosen. Move things inside a container with
`offset_transform_position` (with `offset_transform_visual_only` on), never `position`, or the container
puts them back. Sounds: `ui_screen` (change of screen), `ui_open` (a question opens), `ui_hover`, `ui_click`, `ui_back`.

## Character icons, info panel and gallery (`game/ui/`, `game/gallery/`)
- **Icons**: `tools/make_icons.sh [id ...]` (needs a display) renders each character's default
  skin, head and shoulders, into `assets/icons/<id>.png` (256x256, transparent) and imports
  them. `CharacterData.icon` points at the file; `CharacterIcon` (a Control) draws it, or a
  coloured square with the first letter when there is no icon or no model (so a fresh clone
  without the private models still works). Icons of private characters are git-ignored.
- **`PreviewStage`** (`game/ui/preview_stage.gd`): a small 3D set (model, fixed orthographic
  camera, light) for a SubViewport. Used by the icon tool (head shot) and the gallery (whole
  body, slow turntable, idle clip when the skin has one). Framing comes from the Head bone.
- **Looks**: heroes with more than one skin get a "look" button on team select and in the gallery; it
  opens `LookPicker` (`game/ui/look_picker.gd`). The choice is saved and worn into every fight
  (`game/run/hero_looks.gd`). A look's own picture: `tools/make_icons.gd -- --looks`, then set it as
  the skin's `portrait`.
- **`CharacterPanel`** (`game/ui/character_panel.tscn`): icon, name, stats and every move with
  its text and hit count, all read from the CharacterData. Used by team select and the gallery.
- **Gallery** (`game/gallery/gallery.tscn`): main menu button "Characters". Grid of icons; the
  chosen one gets the turning 3D preview and the panel.

## Screens and where Back goes (31 December 2026)
Back is Escape, gamepad B, or the screen's own back button. `UiNav.go` remembers the button a screen was
left from and highlights it again on the way back. On the run screens `FocusKeeper` (added by `RunScreen`)
keeps something highlighted when a window opens, closes or redraws.

| Screen | How you get there | Where Back goes |
|---|---|---|
| Main menu | start of the game | nowhere (the top; Quit asks) |
| "Which battle?" | menu, Battle | menu |
| "New run" / "Abandon the saved run?" | menu, Run | menu. "Start now" goes straight to the hub |
| Options | menu or pause menu | where it was opened from |
| Team select | "Which battle?"; battle end, Change squad | menu |
| Look picker, hero details | team select or collection | the screen under it |
| Collection (and a hero's page) | menu, Characters | hero page to the grid, grid to menu |
| Animation grid, assign screen (developer) | menu | assign to grid, grid to menu |
| Run length | "Choose length and squad" | menu |
| Starting squad | run length | run length |
| Hub | a new or continued run, or after a node | menu (saves first, so nothing is lost) |
| Shop and Weapons windows | hub | hub |
| Reward node | hub | hub, like Continue; asks first if an item shop would be left behind |
| Item shop | reward node | reward node |
| Run over | the last fight | menu |
| Battle | team select or a run node | takes back the move pick, else opens the pause menu |
| Pause menu | battle | battle. Give up asks first |
| Battle end panel | end of a fight | Back only highlights "Main menu"; a second press leaves |
