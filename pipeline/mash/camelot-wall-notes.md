# Lord Camelot wall: notes (model only, 29 December 2026, second and last round)

Built by `pipeline/mash/make_camelot_wall.py` (plain Python 3, no Blender, a few seconds). Change the numbers there, run it, then
`tools/godot.sh headless --import`. Pictures: `pipeline/mash/film_camelot_wall.gd` (command at its top).
The materials are edited by hand: `stone.gdshader` + `stone.tres`, `light.gdshader` + `circle.tres`.

## Parts (`assets/effects/mash/camelot/camelot_wall.tscn`)

Metres, y up, the front faces +Z, the origin is on the floor in the middle of the gate. Nothing has an animation yet.

| Node | What |
|---|---|
| `WallLeft/Bay1`, `WallRight/Bay1` | one bay each: `Span` (plain wall, teeth, crosses, diamonds, claws) and `Pillar` |
| `Gate/TowerLeft`, `Gate/TowerRight` | the two gate towers |
| `MagicCircle` | the round blue circle, standing just behind the towers; hide it with `visible` |
| `Blaze` | the white light at the circle's foot, with a pool of it on the floor; hide it with `visible` |
| `Corridor/Left/Bay1..4`, `Corridor/Right/Bay1..4` | the walls running away behind the gate |
| `Corridor/Floor` | dark floor between them, so their feet end in one clean line |
| `Corridor/FarEnd`, `Corridor/FarGlow` | the tall end piece, and its violet glow with stars (hide it with `visible`) |

`camelot_bay.tscn` is one bay alone, to repeat every 3.2 m along X for a longer wall. Hide `Corridor` when only the front is wanted.
Every bay's origin is on the floor, so a later ultimate can raise them one after another by moving each node in y.

## Sizes

Gate and wall 13.7 m wide; opening 4.4 m; towers 1.15 m wide, tips 8.5 m; pillar tips 7.5 m; tooth tips 7.1 m; bay 3.2 m; pillar
0.64 m wide, standing 0.46 m out from the plain wall (teeth 0.41 m); brackets start at 5.75 m; corridor 5 m between wall faces,
12.8 m long.

## Measured from which picture

- `wall_front_flat.jpg` (172.5 px = 1 m): bay layout, heights of teeth, crosses, diamonds, brackets, pillar banner and lower strip,
  9 teeth between pillars, pillar a fifth of a bay.
- `wall_from_below_depth.jpg`: how far pillars and brackets stick out (by eye, not measured).
- `gate_and_magic_circle.jpg`: tower height and top, its cross, banner and chevrons, the circle's spokes and rim blocks.
- `game_gate_corridor.jpg`: the two walls running away, long banners, the far end piece.
- `game_round_circle.jpg`: eight spokes, rim blocks, hub with a cross.

## Look

The stone uses the arena's own cel shader (`game/battle/stage_stone.gdshader`, `stone.tres`). Painted parts are flat coloured
geometry, so they stay sharp at any distance. The circle is plain added light (`circle.tres`).

## What still differs

Judged on `reports/morning/2026-12-29/mash_camelot_wall_compare.png`:

- **All views:** ours is flatter and more even. The anime paints a soft gradient on the plain wall, a tinted sky light and a glow;
  none of that is in the model. That is lighting, for the ultimate's own shots.
- **Straight front:** ours shows stronger blue stripes between the brackets; the brackets are straighter and plainer.
- **From below:** the anime's brackets and teeth are busier (more steps and hex rims), its pillar tops carry more layered trim, and
  its camera leans a little. Ours has no tilt.
- **Long side view:** the anime's pillars stick up and out more strongly above the teeth.
- **Gate with the circle:** the anime circle is stronger cyan with a finer triangle lattice and a white blaze at its foot; its walls
  inside the gate curve back in blue light. Ours are plain stone.
- **Look down the gate:** the game's end piece is richer and glows; the game's floor is dark and its foot fades into black.
- Pillar sunbursts: the left pillar's is orange and the right one's green, as in the anime's two. A long run made of
  `camelot_bay.tscn` has orange only.

## For the next round

- `camelot_wall.tscn` is plain scenery, not yet a stage set: `StageSetPlayer` expects a `StageSet` root with an `AnimationPlayer`
  and camera views. Wrap or instance it when the ultimate is built.
- The stone shader has no switch to fade or grow a part; raising parts by moving them up from under the floor needs no shader work.
- A helper script that edits the generator and films right after must import first, or the films show the old model.
