# A01: why 3D movement looks stiff, robotic, floaty or broken, and what fixes it

Research date: 2026-12-23. Every web source below was opened and read on that date unless the source list says otherwise.

## 1. Read this first

1. **The answer:** movement looks wrong for four main reasons: even spacing (robotic), the whole body starting, stopping and freezing together (stiff), fast parts that are too slow or holds with no reason (floaty), and one-frame faults such as pops, sliding feet and snapping knees (broken). Fix the one-frame faults first, then the timing, then the poses.
2. **How sure:** high for the technical faults, because I tested checks for them on 81 real clips. Medium for the timing numbers, because they come from measured clips and not from a developer's rule. Low for the exact ranking, because no study of turn-based anime games was found.
3. **Try this first:** take `templates/slash.json`. Today all 14 turning body parts peak on frame 37, then the whole body is frozen for 25 frames, and the feet are dragged along the floor. Use the repaired version in section 5, which passes the project's own checker, and compare the two in the game camera.

**How to read the marks**

- **verified**: I read the original source, or I ran the test myself (tests are called T1 to T6, see section 7).
- **reported**: somebody else says so. The project's own earlier measurements are in this group, because I read the tables but could not measure those clips again.
- **guess**: my judgement. Test it before you trust it.

## 2. Findings

### 2.1 Words you need

| Word | Meaning |
|---|---|
| Frame | One picture. All counts here are at 60 frames per second, so 1 frame is 1/60 second. The game's `feedback.tres` counts at 30, so its numbers are doubled here. |
| Clip | One saved movement. |
| Key pose (key) | A pose somebody set by hand at one time. The computer fills in the frames between keys. |
| Spacing | How far a part moves from one frame to the next. |
| Ease | Spacing that speeds up or slows down. In a recipe, the ease word shapes the move that **arrives** at that key. (The research brief says recipes have no ease per key. They do now.) |
| Wind-up | The pull-back before the strike. |
| Contact | The frame where the hit lands. |
| Burst | The run of frames where the fastest hand stays above a quarter of its top speed. This is the visible "whoosh". It is measured on a finished clip. |
| Strike | The keyed part of a recipe, from the end of the wind-up hold to contact. A strike keyed at 4 or 5 frames measures as a burst of 5. |
| Settle | The small movement after the strike while the body comes to rest. |
| Hold | Staying in a pose on purpose. |
| Pop | A jump that takes one frame. |
| Foot slide (skating) | A foot that should be planted moves along the floor. |
| Hit stop | Both fighters freeze for a few frames when a hit lands. The game adds this. It is not in the clip. |
| Blend | Mixing the end of one clip into the start of the next. |
| IK (inverse kinematics) | You place the foot, and the computer works out the knee. |
| Quaternion | Four numbers that store a turn. A set of numbers and its negative mean the same turn. |
| Twinning | Left and right arms doing the same thing as in a mirror. |
| In-place clip | A clip where the forward travel was removed, so the game must move the body itself. |

### 2.2 Which causes matter most in this game

A fixed battle camera shows the whole body, often at rest, and the same moves again and again. That makes some faults worse and some harmless. The order is my judgement (**guess**). The reasons in the last column carry their own marks.

| Rank | Cause | Why it is high or low here |
|---|---|---|
| 1 | Pops when clips change, and one-frame glitches | They happen in every turn. The old `stop()` blend bug is fixed in the current code (**verified**, read in `game/battle/combatant_view.gd`), so new pops will mostly come from the clips. |
| 2 | Feet sliding or floating | The feet are always in view. In a study with 24 viewers, foot slide strength had a much bigger effect on scores (0.79) than dropped frames (0.52) (**verified**, S6; walks and hops only). |
| 3 | Everything moves and stops together | In every attack template of the project, most parts peak on one frame: slash 14 of 14, punch 12 of 12, cast 13 of 14, chop 10 of 15 (**verified**, T5). |
| 4 | Strike too slow or too even (robotic, floaty) | The strike is what the player waits for. |
| 5 | Weak wind-up, or no hold after contact | A pose needs time to be read. |
| 6 | Dead or badly looped idle | The idle is on screen longer than any other clip. |
| 7 | Hit reaction starts late or both sides don't freeze together | It breaks the link between the two characters. |
| 8 | Twisted wrists, bodies passing through themselves | Visible in held poses, hidden in fast ones. |
| 9 | Knee snap | Real, but short. It shows most in idle and landing. |
| 10 | Not enough drawings per second | Lowest. Fewer frames is a style, not a cure. See 2.7. |

### 2.3 Timing causes

**Everything happens at once.** The viewer sees a doll or a robot. It happens because every body part has keys at the same times with the same ease words. The usual advice is "hips lead, hand last". Masataka Ishiguro, a former Tekken and Soulcalibur motion director, teaches a chain from ankle to knee to hip and onward (**verified**, S3). Two sets of real clips show a looser pattern:

- 14 free attack clips: from the first part's peak to the last part's peak takes 1 to 12 frames, and 3 to 4 frames is typical (**verified**, T3).
- 26 Star Rail attacks: only 4 follow the full hips-to-hand order, and the typical delay of each part is 0 frames (**reported**, S22).

So do not force a strict order. Spread the peaks over 2 to 4 frames in total, and spread the **settling** more, over 4 to 7 frames (the total comes from T3; the settling numbers are a **guess**). The first-pass advice of 2 to 4 frames for *each* step would add up to 10 to 20 frames, while the widest real clip I measured took 12.

**The strike is too long.** The viewer sees a floaty or slow push. **Key the strike at 4 frames for a basic attack and 5 for a heavy one or a finisher.** Then check that the finished clip has a burst of 3 to 7 frames, 5 being typical. This is the same instruction as in the A03 report, which is the place to look for all timing numbers. The evidence:

- A03 keyed the same slash at different lengths and measured it in Godot. Keys of 4, 5 and 6 frames all gave a burst of 5, keys of 8 gave 7, and keys of 12 gave 9 (**reported**, S23).
- The swing at each hit mark in 59 Star Rail battle strikes: typically 5 frames, and 3 to 12 for the middle half (**reported**, S23).
- The biggest swing anywhere in the clip, 9 Star Rail basic attacks: typically 8, from 3 to 16 (**reported**, S22).
- 14 free, more realistic attack clips: typically 7, from 3 to 10 (**verified**, T3).

The last two are longer because they look at other clips and another moment. Follow the first two, because they measure the hit itself, in this game's style. Section 6 has the details.

**The wind-up is missing or invisible.** The hit comes from nowhere. A big move without preparation looks physically wrong unless it is meant to show special power (**verified**, S3). A wind-up at the very start of a clip can also be hidden by the blend (**verified**, S2). Star Rail basic attacks start their burst at about frame 29 (**reported**, S22). For this game, put contact at frame 24 to 36 in a basic attack, 36 to 54 in a heavy one and 50 to 70 in a finisher (**guess**, taken over from S23).

**The hold is missing or dead.** Eric Williams says to reach the wind-up quickly and hold it, to hold one follow-through pose, and to spend more frames on those poses than on the way back (**verified**, S9). Star Rail basic attacks hold about 19 frames after the settle (**reported**, S22). Use 14 to 20 for a basic attack and 24 to 36 for a heavy one (**guess**, S23).

**The hit has no weight.** Both sides should freeze for the same time, longer for more damage, with a cap (**verified** in a fan translation, S8). The project freezes for 6 frames on a light hit, 12 on a heavy one, 16 on a critical one and 20 on a kill. The file `feedback.tres` says 3, 6, 8 and 10, because the game counts these at 30 frames per second (**verified**, read in `feedback_library.gd`). Keep those, and never add the freeze to the clip as well.

### 2.4 Spacing causes

**Even spacing** gives the robot look. A hand that covers the same distance each frame has no strike in it. In 14 real attacks the hand's top speed is 5.5 to 21 times its usual moving speed, typically 12 (**verified**, T3).

**Too much ease on everything** gives the floaty look. If every key uses `inout`, every part starts and stops softly. Use `out` to arrive at the wind-up, `in` to arrive at contact, `out` for the follow-through, and `inout` only for holds and the way home (**guess**, the same as in S23).

**Curves that swing past the keys.** With `cubic` curves, a hold made of only two equal keys still drifts. My calculation: before an 80 degree strike, the "held" arm swings about 6 degrees the wrong way (**verified**, arithmetic). Use `eased`. Godot 4.8's Makima curve stays flat only with three or more equal keys (**verified**, S17), and the project measured that it swings even further than cubic with two (**reported**, `docs/research/results/29-godot-4-8-whats-new-for-us.md`).

**Floaty jumps.** Real gravity gives fixed air times (**verified**, arithmetic with 9.81 m/s²):

| Height | 0.10 m | 0.25 m | 0.50 m | 1.00 m | 2.00 m |
|---|---|---|---|---|---|
| Frames in the air, up and down | 17 | 27 | 38 | 54 | 77 |

Anime jumps can hang longer, but then the viewer needs a reason. Kuro Games found that low gliding moves looked "floaty, no sense of weight" on a normal character, while visible thrusters made players accept them (**verified**, Chinese transcript, S13).

### 2.5 Pose causes

- **Twinning:** both arms mirror each other. Among the clean clips with both arms moving, only a swimming clip came closer than 10 degrees to a mirror image (**verified**, T1). Offset one arm by 15 degrees or more (**guess**).
- **Weak silhouette:** the arm is hidden in front of the body. Hiroshi Matsuyama of CyberConnect2 says a paused screen should still look like a picture (**verified**, Japanese, S15). In a fixed camera you can check this once per key pose.
- **Timid shapes:** make open poses bold and closed poses small (**verified**, S3).
- **Too correct:** Naruto Storm bends limbs beyond real joints and exaggerates perspective (**verified**, S15). Guilty Gear Xrd scales body parts heavily, with about 500 bones per character (**verified**, S7). Your recipes cannot stretch bones, so use bigger body turns instead of trying to copy this.

### 2.6 Body mechanics causes

- **Only the arm moves.** The strike looks weak because the force has no source. Build "a flow of moving force", not a row of poses (**verified**, S3).
- **Weight outside the feet.** The body looks as if it should fall. This is fine during a strike and wrong in a hold.
- **No hip drop.** The project's slash lowers the hips 0.14 m, which is a good amount for a heavy step (**guess**).
- **Feet dragged instead of stepped.** The project's own guide says to lift the foot 0.05 m while it travels, but the attack templates keep the foot at height 0 (**verified**, T5). The front foot is dragged at up to 3.8 m/s in the slash.

### 2.7 Technical causes

**Pops.** One frame does not fit its neighbours. The cause is a bad key, a hard cut between clips, or IK that switches on or off in one frame. The project now carries the old pose's speed into the new clip and lets it fade (called inertialization, S14), which is a good cure for the cut. For IK, fade the correction in and out over neighbouring frames (**verified**, S12); 6 to 10 frames is a fair start (**guess**).

**Flips.** There are three kinds, and each needs its own fix. ("Gimbal lock" belongs to the first kind: with three plain angles, two axes can line up, and the numbers then leap although the pose hardly changes.)

1. *Angles stored as plain numbers.* Going from +175 to -175 degrees should be a 10 degree turn, but plain numbers sweep 350 degrees (**verified**, T2). Turn the angles into quaternions before you fill in frames.
2. *Opposite signs.* A quaternion and its negative are the same pose. If you blend between them, the halfway pose was wrong by 180 degrees in my test (**verified**, T2). Flip the sign of the second one when the dot product (multiply the four pairs and add them) is below 0. The project's builder already does this.
3. *Blends that change side.* When two poses are nearly 180 degrees apart, a blend can jump from one side to the other (**verified**, S1). Add a key in the middle.

**Foot slide.** Blending, editing and moving a clip to another skeleton all cause it (**verified**, S12). There is one trap. In-place attack clips slide by themselves, because the forward travel was removed. In 14 good free attack clips the planted toe moved 0 to 1.18 m (**verified**, T3). So measure foot slide **in the game, with the travel added**, never in the raw clip.

**Knee snap.** Near full stretch, a tiny change in height needs a big change in the knee (**verified**, S12). In my test one more millimetre turned the knee 1 degree at 99% stretch and 5 degrees at 99.9% (**verified**, T2). The project's leg solver stops at 99.95% (**verified**, read in `pose_lib.gd`), which is inside the danger zone. A soft stop fixes it:

| Leg solver (0.84 m leg, hips rising through full stretch) | Biggest knee turn in one frame | Biggest sudden change of speed |
|---|---|---|
| Hard stop at 99.95% (today) | 9.2° | 9.2° |
| Soft zone of 10 mm | 4.1° | 0.9° |
| **Soft zone of 20 mm** | **2.9°** | **0.4°** |
| Soft zone of 40 mm | 1.7° | 0.2° |

The soft stop, with leg length `L`, wanted distance `d` and zone `s = 0.02 m`: if `d > L - s`, use `L - s + s * (1 - exp(-(d - (L - s)) / s))`. For a leg of another size, use 2.4% of its length for `s`. The cost is that a fully straight leg becomes up to 7 mm shorter (**verified**, T2). Daniel Holden's simple solver also keeps a small gap, 0.01 in his code, so the leg never looks fully stretched. He adds that the bend direction must come from the knee's facing, or small pops appear (**verified**, S19).

**Wrist twist.** With the usual skin method, a wrist turned 90 degrees on one joint shrinks to 71% of its thickness, and at 180 degrees to nothing. The method is old and known to have serious drawbacks, but most developers still used it when the study was written (**verified**, S20). Sharing the turn over three joints keeps 97% and 87% (**verified**, T2, arithmetic). Godot 4.8 has `BoneTwistDisperser3D` for this, and its page warns that it flips above 180 degrees (**verified**, S18).

**Loop seam.** The first and last frame need the same pose **and** a similar speed (**verified**, S5). The project's checker tests only the pose.

**Dropped or repeated frames.** Arc System Works first made Xrd's moves at a full 60 frames and then removed frames. It only looked like 3D graphics that dropped frames, so they built each pose by hand and changed the mesh for every key (**verified**, S7 and S10). Do not remove frames to look like anime.

**Import settings.** Two current settings can soften or bend clips:

- `tools/anim/import_clip.gd` still saves at 30 frames per second unless `--fps` is given (**verified**, read in the code). A 5-frame burst then has only 2 or 3 poses.
- `motion_smoothing.tres` sets the curve type to 2, which is cubic. The Godot 4.8 manual advises linear for complex imported 3D movement (**verified**, S17). Test linear at 60 frames per second.

### 2.8 The remaining causes

These are weaker, rarer, or fixed by one simple step. The numbers in this table are **guesses** unless marked.

| Group | What the viewer sees | Why it happens | Fix with numbers | Can a script see it? |
|---|---|---|---|---|
| Timing | Strike stops as if it hit a wall | No follow-through | For a swing, carry the arm on by half to three quarters of the strike's angle in 5 to 8 frames (heavy: 8 to 12). For a stab, 5° to 15° | Yes: speed falls to 0 within 3 frames and there is no hit stop |
| Timing | Snaps back to standing | Return too short | 24 to 30 frames for a basic attack, 36 to 45 for a heavy one, hips first | Yes: return length |
| Timing | Every attack feels the same | Same rhythm for all three attacks | Change wind-up length by 10 frames or more between them | Yes: compare contact frames |
| Spacing | Hand moves along a ruler line | Position keys only at the ends | Turn shoulder and elbow, or add a middle key 5 cm or more off the line | Yes: path less than 2 cm from a straight line over 30 cm |
| Spacing | Jelly wobble | Several swings past the target | One overshoot at most; ease `over` passes the target by 10% (**verified**, read in `pose_lib.gd`) | Yes: more than 2 changes of direction after contact |
| Spacing | Limb teleports | Large step with no wind-up or trail | Put steps over 0.3 m only inside the burst, with a weapon trail | Yes: hand step outside the burst |
| Poses | Empty stare | Head follows the chest and never looks at the target | Turn neck and head back towards the target, as the slash does | Yes: angle from head to target over 30° at contact |
| Poses | Claw or flat hands | Fingers never keyed | Fist 1.0 on a weapon, relaxed 0.25 to 0.3 | Yes: curl never changes |
| Mechanics | Landing without weight | Hips do not sink | Drop the hips 5 to 15 cm in 3 to 6 frames, rise in 10 to 20 | Yes: hip height after foot contact |
| Mechanics | Hair and cloth move like wood | No delay after the body | Spring bones, or a delay of 3 to 6 frames | Partly |
| Technical | Arm goes through the chest or skirt | Model has other body sizes than the clip's first owner | Move the arm out by 5° to 10° in `fixes.json` | Yes: depth over 0.02 m (project limit, **verified**) |
| Technical | Straight knees, or a crouch that was not in the clip | Leg length differs after moving the clip to a new model | Scale hip height by the leg length ratio | Yes: stretch over 98% while standing |
| Technical | Trembling hair or hands | Two helpers move the same bone, or physics starts in one frame | One helper per bone; let physics settle before the character is shown | Yes: shaking check |
| Technical | Body jumps when the clip ends | Clip ends away from the start point | End with the hips within 0.1 m of the start. All 30 measured Star Rail attacks do (**reported**, S22) | Yes: `motion_limits.tres` has this |

### 2.9 What a script can find from bone data

I planted faults in 42 clean clips and counted how often each check noticed. The limits came from a different set of 39 clips (**verified**, T1). Some groups are small: the attack limits came from only 3 clips and were tested on 13.

| Fault | Check and limit | Found | False alarms |
|---|---|---|---|
| Pop, big | Any body part turns more than 41° in one frame | 100% at 60°, but only 8% at 30° | 3 of 42 clips |
| Pop, small | One step is 7.5 times bigger than the steps 3 frames before and after, and above 8° | 70% at 30°, 90% at 60°, 48% at 15° | 1 of 42 |
| Limb spins the long way | In 12 frames the total turning is 200° more than the real change | 98 to 100% if the spin takes 4 to 12 frames, 14% if it takes 20 | 1 of 42 |
| Foot slide in standing clips | Planted toe moves more than 0.04 m while faster than 0.2 m/s | 100% from 0.3 m/s, 0% at 0.1 m/s | 0 of 17 |
| Foot floats or sinks | Lowest toe differs more than 0.01 m from its normal rest height | 100% from 0.01 m | 0 of 17 |
| Shaking | More than 10% of frames turn back against the frame before | 90% at 0.2°, 100% from 0.5° | 6 of 42, fast tumbling moves |
| Repeated frames | Whole body turns less than 0.02° between two frames while it is moving | 90 to 93% | 0 of 42 |
| Strike far too long | Burst over 10 frames (a finished clip should have 3 to 7) | 85% at 1.5 times slower, 92% at 2 times | 2 of 13 |
| Even spacing | Top hand speed under 8 times the usual speed | 85 to 92% when 4 poses are joined evenly | 2 of 13 |
| Twinning | Moving arms within 10° of a mirror | 71% | 0 of 42 |
| Loop seam, pose | Any part differs more than 0.43° | 100% from 1° | 2 of 8; at 1.5° none |
| Loop seam, speed, quiet idles only | Turning speed differs more than 0.15° per frame | Found 5° arm swings with a corner in all 14 quiet idles | 0 of 14 |
| Weight outside the feet | Rough body centre outside the feet | 47% at a 15° lean, 76% at 20° | 0 of 17 |
| All parts peak together | Every part peaks on the same frame | **0 to 31%, not useful on finished clips.** Read the recipe's keys instead | 0 of 13 |

Three lessons:

- **Use two pop checks together.** Star Rail arms really do turn up to 80° (upper arm) and 108° (forearm) in one frame (**reported**, S22). A single limit high enough for them misses a 60° glitch.
- **Zero foot slide is the wrong goal.** NVIDIA's example numbers show real captured movement with 12 to 14% of contact frames above 0.2 m/s (**verified**, S4). The project's limit of 2.0 m/s is 10 times looser than that speed.
- **A script cannot judge** appeal, silhouette, weight or whether a move is exciting. The 2025 study also says that existing automatic scores cannot replace viewers (**verified**, S6). In the project's own test an AI video judge found only 1 of 6 planted faults (**reported**, `tools/motion_test/results.md`).

## 3. Rules table

Frames are at 60 per second. "Attacks" means all three attacks. Paths are in the game repository, except `recipe_timing.py`, which is one of my test scripts (section 7).

| # | Rule (do this) | Numbers | Which moves | How to check it | Source | Mark |
|---|---|---|---|---|---|---|
| 1 | Remove every jump that does not fit its neighbours | Warn if one step is over 8° and 7.5 times the steps 3 frames before and after | All | Script | T1 | verified |
| 2 | Keep one-frame turns inside what real clips do | Upper arm 80°, forearm 108°, hand 175° at most | Attacks | Script: `lint_recipe.py` | S22 | reported |
| 3 | Make the strike short | Key it at 4 frames (basic) or 5 (heavy, finisher). Measured burst 3 to 7; look again at 8 or more; `lint_recipe.py` warns at 12 and rejects at 16 | Attacks | Script: burst length | S23, T3, S22 | reported; numbers are a guess with strong support |
| 4 | Make the strike much faster than the rest | Top hand speed about 8 times the usual speed or more (real clips: 5.5 to 21) | Attacks | Script | T3 | verified |
| 5 | Keep the top hand speed believable | 21 to 36 m/s, which is 0.35 to 0.60 m in one frame; look again above 0.70 m (42 m/s). The fastest free clip here: 46 m/s | Weapon attacks | Script | T3, S23 | guess, close to real clips |
| 6 | Give the wind-up time | Contact at frame 24 to 36 (basic), 36 to 54 (heavy), 50 to 70 (finisher) | Attacks | Script: time of the contact key | S23, S22 | guess |
| 7 | Pull back against the strike direction first | At least 15° in the upper body | Attacks | Script: `lint_recipe.py` | S3 for the idea; number from the linter | verified idea, guess number |
| 8 | Reach the wind-up fast, then hold it | Basic: reach by frame 14 to 20, hold 4 to 8. Heavy: reach by 20 to 30, hold 10 to 18 | Basic, heavy | Eye, on a strip of frames | S9 for the idea, S23 for the numbers | verified idea, guess numbers |
| 9 | Do not put the wind-up inside the blend | Main wind-up pose after the blend ends, so after frame 7 | Attacks | Script: compare key time with blend time | S2; blend 0.10 to 0.12 s from `motion_smoothing.tres` | verified idea, calculated number |
| 10 | Spread the peaks a little, not a lot | Hips and feet 2 frames before the arm, back and chest 1 frame before. 2 to 4 frames in total; 12 at most | Attacks | Script on the recipe keys | T3, S23 | verified total; guess for the exact 2 and 1 |
| 11 | Let parts come to rest at different times | Hips first, hand 4 to 7 frames later | Attacks, hits | Script on the recipe keys | none found | guess |
| 12 | Use the right ease word for each key | Wind-up `out`, wait `inout`, contact `in`, follow-through `out`, end of hold `inout`, home `inout` | Attacks | Script: read ease words | recipe format | guess |
| 13 | Hold the pose after contact | 14 to 20 frames (basic), 24 to 36 (heavy), 36 to 60 (finisher) | Attacks | Script: hold length | S23, S22, S9 | guess; Star Rail basic attacks hold about 19 |
| 14 | Let a long hold drift a tiny bit | 1° to 2° over the hold, `inout` ease, if longer than 12 frames | Attacks, stagger | Script: no whole-body freeze over 12 frames | S8 supports slow creep; S9 says it is not needed | guess, disputed |
| 15 | Start the hit reaction at once | Burst starts on frame 0 | Light and heavy hit | Script | S22 | reported |
| 16 | Freeze attacker and target for the same time, in the game and not in the clip | 6 light, 12 heavy, 16 critical, 20 kill (3, 6, 8 and 10 in the file, which counts at 30) | Hits | Eye, frame by frame | S8 for the idea; numbers in `feedback.tres` | verified idea; numbers are the project's choice |
| 17 | Let the target finish its flinch during the freeze | 4 frames from first flinch to full hurt pose. Every freeze in this game is long enough (6 or more) | Hits | Eye | S8 | verified (fan translation) |
| 18 | Shake the target sideways, never up and down, while standing | Starts big and shrinks to 0 by the end of the freeze | Hits | Eye | S8 | verified (fan translation) |
| 19 | Lift a foot that travels | 0.03 to 0.05 m at the middle of the step | Attacks, entrance, stagger | Script: `recipe_timing.py` | T5, `symptoms.md` | guess number |
| 20 | Keep a planted foot still, measured in the game | Under 0.04 m of slide in one plant; speed under 0.2 m/s | All standing moments | Script with the travel added | T1, S4 | verified |
| 21 | Keep planted feet on the floor | Within 0.01 m of the normal toe height | All | Script | T1 | verified |
| 22 | Add game travel only while the clip is moving | No travel while both feet are planted | Attacks, entrance | Script: body speed against foot contact | S2 | verified |
| 23 | Slow the leg near full stretch | Soft zone 0.02 m | All, above all idle and landing | Script: knee change over 5° in one frame above 98.5% stretch (guess limit) | T2, S12 | verified |
| 24 | Keep a small bend in standing knees | Leg at most 98% stretched, about 23° of bend | Idle, holds | Script | T2 | verified geometry, guess limit |
| 25 | Match pose at the loop | Within 1° and 0.01 m | Idle, stun loop | Script: `qa_library.gd` | S5, T1 | verified |
| 26 | Match speed at the loop | Within 0.15° per frame for a quiet idle | Idle, stun loop | Script (missing today) | S5, T4 | verified |
| 27 | Fix a loop near its ends only | Short fade at the ends, never across the whole clip | Idle, stun loop | Eye | S5 | verified |
| 28 | Break the mirror | Arms at least 15° apart from a mirror pose | Idle, victory, cast | Script flags under 10° | T1 | verified limit, guess target |
| 29 | Match quaternion signs before blending | Dot product 0 or more | All | Script | T2, S1 | verified |
| 30 | Add a middle key to very big turns | When two keys are more than 120° apart | Spins, big slashes | Script: angle between keys | S1 for the danger | guess number |
| 31 | Share wrist twist over the forearm | Look when twist is over 60° (13% thinner on one joint) | Attacks, victory | Script, then eye | T2, S18 | verified |
| 32 | Use the clip's own frame rate | `--fps 60` for 60-frame clips | All imports | Script: compare frame counts | `import_clip.gd` | verified |
| 33 | Leave enough frames to blend out | At least as many frames as the blend is long | All | Script | S2 | verified |
| 34 | Do not remove frames to look like anime | 0 repeated frames while moving | All | Script | S7, S10, T1 | verified |
| 35 | Keep weight over the feet while still | Rough body centre inside the feet | Idle, holds, stagger | Script is weak; use the eye | T1 | verified, weak check |
| 36 | Read each key pose as a black shape from the battle camera | Weapon and both arms visible in wind-up, contact and hold | All | Eye | S15 for the idea | verified idea |
| 37 | Prefer a real clip over a recipe when one fits | None | All | None | S11, S13 show that studios rework captured clips by hand | guess |

## 4. Symptoms table

Work from the top. Fix the first thing that matches, then look again.

| What looks wrong | Likely cause | Fix |
|---|---|---|
| Body part jumps for one frame | Bad key, or wrong sign in a quaternion | Compare the frame with its neighbours. Delete the key, or match the signs (rules 1, 29) |
| Limb spins the wrong way | Angles filled in as plain numbers, or two keys nearly 180° apart | Fill in with quaternions. Add a middle key (rule 30) |
| Jump when one clip follows another | No blend, or the old clip ran out | Blend 6 to 7 frames into an attack. Keep that many frames left in the old clip (rule 33) |
| Feet skate during the dash | In-place clip plus even movement by the game | Move the body only while the feet are in the air or pushing (rule 22) |
| Feet skate while standing | Foot keys differ between two poses | Copy the same foot numbers into every key where it stays down (rule 20) |
| Foot drags in a step | Height stays 0 while the foot travels | Add a middle key 0.03 to 0.05 m high (rule 19) |
| Knee snaps straight | Leg reaches full length | Soft zone of 0.02 m, or lower the hips by 0.02 m (rules 23, 24) |
| Floating or sunk feet | Different leg length after moving a clip to another model | Move the hips up or down until the toe rests at its normal height (rule 21) |
| Robot: constant speed | Linear movement, no ease words | Shorten the strike gap and add `in` and `out` (rules 3, 4, 12) |
| Doll: all parts stop together | All parts have keys at the same times | Hips and feet 2 frames early, chest 1 frame early; spread the settle more (rules 10, 11) |
| Mannequin: the picture seems paused | Whole body holds identical keys | Add 1° to 2° of drift, or shorten the hold (rule 14) |
| Floaty strike | Burst too long, soft ease into contact | Key the strike at 4 or 5 frames, `in` at contact (rules 3, 12) |
| Floaty jump | Air time too long for the height | Use the table in 2.4, or show a cause such as magic or thrusters |
| Slow drift in what should be a hold | `cubic` curve with two equal keys | Use `eased` (2.4) |
| Hit comes from nowhere | No wind-up, or it is hidden in the blend | Rules 6 to 9 |
| Hit has no impact | No freeze, late flinch, or no hold after contact | Rules 13, 15, 16, 17 |
| Snappy in the preview, sluggish in battle | Freeze is in the clip and the game adds its own | Delete the repeated contact key (rule 16) |
| A number feels half or double what was asked | 30 and 60 frames mixed up | Recipes use seconds. `feedback.tres` and the battle sheets count at 30 |
| Freeze looks like a computer hang | Target does not shake or flinch | Rules 17, 18 |
| Arm swings but the body is dead | Only arm channels have keys | Turn hips and spine too. In the slash the hips turn 42° in all |
| Weak pose | Arm in front of the chest, mirrored arms | Rules 28, 36 |
| Looks about to fall during a hold | Weight outside the feet | Shift the hips over the feet (rule 35) |
| Idle hitches once per loop | Pose or speed differs at the seam | Rules 25 to 27 |
| Buzzing or trembling | Noise in captured movement, or two helpers fighting | Smooth that bone, or switch one helper off, then run the shaking check |
| Pinched wrist | All twist on one joint | Rule 31 |
| Mushy move after import | Saved at 30 frames, or too much smoothing | Rule 32, then compare the burst length before and after |
| Stutter that nobody planned | Repeated frames | Rule 34 |
| Smooth but "too 3D" | Perfect perspective and stiff shapes | Bigger poses, longer holds, faster strikes. Do not remove frames |

## 5. Worked example: repairing the project's slash

### 5.1 What is wrong today

I measured `.claude/skills/animate-moves/templates/slash.json` from its keys (**verified**, T5). The hand speed is an estimate on a stand-in arm of 0.6 m.

| Measure | Template today | Repaired version | Why it matters |
|---|---|---|---|
| Body parts that peak on the same frame | 14 of 14, frame 37 | 6 of 14; the strike is spread over frames 30 to 33 | Less like a doll |
| Longest whole-body freeze | 25 frames (44 to 69) | 5 frames, all after it is back home | No paused picture |
| Burst | 3 frames | 5 frames | Star Rail hits: typically 5 (S23) |
| Top hand speed | about 60 m/s | about 44 m/s | These estimates run about 20% high, see below |
| Left foot dragged on the floor | 0.45 m, up to 3.8 m/s | 0.09 m, up to 1.0 m/s | Steps instead of skating |
| Right foot dragged | 0.33 m | 0.05 m | The same |
| `lint_recipe.py --moment basic` (T6) | 1 warning (wrist 80°) | 0 warnings | Wrist now 60° |

**How far to trust these numbers.** I did not build or watch this slash in Godot. My script works from the recipe's keys alone. As a check, I ran it on two of A03's slashes and the template, which A03 did measure in Godot (**reported**, S23). The burst length was the same in all three (3, 5 and 5 frames). My hand speeds were 17 to 23% too high: 60 against 51, 43 against 36, and 39 against 32 m/s. So expect about 36 m/s for this slash in Godot (**guess**). Whether it *looks* better still needs your eye.

**How this fits with A03.** The strike, wind-up, hold and return follow A03's frame ranges for its "Light" attack, which means this project's basic attack. This version adds two things that A03's recipes do not have: the feet step instead of sliding, and the parts come to rest at different times after the strike (A03 does that only on the way home). A03's own recipes still drag the front foot 0.45 m, at up to 4.4 m/s in the light one (**verified**, T5). To make a heavy version, take the frames from A03's heavy column and keep the foot steps and offsets from here.

### 5.2 The key poses

| Pose | Frames (hips to hand) | What the body does | Key values |
|---|---|---|---|
| Stand | 0 | Relaxed stance | |
| Step out | right foot 0 to 9, left foot 9 to 18 | One foot at a time, so the body never hops | Foot height 0.03 m in the middle of each step |
| Wind-up reached | hips 18, chest 19, arms and head 20 | Body turns away, elbow bent, blade back | Hips -22°, forearm -65°, hips 0.06 m down |
| Wind-up held | until hips 26, chest 27, arms and head 28 | Almost still; hips leave first | The same values, 1° to 4° deeper |
| Front foot lands | 30 (lifts at 24) | Foot is down 2 frames before the hit | Foot 0.20 m forward |
| **Contact** | hips 30, chest 31, striking arm **32**, other arm 33 | Arm nearly straight, body turning through | Hips +6°, forearm -6°, wrist 45° |
| Follow-through | hips 37, chest 38, upper arm 40, forearm 42, hand 44 | Each part comes to rest later than the one before | Hips +20°, upper arm 108° across, wrist 60° |
| Hold with drift | until hips 54, upper arm 57, hand 59 | 1° to 2° more in the same direction | `inout` ease |
| Step back | left foot 56 to 70, right foot 70 to 84 | One foot at a time | Foot height 0.04 m |
| Stand again | hips 80, upper arm 83, hand 85 | Same order as before | End of clip: frame 90 |

The game freezes the picture for 6 more frames at contact on a light hit. On screen the move then lasts 96 frames (1.6 s).

### 5.3 The same steps for any move

1. Choose the frames for wind-up, wait, contact, follow-through, hold and home from A03's table 3a. Divide by 60 to get seconds.
2. Put the striking arm's contact key on the contact frame. End the wait 4 frames earlier (basic) or 5 (heavy, finisher).
3. Move the wind-up, wait and contact keys of the hips and feet 2 frames earlier, and those of the back and chest 1 frame earlier. The free arm may land 1 frame later.
4. Give the follow-through keys different times. For a basic attack: hips +5 frames after the arm's contact, chest +6, upper arm +8, forearm +10, hand +12.
5. Repeat the follow-through pose at the end of the hold with 1° to 2° added.
6. End every key with its ease word: `out`, `inout`, `in`, `out`, `inout`, `inout`.
7. Lift every foot that changes place, one foot at a time. Land the front foot before contact.
8. Return the hips first and the hand 4 to 5 frames later, over 24 to 30 frames for a basic attack.
9. Run `lint_recipe.py`, then `recipe_timing.py` (from my test scripts), then build it, run `measure_clips.gd` and look at it in the battle camera.

### 5.4 The recipe

Save it as `slash_staggered.json` to try it.

```json
{"name": "slash_staggered", "length": 1.5, "loop": false, "hold_end": false, "interp": "eased", "side": "right", "base": "stance_relaxed",
  "keys": {
    "Hips_pos": [[0.3, -0.02, -0.06, -0.08, "out"], [0.4333, -0.02, -0.07, -0.09, "inout"], [0.5, 0, -0.11, 0.12, "in"], [0.6167, 0.02, -0.14, 0.15, "out"], [0.9, 0.02, -0.148, 0.16, "inout"], [1.3333, 0, -0.012, 0, "inout"]],
    "Hips": [[0.3, 0, -22, 0, "out"], [0.4333, 0, -23, 0, "inout"], [0.5, 4, 6, 0, "in"], [0.6167, 5, 20, 0, "out"], [0.9, 5, 21.5, 0, "inout"], [1.3333, 0, 0, 0, "inout"]],
    "Spine": [[0.3167, -2.1, -9.1, 0, "out"], [0.45, -2.4, -10.5, 0, "inout"], [0.5167, 3.5, 4.2, 0, "in"], [0.6167, 4.9, 10.5, 0, "out"], [0.9167, 5.9, 11.5, 0, "inout"], [1.35, 2, 0, 0, "inout"]],
    "Chest": [[0.3167, -2.1, -9.1, 0, "out"], [0.45, -2.4, -10.5, 0, "inout"], [0.5167, 3.5, 4.2, 0, "in"], [0.6333, 4.9, 10.5, 0, "out"], [0.9167, 5.9, 11.5, 0, "inout"], [1.35, 1, 0, 0, "inout"]],
    "UpperChest": [[0.3167, -1.8, -7.8, 0, "out"], [0.45, -2.1, -9, 0, "inout"], [0.5167, 3, 3.6, 0, "in"], [0.6333, 4.2, 9, 0, "out"], [0.9167, 4.7, 10, 0, "inout"], [1.35, 0, 0, 0, "inout"]],
    "Neck": [[0.3333, 0, 22, 0, "out"], [0.4667, 0, 25, 0, "inout"], [0.5333, -2, -8, 0, "in"], [0.65, 0, -22, 0, "out"], [0.9333, 0, -23, 0, "inout"], [1.3833, -2, 0, 0, "inout"]],
    "Head": [[0.3333, 0, 22, 0, "out"], [0.4667, 0, 25, 0, "inout"], [0.5333, -2, -8, 0, "in"], [0.65, 0, -22, 0, "out"], [0.9333, -1, -23, 0, "inout"], [1.4, -1, 0, 0, "inout"]],
    "L_UpperArm": [[0.3333, -42, 0, -48, "out"], [0.4667, -42, 0, -48, "inout"], [0.55, 5, 0, -44, "in"], [0.6833, 18, 0, -40, "out"], [0.95, 20, 0, -39, "inout"], [1.3833, -4, 0, -54, "inout"]],
    "L_LowerArm": [[0.3333, -38, 0, 0, "out"], [0.4667, -38, 0, 0, "inout"], [0.55, -32, 0, 0, "in"], [0.6833, -32, 0, 0, "out"], [0.95, -34, 0, 0, "inout"], [1.3833, -16, 0, 0, "inout"]],
    "L_curl": [[0.3333, 0.3, "out"], [0.4667, 0.3, "inout"], [0.55, 0.3, "in"], [0.6833, 0.3, "out"], [0.95, 0.3, "inout"], [1.3833, 0.25, "inout"]],
    "R_Shoulder": [[0.3333, 0, 0, -10, "out"], [0.4667, 0, 0, -10, "inout"], [0.5333, 0, 14, 0, "in"], [0.6667, 0, 14, 0, "out"], [0.95, 0, 14, 0, "inout"], [1.3833, 0, 0, 5, "inout"]],
    "R_UpperArm": [[0.3333, -22, 0, -70, "out"], [0.4667, -25, 0, -74, "inout"], [0.5333, -22, 74, 0, "in"], [0.6667, 34, 108, 0, "out"], [0.95, 36, 110, 0, "inout"], [1.3833, -4, 0, 54, "inout"]],
    "R_LowerArm": [[0.3333, -65, 0, 0, "out"], [0.4667, -65, 0, 0, "inout"], [0.5333, -6, 0, 0, "in"], [0.7, -14, 0, 0, "out"], [0.9667, -16, 0, 0, "inout"], [1.4, -16, 0, 0, "inout"]],
    "R_Hand": [[0.3333, -20, 0, 0, "out"], [0.4667, -20, 0, 0, "inout"], [0.5333, 0, 0, 45, "in"], [0.7333, 0, 0, 60, "out"], [0.9833, -2, 0, 60, "inout"], [1.4167, 0, 0, 0, "inout"]],
    "R_curl": [[0.3333, 1.0, "out"], [0.4667, 1.0, "inout"], [0.5333, 1.0, "in"], [0.6667, 1.0, "out"], [0.95, 1.0, "inout"], [1.3833, 0.25, "inout"]],
    "R_FootPos": [[0.075, -0.02, 0.03, -0.08, "inout"], [0.15, -0.04, 0, -0.16, "inout"], [1.1667, -0.04, 0, -0.16, "inout"], [1.2833, -0.02, 0.04, -0.08, "inout"], [1.4, 0, 0, 0, "inout"]],
    "L_FootPos": [[0.15, 0, 0, 0, "inout"], [0.225, 0.03, 0.03, 0.04, "inout"], [0.3, 0.06, 0, 0.08, "inout"], [0.4, 0.06, 0, 0.08, "inout"], [0.45, 0.08, 0.03, 0.14, "inout"], [0.5, 0.1, 0, 0.2, "inout"], [0.9333, 0.1, 0, 0.2, "inout"], [1.05, 0.05, 0.04, 0.1, "inout"], [1.1667, 0, 0, 0, "inout"]],
    "R_Foot": [[0.15, 0, -30, 0, "inout"], [0.4333, 0, -30, 0, "inout"], [0.5, 0, -25, 0, "in"], [1.1667, 0, -25, 0, "inout"], [1.4, 0, 0, 0, "inout"]],
    "L_Foot": [[0.3, 0, -5, 0, "inout"], [0.4, 0, -5, 0, "inout"], [0.5, 0, 0, 0, "inout"]]}}
```

## 6. What is unknown or disputed

**Disputed**

- **Hips first, hand last.** Ishiguro teaches the chain (S3). Measured Star Rail clips show no steady order (S22), and free clips spread over 1 to 12 frames (T3). Treat it as a tool for heavy moves, not a law.
- **Burst of 5, or 7 to 8?** A03 found 5 frames in Star Rail hits. The project's own table says 8 for basic attacks, and my free clips say 7. They are not the same thing. A03 took the swing nearest each hit mark, in basic attacks, skills and enemy moves, measured from the hips. The project's table took the biggest swing anywhere in the clip. In A03's data the nine swings in plain basic attacks (`Ani_Skill01`) run from 4 to 14 frames, with 5 in the middle (**verified**, counted in its output). So 7 to 10 is not broken, but it is not the target. Use 4 or 5 keyed frames.
- **Should a hold drift?** Williams says motion is not needed once the pose is reached (S9). Matsuyama praises the anime pause, or "ma", where you move what should move and rest the rest (S15). Sakurai keeps the attacker creeping very slowly during hit stop (S8). My choice is a tiny drift for holds over 12 frames, because a fixed camera makes a dead body easy to notice (**guess**). Star Rail's own idles and victories are nearly still (S22), so do not overdo it.
- **Hit stop length.** Smash Ultimate freezes about 15 frames for a 15% hit (**reported**, S16). That lies between this project's heavy hit (12) and critical hit (16), so the project's numbers are in a normal range. Sakurai also says Tekken and Virtua Fighter use little and that it may not suit 3D fighters (S8). No source gives numbers for turn-based games.
- **Captured movement.** The Zenless Zone Zero team says most fights are made by hand because captured movement lacks force (S11). Kuro Games uses capture but reworked a first try that looked like zombies (S13).
- **Does a smooth picture hurt?** Xrd removed the frames between keys on purpose, but said that alone is not enough (S7).

**Not found**

- How the Star Rail or Genshin teams animate battle moves. I found no talk or document from HoYoverse on this.
- A viewer study on anime attacks. The study used here covers walks and hops by realistic bodies.
- An accepted pass or fail limit for jerkiness, for whole-body balance, or for how close two peaks may be.
- The original page for the soft leg formula. The site was down, so the formula rests on my own test.

**Not checked**

- Web search was switched off for this account, so I opened known pages directly. Good sources may be missing, above all Japanese slides behind a login (CEDiL) and conference videos.
- One page stopped at a check for humans, and I left it. That was the paper by Reitsma and Pollard on how viewers notice errors in jumps. It may give better numbers for floaty jumps.
- I built nothing in Godot. That needs a downloaded program, and I did not have the owner's okay to run one. No viewer judged the clips. The found rates are for planted faults on free clips, so real faults will be harder.
- My Star Rail numbers come from the project's own table. The free clips are more realistic than anime moves.

**Corrections to `first-pass/jank-and-fixes.md`**

| It says | Change to |
|---|---|
| Offset each step of the chain by 2 to 4 frames | 2 to 4 frames in total for the peaks, more for the settle |
| Strike in 2 to 5 frames | Close. Key 4 frames for a basic attack and 5 for a heavy one. Below 3 the hand jumps too far in one frame (S23) |
| Hit stop of 3 to 10 frames | Those are counted at 30. At 60 they are 6 to 20 |
| Fastest speed under 3 times average is a fault | Under 8 times the usual moving speed is worth a look |
| Flag toes over 0.2 m/s | Right speed, but measure in the game with travel, and accept some slide |
| Soft leg stop: equation not found | Use the formula in 2.7 with 0.02 m |
| Nothing found on how Naruto Storm is animated | Matsuyama describes it: hand-finished, bent beyond real joints, big perspective, planned pauses (S15) |

The linter only prints a note when all parts share the same key times. Keep that check and consider making it a warning: finished clips do not reveal this fault (T1).

**Work worth doing next, in this order**

1. Add foot lifts and staggered keys to all attack templates. Punch, chop and cast share the same-frame peaks and the dragged feet, and punch also freezes for 20 frames (T5).
2. Add three missing checks to the project's tools: small pops against neighbours, speed at the loop seam, and whole-body freezes over 12 frames.
3. Add the 0.02 m soft zone to the leg solver.
4. Compare cubic with linear, and 30 with 60 frames, on one Star Rail basic attack.

## 7. Sources

All opened on 2026-12-23. "Read" means I read the page itself.

**Developers and animators**

- **S1** Daniel Holden, "Dead Blending", 2023. Read. https://theorangeduck.com/page/dead-blending
- **S2** JC Delannoy, "Common Mistakes in Game Animation", 2016. Read. https://www.gamedeveloper.com/programming/common-mistakes-in-game-animation
- **S3** 4Gamer report on Masataka Ishiguro's talk at CEDEC 2025, Japanese. Read; the slides were not. https://www.4gamer.net/games/991/G999104/20250728051/
- **S5** Daniel Holden, "Creating Looping Animations from Motion Capture", 2022. Read. https://theorangeduck.com/page/creating-looping-animations-motion-capture
- **S7** Junya C. Motomura (Arc System Works), Guilty Gear Xrd slides with notes, GDC 2015. Read pages 26 to 29. https://media.gdcvault.com/gdc2015/presentations/Motomura_Junya_GuiltyGearXrd.pdf
- **S8** Masahiro Sakurai, column on hit stop, fan translation by Source Gaming, 2015. Read. https://sourcegaming.info/2015/11/11/thoughts-on-hitstop-sakurais-famitsu-column-vol-490-1/
- **S9** Eric Williams, "Attack Animations Part 1". Read. https://www.derekdaniels.com/attack-animations-part-1
- **S10** Zenji Nishikawa, 4Gamer, on Guilty Gear Xrd, 2014, Japanese. Read. https://www.4gamer.net/games/216/G021678/20140714079/
- **S11** Interview with the Zenless Zone Zero animation team, Game*Spark, 2024, Japanese. Read. https://www.gamespark.jp/article/2024/12/11/147674.html
- **S13** Kuro Games talk on Wuthering Waves, written down on TapTap, 2026, Chinese. Read. https://www.taptap.cn/moment/813736610259534358
- **S15** 4Gamer report with Hiroshi Matsuyama (CyberConnect2) on Naruto Storm, 2010, Japanese. Read. https://www.4gamer.net/games/074/G007477/20100215011/
- **S19** Daniel Holden, "Simple Two Joint IK", 2017. Read. https://theorangeduck.com/page/simple-two-joint
- **S21** Nicolas Kraj, "Anatomy of an Attack". Read; background for the phases of an attack, no rule rests on it alone. https://gdkeys.com/keys-to-combat-design-1-anatomy-of-an-attack/

**Research**

- **S4** NVIDIA, Kimodo benchmark metrics. Read; the numbers are examples in its manual. https://research.nvidia.com/labs/sil/projects/kimodo/docs/benchmark/metrics.html
- **S6** Rekik and others, "Quality assessment of 3D human animation", 2025. Read except section VI. https://arxiv.org/html/2505.23301v1
- **S12** Kovar, Schreiner, Gleicher, "Footskate Cleanup for Motion Capture Editing", 2002. Read the project page, not the paper. https://research.cs.wisc.edu/graphics/Gallery/kovar.vol/Cleanup/
- **S20** Kavan and others, "Geometric Skinning with Approximate Dual Quaternion Blending", 2008. Read the page with the summary: the usual skin method has serious drawbacks and is still the most used. https://users.cs.utah.edu/~ladislav/kavan08geometric/kavan08geometric.html

**Manuals and community pages**

- **S14** David Bollo, "Inertialization", GDC 2018. Read only the overview page. https://www.gdcvault.com/play/1025165/Inertialization-High-Performance-Animation-Transitions
- **S16** SmashWiki, "Hitlag". Read; community page. https://www.ssbwiki.com/Hitlag
- **S17** Godot 4.8 manual, `Animation`. Read. https://docs.godotengine.org/en/stable/classes/class_animation.html
- **S18** Godot 4.8 manual, `BoneTwistDisperser3D`. Read the description. https://docs.godotengine.org/en/stable/classes/class_bonetwistdisperser3d.html

**This project**

- **S22** `docs/research/animation/first-pass/our-clips-measured.md`: 185 Star Rail clips measured by the project.
- **S23** `docs/research/animation/results/A03-timing-and-spacing.md`: the sister report on timing, with its data. It built its slashes in Godot 4.8. I read the report, its script and its output, and did not repeat its Godot tests.
- Also read in the repository: `first-pass/jank-and-fixes.md`, `first-pass/timing-and-speed.md`, `tools/anim/lint_recipe.py`, `pose_lib.gd`, `qa_library.gd`, `import_clip.gd`, `motion_smoothing.tres`, `motion_limits.tres`, `feedback.tres`, `feedback_library.gd`, and the templates. The brief: https://github.com/Mustafa-Abdelaal/gameboy/blob/main/docs/research/animation/README.md

**My tests, run on 2026-12-23**

The clips are the two free Quaternius Universal Animation Libraries already in the repository (CC0). Scripts and full output are in the shared folder `research/A01 stiff and janky/`.

- **T1** `fault_test.py`: faults planted in clean clips. Limits from library 1 (39 clips), counts from library 2 (42 clips).
- **T2** `extra_test.py`: knee stretch, quaternion signs, wrist twist, jump times.
- **T3** `extra_test.py`: 14 real attack clips measured for slide, spread, burst and speed.
- **T4** `loop_speed.py`: loop speed on 15 quiet loops. One clip, `Slide_Loop`, already has a speed corner of 0.47° per frame and is left out of the count of 14.
- **T5** `recipe_timing.py`: the project's recipe templates, the repaired slash (built by `make_slash.py`) and two of A03's slashes.
- **T6** `lint_recipe.py --moment basic`, the project's own checker, on both slashes.
