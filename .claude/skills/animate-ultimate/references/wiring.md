# Which file comes from which row

For looking things up. `tools/ult/ult.sh <id> wire` writes all of it; nobody edits these files by hand.
`<id>` = the hero's folder name.

| Card row | File | What is in it |
|---|---|---|
| S | `content/presentation/camera/moves/<id>_ult.tres`, plus two lines in `content/presentation/camera/camera_rig.tres` | the camera's path; `set_view` = a camera of the set |
| C, G, E, F, P, T, D, W, N | `content/presentation/timelines/<id>_ultimate.tres` | **cues**: "at this frame, do this" |
| V | `content/presentation/fx_schedules/<id>_ultimate.tres` | which effect starts when and where; `most_frames` = gone at the cut its row ends on |
| nothing, `wire` adds it | `content/presentation/timelines/<id>_ultimate.tres` | the short dim and the hero's name over the first frames (`name_card` in `tools/ult/shots.json`); a game test asks for it on every hero |
| W `stage dark` | `content/presentation/<id>_ultimate_takeover.tres`, `content/lighting/<id>_ultimate.tres` | the dark stage and the light on her |
| all | `content/skins/<id>_default.tres` | the lines that make the skin use the above |

- The two light files are written **once**, copied from Alice's. After that `wire` leaves them alone: they are the one place where
  a colour or strength of light may be changed by hand, if the card or the owner gives it.
- The numbers behind the words (shot sizes, eases, limits) stand in `tools/ult/shots.json`.
- The first `wire` keeps the old state in `pipeline/<id>/work/before_wire/ultimate/`. `unwire` needs that folder.
- Until the clip `custom/<Name>` is saved, the hero plays her old clips. Run `wire` again after `move.sh keep`.
- Cue frames are 30 a second and count the game's own time; the card (and `contact+28` of an effect) counts 60 a second. The command converts.
- More than one hit in `content/moves/<id>_ultimate.tres`: everything is timed from the first one, the later numbers pop up right
  after it, and the flash belongs to the last.
