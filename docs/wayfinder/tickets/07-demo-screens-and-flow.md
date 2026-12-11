---
id: "07"
title: Decide the demo's screens and flow
type: grilling
status: closed
assignee: Mustafa (session 2026-12-11, demo screens and flow)
blocked_by: []
---

## Question

The demo has a main menu (Start, Options/Settings, Exit), a team select screen, the battle, and an end screen. Decide:
- Which settings exist in the first demo (volume, fullscreen, resolution, key help)? Where are they saved?
- Team select: 6 characters offered, pick 4. What does the screen show for each (portrait, stats, move list)? Can the same character be picked twice?
- What happens at the end: Restart, back to select, back to menu?
- Does Escape pause the battle?

Read `CONTEXT.md` and `docs/roadmap.md` first.

### Carried over from "Decide how endless mode works" (05)

Also decide the screens and saving that endless mode needs:
- The wave reward screen: 3 cards, the player picks one, between cleared waves.
- The end screen shows waves cleared and enemies defeated, and "new best" when it applies.
- The best result is saved in the same place as the settings.

## Resolution

Decided with the owner on 2026-12-11. New terms are in `CONTEXT.md` (demo front row of 4, give up, best result).

### The flow

1. **Main menu**: Start, Options, Exit. Start goes straight to team select (there is only one mode, so no mode choice).
2. **Team select**: pick 4 of 6, then Start battle (enabled only with 4 picked). A Back button returns to the main menu.
3. **Battle** (endless mode): waves, with the wave reward screen between cleared waves.
4. **End screen**: Play again (same squad, new random seed), Change squad (back to team select), Main menu.

### The demo squad is 4

The glossary said a new account starts with 3 front-row slots, but the demo picks 4. The demo has no accounts, so its front row holds 4 slots. The 3-slot start applies once account progression arrives (phase 4). The number is a value in `content/`.

### Settings

- Fullscreen on/off, window size (a short list such as 1280x720, 1600x900, 1920x1080), and a controls list that is plain text (mouse-first, plus Escape and F9).
- No volume slider yet: the game has no sound. It arrives with the first sound.
- Settings apply the moment they change. There is no Apply button. They are written to the file when the Options screen closes.
- Options opens from the main menu and from the pause menu, and is the same screen in both.

### Saving

- One file in Godot's per-user folder (`user://`, for example `user://save.cfg`), in Godot's `ConfigFile` text format. A `[settings]` part, an `[endless_best]` part (the best result), and the last picked squad.
- A missing or damaged file is not an error: the game falls back to defaults.
- Only these are saved. There are no saved runs in the demo (that is phase 4).
- **Closing the window mid-run** loses the run and records nothing.

### Team select

- A card per character: model or portrait, name, a one-line flavor, and the three or four key stats. Clicking or hovering a card fills a detail panel with the full move list (Basic, Light, Heavy, ultimate, with hit counts and skill point cost), because Light against Heavy is the game's main choice.
- No duplicates: four different characters out of six.
- **Pick order is standing order**: the first picked stands leftmost. Click a picked slot to remove it. Position has no rule effect yet.
- The last picked squad is pre-selected and saved in the file, so it survives restarting the game.

### Pause

- **Escape pauses** the battle with a menu over it: Resume, Options, Give up. It freezes the animations and timers too.
- **Give up** ends the run at once and shows the end screen with the result so far. It is the only way out of a run, so quitting early can never dodge a best-result check. There is no "Main menu" in the pause menu.
- Escape also works on the wave reward screen (same menu; Resume brings the cards back), so no screen is a dead end.

### Wave reward screen

- The 3 cards appear over the battle scene, which stays visible and slightly dimmed, so the squad's HP bars can still be read when choosing the heal.
- Each card: a title, one plain line with the exact number ("+10% attack for every squad member"), and for revive, which character.
- One click picks the card. No confirm step. The player can't skip the reward.

### End screen and best result

- Shows waves cleared and enemies defeated, and "new best" when it applies.
- There is **one overall best**. More waves cleared wins; on a tie, more enemies defeated wins. No record per squad.

### Passed on to other tickets

- "Prototype the battle screen layout" (06): the battle screen needs room for the wave reward cards over it and for the pause menu. The wave counter was already passed on from 05.
- Nothing new to chart. The list of squad upgrades stays in the fog on the map.
- No ADR: every choice here is cheap to change.
