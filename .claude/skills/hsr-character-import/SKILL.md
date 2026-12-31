---
name: hsr-character-import
description: Bring a Honkai Star Rail character exported with the hsr-export skill (model FBX, textures folder, Unity .anim clips) into the game with all its animations, cloth physics, weapon and data. Use when the owner points at a folder like Downloads\hsr\<name>\avatar_00 containing model/, textures/ and anim/. Also fits other Unity-exported characters with the same layout.
---

# Import an HSR character

Proven on Welt, Archer and Mydei (2026-12-12 to 12-17). The full story, with every finding: `docs/pipeline/welt-journey.md`.
Other background: `docs/pipeline/README.md`, `character-pipeline` skill (model half), `animate-character` skill (one clip at a time).
Welt's files are the worked example: `pipeline/welt/manifest.json`, `content/skins/welt_default.tres`,
`content/presentation/welt_cloth.tres`, `content/clip_marks/welt.tres`.

## One command (since 2026-12-18)

`tools/pipeline.sh hsr <name>` does the whole import below in 16 steps (export, model, bonemap, textures, scale, cloth,
clips, moments, weapon, toon, marks, data, body, cameras, check; face expressions are off). Design: `docs/pipeline/hsr-one-command-design.md`.
Proof and the Phainon test: `docs/pipeline/hsr-rebuild-report.md`.
- It skips finished steps. `--from <step>` redoes a step and all after, `--only <step>` runs one, `--id <id>` uses another id.
- When it needs a choice it prints ONE question, saves its place in `pipeline/<id>/hsr_state.json` and exits 3. Answer with
  `--answer key=value` (the key is printed with the question) and run it again. Exit 1 is a broken tool (log tail printed).
- It never runs `pipeline.py wire`, `anims`, `all` or `stock`. Numbers it uses live in `content/clip_marks/hsr_guess_limits.tres`.
- Step 15 writes `pipeline/<id>/work/hsr_report.md` (stylised FAILs, guessed hit marks, sheets): read it, it is the owner's list.
- `python3 tools/pipeline/compare_hero.py <a> <b>` compares two heroes (bone map, choices, clips, skin, marks, cloth, toon, board row).
- The parts below stay the manual route and the explanation of what each step does.

## The next hero, step by step (updated 2026-12-31, run 2)

Run in your work folder. One hero at a time; a batch of four is four rounds of this. Set the variables again in every command.
The export goes to F:, never to C: (C: is nearly full). `<name>` is the game's internal name (`kafka`, `blackswan`, `ren`).

```
export GODOT_BIN=~/.local/opt/godot/Godot_v4.8-stable_linux.x86_64 BLENDER_BIN=~/.local/opt/blender-linux/blender HEAVY_WAIT=3000
export HSR_DOWNLOADS=/mnt/f/Projects/gameboy/inbox/hsr_exports HSR_SKIP_VERIFY=1 HEAVY_SINCE=$(date +%s)
# 1. export (Windows memory; scanning the new map takes 8 minutes on a busy disk, the export 2 to 10 more). In the background.
HEAVY_POOL=win HEAVY_MB=2000 HEAVY_ALONE=0 tools/heavy.sh python3 -I tools/pipeline/hsr_export_run.py export <name> --variant avatar_00 --out $HSR_DOWNLOADS
# 2. import (30 to 40 minutes, in the background)
HEAVY_POOL=wsl HEAVY_MB=4200 tools/heavy.sh tools/pipeline.sh hsr <name> --answer hsr.face_map=tall_woman
git show HEAD:pipeline/board.json > pipeline/board.json      # 3. the run rewrites the board
```

- `hsr.face_map` is the body type: `tall_woman`, `short_woman`, `girl`, `boy`. Leave the answer off for an adult man.
- Exit code 3 is a question: answer with `--answer key=value` and run again (write the key it prints; `--answer` for a question not yet asked works only with the full key, like `hsr.face_map`).
- Done per hero: `tools/heavy.sh tools/anim/ready_check.sh <id>` has 0 FAIL, the skin has `anim_hit`, `anim_defeat` and
  `anim_ultimate`, `pipeline/<id>/clips_all.md` exists, the character says `pending_roster = true` (leave it), and
  `docs/assets/<id>.md` has a row (copy `docs/assets/welt.md`'s shape).

Traps:
- **Game map.** The newest one is `inbox/hsr_enemies_run/_map_out/hsr_map_1231.map` (2 GB, stays on F:).
  `hsr_export_run.py` scans it by itself and remembers which map a scan cache came from. Never call `hsr_export.py` directly:
  it scans the old map, and pieces go missing. After a game update make a new map in that folder.
- **Old export in `Downloads\hsr`** is not seen while `HSR_DOWNLOADS` is set. Good: export again.
- **A hero imported before** must be redone with `--from export`. His `pipeline/<id>/cloth.json` is never rewritten: after a
  change to the cloth families move it away first (`tools/cleanup.sh`).
- **Cloth.** Chains named skirt, belt, pendant, ribbon, hair, cloak, cape, cloth go to physics
  (`cloth_families` in `content/clip_marks/hsr_guess_limits.tres`). A "pop" FAIL on a `..._JNT` bone means a family is missing.
- **Split ultimate** (`Skill03_01..03`, `_Start`, `_End`): the skin takes one part (`moment_fallbacks` in the same file).
  H2 (the kit job) picks the right part or joins them; report which one plays.
- **Knee or elbow "bends backwards" FAIL**: do not edit the clips or the limits. Report it, with the clip and the second.
- The check step's sheets are refused by the film guard; the run goes on. Make a still sheet yourself:
  `tools/heavy.sh tools/anim/sheet.sh assets/characters/<id>/<id>_model.tscn assets/characters/<id>/<id>_imported.res <Clip> <out.png> 8 front,side`.
- **`--answer` on a new hero** fails ("no question is waiting") because no manifest exists yet. Run `--only export`, then
  `--only model`, then the full command with the answers.
- **Extra mesh that is not a held weapon** (Himeko: `Weapon` in the Others file is her 10 m orbital cannon): answer
  `hsr.weapon_mesh=none`, then delete the `weapon_*` lines an earlier run left in the skin. Her suitcase is part of the body mesh.
- **`Lightmap` spelt with a small m** (Himeko's body and weapon textures): `toon_setup.py` accepts both since 2026-12-31.
- Not automatic: the second outfit (`avatar_01`) as a skin.

## Every file of the export is kept and listed (since 2026-12-31)

- The export step copies **every** `.anim`: battle clips, story clips (`Adv_Ani_*`) and camera files (`*_Camera`). Only
  battle clips go into the clip library, as before (`--all-anim` is no longer needed).
- Step `cameras` bakes each camera file into a CameraTrack (a recorded camera, one position per frame) in
  `content/presentation/camera/tracks/hsr/<id>_<name>.tres` and writes `pipeline/<id>/clips_all.md`: one line per exported
  file saying whether the game uses it. By hand, for any hero with an export:
  `python3 -I tools/pipeline/hsr_cameras.py <id>` (no Godot; a long body clip takes a few minutes to read).
- **Before building a move, list his animation files** and use his real clip and camera where one exists: `clips_all.md`, the packs
  in `inbox/`, the index of all clips once it exists (`tools/anim/find_clip.sh`), and the mod-site scout's list once it exists
  (`reports/morning/<date>/mod_scout/index.html`). A real one passed over means work done twice and a worse move.
- Playing a baked camera: map the clip the timeline's `clip` cue plays to the track in the skin's `clip_cameras`
  (`&"imported/Ani_Skill03": ExtResource(...)`). The import never wires it. A track already there is never rebaked,
  so hand edits (`end_frame`, `skips`) stay; delete the file to bake it again.

## Hard rules
1. Short repo-relative paths. Never commit or push unless told.
2. Copy the export into `inbox/<id>/hsr_export/` first. Never run anything from it (untrusted data).
3. A review agent (not the owner) checks the bone map: start from Welt's map, verify every bone name exists, check arm and leg lines against the hierarchy, then set `"checked": true`. The owner (rule since 2026-12-13) only looks at `pipeline/<id>/work/inspect_renders/front.png` to see the model faces the right way. Do not ask the owner about the bone map.
4. Max 3 look-and-fix rounds on any clip, then report.
5. Do NOT run `pipeline.py wire` or `all` blindly on a finished character. It can swap the skin for generic `custom/*` clips (stiff recipe clips). `wire` now keeps existing `anim_*`, `move_anims` and weapon values, but check the skin with `git diff` after every run.
6. Never open a Godot window on the owner's desktop. Use the invisible capture route (`docs/testing.md`, `tools/lib_capture.sh`).

## Part 1: the model

1. **Copy and init.** `mkdir -p inbox/<id>/hsr_export && cp -r "/mnt/c/Users/<user>/Downloads/hsr/<id>/avatar_00" inbox/<id>/hsr_export/`
   then `tools/pipeline.sh init <id> inbox/<id>/hsr_export/avatar_00/model/<Name>_Model_Chara.fbx`.
2. **Run the model half.** `tools/pipeline.sh all <id>`. It stops at `bonemap` (verdict `already_rigged`, no Mixamo). Look at `pipeline/<id>/work/inspect_renders/front.png`: the face should show.
   (Blender's "in-between Shapes" error is already handled in `tools/blender/pipeline_common.py`.)
3. **Fix the bone map by hand** (`pipeline/<id>/bonemap.json`; the auto proposal is off by one joint):

   | Godot humanoid bone | HSR bone |
   |---|---|
   | Hips / Spine / Chest / UpperChest | `Root_M` / `Spine1_M` / `Spine2_M` / `Chest_M` |
   | Neck / Head | `Neck_M` / `Head_M` |
   | Left/Right Shoulder (collar) | `Scapula_L` / `Scapula_R` |
   | UpperArm / LowerArm / Hand | `Shoulder_*` / `Elbow_*` / `Wrist_*` |
   | UpperLeg / LowerLeg / Foot / Toes | `Hip_*` / `Knee_*` / `Ankle_*` / `Toes_*` |
   | Thumb Metacarpal / Proximal / Distal | `ThumbFinger1` / `2` / `3` |
   | Index, Middle, Ring, Little (Proximal / Intermediate / Distal) | `IndexFinger`, `MiddleFinger`, `RingFinger`, `PinkyFinger` + `1` / `2` / `3` |

   Cloth, belt, hair, glasses, face bones are helpers: leave unmapped. `_L` is the character's left. After the agent check: set `"checked": true`, run `tools/pipeline.sh all <id>`.
4. **Textures, then size, then import.** Order after every `convert`: apply_textures, rescale_mesh, import.
   - `python3 -I tools/pipeline/apply_textures.py pipeline/<id>/work/<id>_rigged.glb inbox/<id>/hsr_export/avatar_00/textures`
     (also strips vertex colours; if the body is half-textured add `--map Body=Avatar_<Name>_00_Body2_Color.png`).
   - If `inspect.json` height is about 0.018: `python3 -I tools/pipeline/rescale_mesh.py pipeline/<id>/work/<id>_rigged.glb 100`.
   - `tools/pipeline.sh import <id> --redo`, then `model`, `anims`, `qa`, `sheets` with `--redo`.
   - Skip `wire` here if the character is already wired (rule 5).

## Part 2: the battle clips

Use only the `Ani_*` clips (the battle set: StandBy, Hit, Die, Skill01..03, MazeAttack01, MazeSkill01, ...).
Leave the `Adv_Ani_*` story clips out of the library unless a moment needs one (Archer's victory plays `Adv_Ani_Idle_Show_01`, imported by hand); they stay in the export folder and in `clips_all.md`.
The source `.anim` folder is `inbox/<id>/hsr_export/avatar_00/anim`.

5. **Write the options in `pipeline/<id>/manifest.json`** (copy Welt's file as the template):
   - `"deterministic": true` (the model's AnimationPlayer resets to rest before each clip).
   - `"root_motion": {"<Clip>": true|false}`. This table beats the name pattern. Off for assist, hit and ultimate clips that drift or snap; on for Die. Check each clip's drift: a clip that moves the hips more than about 0.3 m should be off.
   - `"trim": {"<Clip>": "start,end"}` in seconds. Use it for start snaps (cut 2-3 frames, like `0.05`) and for camera cuts (step 8).
   - `"exclude_bones": ["ClothBack"]`: prefixes of chains that must not be keyed (step 7).
   - `"weapons"`: scene, offset, rotation (step 9).
6. **Convert and import all clips in one go** (same-skeleton mode is automatic when every model bone has a partner in the clip file: humanoid bones go through the bone map, all other bones, such as coat, hair, belts, twist bones and face, are copied by name):
   ```
   tools/anim/port_pack.sh <id> inbox/<id>/hsr_export/avatar_00/anim --only <names> \
     --bonemap pipeline/<id>/bonemap.json --loop-auto --fingers --fps 60 --no-clearance \
     [--exclude-bones ClothBack] --no-overview --out-dir reports/port_pack/<id>
   ```
   - `--fingers`: without it the hand stays open (fingers are skipped by default).
   - `--fps 60`: the clips are baked at their real 60 fps. The default 30 smears fast swings. A library imported before 2026-12-14 was baked at 30 even with this flag: re-import it (same command, options come from the manifest). Check with `tools/godot.sh headless --script res://tools/anim/key_line_check.gd -- --lib=res://assets/characters/<id>/<id>_imported.res --clip=<Clip>`: the "fast keys only" share drops (Archer `Ani_MazeAttack01` 74.9% to 66.8%, `Ani_Skill02` 57.6% to 52.2%; Welt ended at 44-65%, matching the source files). The share only drops if the old library already stored 60 keys per second. If the check prints 30.5 keys per second for the old one, the share can go up (Mydei `Ani_Skill02` 15.6% to 33.0%); judge by the new keys per second (about 60). After a 60 fps import, `ready_check` may newly FAIL on one-frame pops in hair or skirt bones at the start of a clip (Mydei).
   - `--only` also takes the list of names already in `pipeline/<id>/clips.json`.
   - `--no-clearance`: the body-clearance pass re-keys arms and hurts clips from the character's own skeleton.
   - `--loop-auto`: loops `*_Loop`, `StandBy`, `Idle`; a looping clip ends exactly on its first key.
   - Expect about 195 tracks per clip for a 194-bone model. If you see 23, fingers or extra bones were skipped.
   - The manifest tables (root_motion, trim) are read by port_pack. Single clip by hand: `tools/anim/import_clip.sh <id> <glb> --anim <Clip> --name <Clip> --bonemap ... [--fingers] [--fps 60] [--trim=a,b] [--exclude-bones=ClothBack] [--no-root-motion]`.
   - Clips are recorded in `pipeline/<id>/clips.json`, which must be a dict (`{}`), not `{"clips": []}`.
7. **Physics-baked chains (cloth tails like `ClothBack1..4_JNT`).** The source keys these 80-96 degrees from rest because the game baked physics into them. Copying the keys gives horizontal sticks. So: list the prefix in `exclude_bones`, then spring-simulate it at runtime. Copy `content/presentation/welt_cloth.tres` (a `SkirtPhysicsData` with one chain: `root`, `end`, `gravity`, `drag`, `stiffness`, `radius`), change the bone names, and link it in the skin as `skirt_physics`.
   Many chains (skirt, ribbons, hair)? Use the script instead: `pipeline/<id>/cloth.json` plus `python3 -I tools/pipeline/cloth_setup.py <id>` writes the resource, sets `exclude_bones` and links the skin (Saber's file is the template). Sheet renders do not simulate physics, so judge it in the invisible battle capture (step 13); `tools/capture_clip.sh ... --track=party_0` follows the hero for close strips.
8. **Camera cuts in long skill clips.** Ultimates may have a baked camera cut: the hips turn about 120 degrees in one frame. Find it by listing hip yaw per frame (or a sheet strip), then trim the clip to one side of the cut (Welt: `Ani_Skill03` trimmed `3.3,4.8`, cut at 4.83). Hit marks (step 11) are in trimmed time: subtract the trim start.
   Then run `godot --headless --script res://tools/anim/make_reset.gd -- --character=<id>`. It writes `assets/characters/<id>/<id>_reset.res` (rest pose of every bone) and sets `deterministic` on the model scene.

## Part 3: weapon and data

9. **Weapon with no prop bone (cane, sword).** HSR skeletons often have none, so the weapon sits on the hand bone (`RightHand`). Method:
   1. Read the weapon scene: where its origin is and which way the shaft runs (the cane origin is the hook base, shaft down -Y).
   2. Measure the fist: take the finger bone positions in hand space; the fist wraps an axis along the hand bone's X. Welt's centre was about (0.01, 0.04, 0.09).
   3. Put the weapon's grip point on that axis (`weapon_offset`), then aim it with `weapon_rotation_degrees` (Welt: offset `(0.102, 0.04, 0.013)`, rotation `(0, 40, -90)`).
   4. Tune quickly with `tools/anim/sheet.sh ... --skin --wofs x,y,z --wrot x,y,z` (renders invisibly). Check idle plus every strike: the shaft must stay in the fist and never swing across the body.
   5. Write the final values in the skin (`weapon_scene`, `weapon_offset`, `weapon_rotation_degrees`) and the manifest `weapons`.
10. **Skin.** In `content/skins/<id>_default.tres` set `anim_idle/attack/ultimate/hit/defeat` and a `move_anims` entry for every move the character has, including signature and support (Welt: signature uses `Ani_Skill02`, support uses `Ani_Skill01_Ready`). Use `imported/Ani_<Name>` names.
    An extra look (another skin) is a colour swap on the same skeleton (the bones that move the model), so no animation breaks.
    `tools/pipeline.sh add-skin` only warns about another skeleton and still registers it: on that warning, don't use the skin.
11. **Hit marks.** One mark per hit of each move, in the clip's own (trimmed) time, in `content/clip_marks/<id>.tres`. Get candidates with `tools/anim/detect_hits.sh res://assets/characters/<id>/<id>_model.tscn imported/Ani_Skill03 --lib=res://assets/characters/<id>/<id>_imported.res --hits=2`, then check by eye with `tools/anim/sheet.sh` (`--from/--to`) before trusting them. A move with 2 hits needs 2 marks.
    - **Hero ultimates ignore marks**: the timeline `content/presentation/timelines/ultimate_template.tres` shows the number at a fixed time, about 1.7 s after the clip starts. Trim the ultimate clip so its strike is near there (Saber's ended at about 1.3 s of the trimmed clip), then check the capture.
12. **Data checklist** (`content/characters/<id>.tres` and the moves):
    - `max_hp` on the same scale as the other heroes. Look at Vexa (900) and Ashbrand (950) first. A tiny value like 40 means the template was never filled in.
    - Marks per hit match each move's hit count.
    - Signature and support moves have clips (step 10).
    - Every number stays in `content/` (project rule); run `tools/check_magic_numbers.sh` if unsure.

## Part: toon look

Star Rail shading (shadow ramps, highlights, face shadow, ink outline, rim). Done for Welt, Archer, Mydei and Saber. Do it after the model is in the game.

```
python3 -I tools/pipeline/toon_setup.py <id> inbox/<id>/hsr_export/avatar_00/textures
```

It copies the toon textures byte for byte, writes their `.import` settings (alpha is data, see `docs/art/welt-toon-textures.md`), writes a starter `content/presentation/toon/<id>_toon.tres` and runs the Godot import. It keeps an existing preset (`--force` overwrites). Then add to the skin:

```
[ext_resource type="Resource" path="res://content/presentation/toon/<id>_toon.tres" id="toon"]
...
toon_preset = ExtResource("toon")
```

- **Face map** is shared per body type and is not in the character's folder. The default is the adult male one (Welt, Archer, Mydei). Other body types need `--face-map <png>`: export it with the `hsr-export` skill from the game's `characters/avatar/00_common/textures/face_maps/` into `inbox/<id>/hsr_export/face_maps/`. Names follow the body type: `W_160_Maid` (short woman, Saber at 1.55 m), `W_168_Miss`, `W_170_Lady` (tall woman), `W_140_Girl`.
- **Held weapon**: `--weapon <mesh name in the weapon scene>` adds its surface (needs `*_Weapon_*` textures; a weapon with no ramp textures of its own uses the body's). Only for one weapon that fits the skin's single `weapon_scene` slot.
- The script reads one body texture set (`Body_Color` or `Body_Color_L`) or two (`Body1` + `Body2`, picked in the shader by UV x above 1). If it stops with "not found", the export uses other names.
- `outline` widths and colours, face shadow colour and highlight numbers are starting values. Tune them in the `.tres`.


## Part: exported animations & cinematic outcome

Use this when bringing in a rigged model together with its exported animations (either Unity `.anim` clips in `anim/` or baked actions inside an `.fbx`/`.glb` export) and assembling them so in-game playback matches HSR's cinematic presentation.

### A. Ingesting & normalizing exported animations

1. **Choose the right ingest path for the export format:**
   - **Standard HSR export (`model/` + `anim/*.anim`):** Run `tools/anim/port_pack.sh` (step 6). Same-skeleton mode maps humanoid bones via `pipeline/<id>/bonemap.json` and copies all secondary bones (hair, coat, weapon/prop, face) by name at 60 fps.
   - **Rigged `.fbx`/`.glb` with embedded animations:** Keep the rig and clips aligned to the same rest skeleton before importing into `<id>_imported.res`:
     - Verify the source uses the HSR bone hierarchy (`Root_M`, `Spine1_M`..`Chest_M`, `Head_M`, `Scapula_*`, `Shoulder_*`..`Wrist_*`, `Hip_*`..`Toes_*`) and `0.01` scale (`rescale_mesh.py ... 100` if height is `~0.018`).
     - Strip non-battle clips (`Adv_Ani_*`) and any raw physics-baked cloth tracks (`exclude_bones`) before writing `<id>_imported.res` so every clip uses the same `path_<CRC32>` track naming and bone count (~195 tracks on a 194-bone rig).
     - Never mix clips from two different exports in the same library without a clean re-import, or bone paths will duplicate.
2. **Lock deterministic rest poses & strip cloth keys:**
   - Run `godot --headless --script res://tools/anim/make_reset.gd -- --character=<id>` after any clip re-import so `AnimationPlayer` resets every bone to rest between clips (prevents residual twists from previous skills).
   - Confirm every physics-driven chain (`ClothBack*`, coat tails, long hair, ribbons) is listed in `exclude_bones` and driven by `SkirtPhysicsData` (`content/presentation/<id>_cloth.tres`), never baked keyframes.

### B. Reproducing the HSR cinematic outcome in Godot

Raw skeletal keyframes alone look flat because HSR Ultimates and heavy skills layer **five synchronized elements** on top of the body animation. Assemble all five so the in-game sequence reads like the original:

1. **Cut-line & strike-window trimming (`manifest.json`):**
   - HSR Ultimates (`Ani_Skill03` / `Ultra`) contain baked camera cuts where `Root_M` yaw jumps ~120° in a single frame. Scan hip yaw per frame (or inspect an 8-frame `sheet.sh` strip) and set `"trim": {"Ani_Skill03": "<start>,<end>"}` to isolate the clean attack segment.
   - Set `"root_motion"` to `false` on Ultimates, teleports, and assist clips so the hero stays anchored to the battle stage rather than drifting out of frame.
   - Align the trimmed clip's peak strike frame to the timeline's hit window (~`1.7 s` in `content/presentation/timelines/ultimate_template.tres`), then offset all `content/clip_marks/<id>.tres` timestamps by `-trim_start`.
2. **Dedicated Ultimate camera choreography (`Camera3D`):**
   - Do not rely on the default battle camera for Ultimates. Drive a dedicated camera track (in the Ultimate timeline or per-hero presentation resource) with:
     - **Low-angle anticipation push-in** during wind-up (`FOV` narrowing to ~`32°–38°` with slight Dutch roll).
     - **Hard cut or whip-pan** on the trimmed cut boundary (`0` blend frames) to a wide/dramatic strike angle (`FOV` widening to ~`50°–60°`).
     - **Micro-shake impulse** on the hit mark frame, followed by a clean blend back to the battle camera on clip end.
3. **Stage dimming & dark-dome environment swap:**
   - During the Ultimate window, dim the main arena `DirectionalLight3D` / ambient energy and toggle a dedicated dark skybox or backdrop dome (matching the character's element palette) so the silhouette and rim light pop without arena clutter. Restore arena lighting immediately when the clip finishes.
4. **Hit-stop & time-dilation curves:**
   - Add brief `time_scale` dips (`0.05`–`0.15` for `3–5` frames at 60 fps) right on the primary hit mark in `content/clip_marks/<id>.tres` (or the Ultimate timeline) so heavy cane/sword impacts carry weight before snapping back to `1.0`.
5. **Toon shading & cloth follow-through (`toon_preset` + `skirt_physics`):**
   - Verify `toon_preset` (`content/presentation/toon/<id>_toon.tres`) and `skirt_physics` (`content/presentation/<id>_cloth.tres`) are both active on `content/skins/<id>_default.tres` before judging cinematic quality—the ink outline, nose/face shadow map, rim highlight, and simulated coat/hair settle during camera cuts are what sell the frame.
   - Validate the full sequence end-to-end with invisible rehearsal capture (`--rehearse=<id> --rehearse-move=ultimate` and `--closeup=party_0`) rather than `sheet.sh` alone, since sheets do not evaluate runtime cloth physics, lighting swaps, or camera tracks.

Checks:
1. `tools/verify.sh` (the content validator checks the preset against the model's meshes and head bone).
2. Invisible battle captures. Make the character act first (temporarily raise `speed` in `content/characters/<id>.tres` and put it in the squad in `content/endless/endless.tres`, restore both from copies): `tools/screenshot.sh <out.png> res://game/battle/battle.tscn 60`, then add `--closeup=party_0 --closeupyaw=30` (back) and `--closeup=party_0 --closeupyaw=155 --closeupdist=1.1 --closeupheight=1.65` (face). Take "before" shots first. Look: flat shadow colours, outline, nose shadow, no white or black patches, glow only where it belongs.

## Part 4: verification

13. **Check in this order:**
    1. `tools/anim/ready_check.sh <id>`: needs READY and 0 FAIL. Warnings about fast belt bones or an arm inside the body (up to about 0.10 m) are known; report them, do not chase them.
    2. `tools/anim/sheet.sh assets/characters/<id>/<id>_model.tscn assets/characters/<id>/<id>_imported.res <Clip> pipeline/<id>/work/sheets/<Clip>.png 8 front,side` for StandBy, a hit, each skill and Die. Read the PNGs. If an arm bends backwards the left/right in the bone map is swapped; if the body is mirrored, the axis mapping in `unity_anim_to_glb.py` needs flipping.
    3. `tools/viewer.sh <id>`: open the Animations tab, then the `imported/Ani_*` clips.
    4. **Invisible real-battle capture.** Rehearsal mode needs no content edits: `--rehearse=<id> --rehearse-move=basic|heavy|ultimate` (one hero against a training dummy; add `--closeup=party_0` for close-ups). Otherwise temporarily edit `content/sandbox.tres` so the character is the front-row hero (or swap a `move_anims` entry), capture basic, heavy and ultimate with `tools/lib_capture.sh` (`capture_run`) or `tools/screenshot.sh <out.png> res://game/battle/battle.tscn 60 --autoplay=3`. Look: he runs to the target, the number lands while the weapon is out, he walks back, the cloth swings without exploding, size next to an enemy is right. **Then revert `content/sandbox.tres` (and anything else you edited) with `git checkout`.**
    5. `tools/verify.sh`. Failures can come from other people's uncommitted content edits (a squad or multiplier change). Run `git diff` on the failing test's content file before blaming the character.
    6. Visual changes need a `visual-qa` review (project rule); fix P0 and P1 findings.
14. **Write down what you learned** in `docs/pipeline/<id>-journey.md` (same format as Welt's: findings, log, recipe additions) and report in plain words with `tools/viewer.sh <id>`.

## Gotchas
- The viewer plays nothing until you click a clip in the Animations tab. That is not a bug.
- `custom/*` clips in a skin are the generic stiff recipe clips. If a skin shows them, a blind `wire` overwrote it; restore the `imported/Ani_*` names.
- Use only the `Ani_*` battle set; delete unused `Adv_Ani_*` clips from `<id>_imported.res`.
- Our model renames humanoid bones (`Hips`, `LeftUpperArm`); the clip file uses HSR names. Matching must go through the bone map (a name-only check sees only about 142 shared bones).
- Leave Godot's "Fix Silhouette" off; `import_clip.gd` already corrects the A-pose.
- Run converters with `python3 -I`. The converter prints `no bone for N paths` when a curve has no bone; expect none for a same-skeleton character.
- Clips name bones as `path_<number>` (CRC32 of the bone path); do not also pass an older partial export of the same clips (names would double).
- Source clips on a long skill may drift (more than 1 m). Check the root-motion table.
- The mesh's left arm may dip into the body by up to 0.10 m. Not fixed; needs a per-clip offset or IK.
- A looping clip that fails the loop check by a degree or so is fixed by `--loop-auto`/`--loop` (ends on its first key).

## Enemies (monsters)
A Star Rail enemy goes through the same steps with these differences. Worked example, every command: `docs/pipeline/aml-minion03-journey.md`.
- Export with `python3 -I tools/pipeline/hsr_enemy_export.py <FOLDER> --out <dir>` (monsters live under `characters/monster/`, clips are `monster_<ch>_ani_*`; it scans for block hashes itself).
- Body texture is `Body_Color_A.png` (apply_textures handles it). Clip names start `Monster_<Name>_NN_`; the converter's default prefix strip handles it.
- `toon_setup.py <id> <textures> --weapon Weapon` copes with monster texture names and a model with no face or hair.
- Welt's bone map works unchanged. Raw FBX is 100x too small: `rescale_mesh.py ... 100`.
- The enemy needs `content/enemies/<id>.tres` plus `content/skins/<id>_default.tres` (moments table, `move_anims`), enemy moves, hit marks (`content/clip_marks/<id>.tres`, key = enemy id) and an optional `content/animation_map/<id>.tres`.
- `hip_scan.gd -- --lib=res://assets/characters/<id>/<id>_imported.res` checks any library.

## Not covered yet
These still require custom per-hero assets and do not have an automated extractor recipe yet; ask the owner before inventing them:
- Particle / shader VFX meshes and textures on skills and hits (attach to the timeline timestamps from step 11 / cinematic step B.1).
- Voice lines, hit SFX, and Ultimate BGM ducking.

## Escalate
A clip bends backwards, the character is mirrored after the sheets, `import_clip.sh` rejects the bone map, or three look-and-fix rounds did not fix a clip: stop and report the clip name and the sheet path.
