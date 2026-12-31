# Menus and navigation audit, part 2 (keyboard and controller)

> **Read this first:** in tonight's run, do not press "Main menu" on a fight's victory screen: the win and its gold are thrown away. Press "Continue".
> The fix is one line (NV10). The other six findings are smaller. Nothing was run; all of this is from reading the code.

## Words used here

- **Focus:** the highlight that shows which button the keyboard or controller will press.
- **Pop-up:** a small window over the screen, such as "Quit the game?".
- **Hub:** the run's main screen, with the map and your team.
- **Save:** the file that lets "Continue" bring your run back.
- **Endless waves:** the battle mode where groups of enemies keep coming until you lose.

## Findings, worst first

### 1. "Main menu" after a won run fight throws the win away
- **You do:** win a fight in a run (not the last one), then pick "Main menu", one press below "Continue". Or press Escape or B (which moves the highlight to "Main menu") and confirm. Closing the window on this screen does the same.
- **Happens:** "Continue" on the main menu brings the run back as it was before the fight. The gold and any dropped weapons are gone and the fight must be played again.
- **Should:** the win is saved the moment the victory screen appears.
- **Where:** `game/battle/battle.gd` line 3399 records the result but never saves; the run is only saved on the hub, reward and item shop screens. Line 608 moves the highlight on Escape. Sure: certain from the code. Size: small.
- **Smallest fix:** call `RunSession.save()` right after line 3399. It already does nothing for a run that is over.

### 2. "Restart" in the pause menu asks nothing
- **You do:** in endless waves, pause, move down one and confirm.
- **Happens:** you are back at wave 1. The waves you reached are not recorded as a best score, because only losing or giving up records it.
- **Should:** a "Restart?" pop-up with "No" highlighted, as "Give up" has.
- **Where:** `game/main/pause_menu.gd` line 55; `game/battle/battle.gd` lines 222 and 1007. Not in runs: the button is hidden there. Sure: certain from the code. Size: small.

### 3. A saved run that cannot be loaded disappears without a word
- **You do:** press "Continue" after the game has changed in a way the old save no longer fits, or with a damaged save file.
- **Happens:** the main menu loads again and "Continue" is gone. Nothing says why.
- **Should:** a pop-up: "This saved run can't be opened any more, so it was removed."
- **Where:** `game/main/main_menu.gd` lines 426 to 430; `game/run_ui/run_session.gd` lines 76 to 82. Sure: certain from the code; how often it happens depends on what changes between versions. Size: small.

### 4. The run screens say "Node"
- **You see:** "Nodes cleared: 3 / 12" on the hub and "Node 4 / 12" during a fight. The screen at the end of a run says "Stops" for the same thing. "Node" is the programmer's word for one dot on the map.
- **Where:** `game/run_ui/team_hub.gd` line 195, `game/run_ui/run_screen.gd` line 144, `game/battle/battle.gd` line 3430. Sure: certain from the code. Size: small.
- **Smallest fix:** say "Stop" and "Stops" in all three. (Part 1's NV9 covers two other "node" lines.)

### 5. Shirou's move list in the Collection shows some moves twice
- **You do:** Collection, Shirou, "Moves".
- **Happens:** his normal moves are followed straight away by his moves after transforming, with no heading between them. "Kanshou and Bakuya" and "Unlimited Blade Works" are each listed twice.
- **Should:** two headings, "Before Trace On" and "After Trace On". The hero details panel on team select already does this.
- **Where:** `game/gallery/hero_page.gd` lines 362 to 373. Sure: certain from the code. Size: small.

### 6. Long move names are probably cut off in the Collection
- **You see:** a name ending in "..." and no place that shows it whole. Candidates: "Six Paths: Ultra-Big Ball Rasenshuriken", "Storybook Rewrite: Simulanka Finale", "Invisible Air: Barrier of the Wind King".
- **Where:** `game/gallery/hero_page.gd` line 608 trims the name to fit. Sure: likely (estimated from the column's width, not measured on screen). Size: small.
- **Smallest fix:** write the full name in the text that opens under the highlighted move.

### 7. "Window size" is greyed out in full screen with no reason
- **You see:** Options, Picture, with full screen on: the size row does nothing, and its help line still says "Left and right change it".
- **Should:** the help line says "Turn off full screen to change the size."
- **Where:** `game/main/options.gd` lines 72 and 437; the help text is `SizeOption` in `content/options/options.tres`. Sure: certain from the code. Size: small.

## Looked at and fine

- Main menu: "Quit" asks with "Cancel" highlighted, and a saved run is only deleted by an answer that says "Abandon".
- Options and the pause menu: each opens with something highlighted, Escape or B closes the top window only, and in a run "Leave" says correctly that the fight starts over.
- The looks picker, the hero details panel, the filter pop-up and the Collection's heroes, weapons and hero pages: all can be left with Escape or B, and keys do not leak to the screen behind.
- The end-of-run screen: opens on "New run"; Escape goes to the main menu.
- Switching tabs or heroes in the Collection keeps something highlighted.

## Work rows

| ID | Work | State | Size | Done when |
|---|---|---|---|---|
| NV10 | Save the run when a fight's result screen appears | READY | small | a test wins a run fight, leaves by "Main menu", and "Continue" has the gold and the cleared stop |
| NV11 | Pause menu "Restart" asks first, "No" highlighted | READY | small | one press never restarts a fight |
| NV12 | Say why when a saved run cannot be loaded | READY | small | a test with a broken save shows the message |
| NV13 | Say "Stop", not "Node", on the hub, run screens and battle | READY | small | no player-facing text contains "Node" from these three lines |
| NV14 | Collection: headings before and after a hero's transformation | READY | small | Shirou's page shows both headings |
| NV15 | Collection: show long move names in full | READY | small | a screenshot shows the longest name whole |
| NV16 | Options: say why window size is greyed out | READY | small | with full screen on, the help line gives the reason |

## What I did not read

- The scene files (`.tscn`, the editor's layout files) line by line: only searched for names and button positions. So overlaps and cut-off text from layout are not checked on screen.
- The animation and rehearsal screens (building tools).
- The hero and weapon grid's own code (`roster_grid`, weapon tiles), the line-up's mouse dragging, and the team select screen outside its key handling.
- The hub, shop, reward and difficulty screens, which part 1 covered.
