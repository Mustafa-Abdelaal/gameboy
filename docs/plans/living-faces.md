# Living faces

> **Read this first**
> 1. Faces look stiff because every part of the face changes together, in a straight line, in 5 frames, and then nothing moves. The research in `docs/research/faces/results/` (H01 to H09) measured how it should be.
> 2. The fix is one new way of moving the face that every existing move gets for free, then better recipes for Alice, then close-ups, then mouths for the Star Rail heroes.
> 3. Slices 1 to 4 are done: Saber, Welt, Phainon and Mydei have mouths, and so do Jotaro and other heroes (`content/presentation/faces/`). Next step: the heroes in `docs/research/faces/hero-face-inventory.md` that still have no face.

A **face shape** (blend shape) is a stored change of the face, such as "mouth open", mixed in from 0 to 1. All frames are at 60 a second.

## Decisions (made from the research, don't reopen)

| Question | Decision | From |
|---|---|---|
| How does a face change? | Each part (gaze, lids, brows, mouth) goes from **where it is now** to the new face on its own S curve (`x*x*(3-2*x)`), with its own start delay and travel time. No stop at neutral. | H01 2.2, 2.4, 2.6 |
| How fast? | Per expression, in data (table below). Not one number for all. | H01 section 7 and 8 |
| Left and right | Start on the same frame. Uneven faces are uneven in strength. | H01 2.3 |
| Pain | The whole face is there on the first frame, also when a hit-stop follows at once. Lids open first (about 32 frames), then mouth, then brows. | H01, H04 2.6 |
| What keeps a held face alive? | Blink, gaze and head. Brows and mouth stay still, except a 5 to 6 % swell of a smile. | H01 2.5, H08 1.3 |
| A cue on a camera cut | Travel 0: the new face is simply there in the new shot. | H02 |
| Real micro-flickers? | No. Clear faces, with the small life in the eyes. | H02 2.7 |
| Eye limits for Alice | 6 degrees inward, 10 outward, 5 up, 8 down; `Eye_Ha` never above 0.35 (above that bare skin shows over the eye); iris size 0.7 to 1.15 | H03 2.10 |
| Shape limits | All mouth shapes together at most 1.0; lid closure per eye at most 1.45 (H08 1.4) | H08 |

Where H05 or H08 use `Eye_Ha` above 0.35, H03 wins: show surprise with a smaller iris, high brows and the open mouth.

## Slice 1: the motion (code, works for every hero with a face)

Files: `game/battle/face_player.gd`, `game/content_types/face_set.gd`, new small types beside it, `content/presentation/face_expressions.tres`, `tools/anim/face_shapes.gd`, tests.

1. **Part-by-part change.** On a new expression, remember the value every face channel shows now (shape weight, or bone pose for Welt). Then each tick: `shown = lerp(remembered, clip value now, S((t - delay) / travel))`, with delay and travel looked up by part. A clip with several keys keeps playing underneath, so acted beats work. A channel's part comes from data in the `FaceSet` (name prefixes such as `Eye_`, `Brow_`, `Mouth_`; bone names for Welt).
2. **Pace data** per expression: travel and delay per part, plus a default. Start values:

| Expression | lids | brows | mouth | delays lids / brows / mouth |
|---|---|---|---|---|
| default, smiles | 18 | 18 | 24 | 0 / 2 / 3 |
| `surprised` | 8 | 8 | 8 | 0 / 0 / 1 |
| `eyes_shut_happy`, `innocent_smile` | 9 | 14 | 14 | 4 / 4 / 0 |
| `angry`, `focused` | 16 | 16 | 20 | 1 / 0 / 3 |
| `smug` | 16 | 18 | 22 | 0 / 3 / 8 |
| `hurt` | 0 | 0 | 0 | 0 |
| back to idle | 20 | 26 | 28 | 0 / 0 / 2 |

3. **Hurt.** Shown on the frame of the hit even when the fighter's clock stops at once: apply it immediately, don't wait for the next tick. A second hit restarts it. Recovery keys per shape (the `tracks` field of H05 2.12) in `face_shapes.gd`.
4. **Blink.** Moves only the lids; the other lid shapes fade out by the amount the eye is shut and come back (today they drop on the first frame). `eye_shut_l/r` switch on only from 0.95. Close 4, shut 2, open 7 frames. None from 20 frames before to 10 after a contact, none while an attack swings. Each fighter starts at its own random point. The random generator can be seeded by tests.
5. **Gaze.** A layer built on `results/H03-scripts/eye_gaze.gd` (never run in Godot yet: check it). Looks at `target`, `camera`, `away`, `down` or `ahead`, inside the limits, which are data per hero. Lids follow a downward look. In a held face of over 45 frames in a close-up it makes one small glance. At rest in the ordinary battle view the eyes stay still. Iris size is a channel too.
6. **Head life.** During a held face, a slow tilt and turn of at most 2 degrees on three waves of 392, 212 and 332 frames, on top of the body clip. Put it in or beside `head_look.gd`; it must not fight the aim.
7. **The `face` cue** gets optional fields: `cut` (travel 0), `strength` 0.4 to 1, `look`. Old cues must work unchanged.
8. The speaking mouth stays on top, as it is.

Done when: `tests/unit/test_face_expressions.gd` and `tests/unit/battle/test_face_mouth.gd` pass with new tests for each point above; `tools/anim/move.sh alice watch Alice_Basic_TinySpark` says PASS; a strip of one change (every 3 frames, smile and surprise, close) shows the parts arriving one after another.

## Slice 2: Alice's faces (data)

Files: `pipeline/alice/face_shapes.json`, `assets/characters/alice/alice_face.res`, her four timelines (only the `face` cues), `form-lists.md` if words are added.

- `surprised`: `Eye_Ha` 0.35, iris 0.75, brows 1, `Mouth_A01` 0.8 with `Mouth_Line02` 0.6 (sum above 1.0 is allowed only for this measured pair, H06 2.2).
- `half_smile`: swap the left and right brow (her left brow is 83 % hidden by the fringe, H09), and make it stronger: today it changes 0.9 % of the picture.
- `smug`: try the closed smirk `Mouth_Doya01`; the open one shows clenched teeth.
- `hurt`: lowered brows; one eye shut for a light hit, both for a heavy one.
- `neutral`: the small constant smile of H04 5.4, so she does not rest blank.
- New from H05: `oh`, `pleased`, `comic_pause`, `effort`, `calm_menace`, `relief`, `determined`, `wink`. Keep names in plain words.
- Move cues onto camera cuts (`cut`), as H02 5.3: the heavy's `wide_smile` from -104 to -106. One glance during the long hold of the wind-up.

## Slice 3: close-ups (shaders; after the style-fit work has released the toon files)

Brows drawn through the fringe at 0.6 (H09 5.4), a light of its own for a face in a close-up (H09 5.3, on a cut only), no hat shadow across the eyes, a brightness cap.

## Slice 4: mouths for the Star Rail heroes

17 mouth shapes copied from Raiden Shogun to Welt, Saber, Phainon and Mydei (`results/H06-scripts/transfer_shapes.py`), and a `FaceSet` for each. Needs the outline to keep face shapes (done in the style-fit plan, slice 1). Then I, U, E and O mixes for speech.

## Speaking mouths, Mydei and Gintoki (30 December)

- Each has `mouth` in `content/presentation/faces/<hero>.tres` and timings in `content/audio/mouth/<hero>.tres`. Voices that are
  already sound files: `python3 tools/voice/mouth_from_files.py <hero>` (again whenever a voice file is added or changed).
- Gintoki moves his face by bones, so his one speaking shape `Mouth_A01` is baked from the bone pose `mouth_talk` of
  `pipeline/gintoki/face_bones.json` by `pipeline/gintoki/mouth_shape.py` (run again if the model is rebuilt, then import and
  `tools/anim/face_bones.gd`).
- A still sheet of a speaking mouth: `MOUTH=<skin id> SAY=<voice file> tools/anim/face_sheet.sh ...` with columns `<expression>/<share>`.

