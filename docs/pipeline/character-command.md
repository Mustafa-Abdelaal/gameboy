# `tools/pipeline.sh character <file>`: one command for any humanoid model (P20)

> **Read this first**
> One command that takes any humanoid model file that is NOT from Star Rail to a fighter that plays in rehearsal.
> It reuses the existing pipeline commands, the shared move library and the hit-mark, cloth and body tools of the Star Rail
> runner. Star Rail heroes keep `tools/pipeline.sh hsr` (`hsr-one-command-design.md`). The code is `tools/pipeline/character.py`;
> its choices (which move set goes with which weapon) are in `tools/pipeline/character_defaults.json`; its tests are
> `tools/pipeline/test_character.py`. Proven 2026-12-18 on Gintoki as the scratch id `p20_probe` (later removed).

Words used here:
- **Question:** a choice only a person can make. The command prints it, saves where it stopped and exits with code 3.
  You answer with `--answer key=value` and run the same command again.
- **Failure:** a broken tool. Exit code 1, with the end of the log and a hint.
- **Shared move set:** a ready-made set of moves for a weapon kind (`docs/pipeline/shared-moves.md`).
- **Manifest:** `pipeline/<id>/manifest.json`, the record of every choice for the model. Answers are saved there as
  `decided_by: owner`, and no later run overwrites them.

## How to run it

```
tools/pipeline.sh character "inbox/some_model.glb" --id mira
tools/pipeline.sh character mira --answer drop=none --answer facing=front      (resume by id, or the file again)
tools/pipeline.sh character mira --from moves                                   (redo a step and the ones after it)
tools/pipeline.sh character mira --only check
```

The file may be `.glb`, `.gltf`, `.fbx`, `.blend` or `.obj` (it is copied into `inbox/<id>/`). The id defaults to the file name.
Steps already done are skipped (progress: `pipeline/<id>/character_state.json`). `--verbose` shows the chatter of the old commands.
The end is a report: `pipeline/<id>/work/character_report.md` (ready check, motion meter, board row, sheets, every step with its notes).
Everything the command writes is real game content, so run `tools/pipeline.sh character` on a scratch id first when unsure
(scratch goes to `trash/` with `tools/cleanup.sh`).

## The steps

Times are from Gintoki on this machine (software renderer): about 10 minutes the first time, 7 when redoing from `moves`.

| # | Step | What it does | Time |
|---|---|---|---|
| 1 | inspect | Makes the manifest (copies the file into `inbox/`), runs Blender's check, draws `inspect_renders/front.png`, guesses the turn from the facing text, lists pieces that may be junk | 3 s |
| 2 | rig | Skeleton present: `convert`, and for own bone names it proposes `bonemap.json` and asks you to confirm. No skeleton: `prep`, then the Mixamo question, then `attach` | under 1 s |
| 3 | import | Godot import with the humanoid bone map, model scene | 18 s |
| 4 | textures | Counts colour pictures in the model. No toon look (see gaps) | instant |
| 5 | anims | The 9 standard clips, number checks, the skin file | 10 s |
| 6 | stock | The 38 stock clips (stock library) | 170 s |
| 7 | body | Body profile `content/body_profiles/<id>.tres`, needed to fit the shared moves to this body | 4 s |
| 8 | cloth | Finds loose hair, skirt, belt, pendant, ribbon and cape bones by NAME, writes `cloth.json`, runs `cloth_setup.py` and links the cloth into the skin | 4 s |
| 9 | moves | Picks the weapon kind, applies the shared move set with `apply_move_set.sh --write` (every move fitted to the body): idle, basic, light, heavy, hit, stagger, defeat, victory, and an ultimate | 80 to 125 s |
| 10 | marks | Finds the blows in each attack clip with `detect_hits.sh`; a blow scoring under 0.5 is called a guess in the report | 18 s |
| 11 | data | `make_character.sh` with Archer's stats and the move templates that match the clips' blow counts, then `pending_roster = true` | 4 s |
| 12 | check | Ready check, board row, motion meter on basic, heavy and ultimate, three sheets (invisible capture), the report | 280 s |

The check step does not run `tools/verify.sh` (it takes minutes): run it yourself at the end; it must print `RESULT: PASSED`.

## The questions

| Key | Asked when | Answer |
|---|---|---|
| `drop` | The check found pieces that float below the feet or stick out far (a scooter, food, a stand; also a weapon or hair, so the list is long and the owner decides) | `none`, `all`, or part of the node names, comma separated |
| `facing` | Never asked. `front.png` is looked at by a person: a face means fine, the back of the head means answer it | `front` or `back` |
| `mixamo` | The model has no skeleton: the exact Mixamo clicks are printed | the path of the rigged FBX |
| `bonemap` | The model has its own bone names: the key bones with their positions are printed with automatic checks (left and right on opposite sides, hip above knee above foot, shin about as long as the thigh, head above hips) | `yes` when the map is right; otherwise edit `pipeline/<id>/bonemap.json` first |
| `textures` | The model has no colour pictures at all | `none` to go on |
| `weapon` | No node or bone name says what he holds (a name must START with `sword`, `katana`, `blade`, `staff`, `spear`, `bow`, `gun` and so on; `elbow` is not a bow) | `sword`, `two_handed_sword`, `dual_blades`, `staff`, `spear`, `bow`, `gun`, `none` |
| `set` | Never asked. Use it to override the move set the weapon kind gives | for example `sword_basic,ultimate=saber_ultimate` |

The weapon kind gives the move set and the ultimate (file `character_defaults.json`): sword and two-handed sword use `sword_basic`
with Saber's ultimate; dual blades use `sword_basic` with Archer's; staff and spear use `staff_basic` with Welt's; bow and gun
use the unarmed set with Mydei's ultimate (there are no ranged moves yet); none uses `brawler_basic`. The shared sets do not
include an ultimate, so one is always added from a hero.

Gintoki asked three things: which pieces to drop (answered: the scooter, dango pile and parfait cups, S_SKIN.017 to .023),
is the bone map right (it matched the hand-checked map exactly: 52 of 52), and which weapon (sword).
The picture check said back of the head, so `facing=back` (turn 180 degrees), as his old manifest already had.

## Known gaps

- **No toon look.** `toon_setup.py` knows Star Rail's texture set only. A model keeps its imported materials. A shared toon
  preset for any texture set is the next piece of work.
- **No textures from a folder.** A model whose pictures are not inside the file gets flat colours (the `textures` question
  only accepts that).
- **Cloth by name only.** Bones named `hair`, `skirt`, `belt`, `pendant`, `ribbon`, `cloak`, `cape` are found. Helper bones with numbered
  names (Gintoki's `OPTION_12`) are not, so he got no cloth physics. Put the right `roots` pattern in `pipeline/<id>/cloth.json`
  and run `--from cloth`.
- **No weapon is attached.** The model's own weapon mesh stays where the file put it. There is no grip bone, scabbard or
  hit effect socket, and nothing makes a bow or gun fire. `tools/pipeline.sh hsr` has the weapon step for Star Rail only.
- **Move fit is a guess on odd bodies.** Gintoki's stock-based moves show bone-jump faults in the motion meter (the left lower arm at the first
  frames, the hips in the ultimate). The shared moves carry the same note ("not looked at on broad bodies yet"). Look at the sheets.
- **Hit marks are guesses.** Four of the blows (light, heavy twice, ultimate) scored under 0.5; the report lists them.
- **Facing is a human check.** The text from the inspect step is a guess; look at `front.png`.
- **The assist and support slots** get template moves but no clips (the shared sets have none for them).
- **`docs/assets.md`** gets no row: add the source, author and license by hand (the ready check warns).
- **No `exclude_bones` for cloth in the shared moves.** `apply_move_set.sh` does not pass the cloth bones, so cloth bones are keyed by the clips.
- **Sheets and the rehearsal look are manual.** To watch him fight, run
  `tools/move_strip.sh /tmp/x.png <id> ultimate 150` (invisible; rehearsal needs the character file, which this command wrote).
- **Not in the run roster.** `pending_roster = true` keeps him out of runs; set it to `false` and add the roster row when the
  owner has judged the feel.

## Where things go

`inbox/<id>/` the original; `pipeline/<id>/` manifest, bone map, cloth.json, logs, work files and the report;
`assets/characters/<id>/` imported model, clips and libraries; `content/skins/<id>_default.tres`, `content/characters/<id>.tres`,
`content/moves/<id>_*.tres`, `content/body_profiles/<id>.tres`, `content/clip_marks/<id>.tres` and
(with cloth) `content/presentation/<id>_cloth.tres`. All numbers are in those `.tres` files: Archer's stats and move templates are
copies and the owner tunes them.
