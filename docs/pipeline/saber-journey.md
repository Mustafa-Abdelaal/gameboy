# Saber import journey

Fourth HSR character through `hsr-character-import` (after Welt, Archer and Mydei). This file covers Part 1 only: model, battle clips and sword. Game data, hit marks and the toon look are done separately.

## What is in
- Export: `inbox/saber/hsr_export/avatar_00/`. Model `assets/characters/saber/`, sword `assets/weapons/saber_sword/`, minimal skin `content/skins/saber_default.tres`, pipeline files `pipeline/saber/`.
- 13 `imported/Ani_*` clips at 60 fps with fingers: StandBy, Hit_L, Hit_H, Die, Skill01, Skill01_V2, Skill01_Ready, Skill02, Skill02_End, Skill03, MazeAttack01, MazeSkill01, PassiveSkill_Combo.
- Bone map: Welt's, unchanged. Every bone name exists and the arm and leg parent chains match.
- Skirt, hair and ribbons: the baked keys look fine in the sheets, so nothing is excluded and there is no spring physics.

## Fixes made
- Dash clips that fly out and back are in the manifest `in_place` list: `Ani_Skill01`, `Ani_Skill01_V2`, `Ani_MazeAttack01`, `Ani_PassiveSkill_Combo`.
- Trims (seconds): Die `0.05,2`, Hit_L `0.05,1.58`, Hit_H `0.08,2.18`, Skill01 `0.05,2.76`, MazeAttack01 `0.05,2.2`, MazeSkill01 `0,2.2`, Skill03 `0.4,5.0`.
- `Ani_Skill03` (the ultimate, 7.1 s in the source) is usable: sword raised overhead, then a slash into a wide low stance. No camera cuts found mid-clip.

## Which clip fits each move (guesses from the look)
| Move | Clip | What it looks like |
|---|---|---|
| basic | `Ani_Skill01` | dash slash |
| light | `Ani_MazeSkill01` | overhead chop, hits about 0.53 s |
| heavy | `Ani_Skill02` | crouch, then two-handed forward thrust |
| ultimate | `Ani_Skill03` | overhead raise and big slash, strike about 2.85 s |
| assist | `Ani_MazeAttack01` | lunging downward slash |
| signature | `Ani_Skill01_V2` | spinning charge slash |
| support | `Ani_Skill01_Ready` | guard stance |
| spare | `Ani_PassiveSkill_Combo`, `Ani_Skill02_End` | multi-slash combo, recovery |

## Sword
- Built from the single mesh `Weapon` in `Avatar_Saber_00_Model_Others.fbx`. The origin is inside the handle and the blade points down -Y; `Muzzle` marks the tip.
- Right hand: offset `(-0.053, 0.015, 0.051)`, rotation `(0, -20, 110)` degrees. Found from the fist position in the idle pose, then checked on the sheets.

## Open
- The skin has no `move_anims`, toon look or hit marks yet. For the toon set-up: she needs the female face map (`--face-map`) and `--weapon Weapon`.
- `ready_check` FAILs that are left are stylised poses and one-frame pops baked into ribbon, skirt or twist bones in the middle of a clip, so trimming cannot remove them: `Ani_Die` (ribbon pop at 1.03 s, foot sinks 0.055 m), `Ani_Skill01` (elbow-part pop, big head and spine bend, left knee bends back 17 degrees), `Ani_Skill03` (left upper arm pop at 2.85 s, left hand up to 1 cm inside the body), `Ani_MazeAttack01` (skirt pop at 0.26 s).
- In the idle pose seen from the front, the blade crosses in front of her face (it does not touch it). The owner judges whether to tune it.
- Not looked at with the sword in hand: `Ani_Skill01_Ready`, `Ani_Hit_L`, `Ani_Hit_H`, `Ani_PassiveSkill_Combo`.
- Not captured in a real battle.
