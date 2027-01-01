# Porting animations from other games

Three commands. Run them from the repo folder. None of them opens a window (pictures are drawn invisibly with
the Linux Godot, about a minute each time). Pictures and logs go to `reports/` (git-ignored).

## 1. `tools/anim/match_bonemap.py <file> <id>`: which bone is which

```
python3 -I tools/anim/match_bonemap.py inbox/welt_clips/welt_all_clips.glb welt
```
Reads the skeleton of a `.glb` (or `.fbx`, through headless Godot) and compares its bone names with the templates in
`tools/anim/bonemaps/` (`hsr_unity`, `bip001` for Genshin, `mixamo`, `jstars`, `sonic_rig`, `ue_mannequin`).
- **MATCHED**: it writes `pipeline/<id>/bonemap.json` with `"checked": true` and `"source": "template:<name>"`. Nothing to confirm.
  (It also checks that the left and right arms are on opposite sides and that each knee sits between hip and ankle.)
- **NO TEMPLATE MATCHED** (exit code 3): it writes a guess with `"checked": false` and says what is missing. Look at the
  arm and leg lines, fix them, set `"checked": true`. Then copy the file to `tools/anim/bonemaps/<name>.json` so the next pack
  with this skeleton is automatic (a template only needs the humanoid-name-to-bone-name table in `"map"`).
- `--out file.json` writes somewhere else (for tests). `--template NAME` tries only that template.

## 2. `tools/anim/port_pack.sh <id> <file or folder>`: a whole pack

```
tools/anim/port_pack.sh alice inbox/welt_clips/welt_all_clips.glb --only Ani_StandBy,Ani_Hit_L --loop-auto
tools/anim/port_pack.sh alice "inbox/mixamo_pack" --share
```
Source: a `.glb`/`.fbx` with one or many clips, a folder of them, or a folder of Unity `.anim` files (converted first; they need
the model they were made for: `--rig pipeline/<model>/work/<model>_rigged.glb`). It matches the bone map, imports every clip in one
Godot run per file, runs the number checks, and draws overviews (`reports/port_pack/<id>/overview_1.png`, ...: one row per clip,
four frames, name, length and verdict). Then it prints a table: clip, length, loop, QA, notes.
- The bone map each source was read with is saved as `pipeline/<id>/bonemaps/<source file>_bonemap.json` (git saves it; `reports/` is not saved).
  Check all saved maps with `python3 -I tools/pipeline/check_bonemaps.py`.
- `--only A,B` only these clips (animation name or final clip name). `--library NAME` imports into another library than `imported`.
- `--loop-auto` makes clips loop when the name says so (`...Loop`, idle, standby, run, walk). Clips with run, walk, turn, step in the
  name are always imported without root motion (they stay in place).
- `--share` adds each **PASS** clip to `content/animation_catalog/shared_clips.json` and copies its source into
  `assets/animations/shared/<pack>/` (the whole source file, once per pack, plus its bone map). Your stock list is untouched.
- `--bonemap file.json` uses a bone map you checked yourself.
- PASS = no problem. WARN = look at the picture (a WARN is often fine: falls tilt the hips). FAIL = the clip is broken (knee bends backwards,
  spine bent more than 70 degrees, NaN). "barely moves" = an empty clip (HSR `Adv_Ani_*` clips are like that) or a very quiet idle.
- What to do with a FAIL: look at its row in the overview. Try `--source-turn-y` through `tools/anim/import_clip.sh` for a character
  that faces the wrong way, or leave the clip out with `--only`. "bone map NOT matched" means command 1's NO TEMPLATE case.

When the file has the same skeleton as the character, the helper bones (twist bones, hair, coat, props) keep their positions and
scales, turned into our model's bone axes. To fix an older library without touching its other tracks, import into a scratch library and
copy over only the non-Hips position and scale tracks (`pipeline/flame_reaver/reimport_clips.gd`).

## 3. `tools/anim/ready_check.sh <id>`: can it go into the game?
```
tools/anim/ready_check.sh gintoki
```
Prints PASS / WARN / FAIL for: the model scene loads and has an AnimationPlayer; the skin `content/skins/<id>_default.tres` exists;
every clip the skin names exists; the number checks on those clips; hit marks for the attack clips (`content/clip_marks/<id>.tres`
or `_stock.tres`; missing = WARN); a row for the character in `docs/assets/<id>.md` (or another file in `docs/assets/`). It ends with `READY`, `READY (with warnings)` or
`NOT READY`, and makes `reports/ready_check/<id>/slots_1.png` (one frame of each slot clip, labelled with the slot name).
- FAIL on "model scene": run `tools/pipeline.sh model <id>`. FAIL on "skin": `tools/pipeline.sh wire <id>`.
  FAIL on "clip ...": the skin names a clip that is not in the model's libraries; fix the name in the skin or import the clip.
  FAIL on "QA ...": look at that clip in the picture and fix or replace it.

## Bringing in a Blitz3D model (`.b3d`), done for Shadow

Blender cannot open `.b3d`. `pipeline/sonic/shadow_b3d.py` reads it (`b3d_reader.py`) and writes the `.glb` itself.
- Blitz3D is left-handed. Mirror ONE axis (the one that keeps the face at +Z and his left hand at +X) and swap two corners of
  every triangle. Its bone rotations are stored the other way round: negate `w`. Check by numbers: every vertex should be close
  to the bone that moves it most (0.09 m here when right).
- Rename the main bones to the names of the character you already have, and his bone map and every clip fit: no clips to cut.
- Parts posed by the other game's code look wrong at rest (eyelids shut) and effect meshes are baked in (jet flame balls): leave them out.
- Picture paths inside the file are wrong: match by file name. The game's toon shader has no see-through, so a see-through
  picture (chest fur) has to be laid over the colour behind it.
- The quick copy that captures read from leaves `pipeline/` out, so a capture script kept there must run on the folder itself
  (`pipeline/sonic/shadow_shots.sh`).
