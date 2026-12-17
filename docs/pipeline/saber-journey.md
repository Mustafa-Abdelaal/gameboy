# Saber import journey

Fourth HSR character through `hsr-character-import` (after Welt, Archer and Mydei). Part 1 is the model, battle clips and sword. Part 2 (below) is game data, hit marks and the toon look.

## What is in
- Export: `inbox/saber/hsr_export/avatar_00/`. Model `assets/characters/saber/`, sword `assets/weapons/saber_sword/`, minimal skin `content/skins/saber_default.tres`, pipeline files `pipeline/saber/`.
- 13 `imported/Ani_*` clips at 60 fps with fingers: StandBy, Hit_L, Hit_H, Die, Skill01, Skill01_V2, Skill01_Ready, Skill02, Skill02_End, Skill03, MazeAttack01, MazeSkill01, PassiveSkill_Combo.
- Bone map: Welt's, unchanged. Every bone name exists and the arm and leg parent chains match.
- Skirt, hair and ribbons: first import kept their baked keys (see Part 3 for why that changed).

## Fixes made
- Dash clips that fly out and back are in the manifest `in_place` list: `Ani_Skill01`, `Ani_Skill01_V2`, `Ani_MazeAttack01`, `Ani_PassiveSkill_Combo`.
- Trims (seconds): Die `0.05,2`, Hit_L `0.05,1.58`, Hit_H `0.08,2.18`, Skill01 `0.05,2.76`, MazeAttack01 `0.05,2.2`, MazeSkill01 `0,2.2`, Skill03 `1.95,5.0` (see Part 2).
- `Ani_Skill03` (the ultimate, 7.1 s in the source) is usable: sword raised overhead, then a slash into a wide low stance. No camera cuts found mid-clip.

## Which clip plays each move (picked by look, not checked against the game)
| Move | Clip | What it looks like |
|---|---|---|
| basic | `Ani_Skill01` | dash slash |
| light | `Ani_MazeSkill01` | overhead chop, hits about 0.53 s |
| heavy | `Ani_Skill02` | crouch, then two-handed forward thrust |
| ultimate | `Ani_Skill03` | overhead raise and big slash, strike about 1.3 s after the trim |
| assist | `Ani_MazeAttack01` | lunging downward slash |
| signature | `Ani_Skill01_V2` | spinning charge slash |
| support | `Ani_Skill01_Ready` | guard stance |
| spare | `Ani_PassiveSkill_Combo`, `Ani_Skill02_End` | multi-slash combo, recovery |

## Sword
- Built from the single mesh `Weapon` in `Avatar_Saber_00_Model_Others.fbx`. The origin is inside the handle and the blade points down -Y; `Muzzle` marks the tip.
- Right hand: offset `(-0.053, 0.015, 0.051)`, rotation `(0, -20, 110)` degrees. Found from the fist position in the idle pose, then checked on the sheets.

## Part 2: data, hit marks, toon look (2026-12-17)
- Data: `content/characters/saber.tres` (900 HP, the rest as Archer), seven `content/moves/saber_*.tres`, `content/weapons/saber_weapon.tres` (name "Sword of Victory"), and run rows in `content/run/run.tres`. Not in the endless pool. Move names are made up and the numbers are Archer's. Light, heavy and ultimate hit once, because their clips swing once.
- Hit marks (`content/clip_marks/saber.tres`, seconds): Skill01 0.67, MazeSkill01 0.6, Skill02 1.36, Skill03 1.3, MazeAttack01 0.28, Skill01_V2 0.43 / 0.7 / 1.55.
- Hero ultimates ignore hit marks: they play `content/presentation/timelines/ultimate_template.tres`, which shows the number at a fixed time (frame 169 at 100 fps) after the clip starts. So the clip itself has to be trimmed to fit. With the trim at `1.95` the sword is still raised on the impact flash and comes down right after.
- Toon look: `tools/pipeline/toon_setup.py saber <textures> --weapon Weapon --face-map <...>/W_160_Maid_FaceMap_00.png`. She is 1.55 m tall, so the short-woman face map was picked over `W_170_Lady`. The sword has no ramp textures of its own and uses the body's.
- Captures, in `docs/research/captures/saber/`: `battle_basic.png`, `battle_heavy.png`, `battle_ultimate.png`, `close_back.png`, `front_face.png`. All taken in rehearsal mode (`--rehearse=saber --rehearse-move=...`), so no content was edited for them.

## Open
- Idle: her right hand is relaxed, so the fingers lie across the handle instead of wrapping it. That is the finger pose in the idle clip; the hand closes in the attack clips.
- In the idle pose seen from the front, the blade crosses in front of her face (it does not touch it). The owner judges whether to tune it.
- No effects or sounds of her own.
- `ready_check` FAILs that are left are stylised poses and one-frame pops baked into ribbon, skirt or twist bones in the middle of a clip, so trimming cannot remove them: `Ani_Die` (ribbon pop at 1.03 s, foot sinks 0.055 m), `Ani_Skill01` (elbow-part pop, big head and spine bend, left knee bends back 17 degrees), `Ani_Skill03` (left upper arm pop on the strike, spine bend 44 degrees at the end, arm inside the body), `Ani_MazeAttack01` (skirt pop at 0.26 s).
- Not looked at with the sword in hand: `Ani_Skill01_Ready`, `Ani_Hit_L`, `Ani_Hit_H`, `Ani_PassiveSkill_Combo`.

## Part 3: cloth physics (2026-12-18, plan item P08)
- The baked skirt, ribbon and hair keys had one-frame pops (the motion meter's ribbon and skirt numbers, degrees in one frame, before: basic ribbon 172 and skirt 160, heavy 85 and 130, ultimate 96 and 41). Now those bones are not keyed in any clip (manifest `exclude_bones`, all 13 clips re-imported) and run as spring bones (cloth that swings by itself): the meter reads 0 for them.
- One data file drives it: `pipeline/saber/cloth.json` (chains found by bone-name pattern, numbers, body colliders). `python3 -I tools/pipeline/cloth_setup.py saber` turns it into `content/presentation/saber_cloth.tres` (linked as `skirt_physics` in her skin) and sets the manifest's `exclude_bones`. Another hero: copy the json, change the patterns and numbers, run the script, re-import the clips with `--exclude-bones` (the script prints how).
- 24 chains: 8 skirt panels, 11 ribbons (skirt, head, neck, shoulder), 5 hair locks. Colliders: hips, spine, both thighs, both upper arms, head. No chest collider: the neck ribbons lie on the chest.
- Limits: all chains share one end-bone length and direction (`SkirtPhysicsData` is per skin, not per chain). The motion meter runs headless and does not see spring bones move, so the numbers above are clip keys only; judge the swing in a capture: `tools/capture_clip.sh <png> 1 8 --rehearse=saber --rehearse-move=basic --maxframes=112 --step=14 --cols=4 --cellw=640 --track=party_0 --trackdist=2.6 --trackyaw=30` (`--track` follows the hero; yaw 30 = side/back, 150 = front).
- Not done: the braid (it is part of the hair mesh, no bones), a chest collider, per-chain tuning by the owner's eye.
