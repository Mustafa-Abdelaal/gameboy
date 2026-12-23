# D01: Hair, cloth and ribbons that help the motion

Researched and tested on 2026-12-23 against repo `main` at `d1637f9` (the game, content, tools and pipeline files are the same at `d77c3d5`). Every web source was opened on that date. **Every frame number is at 60 frames per second** (seconds = frames ÷ 60). The physics setup itself (which Godot node, colliders, the one clock for clip and cloth, hit-stop) is in report 07 (`../../results/07-cloth-hair-and-physics-bones.md`) and is not repeated here. This report is about the numbers and the hand work.

## 1. Read this first

1. **The answer:** set each chain's stiffness from its bone length, not one number per group: stiffness = K × average segment length in metres, with K about **60 for short styled hair, 14 for skirt and coat panels, 8 to 12 for ribbons and belts**, and keep gravity at **a tenth of the stiffness or less** for hair (more and the hair sags off its sculpted shape). Then add Godot's **`LimitAngularVelocityModifier3D` at 720° a second** after the springs, and make sure **no chain starts inside a collider**. Hand-key (or keep the source game's keys) only where the cloth must make a shape the body cannot cause: deaths, ultimates, closing poses.
2. **How sure:** sure about the engine maths and the measured effects (read in the Godot 4.8 source and tested in Godot 4.8 on Welt, Saber, Mydei, Phainon and Archer with their real clips). Medium on the exact K values: they come from matching Welt's own keyed coat, belts and hair, and nobody has looked at the result on screen.
3. **Try first (about an hour, data plus one node):** for Saber, set hair stiffness to 2.3 and gravity to 0.1, skirt stiffness to 1.6 and gravity to 0.16, and add a `LimitAngularVelocityModifier3D` (all her chains, 720°/s) after the cloth springs. In my test her hair stopped sagging (20° off its shape during holds → 5°), stopped flipping in the strike (worst turn 177° in one frame → 35°), and her idle hair swing fell from 13° to 2°, close to Star Rail's own idles (1° to 8°).

## 2. Findings

### Words used here

| Word | Meaning |
|---|---|
| **Secondary motion** | Movement that follows the body instead of leading it: hair bouncing after a turn, a skirt swinging after a step |
| **Chain** | A row of extra bones inside hair, a skirt panel, a ribbon or a belt. The spring moves them |
| **Segment** | One bone of a chain, from one joint to the next. Its length matters a lot (section 2.1) |
| **Spring bone** | Godot's `SpringBoneSimulator3D`: code that swings a chain after the body moves, then pulls it back to its pose |
| **Stiffness** | How hard the spring pulls the chain back to its pose. Higher = stiffer, smaller swing, quicker return |
| **Drag** | How much of last frame's speed is thrown away each frame. Higher = calms sooner, swings less |
| **Gravity** (on the spring) | A steady pull down on the chain tips. It makes chains sag |
| **Target pose** | The pose the spring pulls toward. In this game it is the model's rest pose for every chain the clips no longer key |
| **Droop** | How far a chain sags away from its target pose because of gravity |
| **Swing** | How far a chain moves away from its target pose |
| **Flip** | A chain bone turning almost all the way round in one frame. It shows as a pop |
| **Collider** | A capsule (a cylinder with round ends) on a body bone that pushes chain joints out, so cloth does not go through legs |
| **Keys / keyed** | A clip stores a bone's turn on every frame. "Keyed cloth" means the clip itself moves the cloth bones |
| **Influence** | A Godot setting on every skeleton helper: 1 = its result is shown in full, 0 = not at all, in between = blended |
| **K** | This report's number for a chain's "felt" stiffness: stiffness ÷ average segment length in metres (section 2.1) |
| **Hit-stop** | The short freeze on a hit (report 10) |
| **Bind pose** | The pose the model was built in. Chains the clips do not key rest in it |
| **Per 1000 chain-frames** | How often something happens, counting one chain in one frame as one chance |

### How I measured

All tests ran in the official Godot 4.8-stable Linux build (its SHA-512 matched the published list), headless, in a scratch project on a cloud machine, outside the repo (`/root/scratchD01`). The scratch project holds copies of the five heroes' model folders and their `*_cloth.tres` files. Stepping copies the game: the clip is advanced by hand, then the skeleton, once per frame at 60 frames a second (`combatant_view.gd`, `tick()`). The scripts are in `D01-scripts/` (section 7 lists them). Nothing in the game was changed.

- **T1, the formula:** read in the Godot 4.8 source of the spring (S1).
- **T2, a test rig:** a made-up body with one chain (segments 3, 6, 12 or 20 cm), swung three ways: a 60° turn in 6 frames, held sideways to measure droop, and turned upside down. 960 settings (`rig.gd`, `rigfeat.py`).
- **T3, fitting to Star Rail's own cloth:** Welt is the one hero whose clips still key his coat, belts and hair. I played 10 of his clips with those keys, then again with the keys removed and the springs moving the chains instead, with 280 settings, and compared (`fit.gd`, `rank.py`, `perclip.py`, `a06feat.py`, `match.py`).
- **T4, the heroes:** Saber, Mydei, Phainon and Archer with their own clips (11 to 13 each), the cloth they have today against the settings this report proposes and against fixes for flips and clipping (`real.gd`, `realsum.py`, `realsum2.py`).
- **T5, body speed in the clips:** how far the head and body move in one frame (`bodypops.gd`).
- **T6, chains that start inside a collider** (`restcheck.gd`).
- **T7, fading the spring out** so Welt's keyed cloth shows again (`guide.gd`).

Marks: **verified** (I read the original source, or I measured it), **reported** (someone else says so, or another report of ours verified it and I did not reread it), **guess** (my own judgement).

### 2.1 What the numbers on the spring really do (T1, T2)

Godot moves each chain joint's tip every frame like this (S1, **verified**, `spring_bone_simulator_3d.cpp` in 4.8):

> new tip = tip + (last movement × (1 − drag)) + (a push toward the target, **stiffness × frame time, in metres**) + (gravity × frame time, in metres), then the tip is put back at the bone's length and pushed out of colliders.

Three plain consequences, each tested on the rig (T2):

1. **The same stiffness feels much stiffer on a short bone.** The push is a fixed distance, so it turns a 4 cm hair bone four times as far as a 16 cm coat bone. How fast a chain swings back and forth depends on stiffness ÷ length: the rig's swing times matched that rule within about 10 to 15% (for example, a 12 cm segment at stiffness 0.5 and drag 0.2 swung back and forth in 22 frames, the formula said 24.5; a 3 cm one in 10 frames, the formula said 11.4) (**verified**). That is why this report gives stiffness as **K = stiffness ÷ average segment length**. Short bones still swing a bit more than K alone says, because the body's own movement moves them further compared with their length (**verified**, rig table below).
2. **Droop depends only on gravity ÷ stiffness.** Each joint sags until sin(droop) = gravity ÷ stiffness. Measured with the chain held sideways: stiffness 1, gravity 0.3 → 16.7° (formula 17.5°); stiffness 2 → 8.5° (8.6°); stiffness 4 → 4.3° (4.3°), the same for every segment length. A two-joint chain's tip sags about twice as far (16.8° at stiffness 2) (**verified**).
3. **If gravity is as big as stiffness or bigger, the chain has no shape of its own.** Turned upside down, a chain with stiffness 0.25 and gravity 0.3 fell all the way over (−180°); with gravity below the stiffness it held its pose (**verified**).

Drag is applied once per frame, so it is frame-rate dependent (report 07 measured that). Stiffness is a push per second of game time.

**How a chain answers a 60° body turn in 6 frames** (T2, one segment plus its tip, drag 0.4, no gravity; first joint, **verified**):

| Segment length | Stiffness 0.5 | 1 | 2 | 4 |
|---|---|---|---|---|
| 3 cm | swings 53°, calm in 15 frames | 34°, 12 | 19°, 10 | 10°, 9 |
| 12 cm | 58°, 25 | 46°, 17 | 31°, 14 | 19°, 11 |

### 2.2 What Star Rail's own cloth says the numbers should be (T3)

Welt's clips key his front coat (7 chains, 12 cm segments), belts (5 short chains, 5 to 9 cm) and hair (5 chains, 3.5 to 4.4 cm). The springs were judged on how big their swing was compared with the keyed swing, in his attacks and hits (median over 105 coat, 14 belt and 9 hair cases):

| Part | Settings that match the keyed swing size | K | Swing with today's game-style settings |
|---|---|---|---|
| Front coat, 12 cm | stiffness 1.5 to 2, drag 0.3 to 0.4, gravity 0 to 0.2 (swing ×1.0) | 12 to 17 | skirt style 0.75 / 0.4 / 0.2: **×1.4** |
| Belts, 5 to 9 cm | stiffness 0.35 to 1, drag 0.2, gravity 0.5 to 1 (×0.9 to 1.1) | 5 to 15 | 0.5 / 0.3 / 0.5: ×1.4 |
| Hair, 4 cm | stiffness 3, drag 0.1 to 0.3, gravity 0 (×1.06) | about 75 | hair style 0.35 / 0.4 / 0.2: **×4.1** |

(**verified**, measured. The belt sample is small.)

Three more things this test showed (**verified**):

- **Star Rail's hair holds its shape.** Today's style of hair spring (soft, with gravity) made Welt's hair sit 12.6° off his keyed idle and 66° off when he lies dead; a stiff spring (stiffness 4, gravity 0 to 0.2) stayed about as close as no movement at all: 4° in the idle and 14° lying dead.
- **No spring reproduces the big authored shapes.** In `Ani_Die` and the ultimate the keyed coat sits on average at least 28° (death) and 30° (ultimate) away from what the best of the 280 springs produced, and the keyed hair in `Ani_Hit_H` swings 132° on purpose. Those are shapes an animator made, not physics. That is where hand keys belong (section 2.6).
- **No setting beat "no movement at all" by much on raw frame-by-frame error.** Keyed Star Rail cloth is restrained: it does not lag and swing back as freely as a free spring. Matching the swing *size* is the useful target, not the exact path.

### 2.3 What today's settings do on the heroes (T4, T6)

Today the heroes made by `cloth_setup.py` (Saber, Mydei, Phainon, Archer, Gilgamesh, Alice) get the same three numbers per group from `pipeline/<id>/cloth.json`: hair stiffness 0.4, gravity 0.3; skirts 0.6 and 0.3; ribbons 0.2 and 0.5 (**verified**, `content/presentation/*_cloth.tres`, R2). With the real segment lengths (T4) that is K 9 to 13 for hair, 3 to 5 for skirts and 2 to 8 for ribbons, and gravity ÷ stiffness of 0.5 (skirts), 0.75 (hair) and 2.5 (ribbons) (**verified**).

**Hair, today against the proposed settings** (K 60, drag 0.3, gravity 0.05 × stiffness), idle = median in `Ani_StandBy`, lying dead = median over the last 20 frames of `Ani_Die`, flips counted over all 11 to 13 clips (**verified**, measured):

| Hero | Idle: hair away from its pose | Lying dead: hair away from its pose | Flips over 30° in one frame, per 1000 chain-frames |
|---|---|---|---|
| Saber | 13.2° → **1.8°** | 34.5° → **3.3°** | 75 → 79 (no change) |
| Mydei | 22.5° → **3.1°** | 43.8° → **5.0°** | 57 → 63 |
| Phainon | 17.1° → **2.8°** | 43.3° → **4.0°** | 33 → 40 |
| Archer | 50.1° → 28.3° | 49.4° → 28.4° | 14 → 11 |

For comparison, Star Rail's own keyed idle hair swings 1° to 8° (A10, measured another way on keyed idles, **reported**). The proposed settings fix the sag; they do not fix the flips (section 2.4). Skirts went from 5° to 16° away in the idle to 4° to 7°, and from 12° to 17° to 5° to 7° when lying dead (**verified**). Saber's ribbons, which are long (up to 8 joints), still hang 24° to 40° away in the holds of her basic attack with K 8 and gravity 0.3 × stiffness, because every joint adds its own droop (**verified**).

**Archer's hair and ribbons are shoved off their shape by colliders.** In the bind pose (the pose the model was built in), 12 of Archer's 22 chains already have a joint inside a collider: his arm ribbons start 6.2 cm inside the upper-arm capsules, his hair up to 3.0 cm inside the head capsule. The spring pushes them out at once and keeps them there: with colliders his hair sits 28° away from its pose all the time, without colliders 1° (ribbons 48° against 9°) (**verified**, T4, T6). The same check finds 11 of 34 chains on Mydei (front hair up to 1.4 cm inside the head), 8 of 32 on Phainon (skirt 2.3 cm inside the thighs, top hair 2.0 cm inside the head), 1 of 24 on Saber and 1 on Welt (0.2 cm) (**verified**, T6).

### 2.4 Why chains flip on big moves, and what stops it (T4, T5)

**The cause.** Star Rail's combat clips move the head 5 to 13 cm in a single frame at the start of hits and in fast attacks (Saber `Ani_Hit_H` 10.9 cm, Mydei `Ani_Hit_H` 13.3 cm) and turn body bones (hips to head) up to 60 to 90° a frame in some strikes (Saber `Ani_Skill01` 68°, Mydei `Ani_MazeAttack01` 90°). Some clips also contain jumps of 10 m inside a single frame (Mydei `Ani_Skill21` and `Ani_Skill03_Full`, a cut in the clip) (**verified**, T5). Hair segments are 3 to 4 cm long. When a joint moves further in one frame than its segment is long, the spring's tip is left behind on the other side and the bone turns almost all the way round: a flip (**verified** that this is what the formula does, S1; that it is the main cause here is **guess**, from the timing: the flip bursts I checked in Saber's `Ani_Skill01`, `Ani_Skill02`, `Ani_Hit_H`, `Ani_MazeAttack01` and `Ani_PassiveSkill_Combo` land on or one frame after a frame where the head moves several centimetres or the chest turns fast).

**What each fix did** (flips over 30° in one frame, per 1000 chain-frames, hair; **verified**, T4):

| Fix | Saber | Mydei | Phainon | Notes |
|---|---|---|---|---|
| Proposed settings alone | 79 | 63 | 40 | |
| + `LimitAngularVelocityModifier3D` 2160°/s (36° a frame) | 84 | 70 | 44 | No help |
| + limiter 1440°/s (24° a frame) | 49 | 30 | 22 | |
| + limiter 1080°/s (18° a frame) | 38 | 25 | 18 | |
| + **limiter 720°/s (12° a frame)** | **3.2** | **6.5** | **1.3** | Worst turn 177° → 35 to 48° |
| Drag 0.6 instead of 0.3 | 54 | 41 | 22 | Also calmer swings everywhere |
| Swing measured from the hips (`CENTER_FROM_BONE` Hips) | 136 | 101 | 58 | **Worse** |
| Hair measured from the neck, the rest from the hips | 182 | 134 | 79 | **Worse** |

The limiter is a built-in Godot 4.8 node that "limits bone rotation angular velocity by comparing poses between previous and current frame" (S4, **verified**). It works on skirts and ribbons too (Saber skirt 17 → 3.0, ribbons 81 → 23 at 720°/s). The cost: Welt's own keyed hair whips at up to 44° a frame in the first frames of a heavy hit and his coat at 19° (**verified**, T3), so a 12° cap also trims honest whips. 1080°/s keeps more of the whip and still halves the flips.

Other tools tested for clipping (**verified**, T4; poke-through is measured against the game's own collider capsules, so it is a rough guide):

- **Colliders work.** Without them 11 to 34% of frames had a skirt joint or segment middle more than 1 cm inside a leg or the hips; with them 0 to 13% (Mydei worst, 12%).
- **Colliders push only the joints**, so the middle of a long segment can still cut through a thigh. Mydei's and Phainon's skirt segments are 16 to 19 cm. A bigger joint radius on skirts (0.05 m instead of 0.023 to 0.025) cut the worst poke-through from 6.0 to 4.4 cm (Phainon) and 6.8 to 5.2 cm (Saber), but lifted the idle skirt 2 to 12° off its shape.
- **Making every collider 20% bigger** gave a small gain (Phainon worst 6.0 → 4.2 cm, Mydei 7.7 → 7.3 cm).
- **Driven skirt roots** (turning each skirt panel's top bone by 30 to 50% of the nearer thigh's turn before the spring runs, like the "helper joints" Relink uses, S7): Mydei's share of bad frames fell from 12% to 8%; the others were already near 0. It also moves the skirt in every pose, which my numbers cannot judge. Not worth it yet.

### 2.5 Shaping the chain: root stiff, tip soft (T2)

Godot lets stiffness, drag, gravity and radius change along the chain with a curve (S2, **verified**). On a three-segment chain, lowering stiffness to 25% at the tip delayed the tip's peak by 2 to 3 frames (9 → 11 to 12) and cut its swing back from 36% to 9% of the first swing, on soft chains (K 14) (**verified**, T2). That matches A06's finding that each link further out moves about **1 frame later** (**reported**, A06 F6) and the plug-in KawaiiPhysics's advice to make "the root stiff and the tip soft using curves" (S5, **verified**). On stiff chains (K 60) the curve made the tip swing more (67° → 76°), so use it on skirts, coats and long ribbons, not on short hair (**verified**).

### 2.6 When to key by hand instead of simulating

What studios do:

- **Arc System Works** (Guilty Gear Xrd, Strive) and **Granblue Fantasy Versus** use no cloth or hair physics at all: "doesn't capture anime-style movement"; capes and hair are animated "by hand, one by one" (**reported**, verified by B08 and B09 from GDC 2015 slides and an interview).
- **Granblue Fantasy Relink** runs physics but pushes it toward the drawing: "at high speeds we would incorporate parameter controls to make the swaying objects behave as if they were in zero gravity", and where settings were not enough, "guide motion": "They applied animations directly to the skeleton of the moving parts, then the team would adjust the blend"; clipping was fixed by "blending hand-animated jiggle with the simulation or adding helper joints" (S7, **verified**).
- **Genshin Impact** (Xiao): cloth was simulated many times, the best run picked and its keys refined by hand (**reported**, verified by B02).
- **Zenless Zone Zero** cutscenes: a physics specialist does part of the hair and "in action scenes the hair shape has to be controlled frame by frame" (**reported**, verified by B04).
- **Persona 5 Strikers** keyed Joker's coat hem by hand: cleaner, but much more work (**reported**, verified by B10).
- **Final Fantasy XVI** sets its cloth solver's parameters "individually for each character and motion", and fixes cutscene cloth by baking the simulation and adjusting it by hand in Maya (S9, **verified**).
- **Devil May Cry 5**: the bone-based "Chain" system was easy to set up, but some behaviour was "hard to express with bone-based Chain alone" (S8, **verified**).

What this means here (**guess**, from T3 and the studio list): springs for everything that follows the body (idles, holds after a strike, hits, dashes), hand-made cloth only for shapes the body cannot explain: lying dead, ultimates and cinematics, closing and victory poses, and any frame where cloth would hide the weapon or the face.

**How to do it in this project** (**verified** for what exists; the code changes are **guess**):

- **Recipes cannot key chain bones and should not**: a recipe lists only body parts (README of this research), and the springs give recipe moves their secondary motion for free.
- **Source-game clips lose their chain keys today**: `tools/pipeline/cloth_setup.py` writes every sprung chain into the manifest's `exclude_bones`, so all clips stop keying them (R3). That was done because Saber's baked keys had one-frame pops (R4).
- **Fading the spring out works** (T7, **verified**): on Welt, with the keys kept, a spring whose `influence` fades from 1 to 0 over the first 12 frames of the clip ends within 0° of the keyed cloth (mean 2.7° over `Ani_Die`, 0.3° over the ultimate), over 4 frames within 1.1°; spring only: 36° and 30°; keys with the spring on top at full influence: 19° and 10°. So a hero moment can show keyed cloth if that clip keeps its chain keys and the spring's influence is faded around it. That needs two small changes: a per-clip list of clips that keep chain keys, and an influence fade in `combatant_view.gd`. Check those clips for one-frame pops first.
- **Per-move settings** (FFXVI's way) would need a per-move override in the presentation data; not built.

### 2.7 A hand-keyed overlap, if you ever key a chain

For a chain keyed by hand (a cape in a cinematic), Animation Mentor's tutorial gives the classic method: give the first joint the main curve, copy it to every joint, and offset each joint "by one or two frames each"; "heavier chains use larger timing offsets"; scale the swing down on outer joints if needed (S6, **verified**). A06 measured about +1 frame per link in Star Rail's cloth (**reported**).

### 2.8 Starting values per material, and what to change

Stiffness is K × the chain's average segment length in metres; gravity is a share of that stiffness. "Today" is what the heroes have now (**verified**, R2, T4). The hair, skirt and ribbon rows were measured on Welt and the four heroes (**verified**); the long-hair and cape rows are **guess**, by length from the measured rows.

| Material | K | Drag | Gravity ÷ stiffness | Joint radius | Speed cap | Stiffness curve | Today |
|---|---|---|---|---|---|---|---|
| Short styled hair, bangs, spiky locks (segments up to 5 cm) | 60 (50 to 75) | 0.3 | 0.05 (at most 0.1) | 0.01 to 0.015 m | 720°/s | flat | K 9 to 13, gravity ÷ stiffness 0.75 |
| Long hair, ponytail, braid (5 to 15 cm) | 25 to 40 (guess) | 0.3 | 0.1 | 0.015 to 0.02 m | 720 to 1080°/s | root 1 → tip 0.5 | as short hair |
| Skirt and front coat panels (10 to 20 cm) | 14 (12 to 17) | 0.35 | 0.1 (at most 0.2) | 0.025 m; 0.04 to 0.05 m on segments over 15 cm | 1080°/s | root 1 → tip 0.25 | K 3 to 5, 0.5 |
| Long coat tail, cape (16 cm and longer, 4 or more joints) | 6 to 10 (guess) | 0.3 | 0.2 to 0.3 | 0.03 m | 1080°/s | root 1 → tip 0.25 | Welt K 3, 1.2 |
| Ribbons, belts, tassels, pendants | 8 to 12 | 0.25 | 0.3 (at most 0.15 on chains over 4 joints) | 0.01 m | 720°/s | root 1 → tip 0.5 on long ribbons | K 2 to 8, 1.7 to 2.5 |

What to change, smallest first (**guess** for the effort):

1. **Data only:** new stiffness and gravity numbers per group in `pipeline/<id>/cloth.json`, then `cloth_setup.py <id>` (the try-first in section 1).
2. **Pipeline script:** let `cloth.json` groups give `K` and `gravity_share` instead of fixed numbers, and have `cloth_setup.py` compute stiffness per chain from the bone lengths it already reads. Add rule 5's check (no joint inside a collider in the bind pose) to the same script, so a bad collider is caught when the cloth is made.
3. **One new bone helper:** a `LimitAngularVelocityModifier3D` added in `_add_skirt_physics()` after the cloth springs (a new helper kind after `"cloth"` in `BONE_HELPER_ORDER`), on the same chains, with its own `max_angular_velocity`, and `reset()` next to the spring's `reset()` in `place()`.
4. **Later, for hero moments:** keep chain keys in chosen clips and fade the spring's `influence` (rule 13).

## 3. Rules table

Frame numbers at 60 a second. "Stiffness = K × L" means: L = the chain's average segment length in metres (a script can read it from the skeleton's rest pose).

| # | Rule | Numbers | Which moves | How to check | Source | Mark |
|---|---|---|---|---|---|---|
| 1 | Set each chain's stiffness from its segment length | Stiffness = K × L. Short styled hair, bangs, spiky locks (segments up to 5 cm): K **60** (50 to 75). Skirt and front coat panels (10 to 20 cm): K **14** (12 to 17). Ribbons, belts, tassels, pendants: K **8 to 12** | All | Script: K per chain from `*_cloth.tres` and the rest pose (`chainlen.gd`) | T2, T3, T4, S1 | verified (hair, coat, belts on Welt); guess for long hair and capes |
| 2 | Keep gravity small next to stiffness | Gravity ÷ stiffness: hair **≤ 0.1** (sag ≤ 6° a joint), skirts **≤ 0.2**, ribbons **≤ 0.3**, and ≤ 0.15 on chains longer than 4 joints. Never ≥ 1 | All | Script: ratio per chain; eye: hair keeps its sculpted shape when the head tilts or the body lies down | T1, T2, T4, S10 | verified |
| 3 | Drag | Hair 0.25 to 0.35, skirts 0.3 to 0.4, ribbons 0.2 to 0.3. Raise to 0.5 to 0.6 on a chain that still flips | All | Eye; script: flips per 1000 chain-frames (`real.gd`) | T3, T4 | verified |
| 4 | Cap how fast chain bones may turn | `LimitAngularVelocityModifier3D` after the springs, on every sprung chain, **720°/s** (12° a frame). Use 1080°/s if the hair must whip in heavy hits | All | Script: no chain bone turns more than 30° in a frame; eye: no pops at hit starts | T4, S4 | verified (numbers); look not seen |
| 5 | No chain joint may start inside a collider | 0 joints inside (capsule radius + the chain's joint radius) in the bind pose | Every hero | Script: `restcheck.gd`; today 1 to 12 chains per hero fail | T6, T4 | verified |
| 6 | Fix a failing chain by shrinking that capsule or giving the chain its own collider list, not by removing all colliders | Head capsule inside the hair, upper-arm capsules clear of arm ribbons. Godot: per-chain `enable_all_child_collisions` off plus its own collision list | Hair, ribbons near arms, skirts at the thighs | Rule 5's script; idle swing under about 8° | T4, T6, S2 | verified (problem); guess (which fix looks best) |
| 7 | Keep the swing measured from the character, not from a body bone | `center = character` (today's default). Do not use `CENTER_FROM_BONE` | All | Flips per 1000 chain-frames rose 1.5 to 4.7× with Hips or Neck as centre | T4 | verified |
| 8 | Root stiff, tip soft on long soft chains | Stiffness curve from 1 at the root to about 0.25 at the tip: tip about 2 to 3 frames later, swing back 36% → 9% | Skirts, coats, long ribbons; not short hair | Eye: the wave runs down the chain | T2, S5, A06 | verified |
| 9 | Long skirt segments: thicker joints | Joint radius about a quarter of the segment length (0.04 to 0.05 m on 16 to 19 cm segments) | Skirts with long segments | Script: segment middle depth inside thigh capsules; eye: idle shape still right | T4 | verified (cut worst poke-through by 1.6 cm on Saber and Phainon); costs idle shape |
| 10 | Hair and cloth must keep moving in holds; the body may be still | After a strike: hair calm about 15 frames, skirts 15 to 30, ribbons longer | Holds, idles | Script: body under 1° a frame while a chain moves over 0.5° | B01, A10, B11, T4 | verified for Star Rail; proposed settings measured |
| 11 | Idle life comes from hair and cloth, but small | Chains 1° to 8° from their pose in the idle (Star Rail 1° to 8°); today's hair sits 13° to 50° away | Idle | Script: median swing in `Ani_StandBy` | A10, T4 | verified |
| 12 | Key or keep the source cloth only where the body cannot explain the shape | Death and lying poses, ultimates, closing and victory poses, frames where cloth hides the weapon or face | Die, ultimates, victory, entrance | Eye: picture strip | S7, S9, B02, B04, B08, B09, T3 | verified (studios); guess (our list) |
| 13 | To show keyed cloth on a hero moment, fade the spring's influence out, then back in | 1 → 0 over **4 to 12 frames** at the start; back to 1 over a similar span after | Moves from rule 12 whose clip keeps its chain keys | Script: chain within 3° of the keys after the fade (`guide.gd`) | T7, S7 | verified for the fade out (Welt); guess for the fade back in |
| 14 | Reset the springs and the limiter on every teleport and in-clip cut | `reset()` on both, while hidden (A04) | Teleports, clips with 10 m jumps (Mydei `Ani_Skill21`, `Ani_Skill03_Full`) | Script: head moves over 50 cm in a frame | T5, A04, S2, S4 | verified (jumps exist); guess (that Mydei needs it in play) |
| 15 | Hand-keyed chains: offset each joint | 1 to 2 frames later per joint, more on heavy chains; outer joints swing less | Cinematic capes, anything keyed | Eye; script: peak frame per joint | S6, A06 | verified |

## 4. Symptoms table

| What looks wrong | Likely cause | Fix |
|---|---|---|
| Hair sags or looks wet; bangs droop when the head tilts | Gravity too big next to stiffness (today hair 0.3 ÷ 0.4) | Rule 2: gravity ≤ 0.1 × stiffness |
| Hair hangs off the head or sticks out when the hero lies dead | Same, plus soft hair | Rules 1 and 2 |
| Hair or ribbons pop round in one frame at the start of a hit or in a fast strike | The head moved further in one frame than a hair segment is long | Rule 4 (limiter 720°/s); rule 3 (drag 0.5 to 0.6) |
| Hair looks puffed out or lifted even when standing still | A collider starts inside the hair (Archer, Mydei, Phainon) | Rules 5 and 6 |
| Ribbons on the arms stick out sideways all the time | Upper-arm capsules start inside them (Archer, 6.2 cm) | Rules 5 and 6 |
| Skirt keeps swinging in the idle, looks restless | Too soft (K 3 to 5 today) | Rule 1: K about 14 |
| Long ribbons never settle and hang far off | Low K and gravity on many joints add up | Rule 1 (K 8 to 12), rule 2 (≤ 0.15 on long chains), rule 8 |
| Skirt cuts through a thigh on a kick or lunge | Colliders push only joints; long segments | Rule 9; then bigger thigh capsule; rule 4 |
| Cloth swings more after moving the swing centre to the hips | `CENTER_FROM_BONE` makes flips worse | Rule 7 |
| Cloth flies off after a teleport or a cut in a clip | Springs remember the old place | Rule 14 |
| Death or ultimate cloth looks generic, not like Star Rail's | The authored shape was dropped with the keys | Rules 12 and 13 |
| Cloth shakes while the body is frozen in hit-stop | Springs advanced on a held body | Already fixed by the one clock (report 07, B09); keep it |

## 5. Worked example: Saber's basic attack (`Ani_Skill01`, 163 frames)

Key poses come from how fast her chest turns (T4 trace, `real.gd` with `trace_clip`). "Today" = her `saber_cloth.tres`; "proposed" = rules 1 to 4 (hair stiffness 2.3, gravity 0.11; skirt 1.6, gravity 0.16; ribbons K 8; limiter 720°/s). Numbers are the average angle each part sits away from its pose (**verified**, measured; nobody has looked at it on screen). The last column is the aim, from rules 10 and 11 and B01 (**guess** for this move).

| Frames | Key pose | Body | Hair today → proposed | Skirt today → proposed | What the cloth should do |
|---|---|---|---|---|---|
| 0 to 9 | Wind-up and step | Chest 13 to 23° a frame, head 7 to 9 cm a frame | 68 to 106° → 12 to 60° | 21 to 98° → 12 to 89° | Hair and skirt lag the step and swing once |
| 12 to 24 | Short settle | Chest under 7° a frame | 35 to 119° → 14 to 39° | 63 to 116° → 35 to 79° | Coming back toward the pose |
| 27 to 33 | **Strike 1** (chest 41° a frame at frame 30) | Fastest frames | 40 to 63° → 27 to 52° | 41 to 51° → 24 to 49° | Swing out with the strike, no flip |
| 36 to 84 | **Hold** | Body under 2° a frame from frame 39 | 110 to 122° at 36 to 39, then 20° held → 28° at 36, **5° from frame 45** | 66 to 75° → 60°, **9° from frame 57** | One swing past, calm by about 15 (hair) and 25 (skirt) frames after the strike, then still at its shape |
| 87 to 99 | Second move (chest 25° a frame at 96) | | 38 to 100° → 25 to 43° | 18 to 67° → 10 to 74° | Swing with the move |
| 102 to 120 | Hold | | 26 to 39° → 6 to 21° | 24 to 45° → 9 to 31° | Calm toward the pose |
| 123 to 132 | Third move | | 39 to 142° (142° at 129) → 21 to 49° | 25 to 36° → 16 to 50° | |
| 135 to 162 | Final hold | Still | 20° → **2.5°** | 17° → **6°** | At rest in its sculpted shape; ribbons 32° → 24 to 30° (still hanging off: rule 2's 0.15 for long ribbons) |

How to apply it: edit `pipeline/saber/cloth.json` (hair stiffness 2.3 and gravity 0.1, skirt 1.6 and 0.16), rerun `cloth_setup.py saber`, add the limiter node in `_add_skirt_physics()`, then capture the move with the command in `docs/pipeline/saber-journey.md` part 3.

## 6. What is unknown or disputed

- **Nothing was looked at on screen.** Every number is from bone positions. Whether K 60 hair looks "anime" or "stiff" on our camera is for the owner to judge by playing.
- **K for long hair, braids and capes is a guess.** Welt has no long keyed hair, and his coat tail's keys were broken (report 07). Mydei's braid was run with the hair settings.
- **Swing size against swing timing.** A06 measured Star Rail's cloth swinging back with a damping ratio of 0.4 to 0.5 and periods of 26 to 41 frames (**reported**). My own measure on Welt's keyed cloth mostly found no swing back at all (median damping ratio 1.0 for coat and hair, 0.53 for belts) (**verified**, `a06feat.py`). The two used different measures (A06: bone turn against its own end pose; mine: direction in the parent bone's frame). Godot settings that match A06's timing (stiffness about 0.25, drag 0.16 on a 12 cm segment) made Welt's coat swing 2× too far. I chose to match swing size.
- **The limiter's look.** It removes flips, but it also slows honest fast whips. 720 against 1080°/s is a judgement for the eye.
- **Poke-through numbers** are measured against the game's own capsules, not the mesh, so they understate real clipping.
- **Clip switches.** My tests started each clip from a hold with a hard cut. The game fades between clips (`pose_inertializer.gd`), which should soften the first frames of hits a little (**guess**).
- **Correction to B12:** B12 says Devil May Cry 5's chain cloth "often broke" on fast spins. The CGWORLD report it cites says the *Cloth* simulation broke down "because of the character's frequent movement and rotation"; for the bone-based *Chain* it only says some behaviour was hard to express (S8, **verified**).
- **How Star Rail, Genshin or ZZZ drive hair in play** is still not published (report 07, B02, B04).
- **Driven skirt roots and hinge axes** (`rotation_axis`) were tested only in part (driven) or not at all (hinge).

## 7. Sources

All web sources opened on 2026-12-23 (stored copies where the tool said so).

**Outside sources**

- **S1** Godot 4.8-stable source, `scene/3d/spring_bone_simulator_3d.cpp` (`_process_joints`, update formula, collision push of joint tips only). https://raw.githubusercontent.com/godotengine/godot/4.8-stable/scene/3d/spring_bone_simulator_3d.cpp (verified)
- **S2** Godot 4.8-stable class docs, `SpringBoneSimulator3D.xml` (rotation axis, centre modes, damping curves, external force). https://raw.githubusercontent.com/godotengine/godot/4.8-stable/doc/classes/SpringBoneSimulator3D.xml (verified)
- **S3** Godot 4.8-stable class docs, `SkeletonModifier3D.xml` (`influence`) and `CopyTransformModifier3D.xml`, `BoneConstraint3D.xml`. https://raw.githubusercontent.com/godotengine/godot/4.8-stable/doc/classes/SkeletonModifier3D.xml (verified)
- **S4** Godot 4.8-stable class docs, `LimitAngularVelocityModifier3D.xml` ("limits bone rotation angular velocity by comparing poses between previous and current frame"; `max_angular_velocity` per second). https://raw.githubusercontent.com/godotengine/godot/4.8-stable/doc/classes/LimitAngularVelocityModifier3D.xml (verified)
- **S5** KawaiiPhysics portal (the Unreal plug-in B05 links to Wuthering Waves), "Physics Parameters" and "Limits Parameters": world damping default 0.8 (only 20% of the actor's world movement feeds the sway), teleport thresholds, angle limit, curves along the chain, "root stiff and the tip soft". https://pafuhana1213.github.io/KawaiiPhysics-Portal/en/docs/parameters/physics , https://pafuhana1213.github.io/KawaiiPhysics-Portal/en/docs/parameters/limits (verified)
- **S6** Animation Mentor, "Tutorial: Overlap and Pendulum Motion in Animation" (Anthony Wong): offset joints "by one or two frames each"; heavier chains larger offsets. https://www.animationmentor.com/?p=96605 (verified)
- **S7** Autodesk, "'Granblue Fantasy: Relink' brings iconic 2D aesthetics into 3D with flexible creative tools", interview with Tanaka, Yasui, Kanda and Shiba (Cygames), 27 November 2024. https://www.autodesk.com/blogs/media-and-entertainment/granblue-fantasy-relink-brings-iconic-2d-aesthetics-into-3d-with-flexible-creative-tools/ (verified)
- **S8** CGWORLD, report of Capcom's RE:2019 talk on *Devil May Cry 5* simulation and secondary animation (Chain with cone drive ranges and sphere colliders; colliders cut for CPU cost; Cloth broke down with frequent movement and rotation). https://cgworld.jp/feature/201911-re2019-03.html (verified)
- **S9** GameMakers, report of Square Enix's CEDEC 2023 *Final Fantasy XVI* character talk, 12 December 2023 (Bonamik parameters set per character and per motion; cutscene cloth baked and hand-adjusted). https://gamemakers.jp/article/2023_12_12_57060/ (verified)
- **S10** VRChat Creator docs, "PhysBones": gravity falloff 1.0 for hair "modeled as already being in the pose you want"; angle and hinge limits; immobile. https://creators.vrchat.com/common-components/physbones (verified)
- **S11** Godot 4.8-stable Linux build used for the tests. https://github.com/godotengine/godot-builds/releases/download/4.8-stable/Godot_v4.8-stable_linux.x86_64.zip (verified: SHA-512 matched the release's list)

**Studio facts taken from our own reports** (each verified there; I did not reread them): B02 (Genshin Impact, Xiao: simulate, pick, refine by hand; official Bilibili article), B04 (Zenless Zone Zero hair in cutscenes; Animedia interview via Game*Spark), B05 (Kuro Games job posting on ribbons, skirts, capes and hair; KawaiiPhysics adoption list), B08 (Arc System Works: no physics, GDC 2015 slides and an Inven Global interview), B09 (Granblue Versus capes and hair by hand), B10 (Persona 5 Strikers coat keyed by hand), A06 F6 (Star Rail cloth lag, +1 frame per link), A10 (Star Rail idle hair and cloth swing), B01 (hair keeps moving while the body holds).

**This repo** (`main` at `d1637f9`, read 2026-12-23)

- **R1** `game/battle/combatant_view.gd`: `_add_skirt_physics()` (lines 241 to 290), `tick()` (1026 onward), bone helper order (92).
- **R2** `content/presentation/{saber,mydei,phainon,archer,welt,alice,gilgamesh}_cloth.tres`, `lasignora_skirt.tres`; `game/content_types/skirt_physics_data.gd`.
- **R3** `tools/pipeline/cloth_setup.py` (one stiffness per group; writes `exclude_bones`), `pipeline/*/cloth.json`.
- **R4** `docs/pipeline/saber-journey.md` part 3 (baked skirt, ribbon and hair pops; why the keys were dropped).
- **R5** `docs/research/results/07-cloth-hair-and-physics-bones.md` (physics setup, hit-stop, frame rate).

**My measurements** (scripts in `D01-scripts/`; run them in a scratch Godot project that holds copies of `assets/characters/<id>/` and `content/presentation/*_cloth.tres`, with `godot --headless --script res://d01/<script>.gd -- <args>`)

| ID | What | Scripts |
|---|---|---|
| T1 | The spring formula, read in the source | (S1) |
| T2 | Test rig, 960 settings: swing, calm, droop, upside-down | `rig.gd`, `rigfeat.py` |
| T3 | 280 settings fitted to Welt's keyed coat, belts and hair over 10 clips | `fit.gd`, `rank.py`, `perclip.py`, `a06feat.py`, `match.py`, `features.py`, `spikes.py` |
| T4 | Four heroes, today's settings against proposed and fixes | `real.gd`, `realsum.py`, `realsum2.py`, `chainlen.gd` |
| T5 | Body and head movement per frame in every clip | `bodypops.gd` |
| T6 | Chains that start inside a collider | `restcheck.gd` |
| T7 | Fading the spring out to show Welt's keyed cloth | `guide.gd` |
| – | Which clips key which chains; chain lists | `inventory.gd`, `chains.gd` |

**Related topics:** report 07 (physics setup), A04 (teleports and reset), A06 (overlap and settle), A07 (held frames and springs), A10 (idle life), B01 (Star Rail holds), B09 (Relink), D05 (trails), E02 (procedural polish).
