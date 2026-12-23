# A06: Arcs, overlap, follow-through, overshoot and settle

Researched and tested on 2026-12-23 against commit `daf6986` (the files it reads did not change up to `ec3d592`). Every web source was opened on that date. **Every frame number is at 60 frames per second.** Seconds = frames ÷ 60.

## 1. Read this first

1. **The answer:** start the body's turn first (hips about 12 frames, chest about 7, arm about 4 to 5 frames before contact), let the arm parts reach their fastest frame together (within about 2 frames of the hand) with the hips and chest on the same frame or a few frames earlier, never later, then let the parts come to rest in order: torso first (11 to 16 frames after the hand's fastest frame), weapon hand at about 14, head at about 18, upper arm and forearm last at about 19 to 20. Overshoot is optional: about half of Star Rail strikes have it, as **one** swing past the held pose (typical sizes: upper arm 25°, forearm 16°, head 18°, torso 10°) and no second visible bounce.
2. **How sure:** sure about the pattern (74 strikes in our own Star Rail clips, measured frame by frame, and it agrees with sports science). Medium on the exact frame numbers: they are typical values (medians) and real strikes spread widely around them.
3. **Try first:** in the `slash` template, move the hips' "end of wait" key 12 frames before contact and the chest's 7 frames before, put the hips' contact key 2 frames and the chest's 1 frame before the arm's, and give the upper arm and forearm a "settle back" key about 19 to 20 frames after contact. In my test the hand's top speed fell from 38 to 28 m/s (Star Rail basic attacks: about 27), the fast part widened from 3 to 6 frames, and the repo's lint gives 0 failures and 0 warnings. The recipe is in section 5.

## 2. Findings

### Words used here

| Word | Meaning |
|---|---|
| **Frame** | One picture out of 60 in a second |
| **Key** | One body part's pose at one time in a recipe |
| **Wind-up** | The move back before the strike |
| **End of wait** | The key where a part leaves its wind-up and starts the strike |
| **Contact** | The frame where the hit lands. Here: the frame where the striking hand moves fastest |
| **Overlap** | Body parts starting and stopping at different times |
| **Follow-through** | A part carrying on past its contact pose |
| **Overshoot** | A part going past the pose it will rest in, then coming back |
| **Settle** | The part calming down into its held pose. "At rest" here means it stays within 1° (or 5% of its whole move) of that pose |
| **Arc** | The curved path a hand or weapon tip draws through the air |
| **Local turn** | How much a joint turns on its own, measured against its parent bone. This is what a recipe key sets |
| **World turn** | How much a body part turns as the camera sees it, including everything it hangs from |
| **Median** | The middle value. "[a to b]" after it is the middle half of all cases |
| **Damping ratio** | How quickly a swinging part calms. 1 = no swing past, 0.5 = one swing past and a small second one, 0.2 = several swings |
| **Spring bone** | A bone that Godot swings by physics (Godot's `SpringBoneSimulator3D`) |

### How I measured

- **Clips:** the Star Rail clips already imported in the repo (`assets/characters/<id>/<id>_imported.res`), 9 characters: Welt, Saber, Archer, Mydei, Phainon, Gilgamesh, Flame Reaver and two small enemies. They hold 60 poses a second.
- **Tools:** Godot could not run in my workspace, so I wrote a small reader for Godot's binary clip files and a forward-kinematics script in Python (it turns joint angles into positions). It reproduces the project's own Godot-made numbers: for Saber's `Ani_Skill01` it gives a top hand speed of 26.94 m/s and a largest one-frame hand jump from the hips of 0.442 m; `first-pass/our-clips-measured.md` gives 26.9 and 0.44 (**verified**, M0).
- **Strikes:** every frame where a hand moves at least 5 m/s relative to the hips and at least 30% of that clip's top speed counts as a strike. Pose cuts (only 1 fast frame) and teleports were left out. That gave **74 strikes**: 20 from moves the game catalogue calls basic, light or heavy, 37 from other attack clips and 17 from ultimates (M1). Weapon tips came from the skins' weapon placement and the weapons' `Muzzle` marker, for Saber, Phainon and Welt (24 strikes).
- **Loose parts:** 282 cases of a hair, skirt, coat, ribbon or belt chain following a body move (M3). Welt gives about half of them.
- **Hits:** 24 light hit, heavy hit and stagger clips (M4).
- **Recipes:** I rebuilt the recipe maths of `tools/anim/pose_lib.gd` in Python for the upper body (same eases, same angle order, same arm correction) and built the `slash` template and new versions of it on Saber's skeleton (T1, T2). Legs, fingers, hand placement and body clearance were left out; they do not move the hand path.

### F1. Parts start and stop in order; at the peak only the torso leads, and loosely

Frames relative to the striking hand's fastest frame (minus = before), local turns (M1, **verified**, n = 60 to 74 strikes):

| Part | Starts its move | Fastest frame | At rest | Follow-through farthest |
|---|---|---|---|---|
| Hips | **-13** [-28 to -4] | -2 [-8 to 0] | **+16** [+8 to +32] | +6 |
| Spine | -7 | -2 | +14 | +4 |
| Chest | **-7** [-14 to -3] | 0 [-5 to +1] | **+11** [+7 to +25] | +3 |
| Upper chest | -8 | -1 | +19 | +6 |
| Neck | -8 | 0 | +12 | +4 |
| Head | -6 [-11 to -3] | -1 | **+18** [+10 to +34] | +5 |
| Shoulder | -6 | 0 | +13 | +5 |
| Upper arm | **-5** [-12 to -2] | 0 [-3 to 0] | **+19** [+10 to +36] | +4 |
| Forearm (elbow) | **-4** [-10 to -1] | 0 [-4 to +1] | **+20** [+8 to +35] | +7 |
| Hand (wrist) | -6 [-14 to -2] | -1 [-5 to 0] | **+14** [+8 to +40] | +3 |
| Weapon tip | -2 (speed starts climbing) | 0 | | |

- **The start is spread out.** The hips leave the wind-up first, the torso next, the arm last. Inside one strike, the hips' speed starts climbing before the upper arm's in 54% of cases and after it in 29% (M1).
- **The peak is not a clean chain between neighbours.** Neighbouring parts peak in either order about equally often. For example the upper arm peaks before the forearm in 45%, on the same frame in 28% and after in 27% (M1). In world terms the upper arm, forearm and hand peak within 2 frames of the hand's fastest frame in 81%, 89% and 78% of strikes. The weapon tip peaks on the same frame as the hand or 1 frame later (M1).
- **Over the whole body, the torso peaks early or together, rarely late.** The hips peak within 2 frames of the hand in 43% of strikes, 3 or more frames *earlier* in 45%, and 3 or more frames later in only 12%. The chest: 43%, 42% and 15% (local turns, M1).
- **The stop is the clearest order.** The upper arm comes to rest a median **7 frames after the hips** (hips first in 78% of strikes), and the head **6 frames after the chest** (chest first in 74%) (M1).
- **The weapon hand is not the last to stop.** It reaches its farthest point about 3 frames after contact and is at rest after about 14, while the upper arm and forearm settle until about 19 to 20. In world terms the same holds: hand 14, upper arm 20, forearm 22 (M1, **verified**). So "hand last" is not what these clips do; the weapon locks into its end pose and the elbow and shoulder finish settling.
- The same pattern holds in the 20 catalogue attacks alone: hips start at -10, chest -6, upper arm -4, forearm -2; at rest chest +12, hips +17, upper arm +28 (M1).

**Sports science agrees in part.** Real throwers and servers do *not* follow a strict order between neighbouring parts at the peak, but they do separate the body's peak from the arm's by more than the Star Rail clips do:
- In 88 baseball pitches, none showed the full pelvis, trunk, arm, forearm, hand order; the forearm and hand often peaked together (**verified**, S3). In 71 more pitches, again none did (**verified**, S2).
- Professional tennis serves: the trunk peaked 28 ms *before* the pelvis on average, and the upper arm 125 ms (7.5 frames) after the trunk. The authors say players "do not strictly follow a proximal-to-distal sequence" (**verified**, S4).
- Pitchers: pelvis to trunk peak 32.7 ms, about **2 frames** (**verified**, S1).
- Karate punch: the arm parts peak within about 10 to 35 ms (1 to 2 frames) of each other (my arithmetic from the paper's table means, **verified**, S5). In a Shotokan reverse punch the hips peak at 42% of the 0.19 s punch and the wrist at 80%, about 70 ms (4 frames) apart (my conversion of the paper's percentages, **verified**, S6).

**Developers agree on the start.** Koji Motoume (Bandai Namco, CEDEC 2013) says a punch starts from the legs and the speed passes up to the fist, and that each part must slow down and stop to support the next one speeding up (**verified** as a press report of the talk, S7). Jonathan Cooper says everything starting and arriving at once is a beginner's mistake, and the head and torso lead while the bent arm drags behind (**verified**, S9). Coleman and colleagues quote the animators' rule that a move "begins at the hips and propagates out to the extremities", and note that in recorded human motion the turning points of different body parts cluster in time without lining up exactly (**verified**, S12).

So the advice "hips, then chest, then arm, then hand, 2 to 4 frames each" is right about the *start* and the *stop*. At the *peak* it holds only loosely: the torso peaks early or together with the hand, while the arm parts peak together in no fixed order. Real athletes put 2 to 8 frames between the body's peak and the arm's; the Star Rail clips usually put 0 to 8, typically 2 (hips median -2).

### F2. The body is already slowing down when the hand is fastest

Speed of each part at the hand's fastest frame, as a share of that part's own top speed (M1, **verified**):

| Hips | Spine | Chest | Shoulder | Upper arm | Forearm | Hand |
|---|---|---|---|---|---|---|
| 0.60 [0.27 to 0.90] | 0.53 | 0.65 | 0.76 | 0.90 | 0.75 | 0.73 |

The torso is braking while the arm is at full speed. This is the "proximal part stops to support the next" idea from Motoume (S7). In a recipe it means: end the hips' strike segment 2 frames and the chest's 1 frame before the arm's contact key (in my test that gave 0.56 and 0.64).

### F3. Follow-through: how far each part carries on past contact

How far a part keeps turning past its contact pose, as a share of the turn it made in the strike (local, M1, **verified**):

| Part | Strike turn | Carries on | Share | Farthest point, frames after contact |
|---|---|---|---|---|
| Hips | 35° | 13° | **0.28** [0.07 to 1.0] | 6 |
| Chest | 15° | 6° | **0.34** | 3 |
| Shoulder | 21° | 14° | 0.83 | 5 |
| Upper arm | 30° | 19° | **0.56** [0.18 to 1.7] | 4 |
| Forearm | 27° | 26° | **1.03** | 7 |
| Hand (wrist) | 40° | 17° | **0.40** | 3 |
| Head | 30° | 10° | 0.32 | 5 |

In world terms the hand carries on about as far as it struck (share 1.17, farthest 6 frames after contact), because the body keeps turning under it.

This confirms A01 and A03's "carry the arm on by half to three quarters of the strike" for the upper arm (0.56) and shows the torso carries on much less (about a third).

### F4. Overshoot: optional, one swing, then still

"Overshoot" here means going past the pose the part finally rests in, then coming back (M2, **verified**):

| Part (local) | Strikes with overshoot over 2° | Size when it happens | Second swing back over 2° |
|---|---|---|---|
| Hips | 26 of 62 | 14° [8 to 23] | 31% |
| Chest | 23 of 61 | 10° [3 to 13] | 39% |
| Upper chest | 22 of 61 | 10° | 41% |
| Head | 33 of 57 | **18°** [10 to 28] | 55% |
| Shoulder | 29 of 67 | 10° | 38% |
| Upper arm | 29 of 58 | **25°** [8 to 37] | 41% |
| Forearm | 36 of 66 | **16°** [5 to 27] | 44% |
| Hand (wrist) | 34 of 63 | 9° [4 to 26] | 38% |

- About **half** of strikes have overshoot on any given part. The median over *all* strikes is only 0 to 5°.
- The overshoot peaks about **8 frames** after that part's fastest frame (3 to 11, depending on the part) (M2).
- The second swing back is typically 0°. Where both swings exist, the damping ratio is about 0.2 to 0.6 (M2), so any second swing is small.
- The project's `over` ease goes 10% past the target at 58% of its segment and arrives on the key (**verified** by the formula in `pose_lib.gd`, P1). On a 15-frame follow-through that is close to the measured pattern.
- One developer talk praises "one frame overshooting your frame and then pulling back" for power in 2D fighting-game frames (**verified** as a write-up, S11). In these 3D clips the swing past lasts several frames, not one.

**The head stays on the target.** In local terms the head overshoots in 33 of 57 strikes, but in world terms only in 22 of 61, and by less (11°). The neck turns back against the chest so the face ends steady (M2, **verified** that it happens; *why* is a **guess**).

### F5. Hit reactions: jolt at once, then one slow move home

From 24 hit clips (M4, **verified**; it agrees with A02's numbers, **reported**):

| | Light hit | Heavy hit | Stagger start |
|---|---|---|---|
| Fastest frame of hips and chest | 0 to 1 | 0 to 1 | 0 to 1 |
| Hips swing past the end pose | 0° | 0° | 17° (22% of the move) |
| Chest swings past (local) | 0.5° | 2° | 4° |
| Head swings past (local) | 10° | 18° | 11° |
| Second swing | none | none (upper arm 12°) | small |
| Head fastest after chest (world) | 0 frames | **2** frames | 0 frames |
| Calm after the jolt | 10 to 56 frames | 32 to 90 frames | 17 to 62 frames |

So: do not bounce the torso in light and heavy hits. The head may swing past its end pose once.

### F6. Hair, cloth and ribbons lag a little and swing once

From 282 loose-part cases (M3, **verified**, about half from Welt):

| | Hair | Skirt, coat, cloth | Ribbon, belt |
|---|---|---|---|
| First link starts after the body part it hangs from | 6 frames [0 to 13] | 2 [0 to 10] | 2 [0 to 9] |
| Each link further out | about the same time | **+1 frame** per link (later in 54%) | about the same |
| Swing | 18° (first link) to 66° (second) | 26° to 45°, more further out | 27° to 54° |
| Damping ratio | 0.4 to 0.5 | 0.4 to 0.5 | 0.4 |
| One full swing back and forth | 26 to 29 frames | 31 to 41 frames | 28 frames |
| Calm after the body's fastest frame | 37 to 44 frames | 41 to 72 frames, longer further out | 24 to 28 frames |

A02 measured hair and skirts lagging 4 frames [1 to 8] another way (**reported**). The project already swings some skirts and coats with Godot's spring bones (`game/battle/combatant_view.gd`, `content/presentation/*_cloth.tres`, P6). A damping ratio near 0.45 means one big swing and a swing back about a fifth as big. Hair and cloth belong to topic D01.

### F7. Arcs: what clean looks like in the data

Paths of the hand and weapon tip over the fast part plus 2 frames on each side (M5, **verified**):

| Measure | What it is | Hand | Weapon tip |
|---|---|---|---|
| **Off-plane** | How far the path leaves its best flat plane (root mean square), divided by the path length | 1.5% [0.8 to 2.3] | 2.0% [1.2 to 2.5] |
| **Bow** | The path's greatest distance from the straight line between its ends, divided by that line's length | 0.37 [0.23 to 0.66] | 0.62 [0.20 to 1.05] |
| **Bend spike (fast part)** | Where both steps are over a quarter of the fastest step: how much one frame's change of direction exceeds the average of its neighbours | median 6°, 90% under **26°** | median 6°, 90% under **20°** |
| **Reversal speed** | Where the path turns back (over 90° between frames), the smaller of the two steps | median 0.4 cm, 90% under 8 cm | median 0.75 cm, 90% under 11 cm |

- Swings stay close to one plane and bow clearly. A thrust can be nearly straight (A02, **reported**).
- **Direction reversals happen almost only when the part is nearly still**, at the end of the wind-up or the end of the follow-through. The few fast reversals are at contact (a rebound off the target) or between hits of a combo (M5).
- At 60 frames a second a fast blade turns 40 to 95° between two frames. That is the arc itself seen through few pictures, not a fault. Judge the *change* of bend (the spike), not the bend.
- To look by eye, show the path as a trail; Cascadeur's trajectory view draws one for any selected part over a chosen stretch of frames (**verified**, S16). A04 covers the in-game trail that fills the gaps between frames.

### F8. Recipes: the path between keys is not predictable from the numbers

- **Same-frame keys make the spacing jump.** The `slash` template (all parts keyed on the same frames) has a 3-frame fast part, a hand speed of 38 m/s and a step from one frame to the next up to 7.4 times the previous step. Star Rail strikes: fast part 5 frames typical (A03), steps typically 2.3 times the previous [1.8 to 3.3] (M5). The A06 timing gives 6 frames, 28 m/s and 1.7 (T1, **verified** in my rebuild).
- **The in-between path depends on how the angles are blended.** Recipes ease the x, y and z angles of each key separately (P1). Turning each joint the shortest way between the same keys gives a different path: up to 21 cm at the hand and 54 cm at the blade tip in the `slash` return, and over 10 cm in 12 of the slash's checks (each pair of keys, for each hand and the tip) (T2, **verified**). Neither is always shorter: in the return, the hand travels 0.44 m one way and 0.22 m the other.
- **No rule on the key numbers predicts it.** I tested "two or more axes change by more than 60°". Segments with no axis over 60° still differed by 10 cm or more in 45% of cases (T2, **verified**). So check the built path, and add a middle key (a "breakdown", a pose between two keys that sets the arc) where it wanders. `docs/pipeline/authoring-animations.md` already says this for blades: "add a key in the middle to choose another way" (P5).
- **A dent inside a 4-frame strike is invisible at 60 frames a second.** I planted a 30° elbow kink halfway through the slash's strike. At 60 a second the bend spike stayed at 0. At 240 a second, the amount of bend between steps went up and down 4 times instead of changing smoothly (T2, **verified**). The player sees 60 pictures, but the weapon trail (A04) and fast screens show more. Whether players notice is a **guess**.
- **Offsets did not break the arc in my tests.** The A01 offsets and the A06 timing both kept the fast-part bend spike at the blade tip under Star Rail's 90% line (5° and 17°). Both have a turn-back just before the strike while the tip moves 2 to 4 cm a frame, which is inside the Star Rail range (T1, **verified**).

### F9. What Lango says about drag, and what the clips show

Keith Lango warns that offsetting keys only gives overlap at the *end* of a move, and that weight comes from "drag during the move", which must be posed (**verified**, S10). I looked for that drag in the wrist: does it turn back while the arm starts, then snap through? In 84 strikes it turned *against* the snap in 40% and *with* it in 40% (M1). So Star Rail clips do not use a consistent wrist drag. Offsets are fine for polishing (Lango says so too) and the data supports them for the start and the stop.

## 3. Rules table

"Script" means a few lines of code on the built clip or on the recipe can check it. Section 5.3 gives the procedure. Numbers come from Star Rail medians unless the mark says guess.

| Rule | Numbers (60 per second) | Which moves | How to check | Source | Mark |
|---|---|---|---|---|---|
| 1. Start the body before the arm: the hips leave the wind-up first, then the torso, then the arm | "End of wait" key before arm contact: hips **12**, spine, chest, upper chest and neck **7 to 8**, head and shoulder **6**, upper arm **5**, forearm **4** | Attacks | Script: frame where each part's turn speed starts climbing; or read the recipe's key times | M1 | verified (medians; spread is wide) |
| 2. Do not force a chain at the peak | Shoulder, upper arm, forearm, hand and weapon: fastest frame within **2 frames** of the hand's. Hips and chest: the same frame or up to **8 frames earlier** (typical 2), not more than 2 frames later | Attacks | Script: frame of each part's top turn speed | M1, S1-S6 | verified |
| 3. Let the torso brake while the arm whips | At the hand's fastest frame, hips and chest at 30 to 90% of their own top speed (median 60%); upper arm 70% or more. In a recipe: hips contact key **2 frames** and chest **1 frame** before the arm's, ease `in` on the arm | Attacks | Script: speed at contact ÷ own top speed | M1, S7 | verified |
| 4. Follow through by the right share | Past the contact pose, as a share of the strike turn: torso **0.3 to 0.35**, upper arm **0.55**, forearm **about 1.0**, wrist **0.4**. Farthest point **3 to 7 frames** after contact | Attacks with a swing. A stab or block: less (A01, A03) | Script: angle from contact to farthest ÷ angle from start to contact | M1, A01, A03 | verified |
| 5. Stop in order, not all at once | At rest after the hand's fastest frame: torso **11 to 16**, weapon hand **14**, head **18**, upper arm **19**, forearm **20**. Spread from first to last of hips, chest, head, upper arm, forearm and hand: typically **20 frames** [12 to 34]; under 6 in only 5% of strikes | Attacks | Script: last frame each part is more than 1° (or 5% of its move) from its held pose | M1 | verified |
| 6. Lock the weapon early; let the elbow and shoulder finish | Weapon hand farthest at **+3**, at rest **+14**; upper arm and forearm settle until **+19 to +20** | Weapon attacks | Script as rule 5 | M1 | verified |
| 7. Overshoot at most once, and only where it helps | Optional (about half of real strikes). Size when used, median [middle half]: upper arm **25°** [8 to 37], forearm **16°** [5 to 27], wrist **9°** [4 to 26], head **18°** [10 to 28], chest and upper chest **10°** [3 to 18], hips 14° [8 to 23]. Peak about **8 frames** after that part's fastest frame | Attacks | Script: angle past the held pose along the direction of travel | M2 | verified |
| 8. No second visible bounce | Second swing back **under 2°** (typical: 0; the head's median is 2°); damping ratio 0.2 to 0.6 | Attacks, hits | Script: largest swing back after the overshoot | M2 | verified |
| 9. Build overshoot as "farthest, then settle back" | Follow-through key 10 to 15% past the held pose, then a key **10 to 15 frames** later on the held pose (`inout`). Or `over` on a follow-through segment of **10 frames or more**. Not `over` on the contact key | Attacks | Read the recipe | M2, P1 | guess (timing from M2) |
| 10. Keep the head on the target | When the chest swings past, turn the head back. Head world overshoot **11° or less**, in about a third of strikes | Attacks | Script: head world turn past its held pose | M2 | verified (that it happens) |
| 11. Do not bounce the torso when hit | Light and heavy hits: hips **0°**, chest **0.5 to 2°** past the end pose. Head may pass once by **10 to 18°**. Stagger start: hips up to 17° | Hits, stagger | Script: overshoot of hips and chest | M4, A02 | verified |
| 12. In a heavy hit, the head arrives after the chest | Head fastest **2 frames** after chest (world); light hit and stagger: same frame | Hits | Script | M4, A02 | verified |
| 13. Let hits calm slowly | Light **10 to 56** frames, heavy **32 to 90** | Hits | Script: frames until all parts stay still | M4 | verified |
| 14. Loose parts lag a little and swing once | First link **2 to 6 frames** after its body part; **+1 frame** per link outward (cloth); damping ratio **0.4 to 0.5**; calm **25 to 70 frames** (ribbons soonest, long skirts last) | Hair, cloth, ribbons | Script on built clip, or by eye | M3, A02 | verified (half the data is Welt) |
| 15. Keep each swing close to one plane | Off-plane **2.5% or less** of the path length (Star Rail hand 1.5%, tip 2.0%) | Swings | Script: best-fit plane of the hand or tip path | M5 | verified |
| 16. Give swings a real bow | Bow **0.2 to 0.7** (hand), **0.2 to 1.0** (tip). Under 0.1 only for thrusts and straight punches | Swings | Script: greatest distance from the straight line ÷ its length | M5, A02 | verified |
| 17. No bend inside the fast part | Bend spike where both steps exceed a quarter of the fastest step: **26° or less** (hand), **20° or less** (tip) | Attacks | Script (section 5.3) | M5 | verified (90% of Star Rail) |
| 18. Turn back only when nearly still | A turn over 90° between frames only where the part moves under **about 1 cm a frame** (0.6 m/s), or right at contact | Attacks | Script | M5 | verified (Star Rail median 0.4 to 0.75 cm) |
| 19. Check arcs on the built clip, not on key numbers | Recipe paths can differ by **up to 54 cm** at the tip from the shortest turn. Where the path wanders, add a middle key | Recipes | Script or trail picture on the built clip | T2, P5 | verified |
| 20. For recipes, also check at 240 per second | Inside one strike the bend between steps rises and falls smoothly: it switches between growing and shrinking **2 times or fewer** | Recipes | Script: build at 240 a second | T2 | verified (that it finds dents); guess (that players see them) |
| 21. Keep the wrist within the lint limit | Wrist angles **60° or less** | Recipes | `tools/anim/lint_recipe.py` | P3 | verified |

## 4. Symptoms table

| What looks wrong | Likely cause | Fix |
|---|---|---|
| Doll or robot: the whole body starts and stops on one frame | All parts keyed at the same times | Rules 1 and 5. Lint already prints a note for this (P3) |
| The arm swings but the body looks frozen, or the body spins like a top | The torso does not brake, or does not lead | Rule 3: hips contact key 2 frames and chest 1 frame early, ease `in` on the arm |
| The hit stops dead, as if against a wall | No follow-through | Rule 4 |
| Jelly: the body wobbles after the strike | Overshoot on the torso, or a second bounce | Rules 7, 8, 11. Remove the torso overshoot; one slow move home |
| The weapon trembles or drifts at the end | Hand keyed last and with overshoot | Rule 6: lock the weapon pose early; let the elbow settle |
| The head bobbles after the hit | Head overshoot not countered | Rule 10 |
| Floaty: everything eases on and on | No clear rest; every part still moving at the end of the hold | Rule 5: every part at rest by about 20 frames after contact, then a still or drifting hold (A03) |
| Hair or cloth moves like wood | No lag behind the body | Rule 14: 2 to 6 frames lag, more further out |
| Hair or cloth keeps swinging | Damping too low | Rule 14: damping about 0.45, calm by 25 to 70 frames |
| The blade's path zig-zags or kinks | A bend inside the fast part, often from offset keys | Rule 17: compare the tip path; move the hand's keys closer to the forearm's |
| A hitch just before the strike | The path turns back while still moving fast | Rule 18: let the wind-up come nearly to a stop, or round the turn with a key |
| The hand swirls or loops on the way home | The eased x, y, z angles take a detour between two far-apart keys | Rule 19: add a middle key; look at the built path |
| The sword trail is a straight strip | Too few frames in the strike for the trail | A04's arc fill (not an animation fault) |

## 5. Worked example: the slash with A06 timing

This is the repo's `slash` template (`.claude/skills/animate-moves/templates/slash.json`) with the same poses and new key times. Changes to angles: the follow-through of the arm, forearm and head goes 15% (head 10%) further and then settles back; the body keeps easing on by 10%; the hold drifts 3% more; the wrist is capped at 60°. The full recipe is in the shared project folder (see Sources, T1).

### 5.1 Key frames per body part

Contact (the arm's contact key) is frame 37. Ease word of each key in brackets.

| Part | Wind-up reached (`out`) | End of wait (`inout`) | Contact (`in`) | Farthest (`out`) | Settled (`inout`) | End of hold (`inout`) | Home (`inout`) |
|---|---|---|---|---|---|---|---|
| Hips (turn and position) | 20 | **24** | **35** | 41 | 52 | 66 | 98 |
| Spine, chest | 21 | **29** | 36 | 40 | 48 | 66 | 99 |
| Upper chest | 22 | 29 | 37 | 42 | 52 | 67 | 100 |
| Neck | 22 | 30 | 37 | 42 | 52 (settles back) | 67 | 96 |
| Right shoulder | 22 | 30 | 37 | 42 | 50 | 68 | 101 |
| Right upper arm | 23 | **32** | 37 | 41 (+15%) | **56** (settles back) | 70 | 102 |
| Right forearm | 23 | **33** | 37 | 43 (+15%) | **57** (settles back) | 71 | 103 |
| Right hand (wrist) | 23 | 31 | 37 | 40 | 51 | 71 | 104 |
| Head | 21 | 30 | 38 | 42 (+10%) | 55 (settles back) | 72 | **96** (leads home) |
| Left arm (free arm) | 22 | 31 | 38 | 43 | 53 | 70 | 102 |

Example values for the right upper arm (degrees x, y, z): wind-up (-22, 0, -70), end of wait (-25, 0, -74), contact (-22, 74, 0), farthest (42.4, 113.1, 0), settled (34, 108, 0), end of hold (35.7, 109, 0), home (-4, 0, 54).

### 5.2 What it does, measured

Built on Saber's skeleton with my Python rebuild of the recipe maths (T1). The game freezes the picture for its hit stop on top of this.

| | Template | A06 example | Star Rail |
|---|---|---|---|
| Hand top speed | 38 m/s | **28 m/s** | about 27 (basic attacks, first pass) |
| Fast part (hand above a quarter of its top speed) | 3 frames | **6** | 5 typical (A03) |
| Largest one-frame hand jump, measured from the hips | 0.64 m | **0.46 m** | attacks typically 0.25 to 0.5 m (first pass) |
| Largest step ÷ previous step | 7.4 | **1.7** | 2.3 [1.8 to 3.3] |
| Hips and chest speed at contact ÷ their top speed | 1.00 and 1.00 | **0.56 and 0.64** | 0.60 and 0.65 |
| Bend spike at the blade tip (fast part) | 8° | **17°** | 90% under 20° |
| Upper arm and forearm overshoot | 0° and 5° | **9° and 9°** | about half of strikes, 16 to 25° when present |
| Lint (`lint_recipe.py --moment basic`) | 0 FAIL, 1 WARN (wrist 80°) | **0 FAIL, 0 WARN** | |

The hips start moving earlier than the key table suggests (their turn begins right after the wind-up), and the upper arm and forearm come to rest last, as in Star Rail. The blade tip turns back just before the strike while it still moves about 2 cm a frame; that is inside the Star Rail range (rule 18). No one has looked at this version in the game yet.

### 5.3 How to check a clip from data (for a script)

Sample the built clip at 60 frames a second (and at 240 for recipes). For each strike:

1. **Strike frame:** the frame where the striking hand moves fastest relative to the hips.
2. **Turn speed** of each part: the angle between its rotation on one frame and the next. Use the local rotation for recipe parts.
3. **Start:** walk back from the part's fastest frame (within 20 frames before the strike) while its speed keeps falling. Compare with rule 1.
4. **Fastest frame:** compare with rule 2.
5. **Held pose:** the first frame after the fastest where the part turns less than 0.5° a frame for 6 frames in a row. **At rest:** the last frame more than 1° (or 5% of its move) away from the held pose. Compare with rules 5 and 6.
6. **Overshoot:** take the turn from the held pose back to the start pose as the direction. Overshoot is the greatest turn the other way between the fastest frame and the held pose. Rules 7 to 9.
7. **Arc:** take the hand and weapon-tip positions from 2 frames before to 2 frames after the fast part. Fit a plane (off-plane, rule 15), measure the bow (rule 16), and compute the change of direction between each pair of steps. Where both steps are over a quarter of the fastest step, a bend spike is that change minus the average of its two neighbours (rule 17). Wherever a change exceeds 90°, the smaller step must be under about 1 cm (rule 18).
8. **Recipes only:** repeat step 7 at 240 a second; inside the strike the bend between steps should grow and shrink smoothly, switching at most twice (rule 20).

My scripts that do this are in the shared project folder (Sources, M1 to T2). They read the repo's files and change nothing.

### 5.4 Second example: a light hit, from the measured clips

| When | What happens | Numbers (median of 8 clips) |
|---|---|---|
| Frame 0 to 1 | Jolt: hips, chest and head reach full speed at once | Hips turn about 27°, chest about 11° (local) |
| Same frame | Head is fastest on the chest's frame (heavy hit: 2 frames after) | |
| After the jolt | Hips and chest go straight to their end pose, no swing past | Hips 0°, chest 0.5° past |
| After the jolt | The head swings past its end pose once, no second swing | About 10° |
| Frame 10 to 56 | One slow move into the end pose | Chest calm by about frame 10, head by about 56 |

## 6. Unknown or disputed

- **"Hips first, hand last".** Animators teach it (S12, S17), and developers describe the force passing up the body (S7, S9). The Star Rail clips show it clearly for the start and the stop, loosely at the peak (torso early or together), and not at all between neighbouring arm parts (M1). Sports science shows the same loose peak order (S2-S4) but with a bigger gap between body and arm (S1, S4, S6). Our clips may compress that gap for a snappier look; that is a **guess**. This also explains why the first pass found "no order" (it looked only at peaks).
- **Hand or weapon last to stop.** A01 (step 4 of section 5.3) puts the hand 12 frames after contact, last of all. The clips settle the weapon hand at about 14 frames, before the upper arm and forearm (19 to 20). I suggest following the clips. Whether this is a deliberate readability choice by HoYoverse is a **guess**: I found no HoYoverse statement on overlap, overshoot or follow-through (searched in English, Japanese and Chinese).
- **The spread is wide.** Every number has a middle half that spans many frames. Treat the medians as a starting point, not a law.
- **Where to put `over`.** The repo's guide shows `over` on the strike key (P5). The clips carry on past contact and then settle back, so I put the overshoot on the follow-through instead (rule 9). Nobody has compared both in the game.
- **Drag.** Lango says weight needs drag posed *during* the move (S10). The clips show no consistent wrist drag (F9). Posing drag may still help a hand-made recipe; untested.
- **Loose parts.** Half the cases are Welt's coat and hair, and these are baked into the clips; Star Rail may also simulate some at run time. The spring settings that give damping 0.45 in Godot were not tested.
- **Not run in Godot.** My recipe rebuild matches `pose_lib.gd`'s formulas and the clip reader matches the first-pass Godot numbers, but leg IK, hand placement, body clearance and the in-game camera were left out. Speeds depend on the skeleton (Saber is small).
- **Sub-frame dents.** A dent inside a 4-frame strike only shows above 60 pictures a second or in the trail. Whether it matters on the player's screen is a **guess**.
- **Strikes chosen by a script.** My thresholds (5 m/s, 30% of the clip's top speed) include some slower secondary strikes and 17 ultimate strikes. The catalogue attacks alone show the same pattern (F1).
- **How this fits the other reports done the same day.** A08 asks the chest to carry on 15 to 75% of its strike turn (about 35%) and finds the hand nearly still 5 to 18 frames after contact (median 9), and that 36 of 48 Star Rail strikes do not bounce back off the target (**reported**, A08). That agrees with F3, rule 6 and rule 7. B01 found Welt's hair and coat peaking on the same frame as his arm in one basic attack (**reported**, B01); my F6 measures the lag from the head or spine they hang from, over many clips, and finds 0 to 13 frames (hair median 6). B01 also notes that Archer's, Saber's, Mydei's and Phainon's hair and skirt chains were mostly left out at import, so loose-part numbers are only complete for Welt (**reported**, B01), which matches the Welt share in M3.
- **Could not find:** frame or millisecond timings for kendo or sword cuts (two kendo papers report only percentages, S20), Godot's `SpringBoneSimulator3D` page body (the documentation site was not reachable from my tools), and the Blender motion-path manual (its site refused my tool).

**Corrections to the current guide**

| File and line | It says | Change to |
|---|---|---|
| `animate-moves/references/rules.md` line 34 | Parts need not start together; offset 2-4 frames only if it looks like a doll | Starts and stops are spread (rules 1 and 5); at the peak the arm parts come within 2 frames and the torso early or together (rule 2) |
| `rules.md` line 35 | Loose parts go 5-15° past, settle in 10-20 frames (guess) | Loose parts swing 18 to 66°, lag 2 to 6 frames, calm in 25 to 70 (rule 14). Body follow-through: rule 4 |
| `rules.md` line 36 | Overshoot 5-10 percent; `over` does about 10 (guess) | About half of strikes; sizes in rule 7; one swing (rule 8). `over` gives 10% of its segment (verified) |
| `docs/pipeline/authoring-animations.md`, easing example | `over` on the strike key | `over` on the follow-through, or a settle-back key (rule 9) |
| A01, section 5.3 step 4 | Hand +12 frames, last | Weapon hand at rest before the upper arm and forearm (rule 6) |

## 7. Sources

All web pages were read on 2026-12-23.

**Sports science and research**

| # | Source | Used in | Mark |
|---|---|---|---|
| S1 | Leenen, van Trigt, Hoozemans, Veeger, "Fastball pitching performance only slightly decreases after mobility impediment of the pelvis and trunk", *Frontiers in Sports and Active Living* 4:1044616, 2022: https://pmc.ncbi.nlm.nih.gov/articles/PMC9727238/ | F1 | verified |
| S2 | Scarborough, Colón, Linderman, Berkson, "Comparison of Kinematic Sequences During Curveball and Fastball Baseball Pitches", *Front. Sports Act. Living* 3:699251, 2021: https://www.frontiersin.org/articles/10.3389/fspor.2021.699251/pdf | F1 | verified |
| S3 | Scarborough, Leonard, Mayer, Oh, Berkson, "The Association of Baseball Pitch Delivery and Kinematic Sequence on Stresses at the Shoulder and Elbow Joints", *J Sports Sci Med* 20(1):94-100, 2021: https://pmc.ncbi.nlm.nih.gov/articles/PMC7919348 | F1 | verified |
| S4 | "Uncovering the hidden mechanics of upper body rotations in tennis serves using wearable sensors on Dutch professional players", *Front. Sports Act. Living*, 2024: https://www.frontiersin.org/articles/10.3389/fspor.2024.1463299/full | F1 | verified |
| S5 | VencesBrito, Rodrigues Ferreira, Cortes, Fernandes, Pezarat-Correia, "Kinematic and electromyographic analyses of a karate punch", *J Electromyogr Kinesiol*, 2011: https://dspace.uevora.pt/rdpc/bitstream/10174/10609/1/Brito_Fernandes_2011_21_1023_JEKinesiology_Kinematic-and-electromyographic-analyses-of-a-karate-punch.pdf | F1 | verified |
| S6 | Stull and Barham, "An Analysis of Movement Patterns Utilized by Different Styles in the Karate Reverse Punch in Front Stance", ISBS proceedings: https://ojs.ub.uni-konstanz.de/cpa/article/view/1805/1678 | F1 | verified |
| S12 | Coleman, Bibliowicz, Singh, Gleicher, "Staggered Poses", Symposium on Computer Animation, 2008: https://research.cs.wisc.edu/graphics/Papers/Gleicher/Mocap/splayedSca08Final.pdf | F1 | verified |
| S13 | Wang, Drucker, Agrawala, Cohen, "The Cartoon Animation Filter", SIGGRAPH 2006: https://grail.cs.washington.edu/wp-content/uploads/2015/08/wang-2006-tca.pdf | background: a filter that adds anticipation and overshoot to any curve (for topic E02) | verified |
| S14 | Daniel Holden, "Spring-It-On: The Game Developer's Spring-Roll-Call", 2021: https://theorangeduck.com/page/spring-roll-call | damping ratio definition | verified |
| S15 | Balasubramanian, Melendez-Calderon, Roby-Brami, Burdet, "On the analysis of movement smoothness", *J NeuroEng Rehabil* 12:112, 2015: https://pmc.ncbi.nlm.nih.gov/articles/PMC4674971 | background: smoothness scores for speed curves (for topic E04) | verified |
| S20 | Murase et al., kendo strike papers (2017 and 2020): https://www.jstage.jst.go.jp/article/ijshs/15/0/15_201611/_article/-char/en and https://core.ac.uk/download/327693995.pdf | no millisecond timings found | verified |

**Developers and animators**

| # | Source | Used in | Mark |
|---|---|---|---|
| S7 | Famitsu, report of Koji Motoume (Bandai Namco Studios), CEDEC 2013, 26 August 2013 (Japanese): https://www.famitsu.com/news/201308/26038928.html | F1, F2 | verified (press report of a talk) |
| S8 | CGWORLD, Koji Motoume with a Muay Thai fighter on kicks, 8 September 2016 (Japanese): https://cgworld.jp/interview/201608-bandainamco-2.html | background (force chain from the planted foot) | verified |
| S9 | Jonathan Cooper, "The 12 principles of animation in video games", Game Developer, 13 May 2019: https://www.gamedeveloper.com/production/the-12-principles-of-animation-in-video-games | F1 | verified |
| S10 | Keith Lango, "Offset Keys vs. Changing Shapes", 12 February 2009: https://keithlango.blogspot.com/2009/02/ | F9 | verified |
| S11 | 80 Level on Mariel Cartwright's GDC 2014 Skullgirls talk, 28 March 2020: https://80.lv/articles/tips-on-making-fluid-and-powerful-animations | F4 | verified (write-up of a talk) |
| S16 | Cascadeur help, Trajectories: https://cascadeur.com/help/tools/animation_tools/trajectories | F7 | verified |
| S17 | "Successive Breaking of Joints" (quoting *Animation: The Basic Principles*): https://brianlemay.com/Pages/animationschool/animation/1stsemesteranimation/successivebreaking.html | section 6 | reported |
| S18 | Christopher Totten, "12 principles for game animation", Game Developer, 2 December 2021: https://gamedeveloper.com/blogs/12-principles-for-game-animation | background (keep attack follow-through frames few but strong) | verified |
| S19 | HoYoLAB, Zenless Zone Zero 1.4 "Hoshimi Miyabi: Behind the Scenes": https://www.hoyolab.com/article/35641363 | searched for HoYoverse statements; none on overlap | verified |

**This project's files** (commit `daf6986`, verified)

- **P1** `tools/anim/pose_lib.gd`: ease formulas (`over` = "back" ease with 1.70158), per-axis easing, `solve()`.
- **P2** `.claude/skills/animate-moves/templates/*.json`.
- **P3** `tools/anim/lint_recipe.py` (run on the template and the example).
- **P4** `.claude/skills/animate-moves/references/rules.md`, lines 34 to 36.
- **P5** `docs/pipeline/authoring-animations.md`, easing section.
- **P6** `game/battle/combatant_view.gd` (weapon holder, spring-bone skirts), `content/skins/saber_default.tres`, `phainon_default.tres`, `welt_default.tres`, `assets/weapons/*/*.tscn` (`Muzzle` markers), `content/shared_moves/catalog.tres`.
- Sister reports: A01, A02, A03, A04, A08 and B01 in `results/`, and `first-pass/our-clips-measured.md`.

**My measurements and tests.** Scripts, raw data and the example recipe are in the shared project folder under `research/A06 arcs overlap settle/` (`scripts/`, `data/`). They are not in the repository. Run them with `GAMEBOY_REPO` set to the repository path; they need Python 3 and numpy only.

| # | What | Script |
|---|---|---|
| M0 | Clip reader and forward kinematics, checked against the first-pass Godot numbers | `gdres.py`, `anims.py`, `glbskel.py`, `fk.py` |
| M1 | Start, fastest, at-rest frames, braking and follow-through, 74 strikes | `measure.py`, `summarize.py`, `summarize2.py` |
| M2 | Overshoot past the held pose, second swing, damping | `measure.py` |
| M3 | Hair, cloth and ribbon lag and swing, 282 cases | `secondary.py` |
| M4 | Hit reactions, 24 clips | `hits.py` |
| M5 | Arc measures and reversals | `measure.py`, `reversals.py` |
| T1 | Recipe rebuild on Saber's skeleton: template, A01 offsets, A06 timing, worked example | `recipe.py`, `experiments.py`, `example.py`, `data/A06_example_slash.json` |
| T2 | Per-axis easing against shortest turn; planted dent; key-number rule | `arc_tests.py`, `detours.py`, `detour_rule.py` |

**Related topics:** A01 (stiffness), A02 (the 12 principles), A03 (timing and easing), A04 (showing speed, trails), A05 (poses), A08 (weight), A09 (joining clips), D01 (hair and cloth), E02 (code that polishes poses), E04 (scoring quality).
