# Lord Camelot wall: notes (model only, 29 December 2026, second and last round)

Built by `pipeline/mash/make_camelot_wall.py` (plain Python 3, no Blender, a few seconds). Change the numbers there, run it, then
`tools/godot.sh headless --import`. Pictures: `pipeline/mash/film_camelot_wall.gd` (command at its top).
The materials are edited by hand: `stone.gdshader` + `stone.tres`, `light.gdshader` + `circle.tres`,
`blaze.tres`, `far_glow.tres`.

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

Gate and wall 13.7 m wide; opening 4.4 m; towers 1.15 m wide, tips 8.5 m; pillar tips 7.7 m; tooth tips 7.1 m; bay 3.2 m; pillar
0.64 m wide, its front 0.66 m out from the plain wall and its banner frame 0.83 m (teeth about 0.47 m); claws start at 5.75 m;
corridor 5 m between wall faces, 12.8 m long, its pillars sunk 0.4 m into the wall so that the far end stays in view.
Circle 5.4 m across without its spokes, middle 3.15 m up, 1 m behind the gate's front. About 79,200 triangles in all: 24,700 for
gate, wall, circle and blaze, 54,500 for the corridor. The model has no textures of its own.

## Measured from which picture

- `wall_front_flat.jpg` (172.5 px = 1 m): bay layout, heights of teeth, crosses, diamonds, brackets, pillar banner and lower strip,
  9 teeth between pillars, pillar a fifth of a bay.
- `wall_from_below_depth.jpg`: how far pillars and brackets stick out (by eye, not measured).
- `gate_and_magic_circle.jpg`: tower height and top, its cross, banner and chevrons, the circle's spokes and rim blocks.
- `game_gate_corridor.jpg`: the two walls running away, long banners, the far end piece.
- `game_round_circle.jpg`: eight spokes, rim blocks, hub with a cross.

## Look

- **Stone (`stone.gdshader`)** is our own small shader (a shader is the little program that colours a surface); the arena's shared
  one is untouched. The soft shading is baked: the script works out for every corner of the model how much open space is in front
  of it and saves that in the corner's colour (fourth number, 1 = open, 0 = deep in a corner). The shader turns low numbers into a
  cool blue-grey. So the shading stays under any light and costs nothing while playing.
- `cast_shadow` 0.35 lets only a third of the sun's hard shadow onto the stone. That is what removed the hard bars by the pillars.
- `foot_fade` is 0 (off). Above 0 the stone sinks into black over that many metres from the floor, as in the game's gate picture.
  It is set on the shared material, so set it back to 0 afterwards.
- **Light (`light.gdshader`)**, used by the circle, blaze and far glow, adds light and also covers a little of what is behind it.
  Turn `strength` down to 0 to fade it. Each has its own material
  (`circle.tres`, `blaze.tres`, `far_glow.tres`), so each can be faded alone.
- All drawing is geometry, so lines stay sharp at any distance.

## What still differs

Judged on `reports/morning/2026-12-29/mash_camelot_wall_compare.png`. Each angle there is lit by hand to come close to its reference
(`LIGHTS` in the film script); `mash_camelot_wall_in_arena.png` is the arena's own light, unhelped.

- **Stone:** white with soft shading, but still cleaner and more even than the anime. From below, the anime's walls sink into deep
  blue towards the ground and its lit edges are brighter. The shot's own light has to do that.
- **Claws:** seen straight from the front they look like straight spikes; the anime's bend a little to one side. From any other
  angle the curve shows.
- **Teeth and hexagon frames:** the anime has a few more small steps and rims on them.
- **Banners:** bluer than the anime's violet, and the pattern inside is fainter.
- **Circle:** bluer and calmer than the anime's bright cyan, with less glow around it. Its top spoke ends a little lower in the
  picture, and the slanted spokes partly cross the corridor walls, where the anime's stand in front of them.
- **Blaze:** white in the middle of the gate only; in the anime it swallows the whole lower half and spills over the tower feet. It
  was kept lower because a stronger one washed out the hero standing in front of it in the arena.
- **Corridor:** the anime's end glows harder in pink, and a small blue circle floats in front of it; ours has no such circle.
- Pillar sunbursts: the left pillar's is orange and the right one's green, as in the anime's two. A long run made of
  `camelot_bay.tscn` has orange only.

## For the next round

- `camelot_wall.tscn` is plain scenery, not yet a stage set: `StageSetPlayer` expects a `StageSet` root with an `AnimationPlayer`
  and camera views. Wrap or instance it when the ultimate is built.
- Raising parts by moving them up from under the floor needs no shader work.
- A helper script that edits the generator and films right after must import first, or the films show the old model.

## Useful for other models and effects

- **Added light alone turns white in front of a bright sky.** Let it cover the background a little too (`blend_premul_alpha`, as in
  `light.gdshader`) and the colour holds.
- **Very bright cyan turns pale**, because the game's tone mapping (the step that squeezes bright light into what a screen can show)
  washes out strong colours. Keep red at 0 and the extra brightness small; let only the middle go white.
- **Baked shading in the corners' colours** needs corners to hold it: cut long flat faces into pieces of about 1 m first.
