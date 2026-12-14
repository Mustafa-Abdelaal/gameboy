# 13 · Animation quality: blending, layers, IK, retargeting, checks

> **Read this first**
> **Answer:** the game already has per-move blend times, but `combatant_view.gd` calls `_anim.stop()` before every attack and hit, which switches all of them off, so every attack and hit starts with a one-frame jump of up to 78°. Fix that first; then add Godot 4.6+ IK and look-at nodes and a few new automatic checks. No new tool or AnimationTree is needed yet.
> **Confidence:** high for the bug, the fix and the IK nodes (all run in Godot 4.8 on copies of Welt). Medium for the suggested blend times and new check limits (measured on our clips, not yet watched in the game).
> **Next step (about 1 hour):** in `game/battle/combatant_view.gd` line 352, drop `_anim.stop()`; when the same clip must restart, call `_anim.play(clip)` then `_anim.seek(0.0, false)`. Watch Welt's basic attack and a hit before and after.

Research for brief [`13-animation-quality-and-retargeting.md`](../13-animation-quality-and-retargeting.md). Written 2026-12-14 against repo `main` at `b11a3e6` (2026-12-14), Godot **4.8-stable** (`6b1d9928d`, Linux build). Nothing in the game, its tools or its content was changed. Every test ran in a scratch folder outside the repo (`/home/user/scratch13` on a cloud Linux machine), on copies of the committed Welt, Mydei and Archer files. No game files or extracted assets were added to the repo.

Marks used on every claim, with a source number [S#] from the list at the end:

- **verified**: I read it in the primary source (engine source or class reference at the `4.8-stable` tag, our repo) or ran it myself on 2026-12-14.
- **reported**: a secondary source, a talk page or a product page says so, and I did not run it.
- **guess**: my own judgement, with the reason.

Numbers in degrees are the largest rotation difference over the main body bones (hips, spine, chest, neck, head, shoulders, arms, hands, legs, feet; 20 bones in the switch tests, 22 with the toes in the clip audit) unless the text says otherwise. "Per frame" means one frame at 60 frames per second.

---

## 1. What the brief gets wrong or already has

1. **"No clip blending rules" is wrong, but the rules do nothing today.** `content/animation_map/motion_smoothing.tres` already sets blend times per kind of move: 0.12 s default, 0.10 s into an attack, 0.06 s into a hit, 0.25 s back to idle, 0.12 s into defeat, plus cubic curves and an anticipation step [S3] (**verified**). But `_play_clip` in `game/battle/combatant_view.gd` (lines 351 to 357) calls `_anim.stop()` before `_anim.play(clip)` [S2]. In Godot 4.8, `stop()` marks the current clip as off and clears pending blends, and `play()` only cross-fades from a clip that is still on (`animation_player.cpp`, `play_section` lines 459 to 509 and `_stop_internal` lines 819 to 838) [S10]. So attacks, hits, callbacks and one-shot clips all cut in without a blend. Only defeat, the queued settle back to idle, and the idle loop itself blend. **verified** in code and by test: Welt idle → `Skill01` with a 0.10 s blend, one frame after the switch, the pose is 0.1° from the attack's first frame and 75.7° from where idle was (a snap). Without `stop()` it is 14.8° from idle and still blending [S31].
2. **"Fix start snaps and drift" is partly solved.** Welt's journey notes say all 22 `Ani_*` clips were re-ported with all 194 bones, root motion was turned off for `MazeSkill01`, `Hit_L` and `Skill03`, and the worst clips were trimmed (`Skill03` 3.3 to 4.8 s, `Hit_L` 0.05 to 1.08 s, `MazeSkill01` 0.05 to 4.867 s). Archer's start snaps were trimmed at 0.05 s and the dash clips are played in place [S7] (**verified** in the docs and the import settings). What is still open: start snaps on clips nobody trimmed by hand, the second hit mark for `MazeAttack01`, and Welt's left arm going up to 0.10 m inside the body ("needs per-clip arm offset or an IK pass") [S7] (**verified** that the notes say so; the 0.10 m is **reported** by them, I did not re-measure it).
3. **Earlier claims the coordinator asked me to check:**
   - "The Kiana bone map is on every model": **already fixed**. Each character's `.glb.import` has its own map (Welt, Mydei and Archer use the Star Rail `Root_M` rig; Kiana, Raiden Mei and Kenshiro the Mixamo names; Alice, La Signora and Raiden Shogun `Bip001`) [S8] (**verified**).
   - "Welt's 83 clips move only 22 of 194 bones": **already fixed**. The journey notes say the 22 `Ani_*` clips were re-ported with all bones and the 61 old `Adv` clips removed [S7]. Today `welt_imported.res` holds 25 clips with 191 tracks each (**verified** by loading it [S31]); the few bones without a track fit the coat bones left to the spring-bone node (**guess**).
   - "The assist ends 1.14 m from its start": the current `MazeAttack01` ends 0.09 m from its start in the ground plane and never strays more than 0.11 m, though its first frame sits 0.11 m from idle's hips [S31] (**verified**). The 1.14 m figure does not match today's library; the drift was removed by the in-place setting.
   - "Clips are baked at 30 fps because `--fps` is not passed": **still true**. `tools/anim/import_clip.gd` line 222 still calls `doc.generate_scene(state)` with no frame rate (**verified** today). Brief 04 covers the fix [S9].
4. **One extra bug the brief did not ask about.** Hit-stop sets `_anim.speed_scale = 0.0` (lines 465 to 472) [S2]. That also freezes any blend in progress. That is fine once blends work, but it means a hit that lands during the first 0.06 s of a blend shows a half-blended pose for the whole freeze (**guess** from how `speed_scale` scales the blend clock; not tested).

## 2. Words used here

- **Clip**: one recorded animation, such as `Skill01`.
- **Cross-fade (blend)**: for a short time both the old and the new clip play, and the pose slides from one to the other.
- **Snap or pop**: the pose jumps a big angle in one frame. Readers see it as a glitch.
- **Gap**: the angle between the last pose shown and the first pose of the next clip. The bigger the gap, the longer the blend needs to be to hide it.
- **Inertialization**: instead of playing two clips at once, the new clip starts at once and the jump between the two poses is stored as an offset that fades to zero. It is cheaper and reacts at once. "Dead blending" is a close cousin by Daniel Holden [S22][S23].
- **Additive layer**: a small motion added on top of whatever clip plays, such as breathing or a flinch.
- **IK (inverse kinematics)**: you say where a hand or foot should be and the solver bends the arm or leg to put it there.
- **SkeletonModifier3D**: Godot's family of nodes that change the skeleton after the clip has been applied, every frame. IK, look-at, spring bones and retargeting are all modifiers in 4.8 [S17].
- **Root motion**: the travel of the hips (or a root bone) is taken out of the clip and given to the game, so the character really moves instead of walking away from its own body.
- **Motion warping**: stretching or bending root motion so an attack ends exactly on its target [S25].
- **Retargeting**: playing a clip made for one skeleton on another with different bone names, rest poses or proportions.
- **Foot sliding**: a foot that should be planted moves along the floor.

## 3. Findings

### 3.1 Blending and transitions (question 1)

**What Godot 4.8 offers** (all **verified** in the class reference and source at the 4.8 tag [S10][S11][S12]):

| Tool | What it gives | Notes for this game |
|---|---|---|
| `AnimationPlayer.play(name, custom_blend)` plus `playback_default_blend_time` and `set_blend_time(from, to, sec)` | A linear cross-fade from the clip still playing | What the game already uses. Blends only from a clip that is still on; `stop()` cancels it [S10] |
| `AnimationPlayer.queue()` | Plays the next clip when this one ends, with a blend | Used for the settle back to idle. A plain `play()` clears the queue (line 525 to 527) [S10], so dropping `stop()` does not pile up idle entries |
| `AnimationPlayer.play_with_capture()` | Blends from the current *values* of tracks marked for capture | Does not work for bone tracks. **verified** by test: still snaps [S31] |
| `AnimationTree` + `AnimationNodeStateMachine` | Named states with per-transition cross-fade times and curves | Good for many moving parts; heavy for a turn-based game whose order of clips is decided by code |
| `AnimationNodeOneShot` in an `AnimationTree` | Fires a clip over a base with fade-in and fade-out times, curves, and an "add" mix mode | The clean way to fire a flinch or hit over idle as a layer |
| `AnimationNodeTransition` | Switch between inputs with one cross-fade time | Simpler than a state machine |
| Godot 4.8 additions | `AnimationNodeObservers` signals, Makima curve interpolation, `BoneSpaceAdjuster3D` | From the 4.8 release data, which is still marked draft [S19] |

**How big the gaps are in our clips** (**verified**, my audit of every slot clip at 60 frames per second against idle's first frame [S31]). "Start gap" is the mean and worst bone angle between idle and the clip's first frame. "End gap" is the same at the clip's last frame.

| Clip | Welt start gap | Welt end gap | Mydei start gap | Archer start gap | Archer end gap |
|---|---|---|---|---|---|
| `Skill01` (basic) | 15.6° / 76.6° | 2.2° / 37.7° | 28.2° / 81.4° | 41.1° / 135.2° | |
| `Skill02` (light) | 18.0° / 54.4° | | 28.3° / 153.4° | 31.9° / 117.7° | 29.3° / 127.1° |
| `MazeSkill01` (heavy) | 26.1° / 82.8° | 20.1° / 74.1° | 29.9° / 94.5° | 35.6° / 130.4° | |
| `MazeAttack01` (assist) | 25.9° / 78.1° | 20.1° / 74.2° | 49.5° / 129.0° | 50.1° / 101.2° | |
| Ultimate | 17.6° / 87.7° | 28.5° / 74.3° | (none) | 19.9° / 104.3° (`Skill03`) | |
| `Hit_L` | 17.1° / 38.9° | | 0.0° / 0.1° | 32.4° / 66.4° | |
| `Hit_H` | 20.9° / 66.2° | | 33.0° / 85.8° | 37.1° / 99.9° | |
| `Die` | | 52.2° / 133.6° | | | 59.4° / 169.1° |

What that means: every attack and hit starts 40° to 150° away from idle on at least one bone, and many end 70° or more away. With no blend, that whole gap shows in one frame.

**What each way of switching looks like** (**verified**, Welt, idle at 0.7 s → new clip, largest per-frame change in the first 12 frames [S31]):

| Switch | `Skill01` | `Hit_L` | `MazeAttack01` | Reacts at once? |
|---|---|---|---|---|
| Cut (today, because of `stop()`) | 75.5° | 34.7° | 78.0° | yes |
| Cross-fade 0.06 s | 24.7° | 24.7° | 24.7° | no, old pose lingers 0.06 s |
| Cross-fade 0.12 s | 12.3° | 12.3° | 12.3° | no, lingers 0.12 s |
| Inertialization, half-life 0.05 s (my 40-line scratch modifier) | 15.6° | 8.6° | 16.1° | yes |
| `LimitAngularVelocityModifier3D` at 1440°/s | 24.0° (3 frames to catch up) | 24.0° | 24.0° | mostly |

The inertialization modifier cost nothing I could measure: 6,899 µs against 6,900 µs per frame of the whole headless loop, on all 194 bones (**verified** [S31]). The speed limiter is a 4.6 node meant to stop IK from spinning [S20]; it also clips real fast moves (Archer's clips reach 2,000°/s in normal play), so it is not a general fix (**verified** for the cap, **guess** for how bad the clipping looks).

**Restarting the same clip.** The comment on `stop()` says it is there "so a repeated shot starts the clip again". `play()` on the clip that is already playing does nothing (position stayed at 0.817 s in my test) [S31]. `play(clip)` followed by `seek(0.0, false)` restarts it and still blends from the old pose: 24.3° from the old pose one frame later, 0.04° from the clean clip after 7 frames (**verified** [S31]).

**Suggested blend times** (**guess**, reasoned from the gaps above: at 60 fps a gap of about 75° needs 0.10 to 0.12 s to stay under about 12° per frame; Daniel Holden calls about 0.2 s "a normal blend time" [S22], and Unity and Unreal leave the time per transition to the designer [S26][S25]):

| Transition | Today's value | Suggested | Why |
|---|---|---|---|
| Idle → attack, skill | 0.10 s | 0.10 to 0.12 s | Gaps up to 80° on Welt, more on Archer; still snappy |
| Idle → hit | 0.06 s | 0.06 s cross-fade, or inertialization | A hit must read at once; inertialization reacts on the same frame |
| Attack or hit end → idle | 0.25 s | 0.25 to 0.35 s | Many clips end 70° to 87° from idle; the settle is not time-critical |
| Anything → defeat | 0.12 s | 0.15 to 0.2 s | Falls start from any pose |
| Attack → next attack (chains) | 0.12 s default | 0.08 to 0.10 s | Keeps rhythm in multi-hit moves |

How turn-based and anime-style action games handle this in general (**reported** only as industry habit; I found no primary source that gives numbers for turn-based games): fast cut-ins on purpose for attacks, longer recovery blends, and hit reactions layered or inertialized so they read on the impact frame. Treat the table above as a starting point to tune by eye.

### 3.2 IK, look-at and other modifiers in Godot 4.x (question 2)

**Status in Godot 4.8** (**verified** in the class reference at the 4.8 tag [S13][S14][S15][S16][S17][S18] and the 4.6 article [S20]):

| Node | Since | Status in 4.8 | Use here |
|---|---|---|---|
| `SkeletonIK3D` | 3.x / 4.0 | Marked deprecated (`deprecated=""` in its class file) | Do not use |
| `IKModifier3D` (base), `TwoBoneIK3D` | 4.6 | Current. Two-bone IK is always deterministic | Feet on the floor, hand on a prop, arm out of the body |
| `FABRIK3D`, `CCDIK3D`, `JacobianIK3D` (`IterateIK3D`) | 4.6 | Current; deterministic only if the option is set | Spines, tails, long chains |
| `SplineIK3D`, `ChainIK3D` | 4.6 | Current | Tails, cloth strips |
| `LookAtModifier3D` | 4.4 | Current; forward axis, angle limits, ease time | Head and eyes toward the target |
| `AimModifier3D`, `CopyTransformModifier3D`, `ConvertTransformModifier3D`, `BoneTwistDisperser3D`, `LimitAngularVelocityModifier3D` | 4.5 or 4.6 (the 4.6 article counts 19 new modifiers between 4.4 and 4.6 [S20]) | Current | Aiming a weapon, copying a bone, spreading twist, calming spins |
| `SpringBoneSimulator3D` | 4.4 | Current; already used for Welt's coat | Hair, cloth |
| `RetargetModifier3D` | 4.4 | Current | Sharing clips without re-baking (see brief 04) |
| `BoneSpaceAdjuster3D` | 4.8 | New in 4.8 release data | Fixing bone axes at run time |

The 4.6 article says the solvers were kept minimal, that `TwoBoneIK3D` and `SplineIK3D` are always deterministic, that iterating solvers are deterministic only when set to be, and that "deterministic IK cannot avoid causing rotation with large angular velocities", which is what `LimitAngularVelocityModifier3D` is for [S20] (**reported**, from the engine team's own article dated 2025-12-16). It also says full documentation is still to come [S20].

**Tested on Welt's imported Star Rail rig** (**verified**, Godot 4.8 headless [S31]):

- `TwoBoneIK3D` on the right arm, target 8 cm out from the hand: hand ends 0.0000 m from the target, bone lengths unchanged. With influence 0.5 the hand moves half way (0.038 m).
- `TwoBoneIK3D` on a leg, target 10 cm up and forward, with a pole node in front: foot reaches the target exactly and the knee points forward. The foot bone itself tilts 15.7°, so foot planting needs a second step to keep the sole flat (another modifier or a copy of the old foot rotation).
- `LookAtModifier3D` on the head (the rig's head looks along +Z with Y up): with no limits the head points exactly at the target. With limits on (60° main, 30° second axis), a target 63° off to the side ends 29.7° off. The limits count from the pose the clip gives the head that frame, not from the body's facing [S15].
- A trap: `Skeleton3D.get_bone_global_pose()` called from normal game code returns the pose *before* modifiers. To read the IK result you have to read it during `Skeleton3D.skeleton_updated` or `SkeletonModifier3D.modification_processed` [S17]. My first test read it at the wrong time and showed "no effect".

**What each use would need here** (**guess**, from the code and the tests):

- **Foot planting**: only worth it where feet slide (see 3.3). Needs a "foot is planted" signal per frame. The cheapest one: a foot is planted when it is within 3 cm of its lowest height and moving down slower than a set speed. Plant a target there and fade the IK in and out.
- **Hand on weapon**: Welt's cane hangs from one hand through `BoneAttachment3D`, so it already follows the hand. IK is only needed for two-handed props or the off hand on a hilt. Not needed today.
- **Look-at**: the best value for little work. Idle and hit clips can turn the head toward the current target or attacker, with limits so the neck never twists past about 60°.
- **Arm out of body**: Welt's left arm up to 0.10 m inside the body [S7] could be fixed live with `TwoBoneIK3D` pushing the hand target outward when it is inside, or fixed once in the clip file by the existing `body_clearance` step.

### 3.3 Start snaps, drift and foot sliding (question 3)

**Start snaps** (**verified** [S31]). Besides the gap to idle (3.1), some clips have a jump between their own frame 0 and frame 1 that is far faster than the rest of the clip. In my audit, first-frame speed against the clip's own 95th-percentile speed:

| Clip | First-frame speed | 95th percentile | Read as |
|---|---|---|---|
| Welt `MazeSkill01` | 1,289°/s | 463°/s | spike at start |
| Welt `Hit_H` | 1,226°/s | 759°/s | spike |
| Welt `Die` | 1,261°/s | (falling) | spike |
| Mydei `Skill01` | 2,230°/s | 1,501°/s | spike |
| Mydei `Hit_L` | 1,440°/s | 559°/s | spike |
| Mydei `Hit_H` | 1,732°/s | 714°/s | spike |
| Mydei `Die` | 2,868°/s | | spike |
| Archer `Skill01` | 2,262°/s | 1,970°/s | borderline |
| Welt `Skill01` | 46°/s | 810°/s | clean |

A cross-fade does not hide this kind of spike, because it is inside the new clip. Ways to fix it:

| Option | What it gives | Cost | Risk |
|---|---|---|---|
| Trim by hand in the import settings (done for some clips today) | Clean start | Minutes per clip, by eye | Easy to miss clips |
| Automatic start trim: find the first frame after which speed stays under the clip's 95th percentile, trim to it at import | Same, for every clip | About half a day to add to `import_clip.gd` | Could cut a real fast wind-up; keep a per-clip override |
| Start offset at play time: `play_section(clip, start_time)` | No re-import | Small code change plus a per-clip number | Hit marks shift by the offset |
| Inertialization at the switch | Smooths both the gap and the spike | About a day to make the scratch modifier production-ready | Long half-life looks floaty |
| Pose matching: start the clip at the frame nearest the current pose | Smallest gap | Larger: search per switch | Overkill for authored attacks (**guess**) |

**Drift.** Most drift is already handled by the in-place and no-root-motion options [S4][S7]. What remains: `Hit_H` moves Welt's hips 0.26 m net; Archer's `Skill01` dash is played in place while the game slides the character with a tween (**verified** [S31][S2]).

**Foot sliding.** A naive count of planted-foot travel (foot within 3 cm of its lowest height) gives 50 to 160 cm per foot on the travelling attack clips (Welt `Skill01` 52 and 124 cm, Mydei `Skill02` 106 and 163 cm, Archer `Skill01` 131 cm on the left foot), but under 20 cm on Welt's `MazeAttack01` and `Hit_H`, and up to 14 m/s slide speed on Archer's `Hit_H` (**verified** measurement, but the measure is rough: it counts a foot that lifts slowly as planted, so treat it as an upper bound [S31]). The main cause is that dash clips are played in place while `move_to()` slides the whole character with a tween (line 573) [S2]: the feet step at the clip's speed, the body moves at the tween's speed (**guess**, from the code; fits the numbers).

Ways to fix sliding (**verified** that the parts exist in Godot [S11]; **guess** for the effort):

1. **Root motion instead of in-place plus tween.** Godot's `AnimationMixer.root_motion_track` plus `get_root_motion_position()` hand the clip's own travel to the game [S11]. The character then moves exactly as its feet do.
2. **Motion warping**, the industry way to make a root-motion attack land on its target: Unreal scales or skews root motion inside marked windows so the character ends where the target is [S25] (**reported**). Godot has no warping node (**verified**: no class in the 4.8 reference mentions warping of animation). It is a small script: scale `get_root_motion_position()` by (distance to target ÷ distance the clip travels) for the clip's travel window.
3. **Foot IK** on planted feet (3.2), as a final polish step.

### 3.4 Additive and procedural layers (question 4)

Two ways, both **verified** to exist in 4.8 [S12][S17]:

- **`AnimationTree` with `AnimationNodeOneShot` in add mode, or `AnimationNodeAdd2`**: authored additive clips (a breath, a flinch) are added on top of the base clip. Needs the game to move from plain `AnimationPlayer` to an `AnimationTree`, which changes how every clip is started.
- **A custom `SkeletonModifier3D`** with `_process_modification_with_delta()`: a small script that nudges bones every frame after the clip is applied. **verified** by building one (the inertialization modifier above, 40 lines of GDScript, no measurable cost on 194 bones [S31]). Breathing (a slow sine on spine and chest), a flinch (a quick rotation kick on spine and head that springs back), weapon sway (a lagging spring on the hand) and idle variation (slow noise on head and arms) are all the same pattern. This keeps `AnimationPlayer` as is.

**Recommendation for this game** (**guess**): custom modifiers, because the game starts clips from code in a fixed order and already has a spring-bone node on the skeleton; a tree would be a bigger change for the same result. Idle variations beyond a breath can come later from a second idle clip picked at random, which the animation map can already express.

### 3.5 Retargeting between different body sizes (question 5)

**What exists today** (**verified** [S4][S5][S7][S8][S9]):

- `tools/anim/import_clip.gd` already has its own retargeter: each bone's world-space change is copied, corrected for the angle between source and target rest bones (the "swing correction"), hips height is scaled by the ratio of leg lengths, and a same-skeleton mode copies every bone. Options trim, play in place, drop root motion, exclude bones, and push arms out of the body (`body_clearance`).
- `docs/pipeline/authoring-animations.md` already describes offline leg IK for new clips (a "FootPos" recipe).
- Godot's own import retargeting (`BoneMap`, `SkeletonProfileHumanoid`, the rest fixer) and `RetargetModifier3D` are reviewed in brief 04 [S9].

**What Godot's docs say about different sizes** (**verified**, docs source [S21]): "Normalize Position Tracks" scales hip travel by hip height "since sharing the moving animation between models with different heights may cause the appearance of slipping due to the difference in stride length"; "Fix Silhouette" "cannot fix silhouettes which are too different"; and the docs point to the separate "Realtime Retarget Module" for keeping original rest poses. Our script's leg-length ratio does the same job as the first option.

**What still goes wrong across sizes, and the fix** (**guess**, reasoned from how the retargeter works; not tested cross-character in this research):

| Problem | Cause | Fix |
|---|---|---|
| Feet slide or float | Hips scaled by leg ratio, but stride and foot plant timing come from the source | Root motion scaled by the same ratio; foot IK on planted frames |
| Hands go into the body or miss the other hand | Arms are copied by angle; shoulder width and chest depth differ | `body_clearance` (offline, exists); live `TwoBoneIK3D` push-out |
| Hands miss a prop or a target | Arm length differs | IK to a prop marker |
| Head clips through hair or collar | Neck length differs | Look-at limits, or bone exclusion |

**Other retargeting tools** (prices and licences **reported**, read 2026-12-14 or stored copies as dated):

| Tool | Kind | Cost and licence | Notes |
|---|---|---|---|
| Godot import retarget + `RetargetModifier3D` | Engine | Free, MIT | Brief 04 |
| Our `import_clip.gd` | Repo | Ours | Already handles our rigs |
| "Retarget" add-on by KBS-DEV, Blender Extensions | Blender | Free, GPL-3.0 or later; Blender 5.0+ only; v5.1.1 | Forked from Expy Kit and AnimAide; presets for Mixamo, Unreal, VRoid, MMD, Daz, Auto-Rig Pro [S27] |
| Expy Kit (BallsAndNinjas) | Blender | €0+ with a paid premium build | Mapping presets, root-motion transfer, "bind to armature" [S28] |
| Auto-Rig Pro (Remap is part of the Full edition) | Blender | $50 Full, $25 Lite without Remap; Blender 2.93 to 5.3 | Widely used; paid [S29] |
| Rokoko retargeting add-on | Blender | Free | V-Sekai's fork was archived in 2022 "due to creating a Godot retargeting method" [S30] |
| Learned retargeters from research papers | Research | Free code, research licences | Built to stop self-contact and sliding, but not tied to our rigs; **guess**: not worth it here |

Nothing on that list does better for us than our own tool plus a foot and hand IK pass, because our clips come from the same family of rigs (**guess**, based on the bone maps in [S8]).

### 3.6 `ready_check` against industry checks (question 6)

**What we check today** (**verified** [S5][S6]): paths exist; no NaN; loops close (1°, 1 cm); pops (warn at 2,500°/s, fail at 6,000°/s between keys); knees and elbows bend the right way; spine, neck and head bend limits (40/70°, 50/80°, 60/90°); hips tilt (warn 60°); foot sinks below rest height (warn 3 cm, fail 8 cm); joints below the floor; arms inside the body; model and AnimationPlayer load; skin exists; slot clips exist; hit marks exist; asset row and overview picture. Brief 04 adds key rate, bone count, track coverage, blend shapes, scale and budgets [S9].

**Missing checks I suggest** (limits are **guess** starting points from the audit numbers in 3.1 and 3.3; each can be computed with code I ran in scratch [S31]):

| New check | Why | Suggested limit |
|---|---|---|
| Start gap to idle (worst body bone) | Shows how long the blend must be | Warn over 90°, note the needed blend time |
| End gap to idle | Long settles or visible pops back to idle | Warn over 90° unless the clip queues a return clip |
| First-frame spike: frame 0→1 speed against the clip's 95th percentile | Catches start snaps that blends cannot hide | Warn over 2× and over 1,000°/s |
| Planted-foot slide (foot near floor *and* not moving down) | Catches sliding at import, not in play | Warn over 5 cm per plant |
| Net hips travel in the ground plane | Catches drift when in place is expected | Warn over 0.1 m for in-place clips |
| Hit marks inside the clip (after trims) | Trims can push a mark past the end | Fail if a mark is beyond the clip length |
| Hit mark lands near the fastest frame of the striking hand | Marks that do not match the swing | Warn if more than 0.1 s from the peak |
| Hand-to-prop distance (for weapon slots) | Weapon floats off the hand | Warn over 3 cm |
| Blend actually happens (one runtime test that plays idle → attack and checks the per-frame jump) | Would have caught the `stop()` bug | Fail over 30° per frame |
| Root motion consistency: clip travel against the distance the game moves the character | Catches the in-place + tween sliding | Warn over 20% difference |

## 4. Options and recommendation

| Option | What it gives | Cost | Risk |
|---|---|---|---|
| A. Remove `stop()` from `_play_clip`; same-clip restart by `play()` + `seek(0, false)` | Turns on the blends that already exist; removes 35° to 78° one-frame jumps on every attack and hit | About 1 hour | Very low; tested in scratch |
| B. Retune blend times per the table in 3.1 | Smoother settles and falls | 1 to 2 hours, by eye | Low |
| C. Inertialization modifier for hits (and maybe all switches) | Hits react on the impact frame with no snap | About 1 day to clean up the scratch modifier and add a setting | Low to medium: half-life needs tuning |
| D. `LookAtModifier3D` on the head toward the target | Characters look at who they hit and who hits them | Half a day | Low; limits stop neck twists |
| E. Custom modifier layers: breathing, flinch, sway | Life in idle and stronger hits without new clips | 1 to 2 days | Low; easy to switch off |
| F. Automatic start trim and new checks in `qa_library.gd` / `ready_check` | Catches snaps, drift and sliding at import | 1 to 2 days | Low; keep per-clip overrides |
| G. Root motion + simple warping for dash attacks, replacing in-place + tween | Removes most foot sliding on moves that travel | 2 to 3 days | Medium: touches the battle movement code and hit timing |
| H. Foot IK and arm push-out at run time | Fixes the last sliding and Welt's arm in the body | 2 to 4 days | Medium: needs a reliable "foot planted" signal |
| I. Move to `AnimationTree` | Built-in layering and state machines | 3 to 5 days | Medium to high: rewrites how clips start; not needed for A to H |
| J. Switch to a Blender retargeter | Another toolchain | Days, plus learning | Not needed: our tool already covers our rigs |

**Recommendation: A first, then B, then D and C, then F; keep G and H for when travelling attacks look wrong in play; skip I and J for now.** Reason: A is the single change with the biggest effect, it is one line plus a restart case, and it turns on work already done in `motion_smoothing.tres`. Everything after it builds on plain `AnimationPlayer` plus modifier nodes, which this game already uses (spring bones), so no new system is needed (**verified** for A's effect; **guess** for the order of the rest).

Sketch of A (not applied to the game; for whoever makes the change):

```gdscript
func _play_clip(clip: StringName, kind: StringName = &"attack") -> void:
	_set_blend(kind)
	if _anim.current_animation == String(clip):
		_anim.play(clip)
		_anim.seek(0.0, false)  # restart the same clip but keep the cross-fade
	else:
		_anim.play(clip)        # play() blends and clears the old queue
	if _has_clip(&"idle"):
		_set_blend(&"idle")
		_anim.queue(_clips[&"idle"])
```

## 5. Do first

| Step | What | How long |
|---|---|---|
| 1 | Option A in `combatant_view.gd`, then watch Welt's basic attack, a hit and a double hit | 1 hour |
| 2 | Add the "blend actually happens" runtime check from 3.6, so the bug cannot come back | 2 hours |
| 3 | Retune blend times (3.1 table) by eye with all three characters | 1 to 2 hours |
| 4 | `LookAtModifier3D` on each character's head, target set by the battle code, limits 60° / 30°, ease 0.25 s | Half a day |
| 5 | Inertialization modifier for hits (start from the 40-line scratch version described in 3.1) | 1 day |
| 6 | Start-gap, end-gap, first-frame-spike and hit-mark checks in `qa_library.gd` | 1 day |

## 6. What I could not check

- How the fixes look on screen. All tests were headless numbers; nobody watched the result.
- The exact pose of Welt's left arm inside the body (0.10 m is from the journey notes) and whether live IK fixes it without new problems.
- Cross-character retargeting with the repo's tool (for example a Welt clip on Archer). I did not run it in this research; the table in 3.5 is reasoning.
- Industry blend times for turn-based games: I found no primary source with numbers. The suggested times come from our own gaps.
- Unity's and Unreal's default transition times: the pages I read describe the settings but give no default [S25][S26].
- The foot-slide numbers are a rough upper bound (see 3.3).
- The 4.8 release data is still marked draft; the 4.8 class reference matched it for the nodes I used.
- Brief 07 (physics bones) and brief 14 (animation sources) run in parallel; I did not read their results.

## 7. Sources

- [S1] Brief: `docs/research/13-animation-quality-and-retargeting.md`, repo `main` at `b11a3e6`.
- [S2] `game/battle/combatant_view.gd`, `main` at `b11a3e6`: line 125 (default blend time), lines 351 to 363 (`_play_clip`, `_set_blend`), 381 (`play_attack`), 442 to 472 (`play_hit`, hit-stop `speed_scale`), 573 (`move_to` tween), 650 (`play_defeat`), 168 and 219 (spring bones, `BoneAttachment3D`).
- [S3] `game/content_types/motion_smoothing.gd` and `content/animation_map/motion_smoothing.tres` (lines 8 to 14), `main` at `b11a3e6`.
- [S4] `tools/anim/import_clip.gd` (retarget, hips ratio, trim, in-place, no-root-motion, clearance; line 222 `generate_scene`), `main` at `b11a3e6`.
- [S5] `tools/anim/qa_library.gd` (limits at lines 15 to 29), `tools/anim/body_clearance.gd`, `main` at `b11a3e6`.
- [S6] `tools/anim/ready_check.py`, `ready_check.gd`, `ready_check.sh`, `main` at `b11a3e6`.
- [S7] `docs/pipeline/welt-journey.md` (lines 31, 33, 60, 81 and the clip list), `docs/pipeline/archer-journey.md`, `docs/pipeline/authoring-animations.md`, `main` at `b11a3e6`.
- [S8] `assets/characters/*/*.glb.import` bone maps and `tools/anim/bonemaps/`, `main` at `b11a3e6`.
- [S9] `docs/research/results/04-godot-import-quality-and-cost.md`, `main` at `b11a3e6`.
- [S10] Godot `scene/animation/animation_player.cpp` (`queue` line 383, `play_section` lines 459 to 530, `_stop_internal` lines 819 to 838) and `doc/classes/AnimationPlayer.xml` (`playback_default_blend_time` default 0.0): https://github.com/godotengine/godot/blob/4.8-stable/scene/animation/animation_player.cpp
- [S11] Godot `doc/classes/AnimationMixer.xml` (`root_motion_track`, `get_root_motion_position`, `root_motion_local`, deterministic, capture): https://github.com/godotengine/godot/blob/4.8-stable/doc/classes/AnimationMixer.xml
- [S12] Godot `doc/classes/AnimationNodeOneShot.xml` (fade times, curves, `mix_mode`, `break_loop_at_end`), `AnimationNodeTransition.xml`, `AnimationNodeStateMachineTransition.xml`, `AnimationNodeAdd2.xml`: https://github.com/godotengine/godot/tree/4.8-stable/doc/classes
- [S13] Godot `doc/classes/SkeletonIK3D.xml` (class marked deprecated): https://github.com/godotengine/godot/blob/4.8-stable/doc/classes/SkeletonIK3D.xml
- [S14] Godot `doc/classes/IKModifier3D.xml`, `TwoBoneIK3D.xml`, `IterateIK3D.xml`, `FABRIK3D.xml`, `CCDIK3D.xml`, `JacobianIK3D.xml`, `SplineIK3D.xml`, `ChainIK3D.xml`: same folder.
- [S15] Godot `doc/classes/LookAtModifier3D.xml` (limits relative to the pose before the modifier; `use_angle_limitation` default false): same folder.
- [S16] Godot `doc/classes/LimitAngularVelocityModifier3D.xml` (`max_angular_velocity` default 2π per second, `exclude`): same folder.
- [S17] Godot `doc/classes/SkeletonModifier3D.xml` (`_process_modification_with_delta`, `modification_processed`) and `Skeleton3D.xml` (`modifier_callback_mode_process`, `advance`, `skeleton_updated`): same folder.
- [S18] Godot `doc/classes/RetargetModifier3D.xml`, `BoneSpaceAdjuster3D.xml`, `SpringBoneSimulator3D.xml`: same folder.
- [S19] Godot release data in https://github.com/godotengine/godot-website at commit `4a90bb0` (2026-12-13): `_data/release_4_6/` (new IK) and `_data/release_4_8/` (`BoneSpaceAdjuster3D` PR 120609, Makima PR 123835, `AnimationNodeObservers` PR 118789; page marked draft).
- [S20] Silc Renew, "Inverse Kinematics returns to Godot 4.6", Godot blog, 2025-12-16: https://godotengine.org/article/inverse-kinematics-returns-to-godot-4-6/ (read 2026-12-14).
- [S21] Godot docs "Retargeting 3D Skeletons", 4.7 source text: https://raw.githubusercontent.com/godotengine/godot-docs/4.7/tutorials/assets_pipeline/retargeting_3d_skeletons.rst ; page https://docs.godotengine.org/en/4.7/tutorials/assets_pipeline/retargeting_3d_skeletons.html (read 2026-12-14).
- [S22] Daniel Holden, "Dead Blending", 2023-02-25: https://theorangeduck.com/page/dead-blending (stored copy 2026-12-13).
- [S23] David Bollo, "Inertialization: High-Performance Animation Transitions in Gears of War", GDC 2018: https://gdcvault.com/play/1025165/Inertialization-High-Performance-Animation-Transitions (read 2026-12-14).
- [S24] Simon Clavet, "Motion Matching and The Road to Next-Gen Animation", Ubisoft, GDC 2016: https://www.gdcvault.com/play/1022985/Motion-Matching-and-The-Road (read 2026-12-14). Background only; motion matching needs long motion-capture takes and is not suited to authored attack clips (**guess**).
- [S25] Epic Games, "Motion Warping in Unreal Engine": https://dev.epicgames.com/documentation/unreal-engine/motion-warping-in-unreal-engine (stored copy 2026-12-10).
- [S26] Unity Manual, "Animation transitions" (Unity 6.7): https://docs.unity.com/en-us/engine/6000.7/manual/animation-section/animation-mecanim/animation-animator-controller/animation-state-machines/class-transition (stored copy 2026-12-13).
- [S27] KBS-DEV, "Retarget" add-on, Blender Extensions: https://extensions.blender.org/add-ons/retarget/ (read 2026-12-14).
- [S28] BallsAndNinjas, Expy Kit: https://ballsandninjas.gumroad.com/l/xotibs (stored copy 2026-12-13).
- [S29] Auto-Rig Pro on Superhive: https://superhivemarket.com/products/auto-rig-pro (read 2026-12-14).
- [S30] V-Sekai, blender-skeletal-motion-animate (archived 2022-03-18, derived from Rokoko's Blender add-on): https://github.com/V-Sekai/blender-skeletal-motion-animate (stored copy 2026-11-02).
- [S31] Measurements: Godot 4.8-stable Linux (`Godot_v4.8-stable_linux.x86_64`), headless, on a scratch copy of the repo at `b11a3e6`, 2026-12-14. Scripts (scratch only, not in the repo): `blend_test.gd` (stop and blend), `blend_fix_test.gd` (restart same clip, capture), `clip_audit.gd` (gaps, spikes, drift, foot slide for every slot clip of Welt, Mydei and Archer at 60 Hz), `tracks.gd` (clip and track count of `welt_imported.res`), `ik_test.gd` (`TwoBoneIK3D`, `LookAtModifier3D`), `transition_test.gd` with `inertia_modifier.gd` (cut, cross-fade, inertialization, speed limiter, cost).
