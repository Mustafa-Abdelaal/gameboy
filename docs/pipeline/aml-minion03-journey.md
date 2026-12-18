# AML_Minion03_00 import log (2026-12-18): the first enemy through the pipeline

The floating silver Star Rail enemy `AML_Minion03_00` (English name unknown; `display_name` "Silver Legion Fighter" is a
placeholder). Repeat these steps for the next enemy (`AML_Minion02_00`): change the folder name and the id (`aml_minion02`).
It uses the same skeleton names as the heroes, so Welt's bone map works. Ids below: folder `AML_Minion03_00`, id `aml_minion03`.

## 1. Export (new tool `tools/pipeline/hsr_enemy_export.py`)
- Monster files live under `characters/monster/<folder lower case>/` in the asset map, NOT `avatar/`, and clips are
  `monster_<ch>_ani_*` (`adv_ani_*` are story clips: skipped). Block hashes change with every game update, so the tool
  scans for them (`hsr_scan.py` of the hsr-export skill, about 65 s, cached in `~/.cache/hsr-export/`). Never copy old hashes.
- `python3 -I tools/pipeline/hsr_enemy_export.py AML_Minion03_00 --out /mnt/c/Users/Mustafa/Downloads/hsr/aml_minion03`
  writes `model/` (1 FBX), `textures/` (9 PNG) and `anim/` (25 `.anim`: Appear, StandBy, Skill01-05, Hit_HF/HB/HL/HR,
  Hit_Break, Hit_Throw, Break_Occur/Loop/Recover, Die, Die_Fly, Throw_*, Confine_Loop). The clips are spread over 3 blocks.
- Copy into the repo inbox (git-ignored): `mkdir -p inbox/aml_minion03/hsr_export && cp -r /mnt/c/Users/Mustafa/Downloads/hsr/aml_minion03/* inbox/aml_minion03/hsr_export/`

## 2. Model (same recipe as heroes, `.claude/skills/hsr-character-import/SKILL.md`)
```
tools/pipeline.sh init aml_minion03 inbox/aml_minion03/hsr_export/model/Monster_AML_Minion03_00_Model.fbx
tools/pipeline.sh inspect aml_minion03
tools/pipeline.sh convert aml_minion03
python3 -I tools/pipeline/apply_textures.py pipeline/aml_minion03/work/aml_minion03_rigged.glb inbox/aml_minion03/hsr_export/textures
python3 -I tools/pipeline/rescale_mesh.py pipeline/aml_minion03/work/aml_minion03_rigged.glb 100     # raw FBX is 100x too small
cp pipeline/welt/bonemap.json pipeline/aml_minion03/bonemap.json   # then set "name", "about", "checked": true
tools/pipeline.sh import aml_minion03
tools/pipeline.sh model aml_minion03
```
- **Bone map**: Welt's works unchanged. 65 bones: Root_M, Spine1_M, Scapula/Shoulder/Elbow/Wrist, Hip/Knee/Ankle/Toes,
  fingers, plus helper bones (`gunA_FK_JNT`, `cubeA1..5_JNT`, `HipPart1_*`, `ElbowPart1_*`, `ShoulderPart1_*`). No cloth bones.
- **Textures**: the monster colour map is `Body_Color_A.png` (heroes: `Body1_Color.png`). `apply_textures.py` now accepts
  `*_Color_<letter>.png` (plain `*_Color.png` still wins when both exist).
- **Meshes**: `Body`, `Weapon` (a floating purple crumpled cube near the feet: the "weapon"), `Weapon_Effect` (no texture,
  no surface in the toon preset).
- Height about 2 m, floats: hips y about 1.43 against 1.045 at rest. Sheets crop the head only because the camera is framed for humans.
- **Check first**: `tools/anim/sheet.sh assets/characters/aml_minion03/aml_minion03_model.tscn assets/characters/aml_minion03/aml_minion03_imported.res Ani_Skill01 out.png 8 side`. No twisting.

## 3. Clips (17 battle clips)
```
tools/anim/port_pack.sh aml_minion03 inbox/aml_minion03/hsr_export/anim --only Ani_StandBy,Ani_Appear,Ani_Skill01,Ani_Skill02,Ani_Skill03,Ani_Skill04,Ani_Skill05,Ani_Hit_HF,Ani_Hit_HB,Ani_Hit_HL,Ani_Hit_HR,Ani_Hit_Break,Ani_Break_Occur,Ani_Break_Loop,Ani_Break_Recover,Ani_Die,Ani_Die_Fly --bonemap pipeline/aml_minion03/bonemap.json --loop-auto --fingers --fps 60 --no-clearance --no-overview --out-dir reports/port_pack/aml_minion03
tools/godot.sh headless --script res://tools/anim/make_reset.gd -- --character=aml_minion03
tools/pipeline.sh model aml_minion03
```
- Clip names are `Monster_<Name>_NN_Ani_X`; the converter's old prefix strip only knew `Avatar_<Name>_NN_`. The default in
  `tools/anim/unity_anim_to_glb.py` now strips both, so clips come out as `imported/Ani_X`.
- Find travel and start snaps with `tools/godot.sh headless --script res://tools/anim/hip_scan.gd -- --lib=res://assets/characters/aml_minion03/aml_minion03_imported.res`
  (new `--lib=` flag; the default is Archer's library). Findings go into `pipeline/aml_minion03/manifest.json`, then rerun the `port_pack.sh` line (options come from the manifest):
  - `in_place`: `Ani_Break_Occur`, `Ani_Break_Recover`, `Ani_Hit_Break` (hips drifted 0.24 m in z against `Ani_Break_Loop`).
  - `root_motion` true: `Ani_Die`, `Ani_Die_Fly` (they fall back about 0.75 m on purpose).
  - `trim` `0.05,99` (end is clamped to the clip length): `Ani_Break_Occur`, `Ani_Die`, `Ani_Hit_Break`, `Ani_Hit_HB`, `Ani_Hit_HF`, `Ani_Skill05` (hips yaw jumps in the first 0.03 s).
- Lengths (s): StandBy 4.0 (loop), Appear 3.5, Skill01 2.87, Skill02 3.67, Skill03 3.83, Skill04 3.25, Skill05 2.12, Hit_Hx 1.3, Break_Occur 1.17, Break_Loop 2.0 (loop), Break_Recover 1.17, Die 2.1.
- QA: 2 PASS, 11 WARN, 4 FAIL. The "UpperChest bend 45 deg" warning on every clip is the rest pose, ignore it. Real FAILs:
  Skill01 right elbow bends backwards 16 deg at 0.27 s (looks stylised), Die and Die_Fly end in a dead pose (head bend 107 deg, fine),
  Hit_HB upper chest 70 deg (a heavy knock-back, fine). The owner judges feel.

## 4. Toon look and outline (`toon_setup.py` now handles monsters)
`python3 -I tools/pipeline/toon_setup.py aml_minion03 inbox/aml_minion03/hsr_export/textures --weapon Weapon`
- Monster texture names differ: one ramp pair `Warm_Ramp` / `Cool_Ramp` (no `Body_` in the name), `Body_Color_A`, `Body_LightMap`,
  `Cool_Weapon_Ramp`, material tables `MaterialIDValuesLUTMonster_<...>_Body_Mat.png` / `_Weapon_Mat.png`. The regexes accept both spellings.
- No Face or Hair mesh: the face texture, hair set and face map are optional (no face map is copied).
- Writes `content/presentation/toon/aml_minion03_toon.tres` (outline on, width 1.0 on the body, like Welt's body). The weapon surface has no outline.
- In rehearsal the silver looks beige because the swamp stage light is warm. Not a texture fault.

## 5. Content (all numbers in `content/`)
- `content/skins/aml_minion03_default.tres`: model, toon preset, `anim_*`, the `moments` table, `move_anims`. No `model_scale`
  (the 2 m model matches the heroes at 1.0).
  - entrance = Appear; light_hit = Hit_HF; heavy_hit = Hit_HB; stagger_start/loop/recover = Break_Occur/Break_Loop/Break_Recover; defeat = Die.
  - Moves map to skills by the id suffix (the board reads the suffix): basic = Skill01, light = Skill02, heavy = Skill03, special = Skill04, ultimate = Skill05.
- `content/moves/aml_minion03_{basic,light,heavy,special,ultimate}.tres`: placeholder damage moves (multiplier, hits, impact). Hit counts follow the marks below.
- `content/enemies/aml_minion03.tres`: stats copied from `hollow_sentinel` (hp 900, atk 110, def 80, speed 80, 3 shield layers). PLACEHOLDER numbers.
- `content/animation_map/aml_minion03.tres`: a `death` rule, heavy hit (tier 3 or more) plays `Ani_Die_Fly`. The file name equals the enemy id.
- `content/enemies/training_dummy.tres` now uses this skin, so the rehearsal shows the Silver Legion Fighter instead of the box robot. The dummy's own numbers are unchanged.
- Not wired: `Ani_Hit_HL`, `Ani_Hit_HR` (the game has no hit direction yet; only light_hit and heavy_hit slots) and `Ani_Hit_Break`
  (a hit while broken). They are in the library for later.

## 6. Hit marks
`tools/anim/detect_hits.sh res://assets/characters/aml_minion03/aml_minion03_model.tscn imported/Ani_Skill0N --lib=res://assets/characters/aml_minion03/aml_minion03_imported.res`
for N = 1 to 5, then written by hand into `content/clip_marks/aml_minion03.tres` (key = the enemy id):

| Clip | Marks (s) |
|---|---|
| Skill01 | 0.933 |
| Skill02 | 0.233, 1.817 |
| Skill03 | 0.5, 1.833 |
| Skill04 | 0.65, 1.533 |
| Skill05 | 0.867 |

The detector's top score was sometimes the wind-up, so the later strong candidate was taken. Only Skill01 was checked by eye. Not verified in a battle (the dummy never acts, see 8).

## 7. Board
`tools/pipeline/board.py` now reads the skin's `moments` table (`heavy_hit` fills hit_h, `stagger_start` fills stun, `entrance` or `ready` fills ready).
Before, only a clip played by a move or map rule counted, so Welt showed hit_h and stun as missing.
`tools/pipeline.sh board` shows `aml_minion03_default` with every moment `O` (own clip).

## 8. Captures (invisible route)
- Rehearsal still of idle and a heavy hit: `tools/screenshot.sh out.png res://game/battle/battle.tscn 90 --rehearse=welt --closeup=enemy --closeupheight=1.1 --closeupdist=4` (add `--react=heavy --after=6` for the hit).
- The rehearsal dummy has speed 1 and never acts or dies, so skills, break and death are checked on the model alone with `tools/anim/sheet.sh <model> <lib> Ani_<Clip> out.png 6 front`.
- `capture_clip.sh` in rehearsal without `--rehearse-move` waits forever: stop it by its pid.

## Open
- The English name, the stats and which skill is which move are placeholders.
- The Skill01 elbow warning and the hit-from-the-side clips are not judged in a real battle.

## What was different for AML_Minion02_00 (horned helmet, twin blades; 2026-12-18)
- **Colour map was missing from the export.** `hsr_enemy_export.py` filters by container regex (`.../texture/`), and for this enemy
  `Monster_AML_Minion02_00_Body_Color_A` and `Body_Mask` (both `.tga`) never came out of block `1feba3ab...` (only the `.png` ramps did),
  in Convert, Dump and Raw. The fix: run `AnimeStudio.CLI.exe` on that one block with `--types Texture2D` and NO `--containers`/`--names` filter
  (`--export_type Convert --group_assets None`). It then exports all 8 textures of the block, including `Body_Color_A.png` (1.1 MB) and `Body_Mask.png`.
  The block also holds textures of neighbouring enemies (`Minion03_..._Weapon_LightMap`, `Minion04_...`): copy only the `Minion02` files.
  How to find the block: the scan json in `~/.cache/hsr-export/aml_minion02_00.json`, entries with classId 28.
- Real height is smaller than Minion03: hips y about 0.63 at rest (a crouched stance); the 100x mesh rescale is still needed.
- Clips: only Skill01, Skill02, Skill03 and Skill03_Fly (plus the shared Appear / StandBy / Hit / Break / Die set). The `.anim` folder also holds
  loose files (`Skill01_1.anim`, `maze.anim`): `--only` skips them.
- Skill01 and Skill02 are dashes (hips travel 4-5 m, then snap back): `in_place` in the manifest. Die and Die_Fly keep their fall (`root_motion` true).
  Skill02 is a spin (hip yaw jumps about 45 degrees per frame): real, not a camera cut. Skill03's first 0.15 s and Skill03_Fly's first 0.1 s are trimmed (start snap).
- Moves: basic = Skill01, light = Skill01, heavy = Skill02, special = Skill03, ultimate = Skill03 (shared clips show as `S=` on the board). Hit marks
  (hand picked from `detect_hits.sh`): Skill01 0.817 and 2.183, Skill02 2.0 and 2.15, Skill03 1.467 and 2.7. Every move has 2 hits to match.
  Placeholder name "Horned Legion Fighter"; stats copied from `aml_minion03`. `Ani_Skill03_Fly` is in the library but no move plays it.
- Rehearsal has no enemy picker: `content/encounters/rehearsal.tres` always uses `training_dummy`, and Minion03 only shows there because the dummy wears its skin.
  Minion02 is not reachable there on purpose (the dummy's skin stays Minion03). Checked on the model alone with `tools/anim/sheet.sh`.
