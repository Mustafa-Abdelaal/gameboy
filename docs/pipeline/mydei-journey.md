# Mydei import log (2026-12-13)

Third HSR character through `hsr-character-import` (after Welt and Archer). The first session was cut off after Part 2; a second session finished Parts 3 and 4.

## What was new compared with Archer
- **Ultimate has no usable attack.** `Ani_Skill03` starts with a few standing poses, then he sits on an invisible throne for the rest of the clip (`reports/mydei_sheets/s03.png`; `tools/anim/lower_clip.gd --drop=1.4` only lowered the hips, it did not remove the sit). Decision: the clip is not imported (recorded under `dropped_clips` in `pipeline/mydei/manifest.json`), and the ultimate, heavy and signature moves all use `Ani_Skill02`. If a later Skill03 import is wanted, it needs the standing part trimmed out and a real attack pose from somewhere else.
- **Dash clips**: `Ani_Skill01`, `Ani_Skill02`, `Ani_MazeAttack01` are in the manifest `in_place` list (same as Archer's dash clips). `Ani_MazeAttack01` is trimmed `0.05,2.9`.
- **Bare-fisted.** No weapon scene, so the weapon fields in the skin stay empty. The run still needs a weapon record per character (`check_run.gd` counts them), so `content/weapons/mydei_weapon.tres` (Bloodied Gauntlets, placeholder numbers, signature move `mydei_signature`) exists and is listed in `content/run/run.tres`.
- **Autoplay only plays the first usable move** (the basic). To see heavy or light in a real battle capture, temporarily swap the `basic` line in `content/characters/mydei.tres` for another move, capture action 3 (the first Mydei turn; actions 1 and 2 are enemy turns), then restore the file. The ultimate needs energy, so it fell back to light; it shares `Ani_Skill02` with heavy, which was captured.
- **Hit marks** (trimmed time): `Ani_Skill01` 0.7, `Ani_Skill02` 0.7 / 1.417 / 2.167, `Ani_MazeAttack01` 0.133 / 0.3, `Ani_MazeSkill01` 0.533. `detect_hits.sh` agrees for all but the first: for `Ani_Skill01` it says 0.05 (the start snap); the sheet shows the strike at about 0.6 to 0.8 s, so 0.7 was kept. The second and third hits of `Ani_Skill02` score low (0.42) and are best guesses.
- **Battle capture** loads the endless run (`content/endless/endless.tres`); it was swapped to Mydei as the only hero and restored to the committed version.

## Data
- `max_hp` 940 (Vexa 900, Ashbrand 950). All numbers are in `content/`.
- Skin has no `custom/*` clips and a `move_anims` entry for all 7 moves.
- Mydei is in `content/run/run.tres` (character, run character row and weapon). He is not in the endless pool.

## Open
- `ready_check`: 2 FAIL, both stylised: `Ani_MazeAttack01` (spine and head bend over 40 and 60 degrees at the start) and `Ani_Skill02` (left knee bends backwards 45 degrees and head bend 92 degrees at the end of the crouch roll). The sheets look like deliberate acrobatics; the owner judges feel.
- Warning: no hit marks for `Ani_Skill01_Ready` (support move, no hit).
- Heavy, light and ultimate all reuse a few clips, so the three hits of heavy and ultimate look identical.
- No effects, no toon shader, no cloth physics (the baked cape looks fine in the captures).
- `tools/verify.sh` still fails from other sessions' uncommitted edits: `check_magic_numbers` (`Color.WHITE` at `game/battle/battle.gd:1660`), `test_damage` (Ashbrand's basic multiplier is 3.25 in the working tree), `test_tuning_panel` (feedback file edits). Nothing from Mydei.
- Captures: `reports/mydei_capture/` (`action3.png` basic, `swap_heavy.png` heavy, `heavy3.png` light, `swap_ultimate.png` fell back to light).
