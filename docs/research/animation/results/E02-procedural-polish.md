# E02: Code that polishes rough poses automatically

Researched and tested on 2026-12-23 against commit `d1637f9`. Every web source was opened on that date. **Every frame number is at 60 frames per second** (seconds = frames ÷ 60). Godot could not run in my workspace, so every test rebuilt the repo's recipe maths in Python (section 7, T0) and nothing was looked at on screen.

## 1. Read this first

1. **The answer:** polish a rough recipe by **moving and adding its keys with a script**, not by filtering the finished curve. A small script that (a) spreads each body part's key times around the hit and (b) splits the arm and head follow-through into "a little past, then settle" keys gives the timing that A06 measured in Star Rail. Springs, noise, stretch and filters belong either **in the game, on top of clips** (hit wobble, idle start offset, cloth, head turn; most of these already exist) or **only on imported clips** (jitter cleanup).
2. **How sure:** sure that the script reproduces A06's hand-made slash timing (hand 28.4 m/s against A06's 28; torso braking at contact; upper arm 9° past its held pose; 0 lint failures on 3 templates). Sure that a plain spring added after the hit is wrong for recipes (the forearm swung 57° to 174° past its pose). Not sure how any of it looks in the game, because nobody has watched it.
3. **Try first:** run `results/E02-scripts/tool/polish_recipe.py` on `.claude/skills/animate-moves/templates/slash.json`, run `tools/anim/lint_recipe.py` on the result, build both versions and compare their picture strips.

## 2. Findings

### Words used here

| Word | Meaning |
|---|---|
| **Recipe** | The project's small JSON file of key poses for one move (`docs/pipeline/authoring-animations.md`) |
| **Key** | One body part's pose at one time in a recipe |
| **Channel** | One body part in a recipe, like `R_UpperArm` (right upper arm) or `Hips_pos` (where the hips are) |
| **Bake** | Work the clip out ahead of time and store it, so the game only plays it back |
| **Run time** | While the game runs, computed fresh every frame |
| **Ease** | How the speed changes between two keys (slow start, fast end and so on) |
| **Contact** | The key where the strike lands. Here: the striking arm's fastest key |
| **Stagger** (per-part delay) | Moving each body part's key times a few frames earlier or later than the others |
| **Overshoot** | A part going past the pose it will rest in, then coming back |
| **Settle** | A part calming into its held pose. "At rest" = within 1° (or 5% of its move) of it |
| **Spring** | Maths that makes a value chase a target like a weight on a spring: it can lag, swing past and calm down |
| **Damping ratio (ζ, "zeta")** | How fast a spring calms. 1 = no swing past; 0.6 = one swing past of about 9%, then almost still; 0.3 = several swings |
| **Frequency (f)** | How fast a spring swings, in swings per second (Hz). Higher = snappier and calmer sooner |
| **Filter** | Maths that reshapes a whole curve at once, for example to smooth out shaking |
| **Jitter** | Small fast shaking, typical of motion made by AI or taken from video |
| **Low-pass filter** | A filter that keeps slow changes and removes fast ones. Gaussian and Butterworth are two common kinds |
| **Quaternion** | The four numbers Godot uses to store one turn of a bone |
| **Lint** | `tools/anim/lint_recipe.py`, the project's script that checks a recipe for faults before it is built |
| **Bend spike** | A06's measure of a kink in the weapon-tip path: how much one frame's change of direction is bigger than its neighbours' |
| **Skeleton modifier** | A Godot node (`SkeletonModifier3D`) that changes bone poses every frame after the clip has played. The project already uses three kinds, with a slot kept for a fourth |
| **Hit-stop** | The freeze of both fighters for a few frames when a hit lands. The game does it, not the clip |

### 2.1 What the project already does (read in the code)

The brief says recipes "cannot yet set easing per key". **That is out of date.** `tools/anim/pose_lib.gd` already has (**verified**, P1):

- **Seven ease words per key:** `linear`, `in`, `out`, `inout`, `snap`, `over`, `hold`. `in` and `out` use power 3, `snap` power 6, `over` is the standard "back" curve with constant 1.70158 (10% past the target), `hold` jumps on the key. A recipe with any ease word is baked at 60 frames a second, and two equal keys in a row stay perfectly still.
- **Hand placement with arcs:** for `R_HandPos` and friends, the fist travels "an arc round the shoulder" (direction turned smoothly, distance blended) and is bent forward where it would cross the head or chest. The elbow and wrist are chosen for the whole clip at once so they never flip (`tools/anim/arm_path.gd`, **verified**, P2). This is the project's existing arc smoothing.
- **Body clearance:** arms pushed out of the body at bake time, faded over 0.15 s (P3).

While the game runs, `game/battle/combatant_view.gd` already stacks skeleton modifiers in a fixed order: **clip-switch fade** (`pose_inertializer.gd`), **head turn** (`head_look.gd`), a reserved **squash** slot, then **cloth springs** (Godot's `SpringBoneSimulator3D`). Every one advances only when the fighter's own clock does, so the hit-stop freezes them too. A hit also shakes, squashes and knocks back the whole model, with numbers in `content/presentation/feedback.tres` (**verified**, P4 to P7).

So the missing pieces are: per-part delay, a settle step, a breathing layer, jitter cleanup for imported clips, a run-time hit wobble, and stretch.

### 2.2 The whole menu in one table

"Tested" means I ran it in the scratch rebuild (section 7). The verdict is mine.

| Technique | What it does | Formula (section) | Verdict | Where |
|---|---|---|---|---|
| **Stagger** | Body leaves first, arm last; parts stop in order | key time shifts (2.3) | **Use** on attacks. Tested | Bake (edit the recipe) |
| **Settle keys** | "A little past, then settle" per part at its own frame | extra keys (2.4) | **Use** on arms, neck, head. Tested | Bake |
| **Ease words** | Speed shape between keys | Penner curves (2.4) | **Already built**; `over` = 10% | Bake |
| **Spring after contact** | The part keeps its strike speed and springs to the pose | second-order spring (2.4) | **Do not use** on recipes: huge overshoot. Tested | - |
| **Godot `TRANS_SPRING`** | Tween curve that wobbles at the end | Godot source (2.4) | Not for bodies: 3 swings. Tested | - |
| **Cartoon animation filter** | Adds a small pull-back before and swing past after every change | Wang et al. (2.5) | Only for flat imported clips. Tested | Bake |
| **Arc check + middle key** | Finds a wandering path and adds a key | A06 rules 15 to 20 (2.6) | **Use** (A06's method); no blind fix found | Bake |
| **Makima interpolation** (new in Godot 4.8) | Smooth curve with less overshoot | Godot docs (2.6) | Helps holds only with 3 equal keys. Tested | Bake |
| **Low-pass smoothing** (Gaussian, Butterworth) | Removes fast wiggles | (2.9) | **Never on attacks**: strike loses 26 to 44% of its speed. Tested | - |
| **One Euro filter** | Smooths slow parts hard, fast parts little | Casiez et al. (2.9) | **Use** to clean imported or AI clips. Tested | Bake |
| **Breathing layer** | Small out-of-step chest, shoulder, arm motion | half-cosines (2.7) | **Use** for idles; loop closes exactly. Tested | Bake |
| **Idle start offset** | Each fighter starts its idle at a different moment | A10 | **Use** (one line, A10) | Run time |
| **Hit wobble** | The head swings once and the chest jolts when hit | damped spring (2.10) | **Try**: numbers tested, look untested | Run time |
| **Arm stretch** | Arm 1.2 times longer for one frame | A04 (2.8) | Only special hits; rule below | Bake (track) |
| **Smear, afterimage** | Stretched shapes and copies | A04 | Effects, not motion; see A04 | Run time |

### 2.3 Per-part delay (stagger): the method and the test

**What animators and researchers say.** Moves start at the hips and pass out to the hands, and parts do not stop together (Disney, quoted in S7 and S8). Neff and Fiume built a "succession" edit that shifts each joint's start by its place in the chain: the next joint by *t*, the one after by 2*t*, and so on (**verified**, S6). Coleman and colleagues let each body part reach its key value a little before or after the pose time and bound that by 0.25 s; they report that the turning points of natural human motion cluster within about 0.5 s (**verified**, S8). Maya and Blender tools that add overlap automatically exist and bake keys you can edit: Overlapper (S19), AnimPolish (delay and drag per chain, S18). None gives frame numbers I could use.

**Where the numbers come from.** A06 measured 74 Star Rail strikes and gave the frames (A06 rules 1, 3, 5). Its worked example spread the `slash` template by hand. I turned that hand edit into a rule a script can apply to any recipe written in the templates' six beats (wind-up, wait, contact, follow-through, end of hold, home):

1. **Find contact:** the key of the striking arm (`R_UpperArm`) reached at the highest angle per second.
2. **Keep the arm's strike as written.** Let *g* = frames from the arm's wait key to its contact key. The arm parts keep *g*.
3. **Move the other wait keys earlier:** hips *g* + 7 frames before contact, spine, chest and upper chest *g* + 3, neck *g* + 2, head and the free arm *g* + 1. The striking shoulder, upper arm, forearm and wrist keep *g*.
4. **Contact keys:** hips 2 frames early, spine and chest 1 frame early, head and free arm 1 frame late. Give the hips, spine and chest `inout` on their contact key so they brake while the arm whips (A06 rule 3).
5. **After contact:** follow-through +3 to +6 frames (torso least, forearm most), end of hold +2 to +6, home: torso and head 3 to 6 frames **early**, arm 1 to 4 frames late.

The full table is in `polish_recipe.py` (section 7). Results on Saber's skeleton (**tested**, T4b, T1b):

| Template | Version | Hand top speed (m/s) | Fast part (frames) | Largest one-frame hand jump (m) | Largest step ÷ previous step | Hips / chest speed at contact ÷ own top |
|---|---|---|---|---|---|---|
| slash | as in the repo | 38.2 | 3 | 0.64 | 7.4 | 1.00 / 1.00 |
| slash | **stagger** | **28.4** | 4 | 0.47 | **1.8** | **0.55 / 0.34** |
| slash | A06's hand edit (for comparison, reported) | 28 | 6 | 0.46 | 1.7 | 0.56 / 0.64 |
| overhead chop | as in the repo | 26.2 | 3 | 0.44 | 5.2 | 0.99 / 0.98 |
| overhead chop | stagger | 17.7 | 7 | 0.29 | 1.6 | 0.41 / 0.25 |
| punch | as in the repo | 23.5 | 2 | 0.39 | 3.8 | 1.00 / 1.00 |
| punch | stagger | 13.6 | 6 | 0.23 | 2.1 | 0.11 / 0.14 |

Star Rail for comparison (A06, A03, first pass): hand about 27 m/s in basic attacks, fast part about 5 frames, step ratio 2.3 [1.8 to 3.3], hips and chest at 0.60 and 0.65 of their top speed at contact.

What this shows:
- On the slash, the script lands on A06's hand-made numbers. The hand's fastest frame stays on frame 36; on the chop and the punch it moved by 1 frame (50 to 51, 24 to 23) (T4d). The game reads hit times from stored hit marks (`content/clip_marks/`, written by `tools/anim/detect_hits.gd`), so run that again after polishing.
- **It also slows the hand.** The chop lost 32% and the punch 42% of its hand speed (measured from the hips), because the torso now carries less of the motion at contact. Keeping `in` on the torso's contact key gave back only 2 to 4 m/s (T1b). So a script cannot judge this alone: check the hand speed after staggering (rule 3).
- The weapon tip path stayed clean: the bend spike inside the fast part was 1 to 12° (A06's limit: 20°). The template slash's tip turned back at contact while moving 42 cm a frame; the polished one turns back only at 2.2 cm a frame, just before the strike. The polished punch turns back at 5.2 cm a frame in its wind-up and at 7.2 cm two frames after contact (a rebound). A06 rule 18 asks for about 1 cm except at contact; Star Rail's 90% line is 8 to 11 cm (T4d).

**Not for hits.** A06 found that hit reactions jolt all parts on frames 0 to 1; only the head arrives 2 frames after the chest in heavy hits (A06 rules 11 and 12). So hits get no stagger except that one.

### 2.4 Overshoot and settle: four ways, tested

**Way 1: the existing `over` ease.** It is Robert Penner's "back out" curve (Godot uses the same maths, credited to Penner in its source, S14): *e(u) = 1 + (s+1)(u−1)³ + s(u−1)²*, with *u* from 0 to 1 across the segment. With *s* = 1.70158 it goes **10.0% past the target at 58% of the segment and comes back once, with no second swing**, and it starts fast (slope 4.7, against 3 for `out`) (**tested**, T6). That matches A06 rules 7 and 8 (one swing, no second visible bounce). If the project ever wants other sizes, these constants give them (**tested**, T6):

| Overshoot | 5% | 10% | 15% | 20% | 25% |
|---|---|---|---|---|---|
| Back constant *s* | 1.1653 | 1.7015 | 2.1643 | 2.5924 | 3.0000 |
| Peak at share of segment | 0.64 | 0.58 | 0.54 | 0.52 | 0.50 |

**Way 2: Godot's `TRANS_SPRING`** (for tweens) wobbles three times: 8.4% past, 2.8% short, 0.9% past (**tested** from the 4.8 source, S14). On a 100° move the second swing is 2.8°, above A06's 2° limit. Fine for UI, not for bodies.

**Way 3: a spring after contact (rejected).** The idea: from the contact frame on, let a spring chase the recipe curve, starting with the part's own strike speed, so it "carries on" and settles by itself, and give each part its own frequency so they stop in order. I used the second-order system popularised by the t3ssel8r video (S3 to S5):

*y + k1·y′ + k2·y″ = x + k3·x′*, with *k1 = ζ/(π·f)*, *k2 = 1/(2π·f)²*, *k3 = r·ζ/(2π·f)*

where *x* is the recipe curve, *y* the result, *f* the frequency, *ζ* the damping ratio and *r* the "response" (0 = lags, 1 = no lag, above 1 = shoots past, below 0 = pulls back first). For a stable step it uses *k2* = max(*k2*, *dt²/2 + dt·k1/2*, *dt·k1*) (S3). On a single test curve (4-frame strike, 7-frame follow-through, then a hold) it looked promising: *f* = 2 Hz and *ζ* = 0.5 to 0.6 gave 12 to 14% past, a swing back of 1 to 2%, farthest point 7 to 8 frames after contact and rest at +15 frames (**tested**, T2). **On the real templates it failed** (**tested**, T3, T4b):

| Template | Upper arm past its pose | Forearm past its pose | Head | Largest second swing | Last part at rest |
|---|---|---|---|---|---|
| slash | 75° | 95° | 25° | 9.9° | +35 frames |
| overhead chop | 62° | 57° | 8° | 9.3° | +37 |
| punch | 132° | 174° | 38° | 177° (it spun) | +25 |
| A06 Star Rail median, when present | 25° | 16° | 18° | about 0 to 2° | +19 to +20 |

The reason: a strike reaches 30 to 45° a frame, and recipe channels often turn back after contact (the slash forearm goes −65° → −6° → −14°). A spring carrying 2,000° a second needs a long way to stop. So this is a dead end for recipes unless the starting speed is cut, and then it no longer adds anything the keys cannot.

**Way 4: settle keys (recommended).** For each part, replace its follow-through key by two keys:
- **farthest:** *held + share × (held − contact)*, ease `out`, a few frames after that part's contact;
- **settled:** the held pose, ease `inout`, later.

Frames and shares come from A06's worked example (rule 9): upper arm farthest +4, settled +19, share 0.15; forearm +6 and +20, 0.15; head +4 and +17, 0.10; neck +5 and +15, 0.10; shoulder +5 and +13, 0.10; free arm +5 and +15, 0.10; **wrist +3 and +14 with share 0**, so the weapon locks early (A06 rule 6).

I first put settle keys on the torso too. That made the hips and chest whip into contact again (0.88 and 0.91 of their top speed, against 0.55 and 0.34 without), and their overshoot was only 1 to 1.5°. So **the torso gets none** (**tested**, T4b, T4c). Final result with stagger plus settle keys on the arms, neck and head (**tested**, T4c):

| Template | Hand (m/s) | Hips / chest at contact | Upper arm past pose | Forearm | Head | Largest second swing | Lint |
|---|---|---|---|---|---|---|---|
| slash | 28.4 | 0.55 / 0.34 | **9.4°** | 4.8° | 1.4° | 1.2° | 0 FAIL |
| overhead chop | 17.8 | 0.34 / 0.34 | 3.8° | 3.1° | 0.8° | 0.6° | 0 FAIL |
| punch | 13.4 | 0.14 / 0.21 | 2.7° | 0° | 0.6° | 0.6° | 0 FAIL |

A06's own hand edit gave 9° on the upper arm and forearm, so this matches it. Star Rail strikes that overshoot do so by more (median 25° upper arm, 16° forearm, A06 rule 7). Raise the share to about 0.3 for a looser, more cartoon feel; that is a **guess** nobody has watched. The only lint warnings were the templates' own wrist angles (70° and 80° against a 60° limit), which the script does not change.

**Springs still have a place: in the game, on top of clips** (section 2.10), where the input is a short push and not a 2,000° a second strike. Daniel Holden's article gives exact, frame-rate-independent spring formulas for that: a damper is *lerp(x, goal, 1 − e^(−ln2·dt/halflife))*, and his critically damped spring uses *damping = 4·ln2 / halflife* (**verified**, S2). Two useful facts from standard spring maths: a step input goes past by *e^(−πζ/√(1−ζ²))*, which is **9.5% at ζ = 0.6, 16.3% at 0.5, 20.5% at 0.45**, and each next swing is smaller by the same factor (my arithmetic, **verified** by simulation in T10).

### 2.5 The cartoon animation filter

Wang, Drucker, Agrawala and Cohen (SIGGRAPH 2006) showed one filter that adds anticipation, follow-through and exaggeration to any motion: *x\*(t) = x(t) − x̃″(t)*, where *x̃″* is the acceleration smoothed by a Gaussian of width σ and scaled by an amplitude *A*. Put another way, it slides a small weighting window shaped like an upside-down "Mexican hat" (a Laplacian of Gaussian) along the curve. They apply it to each joint angle separately, leave the ground-plane root motion alone, use *A* = 3 on motion capture, and set σ automatically from the motion's main frequency over a 32-frame window. They say it "probably is not satisfactory for hand crafted off-line animation" but may suit games (**verified**, S1).

My test applied a fixed σ to every channel of the slash and a light hit (*A* in my units: degrees per frame² of second difference) (**tested**, T5):

| σ (frames) | A | Hand top (m/s) | Most added beyond the recipe's own range | Contact frame |
|---|---|---|---|---|
| none | - | 38.2 | 0° | 36 |
| 3 | 2 | 40.1 | upper arm 4.5°, head 2.0° | 36 |
| 3 | 4 | 41.9 | upper arm 9.0°, head 4.0° | 36 |
| 5 | 8 | 40.3 | upper arm 7.5°, head 3.5° | 36 |

- It keeps the contact frame (it looks both ways in time), but it **speeds the strike up**, which is the wrong way for this template (A06 wanted it slower).
- It adds swings at **every** change of direction, including into and out of holds: the slash's 0.74 to 1.15 s hold drifted up to 3.8° at its ends with σ = 3 and *A* = 4 (the middle stayed still).
- On the light hit it added 1 to 5° on the arm.

**Verdict:** recipes already have authored wind-ups and holds, so this filter mostly adds noise to them. Its use is a **flat imported clip** (mocap or AI motion with no anticipation), with σ 3 to 5 frames and *A* 2 to 4, on attacks only, never on hits or idles (**tested** numbers; that it looks better is a **guess**).

### 2.6 Arc smoothing

- **Hand-placed arms are already smoothed** by `arm_path.gd` (2.1).
- **Angle-keyed arms:** A06 showed that easing each of x, y and z separately and turning by the shortest way give paths up to 54 cm apart at the blade tip, that neither is always shorter, and that no rule on the key numbers predicts it (A06 F8, **reported**). So there is no safe blind fix. The method is A06's: measure the built path (fast-part bend spike, best-fit plane, bow, turn-backs; A06 rules 15 to 20) and add a middle key where it wanders.
- **Low-pass filters do not fix arcs.** They round corners but blunt the strike (2.9).
- **Makima** (new in Godot 4.8): "overshoots less and stays flat where three or more adjacent keys have the same value" (**verified**, S11, S13). I tested a strike followed by a two-key hold (the recipe pattern): the old cubic formula drifted 9.2° inside the hold and Makima 8.7°. With a third equal key, cubic still drifted 4.3° and Makima 0° (**tested**, T7, with SciPy's Makima, whose end handling may differ from Godot's). The project's eased recipes already hold perfectly, so Makima matters only for the older cubic recipes, and only with three equal keys.

### 2.7 Breathing and other small life

A10 set the targets: chest chain 0.7 to 3° in a hero's battle idle, one breath 1.7 to 2.4 s, breath in shorter than breath out (40 to 45%), each part a little later than the one below it, at most 30% of extremes within 3 frames of each other, and the loop a whole number of breaths (A10 rules 1, 5, 6, 8, 9, 11, **reported**).

A formula that meets all of them, for a breath of *P* frames and phase *p* = (frame − delay) / *P*, fractional part:

- rising (first 42% of the breath): *b = ½ − ½·cos(π·p / 0.42)*
- falling (the rest): *b = ½ + ½·cos(π·(p − 0.42) / 0.58)*

Both halves start and end with zero speed, so there is no corner. Add *amplitude × b* to each part (table in 5.2), with its own delay, and add a hip sway of 0.7 cm, one cycle per loop, a quarter loop out of step. Test (**tested**, T9): the seam gap is 0.000° and the speed jump at the seam 0.0005° a frame; on A10's own count only 21% (one breath, 144 frames) and 17% (two breaths, 240 frames) of extremes fall within 3 frames of each other; the chest chain moves 1.2°. My first try put left and right on the same delays and failed A10's "no twins" idea, so left and right now differ by 3 to 4 frames.

**Noise.** Perlin and Goldberg's Improv drove joints with coherent noise inside an author-set range, for example the upper arm about once a second and the forearm twice (**verified**, S9). For a **baked loop** noise must repeat exactly, so use whole cycles per loop (sines at 1, 2, 3 … cycles per loop with fixed phases) or sample 2-D noise round a circle. For **run-time** noise, seed it: the project checks that two captures of the same battle match (`tools/check_capture_determinism.sh`, P8), and unseeded random motion would break that. Keep personality in the stance and in rare idle breaks, not in bigger noise (A10).

### 2.8 Stretch and smear

A04 tested bone stretching in a scratch Godot 4.8 project: stretch the upper arm and forearm 1.2 times for **one frame**, never on the contact frame, reset it the next frame, and add only one `BoneSpaceAdjuster3D` per skeleton (A04 rules 10, 12, 13, **reported**). Godot 4.8's `Skeleton3D.set_bone_skin_scale` "does not affect bone children", so the child joint must be moved with `BoneSpaceAdjuster3D`, which "converts [a scale] to the position of a child bone" (**verified**, S13). Arc System Works used bone scaling "a lot" in Guilty Gear Xrd (A04, **reported**).

To apply it **automatically** (a **guess**, untested): on the baked clip, find the striking hand's fastest frame (A06 step 5.3.1). If the upper arm turns more than about 45° in that frame and the move is a punch, kick or thrust across the screen, key skin scale 1.2 on the upper arm and forearm on the frame **before** it and 1.0 on it. If thickness should look kept, scale the other two axes by 1/√1.2 ≈ 0.91. Skip it when the limb points at the camera (A04 found it hardly shows) and while a weapon trail is drawn (A04 says the trail notches). Smears and afterimages are effects; A04 covers them.

### 2.9 Cleaning imported clips (AI or video motion)

I took Saber's `Ani_Skill01` (a Star Rail attack in the repo), added seeded shaking of 1.5° per axis per frame to every bone, and compared cleaners on quaternion components (**tested**, T8). "Jitter" = hand acceleration where the clean hand is slow (cm per frame²; the clean clip has 0.32).

| Cleaner | Hand top (clean clip: 26.5 m/s) | Fast part (clean: 8 frames) | Jitter left (noisy: 8.81) |
|---|---|---|---|
| Gaussian, σ 2 frames | 14.9 | 13 | 0.33 |
| Butterworth, 4th order, 12 Hz, run both ways | 18.9 | 11 | 1.60 |
| Butterworth, 8 Hz | 16.3 | 13 | 0.53 |
| **One Euro, min cutoff 1 Hz, β 5** | **22.1** | 11 | 0.90 |
| **One Euro, min cutoff 1 Hz, β 20** | **26.4** | **8** | 1.77 |

- A fixed low-pass filter blunts the strike even on the **clean** clip: Butterworth 12 Hz took it from 26.5 to 19.7 m/s. Blender added its Butterworth smoothing "for smoothing dense data, like motion capture" and notes a "twang" around spikes (**verified**, S20).
- The **One Euro filter** (Casiez, Roussel, Vogel, CHI 2012) changes its cutoff with speed: *α = 1/(1 + τ/Tₑ)*, *τ = 1/(2π·f_c)*, *f_c = f_min + β·|speed|*, speed smoothed at 1 Hz. Tune *f_min* while still to remove jitter, then raise β until fast moves stop lagging (**verified**, S10). I ran it forward and backward and averaged the two so the strike is not delayed; that variant is mine. With β 20 it kept the strike whole and removed 80% of the jitter.

So: clean imported clips with the One Euro filter, and never run a fixed low-pass filter over attacks. E03 (done the same day) found that an AI in-betweener smooths away the pause before the hit and lands the hit 1 to 2 frames early, and advises treating AI motion as raw motion capture (**reported**, E03). That fits: clean the jitter with the One Euro filter, but keep the wait and contact as hard recipe keys.

### 2.10 Run time: a hit wobble on top of the clip

Many hit clips are rigid. A spring started by a short push at the hit can add a head swing and a chest jolt that follow the blow's direction, on top of any clip. A damped spring kicked with speed *v₀* moves by

*x(t) = v₀/ω_d · e^(−ζωt) · sin(ω_d·t)*, with *ω = 2π·f* and *ω_d = ω·√(1 − ζ²)*; for *ζ* = 1, *x(t) = v₀·t·e^(−ωt)*.

This is exact, so it gives the same result at any frame rate. Numbers fitted to A06's hit measurements (head swings past once by 10° in light hits and 18° in heavy ones, calm in 10 to 56 and 32 to 90 frames, no torso bounce) (**tested** as maths, T10):

| Part, hit | f | ζ | Kick v₀ | Peak | Frame of peak | Swing back | Calm at frame |
|---|---|---|---|---|---|---|---|
| Head, light | 2.2 Hz | 0.6 | 277°/s | 10° | 5 | 0.9° | 28 |
| Head, heavy | 1.2 Hz | 0.6 | 272°/s | 18° | 9 | 1.7° | 51 |
| Chest, light | 3.0 Hz | 1.0 | 205°/s | 4° | 3 | 0° | 15 |
| Chest, heavy | 2.0 Hz | 1.0 | 274°/s | 8° | 5 | 0° | 27 |
| Head, light, ζ 0.45 | 2.2 Hz | 0.45 | 242°/s | 10° | 5 | 2.1° (too much) | 29 |

Where it would live: a new skeleton modifier in the reserved place after the clip-switch fade and head turn (`BONE_HELPER_ORDER`), using the `delta` its skeleton passes so the hit-stop holds it like the head turn, with its numbers in a `content/` resource like `feedback.tres` (project rule: every tuning number in `content/`). A Godot skeleton modifier must write its full result and let `influence` blend it (**verified**, S13). Whether players read it as better than the clips' own reaction is a **guess**.

Godot 4.6 added `LimitAngularVelocityModifier3D`, which caps how fast bones may turn; its default is 2π radians a second (**verified**, S12, S13). That is **6° a frame**, while the upper arm turns about 32° a frame in a Star Rail basic attack, and 10 to 80° across them (`animate-moves/references/rules.md`, measured). Never put it on attack bones; at most on look-at bones.

### 2.11 Bake or run time

| Bake it into the clip when … | Do it in the game when … |
|---|---|
| the result is the same every time it plays | it depends on the moment: who hits whom, from where, the previous clip, slow motion |
| a script must check it (lint, QA, strips) | it must react to the hit-stop or the camera |
| it must not move the hit frames | it is small and added on top (wobble, look, cloth) |
| **Examples:** eases, stagger, settle keys, breathing layer, jitter cleanup, arc keys, stretch keys | **Examples:** clip-switch fade, head turn, cloth springs, hit squash and shake (all built), idle start offset, hit wobble (new) |

Run-time pieces must advance with the skeleton's own `delta` (so the hit-stop freezes them), be seeded if random (capture checks), and read numbers from `content/`. Bake-time numbers belong to the tools, not to gameplay.

### 2.12 What other tools and studios do

- **Cascadeur** generates "Secondary Motion" from its physics with per-controller blending, damping and air friction, applied by the user (**verified**, S15). Its older "Spring Secondary Motion" tool is marked deprecated since 2024.1 (S15).
- **Houdini** has a Secondary Motion node with lag and overshoot, jiggle and spring effects (**verified**, S17). **Unity** has a Damped Transform constraint with damping from 0 to 1 (**verified**, S16).
- **Overgrowth** (David Rosen, GDC 2014) made "interactive and fluid animations using very few key frames" with simple procedural techniques (**verified** as the session description only, S23).
- **AI from rough poses:** Goel and colleagues (SIGGRAPH Asia 2025) fill in full motion from a few "blocking poses" (rough key poses) with a diffusion model, a kind of AI that builds motion step by step out of noise; they compare only with other AI methods and the code was not out (**verified**, S22). That belongs to E03.
- **HoYoverse:** I found no talk or interview on automatic polish, overlap or springs for Star Rail, Genshin or ZZZ (searched English, Chinese and Japanese). Two CEDEC reports (2025, 2026) cover sessions by Masataka Ishiguro, who did motion and game design on Namco's Tekken and Soulcalibur. He teaches the kinetic chain (force passing from the feet up to the hand) and "phase fusion" (smooth joins between wind-up, strike and follow-through) as hand-animation craft, not as code (**verified**, S24).

## 3. Rules table

| Rule | Numbers (60 per second) | Which moves | How to check | Source | Mark |
|---|---|---|---|---|---|
| 1. Polish by editing keys, not by filtering the baked curve | - | All recipes | Compare built clips (section 5.3 of A06) | T3, T4b, T5, T8 | verified (tested) |
| 2. Stagger: keep the arm's own strike; lead the body | Arm keeps its wait-to-contact gap *g*. Wait keys before contact: hips *g*+7, spine, chest, upper chest *g*+3, neck *g*+2, head and free arm *g*+1. Contact keys: hips −2, spine and chest −1, head and free arm +1 | Attacks and skills with one main hit, in 6 beats | Read key times; `polish_recipe.py` does it | A06 rules 1, 3, 5; T4b | verified (tested on 3 templates) |
| 3. After staggering, check the hand speed | Slash basic about 25 to 30 m/s on Saber's rig (Star Rail about 27). The script cut the chop by 32% and the punch by 42%; if the drop is over about 25%, halve the extra torso lead | Attacks | Script: hand speed relative to the hips | T4b, A06 | tested; the 25% line is a guess |
| 4. Let the torso brake at contact | Hips and chest at 0.3 to 0.9 of their own top speed when the hand is fastest; ease `inout` on their contact key | Attacks | Script | A06 rule 3; T1b | verified |
| 5. Stop the parts in order with settle keys | Farthest / settled, frames after the part's contact: upper arm +4 / +19, forearm +6 / +20, head +4 / +17, neck +5 / +15, shoulder +5 / +13, free arm +5 / +15, wrist +3 / +14 | Attacks | Read keys; script "at rest" frame | A06 rules 5, 6, 9; T4c | verified (tested) |
| 6. Size the overshoot by share | Farthest = held + share × (held − contact): arm 0.15, head and neck 0.10, wrist 0. Gives about 3 to 9° on the upper arm | Attacks | Script: angle past the held pose | A06 rule 7; T4c | tested; 0.3 for a looser look is a guess |
| 7. No settle keys on the torso | - (they made the hips and chest whip again: 0.88 and 0.91) | Attacks | Script as rule 4 | T4b, T4c | tested |
| 8. Never let a spring carry the strike speed past contact | Forearm went 57 to 174° past its pose; second swings up to 10° | Recipes | Script: overshoot | T3, T4b | tested |
| 9. Overshoot with `over`, on the follow-through | `over` = back constant 1.70158 = 10% past at 58% of the segment, one swing. Other sizes: 5% 1.1653, 15% 2.1643, 20% 2.5924, 25% 3.0 | Attacks, cheerful stops | Read the recipe | P1, S14, T6 | verified |
| 10. No Godot `TRANS_SPRING` on body parts | It swings 8.4%, −2.8%, +0.9% | Tweens moving bodies | Read the code | S14, T6 | verified |
| 11. Springs on bodies: damping ratio 0.6 or more | ζ 0.6: one swing of 9.5% of a step, next swing 0.9%. ζ 0.45 left 2.1° on a 10° head swing | Run-time springs | Simulate or measure the second swing (A06 rule 8: under 2°) | T10, standard maths | verified (calculated) |
| 12. Holds: use eased recipes | Two equal keys stay still only in an eased recipe. Cubic drifts 9° in a hold; Godot 4.8 Makima needs 3 equal keys to stay flat | Any recipe with a hold | Script: movement inside the hold | P1, S11, T7 | tested (SciPy Makima) |
| 13. Cartoon filter only on flat imported clips | σ 3 to 5 frames, *A* 2 to 4 (degrees per frame² units): adds up to 9° and keeps the contact frame; spills about 3σ frames into holds | Imported attacks with no wind-up | Script: change of range and contact frame | S1, T5 | tested; the look is a guess |
| 14. Never low-pass filter an attack | Butterworth 12 Hz cut the clean strike from 26.5 to 19.7 m/s; on the shaky copy Gaussian σ 2 left 14.9 | Attacks | Script: hand top speed before and after | T8 | tested |
| 15. Clean imported jitter with the One Euro filter | Minimum cutoff 1 Hz, β 5 to 20 (quaternion components), run both ways and average | Imported or AI clips | Script: jitter while slow, hand top speed | S10, T8 | tested |
| 16. Breathing layer for idles | Breath 100 to 144 frames, in-breath 42%; chest chain 1.2° total; delays: spine 0, chest 3, upper chest 5, neck 7, head 10, shoulders 9 and 12, upper arms 15 and 19, forearms 18 and 22; hip sway 0.7 cm, one per loop, quarter loop late | Idles, ready loops | Script: seam, A10 extreme count under 30% | A10, T9 | tested |
| 17. Loops: whole cycles only | Every layer has a whole number of cycles per loop; seam gap 0 | Loops | Script (`qa_library.gd` checks the pose seam) | A10 rule 12; T9 | tested |
| 18. Seed any run-time randomness | Same battle, same motion | Run time | `tools/check_capture_determinism.sh` | P8 | verified (the check exists) |
| 19. Hit wobble numbers | Head light f 2.2 Hz, ζ 0.6, kick 277°/s (10°, calm by 28); heavy 1.2 Hz, 0.6, 272°/s (18°, calm by 51). Chest ζ 1.0: light 3 Hz, 4°; heavy 2 Hz, 8° | Hit reactions, added in the game | Simulate; capture and look | A06 F5, T10 | tested maths; look is a guess |
| 20. Run-time modifiers follow the fighter's clock | Use the skeleton's `delta`; numbers in `content/` | All run-time polish | Hit-stop freezes it in a capture | P4 to P7, S13 | verified |
| 21. Never cap bone speed on attack bones | `LimitAngularVelocityModifier3D` default 2π rad/s = 6° a frame; upper arm in basic attacks 10 to 80° a frame (median about 32) | Attacks | Read the modifier list | S12, S13, rules.md | verified |
| 22. Keep the hit frame, then refresh the hit marks | Any pass may move the hand's fastest frame by at most 1 frame (the script moved it by 0 or 1). Then run `detect_hits` with `--write` again | Attacks | Script: fastest frame before and after; `tools/anim/detect_hits.sh` | T4d, P9 | tested |
| 23. Stretch: one frame before contact only | Upper arm and forearm 1.2 for 1 frame; 1.0 on contact; one `BoneSpaceAdjuster3D` per skeleton | Punches, kicks, thrusts across the screen | Script: skin scale is 1 on every other frame | A04 rules 10, 12, 13; S13 | reported (A04 tested it); automatic trigger is a guess |
| 24. Stagger hits only at the head | Heavy hit: head 2 frames after the chest; light hit and stagger start: same frame | Hits | Script | A06 rule 12 | verified |

## 4. Symptoms table

| What looks wrong | Likely cause | Fix |
|---|---|---|
| The whole body starts and stops on one frame (a doll) | Same-frame keys (all templates today) | Rule 2 and 5: run `polish_recipe.py` |
| The hand looks too slow after polishing | The torso lead took over the strike (chop −32%, punch −42%) | Rule 3: halve the extra torso lead, or keep `in` on the torso's contact key |
| The arm or forearm whips far past and wobbles | A spring was given the strike's speed | Rule 8: remove it; use settle keys |
| A body part bounces twice | Damping too low, or Godot's `TRANS_SPRING` | Rules 10 and 11: ζ 0.6 or more; `over` instead |
| The body spins like a top at contact | Settle keys on the torso, or torso ease `in` | Rules 4 and 7 |
| A held pose slowly drifts | Cubic recipe with two equal keys | Rule 12: add an ease word (eased recipe) |
| The strike looks mushy after cleaning | A low-pass filter on an attack | Rule 14: use the One Euro filter (rule 15) |
| An imported clip shakes when still | Jitter from AI or video | Rule 15 |
| Little twitches into and out of every hold | Cartoon filter on a recipe | Rule 13: use it only on flat imported clips |
| The idle "breathes" with the whole body at once | One delay for all parts, or left = right | Rule 16 |
| A pop where the idle loops | A layer that is not a whole number of cycles | Rule 17 |
| Two captures of the same battle differ | Unseeded run-time noise | Rule 18 |
| The head keeps nodding after a hit | Wobble damping too low | Rule 19: ζ 0.6 |
| A strike is cut short and slow in the game | A bone speed cap on the arm | Rule 21 |
| The hit lands a frame early or late | A pass shifted the strike, and the stored hit marks are old | Rule 22: check the fastest frame and write the hit marks again |

## 5. Worked examples

### 5.1 The slash template, polished by script

Input: `.claude/skills/animate-moves/templates/slash.json` (every part keyed at frames 23, 33, 37, 44, 69, 102). Command: `python3 polish_recipe.py slash.json slash_polished.json`. Key frames after the script, with the ease word of each key (**tested**, T4c; the file is `E02-scripts/out/cli_slash.json`):

| Part | Wind-up | Wait (`out`) | Contact | Farthest (`out`) | Settled (`inout`) | End of hold (`out`) | Home (`inout`) |
|---|---|---|---|---|---|---|---|
| Hips (turn and position) | 23 | **26** | **35** (`inout`) | - | 48 (follow-through, held pose) | 73 | **98** |
| Spine, chest | 23 | 30 | 36 (`inout`) | - | 47 (follow-through, held pose) | 71 | 99 |
| Upper chest | 23 | 30 | 37 | - | 49 (follow-through, held pose) | 73 | 100 |
| Neck | 23 | 31 | 37 | 42 | 52 | 73 | 96 |
| Head | 23 | 32 | **38** | 42 | 55 | 75 | **96** |
| Right shoulder | 23 | 33 | 37 | 42 | 50 | 73 | 103 |
| Right upper arm | 23 | 33 | **37** | 41 | **56** | 74 | 104 |
| Right forearm | 23 | 33 | 37 | 43 | **57** | 75 | 105 |
| Right wrist | 23 | 33 | 37 | 40 | 51 | 75 | 106 |
| Left upper arm | 23 | 32 | 38 | 43 | 53 | 74 | 104 |

Example values, right upper arm (x, y, z degrees): contact (−22, 74, 0), farthest (42.4, 113.1, 0), settled (34, 108, 0). That is the same farthest pose A06 chose by hand.

Measured on Saber's skeleton: hand 28.4 m/s at frame 36 (unchanged frame), fast part 5 frames, largest one-frame hand jump 0.47 m, step ratio 1.8, hips and chest at 0.55 and 0.34 of their top speed at contact, upper arm 9.4° past its held pose, largest second swing 1.2°, blade-tip bend spike 6°, lint 0 FAIL (the only WARN is the template's own 80° wrist). The game adds its hit-stop on top. Nobody has watched it.

### 5.2 A breathing layer for an idle

Loop 144 frames (2.4 s, one breath; in-breath 60 frames). Add these degrees × *b(p)* (section 2.7) on top of the idle stance (**tested**, T9; sampled keys every 12 frames in `E02-scripts/out/breath_layer_keys.json`):

| Part | Axis | Amount at full breath | Delay (frames) | Its highest point (frame) |
|---|---|---|---|---|
| Spine | x | −0.35° | 0 | 61 |
| Chest | x | −0.45° | 3 | 64 |
| Upper chest | x | −0.40° | 5 | 66 |
| Neck | x | +0.35° | 7 | 68 |
| Head | x | +0.30° | 10 | 71 |
| Left / right shoulder | z | +0.6° / −0.6° | 9 / 12 | 70 / 73 |
| Left / right upper arm | z | +0.8° / −0.8° | 15 / 19 | 76 / 80 |
| Left / right forearm | x | −0.6° | 18 / 22 | 79 / 83 |
| Hips position | x | 0.7 cm side to side, one cycle per loop, starts a quarter loop late | - | - |

The chest leans back a little on the in-breath (x negative) and the neck and head lean forward by about the same, so the face stays steady. Seam gap 0.000°, A10 extreme count 21%.

### 5.3 A heavy hit with a run-time wobble

The heavy-hit clip plays as authored. At the hit, the game also kicks two springs along the blow (rule 19): the chest (2.0 Hz, ζ 1.0, 274°/s) peaks at 8° on frame 5 and is calm by frame 27; the head (1.2 Hz, ζ 0.6, 272°/s) peaks at 18° on frame 9, swings back 1.7° and is calm by frame 51. During the hit-stop both springs wait, because they advance with the fighter's clock. If the clip already turns the head a lot, lower the kick so the total stays within A06's 18° head swing.

## 6. Unknown or disputed

- **Nothing was run in Godot or seen.** The Python rebuild matches `pose_lib.gd`'s eased maths and A06 showed it reproduces the project's Godot numbers (A06, M0), but legs, hand placement, body clearance and the battle camera were left out. Speeds depend on the skeleton (Saber is small).
- **Hand speed after staggering.** The script matches A06 on the slash but slows the chop and punch a lot. Whether the slower versions look heavier or just slow is for the owner's eye.
- **How much overshoot.** The script gives about 9° on the slash's upper arm, as A06's hand edit did; Star Rail strikes that overshoot do so by about 25°. Which suits this game is a matter of taste.
- **The spring sweep's good numbers did not carry over** to real clips (T2 against T3). Any future bake-time spring must be tested on real recipes, not on a test curve.
- **t3ssel8r's video was not watched.** The second-order formulas come from a code gist that credits it and a documentation page (S3, S4); I checked the behaviour myself (T2).
- **Cartoon filter units.** My *A* is per frame² of second difference; the paper's *A* = 3 may use other units, and the paper's σ is set automatically. My numbers are only for my code.
- **Makima.** SciPy's version stood in for Godot's; Godot's end handling was not checked.
- **One Euro both ways** (averaging a forward and a backward pass) is my own variant to avoid lag; the paper's filter runs one way in real time.
- **Hit wobble and stretch triggers** are untested in the game. The wobble's interaction with the existing whole-model squash and shake is unknown.
- **HoYoverse's own method** for overlap or settle could not be found in any language.
- **Corrections to the current guide:** the brief says recipes cannot set easing per key; they can (seven ease words, P1). `authoring-animations.md` shows `over` on the strike key; A06 and this report put it on the follow-through. The templates still key every part on the same frames (A01, A06; `polish_recipe.py` fixes the attack ones).

## 7. Sources

All web pages were opened on 2026-12-23. "Verified" = I read the original page or file.

**Research papers and articles**

| # | Source | Used in | Mark |
|---|---|---|---|
| S1 | Wang, Drucker, Agrawala, Cohen, "The Cartoon Animation Filter", SIGGRAPH 2006: https://grail.cs.washington.edu/wp-content/uploads/2015/08/wang-2006-tca.pdf | 2.5 | verified |
| S2 | Daniel Holden, "Spring-It-On: The Game Developer's Spring-Roll-Call": https://theorangeduck.com/page/spring-roll-call | 2.4 | verified |
| S3 | Andicraft, second-order dynamics code (credits the t3ssel8r video): https://gist.github.com/Andicraft/ab605dda924a0321e755abf8f573ebd7 | 2.4 | verified (code) |
| S4 | chemicalcrux, "second order dynamics" documentation: https://chemicalcrux.github.io/vrc-docs/docs/code/best.crux.animator-dynamics/sources/second-order-dynamics | 2.4 | verified |
| S5 | t3ssel8r, "Giving Personality to Procedural Animations using Math" (video): https://www.youtube.com/watch?v=KPoeNZZ6H4s | 2.4 | reported (not watched) |
| S6 | Neff, Fiume, "Aesthetic Edits for Character Animation", SCA 2003: https://www.cs.ucdavis.edu/~neff/papers/AestheticEdits.pdf | 2.3 | verified |
| S7 | Neff, "Lessons from the Arts": https://www.cs.ucdavis.edu/~neff/papers/LessonsFromTheArts.pdf | 2.3 | verified |
| S8 | Coleman, Bibliowicz, Singh, Gleicher, "Staggered Poses", SCA 2008: https://research.cs.wisc.edu/graphics/Papers/Gleicher/Mocap/splayedSca08Final.pdf | 2.3 | verified |
| S9 | Perlin, Goldberg, "Improv" (1996): https://www.cs.princeton.edu/courses/archive/spr01/cs598b/papers/perlin96.pdf | 2.7 | verified |
| S10 | Casiez, Roussel, Vogel, "1€ Filter", CHI 2012: https://core.ac.uk/download/49919969.pdf and tuning guide https://gery.casiez.net/1euro/ | 2.9 | verified |
| S21 | Kwon, Lee, "Exaggerating Character Motions Using Sub-Joint Hierarchy", Computer Graphics Forum 2008: https://diglib.eg.org/items/ef7405d6-5012-422a-a0af-6ee2f5cf8bfa | background (rubber-like limbs) | verified (abstract) |
| S22 | Goel, Tevet, Liu, Fatahalian, "Generating Detailed Character Motion from Blocking Poses", 2025: https://arxiv.org/html/2509.16064v1 | 2.12 | verified |

**Engine documentation and code**

| # | Source | Used in | Mark |
|---|---|---|---|
| S11 | Godot 4.8 release notes (Makima, `BoneSpaceAdjuster3D`, `Trail3D`): https://godotengine.org/releases/4.8/ | 2.6, 2.8 | verified |
| S12 | "Inverse kinematics returns to Godot 4.6": https://godotengine.org/article/inverse-kinematics-returns-to-godot-4-6/ | 2.10 | verified |
| S13 | Godot 4.8-stable class reference files, for example https://raw.githubusercontent.com/godotengine/godot/4.8-stable/doc/classes/LimitAngularVelocityModifier3D.xml (also `SpringBoneSimulator3D`, `BoneSpaceAdjuster3D`, `Skeleton3D`, `SkeletonModifier3D`, `Animation`, `Tween` in the same folder) | 2.6, 2.8, 2.10 | verified |
| S14 | Godot 4.8-stable easing code (credits Robert Penner): https://raw.githubusercontent.com/godotengine/godot/4.8-stable/scene/animation/easing_equations.h | 2.4 | verified |
| S15 | Cascadeur help, Secondary Motion: https://cascadeur.com/help/category/195 | 2.12 | verified |
| S16 | Unity Animation Rigging, Damped Transform: https://docs.unity3d.com/Packages/com.unity.animation.rigging@1.3/manual/constraints/DampedTransform.html | 2.12 | verified |
| S17 | Houdini, Secondary Motion node: https://www.sidefx.com/docs/houdini/character/kinefx/secondarymotion.html | 2.12 | verified |
| S18 | AnimPolish (Blender add-on) documentation: https://superhivemarket.com/products/animpolish/docs | 2.3 | verified |
| S19 | Overlapper (Maya script): https://dkolpakov.gumroad.com/l/Overlapper | 2.3 | verified |
| S20 | Blender, "Animation: Butterworth Smoothing filter": https://projects.blender.org/blender/blender/pulls/106952 | 2.9 | verified |

**Talks and reports**

| # | Source | Used in | Mark |
|---|---|---|---|
| S23 | David Rosen, "Animation Bootcamp: An Indie Approach to Procedural Animation", GDC 2014: https://gdcvault.com/play/1020049/Animation-Bootcamp-An-Indie-Approach | 2.12 | verified (description only) |
| S24 | 4Gamer, CEDEC 2025 and 2026 reports on Masataka Ishiguro's sessions: https://www.4gamer.net/games/991/G999104/20250728051/ and https://www.4gamer.net/games/991/G999104/20260728025/ | 2.12 | verified |

**Project files** (commit `d1637f9`)

| # | File | What it showed |
|---|---|---|
| P1 | `tools/anim/pose_lib.gd` | Seven ease words, their formulas, 60 per second bake, holds |
| P2 | `tools/anim/arm_path.gd` | Hand path arcs round the shoulder; whole-clip elbow and wrist choice |
| P3 | `docs/pipeline/authoring-animations.md` | Schema, easing table, body clearance |
| P4 | `game/battle/combatant_view.gd` | Modifier order, hit squash, shake and knockback |
| P5 | `game/battle/pose_inertializer.gd` | Clip-switch fade on the fighter's clock |
| P6 | `game/battle/head_look.gd` | Head turn added on top of the clip |
| P7 | `game/content_types/feedback_library.gd`, `content/presentation/feedback.tres` | Hit reaction numbers in data |
| P8 | `tools/check_capture_determinism.sh` | Capture repeatability check |
| P9 | `tools/anim/detect_hits.gd` | Hit marks: the frame of the sharpest slowdown, stored in `content/clip_marks/` |

Earlier results used: A01, A03, A04 (stretch, smear), A06 (all overlap and overshoot targets, its measuring code), A09 (clip joins), A10 (idle targets), E03 (AI motion, read after it landed on main the same day).

**My tests** (code and outputs in `results/E02-scripts/`; run with `GAMEBOY_REPO=<repo path>`)

| # | Script | What it tests |
|---|---|---|
| T0 | `fk.py`, `anims.py`, `glbskel.py`, `gdres.py`, `recipe.py`, `measure.py` | A06's Python rebuild of the recipe maths and its measures, copied unchanged except the repo path |
| T1b | `t1b_torso_ease.py` | Stagger with `inout` or `in` on the torso's contact key |
| T2 | `t2_spring_sweep.py` | Spring after contact on a test curve, f and ζ sweep |
| T3 | `t3_spring_clip.py` | Spring after contact on the templates |
| T4b | `t4b_settle_measure.py` | Template, stagger, stagger + settle keys, stagger + spring: speed, overshoot, stop order |
| T4c | `t4c_settle_no_torso.py` | Settle keys on arms, neck and head only (the final method) |
| T4d | `t4d_check_final.py` | The script's output: hit frame, tip turn-backs, bend spikes |
| T5 | `t5_cartoon.py` | Cartoon animation filter on the slash and a light hit |
| T6 | `t6_eases.py` | Overshoot eases and back constants |
| T7 | `t7_holds.py` | Holds: cubic against Makima |
| T8 | `t8_denoise.py` | Jitter cleanup on a Star Rail attack |
| T9 | `t9_breath.py` | Breathing layer, loop seam, A10 extreme count |
| T10 | `t10_hit_spring.py` | Run-time hit wobble numbers |
| Tool | `tool/polish_recipe.py` | The stagger + settle script (no rig needed; gives the same keys as T4c; checked mirrored for left-handed recipes) |

**Related topics:** A03 (eases and frame counts), A04 (stretch, smear, trails), A06 (overlap and overshoot targets), A09 (clip joins), A10 (idles), D01 (hair and cloth), E01 (AI-written poses), E03 (AI motion tools), E04 (scoring quality), E05 (reusing clips).
