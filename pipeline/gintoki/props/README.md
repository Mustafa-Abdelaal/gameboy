# Gintoki's three props (slice 1 of `docs/plans/gintoki-moves.md`)

Scenes in `content/presentation/props/`, all real size (a line's size 1 = real size). Front is +Z, up is +Y.

| Prop (name in a `prop` cue) | Origin | Size |
|---|---|---|
| `parfait` | where the hand grips the glass, 4.5 cm above its foot; up is up | glass about 23 cm high; spoon stands in it |
| `scooter` | on the floor, midway between the wheels; front +Z, as heroes face | 1.8 m long |
| `jump` | middle of the spine (the edge a hand holds); cover looks +Z, pages run to -X | 18 x 26 x 3 cm |

- **Jump open:** a cue line with the verb `open` swings it open (clip "open"): spine upright at the origin, covers out
  towards +Z, pages towards -Z (the reader), so it hides his mouth from the front. It stays open afterwards.
- All three have `turns_itself`, so the shared half-turn a second does not spin them. They still turn to face the target.
  Carrying upright and standing on the floor is slice 2.
- Each scene keeps its toon look by itself (`gintoki_props_toon.tres`), like a weapon scene.

## Rebuild

1. `~/.cache/compare-venv/bin/python pipeline/gintoki/props/draw_textures.py /mnt/f/Projects/gameboy/inbox/gintoki`
2. `blender -b --factory-startup -P pipeline/gintoki/props/build_props.py -- /mnt/f/Projects/gameboy/inbox/gintoki`
3. `python3 pipeline/gintoki/props/write_scenes.py`
4. Picture: `tools/screenshot.sh <out.png> res://pipeline/gintoki/props/still.tscn 20`

The magazine cover and pages are drawn by the script; the picture on the cover is the game's own Kenshiro portrait
(Fist of the North Star ran in Jump). `gintoki.glb` is not touched.
