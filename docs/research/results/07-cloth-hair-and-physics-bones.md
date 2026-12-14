# 07 · Cloth, hair, belts and coat tails that move naturally

> **Read this first**
> **Answer:** keep our `SkirtPhysicsData` resource. It already drives Godot's own spring-bone node, which is the best tool in 4.8. Add body colliders and a "simulate relative to the character" setting to Welt's coat tail, leave the hair, belts and front coat on their baked keys, and freeze the spring cleanly during hit-stop by driving the animation and the skeleton from one clock.
> **Confidence:** high on the engine facts (read in the 4.8 source and tested in 4.8) and on the Welt numbers (measured on the real model in a scratch copy). Medium on the tuning values, because nothing was looked at on screen.
> **Next step (about 30 min, data only):** add hips, torso and thigh capsules to `content/presentation/welt_cloth.tres` and set `end_bone_length` to 0.16, then watch Welt's Skill01 in a real battle.

Research for brief [`07-cloth-hair-and-physics-bones.md`](../07-cloth-hair-and-physics-bones.md). Written 2026-12-14 against repo `main` at `c8ccce1` (the game code is the same as at `b11a3e6`; newer commits only add research results). Engine: Godot **4.8-stable** (`6b1d9928d`, released 2026-12-10).

Nothing in the game, its tools or its content was changed. All tests ran in Godot 4.8-stable for Linux (official build, its SHA-512 matched the published sums) in headless mode, outside the repo, in `/root/scratch07` on a cloud Linux machine:

- `proj/`: a made-up test rig (a hip bone and a 4-bone chain, about 0.6 m long) with one made-up animation, for clean engine measurements.
- `game/`: a full copy of the repo, imported with 4.8, plus scratch scripts that play Welt's real clips and measure his real bones. No game files, extracted assets, pictures or test output were added to the repo.

Nothing here costs money. Godot and every add-on named here are free (MIT licence where stated).

Marks used on every claim, with a source number from the list at the end ([S#] outside sources, [R#] our repo, [T#] my scratch tests):

- **verified**: I read it in the primary source (Godot source and class docs at the `4.8-stable` tag, the VRM spec, our repo) or ran it myself on 2026-12-14.
- **reported**: a secondary source says so, or a primary source says it but I could not check it.
- **guess**: my own judgement, with the reason.

All dates read are 2026-12-14 unless stated.

## Words used here

- **Secondary motion:** movement that follows the body instead of leading it: a coat tail swinging after a turn, hair bouncing after a jump.
- **Spring bone:** a chain of bones that is pulled back toward its animated pose (the spring) while keeping some of its last speed (inertia). It fakes cloth or hair cheaply.
- **Keys / keyed / baked:** a clip stores a rotation for a bone on every frame. "Baked physics" means someone ran a cloth simulation in their tool and saved the result as keys.
- **Modifier (`SkeletonModifier3D`):** a Godot node under a skeleton that changes the pose after the clip has been applied, every frame. IK and spring bones are modifiers.
- **Collider:** a simple shape (sphere, capsule, plane) that pushes spring-bone tips out, so cloth does not pass through the legs.
- **Center (center space):** the frame the spring measures movement in. In "world" space, moving the whole character counts as movement and makes the cloth lag. In "character" space, only the pose change counts.
- **Hit-stop:** the short freeze on a hit. In our game, `freeze_body()` sets the clip speed to 0 for a fraction of a second [R1].
- **Deterministic:** the same input gives the same output, frame for frame.
- **Frame-rate dependent:** the result changes with how many frames per second the game runs at.

## 1. What the brief gets wrong or already has

1. **"Compare the built-in `SpringBoneSimulator3D` with ours" is already settled: ours *is* the built-in one.** `_add_skirt_physics()` reads `SkirtPhysicsData` and builds a `SpringBoneSimulator3D` with one setting per chain and a `SpringBoneCollisionCapsule3D` per collider (`game/battle/combatant_view.gd` lines 158 to 197, called at line 116) [R1] (**verified**). So the question is not "switch or keep" but "which settings of the built-in node we still leave at their defaults". Report 13 already lists the node as "current; already used for Welt's coat" [R7] (**verified**).
2. **"Hair strands and chest / belt bones are not simulated" is true but misleading: they are animated.** In Welt's current clips every secondary chain except `ClothBack` has keys with large motion. Measured on the imported clips [T2] (**verified**):
   - front and side coat (`ClothA` to `ClothG`, 7 chains of 4 bones): 13 to 25° from rest in `Ani_StandBy`, 33 to 52° in `Ani_Skill01`, 43 to 71° in `Ani_Skill02`, up to 99° in `Ani_Die`;
   - belts (`BeltA` to `BeltG`, 7 short chains): up to 177 to 179° in `MazeSkill01` and `Die`;
   - hair (`HairA` to `HairH`, `HairT`, 9 chains of 1 to 3 bones): 10 to 16° in `StandBy`, up to 178° in `Hit_L`.
   So these chains already carry the source game's secondary motion as keys (baked or hand-keyed; the clips do not say which, **guess** that most of it is baked). They are not frozen.
3. **"Source clips key `ClothBack1..4` as baked physics poses, so we exclude them" is right, and it is the only chain excluded.** `pipeline/welt/manifest.json` has `"exclude_bones": ["ClothBack"]` [R5], and the journey notes say those keys sat 80 to 96° from rest in Skill01, Skill01toSkill02, Skill03 and MazeSkill01 [R6] (**verified**). My clip scan found no `ClothBack` tracks left [T2] (**verified**).
4. **The coordinator's background note "clips move only 22 of 194 bones" is out of date.** That was fixed on 2026-12-13: clips now key all bones except the excluded coat tail [R6] (**verified**), as report 13 also found [R7].
5. **"Not judged under real physics yet" is partly done.** The journey notes record "Coat tails (spring ClothBack) swing without exploding" in a real battle [R6] (**verified**). What was never checked is poke-through, which is section 4 below.
6. **"No reaction to time slowdown" is wrong; "no reaction to hit-stop" is right, for different reasons.** The spring runs on the skeleton's frame time, which `Engine.time_scale` scales, so the battle clock's slow motion does slow the cloth [T1] (**verified**). Hit-stop does not touch `Engine.time_scale`; it sets `_anim.speed_scale = 0.0` (lines 458 to 476) [R1], which the spring never sees, so cloth keeps swinging through the freeze [T1] (**verified**).
7. **One related bug from report 04 matters here.** `import_clip.gd` bakes at 30 fps, not 60 [R7] (**verified** there). Fast keyed hair and belts therefore step at 30 fps between keys, which a spring would not; it is a reason to fix the bake rate before judging keyed hair.

## 2. What Godot 4.8 offers (question 1)

### 2.1 `SpringBoneSimulator3D` (the one to use)

- **What it is.** A modifier that "can be used to wiggle hair, cloth, and tails" and "attempts to return the original pose after modification" [S2] (**verified**). Added in Godot 4.4 (PR #101409, "Implement SpringBoneSimulator3D to wiggle chained bones") [S7][S8] (**reported**: the PR page and a news article; the class is present and working in the 4.8 source [S1], **verified**). The PR says it was ported from the godot-vrm project and follows the VRM spring-bone algorithm [S7] (**reported**).
- **How it moves a bone** (from the 4.8 source, `spring_bone_simulator_3d.cpp`) [S1] (**verified**): each frame, for each joint, next tip = current tip + (current − previous tip) × (1 − drag) + (pull toward the animated direction × stiffness × frame time) + ((wind + gravity direction × gravity) × frame time). Then the tip is kept at bone length, pushed out of each collider, and turned back into a rotation. This is the same formula as the VRM spec [S9] (**verified**), with one difference: Godot pulls toward the bone's **current animated pose**, so the spring rides on top of whatever the clip keys, while the VRM reference pulls toward the rest pose [S1][S9] (**verified**).
- **Settings per chain:** root and end bone, optional extra tip length past the end bone, radius, stiffness, drag, gravity and its direction, a hinge axis (`rotation_axis`), per-joint values or curves along the chain, a center (world, a node, or a bone), and which colliders apply [S2] (**verified**). One `external_force` for the whole node, meant for wind [S2] (**verified**). `reset()` clears the motion "to prevent the simulation result getting violent", for example right after a clip starts without a blend [S2] (**verified**).
- **Defaults** (`spring_bone_simulator_3d.h`): stiffness 1.0, drag 0.4 per joint, gravity 0, direction down, radius 0.02 per joint, center = world, all child colliders on [S1] (**verified**). Editor slider ranges: stiffness 0 to 4, drag 0 to 1, gravity 0 to 1 ("constant velocity, not acceleration"), radius 0 to 1 m [S1] (**verified**).
- **Honest limits** (all **verified** in [S1][S2] unless marked):
  - Each chain is a single line of bones: "does not support a branched chain like Y-shaped chains" [S2]. No links between neighbouring chains, so a skirt made of 7 chains can open gaps between strips (**guess** from the design; it is how VRM works too).
  - Colliders push only the joint tips, not the whole bone segment [S1], so a fast segment can cut across a thin leg between two frames (**guess** from the code).
  - Colliders only work as direct children of the simulator node, and only collide with chains of the same node [S2]. They cannot touch the floor or other characters unless you place a plane or capsule there yourself [S16] (**reported**, forum post on 4.6.3).
  - No twist: "does not factor in twisting forces" [S2].
  - A scaled skeleton or scaled collider "will likely not behave as expected" [S2]. Welt's skeleton has scale 1.0 everywhere [T2] (**verified**), so this does not bite us.
  - It is frame-rate dependent and not substepped (section 6).
  - A gotcha I hit: `set_collision_path()` silently forgets a path whose collider is not yet a child of the node [S1] (**verified**; my first Welt run had no collisions because of it). Our game code uses "all child colliders", so it is not affected [R1] (**verified**).

### 2.2 `PhysicalBoneSimulator3D` (ragdoll; not for cloth here)

It is the parent of `PhysicalBone3D` rigid bodies and "can apply the simulation results to `Skeleton3D`" [S4] (**verified**). Each bone becomes a real physics body with mass, joints and damping [S4] (**verified**). It runs on the physics tick and can collide with the world (**verified** from the class docs: these are physics bodies). For thin, light cloth chains it is the wrong tool: unlike the spring it does not try to return to the animated pose [S2], chains of light bodies need careful joint limits to stay stable, and it costs real physics work per bone (**guess**, from how rigid-body chains behave). Use it later for a death ragdoll, not for coats.

### 2.3 `SoftBody3D` (mesh cloth; not for skinned characters)

"A deformable 3D physics mesh … such as cloth", with wind from `Area3D`, and Jolt recommended [S5] (**verified**). It simulates a separate mesh's vertices, not a skinned rig's bones (**verified**: its settings are mesh-level such as `linear_stiffness`, `pressure_coefficient`, `total_mass` [S5]). To use it on Welt you would need a new cloth mesh pinned to his bones, which the extracted model does not have (**guess**). Skip.

### 2.4 Other 4.8 modifiers that help

`LimitAngularVelocityModifier3D` caps how fast chosen bones may rotate between frames [S6] (**verified**). Placed after the spring, it could tame a coat flip on a sudden pose change (**guess**; not tested).

## 3. Add-ons and VRM (question 2)

| Add-on | What it is | Godot | Last update | Hit-stop / slow motion |
|---|---|---|---|---|
| godot-vrm (V-Sekai) | VRM importer; its spring code is where Godot's node came from [S7] | 4.0+ [S11] | active | Not documented [S11] (**reported**) |
| JiggleBones (4.0), asset 1595 | GDScript jiggle bones, Verlet, sphere colliders, MIT [S12] | 4.x | 2023-04-16 | Runs in `_physics_process` [S13] (**reported**, secondary summary), so it follows the physics tick and `Engine.time_scale`, not clip speed (**guess**) |
| WiggleBone, asset 1329 | Two `SkeletonModifier3D` scripts (rotation and position wiggle), MIT [S14] | 4.3 | 2026-02-04 | Not documented (**reported**) |

I could not read the add-on source code: this session's GitHub access is limited to our repo, so source downloads were refused (**verified**). What the asset pages say is enough to rank them: none offers anything the built-in node lacks for us (chains, capsules, per-joint settings, center space, wind), and the GDScript ones run slower than the built-in C++ node (**guess**, GDScript versus engine code). None of them documents a clean pause. **Do not add an add-on.**

The VRM spec itself is useful as a reference: its center space exists for when "SpringBones shake too much when the model moves by walking, running", and for hair that should only move "when moving its head" [S9] (**verified**). Its example joint uses stiffness 0.5, drag 0.5, gravity 1.0, hit radius 0.1 [S9] (**verified**). Its inertia term is not scaled by frame time [S9] (**verified**), which is why every VRM-style spring, Godot's included, is frame-rate dependent.

## 4. Welt in a scratch battle (questions 3 and 4)

**Setup** [T2] (**verified**): Welt's real model and clips in the scratch copy; play `Ani_StandBy` 1.0 s, `Ani_Skill01` 1.6 s, `Ani_StandBy` 1.5 s with a 0.15 s blend; move the whole model 2 m forward in 0.35 s at 1.05 s and back in 0.5 s at 2.65 s (like `move_to()` [R1]); run at a fixed 60 fps. Body capsules for measuring were fitted to his mesh skin weights (hips radius 0.13 m, upper chest 0.14 m, thigh 0.088 m, shin 0.07 m, head 0.09 m). The measure is how deep any joint tip goes inside those capsules.

| Run | Coat tail (`ClothBack`) deepest poke-through | Front coat | Belts | Hair |
|---|---|---|---|---|
| Keys only, no spring | (not moving) | 2.6 cm | 2.3 cm | 3.9 cm |
| Today's setup: spring on `ClothBack`, no colliders, world space | **10.8 cm**, at the start of the run back | 2.6 cm | 2.3 cm | 3.9 cm |
| Same, center = character root | 8.8 cm | same | same | same |
| Spring on all chains + body colliders, world space | 0.5 cm | 1.1 cm | 0.4 cm | 4.7 cm |
| Spring on all chains + body colliders, center = character root | **0.0 cm** | 0.2 cm | 0.0 cm | 4.7 cm |

(The hair numbers stay about 4 cm because my measuring sphere sits at the neck joint, not the skull centre; the keys-only run shows the same, so read hair as "no change", **guess**.)

What this shows (**verified** in [T2] unless marked):

1. **Today's coat tail goes through Welt's back** when he dashes back after a skill, because `welt_cloth.tres` has no colliders [R3]. A hips and a torso capsule bring it to 0.5 cm or less.
2. **Simulating relative to the character (center = root node) calms dash whip.** The coat tail's largest swing away from its rest pose dropped from 87 cm to 58 cm without colliders, and to 47 cm with colliders and a 0.16 m tip. The Godot forum reports the same fix for a coat that acted "more like a cape" when the character moved [S15] (**reported**).
3. **A spring on top of keyed chains changes the artist's motion a lot.** With moderate settings (stiffness 2 to 3, drag 0.4 to 0.5) the front coat tips moved up to 58 cm (mean 7 cm) away from their keyed path; even stiff settings (stiffness 4, drag 0.6, no gravity) still moved them up to 51 cm, mostly in the 0.2 s around the clip change and dash back at 2.6 s; with those stiff settings hair still moved up to 19 cm and belts 16 cm. That is far from a light touch, and nobody has looked at it on screen. **Keep keyed chains on keys for now.**
4. **Collision with the cane:** a capsule on the right hand bone with `rotation_offset` along the cane would work, since colliders follow a bone and take a position and rotation offset [S2] (**verified** that the settings exist; **guess** that it looks right, not tested).

### How HSR and Genshin do it (question 3)

- **Verified:** HSR's own clips for Welt carry large keyed motion on coat, belt and hair bones (item 2 of section 1), so at least part of HSR's secondary motion ships as keys inside the clips.
- **Not found:** any first-party talk or document on HSR's or Genshin's runtime cloth or hair system. I searched for miHoYo / HoYoverse talks on secondary motion, dynamic bones and spring bones (2026-12-14) and found only fan model pages and unrelated forum threads. Anything more specific, such as "they run a spring on top of baked keys", would be a **guess** and I do not make it.
- **General practice** (**guess**, from how the VRM and Godot nodes are designed): bake for big, authored moments (a cape flourish in a skill), spring for small reactions (idle bounce, dashes, turns), and when both are used, the spring takes the keyed pose as its target, which is exactly what Godot's node does [S1].

### Starting values (question 4)

All **guess** unless marked, based on the engine ranges [S1], the VRM example [S9] and the scratch runs [T1][T2]. Units as the node uses them: stiffness 0 to 4, drag 0 to 1, gravity in m/s, radius in m.

| Chain | Keys? | Stiffness | Drag | Gravity | Joint radius | Colliders | Center |
|---|---|---|---|---|---|---|---|
| Long coat tail (`ClothBack`, 0.16 m segments) | excluded | 0.5 (today, looks fine in battle [R6]) | 0.3 to 0.4 | 0.6 | 0.03 | hips r 0.13, torso r 0.13 to 0.14, both thighs | character |
| Skirt / short coat panels (Lasignora today) | none | 0.6 to 1.5 | 0.25 to 0.4 | 0.3 to 0.6 | 0.04 | thighs r 0.09, shins r 0.07 (her file already does this [R3]) | character |
| Hair strands | keyed | if ever added: 3 to 4 | 0.5 to 0.6 | 0 to 0.1 | 0.02 | one head capsule | head bone (VRM's advice for hair [S9]) |
| Belts, ribbons | keyed | if ever added: 2.5 to 4 | 0.4 to 0.6 | 0 to 0.2 | 0.02 | torso, hips | character |

Rules of thumb (**verified** in [T1] on the test rig): drag below about 0.3 makes the result swing much more and depend much more on frame rate; gravity above 0 keeps the chain from fully returning to its pose (also stated in the docs [S2]).

**Wind:** set `external_force` on the node, for example a small sideways vector that a presentation script swings slowly with a sine. It is one value for the whole node, applied in the same frame as gravity [S1][S2] (**verified** that it is applied that way; the look is a **guess**).

## 5. Determinism, slow motion and a clean hit-stop (question 5)

Test rig, Godot 4.8 headless, fixed frame rate, 0.6 m chain, stiffness 1, drag 0.4 unless said [T1] (all **verified**):

1. **Deterministic at a fixed frame rate.** Two runs at 60 fps gave byte-identical output. Different frame rates do not: against 60 fps, the chain tip differed by up to 9.9 cm at 30 fps, 8.1 cm at 144 fps and 11.1 cm at 240 fps, and the swing took 0.52 s to settle at 60 fps against 0.87 s at 30 fps. With drag 0.1 (hair-like) the difference grew to 72 to 81 cm.
2. **Slow motion behaves like a higher frame rate.** `Engine.time_scale = 0.25` at 60 fps gave results byte-identical to 240 fps. So the battle clock's slow-motion debug steps change the cloth feel slightly, not wildly, at drag 0.4.
3. **A simple fix for frame-rate drift made it worse.** Scaling drag by frame time (a common trick) raised the difference to 36 to 68 cm, because the inertia term is not time-based [S1][S9]. Rejected.
4. **Pause (`Engine.time_scale = 0`):** game time froze, but the cloth tip kept coasting for about 12 frames (4.4 cm), because the skeleton still runs its modifiers with a frame time of 0.
5. **Today's hit-stop (clip speed 0):** the cloth kept swinging through the whole 0.2 s freeze (31 cm in 12 frames). It looks like the cloth ignores the hit.
6. **Clean freeze, tested:** set the `AnimationPlayer` callback to manual and the skeleton's `modifier_callback_mode_process` to manual, and from one presentation clock call `anim.advance(dt)` then `skeleton.advance(dt)` each frame, skipping both while frozen. Result: no movement at all during the freeze, and on resume the cloth carried on with the same momentum, matching an unfrozen run. Half-measures were worse: only the skeleton on manual still moved 4.4 cm (the frozen clip still rewrites the pose, which re-runs the spring with frame time 0); also turning the clip off gave a 2.5 cm jump on resume.
7. **No substeps.** `Skeleton3D.advance()` only adds to the frame time, and the spring runs once per frame on the total [S3] (**verified** in `skeleton_3d.cpp`), so a fixed-step spring would need our own modifier.

**Per-target slow motion warning.** Report 12 plans a slow-motion cue on the targets' `AnimationPlayer.speed_scale` [R8] (**verified** that it says so). The spring does not see `speed_scale`, so cloth would move at full speed on a slowed body (**verified** by item 5). The one-clock setup in item 6 fixes that too: advance both by `dt × slow factor`. Brief 10 (hit-stop) is not started [R8]; this belongs with it.

**Teleports.** When a body is snapped to a new place (`place()` sets `position` directly, lines 533 to 535 [R1]), call `reset()` on the spring node so the cloth does not fly from the old spot [S2] (**verified** that this is what `reset()` is for; the jump itself is a **guess**, not tested).

## 6. Options (question 6)

| Option | What it gives us | Cost | Risk |
|---|---|---|---|
| **A. Keep `SkirtPhysicsData` + the built-in node, add the missing settings** | Colliders on Welt's coat tail now; later a center field, wind, per-joint curves, clean freeze | 30 min for the data fix; about half a day for the new fields and the one-clock freeze | Low. Same node we use today |
| B. Spring on every chain, including keyed hair, belts, front coat | Everything reacts to dashes and hits | 1 h of data | High: overrides HSR's own keyed motion by up to half a metre at clip changes [T2]; needs on-screen tuning |
| C. A GDScript add-on (JiggleBones, WiggleBone) | Nothing we lack | 1 to 2 h to try | Older or smaller projects, slower, no clean pause |
| D. Our own fixed-step spring modifier in GDScript | Same look at any frame rate; exact pause | About a day plus upkeep | We would own a physics solver. Only worth it if 30 vs 144 fps differences show on screen |
| E. `PhysicalBoneSimulator3D` (ragdoll bones) | World collision, real physics | Days of tuning | Unstable on thin chains, does not return to the pose; overkill |
| F. `SoftBody3D` | True mesh cloth | Needs new cloth meshes | Not usable with the extracted rigs |
| G. Bake only, no runtime spring | Exactly the source game's motion | Free | No reaction to our dashes and hits; ClothBack's baked keys are broken anyway [R6] |

## 7. Recommendation

**Option A: keep our resource and the built-in node.** Reason: it is already the right engine tool, the scratch runs show its two real problems on Welt (poke-through and dash whip) are fixed by settings it already has, and every alternative is either slower, riskier or overrides the source game's keyed motion.

**What to try first, in order:**

1. **Data only, about 30 min.** In `content/presentation/welt_cloth.tres`, add four colliders and give the last bone a tip: a hips capsule (bone `Hips`, radius 0.13, height 0.4, offset (0, 0.06, 0)) and a torso capsule (bone `Chest`, radius 0.13, height 0.45, offset (0, 0.12, 0)), two thigh capsules (bones `LeftUpperLeg` and `RightUpperLeg`, radius 0.09, height 0.5, offset (0, 0.22, 0), close to Lasignora's), plus `end_bone_length = 0.16`. These are the values from the scratch run that brought the poke-through from 10.8 cm to 0.5 cm [T2]. Note that `end_bone_length` is one value for all chains in the resource [R2]. Watch Skill01 and the dash back in a real battle.
2. **Small code change, about 1 to 2 h (when the owner agrees to code changes).** Add `center` to `SkirtPhysicsData` ("world" or "character", default "character") and set `CENTER_FROM_NODE` to the model root in `_add_skirt_physics()`. Add the bone axis (`BONE_DIRECTION_PLUS_X` for Welt's chains [T2]) when the tip is extended, and an optional `wind` vector fed to `external_force`. Call `reset()` after `place()`. Add a unit test like `test_skirt_physics.gd` for Welt's colliders.
3. **Clean hit-stop, about half a day, together with brief 10.** Drive the `AnimationPlayer` and the skeleton manually from one presentation clock in `combatant_view.gd`, as in section 5 item 6. This also gives correct per-target slow motion for brief 12.
4. **Leave keyed hair, belts and front coat alone.** Revisit only if the owner, playing, finds them stiff on dashes. Then try a stiff spring (stiffness 4, drag 0.6, gravity 0, center = character) on one chain group at a time, and first fix the 30 fps bake from report 04.
5. **Skip the add-ons, ragdoll bones and soft bodies.** Consider option D only if the coat looks clearly different at 30 and 144 fps on the owner's machine.

**Keep the resource name?** `SkirtPhysicsData` now also covers a coat tail. Renaming it to something like `SecondaryMotionData` would be clearer but touches the skins, tests and validator for no change in behaviour (**guess**); leave it unless other renames are happening.

## 8. What I could not check

- Nothing was rendered, so "looks natural" is untested. All conclusions are from numbers: tip positions, penetration depth, swing and settle time.
- The add-ons' source code (GitHub access limited to our repo in this session).
- HSR's or Genshin's actual runtime system (no first-party source found).
- Cost per frame: whole-run times with and without springs on all 25 chains were within run-to-run noise (about 2 s for 4 s of play, including my measuring code), so the spring cost is small but not measured precisely.
- The cane collider and wind were not tried.
- Frame-rate comparison on the real Welt run: my 30 fps Welt run lined up with the 60 fps run only to within one frame of the dash, so I did not use its numbers; the frame-rate numbers come from the test rig.

## 9. Sources

Outside sources (all read 2026-12-14 unless stated):

- [S1] Godot 4.8-stable source, `scene/3d/spring_bone_simulator_3d.cpp` and `.h` (update formula around lines 1820 to 1879; defaults and slider hints in the header; `set_collision_path` around line 1154). Tag `4.8-stable`, commit `6b1d9928daae3867beddb1110a99468b4b09cf34`. https://github.com/godotengine/godot/tree/4.8-stable/scene/3d (verified)
- [S2] Godot 4.8-stable class docs: `doc/classes/SpringBoneSimulator3D.xml`, `SpringBoneCollision3D.xml`, `SpringBoneCollisionCapsule3D.xml`, `SpringBoneCollisionPlane3D.xml`. https://github.com/godotengine/godot/tree/4.8-stable/doc/classes (verified)
- [S3] Godot 4.8-stable source, `scene/3d/skeleton_3d.cpp` (modifier processing, `advance()`). Same tag. (verified)
- [S4] Godot 4.8-stable class docs, `PhysicalBoneSimulator3D.xml`, `PhysicalBone3D.xml`. Same tag. (verified)
- [S5] Godot 4.8-stable class docs, `SoftBody3D.xml`. Same tag. (verified)
- [S6] Godot 4.8-stable class docs, `LimitAngularVelocityModifier3D.xml`. Same tag. (verified)
- [S7] Godot pull request #101409, "Implement SpringBoneSimulator3D to wiggle chained bones". https://github.com/godotengine/godot/pull/101409 (read from a stored copy dated 2026-09-27; reported)
- [S8] GameFromScratch, "Godot 4.4 Gets Jiggle Physics", 2025-03-10 (secondary, used for the version). https://gamefromscratch.com/godot-4-4-gets-jiggle-physics/ (reported)
- [S9] VRM Consortium, `VRMC_springBone-1.0` specification README (center space, joint values, reference algorithm). https://github.com/vrm-c/vrm-specification/blob/master/specification/VRMC_springBone-1.0/README.md (verified)
- [S10] VRM docs, "SpringBone (VRM 1.0)", initialization note. https://vrm.dev/en/api/springbone/vrm1/ (stored copy dated 2026-12-13; reported)
- [S11] V-Sekai, godot-vrm repository front page. https://github.com/V-Sekai/godot-vrm (stored copy dated 2026-10-25; reported)
- [S12] Godot Asset Library, "JiggleBones (4.0)", asset 1595. https://godotengine.org/asset-library/asset/1595 (stored copy dated 2026-10-18; reported)
- [S13] DeepWiki summary of yaelatletl/godot-jigglebones (secondary, generated summary). https://deepwiki.com/yaelatletl/godot-jigglebones (reported)
- [S14] Godot Asset Library, "WiggleBone", asset 1329. https://godotengine.org/asset-library/asset/1329 (reported)
- [S15] Godot Forum, "Cloth physics simulation with SpringBoneSimulator3D", 2025-07-29, Godot 4.4.1. https://forum.godotengine.org/t/cloth-physics-simulation-with-springbonesimulator3d/117695 (reported)
- [S16] Godot Forum, "SpringBoneCollision and its limitations", 2026-05-30, Godot 4.6.3. https://forum.godotengine.org/t/springbonecollision-and-its-limitations/139431 (reported)
- [S17] Godot 4.8-stable Linux build used for the tests. https://github.com/godotengine/godot-builds/releases/download/4.8-stable/Godot_v4.8-stable_linux.x86_64.zip (verified: SHA-512 matched the release's published sums)

Our repo (`main` at `c8ccce1`, read 2026-12-14):

- [R1] `game/battle/combatant_view.gd`: line 116 (calls `_add_skirt_physics`), 158 to 197 (`_add_skirt_physics`), 458 to 476 (`freeze_body`, `speed_scale`), 533 to 535 (`place`), 573 (`move_to`).
- [R2] `game/content_types/skirt_physics_data.gd` (fields and `validate()`).
- [R3] `content/presentation/welt_cloth.tres` (one chain, no colliders, `end_bone_length = 0.0`), `content/presentation/lasignora_skirt.tres` (5 chains, 4 leg capsules), `content/skins/welt_default.tres`.
- [R4] `game/battle/battle_clock.gd` (only writer of `Engine.time_scale`), `game/battle/battle.gd` lines 1514 to 1521 (`_hit_stop` freezes attacker and target).
- [R5] `pipeline/welt/manifest.json` (`exclude_bones: ["ClothBack"]`).
- [R6] `docs/pipeline/welt-journey.md` (all-bone re-port, ClothBack baked keys 80 to 96°, coat tails swing in battle).
- [R7] `docs/research/results/04-godot-import-quality-and-cost.md` (30 fps bake), `13-animation-quality-and-retargeting.md` (spring node already used; 22-bone note fixed).
- [R8] `docs/research/results/12-ultimate-cinematics.md` (per-target slow motion on `speed_scale`), `docs/research/README.md` (brief 10 not started).

Scratch tests (not committed; `/root/scratch07`, Godot 4.8-stable headless, 2026-12-14):

- [T1] Test rig `proj/`: one hip bone plus a 4-bone chain; scenarios plain (30/60/144/240 fps), slow motion (0.1, 0.25, 0.5), pause, today's hit-stop, skeleton-only manual, clip-off, both manual, drag compensation.
- [T2] Welt in `game/` (repo copy): bone list and axes, keyed angles per clip, body radii fitted from skin weights, and the battle-like run in section 4 with keys only, today's setup, and springs on all chains with and without colliders and center.

## Appendix: the clean-freeze pattern (tested in scratch only)

```gdscript
# Scratch sketch, not game code. One clock drives the clip and the spring together.
func _ready() -> void:
    anim.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
    skeleton.modifier_callback_mode_process = Skeleton3D.MODIFIER_CALLBACK_MODE_PROCESS_MANUAL

func _process(delta: float) -> void:
    var dt := delta * time_factor   # 0 while frozen, 0.2 for a slow-motion target
    if dt > 0.0:
        anim.advance(dt)
        skeleton.advance(dt)
```
