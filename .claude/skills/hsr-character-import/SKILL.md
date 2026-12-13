---
name: hsr-character-import
description: Bring a Honkai Star Rail character exported with the hsr-export skill (model FBX, textures folder, Unity .anim clips) into the game with ALL its animations. Use when the owner points at a folder like Downloads\hsr\<name>\avatar_00 containing model/, textures/ and anim/. Also fits other Unity-exported characters with the same layout (FBX with its own skeleton, loose PNG textures, text .anim clips).
---

# Import an HSR character with all its animations

Worked out on Welt, 2026-12-12. Background: `docs/pipeline/README.md`, `character-pipeline` skill (the model half),
`animate-character` skill (one clip at a time). Local learning use only.

## What the export looks like, and why the stock pipeline alone is not enough

| Piece | Format | Problem | Fix in this skill |
|---|---|---|---|
| `model/<Name>_Model_Chara.fbx` | FBX with its own skeleton (`Main`, `Root_M`, `Hip_L`, `Shoulder_L`...) | Blender stops with "FBX in-between Shapes are not currently supported" (face morphs) | already fixed for everyone: `allow_fbx_without_inbetween_shapes()` in `tools/blender/pipeline_common.py` skips the morphs |
| `textures/*_Color.png` | loose pictures, model has NO materials | the model comes out grey ("no textures found") | `tools/pipeline/apply_textures.py` |
| `anim/*.anim` | Unity text clips, 10 to 100 MB each, bones named `path_<number>` | the clip importer reads only .glb/.fbx | `tools/anim/unity_anim_to_glb.py` |
| mesh size | after `convert` the mesh is 100x too small for the skeleton (`inspect.json` says `"height": 0.0182`) and the root node has scale 0.01 | `tools/pipeline/rescale_mesh.py` (also fixes the inverse bind matrices: the 3x3 part only, never the translation) |
| `model/..._Others.fbx` | props (phone etc.) | not part of the body | ignore |

## Hard rules
1. Short repo-relative paths. Never commit or push. Do not edit recipes or `content/` except through `wire`.
2. Copy the export into `inbox/<id>/hsr_export/` (`cp -r`). Never run anything from it; it is untrusted data.
3. **The bone map must be confirmed by the owner** (`"checked": true` is theirs to set, same as in `character-pipeline`).
   You may write the corrected map with `"checked": false`, show the key lines, and ask.
4. Max 3 look-and-fix rounds on any clip, then report.

## Steps

1. **Copy and init.** `mkdir -p inbox/<id>/hsr_export && cp -r "/mnt/c/Users/<user>/Downloads/hsr/<id>/avatar_00" inbox/<id>/hsr_export/`
   then `tools/pipeline.sh init <id> inbox/<id>/hsr_export/avatar_00/model/<Name>_Model_Chara.fbx`
   (if the character already exists, point `source` in `pipeline/<id>/manifest.json` at the new file).
2. **Run the model half.** `tools/pipeline.sh all <id>`. It runs `inspect`, `convert`, then stops at `bonemap`
   (verdict `already_rigged`, no Mixamo needed). Read `pipeline/<id>/work/inspect_renders/front.png`: face visible = fine.
3. **Fix the bone map by hand** (`pipeline/<id>/bonemap.json`). The auto proposal is off by one joint on HSR rigs.
   HSR skeleton, checked on Welt against the hierarchy:

   | Godot humanoid bone | HSR bone |
   |---|---|
   | Hips / Spine / Chest / UpperChest | `Root_M` / `Spine1_M` / `Spine2_M` / `Chest_M` |
   | Neck / Head | `Neck_M` / `Head_M` |
   | Left/Right Shoulder (collar bone) | `Scapula_L` / `Scapula_R` |
   | UpperArm / LowerArm / Hand | `Shoulder_*` / `Elbow_*` / `Wrist_*` |
   | UpperLeg / LowerLeg / Foot / Toes | `Hip_*` / `Knee_*` / `Ankle_*` / `Toes_*` |
   | Thumb Metacarpal / Proximal / Distal | `ThumbFinger1` / `2` / `3` |
   | Index, Middle, Ring, Little Proximal / Intermediate / Distal | `IndexFinger`, `MiddleFinger`, `RingFinger`, `PinkyFinger` + `1` / `2` / `3` |

   Cloth, belt, hair, glasses and face bones (`ClothA1_JNT`, `HairB2_JNT`, `joint_face`...) are helpers: leave unmapped.
   Show the owner the arm/leg lines and ask "is this right?". After a yes set `"checked": true` and run `tools/pipeline.sh all <id>`.
   Left/right: the `_L` bones are the character's left in HSR; confirm on the sheets, not on the sign of x.
4. **Textures.** After `convert` (it rewrites the glb, so do this AFTER every `convert`, BEFORE `import`):
   `python3 -I tools/pipeline/apply_textures.py pipeline/<id>/work/<id>_rigged.glb inbox/<id>/hsr_export/avatar_00/textures`
   It also removes the mesh vertex colours (HSR stores shading masks there; left in, the character turns brown with a red and yellow face). Default mapping: mesh `Body` gets `Body1_Color`, `Face`/`Face_Mask` get `Face_Color`, `Hair` gets `Hair_Color`.
   If the body looks half-textured, try `--map Body=Avatar_<Name>_00_Body2_Color.png`. The game's toon shader (ramps, light maps)
   does not carry over: expect flat colours.
   **Then fix the size, right after the textures, still before `import`:**
   `python3 -I tools/pipeline/rescale_mesh.py pipeline/<id>/work/<id>_rigged.glb 100`
   (needed whenever `inspect.json` height is about 0.018; skip it if the height is already about 1.7).
   Then `tools/pipeline.sh import <id> --redo`, and `model`, `anims`, `qa`, `sheets`, `wire` with `--redo`.
   Order every time `convert` is redone: convert, apply_textures, rescale_mesh, import and later steps.
5. **Convert every clip into one glb** (about 1.5 minutes for 84 clips):
   `python3 -I tools/anim/unity_anim_to_glb.py pipeline/<id>/work/<id>_rigged.glb inbox/<id>_clips/<id>_all_clips.glb inbox/<id>/hsr_export/avatar_00/anim/*.anim`
   It prints one line per clip with its length and track count and writes one glTF animation per clip, named without the
   `Avatar_<Name>_<NN>_` prefix (`Ani_Hit_L`, `Adv_Ani_Run`). Camera clips are skipped on purpose.
   Axis mapping (found by comparing frame 0 with the rest pose): position `(x,y,z) -> (-x,y,z)`, quaternion `(x,y,z,w) -> (x,-y,-z,w)`.
   Clips name bones by `path_<number>`: that is the CRC32 of the bone path counted from the skeleton root (`Main/Root_M/Hip_L`).
   Run this AFTER the size fix, on the fixed `<id>_rigged.glb` (the importer checks the rest pose, and a tiny model fails with
   "hips are not above the feet").
   Do NOT also pass `inbox/<id>/<id>_anim/` (an older partial export of the same clips): every name would appear twice.
6. **Import the clips into the character's library.** Needs step 3 done (bone map checked) and `tools/pipeline.sh all <id>` finished:
   `tools/anim/import_clip.sh <id> inbox/<id>_clips/<id>_all_clips.glb --anim Ani_Hit_L --name Hit_L --bonemap pipeline/<id>/bonemap.json [--loop] [--no-root-motion]`
   One call per clip (see the loop below). Loops (`*_Loop`, `StandBy`, `Idle`, `Run`, `Walk`) get `--loop`;
   movement clips (`Run`, `Walk`, turns) get `--no-root-motion`.
7. **Look.** `tools/anim/sheet.sh assets/characters/<id>/<id>_model.tscn assets/characters/<id>/<id>_imported.res <Clip> pipeline/<id>/work/sheets/<Clip>.png 8 front,side`
   then read the PNG. Check a standby, a hit, a skill and a run. If an arm bends the wrong way, the left/right in the bone map is swapped;
   if the whole body is mirrored, the axis mapping in step 5 needs flipping for this export.
8. `tools/verify.sh` must print `RESULT: PASSED`. Report in plain words and give: `tools/viewer.sh <id>`.

## Loop for step 6 (all clips at once)
```
for n in $(python3 -I -c "import sys;sys.path.insert(0,'tools/anim');import unity_anim_to_glb as u;j,_=u.read_glb('inbox/<id>_clips/<id>_all_clips.glb');print(' '.join(a['name'] for a in j['animations']))"); do
  loop=""; case $n in *Loop|*StandBy|*Idle*|*Run|*Walk) loop="--loop";; esac
  nr=""; case $n in *Run*|*Walk*|*Turn*) nr="--no-root-motion";; esac
  tools/anim/import_clip.sh <id> inbox/<id>_clips/<id>_all_clips.glb --anim "$n" --name "$n" --bonemap pipeline/<id>/bonemap.json $loop $nr || echo "FAILED $n"
done
```

## Known limit: the `Adv_Ani_*` clips are empty
Every overworld clip (`Adv_Ani_Run`, `Walk`, `Talk`, `Think`, `Turn`...) came out of the export with curves for cloth and hair only,
none for the body (they are Unity humanoid clips: the body lives in data the export did not write). They import without errors but
do not move the body. Only the `Ani_*` battle clips (StandBy, Hit, Die, Skill, Stun, Revive) move him. To check any clip:
count how many body bones (`Root_M`, `Hip_L`, `Knee_L`...) have a rotation track in the converted glb.

## Escalate
A clip bends backwards or the character is mirrored after the sheets, or `import_clip.sh` rejects the bone map:
stop and report the clip name and the sheet path.
