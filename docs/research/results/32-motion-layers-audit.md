# Audit for the layered motion plan: skeletons, cloth physics, how clips play

> **Read this first.** Made on 30 December 2026 by a read-only helper for `docs/plans/motion-layers.md` (queue row MO1). It read files and
> the source `.glb` models only: Godot was not run, nothing was filmed. The main finding: hair and cloth physics already exist for nine
> heroes, Madara included. The list at the end says what was not checked.

**Answer:** The third layer (hair and cloth that lag and settle) already exists for 9 heroes, Madara included: he has 22 spring chains, a hit-stop freeze and a teleport reset. What is missing is a general additive layer for breathing and posture, plus tuning and more chains. No AnimationTree exists, and switching to one looks like a big change.

Terms: a *bone* is a joint of the model's skeleton. A *clip* is one stored animation. A *spring bone* swings a chain of bones behind the body. A *modifier* is code that adjusts bones after the clip. *Hit-stop* is the short freeze on a hit. A vertex is *weighted* to a bone when that bone moves it.

**1. What exists**
- Data: `game/content_types/skirt_physics_data.gd` (chains with stiffness, drag, gravity, radius; wind; centre; colliders, the invisible body shapes that keep cloth out of the body). A skin links it in `skirt_physics` (`game/content_types/skin_data.gd:147`), and `tools/validate_content.gd:254-263` checks it.
- Built in `game/battle/combatant_view.gd:300-350` as a Godot `SpringBoneSimulator3D` named "SkirtPhysics" with capsule colliders.
- Heroes with it: alice 28 chains, archer 22, gilgamesh 14, jotaro 4, madara 22, mash 25 (other outfits 23/34/23), mydei 34, phainon 32, saber 24, welt 1. Lasignora (a skin, 5) too. Files are `content/presentation/<name>_cloth.tres` (`lasignora_skirt.tres`). All have wind 0.
- Between moves there is no reset, so swings carry over. `reset()` happens only on jumps: `_forget_motion` (`combatant_view.gd:1791-1795`) and `place()` (`:2104-2105`).
- Clock: clip and skeleton are advanced by hand (`:250-252`, `tick` `:1465-1516`). Slow-down is `set_time_factor` (`:1563`), hit-stop is `freeze_body` (`:1593`, called at `game/battle/battle.gd:2493,2497`). See `game/battle/README.md:93`.

**2. How animations play**
- One `AnimationPlayer`. `_play_clip` (`combatant_view.gd:921-949`) plays the move and queues the return to idle. `warp_clip`/`_advance_warped` (`:951-1001`) remap clip time.
- Switches are smoothed by `game/battle/pose_inertializer.gd` (fades from the last shown pose) with settings in `content/animation_map/motion_smoothing.tres`.
- Ultimates are timelines whose `clip` cues call `play_now` (`game/battle/cue_player.gd:671,1392`; `:1027` in the view).
- Modifier order is fixed (`combatant_view.gd:140`): clip fade, head look, eyes, squash, worn things, weapon steer, grip, cloth last.
- Other bone writers: `face_player.gd:262-266`, `hand_grip.gd:22`, `archer_bow_fx.gd:168,185`, `thrown_blades.gd:155`. I found no foot-fixing code.
- AnimationTree: none in game code. The view relies on `AnimationPlayer` calls (queue, seek, current clip) throughout, so a tree means reworking it. A new small modifier placed before `cloth` is the smaller route (my inference). A breathing "over" recipe that is baked into a clip also exists (`tools/anim/move.py:46-47`).

**3. Film tools**
- `tools/move_video.sh:58` uses Godot's movie writer with `--fixed-fps`, so game time steps evenly and not in real time. Heroes default to 30 frames a second (`:49`), bosses and `--enemy` to 60 (`:38,47`).
- `tools/screenshot.sh:52` uses fixed 30. `docs/testing.md:88,106` says screenshots come out byte-identical.
- Inference: springs may look different at 30, 60 and the live game's variable rate. Not tested.

**4. Madara detail** (table below covers all heroes)
- Model: `assets/characters/madara/madara.glb`, 214 bones, no scaled bones.
- Spring chains (`content/presentation/madara_cloth.tres`, linked at `content/skins/madara_default.tres:50`):
- Capes, all under `Hips`: `L_frontcape_bone1`(4 bones, tip unweighted), `L_sidecape_bone1`(2), `L_backcape_bone1`(2), `R_frontcape_bone1`(3), `R_sidecape_bone1`(2), `R_backcape_bone1`(2).
- Hair chains, under `Head` > `Head1` > `FaceCenter` > `FaceHair`: `hair_B02>B03>B04`, `hair_L02>L03`, `L04>L05`, `L11>L12`, `R02>R03`, `R04>R05`, `R17>R18`, `R15>R16`, `R12>R13>R14`.
- Single-bone tips: `hair_B11`, `hair_BL01`, `hair_BR01`, `hair_T01`, `hair_T02`, `hair_TL01`, `hair_TR01`.
- These hang from branching parents (`hair_B01`, `hair_L01`, `hair_R11`, `hair_R01`), which are not sprung.
- Weighted but **not** sprung (armour plates, rigid today): `F_Armer_bone01`(4), `L_SideArmer_bone01`(4), `R_SideArmer_bone01`(4), all under `Hips`; `L_SholdArmer_bone02`(3) under `LeftShoulder`, `R_SholdArmer_bone02`(3) under `RightShoulder`; `L_SholdArmer_bone01`, `R_SholdArmer_bone01` under `Spine1`; `back_wear01` under `Spine`.
- Other non-body bones: `Center_Position_Sword`>`Attach_Sword` (`Spine1`), `L_Hand_Weapon_cnt_tr`, `R_Hand_Weapon_cnt_tr` (hands), `CharacterRoot`, twist helpers `LeftArmBend1-3`, `LeftForeArmBend1-3`, `LeftLegBend01-03`, `LeftUpLegBend01-02` (and Right versions), and face bones (jaw, lips, brows, eyelids).
- Clips (skin lines 40-60), all in `madara_anims.res`: `Madara_Idle_Stand` plus `_ArmsCrossed`/`_GunbaiShift` (`pipeline/madara/make_idles.gd`), `Madara_Basic_GunbaiStrike` (`make_basic.gd`), `Madara_Light_GreatFire` (`make_light.gd`), `Madara_Heavy_SusanooSweep` (`make_idles.gd`), `Madara_Ultimate_TengaiShinsei` (`make_ultimate.gd`).
- The idle **already breathes** (`make_idles.gd:109-121`: chest, upper chest, neck, head). Stagger clips are imported from Mydei.

**5. Past research**
- 07: use the built-in spring node, centre on the character, add colliders, one clock, reset on teleport. Built.
- D01: set stiffness by bone length, add `LimitAngularVelocityModifier3D` to stop chains flipping, start no chain inside a collider. The limiter is not in the code. Saber's skirt stiffness is 0.6 against its proposed 1.6.
- E02: bake stagger, settle and breathing; run cloth, head turn and hit wobble live. A breathing layer exists; its `polish_recipe.py` was not found in `tools/`.
- A06: parts stop in order, one overshoot, hair and cloth lag. Whether templates adopted the timing: not checked.
- `docs/animation/fluidity.md:61-63,227-228,308`: give cloth a push (`gust`), cure stiffness with breath, weight shift and staggered stops.
- `flow-and-impact.md:11`: a body swaying a few degrees is not an action.

**6. Risks**
- A new modifier must go before `cloth`; `tests/unit/battle/test_fighter_clock.gd:141-144` expects springs last.
- Anything running on its own process clock breaks hit-stop, because it must advance only through `tick`.
- Added breathing doubles Madara's baked breathing.
- Clips must not also key sprung bones (`tools/anim/import_clip.gd:734`).
- Fast moves can flip short hair chains (D01's measurement, not reproduced).
- Teleports outside `place`/`_forget_motion` would whip cloth (`tests/unit/battle/test_coat_centre.gd:20`).
- `keeps > 0` hit-stop lets the attacker's cloth keep moving, on purpose.
- Mash's outfits have different skeletons and separate cloth files. Sonic, Kiana and Raiden Mei have a scaled armature node, so spring sizes may need checking after import.

**Per-hero table.** "Sim" means sprung today. Scale means a bone or armature node not at 1, read from the source `.glb`. Paths are `assets/characters/<id>/<id>.glb` unless stated. "/" lists alternative names.

| Hero | Bones | Scale | Chains (root, bones; Y = branches; weighted unless said) |
|---|---|---|---|
| alice | 172 | no | Sim 28: skirts `Bone_SkirtA01_L/R`(2), `B01`(4), `C01`(7,Y), `D01`; `Bone_RibbonA01/B01_L/R`; hair `Bone_HairF01_R`(9,Y), `J01_L`(10,Y), `H01_L`(3), `D01_R`(2), more; `Bone_Sleeve*`; hats. Single hair and ear bones unsprung |
| archer | 251 | no | Sim 22: `skirtBL/BR_a_01_JNT`(5,Y), `_b`(5), `skirtL/R_01_JNT`(8,Y), `RibbonA_L/R`(10,Y), `PendantA_L/R`(3), `HairA-D_01_JNT`(2), belts. Unsprung: collars, `HairE..T` singles |
| gilgamesh | 300 | no | Sim 14: `Skirt_01_JNT` tree(80,Y), `HairF_a_01_JNT`(3). About 33 single hair bones and trouser pieces unsprung; `Armour_a_L_01_JNT`(6,Y) unsprung |
| gintoki | 240 | no | None sim. `OPTION_10..40`(6 each, waist), others under head, elbow, spine; meaning not identifiable from names |
| jotaro | 157 | no | Sim coat: `l_cloth01`(4), `l_cloth05`(3), `r_cloth01`(4), `r_cloth05`(3). Hair rigid; collar singles |
| kenshiro | 119 | no | Rigid: face, twist, collar singles only |
| kiana (`assets/characters/kiana_rigged.glb`) | 65 | yes, 0.01 | Rigid |
| madara | 214 | no | See section 4 |
| mash | 469 (597/476/531) | no | Sim: hair under `head_m` (`hair*_osg_root`), `skirt_Back_exp`, `skirt_Front_exp`, `skirta1/2/3/5_l/r_exp`(3; `skirta2` unweighted). Outfits in `skins/<name>/mash_<name>.glb` |
| mydei | 296 | no | Sim 34: `Braid_R_00_JNT`(5), many `Hair*_00_JNT`, skirts `skirtBL/BR/L/R...` up to 11,Y. `L_BeltBack1_JNT`(8,Y) unsprung |
| phainon | 292 | no | Sim 32: `HairFM_00_JNT`(7,Y) and other hair, `Ribbon*`(up to 11,Y), skirts, `ClothL_a_00_JNT` partly. Collar, belt, armour unsprung |
| saber | 294 | no | Sim 24: `Skirt*_00_JNT` tree, ribbons (head, neck, shoulder), `HairL/R_d/e`, `HairTop`. `HairL/R_a-c`, `HairM` unsprung |
| shirou | 75 | no | Rigid |
| welt | 194 | no | Sim 1: `ClothBack1_JNT`(4). Unsprung: `ClothA1..G1_JNT`(4), belts, hair bones (mostly 1-2, `HairF1` 4,Y) |
| ashbrand, brann, dax, liora, mora, tamsin | 65 | no | Mannequin (`assets/animations/ual1/UAL1_Standard.glb`), rigid |
| garrow, orrin, vexa, zephyra | - | - | No model |
| Skins: sonic | 144 | yes, 0.0254 | Quills `Needle_B_C/L/R`, `Needle_U_C/L/R`(2), `HeadTop`(5,Y); not sim |
| star_platinum | 146 | no | `fl/fr/bl/br_cloth01`(2); not sim; no hair bones |
| lasignora | 140 | no | Sim 5 skirt; `+AmiceB`, `+HairB`, `+HairS` unsprung |
| raiden_mei | 65 | yes, 0.01 | Rigid (bone count; names not inspected) |
| raiden_shogun | 128 | no | `+HemB`, `+HairB`, `+SleeveS`, `+Bowknot` chains; none sim |

**Not checked**
- Nothing was run or looked at: no Godot, no tests.
- Scale and weights come from source files, not Godot's imported result.
- Whether `mydei_midnight` and the Sonic recolour skins carry cloth settings.
- What Gintoki's `OPTION` chains are.
- Any visual quality claim.
