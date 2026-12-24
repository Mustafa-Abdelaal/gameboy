# The impact ladder

For filling the `C` row and the `V` rows around it. **Hit-stop** or **freeze**: both bodies stand still for a few frames so the blow feels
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

| Frame | What | On the card |
|---|---|---|
| -20 to 0 | dark swell behind the hero; the light is low | the W row `stage dark` |
| -6 | music and room sound drop | comes with `stage dark` |
| 0 | shake, sound, damage number | the C row with level L4 |
| 0 | **impact drawing or one white-gold flash, never both** | the word `flash` in the C row's effect field; without it the game shows the drawing |
| 0 to 16 | both bodies frozen, **effects keep moving** | the C row's freeze field |
| 0 | blast | V row `blast, <palette>, XL` |
| 2, 6, 10 | rings, thin, thinning as they grow | V row `shock_floor` |
| 4 to 6 | floor breaks, rocks fly in 3 sizes | V row `ground_slam`, only for "ground" heroes |
| 8 | dust or smoke, lives 100 | V row `aftermath_smoke` |
| 0 to 30 | the enemies fly off | E row `fly` (or `fall`), G rows for how far |
| 16 to 76 | enemies at 0.2 speed | T row after the hit |
| 60 to 70 | the real arena snaps back | the end of the `stage dark` row |

If the slow motion before the hit does the freeze's job, write freeze 0 and let the enemies fly at 0.

**The flash** is one fixed, soft, white-gold flash. The flash limiter (it protects players with epilepsy) has the last word
and stays as it is; if it refuses the flash, report it. Never change its file.

## A giant thing that falls on them

- It is about as wide as the stage. Its shadow swallows everybody first, and it takes about 40 frames to come down.
- `E | 0>28 | crushed` = pressed under it and out of sight. Then `E | 28>68 | fly | ..., tumbling 2 turns` = the burst throws
  them, turning over. G rows: 6 to 8 m up. Bring them straight at the camera and past the lens (Alice: `8.7 m left`, G 6.2 m
  up on the last `fly` frame, then a `tumble` row down): beside or behind the blast they are a speck nobody sees.
- Frames 0 to 24 are part of the blow. The floor sinks, cracks run, dust shoots out, the arena jolts, all at once from 0.
- Dark before bright: show the place clear and warm first, or nobody feels it getting dark.

## Cracks and craters

- Hero marked "ground" in `FEEL` or `MUST_READ_AS`: tilted slabs that stay until the camera goes home.
- Everybody else: thin cracks only. 6 to 9 lines, 1.5 to 2.5 H long, start at 2, grown by 6, stay 90,
  gone in 20. The floor is clean when the move ends.
