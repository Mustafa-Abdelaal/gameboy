# D04: Feet, ground contact and hip movement

Research date: 2026-12-23. Web pages were opened on that date through a fetch tool. For some of them the tool served a stored copy made earlier, and the source list gives that date. The measurements were run on 2026-12-23 on the repository at commit `d1637f9`, with the scripts in `D04-scripts/`. Nothing was built or watched in Godot. Godot is not installed in this research setup, so every number about our rigs comes from Python copies of the project's own leg maths (marked "script").

## Read this first

1. **The answer:** feet slide, float and knees snap in our recipes mostly because of **four mistakes a recipe writer can see in the numbers**. A foot that should step is dragged along the floor. The hips are put higher than the legs can reach. A foot is tipped without lifting the ankle to match. And the stance starts the legs almost straight, so any quick hip move flicks the knees. Fix them with five habits: lift every moving foot, keep the hips under a height set by how far apart the feet are, roll the foot with the FootPos numbers in this report, always use ease words, and run the new `leg_check.py` before building.
2. **How sure:** sure about the measurements of our 14 rigs, 185 Star Rail clips and 62 recipes, and about the geometry. The fixed examples were checked only by scripts, never watched in Godot. Reported numbers from engines and studies are marked.
3. **Try first:** run `python3 -I docs/research/animation/results/D04-scripts/leg_check.py <recipe>` on any recipe. Then compare the slash template with `D04-example/D04_SlashFeet.json`. Same upper body, but the planted feet slide **1 to 2 cm in all instead of 58 to 126 cm**, with no straight-leg pops, no out-of-reach feet and no feet in the floor, on 7 different bodies.

**Marks.** **verified**: I read the original source, or I measured or calculated it myself (measurements M1 to M9, section 7). **reported**: someone else says so (a third-party page, or an earlier report in this folder that I did not re-check). **guess**: my own suggestion, not tested in the game.

## Words used here

| Word | Meaning |
|---|---|
| **Planted foot** | A foot resting on the floor that should not move. |
| **Foot slide** (skating) | A planted foot moving along the floor. Real feet grip, so the eye reads it as ice. |
| **Float / sink** | A foot that should touch the floor hangs above it, or goes into it. |
| **IK** (inverse kinematics) | You say where the foot goes; the computer works out the thigh and knee turns. Our recipes do this: `L_FootPos` / `R_FootPos` place the ankles, and the knees bend by themselves. |
| **Leg stretch** | The distance from the hip joint to the ankle, divided by thigh plus shin. 100 % is a fully straight leg. |
| **Knee snap** (knee pop) | The knee bends or straightens much faster than the rest of the leg for 1 to 3 frames. It happens near a straight leg, where a tiny change in hip height needs a big change in the knee. |
| **Out of reach** | The recipe asks for an ankle spot farther than the leg is long. The leg goes straight and the foot stops short, so it floats or drags. |
| **Foot roll** | The foot turning over its heel, or its ball, while that point stays on the floor: heel strike, foot flat, heel lift, toe-off. Gait research calls these the heel, ankle and forefoot "rockers" (S14). |
| **Heel lift** | Rising onto the ball of the foot (toes stay down, heel goes up). In a recipe: `Foot x` positive. |
| **Toe lift** | The toes come up while the heel stays down (a heel strike). In a recipe: `Foot x` negative. |
| **Ball of the foot** | The pad behind the toes. In our rigs it sits under the toe joint (`Toes` bone). |
| **Soft IK** | A leg solver that slows down as the leg nears full length, so the knee never snaps straight. |
| **Root motion** | Travel stored in the clip and handed to the game, instead of travel added by the game. |
| **In place** | A clip that stays on its spot; the game moves the character. |
| **Recipe metres** | Recipe positions are written for a reference body (Kiana, hips 1.1454 tall) and scaled by each body's hips height (`pos_scale` in `pose_lib.gd`). All recipe numbers here are in those units. |

## 2. Findings

### F1. Every humanoid rig we have stands with almost straight legs, and so does the recipe stance

At rest, the 14 humanoid rigs my reader could open have their legs **99.81 % to 100.00 % straight**: knees bent 0.2° to 7.1° (**verified**, M1, `rigs.out`; the 7 bodies that share the standard Star Rail skeleton, Welt, Archer, Gilgamesh, Mydei, Phainon and the two minions, all read 99.89 %; Kiana, Kenshiro and Raiden Mei could not be read by my `.glb` reader). The body profiles in `content/body_profiles/` agree: hip height minus ankle height is 99.5 % to 100 % of leg length on every humanoid except Sonic, at 98.7 % (**verified**, read the `.tres` files).

The recipe stance `stance_relaxed` lowers the hips by 0.012 recipe metres. That leaves the legs at **98.7 % to 98.8 %** on every rig except Sonic, at 98.5 % (**verified**, M1). A01 found the danger zone for knee snaps starts at about 98.5 % (A01 rule 23, **reported**). So the stance itself sits just inside it, and so does every recipe frame that keeps the stance hips. Animators describe the same fault: legs driven by IK "pop" when over-extended, so leave a slight bend (S17); the leg "goes from straight to bent (or bent to straight) too fast" (S18). Holden's solver keeps a small margin so "the leg never appears full extended", and warns of "small popping artifacts when the leg is already almost fully extended" (S10). All **verified**.

To reach a given stretch with the feet under the body, the hips must go this low (median of 14 rigs, **verified**, M1):

| Leg stretch | Hips_pos y (recipe m) | Knee bend |
|---|---|---|
| 98.7 % (the stance) | -0.012 | about 18° |
| 98 % | -0.020 | about 23° |
| 95 % | -0.051 | about 36° |
| 90 % | -0.103 | about 52° |

### F2. Star Rail heroes stand straight-legged, but their hips do not move

I measured legs and feet in all 185 imported Star Rail clips of 9 characters (**verified**, M2, `clips.py`).

| Kind of clip | Clips | Median leg stretch | Frames over 99.5 % | Clips with a fast knee near straight | Biggest heel lift in a clip (median) |
|---|---|---|---|---|---|
| Idle | 24 | 99.6 % | 64 % | 0 | 1.6° |
| Attack | 75 | 98.9 % | 40 % | 53 | 26.7° |
| Hit | 33 | 92.8 % | 12 % | 7 | 18.0° |
| Stun | 18 | 95.9 % | 15 % | 7 | 5.1° |
| Defeat | 14 | 74.6 % | 4 % | 8 | 28.8° |

"Fast knee near straight" means the leg is over 98.5 % straight and the knee turns over 5° in one frame.

- **Hero idles keep the legs locked nearly straight.** The six heroes' StandBy idles sit at 99.3 % to 100 % (knees bent 1.4° to 12.8°), their ready loops at 98.2 % to 99.9 %. Only the minions and Flame Reaver idle with bent knees (38° to 52°) (**verified**, M2).
- **Their hips do not go up and down.** In the hero idles the hips' position track moves 0.4 to 3.4 mm in all, and the hips height range is under 0.2 % of the leg (**verified**, M2, read the tracks of Welt, Saber, Mydei and Phainon). B01 found the same: "hips height under 0.2 cm" (**reported** there as R3). The idle lives in the chest and arms.
- **No idle has a fast knee near straight.** The straight legs are safe because nothing pushes the knees through the danger zone. Attacks do have fast knees near straight (53 of 75 clips), but they happen inside fast moves, where a quick knee is wanted.
- **The feet are flat in idles** (the biggest heel lift in an idle clip has a median of 1.6°) and **often up on the ball in attacks** (median 26.7°; 68 % of attack clips lift a heel more than 15° at some point) (**verified**, M2).

So A01's rule "keep standing knees at 98 % or less" (A01 rule 24) is too strict for the Star Rail look. The real rule is: **straight standing legs are fine while the hips height stays still. Once the hips move up and down, keep the legs at 98 % or less** (**verified** by these numbers; how a viewer sees it is a **guess**).

### F3. How our recipes go wrong: an audit of all 62 recipes in the repository

`leg_check.py` builds a recipe's legs on a real rig at 60 frames a second, the same way `tools/anim/pose_lib.gd` does, and finds the faults below. I ran it on all 62 recipes (8 templates, 20 recipes in `tools/anim/recipes/`, 34 examples in earlier reports) on Welt's body (**verified**, M4, `audit.out`; the game's own dash is not included here, see C04).

| Fault | What it means | Recipes with it (Welt's body) |
|---|---|---|
| **SLIDE**, 6+ frames | A planted foot moves along the floor faster than 0.2 m/s | **51 of 62** |
| **REACH** | The hips are too high for the feet: the leg goes straight and the foot stops short | 10 |
| **SINK** | Foot or toe points more than 1 cm under the floor | 2 |
| **FLOAT** | A foot that should stand is more than 1.5 cm up | 5 |

Worst cases (**verified**, M4):

- **Slide.** The slash template drags its feet for **90 frames, 67 cm in all, up to 3.5 m/s**. Most of it is outside the strike: 23 cm in the wind-up (frames 0 to 33), 13 cm in the strike (33 to 44) and 32 cm on the way home (69 to 102) (**verified**, M4). E04 found that Star Rail strikes drag a toe more than 4 cm in 21 of 24 strikes, and says not to fail a drag inside an attack, while quiet clips have none (E04 R7, R8, **reported**). So the drag inside the strike is close to Star Rail. The wind-up and way-home drags are not. A01 measured the same template's front foot at 3.8 m/s (**reported**, A01). Most later examples copied the template's feet. C01's basic attacks drag 48 to 71 cm, C02's skills 65 to 101 cm, C08's movesets 54 to 85 cm. The only examples near zero are the ones whose feet stay still or step through the air (B06, B08, C03's stagger loops, C04, C05, C07). Two other slide causes show up: a planted foot turned on the spot (`Foot y` changing while flat), which scrapes the toes round the ankle, and a lift that starts with an `out` ease, which moves the foot along the floor before it rises (**verified**, M9: both showed up while building example A).
- **Out of reach.** The **victory** template raises the hips to -0.01 with the feet spread, and its `over` ease overshoots higher still. The legs want **101.3 %**, so for 7 frames the feet hang 0.5 to 1.3 cm short and the knees pop straight (11° in one frame). The **overhead chop** template does the same in its wind-up (100.8 %). In `tools/anim/recipes/`, **Victory** (103.5 %, feet float up to 3.4 cm for 21 frames) and **AliceCastSigil** (108.4 %, feet up to 7.7 cm short on Alice's own body) are the worst. C04's two leap recipes ask 103.7 % at take-off.
- **Sink.** `Defeat.json` and C03's defeat push the feet 6 to 14 cm into the floor once the body is down.
- Results on Saber, Gintoki and Sonic are close to Welt's (**verified**, `audit.out`).
- For the 20 recipes without ease words, the real build adds the between-key drift of F6 on top, because the check reads every frame while the builder works only at the keys (**verified**, read `pose_lib.gd`).

### F4. Tipping a foot pushes the toes or heel into the floor unless the ankle moves too

`L_Foot` / `R_Foot` turn the foot about the **ankle**. A real foot turns about the point touching the floor: the heel in a heel strike, the ball in a heel lift. So a recipe that only changes `Foot x` drives the other end of the foot into the floor (**verified**, M3, `roll.out`):

| Heel lift (`Foot x` +) | Toes go into the floor by, without a FootPos change |
|---|---|
| 10° | 1.6 to 5.0 cm (by body) |
| 20° | 3.3 to 10.0 cm |
| 30° | 4.6 to 14.0 cm |

A toe lift (`Foot x` -) digs the heel in less: 0.1 to 2.6 cm, because the heel is only 4 to 7 cm behind the ankle.

The fix is to move the ankle along the arc the foot would make round the ball (or heel). With `v` the arrow from that point to the ankle at rest and `R` the foot's turn, the ankle must move by `v - R·v` (**verified**: geometry, and checked by building the leg). Rounded for our bodies:

| Foot roll | Recipe keys (add to the flat foot's FootPos) | Built result on 4 bodies |
|---|---|---|
| Heel lift 10° | `Foot x +10`, `Toes x -10`, FootPos **y +0.02, z +0.02** | lowest point -0.6 to +0.1 cm |
| Heel lift 20° | `Foot x +20`, `Toes x -20`, FootPos **y +0.04, z +0.05** | -0.9 to +0.4 cm |
| Heel lift 30° | `Foot x +30`, `Toes x -30`, FootPos **y +0.05, z +0.08** | -1.7 to +0.3 cm |
| Toe lift 10° | `Foot x -10`, FootPos **y +0.01, z -0.02** | 0.0 to +0.6 cm |
| Toe lift 20° | `Foot x -20`, FootPos **y +0.015, z -0.04** | -0.2 to +1.1 cm |

(**verified**, M3; the last column is the lowest foot point against the floor on the 4 bodies with toe bones and ordinary feet: Welt, Saber, Gintoki and Flame Reaver). Two kinds of feet need their own numbers from `roll.py`. **Sonic**'s cartoon feet still sink 1.5 to 3.5 cm. **Alice**, **La Signora** and **Raiden Shogun** have no toe bone and wear heels, so they float 0.4 to 4.2 cm with the rounded numbers (**verified**, M3).

`Toes x` equal to minus the heel lift keeps the toes flat on the floor while the heel is up. This is right because a `Toes` turn is added on top of the foot's turn (**verified**, read `pose_lib.gd`).

**Mid-roll.** The keys blend in straight lines, but the arc is curved. A roll of over 20° that happens in one step can dip the ball about 1 cm in the middle. A key halfway, at half the angle with half the FootPos change, fixes it (**verified**, M9, HopBack example).

**Star Rail does roll its feet.** In 2,243 attack and hit foot-frames from six heroes where a foot stands on its ball, the median heel lift is 21° and the ankle rises 4.1 cm. That matches the table, since 20° needs +0.04. The ball's median speed along the floor is 0.07 m/s, and 61 % of those frames are under 0.2 m/s (**verified**, M7, `pivot.out`). So most of the time their feet pivot on the ball. The fastest tenth of those frames move 1.1 to 2.6 m/s, which are the deliberate strike drags E04 also found.

### F5. How high the hips may be, given where the feet are

Spreading the feet apart, front to back or sideways, pulls the hip joints away from the ankles. So the hips must come down or a leg goes past straight. For each rig I found the highest `Hips_pos y` that keeps both legs at 98 % or less, with the feet placed front and back of the hips and out to the side (**verified**, M5, `reach.out`). Welt's body (the standard Star Rail body):

| Feet front and back of the hips (each) | Feet out (each) | Highest Hips_pos y for 98 % | for 95 % |
|---|---|---|---|
| 0 | 0 | -0.020 | -0.051 |
| 0.1 | 0 | -0.029 | -0.061 |
| 0.2 | 0 | -0.049 | -0.081 |
| 0.3 | 0 | -0.080 | -0.113 |
| 0.4 | 0 | -0.122 | -0.157 |
| 0.5 | 0 | -0.178 | -0.215 |
| 0.2 | 0.2 | -0.070 | -0.103 |
| 0.3 | 0.2 | -0.102 | -0.136 |

A rule a small model can use without a table:

**Hips_pos y ≤ -(0.02 + 0.8 × d² + 0.5 × x²)**, where `d` is the largest front-or-back distance from `Hips_pos z` to a planted foot's `FootPos z`, and `x` the largest sideways distance from `Hips_pos x` to a planted foot's `FootPos x`. All are recipe metres.

I tested it against the exact limit at 60 random foot and hip placements on each of 7 bodies. It is never more than 0.9 cm too high, which means at worst 98.9 % instead of 98 %. In the typical case it is 1 to 2 cm lower than needed (**verified**, M5).

### F6. Recipes without ease words let the feet drift between keys

`pose_lib.gd` works out the legs only at the times it builds. A recipe with ease words (`"eased"`) is built at every frame (60 a second), so its feet land exactly. A recipe **without** ease words (`"cubic"`, the default) is built only at its key times, and Godot blends the thigh and shin turns in between (**verified**, read `pose_lib.gd` `build()` and `_to_animation()`). A blend of two leg poses does not keep the ankle on its spot. With the feet held still between two keys, the ankle wanders (**verified**, M6, `between_keys.out`; my blend is a close copy of Godot's, not Godot itself):

| Hips move between two keys, feet still | Ankle wanders by up to |
|---|---|
| Crouch 0.10 m | 1.0 to 1.1 cm |
| Lunge: down 0.14, forward 0.15 (front leg) | 2.6 to 3.0 cm |
| Deep squat 0.30 m | 4.1 to 4.6 cm |
| Weight shift sideways 0.08, idle bob 0.008 | 0.1 cm |

All 20 recipes in `tools/anim/recipes/` have no ease words (**verified**, M4 listing). The 8 templates all use ease words. A01 counts a planted foot moving more than 4 cm as a fault (A01 rule 20, **reported**).

### F7. Landing and take-off: the knees are never straight at touchdown

- **Landing.** People land from small drops with the knees already bent **19° to 28°**. They sink to a peak of **45° to 96°**, deeper for higher drops and softer landings (**verified**, S15: 31 cm box, peak 69° to 96°; S16: 22 and 44 cm drops, peak 45° to 88°). The force peaks about 0.07 s after touchdown, about 4 frames (**verified**, S16). A01 and the first pass give the animation version: drop the hips 5 to 15 cm over 3 to 6 frames, then rise over 10 to 20 (**reported** there, marked guess).
- **Take-off.** At take-off the legs straighten, so the heels must come up first. Otherwise a straight leg pulls the foot off the floor too early. C04's HopBack asks 103.7 % at take-off. Lifting both heels 25° over the 3 frames before take-off brings the take-off under 98 % (**verified**, M9, `D04_HopBackRolled.json`).
- **In the air.** If the hips rise by `h` and the feet only by less than `h + 0.02`, the legs hang straight in the air. That is the "out of reach in the air" in C04's leaps (**verified**, M4, M9).

### F8. The knee should point between the hips and the toes

`pose_lib.gd` aims every knee where the **hips** face (**verified**, read `_leg_ik`). The shared-move importer aims it at the sum of the hips' and the foot's facing (**verified**, read `import_clip.gd`). In Star Rail clips, when a planted foot is turned 15° or more from the hips and the knee is bent, the knee points a median **14°** from the foot's direction and **19°** from the hips' facing. It is nearer the foot on 58 % of frames (**verified**, M8, `knee_dir.out`, 4,408 foot-frames). So recipe knees with turned-out feet (the templates turn the back foot 25° to 30°) point straighter ahead than Star Rail's. How much a viewer notices is a **guess**.

### F9. What the engines do automatically, and what we already have

| Tool | What it does | Mark |
|---|---|---|
| **Unreal Foot Placement** | Locks a foot once it is slow and near the ground. "How much we prefer lifting the heel before dropping the hips" is a setting (`heel_lift_ratio`). When the hips may not drop further, it first rolls the planted feet, then slides them (`max_offset_horizontal`; the fetch tool gave this part as a paraphrase, not a quote). It also moves the pelvis sideways "to re-balance the characters weight due to foot offsets". | **verified**, S7, S8 |
| **Unreal IK Retargeter** | Foot sliding appears "if leg lengths and stances between the source and target characters are very different". "Speed planting" pins the foot goals when a speed curve says they should not move. | **verified**, S9 |
| **Unity Humanoid** | "Foot IK" is a per-clip or per-state switch ("apply foot IK to the AnimationClip when the target is humanoid"). A third-party guide says it makes the feet match the original clip's foot positions, to "reduce foot sliding caused by differing rig proportions". Root height can be "based upon" the feet ("the Root Transform Position Y will match the lowest foot Y for all frames"). | **verified** S4, S5; Foot IK effect **reported** (S6) |
| **Valve, Half-Life: Alyx** | A "footbase" under each foot: "the lowest part of the character's foot must always be in contact with it", so "the foot can land and take off without sliding while the footbase is stationary". New clips start only while a foot is on the ground. | **verified**, S11 |
| **Footskate cleanup** (Kovar and others) | Satisfies foot plants "exactly" with "smooth changes". It moves the root to where the ankle can reach, "filtering the projections" over time, and stretches the leg slightly for the rest. | **verified**, S12 (project page) |
| **Ubisoft, Assassin's Creed** | Predictive foot IK "modelled after biomechanical behaviour", because reactive IK "can look mechanical". | **verified**, S13 (talk summary only) |
| **Godot 4.6+** | `TwoBoneIK3D` (deterministic, needs a pole target, "can handle twist by setting the pole direction"), FABRIK3D, CCDIK3D, JacobianIK3D, SplineIK3D, and `LimitAngularVelocityModifier3D` "useful for smoothing" large IK turns. These are skeleton modifiers that run during play. | **verified**, S1, S2 |
| **Our `--fit-body` import** | Pins the feet that are planted in the source clip, bends the leg to reach them, sets the ankle height by leg length, and lifts a dragged foot into a step. Proof run: Welt's basic on Gintoki slid at 3.49 m/s before and 1.10 after. | **verified**, read `fit_body.gd` and `docs/pipeline/fit-body.md` |
| **Our shared-move import** | Lowers the hips if a foot target is out of reach, and lifts a foot so its toes stay above the floor. | **verified**, read `import_clip.gd` |
| **Our recipe builder** | Leg IK with a hard stop at 99.95 % of leg length. It has no soft zone, no reach check, no foot-roll help and no floor check. | **verified**, read `pose_lib.gd` |

Two weak spots in our own tools (**verified** by reading the code; how visible they are is a **guess**):
- All three of our leg solvers stop hard, at 99.95 %, 99.99 % and 99.9 %. None has a soft zone. A01's soft zone of 0.02 m cut the worst knee step from 11° to 5° in the victory template and from 18° to 13° in the overhead chop. But it makes a straight leg up to 0.7 cm short (A01), and it cannot fix a recipe that asks for more than 100 % (M4, `audit_soft.out`).
- The shared-move import lowers the hips frame by frame, by exactly the amount missing. Nothing smooths it over time, unlike Kovar's "filtering the projections" (S12). A target that just crosses the leg's reach can make the hips jump on that frame.

### F10. Root motion or in place, in our game

- **Godot's root motion** takes the travel of one chosen track and gives it to the game. It cancels that bone's movement in the clip: "the animation will stay in place" (**verified**, S3).
- In our game nothing reads root motion (**verified**: no `root_motion` in `game/` except two import flags). The battle moves fighters with its own tween (C04, **reported** there). Star Rail's own travel bone `Main` is dropped at import (B01, **reported**).
- So in our game, **every clip is in place in practice**. Short steps live inside the clip, as `Hips_pos` and `FootPos` in a recipe or the hips track of an imported clip, and they must come back home by the clip's end. Long travel belongs to the game, and C04 says how to hide it (both feet in the air, a vanish or a cut).
- Do **not** set `root_motion_track` to the Hips. That would cancel the hips' own movement, crouch and sway included (**guess**, from the tutorial's wording; Godot's track has no "keep the height" option that I could find).
- The import flag `--no-root-motion` takes the net travel out evenly over the clip's time (**verified**, read `import_clip.gd`). If the source travelled in bursts, the feet planted between the bursts now slide backwards slowly. Delannoy's rule is to add or remove travel only while the clip moves (C04, **reported**). Check such imports with the motion meter (**guess** about how often it matters).

## 3. Rules table

Frames are at 60 a second. Positions are recipe metres. Scripts: `L` = `D04-scripts/leg_check.py`, `T` = `C04-scripts/travel_check.py`, `lint` = `tools/anim/lint_recipe.py`.

| # | Rule | Numbers | Which moves | How to check | Source | Mark |
|---|---|---|---|---|---|---|
| 1 | Give a planted foot the **same** FootPos and Foot numbers in every key until it lifts | slide under 0.2 m/s and under 2 cm in one plant in idles, holds, wind-ups and the way home; a back-toe drag inside the strike's own frames is allowed | all | L: SLIDE | A01 rule 20; E04 R7, R8; M4 | verified (limits reported from A01 and E04) |
| 2 | Step, do not drag: lift a moving foot halfway, one foot at a time | y 0.03 to 0.05 at the middle of the step | every step | L: SLIDE; eye | A01 rule 19; M4 | verified fault; lift height guess |
| 3 | Leave the floor upward, land from above | first 3 frames of a step: about 1.2 cm up, under 1 cm along, ease `inout` on that key, not `out`; the landing key uses `in` | every step | L: SLIDE at the step's first frames | M9 example | verified by script; numbers guess |
| 4 | Do not turn a flat planted foot on the spot | `Foot y` change under 10° while flat; turn it with the heel up or in the air | stance changes, settles | L: SLIDE | M4 (toes 16 cm from the ankle scrape about 2.8 cm per 10°) | verified geometry; limit guess |
| 5 | Roll a foot with the ankle moving too | heel lift 10/20/30°: FootPos +y 0.02/0.04/0.05, +z 0.02/0.05/0.08, `Toes x` = minus the lift; toe lift 10/20°: +y 0.01/0.015, z -0.02/-0.04 | any heel or toe lift | L: SINK 0, FLOAT 0 | M3 | verified (script, 4 bodies) |
| 6 | Add a halfway key to a roll over 20° | half the angle, half the FootPos change | heel lifts over 20° | L: SINK at mid-roll | M9 | verified (script) |
| 7 | Put the back foot on its ball in lunges and strikes | heel lift 15° to 35° (Star Rail median 21°, ankle +4 cm) | attacks, heavy hits | eye; L | M2, M7 | verified (measured) |
| 8 | Land the front foot heel first, then flat | `Foot x -10` and FootPos +0.01 y, -0.02 z on the touchdown frame; flat 4 frames later | steps into a strike | L; eye | S14 (heel rocker); M9 | verified idea; numbers guess, tested by script |
| 9 | Keep the hips low enough for where the feet are | Hips_pos y ≤ -(0.02 + 0.8 d² + 0.5 x²) (F5) | every pose with planted feet | L: REACH 0 and stretch ≤ 98 % | M5 | verified (7 bodies) |
| 10 | Never ask a leg for more than its length | REACH = 0 frames | all | L: REACH (treat as FAIL) | M4 | verified |
| 11 | If a leg is too short, lift the heel first, then lower the hips | heel lift up to 30° (rule 5), then hips | lunges, wide stances | L | S7 (Unreal `heel_lift_ratio`, `max_offset_horizontal`) | verified (engine design) |
| 12 | No `over` or `snap` ease on `Hips_pos` while a leg is at 97 % or more | use `out` / `inout` there | victory, settles | read the keys; L: SNAP | M4 (victory template) | verified (script) |
| 13 | Idle: hold the hips height still, or bob only below 98 % | Star Rail heroes: hips move ≤ 3 mm, legs 99.3 to 100 %; a recipe bob must stay at Hips_pos y ≤ -0.02 at its top | idles, ready loops | L: SNAP 0; stretch | M2; B01 R3 | verified (measured) |
| 14 | Any time the hips move up and down with the feet planted, keep the legs at 98 % or less | at stance width: Hips_pos y ≤ -0.02 | crouches, settles, hits | L: "straight" share and SNAP | A01 rules 23, 24; M2 | verified |
| 15 | Keep idle feet flat | heel lift under 5° | idles | eye | M2 (median 1.6°) | verified (measured) |
| 16 | Land with bent knees, then sink | touchdown knee bend 20° to 28°; sink to 45° to 95°; hips drop 5 to 15 cm in 3 to 6 frames | landings, hop home, leap in | L: no REACH at touchdown; eye | S15, S16; A01 | verified (people); frames reported |
| 17 | Before take-off, roll onto the balls | heel lift 20° to 30° over the last 2 to 3 frames on the floor (with a halfway key) | jumps, hops, back-dashes | L: no REACH at take-off | M9 | verified (script) |
| 18 | In the air, tuck the feet at least as much as the hips rise | FootPos y ≥ Hips_pos y rise + 0.02 | airborne frames | L: REACH in the air | M4, M9 | verified (script) |
| 19 | Always use ease words in a recipe that moves the hips or feet | at least one ease word, so it is built every frame | all recipes | read the file: no `"interp": "cubic"` without eases | M6 | verified (code read and calculation) |
| 20 | Clips come back home; the game does long travel | net hips travel 0 at the end; long travel only while airborne or hidden | all | lint "do not return"; T | F10; C04 | verified |
| 21 | Do not use Godot root motion on the Hips | leave `root_motion_track` empty | all | read the scene | S3 | guess (from the docs' wording) |
| 22 | Moves made for another body: import with `--fit-body` | a planted foot slides under 2.0 m/s in the motion meter | imported clips | motion meter | `fit-body.md` proof run | verified (repo record) |
| 23 | Unusual feet need their own numbers | Sonic, no-toe-bone or high-heel bodies: run `roll.py`, do not reuse rule 5 | those bodies | L on that body | M3 | verified |
| 24 | Run the checks in this order | lint, then L (REACH and SINK fail; SLIDE, FLOAT and SNAP warn), then T with the game's travel, then the motion meter in Godot | every new recipe | scripts | this report | verified (tools exist) |

## 4. Symptoms table

| What looks wrong | Likely cause | Fix |
|---|---|---|
| Feet skate while the body steps or turns | FootPos changes while y stays 0 (dragged step) | Rule 2: lift the foot halfway, one foot at a time |
| A foot scrapes as it leaves or lands | The lift key uses `out`, so the foot moves along first | Rule 3: a small upward key on the first 3 frames, ease `inout` |
| Toes or heel scrape round in a circle | `Foot y` changes while the foot is flat | Rule 4: turn it with the heel up, or lift it |
| Feet wobble or creep in a crouch or lunge, only in some recipes | No ease words, so it is built only at keys (F6) | Rule 19: add ease words |
| Feet skate during the dash or the way home | The game moves the body while the clip stands still | C04 rules 1, 10, 11 |
| Foot floats a little and the knee is locked straight | Hips too high for the feet (out of reach) | Rules 9 to 11: lower the hips by the formula, or lift the heel |
| Knee snaps straight and back in a settle or victory | `over` ease on the hips, or the hips rising past the legs' reach | Rule 12, rule 10 |
| Knee flicks when an idle or hold breathes | Hips bob near straight legs | Rule 13: hold the hips still, or bob below 98 % |
| Toes go into the floor when rising on the toes | `Foot x` changed without moving FootPos | Rule 5: the roll table |
| Heel goes into the floor on a heel strike | `Foot x` negative without FootPos | Rule 5: toe lift row |
| The ball of the foot dips mid-roll | A big roll in one key | Rule 6: a halfway key |
| Legs hang straight in a jump | Feet not tucked as high as the hips rise | Rule 18 |
| Take-off pulls the feet off early, knees straight | Legs straighten with the heels down | Rule 17 |
| Landing looks weightless | Straight knees at touchdown, no hip drop | Rule 16 |
| Knees point straight ahead while the toes turn out | `pose_lib.gd` aims the knee by the hips only | Code change C5 below; meanwhile keep a planted foot's turn under 30° |
| Feet in the floor once the body lies down | Defeat poses keep the stance feet while the hips fall | Raise FootPos y as the body lies down, check with L |
| Imported clip floats or sinks on a new body | Different leg length | `--fit-body` (rule 22); `measure_soles.sh` for the floor offset |
| Imported clip with travel removed: feet creep backwards | `--no-root-motion` removes travel evenly over time | Check with the motion meter; trim the clip to its still part |
| Hips jump down for one frame in a shared move | The import's hips lowering is not smoothed | Code change C6 below |

## 5. Worked examples

All files are in `results/D04-example/`. None was built or watched in Godot.

### Example A: the slash template's legs, redone (`D04_SlashFeet.json`, 2.0 s, 120 frames)

The upper body is the template's, unchanged. Only `Hips_pos`, the FootPos channels, `L_Foot`, `R_Foot` and `R_Toes` are new. The file is made by `D04-scripts/make_example.py`, which works out the two rolled-foot positions with the exact formula for Welt's body.

| Frames | Key pose | Legs and hips |
|---|---|---|
| 0 | Stance | Both feet flat, hips -0.012 |
| 0 to 3 | Back foot unsticks | Right foot rises 1.2 cm, moves 0.8 cm back (`inout`) |
| 5 | Back foot mid-step | Right foot 0.04 up, halfway back |
| 11 | Back foot lands | Right foot at (-0.04, 0, -0.16), turned out 30° |
| 11 to 14 | Front foot unsticks | Left foot rises 1.2 cm |
| 17 | Front foot mid-step | Left foot 0.04 up |
| 23 | Wind-up | Left foot down at (0.06, 0, 0.08); hips (-0.02, -0.06, -0.08), so both legs are about 94 % |
| 23 to 33 | Wind-up hold | Feet still (identical keys) |
| 35 | Front foot in the air | Left foot 0.04 up, toes tipped down 5° |
| **37** | **Contact: heel strike** | Left foot lands **heel first**: `Foot x -10`, FootPos (0.1, 0.006, 0.181) |
| 39 | Back foot on its ball | Right foot `Foot (20, -25, 0)`, `Toes x -20`, FootPos (-0.04, 0.041, -0.114) |
| 41 | Front foot flat | Left foot (0.1, 0, 0.2), `Foot 0` |
| 44 | Strike end | Hips (0.02, -0.14, 0.15): the back leg is at 89 %, well inside reach |
| 44 to 69 | Hold | Feet still |
| 69 to 75 | Back heel down | Right foot back to flat at (-0.04, 0, -0.16) |
| 75 to 86 | Front foot steps home | Unstick at 78, 0.04 up at 82, home at 86 |
| 89 to 98 | Back foot steps home | Unstick at 92, 0.04 up at 95, home at 98 |
| 102 | Hips home | -0.012 |

Checked results (**verified**, M9):

| Body | Template: slide | Example: slide | Example: reach, sink, float, knee snaps |
|---|---|---|---|
| Welt | 90 frames, 67 cm | 1 frame, 1 cm | 0, 0, 0, 0 |
| Saber | 86 frames, 61 cm | 0 frames | 0, 0, 0, 0 |
| Gintoki | 91 frames, 71 cm | 4 frames, 2 cm | 0, 0, 0, 0 |
| Flame Reaver | 104 frames, 126 cm | 2 frames, 1 cm | 0, 0, 0, 0 |
| Alice, La Signora, Raiden Shogun | 85 to 87 frames, 58 to 62 cm | 0 to 1 frame, 1 cm or less | 0, 0, 0, 0 |
| Sonic | 53 frames, 29 cm | 10 frames, 7 cm | sink 2.9 cm (cartoon feet, rule 23) |

`lint_recipe.py --moment basic`: PASS, 0 FAIL, 1 WARN (the wrist at 80°, which the template already had).

### Example B: the victory template, two numbers changed (`D04_VictoryFixed.json`)

The template asks the hips to go to y -0.01 (at x -0.04) with the feet at x 0.10 and -0.08 and z ±0.05, and eases there with `over`. The largest distances from the hips are d = 0.05 and x = 0.14, so the formula (rule 9) gives at most -(0.02 + 0.8 × 0.05² + 0.5 × 0.14²) = **-0.032**. The fix: `Hips_pos y` -0.035 at 0.55 s and 0.9 s, and ease `out` instead of `over`.

| | Most stretch asked | Frames over 98 % | Out of reach | Knee snaps | Biggest knee step near straight |
|---|---|---|---|---|---|
| Template, Welt | 101.3 % | 203 of 242 | 7 frames, up to 1.3 cm | 4 | 11.0° |
| Fixed, Welt | 98.7 % | 6 of 242 | 0 | 0 | 1.8° |

Lint: PASS, 0 FAIL, 0 WARN (**verified**, M9). The feet still drag when they spread (31 slide frames). Rule 2 fixes that and was left out to keep this example to two numbers.

### Example C: C04's hop home, with rolled take-off (`D04_HopBackRolled.json`)

C04's recipe pushes off with flat feet while the hips rise to 0, then hangs the legs straight in the air. Changes: both heels lift 12.5° at 0.117 s and 25° at 0.133 s (frames 7 and 8), with `Toes x` matching and FootPos (0, 0.025, 0.025) then (0, 0.05, 0.065). The airborne feet tuck to y 0.24 (left) and 0.22 (right) at the top instead of 0.18 and 0.16, because the hips rise 0.20 there.

| | Frames over 98 % | Out of reach | Where |
|---|---|---|---|
| C04 original, Welt | 51 of 110 | 39 frames, up to 3.6 cm | take-off and the whole rise |
| Rolled, Welt | 21 of 110 | 6 frames, up to 3.3 cm | only as the legs reach down just before landing, in the air |

It still passes C04's travel check (0 sliding frames with the game moving it 5.7 m back) and lint (0 FAIL, 0 WARN) (**verified**, M9).

## 6. What is unknown or disputed

- **How straight is too straight.** A01 says keep standing legs at 98 % or less. Star Rail heroes stand at 99.3 % to 100 %. I think both are right, for different moments (F2), but no viewer test backs the 98 % line.
- **Whether Star Rail itself uses foot IK or foot locking.** I found nothing published by the studio about its feet, and Chinese-language searches turned up nothing on the subject. The game is made in Unity, whose Humanoid clips have a Foot IK switch (S5), but whether HoYoverse uses it is **unknown**. The pivot measurement (M7) shows that the feet do pivot, not how.
- **Deliberate slides.** B02 and B04 report Genshin and Zenless ending big moves with a short foot slide, to show where the force goes. So "zero slide" is not the goal for every frame of a heavy move. How long a slide may be before it reads as a mistake is **unknown**.
- **How much feet matter from the battle camera.** E04 works out that 2 cm of foot slide is only 2 to 3 pixels at the battle distance in 1080p, and ranks foot faults below pops and snaps for that reason (E04 R16, **reported**). Close shots, the dash and the way home show the feet bigger (C04).
- **The SNAP check.** "Over 98.5 % and over 5° in one frame" (A01's guess) also fires on wanted fast knees: 53 of 75 Star Rail attack clips have such frames. Treat it as a warning in idles, holds and settles only.
- **My blend copy** (F6) uses a simple blend in place of Godot's cubic rotation blend. The real drift could be a little different, never zero.
- **The foot points.** The floor, heel and ball come from mesh points carried by the foot and toe bones in the `.glb`. A shoe sole that the mesh shares with another bone, or a model scaled in its scene, could shift them by a few millimetres.
- **Time from touchdown to deepest knee bend.** I did not find it measured in the papers I read. Only the force peak, at about 0.07 s, was reported (S16).
- **Soft IK's original source.** I could not find Andy Nicholas' original "soft IK" post. The method here comes from A01 and Holden (S10).

### Code changes these rules point to (not done here)

- **C1.** Build every recipe that has leg channels at 60 frames a second, as if it had ease words (F6). One line in `pose_lib.gd` `build()`.
- **C2.** Put `leg_check.py`'s REACH and SINK checks into `lint_recipe.py` as FAILs, and SLIDE as a WARN. That needs the rig's leg lengths, which `content/body_profiles/` already stores.
- **C3.** Add a foot-roll channel (for example `L_Roll: [time, degrees]`) that sets `Foot x`, `Toes x` and the FootPos change by the rule-5 formula, so the writer gives one number. (**guess**: design idea)
- **C4.** A soft zone in all three leg solvers (A01's formula, 2.4 % of leg length). It helps, but it is not a substitute for C2.
- **C5.** Aim `pose_lib.gd`'s knee at the hips' facing plus the foot's facing, as `import_clip.gd` does (F8).
- **C6.** Smooth the shared-move import's hips lowering over a few frames (S12).
- **C7.** Fix the two templates (victory, overhead chop) and the five recipes (Victory, AliceCastGrand, AliceCastGrandPulse, AliceCastSigil, HomingAttack) that ask for more than 100 %, plus the research examples C04 (both leaps) and C05VictoryCheerful. Lift the feet in all templates, as A01 already asked.

## 7. Sources

### Web (opened 2026-12-23)

- **S1** Silc Renew, "Inverse Kinematics Returns to Godot 4.6", Godot Engine blog, 16 December 2025. Stored copy 2026-12-23. https://godotengine.org/article/inverse-kinematics-returns-to-godot-4-6/
- **S2** Godot class reference, `TwoBoneIK3D` (master branch XML, mirror). https://remotebranch.eu/Stowage/godot/src/branch/master/doc/classes/TwoBoneIK3D.xml ; official page (only its summary line could be read): https://docs.godotengine.org/en/4.8/classes/class_twoboneik3d.html (stored copy 2026-12-18)
- **S3** Godot documentation, "Using AnimationTree", Root motion section (4.4). https://docs.godotengine.org/uk/4.4/_sources/tutorials/animation/animation_tree.rst.txt
- **S4** Unity Manual, "Root Motion: how it works" (Unity 6). https://docs.unity3d.com/6/Documentation/Manual/RootMotion.html
- **S5** Unity Scripting API, `AnimationPlayableAsset.applyFootIK` (2018.4). https://docs.unity3d.com/2018.4/Documentation/ScriptReference/Timeline.AnimationPlayableAsset-applyFootIK.html
- **S6** Kybernetik, Animancer documentation, "IK" (a third-party Unity plugin's guide). https://kybernetik.com.au/animancer/docs/manual/ik
- **S7** Epic Games, `FootPlacementPelvisSettings`, Unreal Engine Python API. Stored copy 2026-12-12. https://dev.epicgames.com/documentation/en-us/unreal-engine/python-api/class/FootPlacementPelvisSettings
- **S8** Epic Games, `FootPlacementPlantSettings`, Unreal Engine Python API. https://docs.unrealengine.com/PythonAPI/class/FootPlacementPlantSettings.html
- **S9** Epic Games, "Fix foot sliding with IK Retargeter in Unreal Engine". Stored copy 2026-12-22. https://dev.epicgames.com/documentation/en-us/unreal-engine/fix-foot-sliding-with-ik-retargeter-in-unreal-engine
- **S10** Daniel Holden, "Simple Two Joint IK", 18 January 2017. Stored copy 2026-12-22. https://theorangeduck.com/page/simple-two-joint
- **S11** van den Heuvel, Cunliffe, Parker (Valve), "The Right Foot in the Wrong Place: Character Locomotion in Half-Life: Alyx", SIGGRAPH 2021 talk. https://history.siggraph.org/wp-content/uploads/2022/06/2021-Talks-Heuvel_The-Right-Foot-in-the-Wrong-Place.pdf
- **S12** Kovar, Schreiner, Gleicher, "Footskate Cleanup for Motion Capture Editing", project page. Stored copy 2026-12-22. https://research.cs.wisc.edu/graphics/Gallery/kovar.vol/Cleanup/
- **S13** Roche and Torres-Cros (Ubisoft), "Fitting the World: A Biomechanical Approach to Foot IK", GDC 2016, session summary. https://gdcvault.com/play/1023009/Fitting-the-World-A-Biomechanical
- **S14** Kim, Gallagher, Speckman, "Biomechanics of Normal Gait", PM&R KnowledgeNow, 2020, updated 2025. Stored copy 2026-12-23. https://now.aapmr.org/biomechanics-normal-gait/
- **S15** Mancini, Dickin, Hankemeier, Ashton, Welch, Wang, "Effects of a soccer-specific vertical jump on lower extremity landing kinematics", *Sports Medicine and Health Science* 4(3), 2022. Stored copy 2026-10-30. https://pmc.ncbi.nlm.nih.gov/articles/PMC9453686
- **S16** Verniba, Vescovi, Hood, Gage, "The analysis of knee joint loading during drop landing from different heights and under different instruction sets in healthy males", *Sports Medicine - Open* 3:6, 2017. Stored copy 2026-10-18. https://pmc.ncbi.nlm.nih.gov/articles/PMC5243232
- **S17** Alexander Williams, "How to Fix Knee Pops in a Walk Cycle", Escape Studios Animation Blog, 29 November 2023: IK legs "pop" when over-extended; leave a slight bend. https://escapestudiosanimation.blogspot.com/2023/11/how-to-fix-knee-pops-in-walk-cycle.html
- **S18** Wayne Dixon, CG Cookie thread "What is Knee Pop", 21 October 2020: "the leg goes from straight to bent (or bent to straight) too fast". https://blog.cgcookie.com/?p=12962
- Searched with nothing usable: Chinese-language searches on HoYoverse battle animation and feet; Andy Nicholas' soft IK post; time to peak knee flexion in landing; walking toe-joint angles (Sichting and Ebrecht 2021, Wang and Hansen 2010 and Pappas and others 2009 were read but give no usable number); Godot's AnimationMixer reference pages, which the fetch tool could not read past the menu.

### Repository files read

`tools/anim/pose_lib.gd` (leg IK, Euler order, build times), `tools/anim/import_clip.gd` (shared-move legs, `--no-root-motion`), `tools/anim/fit_body.gd` and `docs/pipeline/fit-body.md`, `tools/anim/lint_recipe.py`, `content/clip_marks/motion_limits.tres` (foot slide fault at 2.0 m/s), `content/body_profiles/*.tres`, `tools/anim/stances/stance_relaxed.json`, the 8 templates, `.claude/skills/animate-moves/references/posing.md` and `symptoms.md`.

### Earlier reports used

A01 (knee snap zone, soft IK formula, slide limits), A05 (joint ranges), B01 (Star Rail idles: hips locked), B02 and B04 (deliberate slides), C04 (game travel, `travel_check.py`, the `fk.py` reader), E04 (Star Rail strikes drag a toe; foot faults in pixels).

### Measurements (scripts in `D04-scripts/`, run from the repository root with `python3 -I`)

| | What | Script, output |
|---|---|---|
| M1 | Leg stretch, knee bend, stance stretch, the hips heights for 98/95/90 %, ankle, ball and heel of 14 rigs | `rigs.py`, `rigs.out` (uses `glbrig.py`) |
| M2 | Leg stretch, knee steps near straight, heel lift and hips height in 185 Star Rail clips | `clips.py`, `clips.out`, `clips.json` (uses `C04-scripts/lib/fk.py`) |
| M3 | Foot roll: toes and heel into the floor, and the FootPos that fixes it | `roll.py`, `roll.out` (uses `legs.py`) |
| M4 | All 62 recipes on 4 bodies: SLIDE, REACH, SINK, FLOAT, SNAP; and with a soft zone | `audit.py`, `audit.out`, `audit_soft.out` (uses `leg_check.py`) |
| M5 | The highest hips for given feet, and the hips formula tested at 420 placements | `reach.py`, `reach.out`, `reach_formula.out` (`--test`) |
| M6 | Ankle wander between keys in recipes without ease words | `between_keys.py`, `between_keys.out` |
| M7 | Star Rail feet on the ball: heel lift, ankle rise, ball speed | `pivot.py`, `pivot.out` |
| M8 | Star Rail knee direction against foot and hips | `knee_dir.py`, `knee_dir.out` |
| M9 | The three examples: `leg_check.py` on 4 to 8 bodies, `lint_recipe.py`, `travel_check.py` | `make_example.py` and the files in `D04-example/` |
