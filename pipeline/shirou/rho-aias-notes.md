# Rho Aias, the effect scene (run 2 of 2)

`assets/effects/shirou/rho_aias/rho_aias.tscn` (class `RhoAias`). Shirou's move does not use it yet.

## How a move plays it

- Add it to the battle. Its origin is the **middle of the flower**, its +Z faces the enemy (`look_at(at + way, Vector3.UP, true)`).
  In the test picture it stands 1.8 m in front of the party's middle, 2.1 m up (lower, and the ground cuts off the bottom petal).
- Either call `show_at(seconds)` every frame (0 = the gold spark) or set `open` / `broken` yourself. `play_by_itself` (with `loop`)
  runs it alone, for filming.
- Form frames (60 a second): the spark is frame -118, petals wind out -84 to -35, pulse to -1, hold to +15, gone at +36.
  So `seconds = (frame + 118) / 60`.

## Values (all set in the .tscn)

| Value | Now | What it does |
|---|---|---|
| `diameter` | 4.0 | width of the open flower, metres |
| `open` | 0 to 1 | gold aiming ring, gold ball with purple rings, pink bud, white curls in a cloud, petals, pulse |
| `broken` | 0 to 1 | breaks into violet shards and is gone |
| `open_seconds`, `hold_seconds`, `close_seconds` | 1.95, 0.27, 0.35 | used by `show_at` |
| `spark_end`, `bud_start`, `unwind_start`, `unwind_end` | 0.07, 0.2, 0.29, 0.72 | where each stage sits inside `open` |
| `light_energy` | 2.2 | pink-violet light it throws on the heroes and ground |

Colours, see-through amounts, sizes and glow strength are the shader values of the materials in the scene.

## How it is drawn (back to front)

| Part | What it is |
|---|---|
| `Halo` | soft magenta air behind the flower |
| `Petals` | a disc cut into 130 shards with the drawing `flower.png` on it. The shader winds it up (half open), and moves the shards when it breaks |
| `Dome0` to `Dome5` | six filled round layers, largest at the back. Nearly unseen from straight in front or behind, they come up from the side |
| `Core` | card that always faces the camera: aiming ring, ball, bud, heart, pulse. From the side it slides to the front of the layers |
| `Streaks` | the long thin brush rings in front, seen from the side |
| `Specks` | small dots |

- `flower.png` holds distances and masks, not colours, so change a petal's colour in the scene and its outline in `make_rho_aias.py`.
- All parts cover (alpha) **and** add light, which is why it glows in daylight. The battle's colour step (AgX tone mapping, which squeezes
  very bright colours) turns bright pink to pale pink: keep colours strongly saturated and raise brightness only a little.
- The still pictures without the battle use the battle's own AgX and glow values, so both show the same colours.

## Files

`pipeline/shirou/make_rho_aias.py` builds everything in the folder that is not a shader, script or scene (no outside files; needs numpy,
which Blender's Python has, see its first lines). The `.import` files matter: meshes without level-of-detail and compression, pictures
with mipmaps (smaller copies for far away) and without "fix alpha border". Stills: `pipeline/shirou/film_rho_aias.gd` (header says how).

## Left for the move

Body animation, camera, the call into this scene, sounds (hum, petals, low pulse), the voice line, and the shield mark on each
ally. The form's `V ... rho_aias (missing)` row still needs to be tied to this scene.

## Drawing cost

About 21,500 triangles, up to eleven see-through parts over each other and one light without shadow. The film script times the graphics card
with and without it in the battle (1280 x 720, party's camera): 1.6 and 2.2 ms with, 1.8 and 1.9 ms without, so the difference is
smaller than the noise. Not timed: larger pictures, or a camera close enough for it to fill the screen.

## Where it still differs from the anime

- Front: petal tips are rounder than the anime's slightly pointed ones, and the colour is pinker (the anime's front view is more violet).
- Side: the layers are a flatter, duller magenta (the battle's colour step pales it), the petals hardly show through them, and the
  rims and streak rings are cleaner lines than the anime's brush strokes.
- Behind: petals are all the same distance away; the anime bends some towards the camera and paints blue into them.
- Half open: the curls are alike in size and evenly spread; the anime has two thin broken ones, and a yellower middle.
- The hold is still apart from the specks, the streak rings and a slow drift in the clouds.
