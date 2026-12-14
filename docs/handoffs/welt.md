# Welt: playable hero (handoff)

Welt (Honkai: Star Rail character, private hobby build) is wired as a playable hero with a base kit:
model, his own animation clips, a Gravity Cane weapon, stats, five moves, hit marks, and entries in the run data.

## What is wired
- Skin `content/skins/welt_default.tres`: idle, basic, ultimate, hit, defeat and each move use his own clips (`imported/Ani_*`). The weapon scene and its offset were left as they were.
- Character `content/characters/welt.tres`: stats below, sword class, the five moves, the default skin.
- Moves in `content/moves/welt_*.tres` (created from stock templates by `tools/make_character.sh`, then renamed and edited by hand).
- Weapon `content/weapons/welt_weapon.tres` ("Gravity Cane", sword class, signature move Welt's `welt_signature`).
- Hit marks `content/clip_marks/welt.tres`: the moment each blow lands, from `tools/anim/detect_hits.sh`.
- Run data `content/run/run.tres`: Welt added to the roster, the character list (crowd entry, rarity 1, price 1) and the weapon list.
- New slow status `content/statuses/welt_gravity_slow.tres` (a copy of the existing speed-down status, aimed at all enemies).

## Clip mapping
| Slot or move | Clip | Length |
|---|---|---|
| Idle | `imported/Ani_StandBy` | |
| Basic (Gravity Strike) | `imported/Ani_Skill01` | 2.5 s |
| Light (Bouncing Gravity, 3 hits) | `imported/Ani_Skill02` | 3.4 s |
| Heavy (Crushing Gravity, all enemies) | `imported/Ani_MazeSkill01` | 4.9 s |
| Ultimate (Gravity Well) | `imported/Ani_Ultimate`: `Ani_Skill03` (the cane push, 1.5 s) joined to `Ani_Skill03_End` (overhead raise and slam, trimmed to 1.7 s, turned -124 degrees to face the enemies), 0.2 s blend | 3.4 s |
| Assist | `imported/Ani_MazeAttack01` | 3.6 s |
| Hit reaction | `imported/Ani_Hit_L` | |
| Defeat | `imported/Ani_Die` | |

Hit marks: basic 1.07 s; light 0.42, 0.97, 1.10 s; heavy 0.35 s; ultimate 0.85 s (the push) and 2.65 s (the slam); assist 0.30, 0.45 s.

The joined ultimate clip is built by `tools/anim/join_clips.gd` from `pipeline/welt/joins.json` (rerun it after the parts change: `tools/godot.sh headless --script res://tools/anim/join_clips.gd -- --spec=res://pipeline/welt/joins.json`). `Ani_Skill03_Ready` (the held pose while choosing the ultimate) is imported but not played: the battle has no held-pose-while-selected system.

## Stats
HP 900, attack 150, defense 55, speed 100, energy bar 120. Basic gives 1 skill point. Light and heavy cost 1 skill point each. Ultimate costs 108 energy. Assist and support skill (attack up, from `support_attack_aura`) as rolled by the template tool.

## Not done or not verified
- The heavy's "bounce to random enemies" is not built: it hits the picked enemy three times. Its description says so.
- The ultimate's slow is aimed at all enemies in the data; it was not confirmed in a battle.
- Hit marks were taken from the detection tool's top candidates, not checked frame by frame.
- Welt's own attack was not captured in a battle recording; the one recording taken was of another hero's action.
- Welt's signature move uses placeholder numbers.
- Checks: `tools/anim/ready_check.sh welt` gives READY with 8 warnings (mostly arms passing into the body, very fast moves, a slight foot sink in the defeat clip). Content validator: 0 problems. `tools/verify.sh`: all checks pass except the tests file below.
- Not mine: `tests/unit/run/test_endless_pattern.gd` (untracked, from another session) has a parse error at line 50, so the tests step fails. Also known: test_tweak_hero_attack_in_data_raises_damage and the lambda message in the battle scene test.
