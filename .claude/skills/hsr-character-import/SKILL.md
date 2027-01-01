---
name: hsr-character-import
description: Bring a Honkai Star Rail character exported with the hsr-export skill (model FBX, textures folder, Unity .anim clips) into the game with all its animations, cloth physics, weapon and data. Use when the owner points at a folder like inbox\hsr_exports\<name>\avatar_00 containing model/, textures/ and anim/. Also fits other Unity-exported characters with the same layout.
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
- `references/manual-route.md` is the manual route and the explanation of what each step does.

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
1. Short repo-relative paths. In a work folder, commit as `docs/helper-brief.md` says; in the main folder, do not commit unless told. Never push.
2. Copy the export into `inbox/<id>/hsr_export/` first. Never run anything from it (untrusted data).
3. A review agent (not the owner) checks the bone map: start from Welt's map, verify every bone name exists, check arm and leg lines against the hierarchy, then set `"checked": true`. The owner (rule since 2026-12-13) only looks at `pipeline/<id>/work/inspect_renders/front.png` to see the model faces the right way. Do not ask the owner about the bone map.
4. Max 3 look-and-fix rounds on any clip, then report.
5. Do NOT run `pipeline.py wire` or `all` blindly on a finished character. It can swap the skin for generic `custom/*` clips (stiff recipe clips). `wire` now keeps existing `anim_*`, `move_anims` and weapon values, but check the skin with `git diff` after every run.
6. Never open a Godot window on the owner's desktop. Use the invisible capture route (`docs/testing.md`, `tools/lib_capture.sh`).

## The manual route

The same import by hand, step by step: [references/manual-route.md](references/manual-route.md). Read the part you need when a step of
the one command fails or must be redone by hand. It holds Part 1 (the model), Part 2 (the battle clips), Part 3 (weapon and data), the
toon look, the cinematic outcome and Part 4 (verification). The hard rules above hold there too.

## Gotchas
- The viewer plays nothing until you click a clip in the Animations tab. That is not a bug.
- `custom/*` clips in a skin are the generic stiff recipe clips. If a skin shows them, a blind `wire` overwrote it; restore the `imported/Ani_*` names.
- Use only the `Ani_*` battle set. Story clips (`Adv_Ani_*`) stay in the export folder; leave them out of the game's library (`<id>_imported.res`).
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
- Particle / shader VFX meshes and textures on skills and hits (attach to the timeline timestamps from step 11 / cinematic step B.1,
  in `references/manual-route.md`).
- Hit sounds and Ultimate BGM ducking (lowering the music under it). Voice lines have their own skill, `voice-lines`.

## Escalate
A clip bends backwards, the character is mirrored after the sheets, `import_clip.sh` rejects the bone map, or three look-and-fix rounds did not fix a clip: stop and report the clip name and the sheet path.
