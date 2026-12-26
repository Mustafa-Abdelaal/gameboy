# Surroundings and displays of power

For filling `W` and `V` rows. Two to five displays per move, not more. Frames are 60
a second; C = the hit. All (untested) in our game. "Cost" = work to build: low, mid.

## Ready sets, by kind of power

| Power | Displays | From > to |
|---|---|---|
| lightning | 1, 2, 3, 4 (dim to 0.5), 5 | -40 > 0 |
| fire | 9, 10, 18, 21 | -36 > 60 |
| dark, curse | 8, 6, 16, 23 | -30 > 0 |
| wind | 11, 24, 3 | -24 > 20 |
| earth | 14, 20, 22, 24 | -30 > 0 |
| gravity, mind | 12, 20, 13 | -40 > 30 |
| sword master | 17, 4 (dim to 0.6), 25 | -20 > 0 |
| holy, light | 1, 15, 5 | -30 > 10 |

## All 26

| # | Display | Timing | Cost |
|---|---|---|---|
| 1 | ring of light on the floor under the feet | from -40, held | low |
| 2 | lightning crawling over the floor | grows 20, new shape every 2 | mid |
| 3 | hair and cloth blown up | 40 to 60 | mid |
| 4 | background darkens | fades over 12 | low |
| 5 | white-out that hides a cut | 6 tint, 10 white | low |
| 6 | picture floods with the hero's colour (never pure red) | 8 | low |
| 7 | background becomes a void with lines | whole attack | mid |
| 8 | dark swell behind the hero | -8 > -1 | low |
| 9 | flame shape around the body | whole charge | mid |
| 10 | embers or petals drift up | from the charge to 60 after | low |
| 11 | ribbons of wind circle the body | 2 turns in 40 | low |
| 12 | big stones float and turn | rise over 40 | mid |
| 13 | ball of force swells out | 10 to 20 | low |
| 14 | floor lumps break up under the feet | when the foot lands | mid |
| 15 | pillar of light from the sky | 4 in, 20 held | low |
| 16 | sky turns a new colour | 16 before C | mid |
| 17 | glint on the blade | 6, at -20 | low |
| 18 | the effect lights up the hero | follows the effect | low |
| 19 | water rings from the feet | one every 20 | low |
| 20 | pebbles hover at the ankles, drop at C | rise 30 | low |
| 21 | hot shimmering air | whole charge | mid |
| 22 | floor pressed into a shallow dish | 8 | mid |
| 23 | enemies slide back 0.1 to 0.3 m | 20 | low |
| 24 | one ring of dust pushed out | 18 | low |
| 25 | music and room sound sink | 20 before C | low |
| 26 | ice spikes spread | 24 | mid |

## What the game can do today

| Wanted | Row on the card |
|---|---|
| dark stage, bars hidden, music low, real arena back at a chosen frame | `W | -246>68 | stage dark, obsidian and slate | rim light` |
| the colours of that dark | made once from Alice's; then by hand in `content/lighting/<id>_ultimate.tres` (only with the owner's or the card's colours). File not there yet? Write no `B` row for it: `wire` makes it |
| the hero readable in that dark | a white lamp in front of her that follows her, and a warm bright line round hair and outline. Already set in the copied files; numbers to turn: [failures](failures.md), "Light on her" |
| folding walls, another world, falling pages | `W | -142>68 | set storybook | unfold -142>-100, idle -100>-26, shatter 2>68`. Sets: `content/presentation/stage_sets/`. `pages` is Alice's paper (cream sheets, rose petals); `pages_plain` is torn comic-magazine pages only, grey and off-white (states `burst snow`), for anyone |
| the sword wasteland of Shirou and Archer | `W | -130>70 | set unlimited_blade_works | open -130>-70, idle -70>40, close 40>70`. A ring of fire runs outward, light fills the picture, the world stands. Its cameras for an `S` row: `SET:wide`, `SET:horizon`, `SET:hero`. Colours, haze and smoke per hero: `content/presentation/stage_sets/<hero>_unlimited_blade_works.tscn`; look at it with `game/dev/set_bench.tscn` |
| a world that is built piece by piece, charges and is stamped shut | `set storybook` with the states `open castle works whole idle charge held fall press tear blast`, and its cameras (`SET:` in [shots](shots.md)) |
| the whole arena jumps | `W | 28>110 | jolt | strong` |
| a thing that appears, floats, flies, breaks | P rows. Things: `content/presentation/props/` |
| coloured light on the bodies | a W row with `light` and a colour word of `content/presentation/fx_picks.tres` |
| wind on hair and cloth | D rows |
| rings, blasts, smoke, embers | V rows. Shelf: `content/presentation/fx_presets/` |

What none of these can show stands in `docs/animation/cinematic-build-list.md`, or belongs there.

## Order after the hit

0 light changes; 2 to 4 rings; 4 to 6 floor breaks; 8 dust; 10 to 24 cloth, props and flags swing (near
ones first); 24 to 60 pieces fall; from 60 smoke thins, light returns. A world that shatters breaks from the
hit outward, in at least 3 sizes of piece, and no piece may hang in the air after it.
