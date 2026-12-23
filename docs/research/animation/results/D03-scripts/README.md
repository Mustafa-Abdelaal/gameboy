# D03 scripts

Run from the repository root with Python 3 and numpy. Set `REPO=.` first. Tests T5 and T8 also need a clip built by the recipe builder in Godot 4.8 (command below); everything else needs no Godot. All were run on 2026-12-23.

| File | Test | What it does |
|---|---|---|
| `fk.py`, `rsrc.py` | | Helpers copied from the C06 research (first written for A08): read Godot `.res` clip files and work out where each bone is. |
| `glbmesh.py` | | Reads glTF meshes, skins and node transforms. |
| `handlib.py` | | Shared maths: a finger's curl in the recipe builder's own terms (same axis and degrees as `tools/anim/pose_lib.gd`), wrist bend and forearm roll. |
| `t1_fingers.py` | T1 | Every frame of every clip of Saber, Phainon, Welt, Archer, Mydei and Gilgamesh: per-finger curl, thumb, wrist bend, hand and forearm roll, ElbowPart1 roll. `REPO=. python3 -I t1_fingers.py t1_all.json saber phainon welt archer mydei gilgamesh` (17 MB output, not kept). |
| `a_fingers.py`, `a_twist.py`, `a_wrist.py`, `a_hits.py`, `a_cluster.py` | T1 | Summaries of `t1_all.json`. Outputs `a_*.out`. `a_cluster.py 7` reads `rows.json`, which `a_fingers.py` writes. |
| `t2_grip.py` | T2 | Do the fingers wrap the handle? Star Rail's own holding pose and the builder's curl 0 to 1, measured in the weapon's frame, for Saber's sword, Phainon's greatsword and Welt's cane. Output `t2_grip.out`. |
| `handle.py` | T2 | Handle radius along a weapon mesh. |
| `t3_thumb.py`, `t3b_thumbaxis.py`, `t3c_thumbcurl.py` | T3 | Where the thumb tip goes: Star Rail fists and grips against the builder's curl, and the axes Star Rail turns each thumb bone about. |
| `t4_twist_skin.py` | T4 | How thin the forearm skin gets when the wrist rolls, with the models' real skin weights, for three ways of sharing the roll. Output `t4_twist_skin.out`. |
| `helpers.py` | T4 | Lists the helper bones and how far a clip turns them. |
| `D03Curl.json`, `D03Wrist.json`, `t5_builder.py` | T5 | Two test recipes built by the real builder; the script checks that `handlib.py` reads the builder's curl exactly, and measures the wrist the builder gives for five blade aims. Output `t5_builder.out`. |
| `t6_handle_angle.py` | T6 | Angle between the hand's long axis and the blade as each skin attaches the weapon. Output `t6_handle_angle.out`. |
| `t7_models.py` | T7 | How close a recipe can get to Star Rail's real hand shapes with one curl per hand, one per finger, and one per finger plus a wrapping thumb. Output `t7_models.out`. |
| `mk_example.py`, `D03_TwoHandCutHands.json` | T8 | The worked example: C06's two-handed cut with D03's hand keys, a reach fix and a rear-hand blade aim. `python3 -I mk_example.py docs/research/animation/results/C06-scripts/C06_TwoHandCut.json D03_TwoHandCutHands.json` |
| `saber_weapons_test.json` | T8 | Saber's sword attach from `content/skins/saber_default.tres`'s numbers written as a `weapons.json` (scratch test only, not installed in `pipeline/`). |
| `t8_example.py` | T8 | Measures a built clip: curl, wrist, roll and the gap between the two fists. Output `t8_final.out`. |
| `t9_rigs.py` | T9 | Does the builder's finger-curl axis suit each rig's resting hand? Output `t9_rigs.out`. |

Building the T5 and T8 clips (in a scratch copy of the repo, with the recipe copied into `tools/anim/recipes/` and, for T8, `saber_weapons_test.json` copied to `pipeline/saber/weapons.json`):

```
tools/godot.sh headless --script res://tools/anim/build_library.gd -- --model res://assets/characters/saber/saber_model.tscn --out res://d03_final.res --recipes D03_TwoHandCutHands,C06_TwoHandCut
REPO=. python3 -I docs/research/animation/results/D03-scripts/t8_example.py saber <scratch>/d03_final.res --grip=docs/research/animation/results/D03-scripts/saber_weapons_test.json D03_TwoHandCutHands C06_TwoHandCut
```
