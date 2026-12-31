# Battle film sweep, 31 December

> **Read this first.** No film came out: all three tries were cut off with an empty file, so tonight's new moves are **still unwatched**.
> One thing to fix before you play: the main game folder has not read in 10 new enemy face pictures, and some enemies fail to load because of it.
> Next step: run `tools/godot.sh import` in the main folder (an "import" is Godot turning new files into the form the game can load).

A **film** here is a short recording of one move in a battle. The **graphics card** is the part of the PC that draws the picture.

## What is broken, worst first

| Hero | Move | What looks broken | Who saw it | File |
|---|---|---|---|---|
| Everyone who meets these enemies | any fight | 10 enemy face pictures are not imported in the main folder. In one run Godot failed to load the enemies Silvermane Soldier, Claymore, Silvermane Gunner, Lycan, Dream Figure, Automaton Grizzly and aml_elite01, and two fights that use them (`five_enemies`, `bog_ambush`). Still true for the Claymore picture at 19:38 | me: Godot's error lines, and a check of all 2551 imported files (only these 10 are missing) | no film |
| All (the filming tool, not the game) | any film | Every film on the graphics card since 18:06 was stopped for running too long, six in a row from three work folders. The last one that worked ended at 17:32. I do not know why. The game itself may or may not be at fault | me: the list of measured heavy jobs (`~/.cache/gameboy-heavy-peaks.tsv`) | `F:\Projects\gameboy\reports\morning\2026-12-31-day\sweep\` (empty files) |
| Acheron and Kafka | basic, light, heavy | For a moment on the way back to her place, the hero is mostly or fully off the left edge of the screen | me, in older pictures (see below) | `F:\Projects\gameboy\reports\morning\2026-12-31-day\acheron_kafka\acheron_basic.png` (picture 6), `kafka_light.png` (picture 6) |
| Kafka | basic, light | A gun hangs in the air, away from her hand. It may be a toss on purpose; please look | me, in older pictures | `...\acheron_kafka\kafka_basic.png` (picture 8), `kafka_light.png` (picture 8) |

## Older pictures of Acheron and Kafka

These are not from this sweep. They are sheets (one picture made of numbered snapshots of a move) taken between 15:00 and 16:08 today, against
the practice dummy. Their move names ("Jab", "Triple Smash") suggest most are from before the real kits went in at 15:56, so the moves may
have changed since. In them I saw **no** T-pose (the stiff arms-out pose of a model with no animation), no pink or missing material, hit
effects and damage numbers on the dummy, both ultimates ending, and both heroes back in their place at the end.

## Moves that came out clean

None. No move was watched in a film from this sweep.

## Godot error lines seen

All from the Acheron light run (started 19:09), while the game was loading its content:

- `Unable to open file: res://.godot/imported/<enemy>.png-....ctex` (the imported copy of a face picture is missing)
- `Failed loading resource: res://assets/icons/enemies/<enemy>.png`
- `Parse Error: [ext_resource] referenced non-existent resource` (a data file points at something that did not load), in the enemy's skin, then the enemy, then the two fights

The Acheron basic and Kafka basic runs printed no error lines before they were cut off. A cut-off run can lose its last lines, so that proves little.

## Rows for the work list

| Item | State | Model | Notes |
|---|---|---|---|
| SW1 Import the 10 enemy face pictures in the main folder, then start the game once and look for errors | READY | Sonnet | `tools/heavy.sh tools/godot.sh import`. Do this before the owner plays |
| SW2 Find why graphics-card films stopped finishing after 17:32 | READY | Opus | Six in a row ran past the time limit, the three from this sweep with empty film files. `tools/heavy.sh` was also replaced at 18:47, but failures started before that |
| SW3 Watch Acheron, Kafka, Welt and Alice once films work again | BLOCKED on SW2 | Sonnet | 16 films; also check the two Kafka and Acheron points above |

## Not checked

- **Tried, film cut off and empty:** Acheron basic, Acheron light, Kafka basic (6 minutes each).
- **Started, then stopped by me:** Acheron heavy.
- **Not reached:** Acheron ultimate; Kafka light, heavy, ultimate; all of Welt, Alice, Raiden Mei and Gintoki.
- **Video judge:** not used, there was nothing to show it.
- Most of the time went on waiting for a turn (up to 26 minutes for one film).
