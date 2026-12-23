# D03: hands, fingers and weapon grip

Research date: 2026-12-23. Every web page in the source list was opened on that date. All nine tests (T1 to T9) were run on that date on the models, clips and tools in this repository. For T5 and T8 the real recipe builder was run headless in Godot 4.8-stable (Linux build, checksum checked against Godot's published list) on a scratch copy of the repository, so nothing in the game was changed. Scripts and outputs: `results/D03-scripts/`.

## 1. Read this first

1. **The answer:** hands look dead when all four fingers bend as one block, the thumb points into the palm instead of wrapping over the fingers, the hand never changes shape during a move, or the wrist bends or twists further than a wrist can. Star Rail's own clips do the opposite: the index finger usually bends least and the little finger most, a weapon grip is about 0.6 to 0.9 on our curl scale (never a full 1.0 fist), the grip barely changes at the hit, and wrists stay within about 45 degrees with the twist shared half and half with a helper bone.
2. **How sure:** high for the measurements (six Star Rail heroes, every frame of every clip, and the builder's real output in Godot). Medium for turning them into rules for our tool. Low on why studios do it: I found no developer talk or interview about hand posing from miHoYo or any other anime game studio (searched in English, Chinese and Japanese).
3. **Try this first:** on a hand holding a weapon, use curl **0.7 to 0.75**, not 1.0, and give the character a `weapons.json` whose blade direction leans **60 to 70 degrees** from the hand's long line (rules H2, H8, H9). In the real builder the blade angle cut Saber's sideways wrist bend in a sword cut from 61 to 40 degrees, and test T2 shows curl 0.7 wraps her hilt where 1.0 sinks into it.

**How to read the marks**

- **verified**: I read the original source, or measured it myself in one of the tests.
- **reported**: someone else says so (a summary, a course, a blog, a paper quoted by another paper).
- **guess**: my judgement. Try it before trusting it.

## 2. Findings

### 2.1 Words you need

| Word | Meaning |
|---|---|
| Frame | One picture. All counts here are at 60 frames a second, so 1 frame is 1/60 of a second. |
| Clip | One saved movement, such as one attack. |
| Key, key pose | A pose set at one moment. The computer fills the frames between keys. |
| Recipe | This project's small JSON file of key poses that the builder turns into a clip (`docs/pipeline/authoring-animations.md`). |
| Builder | The script that turns a recipe into a clip (`tools/anim/build_library.gd`, maths in `pose_lib.gd`, `hand_ik.gd`, `arm_path.gd`). |
| Curl | The recipe's finger number, 0 (straight) to 1 (fist). Today one number moves all fingers of a hand together (`R_curl`, `L_curl`). |
| Knuckle joints | Each finger has three: the big knuckle where the finger meets the hand (doctors call it MCP), the middle one (PIP) and the one near the tip (DIP). |
| Cascade | The way a resting hand's fingers bend a little more from the index to the little finger. |
| Spread (splay) | How far the fingers fan apart sideways. |
| Grip, power grip | How the hand holds a weapon. A power grip wraps all fingers round a handle with the thumb over them, like holding a hammer. |
| Handle, hilt | The part of the weapon the hand holds. |
| Hand's long line | The line from the wrist joint to the middle finger's big knuckle. Used here to measure the angle of a held blade. |
| Wrist bend | Flexion: the palm bends toward the forearm. Extension: the back of the hand bends back. Radial: the hand tips toward the thumb side. Ulnar: toward the little finger side. |
| Forearm roll | Turning the hand like a door key (doctors: pronation and supination). The two forearm bones cross to do it; the wrist itself cannot roll. |
| Helper bone, twist bone | An extra bone that takes part of a roll so the skin does not pinch. Star Rail's are `ElbowPart1_L/R` (forearm), `ShoulderPart1_L/R` (upper arm) and `WristAss*` and `WristFix*` near the wrist. |
| Skinning | How the mesh follows the bones. Each point of the skin follows a few bones by weights. With the usual method ("linear blend"), a point pulled by two bones that roll different amounts moves toward the middle, so the limb gets thinner. |
| Candy wrapper | That thinning when a wrist or arm rolls on one joint: the skin twists like a sweet wrapper. |
| Blade aim | The recipe channels `R_Blade` and `L_Blade`: which way the held weapon points. The builder turns the wrist to get there. |
| `weapons.json` | A per-character file (`pipeline/<id>/weapons.json`) that says where the fist holds the weapon (`pos`) and which way the blade points in the resting hand (`tip`). |

### 2.2 What our tools do with hands today

Read in the code on 2026-12-23 (**verified**):

- **One curl per hand.** `pose_lib.gd` bends every finger bone by the same share of fixed angles: big knuckle 80°, middle 95°, tip 55°, and the thumb's three bones (15°, 80°, 55°) times 0.6. All four fingers and the thumb turn about the same axis, the model's forward direction. There is no spread, no per-finger value and no separate thumb control.
- **The resting stance** (`stance_relaxed`) uses curl 0.25.
- **Wrist limits.** A blade aim may bend the wrist up to 70° in any direction (a cone) and roll the forearm up to 100° (`arm_path.gd`, `WRIST_MAX_DEG`, `TWIST_MAX_DEG`). Half of the roll is put in the forearm bone and all of it in the hand ("half the roll shows in the forearm"). The lint script warns when any single `Hand` angle in a recipe is over 60° and fails it over 80°, but does not check blade-driven wrists.
- **Helper bones** are not in the bone maps, so the builder leaves them at their resting turn under their parent. On Star Rail rigs `ElbowPart1` is a child of the forearm bone, so it follows the forearm bone.
- **The weapon** hangs rigidly from the hand bone (battle: the skin's `weapon_offset` and `weapon_rotation_degrees`; recipes: `weapons.json`). It cannot slide in the hand. What can go wrong is the fingers not matching the handle, the wrist bending to aim a blade that sits at the wrong angle in the fist, and the second hand leaving the handle.
- **Without a `weapons.json`** the builder assumes the fist centre is 85% of the way from the wrist to the middle knuckle and the blade points straight forward in the resting hand. Today only Gintoki has one.
- **Recipe offsets scale with the character.** The builder multiplies metres by hips height / 1.1454 (`pose_lib.gd`, `REF_HIPS_HEIGHT`). On Saber that is 0.825, so a 0.10 m offset in a recipe becomes 0.082 m on her.

### 2.3 Test T1: the hand shapes Star Rail actually uses

I read every frame of every clip of the six Star Rail heroes in the repository (Saber, Phainon, Welt, Archer, Mydei, Gilgamesh: 39,932 hand-frames) and turned each finger's pose into **our own curl scale**: the bend about the builder's axis, divided by the builder's full bend. So a number below can be typed straight into a recipe. T5 confirmed that this reading gives back exactly the curl the builder wrote (0.5 reads as 0.5, 1.0 as 1.0). All **verified** (T1, `a_fingers.out`, `a_cluster.out`).

**The builder's finger axis is right.** Star Rail's finger bones turn almost only about the builder's axis: the middle finger's turn off that axis is 6 to 9° (median per hero). So curl is the right idea for the four fingers.

**A small library of hand shapes.** Grouping every hand-frame by its five curls (k-means, seven groups) gives the shapes Star Rail uses. Curl values are index / middle / ring / little; "one value today" is their average, rounded: the single curl to use with today's builder.

| Shape | Index | Middle | Ring | Little | Spread (open hands only) | Share of frames | Where it shows up | One value today |
|---|---|---|---|---|---|---|---|---|
| Open, flat | −0.12 | −0.05 | −0.02 | 0.00 | about 43° | 5% | release of a cast, open-palm gestures, lying dead | 0.0 |
| Relaxed | 0.07 | 0.14 | 0.20 | 0.20 | about 17° | 21% | between actions, light hits | 0.15 |
| Relaxed, fanned | 0.01 | 0.21 | 0.32 | 0.37 | about 50° | 17% | Mydei's and Welt's idle, stun loops | 0.25 |
| Loose curl | 0.16 | 0.32 | 0.42 | 0.44 | about 24° | 13% | waiting, stun, heavy hit | 0.35 |
| Weapon grip | 0.57 | 0.69 | 0.72 | 0.65 | (curled) | 20% | Saber, Archer, Phainon holding blades | 0.65 |
| Grip, fingers converging | 0.54 | 0.72 | 0.76 | 0.72 | (curled) | 14% | big skills, Phainon's greatsword | 0.7 |
| Tight grip or fist | 0.83 | 0.94 | 0.98 | 0.94 | (curled) | 10% | Mydei's fists, Saber's ready stance | 0.9 |

What this shows:

- **Fingers almost never bend as one block.** In only 2.2% of curled hand-frames are all four fingers within 0.05 of each other, which is the only shape our one-curl builder can make. In 34 to 81% of curled frames (per hero) the order is index ≤ middle ≤ ring ≤ little, and the little finger is 0.04 to 0.32 more curled than the index (median per hero). Hand surgeons describe the same thing in real hands: "fingertips normally fall into a cascade posture of increasing flexion from the index to the small finger", and flexed fingers "converge on one spot, roughly over the distal pole of the scaphoid" (**verified**, Eaton, S6; and "Fingers are not parallel", Yale Handipedia, S7).
- **A full fist is rare.** Any finger goes past curl 1.0 in 4.2% of frames and past 0.95 in 5.3%. Weapon grips sit at 0.55 to 0.8.
- **Star Rail's fingers bend less at the big knuckle than our curl does.** In grips (average curl over 0.6) Star Rail's middle finger bends 34 to 72° at the big knuckle, 68 to 97° in the middle and 38 to 58° at the tip (median per hero). The index bends only 16 to 53° at the big knuckle. Our curl 1.0 is 80 / 95 / 55. So Star Rail's grip leaves a round hole for the handle, where our curl closes the hand flatter against the palm. An AnimSchool teacher warns that the tip joint is often bent too much and keeps it for tension poses like clenching (**verified**, Thom Roberts, S14).
- **The fingers fan.** Idle hands in Star Rail spread 14 to 53° (index to little finger angle), where the models' resting hands spread 2 to 8°. Our builder cannot spread at all.
- **Pointing and "little finger out" hardly happen.** An index straight with the others curled shows up in 55 of 39,932 hand-frames; a little finger out in none. A small library is enough.
- **Idle hands do not move.** B01 found that no finger bone moves more than 10° in any hero's idle (**verified** there). T1 agrees: Saber's idle right hand stays at 0.16 / 0.27 / 0.32 / 0.32 for the whole loop.

### 2.4 Test T1: when the hand changes shape

All **verified** (T1, `a_hits.out`).

- **A weapon hand barely changes at the hit.** In the 12 frames before and after every marked hit of Saber's and Phainon's clips, the mean curl of a hand changes by 0.11 or less (0.15 in one ultimate). Saber's sword hand sits at 0.63 to 0.89 through her basic attacks. So the "squeeze on the hit" is small. This corrects C06's rule W6 (0.8 while moving, 1.0 on the hit, a **guess** there).
- **A fist closes into the punch.** In Mydei's punches (`Ani_Skill02`, `Ani_Strike`, `Ani_Skill22`, which share the motion) the striking hand goes from curl 0.24 to 0.29 twelve frames before the hit, to 0.66 to 0.95 six frames before, to 1.12 on the hit: it closes by 0.83 to 0.87 in the last 12 frames.
- **A caster opens through the release.** At the marked moment of Gilgamesh's skill (`Ani_Skill02` frame 105) both hands open from about 0.6 six frames before, through 0.34 to 0.42 on the mark, to 0.12 to 0.13 six frames after and about 0 twelve frames after.
- **How long a change takes.** Across all clips, a curl change of 0.2 to 0.4 takes a median of 9 frames (fastest tenth: 2 frames); a change of 0.4 or more takes a median of 15 frames (fastest tenth: 4 frames). AnimSchool's Brendan Kirschbaum uses a finger spread "over the course of just three to four frames" as an accent (**verified**, S15).
- **Re-gripping in the wait.** B01 found Welt's fingers move 8 to 9° a frame over 7 frames in the held wait before his strike: he re-grips the cane (**verified** there).

### 2.5 Test T3: the thumb is the biggest fault

All **verified** (T3, T3b, T3c; `t3_thumb.out`, `t3b_thumbaxis.out`, `t3c_thumbcurl.out`).

- **Star Rail's thumb wraps over the fingers.** In fists and grips (Mydei punching and holding, Saber's sword, Phainon's greatsword, Archer's short swords) the thumb tip sits 0.54 to 0.63 hand-lengths out from the wrist, over the middle of the fingers (−0.11 to +0.09 to the index side), 0.34 to 0.45 below the palm, and 1.0 to 2.3 cm from the nearest finger: it lies on them. Valve's hand system describes the fist the same way: "All fingers curled together tightly, thumb wrapped around the fingers" (**verified**, S19).
- **Our thumb points into the palm.** At curl 1.0 the builder's thumb tip ends 0.21 to 0.34 hand-lengths out, 0.17 to 0.28 to the index side and 0.54 to 0.69 below the palm, 4.6 to 7.6 cm from any finger. As curl rises the thumb tip moves back toward the wrist instead of across the fingers.
- **Why:** Star Rail turns its thumb bones about axes that lie mostly along the hand's long line and the palm's facing direction. The builder turns the thumb about the same axis as the fingers, which is almost at right angles to those. On the Star Rail hands, the builder-axis part of the thumb's turn is −0.2 to +0.09 on our curl scale, while the rest of its turn is 14 to 61° (median per hero).
- **No recipe can fix this today**, because one curl moves thumb and fingers together. It needs a code change (section 2.6). The fixed battle camera hides most thumbs; close shots belong to the cinematic skill.

### 2.6 Test T7: how much a per-finger channel would help

I fitted three hand models to every fourth frame of every Star Rail clip and measured how far each fingertip ends from Star Rail's own fingertip, as a share of hand length (wrist to middle fingertip). All **verified** (T7, `t7_models.out`, 10,108 hand-frames).

| Model | Fingertip miss, median | Worst tenth from | Thumb miss, median |
|---|---|---|---|
| A. One curl per hand (today) | 14% of hand length (about 2.3 cm on a 16 cm hand) | 20% | 24% |
| B. One curl per finger | 7.9% | 12.6% | about 9% (worked out from the B and C averages) |
| C. One curl per finger and a wrapping thumb | 7.0% | 11.8% | 4.6% |

A per-finger curl halves the error; a wrapping thumb (two numbers turning the thumb about the axes Star Rail uses) cuts the thumb's error by four fifths. The rest is mostly spread, which none of the three models has. This is the same shape as Valve's hand input for its VR controllers: one curl per finger (0 straight, 1 fully curled), a thumb curl that means "how much the thumb is wrapped around the fist", and a splay value for each pair of neighbouring fingers (**verified**, S19). This is a code change for later (rule H20).

### 2.7 Test T2: do the fingers wrap the handle?

I placed each hero's weapon in the hand with the skin's own attach numbers and measured, in the weapon's frame, how far each finger section's surface is from the handle's surface (handle radius from the weapon mesh; finger thickness 9 mm, a **guess** from hand width). Negative means inside the handle. **Verified** for the geometry (T2, `t2_grip.out`).

- **Saber's sword** (handle radius 13 mm): in her own holding pose the middle finger sections are within −2 to +1 mm of the handle: they wrap it. With our builder, curl **0.7** puts the middle sections closest (−6 to +1 mm). Curl 1.0 pushes them 2 to 9 mm into the handle. (The base sections read 13 to 19 mm "inside" in every pose, Saber's own included, so that part of the measure is not trustworthy: the handle sits against the palm there.)
- **Phainon's greatsword** (handle radius about 15 mm): our curl 0.6 to 1.0 all put the middle sections within about ±4 mm (the little finger sinks 9 to 15 mm), but the fingertips stay 7 to 17 mm off the handle at every curl, where his own pose keeps them 1 to 9 mm off.
- **Welt's cane:** in his own idle his index and middle fingers float 19 to 65 mm off the cane. The project notes say Welt's grip numbers were a first guess (`docs/pipeline/welt-journey.md`), and T6 below points the same way.
- **The thumb leaves the handle as the hand closes** with our builder: Saber's thumb tip touches it only at curl 0 and moves away as curl rises (gap −1 mm at curl 0, 35 mm at curl 1.0).

Real handles for a power grip are thick, so a gripping hand always keeps a round hole: the best handle for grip force is 19.7% of hand length across, and 30 to 40 mm handles were rated most comfortable (**verified**, Kong and Lowe 2005, S9); a course on hand tools gives 35 to 45 mm for a power grip (**reported**, S10). Saber's handle is 26 mm across, thinner than that, which is why a curl a little under her own grip value already touches it.

### 2.8 Test T6: the angle of the blade in the fist

A real hand does not hold a handle at right angles to its long line. With a cylindrical handle "the natural angle between the hand and the cylindrical handle" was 65° (standard deviation 7°), measured on maximal pushes (**verified** for the abstract and results summary, Young et al. 2013, S8). My reading (**guess**): the handle lies across the palm from the heel of the hand on the little-finger side to the base of the index finger, so a blade leaving the thumb side leans toward the fingertips. Saber's attach does exactly that.

How our skins attach their weapons (**verified**, T6, `t6_handle_angle.out`):

| Hero | Angle between hand's long line and blade | Blade leaves the | Leans toward |
|---|---|---|---|
| Saber, sword | **62°** | thumb side | fingertips (matches a real grip) |
| Phainon, greatsword | 98° | little-finger side | the wrist, slightly (a carrying grip, point down) |
| Welt, cane | 66° | little-finger side | the fingertips (a real little-finger-side grip leans the other way; **guess** that the attach is off) |
| Gintoki, bokuto and katana (`weapons.json`) | 80° | thumb side | fingertips |

The builder, given no `weapons.json`, assumes 90° (blade straight forward from a fist). T8 below shows what that costs.

### 2.9 Wrist limits: people, Star Rail and our builder

| Wrist bend | Human, full range | Human, enough for daily life | Star Rail, 95% of frames (99%) | Builder allows |
|---|---|---|---|---|
| Flexion (palm toward forearm) | 70° (S2); 60 to 80° (S3) | 54° max, 40° for most tasks (S4) | 36° (51°) | 70° (cone) |
| Extension (back of hand back) | 60° (S2); 60 to 70° (S3) | 60° max, 40° for most tasks (S4) | 44° (60°) | 70° |
| Radial (toward the thumb) | 20° (S2, S3) | 17° max (S4) | 20° (33°) | 70° |
| Ulnar (toward the little finger) | 30° (S2, S3) | 40° max (S4) | 31° (51°) | 70° |
| Total bend in any direction | | | 54° (69°) | 70° |
| Forearm roll each way | 80° (S2); 80 to 90° (S3) | | hand roll, 5% to 95% of frames per hero: from −27…−88° to +45…+142°; total with the forearm bone, 99%: 81 to 166° | 100° |

Human numbers: **verified** in the sources named (S2 a government impairment table, S3 the American Academy of Orthopaedic Surgeons values as quoted by Physiopedia, S4 Ryu et al. 1991). Star Rail numbers: **verified**, T1, ultimates left out (`a_wrist.out`, `a_twist.out`).

- **Star Rail stays near human range most of the time.** Its 95% marks equal the human limits for radial (20°) and ulnar (31°) bends. A05 reported wrist bends up to 152° in Star Rail key poses; with the roll taken out, as here, the bend itself stays under 69° in 99% of frames. That the rest of A05's number is roll is a **guess**: A05 does not say how it measured.
- **The exception is the sword wrist.** Saber's 95% ulnar bend is 51°. Kendo teaching has a related idea (the grip, "tenouchi", tightens only "at the moment that your shinai hits a target" and relaxes after, with the little and ring fingers of the left hand always firm, **verified**, S22), but I found no source with measured wrist angles for a sword cut (S24 has only the abstract).
- **Our builder's cone is too generous sideways.** It allows 70° of radial bend, three and a half times what people and Star Rail use. T5: asked to point a blade up, forward, across and down from a fist in front of the chest, the builder bent Saber's and Mydei's wrists 25 to 58° toward the little finger, over 50° in four of the five aims (**verified**, T5, `t5_builder.out`, no `weapons.json`).

### 2.10 Forearm roll, helper bones and the skin

- **Star Rail's forearm helper takes half the roll.** Across all frames of the six heroes, `ElbowPart1` turns 0.44 to 0.50 as far as the hand rolls (correlation 0.92 to 0.999). The ratio is so steady that it is very likely driven by a rule rather than keyed by hand, probably AdvancedSkeleton's twist joints (B01 found the rig naming) (**verified** for the ratio, T1, `a_twist.out`; the rule is a **guess**). Unity's humanoid uses the same default: "The default value of 0.5 distributes the twisting evenly between elbow and wrist" (**verified**, S20). Our builder also puts half the roll in the forearm.
- **What happens to the skin** (T4, `t4_twist_skin.out`, real skin weights of Saber, Phainon, Welt and Mydei; share of thickness kept by the thinnest skin point near the wrist, **verified**):

| Roll | All of it in the hand bone (a recipe's `R_Hand` angle) | Builder (half in the forearm bone) | Star Rail (half in `ElbowPart1`) |
|---|---|---|---|
| 45° | 92 to 93% | 92 to 98% | 92 to 98% |
| 90° | 71 to 72% | 71 to 93% | 71 to 93% |
| 135° | 38 to 41% | 38 to 84% | 38 to 84% |

The low ends in the last two columns come from Mydei: 105 of his wrist skin points are shared 50/50 between the hand and a bracer bone (`WristFix_R_JNT`) that Star Rail barely turns, so they thin out whatever the arm does. Without Mydei the builder keeps 92 to 93% at 90° and 83 to 84% at 135°. With half the roll in the forearm bone, the elbow skin gives a little instead (83% at 135°).

So: a roll through the blade aim is safe up to about 90°; a roll typed into the `Hand` angle channel thins the wrist to 71% at 90°. A01 found the same for one joint (71% at 90°, **verified** there). Plain skinning is known to collapse like this (**verified** that Kavan et al. say plain blending "sometimes produces non-natural results" and that their method "eliminates skin collapsing artifacts", S21).

- **Godot 4.8 can spread a roll at run time.** `BoneTwistDisperser3D` "allows for smooth twist interpolation between multiple bones by dispersing the end bone's twist to the parents", with even, weighted or custom amounts, and warns: "If an extracted twist is greater than 180 degrees, flipping occurs" (**verified** in Godot's class reference source at the 4.6-stable tag, and that the class with these settings exists in the 4.8 binary, S1). It works along a chain from a root bone to an end bone. Star Rail's `ElbowPart1` is a sister of the hand under the forearm, not between them, so the disperser cannot drive it directly; `CopyTransformModifier3D` might (**guess**). Recipes do not need either, because the builder already splits the roll.

### 2.11 Why hands "look dead": what viewers notice

- In a perception study, motions where the fingers move separately (counting, pointing) were judged different when the fingers were moved together, and a frozen hand was noticed in some scenes, while a static pose passed for grasping, signing and pointing scenes with little finger movement (**verified**, Hoyet et al. 2012, S12).
- "Small synchronization errors between hand and finger motions can be detected for delays as little as 0.1s" (**verified** that the 2015 review says this, S13; the original study, Jörg et al. 2010, is **reported**).
- Animation teachers: break up parallel fingers by turning them slightly so the little finger overlaps the ring finger, "Avoid even spacing between knuckles", keep the index a little apart in a fist (**verified**, S14); avoid "spatula hands", let "fingers dropping at different times" (**verified**, S16); do not mirror the two hands, offset them "by a frame to make it feel more organic" (**verified**, Shawn Kelly, S17); group middle and ring fingers so you avoid "4 little sticks stick out perfectly straight out and perfectly spaced out" (**reported**, a blog, S18).

### 2.12 Test T8: keeping two hands on one handle in the real builder

C06 wrote a two-handed cut (`C06_TwoHandCut.json`) that puts the left fist 0.10 m behind the right fist along the blade at every key, but could not build it. I built it on Saber in Godot 4.8 and measured the built clip (T8, `t8_final.out`, **verified**):

- **The builder holds the gap exactly while both targets are in reach.** At every frame from the guard to the top of the lift the two grip points stay 0.082 to 0.083 m apart (0.10 m × Saber's size scale 0.825). In the fixed version below they stay so through the 4-frame cut too, so C06's rule of a key every 45 degrees or less (W2) works in the real builder.
- **It breaks when the front arm cannot reach.** The build warns "Right hand target is out of reach by 0.07 m" at the hit. The left hand still reaches its own target, so it slides up onto the right fist: the gap falls to 0.012 to 0.034 m from the hit to the end of the hold (across two builds, with and without the blade angle below), which would show as the rear hand leaving the hilt.
- **Fixes, tested together:** (1) give Saber her real blade angle in a `weapons.json` (T6, 62° instead of the assumed 90°): the miss drops from 0.07 to 0.03 m and the right wrist's largest sideways bend from 61° to 40°; (2) bring the last five right-hand keys 10 to 18 cm closer to the body (the hit from z 0.45 to 0.266 m before scaling), keeping the left fist 0.10 m behind: no warnings, and the gap holds at 0.082 to 0.083 m through the hit and the whole 17-frame hold.
- **The rear hand needs its own blade aim.** Without `L_Blade` the left wrist stays straight while the blade turns, so the left fist does not turn with the handle. With `L_Blade` equal to `R_Blade` the left wrist turns (it reaches 56° of extension at the hit, above Star Rail's 95% mark of 44°, so watch it).

## 3. Rules table

| # | Rule (an instruction) | Numbers | Which moves | How to check it | Source | Mark |
|---|---|---|---|---|---|---|
| H1 | Keep the fingers still in idles. Use the stance's relaxed curl. | idle curl 0.25; no finger change inside an idle loop | idle, ready loops | read the recipe: one curl value in the idle | B01, T1, `stance_relaxed` | verified |
| H2 | Pick the curl from the library by what the hand is doing. Never use 1.0 on a hand that holds a weapon. | open 0.0 (release, cast, dead); relaxed 0.15; resting 0.25; loose 0.35; weapon grip 0.6 to 0.75; fist 0.9 (1.0 only for a punch at the hit) | every move | read the recipe | T1 library, T2 | verified (values are cluster means and test fits) |
| H3 | On a weapon hand keep the grip almost constant through the strike; add only a small squeeze that arrives on the hit frame, then relax. | change 0.1 or less within 12 frames of the hit; squeeze +0.05 to +0.1 | weapon basic, skill, heavy | read curl keys around the hit key | T1 hits, S22 | verified (replaces C06 W6) |
| H4 | For a punch, close the fist during the last 12 frames before the hit so it is closed on the hit frame. | from about 0.3 at hit − 12 f, through 0.65 to 0.95 at hit − 6 f, to 1.0 on the hit | punches, fist finishers | read curl keys | T1 (Mydei, one motion in three clips) | verified for Mydei only |
| H5 | For a cast or throw, open the hand through the release. | from about 0.6 at release − 6 f, about 0.4 on the release frame, to 0.1 or less at release + 6 f | casts, throws, open-palm skills | read curl keys | T1 (Gilgamesh) | verified for one hero |
| H6 | Give every hand-shape change time. | a change of 0.2 to 0.4: about 9 frames (only the fastest tenth under 2); 0.4 or more: about 15 frames (fastest tenth under 4); a quick accent: 3 to 4 frames | every move | key spacing in the recipe | T1, S15 | verified |
| H7 | Re-grip in the held wait before a strike: loosen a little, then squeeze back just before the swing. | loosen 0.05 to 0.1 over about 3 frames, squeeze back over about 3 | anticipation holds of weapon attacks | read curl keys | B01 (Welt) | verified for Welt; the curl sizes are a guess |
| H8 | Fit the grip curl to each weapon's handle, not to a fist. | Saber's sword 0.7; Phainon's greatsword 0.6 to 0.75; for another weapon run `t2_grip.py`: the middle finger's middle section should be within ±5 mm of the handle | every weapon move | `t2_grip.py` | T2 | verified (finger thickness a guess) |
| H9 | Make the blade leave the fist at an angle, not square: 60 to 70° from the hand's long line, leaning toward the fingertips, out of the thumb side. For a point-down carrying grip out of the little-finger side, lean it toward the wrist instead. | thumb side 60 to 70°; little-finger side about 110 to 115° | weapon attach (`weapons.json` `tip`, skin `weapon_rotation_degrees`) | `t6_handle_angle.py` | S8, T6, T8 | verified for the thumb side; little-finger side number is a guess (mirror of the real angle) |
| H10 | Give every weapon user a `weapons.json` with the real grip point and blade direction before writing blade aims. | without it the builder assumes 90°; Saber's wrist then bends about 20° further sideways | every recipe with `R_Blade` or `L_Blade` | file exists in `pipeline/<id>/`; build warnings | T8 | verified |
| H11 | Keep wrist bends inside these limits, whether set by a blade aim or by `Hand` angles. | radial (thumb side) 20° or less; ulnar (little-finger side) 30° or less, up to 50° only in a sword strike; flexion 50° or less; extension 60° or less; total 55° or less normally, never 70° | every move | `t8_example.py` prints the built wrist per frame; eye on the strip | S2, S3, S4, T1, T5 | verified for the numbers; that a bigger radial bend reads as broken is a guess |
| H12 | Never roll the wrist with the `R_Hand` / `L_Hand` angle channel by more than 45°; turn the hand with a blade aim instead. | roll in `Hand` y 45° or less | every move with a turned hand | lint reads `Hand` angles (it allows 60, so check 45 by eye) | T4, A01 | verified |
| H13 | Keep the forearm roll from rest under 90° in ordinary moves. | 90° or less (the builder's hard limit is 100°) | every move | `t8_example.py` (hand roll plus forearm-bone roll) | S2, S3, T4 | verified for the human limit; Star Rail goes further in some clips |
| H14 | Leave Star Rail's helper bones (`ElbowPart1`, `ShoulderPart1`, `WristAss*`, `WristFix*`) out of recipes and bone maps; let them follow. | Star Rail drives `ElbowPart1` at 0.44 to 0.50 of the hand's roll; the builder's half-split matches | every recipe on a Star Rail rig | no channel or bone-map entry names them | T1, T4, S20 | verified |
| H15 | With two hands on one weapon, keep both fist targets inside reach: a build must give no "out of reach" warning. If it does, move the targets closer or turn the spine toward them. | 0 warnings | two-handed weapons, guards | build log | T8 | verified |
| H16 | With two hands on one weapon, give the rear hand a blade aim equal to the front hand's. | `L_Blade` = `R_Blade` at the same times | two-handed weapons | read the recipe | T8 | verified that the wrist then turns; how it looks is a guess (not watched) |
| H17 | Remember that recipe offsets shrink or grow with the character. | built offset = recipe offset × hips height / 1.1454 (Saber 0.825) | hand and foot positions | `pose_lib.gd` `pos_scale` | code, T8 | verified |
| H18 | Do not mirror the two hands. Give the rear or free hand a slightly different curl and move it a frame or two later. | curl differs by 0.05 or more; 1 to 2 frames offset | every move | read the recipe | S17, S16, T1 | reported (the numbers are a guess) |
| H19 | Accept that today's thumb cannot wrap. Keep fist close-ups out of ordinary moves. | builder thumb at curl 1.0: 4.6 to 7.6 cm from any finger | fists | eye | T3 | verified |
| H20 | (Code follow-up) Add one curl per finger, a thumb wrap with its own axis, and spread. | fingertip miss falls from 14% to 7% of hand length; thumb miss from 24% to 4.6% | all | `t7_models.py` | T7, S19 | verified for the gain; the channel design is a guess |
| H21 | (Once H20 exists) Curl the fingers in a cascade: index least, little most; fan an open hand. | little finger 0.1 to 0.3 more than the index; open-hand spread 15 to 50° | every move | read the recipe | T1, S6, S7 | verified |

## 4. Symptoms table

| What looks wrong | Likely cause | Fix |
|---|---|---|
| Mitten or paddle hand: four fingers bent exactly alike | One curl per hand (the builder's only option) | Today: pick the library value that suits the moment (H2). Later: per-finger curl in a cascade (H20, H21) |
| The hand is frozen through the whole attack | No curl keys in the move | Re-grip in the wait (H7), small squeeze on the hit (H3), punch closes into the hit (H4) |
| Fingers sink into the hilt | Curl 1.0 on a weapon hand | Grip curl 0.7 for Saber, 0.6 to 0.75 in general (H2, H8) |
| Fingers float off the handle | Curl too low, or the weapon's attach point is off | Run `t2_grip.py`; if the hero's own clip also floats (Welt), fix the attach numbers |
| Thumb sticks out below the fist | The builder bends the thumb on the fingers' axis | Nothing in a recipe; avoid close-ups (H19); code follow-up (H20) |
| Wrist bent sideways as if broken | Blade direction assumed square (no `weapons.json`), or a blade aim past the wrist's range | `weapons.json` with a 60 to 70° blade (H9, H10); keep radial ≤ 20°, ulnar ≤ 30° (H11) |
| Wrist skin pinched or twisted like a sweet wrapper | Roll typed into the `Hand` angle channel | Roll with a blade aim (H12); keep total roll under 90° (H13) |
| Elbow skin thins when the hand turns a lot | Half the roll sits in the forearm bone | Keep the roll under 90° (H13) |
| The rear hand slides up the hilt at the hit | Front arm out of reach, so its fist falls short | Zero "out of reach" warnings (H15) |
| The rear wrist stays straight while the blade turns | No `L_Blade` | Copy `R_Blade` into `L_Blade` (H16) |
| Hands twitch in the idle | Finger keys in the idle loop | One curl value in idles (H1) |
| Hand shape snaps from open to closed | Curl change in fewer than 2 to 4 frames | Spread it over 9 to 15 frames (H6) |
| Both hands do the same thing at the same moment | Mirrored, twinned hands | Different curl and a frame or two of offset (H18) |
| A visible "pulse" in the grip on every hit | Big squeeze (0.8 → 1.0) at the hit | Squeeze 0.05 to 0.1 only (H3) |
| Forearm or helper bones flip on a big turn | A roll past 180° (Godot's own warning for its twist node) | Keep rolls far below 180°; add a key halfway (lint already fails a 180° turn between keys) |

## 5. Worked example: a two-handed sword cut with hands that work

`results/D03-scripts/D03_TwoHandCutHands.json`, made by `mk_example.py` from C06's `C06_TwoHandCut.json`. The body poses and timing are C06's. What D03 changes: the finger keys, the reach of the keys from the cut onward, and a blade aim for the left hand. Built on Saber in Godot 4.8 with `saber_weapons_test.json` as her `weapons.json` (her skin's real blade angle, 62°). Length 1.2 s (72 frames). Wrist numbers are the **built** clip's, measured by `t8_example.py`; "R" is the front (right) hand, "L" the rear hand.

| Frame | What happens | Right curl | Left curl | Right wrist (bend toward little finger, back-bend) | Gap between grip points |
|---|---|---|---|---|---|
| 0 | standing (base pose) | 0.25 | 0.25 | 0°, 0° | (hands apart) |
| 9 | hands close on the hilt in 9 frames (H6); guard | 0.75 (H8) | 0.80 (rear hand a little firmer, H18) | 4°, 0° | 0.083 m |
| 16 to 22 | lifting the sword over the head | 0.75 | 0.80 | 16 to 21°, 12° | 0.082 m |
| 24 | held at the top; re-grip starts: loosen (H7) | 0.68 | 0.72 | 23°, 13° | 0.082 m |
| 26 | squeeze back before the cut | 0.81 | 0.86 | 24°, 14° | 0.083 m |
| 27 to 29 | the cut (fast part, 4 frames with the hit) | 0.84 to 0.85 | 0.89 to 0.90 | 26 to 41°, 10 to 34° | 0.082 to 0.083 m |
| 30 | **hit**: small squeeze arrives (H3) | 0.85 | 0.90 | 44°, 32° | 0.083 m |
| 34 to 51 | follow-through and held finish | 0.85 | 0.90 | 34°, 21° | 0.083 m |
| 52 to 72 | back to standing; grip relaxes with the body | 0.85 → 0.25 | 0.90 → 0.25 | eases to 0 | hands separate |

The last five right-hand keys (frames 28 to 51) are C06's with a smaller forward offset (z 0.231, 0.259, 0.266, 0.231, 0.231 instead of 0.33, 0.41, 0.45, 0.38, 0.38; the hit is chest anchor, x −0.02, y −0.08, z 0.266); the left fist stays 0.10 m behind the right along the blade at every key (C06 W1). `L_Blade` copies `R_Blade`.

Checks run (**verified**):

- `tools/anim/lint_recipe.py D03_TwoHandCutHands.json --moment basic`: 0 FAIL, 0 WARN (with its usual note that hand-placed arms are not speed-checked).
- Built with the real builder: no warnings. The same build of C06's original recipe warns "out of reach" at the hit, and its grip points close to 0.012 to 0.021 m apart from the hit to the end of the hold.
- Right wrist: largest sideways bend 44°, back-bend 34° (C06's original on the same build: 40° and 19°, but with the rear hand off the hilt; with no `weapons.json`: 61°). The left wrist reaches 56° of back-bend at the hit, which is over Star Rail's 95% mark: watch it on the strip.

Not done: nobody has watched the clip, because this session had no display. Watch the left hand at frames 28 to 34, and whether the shorter reach at the hit makes the cut look cramped.

**A punch's hand, as a plan (from Mydei's measured punches, not built):** relaxed 0.25 at the start of the wind-up; 0.3 twelve frames before the hit; 0.65 to 0.95 six frames before; 1.0 on the hit frame (H4); about 1.0 for the hit-stop and 6 frames after, 0.9 twelve frames after (as Mydei); open to 0.4 over the next 15 frames (H6, a guess for the opening); back to 0.25 with the body.

## 6. What is unknown or disputed

- **No studio statement on hands.** I found no talk, interview or document by miHoYo or another anime game studio on hand posing (searched in English, Chinese and Japanese). Everything about Star Rail here is measured from its clips, not explained by its makers.
- **The finger thickness** in T2 (9 mm) is a guess from hand width, so the grip curls in H8 can be off by about 0.1.
- **Attach numbers may be wrong themselves.** Saber's skin rotation is round numbers (0, −20, 110), so her 62° may be luck; it does match a real grip and her own holding pose wraps the handle. Welt's are a known first guess, and T2 and T6 both suggest they are off.
- **Spread** is measured only roughly: for curled fingers my measure is inflated because curled fingers converge, so spread is given only for open hands.
- **The library's numbers are cluster averages** (k-means with seven groups, a choice). Other group counts move the values by a few hundredths.
- **Star Rail's clips were imported** at the project's import frame rate and read at 60 frames a second by smooth in-betweening. Frame counts of hand changes can be off by a frame.
- **Wrist human ranges vary between sources** (flexion 60 to 80°, extension 60 to 70°). Kendo and sword-cut wrist angles were not found in any source I could read.
- **Whether a wrist bent 50° to the thumb side "looks broken"** in our toon style was not tested by eye.
- **Non-Star Rail rigs:** T9 checked only that the builder's finger axis suits 12 rigs' resting hands (knuckle line within 3 to 12° of forward). It could not read the finger bones of Alice, Kenshiro, La Signora or the two Raiden models with my script, so those are unchecked.
- **C06 is corrected in two places:** its grip curl rule (W6) is too tight (H3, H8), and its worked example, when built, loses the rear hand at the hit (section 2.12).
- **The per-finger channel (H20) is not built.** T7 tested the gain in a model of the builder that matches the real builder's curl exactly (T5), not in the builder itself.

## 7. Sources

Own tests and files (all run or opened 2026-12-23):

- T1: `results/D03-scripts/t1_fingers.py` and the `a_*.py` summaries, outputs `a_fingers.out`, `a_twist.out`, `a_wrist.out`, `a_hits.out`, `a_cluster.out`, on the clips in `assets/characters/{saber,phainon,welt,archer,mydei,gilgamesh}/` with hit marks from `content/clip_marks/`.
- T2: `t2_grip.py`, `handle.py`, output `t2_grip.out`, with weapon meshes in `assets/weapons/` and attach numbers in `content/skins/*_default.tres`.
- T3: `t3_thumb.py`, `t3b_thumbaxis.py`, `t3c_thumbcurl.py`.
- T4: `t4_twist_skin.py`, `helpers.py`, output `t4_twist_skin.out`.
- T5: `D03Curl.json`, `D03Wrist.json`, `t5_builder.py`, output `t5_builder.out` (built in Godot 4.8-stable headless).
- T6: `t6_handle_angle.py`, output `t6_handle_angle.out`.
- T7: `t7_models.py`, output `t7_models.out`.
- T8: `mk_example.py`, `D03_TwoHandCutHands.json`, `saber_weapons_test.json`, `t8_example.py`, output `t8_final.out` (built in Godot 4.8-stable headless).
- T9: `t9_rigs.py`, output `t9_rigs.out`.
- Read: `docs/pipeline/authoring-animations.md`, `tools/anim/pose_lib.gd`, `tools/anim/hand_ik.gd`, `tools/anim/arm_path.gd`, `tools/anim/weapon_tracks.gd`, `tools/anim/lint_recipe.py`, `tools/anim/stances/stance_relaxed.json`, `pipeline/gintoki/weapons.json`, `docs/pipeline/welt-journey.md`, results A01, A05, B01, B02, C06.

Web:

- S1. Godot Engine, `BoneTwistDisperser3D` class reference (source at the 4.6-stable tag; class also present in the 4.8-stable binary's `--doctool` output). https://raw.githubusercontent.com/godotengine/godot/4.6-stable/doc/classes/BoneTwistDisperser3D.xml and https://docs.godotengine.org/en/4.8/classes/class_bonetwistdisperser3d.html
- S2. Australian Department of Veterans' Affairs, Guide to the Assessment of Rates of Veterans' Pensions, Table 3.5.1 "Average ranges of joint movements". https://clik.dva.gov.au/revocation-garp-4/medical-impairment/part-system-specific-assessment/chapter-3-impairment-spine-and-limbs/part-35-ranges-joint-movement/table-351-average-ranges-joint-movements
- S3. Physiopedia, "Range of Motion Normative Values" (AAOS values via Botman et al.). https://www.physio-pedia.com/Range_of_Motion_Normative_Values
- S4. Ryu, Cooney, Askew, An and Chao (1991), "Functional ranges of motion of the wrist joint", Journal of Hand Surgery 16(3). Abstract: https://mayoclinic.elsevierpure.com/en/publications/functional-ranges-of-motion-of-the-wrist-joint/
- S5. Lee and Jung (2015), "Ergonomic Evaluation of Biomechanical Hand Function", Safety and Health at Work 6(1), Table 3 (finger flexion ranges: big knuckle 80 to 87°, middle 104 to 107°, tip 66 to 70°). https://pmc.ncbi.nlm.nih.gov/articles/PMC4372184/
- S6. Charles Eaton, e-Hand, figure on the finger cascade. https://eatonhand.com/fig/figt001a.htm
- S7. Yale Handipedia, "Evaluate for malrotation". https://handipedia.yale.edu/evaluate-for-malrotation
- S8. Young, Lin, Chang and McGorry (2013), "The natural angle between the hand and handle and the effect of handle orientation on wrist radial/ulnar deviation during maximal push exertions", Ergonomics. https://www.researchgate.net/publication/236062563
- S9. Kong and Lowe (2005), "Optimal cylindrical handle diameter for grip force tasks", International Journal of Industrial Ergonomics 35(6). https://stacks.cdc.gov/view/cdc/197408
- S10. NJIT course notes, "Chapter 14 Hand tools". https://web.njit.edu/~sengupta/IE665/Hand%20tools.pdf
- S11. Flatt (2000), "Grasp", Proceedings (Baylor University Medical Center) 13(4), summarising Napier (1956) on power and precision grips. https://pmc.ncbi.nlm.nih.gov/articles/PMC1312228/
- S12. Hoyet, Ryall, McDonnell and O'Sullivan (2012), "Sleight of Hand: Perception of Finger Motion from Reduced Marker Sets", I3D. https://www.scss.tcd.ie/Rachel.McDonnell/papers/I3D2012.pdf
- S13. Wheatland, Wang, Song, Neff, Zordan and Jörg (2015), "State of the Art in Hand and Finger Modeling and Animation", Eurographics. https://www.cs.ucdavis.edu/~neff/papers/Fingers_STAR_final.pdf
- S14. AnimSchool blog, "Hand Posing Basics" (Thom Roberts). https://blog.animschool.edu/2025/05/09/hand-posing-basics/
- S15. AnimSchool blog, "Handling Hands in Animation" (Brendan Kirschbaum). https://blog.animschool.edu/2025/01/10/handling-hands-in-animation/
- S16. Animation Mentor, "Tutorial: How to Animate Hand Gestures for Dialogue Scenes" (Nathaniel Seymour). https://www.animationmentor.com/blog/tutorial-how-to-animate-hand-gestures/
- S17. Animation Mentor newsletter, March 2007, Shawn Kelly on twinning. https://newsletters.animationmentor.com/newsletter/0307/feature_geek.html
- S18. animationscott blog, "Simplifing Hands with Finger Groupings". https://animationscott.wordpress.com/2019/07/10/simplifing-hands-with-finger-groupings/
- S19. Valve, OpenVR wiki, "SteamVR Skeletal Input". https://github.com/ValveSoftware/openvr/wiki/SteamVR-Skeletal-Input
- S20. Unity scripting reference, `HumanDescription.lowerArmTwist`. https://docs.unity3d.com/2017.1/Documentation/ScriptReference/HumanDescription-lowerArmTwist.html
- S21. Kavan, Collins, Žára and O'Sullivan (2008), "Geometric Skinning with Approximate Dual Quaternion Blending", project page. https://users.cs.utah.edu/~ladislav/dq/index.html
- S22. Kendo Guide, "Tenouchi". https://www.kendo-guide.com/terminology_tenouchi.html
- S23. Bohemia Interactive, Arma Reforger wiki, "Weapon Animation/Basic Tutorial" (weapons snapped to a hand prop bone, a few hand-pose archetypes per weapon family). https://community.bistudio.com/wiki/Arma_Reforger:Weapon_Animation/Basic_Tutorial
- S24. Miyake and Kaga (2003), "Analysis of 'men' striking motion in top kendo athletes", Research Journal of Budo 36(2), abstract only. https://www.jstage.jst.go.jp/article/budo1968/36/2/36_51/_article/-char/en

Also opened, with nothing usable for this topic: Unity's "Muscle & Settings" manual page (no default hand or finger ranges, https://docs.unity3d.com/6000.4/Documentation/Manual/MuscleDefinitions.html); Jahn et al. 2013 on pinches (https://pmc.ncbi.nlm.nih.gov/articles/PMC3652995); the Hume et al. 1990 record on Scilit (no abstract, https://scilit.com/publications/03b1e500405ad5862b82bc538045527d); David Rickert's "Drawing hands 3: finger bundling" (https://davidrickert.substack.com/p/drawing-hands-3-finger-bundling); Animation Mentor's "Twinning" post; and Chinese-language search results for Star Rail team interviews (news.qq.com, gcores.com), none about hands.
