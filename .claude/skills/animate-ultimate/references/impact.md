# The impact ladder

Opened by step 7. **Hit-stop** or **freeze**: both bodies stand still for a few frames so the blow feels
heavy. **Impact drawing**: a frame or two of hard black and white shapes. **Crater / slabs**: broken floor
pieces that tilt up. Frames are 60 a second after contact. H = body height. Strengths are (untested) as a set.

## Five steps, four card words

| Card level | Name | Freeze | Spark | Lines and ring | Floor and dust | Must not have |
|---|---|---|---|---|---|---|
| L1 | tap | 6 | 0.5 H, 8 frames | none | none | shake, ring, dust |
| L2 | solid | 12 | 1.1 H, 12 frames | 5 streaks | one puff at 2 | flash, impact drawing, ring, rocks, dimming |
| L3 | heavy | 16 | 2 H, 20 frames, shatters | 14 streaks at 1, ring to 2.5 H at 2 | puff and 6 chips at 4 | crater, white screen, slow motion |
| L3 with `slam` in the effect field | slam into the floor | 8 | small | floor ring to 3 H at 2 | rocks at 4, dust column | impact drawing, screen colour |
| **L4** | **finisher** | 16 | 3 H, 30 frames | rings at 2, 6 and 10, to 80% of the picture | rocks at 4, dust bank at 8 | being used twice |

**An ultimate has exactly one L4: frame 0.** Small earlier contacts are L1 or L2.

## The finisher, layer by layer

| Frame | What | Today in the game |
|---|---|---|
| -20 to 0 | dark swell behind the hero; the light dims to 0.3 | dimming: the `takeover` cue, whole move only |
| -6 | music and room sound drop | already low during the takeover |
| 0 | spark at full size, shake, sound, damage number | `vfx`, `shake`, `sfx`, `number` cues |
| 0 | **impact drawing or one white flash, never both** | the game always plays the impact drawing on an ultimate's last hit |
| 0 to 16 | both bodies frozen, **effects keep moving** | `hitstop` cue, already works like that |
| 2, 6, 10 | three rings, thin, thinning as they grow | effects step |
| 4 to 6 | floor breaks, rocks fly in 3 sizes | effects step; slabs only for "ground" heroes |
| 8 | dust bank, lives 100 | effects step |
| 16 | spark **shatters** into pieces, the enemy flies off | effects step |
| 16 to 76 | enemies at 0.2 speed | needs the speed cue |
| 64 to 124 | light comes back | end of the takeover |

If the card's `C` row has freeze 0 (its slow motion does that job), leave out `hitstop` and start the
enemy's flight at 0.

**A white flash instead of the drawing:** at most 1 in the move, 6 to 10 frames, soft (at most half
see-through), white-gold, never full-screen red. The flash limiter (it protects players with epilepsy)
stays as it is; if it refuses a flash, report it. Never change its file.

## Cues to write, L4

| kind | frame | scope | Field |
|---|---|---|---|
| `number` | 0 | 1 | - |
| `hitstop` | 0 | 1 | `tier = &"ultimate"` (16 frames); leave out if the card says freeze 0 |
| `shake` | 0 | 1 | `tier = &"kill"` (0.75; the `ultimate` one is only 0.4) |
| `sfx` | 0 | 1 | step 10 adds the name, see [sound](sound.md) |
| `flash` | - | - | none: it only whitens the enemy and doubles with the impact drawing |

Scope 1 = at every hit. The shake dies out by itself. L1 uses tier `light`, L2 `heavy`, L3 `crit`.

## Cracks and craters

- Hero marked "ground" in `FEEL` or `MUST_READ_AS`: tilted slabs that stay until the camera goes home.
- Everybody else: thin cracks only. 6 to 9 lines, 1.5 to 2.5 H long, start at 2, grown by 6, stay 90,
  gone in 20. The floor is clean when the move ends.
