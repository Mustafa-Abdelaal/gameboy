# Rho Aias, the effect scene (run 1 of 2)

`assets/effects/shirou/rho_aias/rho_aias.tscn` (class `RhoAias`). Shirou's move does not use it yet.

## How a move plays it

- Add it to the battle. Its origin is the **middle of the flower**, its +Z faces the enemy (`look_at(at + way, Vector3.UP, true)`).
  In the test picture it stands 1.8 m in front of the party's middle, 1.95 m up.
- Either call `show_at(seconds)` every frame (0 = the gold spark) or set `open` / `broken` yourself. `play_by_itself` (with `loop`)
  runs it alone, for filming.
- Form frames (60 a second): the spark is frame -118, petals wind out -84 to -35, pulse to -1, hold to +15, gone at +36.
  So `seconds = (frame + 118) / 60`.

## Values (all set in the .tscn)

| Value | Now | What it does |
|---|---|---|
| `diameter` | 4.0 | width of the open flower, metres |
| `open` | 0 to 1 | spark, core with purple rings, pink bud, seven petals wind out together, pulse |
| `broken` | 0 to 1 | breaks into violet shards and is gone |
| `open_seconds`, `hold_seconds`, `close_seconds` | 1.95, 0.27, 0.35 | used by `show_at` |
| `spark_end`, `bud_start`, `unwind_start`, `unwind_end` | 0.07, 0.2, 0.29, 0.72 | where each stage sits inside `open` |
| `light_energy` | 2.2 | violet light it throws on the heroes and ground |

Colours, see-through amount, edge width, bowl depth, twist and glow strength are the shader values of the materials in the scene.

## Files

`pipeline/shirou/make_rho_aias.py` builds `petals.glb`, `dome.glb`, `specks.glb` (no textures, no outside files). Their `.import`
files switch off level-of-detail and mesh compression: the shards need exact values. Stills:
`pipeline/shirou/film_rho_aias.gd` (header says how to start it).

## Left for the move

Body animation, camera, the call into this scene, sounds (hum, petals, low pulse), the voice line, and the shield mark on each
ally. The form's `V ... rho_aias (missing)` row still needs to be tied to this scene.

## Where it still differs from the anime

Petals are flatter and paler than the anime's and a little more regular; no hand-drawn cloudy texture. From the side the round
layers are thinner and less filled, and there are no long streak rings in front. The first gold aiming ring is not made.
