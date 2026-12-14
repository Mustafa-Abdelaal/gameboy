# Welt journey: from imported model to a character that looks finished

> **Read this first.** This is the running log of everything done to get Welt (Honkai: Star Rail model, exported with AnimeStudio) looking and moving like the source game. It becomes the reusable recipe for every later character. Status: the model and 83 clips are in the game but stiff. A research review found why (below); the fix plan is steps 1 to 11.
> **Rule for agents:** after every step, append what you did, what you saw, and what to do differently next time under "Log". Keep the "Reusable recipe" section current.

## Why he is stiff (research findings, 2026-12-13, from reading files only)

All 83 imported clips key the same 23 tracks (hips position plus the main body rotations). His skeleton has 194 bones. The other 172 stay at rest in every clip: fingers (hand stays open on the cane), face, coat back and tails, hair, belts, elbow/shoulder/hip twist bones, glasses. Cause: `tools/anim/import_clip.gd` copies only the humanoid bones; fingers are skipped unless `--fingers=1`, and `import_clips_batch.gd` never passes it.

Other findings:
- 61 of the 83 clips are `Adv_Ani_*` story clips; the 22 `Ani_*` clips are the battle set.
- `unity_anim_to_glb.py` samples at 30 fps; battle clips need 60 fps (fast swings get smeared; `motion_smoothing.tres` cubic interpolation adds to it).
- `Ani_MazeSkill01` (assist) drifts 1.14 m; `Ani_Skill03` (ultimate) has a baked camera cut at 4.83 s (hips turn 123 degrees in one frame; hit marks at 4.15 s and 4.87 s straddle it); `Ani_Hit_L` and `Ani_MazeSkill01` snap on frame 1; `Ani_MazeAttack01` has fast swings undersampled.
- `body_clearance.gd` re-keys arms on every clip unless `no_clearance` is set; for his own skeleton it is probably harmful.
- Re-running `pipeline.py wire welt` or `all` would overwrite his skin with generic `custom/*` clips and drop the cane.
- `pipeline/welt/clips.json` is `{"clips": []}` but `import_clip.gd` writes a dict.
- Data gaps: no `move_anims` for signature and support; light move has 2 hits but 1 hit mark; `max_hp` is 40 (handoff said 900); no `hand_bone`; no `skirt_physics`.
- Leave Godot "Fix Silhouette" OFF for Welt (import_clip.gd already corrects his A-pose; switching it would invalidate all ported clips).
- Honest limit: some coat/hair motion in HSR is runtime physics, not clip keys. Source `.anim` files may not key them; the converter log "no bone for N paths" and per-clip track counts in `reports/` tell which.

## The plan (11 steps)

1. Protect his wiring (wire must keep existing anim_*/move_anims/weapon; cane in manifest).
2. Make clip imports recordable (`clips.json` as dict).
3. Re-port the 22 `Ani_*` battle clips with ALL bones, fingers on, 60 fps.
4. Turn off body clearance for his own clips; re-run `ready_check`.
5. Spring bones for coat/belts/hair if clips do not key them.
6. Cane on a bone (prop_JNT if keyed, else explicit hand_bone and re-tuned offset).
7. Per-clip root-motion table (assist, hit, ultimate off; die on).
8. Fix the ultimate's camera cut (trim or split) and move hit marks.
9. Smooth start snaps (trim 2-3 frames or longer blend).
10. `deterministic = true` plus a RESET clip.
11. Data: second hit mark for MazeAttack01, signature/support clips, settle max_hp.

Beyond clips (what makes HSR look like HSR): toon shader with outline and rim light, face shadow, post-processing, effects, camera work. Those come after the motion is right.

## Log

- 2026-12-13 (earlier session): model, textures, cane, 83 clips imported; kit and stats wired; READY with 8 warnings; stiffness reported.
- 2026-12-13: research review received; this doc created.
- 2026-12-13 (motion fix, steps 1, 2, 3, 4, 7, 10):
  - Checked the research claim. The source `.anim` files DO key everything: converting the 22 `Ani_*` clips gives 404 to 609 tracks per clip (rotation, position and scale for about 200 bones) and the converter reported no "no bone for N paths" line, so every curve found its bone. The 23-track limit was only the importer. The library clips had 23 tracks each (before). Now they have 195 (hips position plus a rotation for each of the 194 bones).
  - `import_clip.gd`: new same-skeleton mode. If every bone of the model has a partner in the clip file (humanoid bones through the bone map, all others by name), every extra bone (142 for Welt: coat, hair, belts, twist bones, glasses, face) is copied with the same formula and no swing correction. Fingers come with `--fingers`. New `--fps` and `--no-extra-bones`. A looping clip now ends exactly on its first key (hair drifted 1.2 degrees and failed the loop check).
  - `import_clips_batch.gd` and `port_pack.py`: spec keys `fingers` and `fps`; port_pack options `--fingers --fps N --no-clearance`; `--fps` is forwarded to `unity_anim_to_glb.py`; a `root_motion` table in the manifest wins over the name pattern.
  - `pipeline.py wire` keeps `anim_*`, `move_anims` and the weapon already in the skin (tested: Welt's skin came out the same except for the weapon lines moving down). `write_model_scene` writes `deterministic = true` plus the RESET library when the manifest says `"deterministic": true`. Cane and root-motion table are now in `pipeline/welt/manifest.json`; `pipeline/welt/clips.json` is a dict.
  - Re-ported the 22 `Ani_*` clips at 60 fps, all bones, fingers, `--no-clearance`, root motion off for MazeSkill01, Hit_L, Skill03 (on for Die). The 61 `Adv_Ani_*` clips were referenced nowhere under content/, game/, tests/ or tools/, so they were removed from `welt_imported.res`.
  - Note (B04, 2026-12-14): despite the 60 fps above, `import_clip.gd` let Godot bake the glTF at its default 30 fps, so the clips were really 30 fps motion until B04 fixed the bake and Welt's clips were re-imported.
  - `tools/anim/make_reset.gd` writes `welt_reset.res` (one RESET clip, rest pose of all 194 bones) and sets deterministic on the model's AnimationPlayer. No change was needed in `combatant_view.gd`: it finds the player and clips by name.
  - ready_check: 8 warnings before and after, but they changed kind (arm-inside-body dropped for most clips, fast-move warnings now appear for belt bones in Die and MazeSkill01). 0 FAIL.
  - Look (frame strips, front and side): the hand now closes to a fist, the coat flares and swings, the hair and belts move. But the long dark coat tails and strands stick out sideways almost horizontally in the side view during Skill01 and StandBy, which looks like loose cloth with no gravity or collision. Probably correct as animation data, but only with physics; step 5 (spring bones) is what pulls them down.
- Gotchas: our model renames humanoid bones (Hips, LeftUpperArm); the clip file uses HSR names. A same-name check alone sees only 142 shared bones, so it must go through the bone map. Godot's `.tscn` property order does not matter, but a RESET library must sit under the empty name `libraries/`.

## Reusable recipe (fill in as steps prove themselves)

For a character whose clips come from the same skeleton as the model (HSR exports):
1. Put `"root_motion": {"<clip>": true|false}`, the weapon and `"deterministic": true` in `pipeline/<id>/manifest.json`.
2. Convert at 60 fps and import only the battle clips with all bones:
   `tools/anim/port_pack.sh <id> <anim folder> --only <names> --bonemap pipeline/<id>/bonemap.json --loop-auto --fingers --fps 60 --no-clearance --no-overview --out-dir reports/port_pack/<id>`
3. `godot --headless --script res://tools/anim/make_reset.gd -- --character=<id>` (RESET clip plus deterministic).
4. Look with a frame strip (invisible route: tools/lib_capture.sh `capture_run` with `--script res://tools/anim/sheet.gd`), then `tools/anim/ready_check.sh <id>`.
Remaining for later steps: spring bones for coat and hair, camera cut in Skill03, start snaps, second hit mark.

## Log: coat tails, trims, marks (2026-12-13, later)
- Tail diagnosis: the same-skeleton bone copy is correct (world rotations match the source to under 0.1 degrees). The horizontal "sticks" are the ClothBack chain (ClothBack1..4_JNT). The source keys it 80-96 degrees from rest in Skill01, Skill01toSkill02, Skill03, MazeSkill01: it is a physics-baked pose, not a copy bug.
- Fix: ClothBack is no longer keyed (manifest `exclude_bones`, tool flag `--exclude-bones`). It gets runtime spring bones instead: `content/presentation/welt_cloth.tres`, linked as `skirt_physics` in `content/skins/welt_default.tres`. Not yet judged under real physics; sheet renders do not simulate.
- Trims (manifest `trim`): Skill03 3.3-4.8 (the source cuts camera at 4.83), Hit_L 0.05-1.08, MazeSkill01 0.05-4.867. Marks rewritten in trimmed time: Skill03 (0.85, 1.35), MazeAttack01 (0.3, 0.45, second one approximate), MazeSkill01 0.35.
- Skin maps welt_signature to Ani_Skill02 and welt_support to Ani_Skill01_Ready. max_hp 40 became 900 (Vexa 900, Ashbrand 950).
- Cane: held in the right hand with closed fingers but the shaft swings across the body in Skill01; offset (-0.048, 0.109, 0.013) / rotation (-54, 48, -2) NOT re-tuned. Still open.
- Verify: 3 known unrelated failures (battle_scene autoplay run to defeat, Ashbrand damage test, run_economy merge). ready_check: READY, 0 FAIL, 9 WARN.

## Reusable recipe additions
- The anim source folder is `inbox/<id>/hsr_export/avatar_00/anim`.
- Physics-baked source chains: add the prefix to manifest `exclude_bones`, then give them a SkirtPhysicsData spring chain in the skin.
- Camera cuts in a clip: add `"trim": {"Clip": "start,end"}` in the manifest and shift the hit marks by the start time.
- Crop a tall capture cell to see detail: render with `--cellw=1920 --cols=1`, then crop each cell with a small Image script.

## Log: cane fixed, battle look, test failures (2026-12-13, last pass)
- Cane diagnosis: the skeleton has no prop or weapon bone, so the cane must sit on RightHand. The cane model's origin is at the base of the hook, the shaft runs down -Y (tip at y -1.07). The old offset put the grip at the wrist and the rotation was a guess, so the hand closed around empty air and the shaft swung across the body. Measured from the finger bones: the fist wraps an axis along the hand bone's X, centred about (0.01, 0.04, 0.09) in hand space.
- Fix (data only): `weapon_rotation_degrees = (0, 40, -90)`, `weapon_offset = (0.102, 0.04, 0.013)` in `content/skins/welt_default.tres` and the manifest. The -90 about Z lays the shaft along the fist axis with the hook toward the thumb; the 40 about Y tilts the tip down, so in StandBy the cane hangs vertical with the hook up, and in the strikes the shaft points at the target.
- Looked at (sheets, three and side views, via `sheet.sh --skin --wofs --wrot` quick tuning): StandBy, Skill01, Skill02, Skill03. Cane stays in the fist; no frame has the shaft swinging across the body any more.
- Real battle (Welt as sandbox front-row hero, temporary edit, reverted): basic, heavy and ultimate each: he runs to the target, the hit number lands while the cane is out, then he walks back. Faces the enemies, size next to a Hollow Sentinel is right. Trimmed ultimate has no visible jump. Coat tails (spring ClothBack) swing without exploding.
- Left arm in the body (up to 0.10 m) not fixed; needs per-clip arm offset or an IK pass.
- Failures in verify.sh: `test_damage` fails only because `content/moves/ashbrand_basic.tres` has an uncommitted multiplier 3.25 (HEAD has 1.0; passes at HEAD). `test_battle_scene` autoplay-to-defeat fails only because `content/endless/endless.tres` has an uncommitted squad of Welt alone (he dies in wave one, so zero waves cleared; passes at HEAD). `test_run_economy` merge test fails on a clean HEAD checkout too (`count_of(dax, 1)` is 1 after merging); not related to Welt.

## Reusable recipe additions (last pass)
- Lesson: a physics-baked chain in source clips (HSR cloth tails like ClothBack) must be excluded from the clips and spring-simulated at runtime. Copying its keys gives horizontal "sticks".
- Cane or any held prop with no prop bone: find the fist axis from the finger bone positions in hand space, place the prop's grip point there, then aim the prop with the rotation; check idle plus the strikes on a sheet before the battle.
- To test a move in the real battle without a rig: swap `move_anims` for `welt_basic` in the skin temporarily and capture action 3 (the first hero turn after two enemy turns), then restore. Crop the capture to the hero with a small Image script.
