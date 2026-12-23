# From card rows to game files

Opened by steps 5, 6, 8 and 9. `<id>` = the hero's folder name.

| Card row | File |
|---|---|
| S | `content/presentation/camera/moves/<id>_ult.tres`, made by a tool |
| A, C, sound | `content/presentation/timelines/<id>_ultimate.tres` |
| P, V, W | `content/presentation/fx_schedules/<id>_ultimate.tres` |

## 1. Camera (step 5)

Write `pipeline/<id>/work/ult_shots.json`:

```
{"fps": 60, "hero_height": 1.7, "return_shot": "idle", "shots": [
 {"name": "1 face", "frames": 72, "anchor": "ACTOR", "from_head": true, "size_start": 2.83, "size_end": 2.83,
  "fov_start": 14, "fov_end": 14, "angle": 20, "height": 0, "look_height": 0, "roll": 0}]}
```

One entry per S row, except `game idle`. `frames` = end minus start. `angle` = 180 - yaw. The rest: [shots](shots.md).
`hold` (optional) = frames to stand still before the move starts.
Then add the move to `content/presentation/camera/camera_rig.tres`: one `[ext_resource ...]` line and one line
under `moves = {`, copied from `archer_ult_face`, with a new `id` number that no other line uses.

## 2. Timeline (step 6)

A **cue** says "at this frame, do this". Copy `content/presentation/timelines/archer_ultimate.tres`. Keep `fps = 60`:
card frame = cue frame, no halving. Then:

1. `id = &"<id>_ultimate"`; `contact_frame` = the first card frame without its minus.
2. `hits_in_turn = true` and `hits_in_rounds = true` stay.
3. Delete every cue block, then write the ones below, and list all of them in `cues = ...` at the bottom.
4. The `beat` blocks are only coloured bars in the editor: one per S row, start and end counted from 0.

| kind | frame | scope | name | Step |
|---|---|---|---|---|
| `charge` | first | 0 | - | 6 |
| `takeover` | first | 0 | - | 6 |
| `camera_move` | first | 0 | `<id>_ult` | 6 |
| `clip` | first | 0 | the kept clip, `custom/<Name>` | 6 |
| `number` | 0 | 1 | - | 6 |
| `camera_shot` | start of the `game idle` row | 2 | `idle` | 6 |
| `return` | same frame | 2 | - | 6 |
| `hitstop`, `shake` | 0 | 1 | see impact | 7 |
| `fx_schedule` | first | 0 | `<id>_ultimate` | 8 |
| `sfx` | card | 0, or 1 for the hit | see sound | 10 |

`G` rows (the hero moves or floats), `T` rows slower than 1, and a white flash need cues that do not exist yet.
When `docs/animation/cinematic-build-list.md` marks one **done**, its entry gives the line to write. `F` and `H`
rows (face, fingers): same place, "her smile" and "finger curls". Not done and no `B` row asks for it: put it in the report.

Scope: 0 once, 1 at every hit, 2 after the last hit.

```
[sub_resource type="Resource" id="cue_2"]
script = ExtResource("3")
frame = -246
kind = &"camera_move"
scope = 0
name = &"alice_ult"
```

5. In `content/skins/<id>_default.tres`: one `[ext_resource ...]` line, and under `timelines = {` the line
   `&"<id>_ultimate": ExtResource("tl_ult")`. Copy the look of the `<id>_heavy` line.

## 3. Effect schedule (steps 8 and 9)

Open `content/presentation/fx_schedules/archer_ultimate.tres` as the pattern. Two kinds of entry:

| Entry | Fields |
|---|---|
| ready-made effect | `preset` = a file name in `content/presentation/fx_presets/`; `palette`, `size`, `direction`, `weight` = words from `content/presentation/fx_picks.tres`; `at` = `"contact"`, `"contact+6"` or `"contact-24"` in card frames |
| own scene (prop, arena) | `scene`; `start` and `seconds` in **seconds from the first card frame**: (card frame - first frame) / 60; `attach` = a number |

`attach`: 0 hero, 1 target, 2 every enemy, 3 stage centre, 4 a bone (also `bone`), 5 camera, 6 enemies' centre,
7 weapon. An own scene disappears in one frame when its `seconds` end, so it must break apart by itself before.
`hide_arena = true` in the last block hides the arena for the whole schedule.
