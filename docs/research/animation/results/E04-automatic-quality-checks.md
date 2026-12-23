# E04: scoring animation quality with numbers

Research date: 2026-12-23. Every web page in the source list was opened on that date (some through a stored copy, as the list says). Every test was run on that date in a scratch folder, on the repo's own imported Star Rail clips from `main` at commit `d1637f9` (the files this report reads did not change up to `9413e0c`). No Godot was run: the clips were read and posed with Python, using the A06 report's reader. All frame counts are at **60 frames per second** unless a line says "at 30". 1 frame = 1/60 second.

## 1. Read this first

1. **The answer:** no single number tells you whether people will call a clip stiff or janky. What works is a small set of **fault detectors** (one-frame spikes and snaps, shaking, repeated frames, a body gliding on flat feet, a clip that does not end where it started), plus a **before-and-after comparison** with the clip it came from for timing faults (mushy, slow, robotic). Smoothness scores such as jerk say a mushy clip is *better*, so never use them as a quality score.
2. **How sure:** sure that single numbers agree only weakly with people (four studies with human ratings, section 2.2). Sure about how my detectors behave on 104 good Star Rail clips with planted faults (tests X1 to X3): no false fail, and 73% to 100% of spikes, snaps, shaking and repeated frames failed outright. Not sure about real faults from recipes, because nobody has rated our clips, and the limits were tuned on the same 104 clips.
3. **Try this first:** change the motion meter's bone-jump test. Today it fails any bone that turns more than 60° in one frame at 30 (`content/clip_marks/motion_limits.tres`). In the raw clips, **21 of 28 Star Rail attacks turn a bone more than that**, while a planted 30° glitch passes. Replace it with the spike and snap tests of rules R1 and R2, which only fail a jump when the rest of the body is calm.

**How to read the marks**

- **verified**: I read the original source, or I ran the test myself (tests X1 to X4, section 7).
- **reported**: somebody else says so, including the project's own earlier reports when I did not redo their work.
- **guess**: my judgement. Test it before you trust it.

## 2. Findings

### 2.1 Words you need

| Word | Meaning |
|---|---|
| Clip | One saved movement, like a slash or an idle. |
| Frame | One picture. Here, 1/60 of a second. The game's motion meter counts at 30, so its frames are twice as long. |
| Bone | One movable part of the skeleton inside the model (upper arm, spine and so on). |
| Turn per frame | How many degrees a bone turns from one frame to the next. |
| Speed, acceleration, jerk | Speed is how fast a point moves. Acceleration is how fast the speed changes. Jerk is how fast the acceleration changes. Jerk is the usual "smoothness" number: a sudden start or stop gives a big jerk. |
| LDLJ, SPARC | Two published smoothness scores made from a speed curve, from medicine (how smoothly a patient reaches for a cup). Closer to zero means smoother. |
| Spike | One frame where a bone leaves its path and comes straight back. The classic glitch. |
| Snap | One step that is far bigger than the steps just before and after, after which the pose stays changed. A missing blend or a bad key. |
| Shaking | The turn keeps reversing direction from frame to frame (noise, or two helpers fighting over one bone). |
| Repeated frame | The whole body does not change between two frames while it is moving. Looks like the game dropped a frame. |
| Glide | The whole body slides along the floor while both feet stay flat and do nothing. |
| Foot slide (skating) | A foot that should be planted moves along the floor. |
| Burst | The fast part of a strike: the frames where the fastest hand stays above a quarter of its top speed (as in A01 and A03). |
| Peak ratio | Top hand speed divided by its usual moving speed. A low ratio means even, robotic spacing. |
| Planted fault | A known fault I added on purpose to a good clip, to see whether a check notices it. |
| False alarm | A check that complains about a clip that is fine. |
| Paired check | Comparing a clip with the clip it came from (before and after an import, a resample or an edit). |
| Correlation | How closely two lists rise and fall together. 1 means perfectly, 0 means not at all. Spearman (SROCC) and Kendall (τ) are two common kinds. |
| Quiet clip | Idle, stun loop or victory pose: clips that should hardly move. |
| Moves | Everything else: attacks, hits, stagger start, defeat, get-ups, entrance. |

### 2.2 What studies with human ratings found

Four studies scored motion with numbers *and* asked people. All of them used realistic human motion. None used anime motion.

| Study | What people rated | What the numbers did |
|---|---|---|
| Rekik and others, 2025 (S1) | 250 walk and hop clips with planted faults, 24 viewers each, 5-point scale | Every single number agreed weakly with the viewers: Spearman 0.14 to 0.44. The smoothness score LDLJ reached 0.27, foot contact 0.14. Seven numbers **combined** reached 0.96, but on only 10 test clips. (**verified**) |
| MotionCritic, Wang and others, 2025 (S2) | 52,563 picks of "the most natural, artifact-free" motion out of four, by 10 trained raters | Picked the same clip as the raters: jerk 65 to 66%, acceleration 64 to 67%, foot-floor penetration 54 to 56%, person-ground contact 70 to 72% (chance is 50%). A model trained on the raters' own picks reached 81 to 85%. (**verified**) |
| Voas and others, 2023 (S3) | 1,400 motions from four generators and real capture, 3 raters each, naturalness 0 to 4 | Common numbers agreed with naturalness by at most 0.25 (Pearson), so none even moderately. A trained model (MoBERT) reached 0.52. On MotionCritic's data, MoBERT fell to 49 to 52%, so it did not carry over. (**verified**) |
| GENEA 2022, Kucherenko and others (S4) | Human-likeness of generated gestures, 0 to 100 | Average jerk and acceleration were "statistically indistinguishable from chance". Only a learned distance (FGD) reached about τ −0.5. (**verified**) |

Two more studies used experts or closer questions:

- **Animators judging cleaned motion capture** (S11): 15 professional animators. Plain position error agreed poorly (τ 0.29). The difference in *speed* from the original clip agreed best (τ 0.73). Lesson: comparing with a good original beats judging a clip alone. (**verified**)
- **Video-model judges of motion** (S12): a vision model agreed with experts on coarse questions (κ 0.70), but almost not at all on fine, body-part questions (κ 0.10). (**verified**)

**What this means for us.** Use numbers to *find* known faults, not to *grade* a clip. When a source clip exists, compare against it (paired check). Leave appeal, weight and silhouette to the owner, who judges by playing (project rule in `CLAUDE.md`).

### 2.3 Numbers people can notice

These come from realistic human motion, viewed close up. Our battle camera is far away (section 2.6), so treat them as the strict end.

| Fault | What people noticed | Source | Mark |
|---|---|---|---|
| Foot slide | Less than 21 mm of slide, "in most conditions". Every cleaned version was preferred over the sliding one | S6 | verified (abstract) |
| Foot slide vs dropped frames | Both grew more annoying with strength. The effect of strength was 0.79 (gliding feet), 0.81 (moonwalking feet) and 0.52 (dropped frames). **This is not a head-to-head comparison** (see section 6) | S1 | verified |
| Blend length | Two blends were told apart when they differed by about 7 to 8 frames at 30 (0.27 s) | S7 | verified |
| Errors in a jump | Viewers spot added sideways speed more easily than up-and-down errors, added speed more easily than lost speed, and lowered gravity (floaty) far more easily than raised gravity. Over 0.1 s, a sideways speed error of about −0.13 to +0.10 m/s went mostly unnoticed | S5 | verified |
| Speed change of a throw | Viewers accepted a throw played 41 to 48% faster but only 14 to 36% slower before it looked wrong | S8 | verified |
| Limb length | About 3% is noticed when you watch that limb; over 20% can go unnoticed when you do not | S18 | verified (abstract) |
| Face vs body | Faults in the face were noticed even when the body had big faults | S20 | verified (abstract) |
| Exaggeration | Small exaggeration looked as believable as none; people accepted more than physics allows | S19 | verified (abstract) |

### 2.4 Test X1: which numbers react to which fault

I took 108 good Star Rail clips (9 characters, 14 moments) and planted eight faults, one at a time:

- **robotic**: keep a pose every 10 frames and join them in straight lines at even speed;
- **mushy**: heavy smoothing, like an over-filtered import;
- **slow**: play 1.5 times slower;
- **jitter**: 0.7° of random wobble on every bone, every frame;
- **pop**: one bone leaves by 30° for one frame and comes back;
- **snap**: one bone jumps 30° in one frame and stays there;
- **twos**: hold every pose for two frames;
- **glide**: slide the whole body 0.3 m sideways over 30 frames.

For every number I wrote down in advance which way is "worse", then counted (a) how often it moved the worse way in the same clip (paired), and (b) how well it told good clips from faulty ones without a reference (AUC: 0.5 is a coin toss, 1.0 is perfect). Selected cells for the 84 moves (**verified**, X1; full table in `E04-scripts/x1_summary.txt`):

| Number | robotic | mushy | slow | jitter | pop | snap | twos | glide |
|---|---|---|---|---|---|---|---|---|
| LDLJ smoothness | 0.73 / 0.62 | **0.00 / 0.14** | 0.92 / 0.60 | 0.94 / 0.76 | 0.60 / 0.64 | 0.56 / 0.68 | 1.00 / 0.92 | 0.00 / 0.50 |
| Mean jerk of the hand | 0.26 / 0.36 | **0.00 / 0.14** | 0.00 / 0.31 | **1.00 / 0.99** | 0.60 / 0.71 | 0.55 / 0.66 | 1.00 / 0.97 | 0.00 / 0.50 |
| Spike score (R1) | 0.08 / 0.23 | 0.00 / 0.15 | 0.02 / 0.38 | 0.45 / 0.51 | **0.95 / 0.98** | 0.25 / 0.53 | 0.00 / 0.14 | 0.00 / 0.50 |
| Snap score (R2) | 0.00 / 0.10 | 0.01 / 0.12 | 0.11 / 0.38 | 0.50 / 0.51 | 0.14 / 0.51 | **0.96 / 0.95** | 0.96 / 0.95 | 0.00 / 0.50 |
| Biggest turn in one frame | 0.00 / 0.14 | 0.00 / 0.18 | 0.00 / 0.38 | 0.73 / 0.51 | 0.43 / 0.60 | 0.46 / 0.59 | 0.86 / 0.61 | 0.00 / 0.50 |
| Shaking share (R4) | 0.90 / 0.74 | 0.00 / 0.07 | 0.00 / 0.27 | **1.00 / 1.00** | 1.00 / 0.54 | 0.46 / 0.52 | - | 0.00 / 0.50 |
| Repeated frames (R5) | 0.02 / 0.49 | 0.00 / 0.46 | 0.00 / 0.49 | 0.00 / 0.46 | 0.04 / 0.50 | 0.04 / 0.50 | **1.00 / 1.00** | 0.00 / 0.50 |
| Glide (R6) | 0.04 / 0.47 | 0.06 / 0.48 | 0.04 / 0.46 | 0.01 / 0.44 | 0.00 / 0.50 | 0.00 / 0.50 | 0.20 / 0.56 | 0.49 / 0.72 |
| Burst length | **0.84 / 0.78** | **0.99 / 0.76** | **0.96 / 0.59** | 0.18 / 0.48 | 0.02 / 0.36 | 0.00 / 0.28 | 0.00 / 0.07 | 0.00 / 0.50 |
| Peak ratio | 0.86 / 0.70 | 0.93 / 0.69 | 0.87 / 0.55 | 0.52 / 0.50 | 0.23 / 0.40 | 0.13 / 0.39 | 0.45 / 0.50 | 0.00 / 0.50 |

Each cell is "paired / AUC". Four lessons:

1. **Smoothness scores reward mush.** LDLJ and jerk moved the "worse" way in 0% of the mushy clips: they called the smeared clip smoother, which is true and useless. SPARC did the same (14%). Jerk is a good *shaking* detector (100%) and nothing more. This matches the studies in 2.2. (**verified**) The E02 report saw the same with a real filter: a 12 Hz Butterworth smoothing filter cut a clean strike's top hand speed from 26.5 to 19.7 m/s (**reported**).
2. **Each glitch needs its own detector.** The spike score catches pops, the snap score catches snaps, the repeat share catches twos, the shaking share catches jitter. The biggest-turn number, which the motion meter uses today, separates nothing in moves (AUC 0.51 to 0.61). (**verified**)
3. **Timing faults show up only against a reference.** Burst length grows in 84 to 99% of robotic, mushy and slow clips (paired), but an absolute limit cannot tell them from good clips (AUC 0.59 to 0.78), because good Star Rail strikes vary so much. (**verified**)
4. **Quiet clips are easy.** In idles, stun loops and victories the matching detector caught every planted pop, snap, jitter and glide, with no false alarm on the clean clips (X1 quiet table). (**verified**)

### 2.5 Test X2: limits that pass anime and catch glitches

**Star Rail breaks realism rules on purpose, and a realistic checker fails it** (all **verified**, measured on our imported copies):

- **Huge one-frame turns.** Attacks turn a bone up to 175° in one frame (Phainon's right hand in his basic attack). Sampled at 30, as the motion meter sees them, **21 of 28 attacks** go over the meter's 60° limit (X1, Welt's light attack 77°, Saber's basic 134°, Phainon's basic 177°).
- **Real one-frame spikes and snaps.** 14 out-and-back spikes appear in good moves, for example Saber's knee goes 32° out and 33° back in one frame of her heavy attack. Every one of them happens while another bone turns at least 18° per frame within 6 frames; for the real snaps the calmest is 15.9°. They are accents inside a fast move, not glitches.
- **Feet drag on the floor.** In 21 of 24 strikes a toe slides more than 0.04 m along the floor while the hips stay put. Welt's basic attack also drags the right toe through its lunge, at up to 3.8 m/s and 0 to 2 mm off the floor (frames 11 to 23). A realistic foot-slide limit would fail almost every Star Rail attack.
- **Loop corners.** 5 of 24 quiet loops change turning speed by 0.16 to 0.23° per frame at the seam, more than A01's 0.15 limit.
- **But quiet clips are very quiet**: no main bone turns more than 0.72° in a frame, no spike, no snap, no slide, no shaking (all 24 clips).

So the rule is: **be strict where Star Rail is strict (quiet clips, whole-body glides, repeats, shaking), and for spikes and snaps in moves, fail only when the rest of the body is calm.** The spike score is (turn into the frame + turn out of it) ÷ the straight turn from the frame before to the frame after (at least 1°), counted when the two turns add up to more than 16°. A "calm body" means every other main bone turns less than 12° per frame within 6 frames either side. The 12 leaves a margin under Star Rail's calmest real snap (15.9°; real spikes: 18°).

I wrote these rules into a reference checker (`E04-scripts/quality_checks.py`) and ran it on every clip except the 4 ultimates, clean and with each fault (**verified**, X2):

| Group | Clean: clips with a FAIL | pop | snap | jitter | twos | glide | robotic | mushy | slow |
|---|---|---|---|---|---|---|---|---|---|
| Moves (80 clips) | **0** (21 get a warning) | 66 fail, 10 warn | 58 fail, 10 warn | 80 fail | 80 fail | 24 fail, 30 warn | 3 fail, 18 warn | 0 fail, 23 warn | 0 fail, 15 warn |
| Quiet (24 clips) | **0** (5 warnings, loop seam) | 24 fail | 24 fail | 24 fail | 8 fail, 3 warn | 22 fail | 0 fail, 4 warn | 3 fail | 0 fail, 1 warn |

The **paired timing check** fixes the last three columns: flag a clip whose burst grew by 3 or more frames, or whose top hand speed fell by 20% or more, compared with its source. On 51 strikes and hit starts it caught 49 of 49 robotic, 47 of 48 mushy and 49 of 50 slow clips, and fired on only 0 to 5 of 50 clips with the other faults (**verified**, X1 thresholds file).

### 2.6 How big a fault looks from the battle camera

The battle camera stands at (−8, 4.8, 9) with a 34° field of view (`content/presentation/battle_presentation.tres`). If that angle is vertical (Godot's default), then at 1080p (**verified** arithmetic, X4; the vertical angle is a **guess**):

| Where | Distance | Pixels per metre | 2 cm of foot slide | A 1.6 m body |
|---|---|---|---|---|
| Party centre | 11.2 m | 158 | 3.2 px | 253 px |
| Enemy centre | 21.5 m | 82 | 1.6 px | 132 px |

At 720p, multiply by 2/3. So the 21 mm that viewers noticed close up (S6) is only 2 to 3 pixels in battle. That is a reason to rank foot faults below pops and snaps here, not a reason to ignore them: the dash, the walk home and close cinematics show feet bigger (C04). Use pixels to sort faults, not as a pass mark (**guess**).

### 2.7 Can video models judge motion?

Not well enough to trust alone, today.

- **This project's own exam** (`tools/motion_test/results.md`, 2026-12-18): Gemini 4 Hydrogen, fed slowed-down clips at 24 frames a second, found **1 of 6** planted faults at the right moment. The pass mark was 5. It did not raise a false alarm on the one clean clip it judged (**reported**; I read the results, the answers and the script, and did not rerun it).
- **Fine detail is the weak spot.** A vision-model judge agreed with experts on coarse questions (κ 0.70) but hardly on fine, body-part questions (κ 0.10) (S12). On MotionBench, the best model answered 58% of fine motion questions correctly, and most models were near chance at counting repeats (S14). (**verified**)
- **They are less sensitive than people.** A 2026 study used a vision model (Qwen3-VL-32B) to compare skeleton videos: it "reports predominantly tied comparisons" where 43 people showed a clear preference (S13). (**verified**)
- **Sampling hides fast moves.** Gemini samples video at **1 frame a second** unless you set `fps` in `videoMetadata`; its own page warns that fast action "might lose detail" (S17). A strike of 5 frames at 60 is gone at 24 frames a second unless slowed down, which the project already does (4 times slower). (**verified**)
- **Animation benchmarks use tools, not only models.** AnimationBench judges "slow in and slow out" with point tracking and number limits, and squash and stretch with masks and area numbers; the vision model answers yes-or-no questions on top (S15). HumanScore skips vision models entirely and measures joints from the video (S16). (**verified**)

**Use a video model only as a second opinion for coarse faults** (does the hero walk home, does the arm go through the body), never as the pass mark. Before trusting a newer model, rerun the 10-clip exam with the command in `tools/motion_test/results.md`.

### 2.8 Learned critics

A learned critic is a small network trained on people's picks, such as MotionCritic. It is the only kind of number that agreed with raters above 80% (S2). It is not a fit for us now (**guess**): it was trained on realistic generated motion in a standard human skeleton (SMPL, 24 joints, 24 frames a second), so our skeleton would need converting, and anime exaggeration is outside what it saw. MoBERT shows how badly a critic can travel: 0.52 on its own data, 49 to 52% (chance) on MotionCritic's (S2, S3).

### 2.9 Arcs, stillness and balance

The brief also asks about arcs, stillness and balance. Other reports own them; here is what a script can do.

- **Arcs.** A06 measured 74 Star Rail strikes and gives a test for the built clip: the hand's path should bow 0.2 to 0.7 of its length away from a straight line in a swing (A06 rule 16), and recipe paths must be checked after building, because the keys alone did not predict a wandering path (A06 rule 19). (**reported**)
- **Stillness.** Star Rail's quiet clips hardly move (R14), and its attacks are still for a large share of the clip: the fastest hand is still in a median 27% of a basic attack, 43% of a light one and 56% of a heavy one (X1; A01 and the project's own table found similar shares). The meter's dead-bone test (a main bone that turns less than 0.5° over the whole move) trips on only 1 of 28 Star Rail attacks, Archer's ultimate. Stillness share did not tell faulty clips from good ones (X1), so use it to describe a clip, not to judge it. (**verified**)
- **Balance.** A01's rough check (body centre outside the feet) found only 47% of planted 15° leans and 76% of 20° leans, with no false alarm in standing clips. Strikes leave balance on purpose. Judge balance by eye in holds. (**reported**)

### 2.10 What the project already has

| Tool | What it checks | What E04 changes |
|---|---|---|
| `tools/anim/motion_meter.gd` + `motion_limits.tres` | Bone jump over 60° per frame at 30, foot slide over 2.0 m/s, hands in body, home, dead bones, in the real battle | Replace the bone jump with R1 and R2. Keep home and hands in body. Read R7 and R8 for feet. |
| `tools/anim/qa_library.gd` | Pops by turning speed, loops, joint ranges, sinking | Add R1, R2, R4, R5 there too |
| `tools/anim/lint_recipe.py` | Recipe keys before building | Already uses Star Rail ranges. Calm-moment limits 1.5 / 4.0 match R14 |
| `tools/anim/compare_clips.gd` | How close two clips are on one model | Add the paired timing check, R9 |
| `tools/motion_check.py` | Gemini video judge | Keep as a second opinion only (2.7) |

## 3. Rules table

Frames are at 60 per second unless "at 30". "Moves" and "quiet" as in 2.1. Every script check exists in `E04-scripts/quality_checks.py` (Python, research code) and prints the same rule numbers; porting it into the Godot tools is future work.

| # | Rule (do this) | Numbers | Which moves | How to check it | Source | Mark |
|---|---|---|---|---|---|---|
| R1 | Fail a one-frame spike when the rest of the body is calm; warn when it is not | Spike score over 8 (in + out turn over 16°). Calm = every other main bone under 12° per frame within ±6 frames. Quiet clips: always fail | All | Script R1 | X1, X2 | verified test; limits tuned on the same clips |
| R2 | Fail a lone snap the same way | One step over 8° and over 10 times both neighbours; same calm test | All | Script R2 | X1, X2 | verified test |
| R3 | Do not use one absolute turn-per-frame limit for attacks | Star Rail attacks reach 175° per frame; 21 of 28 go over 60° when sampled at 30. In quiet clips: warn over 1.5°, fail over 4° | Attacks, hits | Script | X1 | verified (raw clips; in-battle numbers not run) |
| R4 | Fail shaking | Share of reversing turns over 0.12 (moves) or 0.02 (quiet). Star Rail: at most 0.067 and 0.002; 0.7° noise gives 0.22 or more | All | Script R4 | X1, X2 | verified test |
| R5 | Fail repeated frames | Over 5% of moving frames with no change (under 0.02°). Star Rail: at most 2.2%; twos: 50% or more | All | Script R5 | X1, X2, A07 | verified test |
| R6 | Fail a body that glides on flat feet in quiet clips; warn in moves | Both toes within 3 cm of the floor, moving with the hips (within 0.15 m/s) faster than 0.2 m/s; more than 0.05 m in all | All; Saber's heavy attack (`Ani_Skill02`) glides 0.30 m on purpose | Script R6, and the meter in battle | X1, X2, C04 | verified test |
| R7 | Keep planted feet still in quiet clips | A low toe slides more than 0.02 m while the hips stay put: fail. Star Rail quiet clips: 0 | Idle, stun loop, victory | Script R7 | X1, S6 | verified |
| R8 | Do not fail foot drags inside attacks; fix slides the game adds | Star Rail strikes drag a toe more than 0.04 m in 21 of 24. The meter's 2.0 m/s stays a warning there | Attacks, hits | Meter in battle; C04's travel rule | X1, C04 | verified for the clips; guess for the policy |
| R9 | After any import, retarget, resample, smoothing or edit, compare timing with the source | Burst 3 or more frames longer, or top hand speed down 20% or more: fail | Strikes, hit starts | Script on both clips | X1, S11 | verified test |
| R10 | Use absolute timing limits as warnings only | Burst over 10 frames, or peak ratio under 8: warn. This flags 33% of good Star Rail strikes | Strikes | Script R10; A03 targets for recipes | X1, A01, A03 | verified test |
| R11 | Never grade a clip with jerk, LDLJ or SPARC | Mushy clips score better. In studies: LDLJ Spearman 0.27, jerk 65%, GENEA chance | All | none | X1, S1, S2, S4 | verified |
| R12 | Use jerk only as a shaking detector | Mean hand jerk rose in 100% of jittered clips | All | Script | X1 | verified |
| R13 | End where you started | Hips within 0.1 m of the start. Caught all 24 glides planted in attacks | Attacks | Script R13; meter "home" | `first-pass/our-clips-measured.md`, X2 | verified |
| R14 | Keep quiet clips quiet | Biggest turn: warn over 1.5° per frame, fail over 4°. Star Rail at most 0.72° | Quiet | Script R14; `lint_recipe.py` | X1, lint | verified |
| R15 | Match loop seams | Pose within 1°. Speed corner: warn over 0.15° per frame, fail over 0.30°. Star Rail loops reach 0.23 | Idle, stun loop | Script R15 | X2, A01 | verified test |
| R16 | Rank foot and small faults by their size on screen | Pixels = metres × 1080 ÷ (2 × distance × tan 17°). Party 158 px/m, enemy 82 px/m | All | Arithmetic | X4 | verified arithmetic; vertical angle guess |
| R17 | Check jumps for sideways speed and floatiness first | In the air keep sideways speed steady; viewers missed only about −0.13 to +0.10 m/s over 0.1 s, and spot lowered gravity more than raised | Jumps, leaps | Script: sideways hip speed while both feet are up | S5 | verified for realistic motion; guess for anime |
| R18 | When you retime a strike, speed it up rather than slow it down | Viewers took +41 to +48% faster but only −14 to −36% slower (throws) | All retimes | Eye after the change | S8 | verified for throws; guess for strikes |
| R19 | Do not fuss over blend length changes of a few frames | Differences under about 0.27 s were hard to tell apart (14 to 16 frames at 60) | Clip joins | none | S7, A09 | verified for realism |
| R20 | Use a video model only as a second opinion for coarse faults | Trust a new model only after it passes the project exam: 5 of 6 faults within 0.75 s, at most 1 false alarm | All | `tools/motion_check.sh` | motion_test, S12 to S14 | verified |
| R21 | Do not use a learned critic yet | MotionCritic 81 to 85% on its own data; MoBERT 49 to 52% on other data | All | none | S2, S3 | verified numbers; guess for us |
| R22 | Leave appeal, weight, silhouette and "feels good" to the owner | No number found that predicts them | All | Eye, by playing | S1 to S4, `CLAUDE.md` | verified |
| R23 | Check arcs on the built clip with A06's bow test | Bow (greatest distance from the straight line ÷ its length) 0.2 to 0.7 for the hand in swings; under 0.1 only for thrusts | Swings | Script, A06 rules 16 and 19 | A06 | reported |
| R24 | Keep the dead-bone check, but skip cinematics | A main bone that turns less than 0.5° over a whole attack. Only Archer's ultimate trips it (spine, 1 of 28 attacks) | Attacks | Motion meter | X1, meter | verified |
| R25 | Judge balance by eye in holds; ignore it inside strikes | A01's rough balance check found only 47% of 15° leans; strikes leave balance on purpose | Holds, idle, stagger | Eye | A01 T1 | reported |

## 4. Symptoms table

| What looks wrong | Likely cause | Fix (and the check that finds it) |
|---|---|---|
| A limb flicks for one frame during a calm moment | Bad key, quaternion sign flip, helper switching on for a frame | Delete or fix that key; fade helpers over 6 to 10 frames (R1) |
| A limb flicks inside a fast strike | Often an accent Star Rail does too | Look at it once in the battle camera; keep it if it reads as force (R1 warning) |
| The pose jumps and stays changed | Missing blend, wrong key, wrong clip start | Add a blend or an in-between key (R2) |
| Buzzing or trembling | Noisy capture, two helpers on one bone, physics starting late | Smooth that bone only; one helper per bone (R4) |
| Stutter as if frames dropped | Held frames, frames thinned, or keys played without in-betweens | Never thin frames; let the engine fill in frames (R5, A07) |
| Body slides with flat feet | In-place clip plus game travel, or travel during a still pose | Move the body only while the clip moves or the feet are up (R6, C04) |
| Foot drifts during idle | Different foot keys, retarget error | Copy the same foot values into every key where it stays down (R7) |
| Strike feels mushy after import | Too much smoothing, cubic curves, 30-frame bake | Compare with the source; undo the smoothing (R9, A01 rule 32) |
| Strike feels floaty | Played or keyed too slowly | Compare with the source (R9); recipe strike 4 or 5 frames (A03) |
| Strike feels robotic | Even spacing, keys joined in straight lines | Peak ratio under 8 is a hint (R10); use A03's eases |
| Hero ends away from the start | Root drift, missing return | Return the hips within 0.1 m (R13) |
| Idle hitches once per loop | Pose or speed differs at the seam | R15; A01 rules 25 to 27 |
| "The checker passed but it still looks bad" | Appeal, poses, weight | Normal: numbers cannot see these (R22). Use A02, A05, A08 |
| The video model says "fine" | It misses fine faults | Run the script checks; the model is a second opinion (R20) |

## 5. Worked example: Welt's basic attack, checked by numbers

`welt/Ani_Skill01`, 151 frames (2.5 s), measured from the imported clip (**verified**, X3).

### 5.1 Key poses with frame numbers

| Pose | Frames | What the body does | Measured |
|---|---|---|---|
| Stand | 0 to 2 | Idle stance | Right hand still |
| Step in and pull back | 2 to 54 | Lunges forward with a foot drag | Hips 0.45 m forward by frame 54; right toe slides at up to 3.8 m/s on the floor (frames 11 to 23) |
| Wind-up swing | 24 to 42 | Swings the cane back | Hand up to 8.2 m/s at frame 36 |
| Wait | 45 to 57 | Loaded pause | Hand 0.5 to 0.9 m/s |
| **Strike** | **60 to 64** | The hit | Burst 4 frames, top hand speed 9.4 m/s at frame 61, 8.1 times its usual speed |
| Hold | 66 to 100 | Frozen pose | Hand still for 35 frames |
| Small settle | 101 to 103 | A tiny twitch | 0.4 m/s |
| Return | 108 to 145 | Walks back | Hips from 0.44 m back to 0.00 m |
| End | 150 | Stance | Hips 0.01 m from the start |

### 5.2 What the checker says

Clean clip: every check passes (shaking 0.019, no repeats, no glide, strike timing in range, home 0.01 m). The foot drag in the lunge is not failed (R8).

With planted faults:

```
pop at Chest, frame 101  -> FAIL R1: Chest leaves its path by 30 deg and comes back at frame 101 (score 60);
                            fastest other bone nearby 3 deg/frame
glide from frame 70      -> WARN R6: 0.25 m (frames 70 to 95)
                            FAIL R13: hips end 0.30 m from the start
mushy                    -> WARN R10: fast part 24 frames (was 4), top hand speed 5.9 m/s (was 9.4)
                            -> the paired check R9 fails it: burst +20 frames, speed -37%
snap at RightUpperArm, frame 21 -> no line: missed. The arm was already turning fast in the lunge, so the
                            30 deg jump was less than 10 times its neighbours. A snap inside fast motion can hide.
```

### 5.3 The steps for any clip

1. Pick the moment (idle, basic and so on). It decides which limits apply.
2. Run the glitch checks R1, R2, R4, R5. Fix every FAIL. Look at every WARN once in the battle camera.
3. Run the feet and body checks R6, R7, R13 (and the motion meter in battle for travel and hands in body).
4. If the clip came from another clip (import, retarget, resample, smoothing, recipe change), run the paired timing check R9 against it.
5. For a recipe, run `lint_recipe.py` (timing targets from A03).
6. Then the owner watches it. Numbers stop at broken; they do not judge good.

## 6. What is unknown or disputed

**Disputed or corrected**

- **"Foot slide matters more than dropped frames."** A01 (section 2.2 and 2.9) and C04 (F6) read Rekik's 0.79 and 0.52 as foot slide beating dropped frames. The paper's numbers are the effect of *strength within each fault type*, and it does not compare the two types directly (S1). Both are noticed; the ranking is not shown.
- **A01's pop check on anime.** A01's relative pop test (one step 7.5 times its neighbours) had 1 false alarm in 42 realistic free clips. On Star Rail moves, my close version (median of the 6 neighbours) flagged 27% of good clips at a ratio of 8. The calm-body test removes that.
- **A01's loop speed limit 0.15° per frame** fails 5 of 24 Star Rail loops. Keep it as a warning, fail at 0.30.
- **Foot slide limits.** A01 found 0.04 m and 0.2 m/s from realistic standing clips; S6 found 21 mm noticed close up. Star Rail strikes drag feet far more (2.5). Both are right for different clips.

**Not known**

- **No rating study of anime or turn-based motion exists that I could find.** Every perceptual number here is from realistic humans, mostly close up.
- **The limits were tuned on the same 104 clips they were tested on.** The calm-body margin is thin: 12° against Star Rail's calmest real snap of 15.9°. New heroes may need a look.
- **Planted faults are not real faults.** Faults from recipes, retargeting or AI clips may look different. Nobody has rated our clips.
- **The motion meter in battle was not run.** I sampled raw clips every second frame. Blends and playback speed in battle may change the numbers. One command on the owner's PC checks it: `tools/anim/motion_meter.sh welt light`.
- **Intended one-frame accents in a calm body** (an anime impact twitch) will fail R1. That needs the owner's eye.
- **Feet are judged by toe height only**, against the lowest height in the clip. A heel-first stance or a model with odd toe bones can fool it.
- **Whether the battle camera's 34° is vertical** was not confirmed in the Godot manual (the page did not load in full).

**Could not be read**

- VMBench (arXiv 2503.10076), which claims perception-aligned motion scores for generated video: the page hit the fetch service's limit twice.
- "Perceptual thresholds for foot slipping in animated characters" (core.ac.uk): only the abstract, no numbers.
- The full Reitsma and Pollard 2003 paper: I read the author's 2006 thesis instead, which contains the study.
- Ren and others 2005 (a data-driven naturalness score) and McDonnell and others 2007 ("Smooth Movers"): abstracts only, no numbers.

**Not found**

- An industry talk with numeric animation quality limits. The closest (Valve, *Half-Life: Alyx* foot placement, SIGGRAPH 2021) gives no numbers. Animation compression uses a distance test at virtual points 2 to 10 cm from each bone, measured in model space (S22), which supports comparing world positions, not local angles, in paired checks.

**Work worth doing next, in this order**

1. Port R1 and R2 into `motion_meter.gd` and `qa_library.gd`, and turn the 60° limit into a quiet-clip limit (R3, R14).
2. Add the paired timing check R9 to `compare_clips.gd`, and run it after every import and retarget.
3. Add R4 (shaking) and R5 (repeats) to `qa_library.gd`.
4. Run `motion_meter.sh` on two Star Rail heroes to confirm the in-battle numbers.
5. Rerun the motion exam when a new video model comes out.

## 7. Sources

All opened on 2026-12-23. "Abstract" means only the summary page was read.

**Studies with human ratings**

- **S1** Rekik and others, "Quality assessment of 3D human animation: subjective and objective evaluation", 2025. Read (stored copy). https://arxiv.org/html/2505.23301v1
- **S2** Wang and others, "Aligning Human Motion Generation with Human Perceptions" (MotionCritic), ICLR 2025. Read, Table 1 from the second part (stored copy, 2026-11-29). https://arxiv.org/html/2407.02272v2
- **S3** Voas and others, "What is the Best Automated Metric for Text to Motion Generation?", SIGGRAPH Asia 2023. Read the PDF tables. https://arxiv.org/pdf/2309.10248
- **S4** Kucherenko and others, "Evaluating gesture generation in a large-scale open challenge: The GENEA Challenge 2022", ACM TOG 2024. Read the abstract and contributions (stored copy, 2026-11-30). https://arxiv.org/html/2303.08737v2
- **S5** Paul S. A. Reitsma, "Perceptual metrics for character animation" PhD thesis (includes Reitsma and Pollard 2003), CMU-CS-06-161, 2006. Read the first 100,000 characters (stored copy, 2026-12-22). https://www.csd.cmu.edu/sites/default/files/phd-thesis/CMU-CS-06-161.pdf
- **S6** Pražák, Hoyet and O'Sullivan, "Perceptual evaluation of footskate cleanup", SCA 2011. Abstract. https://diglib.eg.org/handle/10.2312/SCA.SCA11.287-294
- **S7** Wang and Bodenheimer, "Computing the Duration of Motion Transitions: An Empirical Approach", SCA 2004. Read (stored copy, 2026-12-22). https://eecs.vuse.vanderbilt.edu/People/bobbyb/pubs/sca2004wb.pdf
- **S8** "Perceptual Evaluation of Motion Editing for Realistic Throwing Animations" (Disney Research). Read (stored copy, 2026-12-23). https://studios.disneyresearch.com/wp-content/uploads/2019/03/Perceptual-Evaluation-of-Motion-Editing-for-Realistic-Throwing-Animations-Paper.pdf
- **S11** "Evaluating the evaluators: Towards human-aligned metrics for missing markers reconstruction", 2024. Read. https://arxiv.org/html/2410.14334v1
- **S18** Harrison, Rensink and van de Panne, "Obscuring Length Changes During Animated Motion", SIGGRAPH 2004. Abstract. https://www.cs.ubc.ca/labs/imager/tr/2004/harrison-ea-2004-obscuring
- **S19** Schmidt and others, "Perceptual plausibility of exaggerated realistic motion", *Cognition* 251, 2024. Abstract (stored copy). https://jlupub.ub.uni-giessen.de/handle/jlupub/20984
- **S20** Hodgins and others, "The saliency of anomalies in animated human characters", ACM TAP 2010. Abstract through Crossref. https://api.crossref.org/works/10.1145%2F1823738.1823740
- **S21** McDonnell and others, "Smooth Movers: Perceptually Guided Human Motion Simulation", SCA 2007. Abstract; no numbers used. https://www.tara.tcd.ie/items/38b035bc-77fc-4747-842e-56b9d0a22a45

**Measures and tools**

- **S9** Balasubramanian and others, "On the analysis of movement smoothness", J NeuroEngineering and Rehabilitation, 2015. Read (stored copy, 2026-11-16): SPARC is preferred over LDLJ, LDLJ is "highly sensitive to noise", and neither should be applied to a whole rhythmic movement. https://pmc.ncbi.nlm.nih.gov/articles/PMC4674971
- **S10** NVIDIA, Kimodo benchmark metrics (foot skate: toe under 0.05 m and faster than 0.2 m/s). Read. https://research.nvidia.com/labs/sil/projects/kimodo/docs/benchmark/metrics.html
- **S22** Nicholas Frechette, "Animation Compression: Measuring Accuracy", 2016. Read. https://nfrechette.github.io/2016/11/01/anim_compression_accuracy

**Video and vision models**

- **S12** NextMotionQA, "Benchmarking and Judging Human Motion", 2026. Read (stored copy). https://arxiv.org/pdf/2606.04773
- **S13** Izadpanah and others, "Video Models are Excellent Motion Models", 2026. Read the first 100,000 characters (stored copy, 2026-11-25). https://arxiv.org/html/2611.32432v1
- **S14** Hong and others, "MotionBench", CVPR 2025. Read (stored copy, 2026-10-11). https://arxiv.org/html/2501.02955v1
- **S15** "AnimationBench: Are Video Models Good at Character-Centric Animation?", 2026. Read (stored copy). https://arxiv.org/html/2604.15299
- **S16** "HumanScore: Benchmarking Human Motions in Generated Videos", 2026. Read the first 100,000 characters. https://arxiv.org/html/2604.20157v1
- **S17** Google, Gemini API "Video understanding". Read (stored copy, 2026-11-02). https://ai.google.dev/gemini-api/docs/generate-content/video-understanding

**This project** (read in the repo)

- `tools/motion_test/results.md`, `answer_key.json`, `tools/motion_check.py`: the video-model exam.
- `tools/anim/motion_meter.gd`, `docs/pipeline/motion-meter.md`, `content/clip_marks/motion_limits.tres`: the motion meter.
- `tools/anim/lint_recipe.py`, `qa_library.gd`, `compare_clips.gd`, `key_line_check.gd`, `detect_hits.gd`: the other checkers.
- `content/presentation/battle_presentation.tres`: the battle camera.
- Reports A01, A03, A06, A07, A09, A10, B01, B04, C04, E02 and E03 in this folder, and `first-pass/our-clips-measured.md` (the project's 185-clip table).

**My tests** (scripts and output in `E04-scripts/`; run 2026-12-23 with Python 3 and NumPy, no Godot)

- **X1** `experiments.py`, `metrics.py`, `summarize.py`: 108 catalog clips from 9 Star Rail characters (welt, saber, archer, mydei, phainon, gilgamesh, flame_reaver, aml_minion02, aml_minion03), 8 planted faults each, 20 numbers. Output: `x1_summary.txt`, `x1_thresholds.txt`, `x1_metrics.json`.
- **X2** `quality_checks.py`, `sweep.py`: the reference checker over 104 clips (ultimates left out), clean and faulty. Output: `x2_sweep.txt`, `x2_margins.txt`.
- **X3** `quality_checks.py` on `welt/Ani_Skill01`. Output: `x3_example.txt`.
- **X4** camera arithmetic in section 2.6.
- The clip reader and forward kinematics (`gdres.py`, `anims.py`, `glbskel.py`, `fk.py`) were written for the A06 report and copied unchanged. Faults are seeded from the clip name, so a rerun gives the same numbers.
