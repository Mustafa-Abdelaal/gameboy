# E05: Making new moves from existing clips

Researched and tested on 2026-12-23 against commit `d77c3d5`. Every outside source was opened on that date. **Every frame number is at 60 frames per second.** Seconds = frames ÷ 60. Tests ran in Python on the repo's committed clips, and in the official Godot 4.8-stable Linux build (`4.8.stable.official.6b1d9928d`), headless, on a throwaway copy of the project. Nothing in the game was changed. Scripts: [`E05-scripts/`](E05-scripts/).

Marks: **verified** = I read the original source, read the code, or ran the test myself. **reported** = someone else says so. **guess** = my judgement, with the reason.

## 1. Read this first

1. **The answer:** one clip safely becomes about four: a slower or faster version (whole clip 0.85 to 1.3 times speed), a version with a longer wait or a quicker way home (change the speed of the slow parts only, never the strike), a mirrored version (exact for the body on our rigs, but not for costume bones or the weapon hand), and a bigger version (exaggerate the back, neck, head, shoulders and upper arms only, up to 1.5 times). Splicing the end of one attack onto the start of another rarely meets cleanly (median gap 0.53 m even at the best cut), so put the idle or ready pose or a bridge pose between them.
2. **How sure:** sure about the measured limits (10 Star Rail attacks for speed, 6 heroes for mirroring and exaggeration, 32 splices). Sure about a trap in our own tool, tested in Godot. Less sure about the exact safe ranges: they are judged against earlier topics' frame limits (A03, A09), not by watching.
3. **Try first:** when you cut one clip into pieces to give them different speeds in a `.move.json`, set `"blend": 0` and start each next piece one frame later in the source clip. With the default 0.15 the body freezes for 9 frames in the middle of the move (section 2.3).

## 2. Findings

### Words used here

| Word | Meaning |
|---|---|
| **Clip** | One saved animation, such as one attack. |
| **Retime** | Play a clip, or part of it, faster or slower. "Speed 1.3" means 1.3 times as fast. |
| **Trim** | Keep only a piece of a clip (`from` and `to` in a `.move.json`). |
| **Part / piece** | One entry in a `.move.json`: a clip, or a trimmed piece of one, with its own speed. |
| **Join blend** | The short slide from one part's last pose to the next part's first pose (`blend`). |
| **Mirror** | Make a left-handed copy of a right-handed move: left and right swap, the body is flipped like in a mirror. |
| **Layer** (additive) | Add a small extra turn on top of a clip, for example a lean, without remaking the clip. |
| **Exaggerate** | Make every pose further from the start pose, so the move looks bigger. |
| **Splice** | Join the start of one move to the end of another move. |
| **Retarget / port** | Move a clip made for one body onto another body. |
| **Strike** | The few fast frames from the wind-up pose to the contact pose. |
| **Contact** | The frame the hit lands. The game takes its hit time from it. |
| **Gap** | How far apart two poses are: the farthest of hands, forearms, head and feet, in metres (as in A09). |
| **Body type** | A shared skeleton: several characters whose bones sit in exactly the same places. |

### 2.1 What the project's tools can already do

- **`tools/anim/move.sh` with a `.move.json`** plays parts one after another. Per part: `from`, `to` (trim), `speed` (retime), `hold` (freeze the last pose), `blend` (join), `swap` (weapon put away). **verified** [P1][P6]
- **Recipes can be mirrored**: `"mirror": true` swaps `L_` and `R_` and flips the y and z turns and the x position. **verified** [P2]
- **Imported clips cannot be mirrored or exaggerated** by any tool in the repo. There is no "mirror" or "scale" option per part. **verified** [P1]
- **A small constant turn can be layered** on one bone of an imported clip, faded in and out, with `pipeline/<id>/fixes.json` `bone_offsets` (`tools/anim/fix_clips.gd`). **verified** [P5]
- **Porting to another body** is `tools/anim/import_clip.sh ... --fit-body`: it pins planted feet, places the second hand on a two-hand grip and pushes hands out of the body. **verified** [P3]
- **Godot 4.8 has no animation mirroring.** No animation, skeleton or bone class in its class list has a member named mirror. Plugins and a CC0 script exist (V-Sekai copies the right side to the left using the humanoid profile). **verified** [S13], **reported** [S11]

### 2.2 Retiming a whole clip: 0.85 to 1.3 is safe for attacks

Speeding a clip up shortens every part by the same share, the strike too. I measured the strike (frames above 35% of the fastest hand speed) on 10 Star Rail attacks (6 heroes' basic attacks and 4 skills) and checked each speed against earlier limits: a strike of at least 3 frames (A03: below 3 the hand jumps 0.7 m a frame and needs a smear), a hand step of at most 0.70 m a frame (A03), and a strike of at most 8 frames (A03: "never above 8" for a player's strike). **verified** [T1]

| Speed | Strikes under 3 frames | Hand step over 0.70 m | Strikes over 8 frames | Median strike |
|---|---|---|---|---|
| 0.5 | 0 | 0 | 6 | 11 frames |
| 0.8 | 0 | 0 | 4 | 6.9 |
| 1.0 (as made) | 0 | 1 | 1 | 5.5 |
| **1.3** | **0** | 2 | 1 | 4.2 |
| 1.5 | **4** | 2 | 1 | 3.7 |
| 1.6 | 4 | 3 | 1 | 3.4 |
| 2.0 | 5 | 5 | 0 | 2.8 |

- Up to 1.3 nothing new breaks; at 1.5 four of ten strikes are too short. Below 0.85 the strikes get long and soft. The `animate-moves` skill allows `speed` up to 1.6 today. **verified** [T1][P6]
- Godot itself also warned at 1.3 on Welt's basic: "RightHand turns 63 degrees in one frame (limit 60)". **verified** [T2]
- For walking and running, Epic's Lyra article cites an industry guideline of "15-20% max increase/decrease" for play rate, beyond which "significant visual quality drops". **reported** [S8]

### 2.3 Retiming parts of a clip, and a trap in our join tool

The better way to change a move's length is to change the speed only where the body moves slowly: the wind-up, the wait and the way home. A Game Developer article says the same about adding speed to a move: "if the character is stationary during any portion of the animation then do not apply any extra motion on those segments". **reported** [S10]

To do that with our tool you cut one clip into pieces with different speeds. **The join blend between two pieces of the same clip freezes the body.** The tool holds piece A's last pose and slides to piece B's first pose; when both poses are the same, the slide is a freeze. I cut Welt's basic attack at 0.8 s into two pieces in Godot with `move_clip.gd`: **verified** [T2][P1]

| Join between the pieces | What happens there |
|---|---|
| `"blend": 0.15` (the default) | **9 frames with no movement at all** (0.0° a frame on every main bone) |
| `"blend": 0`, next `from` = last `to` | 1 near-frozen frame (0.1°) |
| `"blend": 0`, next `from` = last `to` + (next speed ÷ 60) | Smooth: no frozen frame |

This builds on A09, which found that join blends between two different moving clips work at 5 to 9 frames. Inside one clip the right join is none. **verified** [T2], A09

A `hold` is a complete freeze too (8 frozen frames in my first try). A03 asks for 1 to 2° of drift in long holds. Playing the still piece at speed 0.35 gave a longer wait with natural drift and no frozen frame. **verified** [T7], A03

After any retime the contact frame moves, so the clip's hit mark must move with it. **verified** (the hit mark is per clip, A03)

### 2.4 Trimming

- Trim where the body is still or slow. A trimmed start that is far from the pose before it pops; A09 measured the fade and its limits (gap under 0.2 m is good, over 0.5 m fix it). **verified**, A09
- 4 of 10 measured Star Rail attacks have **no still frames before the strike** (they flow from wind-up into the strike), so "freeze the wind-up" there means picking the slowest frame, not a still one. **verified** [T1]

### 2.5 Mirroring

- **The body mirrors exactly on our rigs.** On all 6 heroes the main body bones' rest pose is a perfect mirror image (0.0 cm, 0.0°). So swapping left and right bones, flipping the y and z of each bone's turn and the x of the hips position gives an exact mirror: the mirrored skeleton matched the mirror image of the original to 0.0 cm. A slower method that mirrors world-space turns gave the same result. **verified** [T3]
- **Costume and hair bones do not.** Each hero has 114 to 186 animated extra bones. **2 to 36 per hero have no mirror twin**: Welt's belts, Mydei's skirt armour, Saber's shoulder armour, Archer's and Gilgamesh's hair. Their names do not follow "Left/Right" either (`_L_`, `L_`, `BL`, `FL`). A mirrored body with unmirrored costume swings cloth on the wrong side. **verified** [T3]
- **The weapon changes hands.** The sword tracks follow the hand they were made for. **guess** from how weapon tracks attach [P1]
- **The camera sees a different move.** A05 found that a mirrored move can hide both forearms from our fixed camera. **verified**, A05
- **Unreal's way:** a Mirror Data Table pairs bones, and also notifies (event marks), curves and sync markers, and needs an inertialization node after the mirror node. **verified** [S6]
- **Star Rail itself mirrors hits:** B06 suggested `"mirror": true` for a blow from the other side. **reported**, B06
- Fighting games mirror the whole character, but A02 and A01 warn against mirror-image arms inside one pose. That is a different thing: mirroring a whole move keeps its arms different. **verified**, A01, A02

### 2.6 Layering (adding a small turn on top)

- Unreal's documentation: an additive layer is "Source - Base Pose", and "adding two animations together doesn't always give you what you want". It works "on top of animations that are very close to the base pose", with IK to fix limbs; a layer on the hips and legs leaves the feet off the ground. **verified** [S7]
- Result 13 recommends small bone helpers (a `SkeletonModifier3D`) over an `AnimationTree` for live layers in this game. **verified**, 13
- For a baked layer on an imported clip, `fixes.json` `bone_offsets` already exists, with a fade. **verified** [P5]
- I did not test layers on top of different base clips. **not tested**

### 2.7 Exaggeration

The research method (Wang and others, "The Cartoon Animation Filter", 2006) adds an inverted Laplacian of a Gaussian to each curve: the result gets anticipation and follow-through. Its authors had to fix the feet afterwards: "assure the foot stays put by adjusting the root translation at each frame". Bruderlin and Williams (1995) boost frequency bands, and warn "constraints such as joint limits or non-intersection with the floor can be violated". **verified** [S1][S2]

I tested the simplest form on 6 heroes' basic attacks: every bone's turn away from the clip's first pose times k. **verified** [T5]

| What is exaggerated | ×1.15 | ×1.25 | ×1.5 |
|---|---|---|---|
| Whole body | Planted feet slide **1 to 33 cm** (median 24) | 2 to 55 cm | 4 to 105 cm, feet sink up to 13 cm |
| Upper body with forearms and hands | Elbow bends past straight in 3 of 6 heroes (5 to 13°) | 3 of 6 (9 to 22°) | 6 of 6 |
| **Back, neck, head, shoulders, upper arms only** | **no fault** | **no fault** | **no fault** |

- The biggest turn in one frame grows by about k when the forearm is included. **verified** [T5]
- At ×1.5 and above, big turns pass 180° and flip the wrong way round (seen as 166 to 177° "past straight"). **verified** [T5]
- An unsharp filter on the upper body (a version of the band boost, 6-frame Gaussian, strength 0.5) raised the biggest turn per frame 1.3 to 1.5 times on 5 of 6 heroes. **verified** [T5]

### 2.8 Splicing one move onto another

- **Research:** Heck, Kovar and Gleicher (2006) splice an upper-body action onto another clip's legs. Copying bones naively "will destroy the coordination of the movement"; they line up time with dynamic time warping and turn the pelvis so the shoulders line up, and it "fails when shoulder motion carries the action's meaning, such as a football throw". **verified** [S3]
- **Our clips:** I joined the end of one Star Rail attack to the start of another of the same hero (basic, skill and ultimate in every order, 32 pairs). **verified** [T4]

| How the cut is chosen | Median gap | Under 0.2 m | Over 0.5 m |
|---|---|---|---|
| 12 frames after contact → next move's first frame | 0.88 m | 0 of 32 | 31 of 32 |
| Best pair of frames (A at least 6 frames after contact, B at least 8 frames before its strike) | 0.53 m | 4 of 32 | 18 of 32 |

- The farthest point at the best cut was a hand in 16 of 32 and a foot in 12. Arms and head alone: median 0.53 m; feet alone: 0.39 m. So moves differ in both the weapon hold and the stance. **verified** [T4]
- Star Rail's own clips already meet at the idle and ready poses (0.000 to 0.034 m), and Star Rail ships in-between clips such as `Ani_Skill01toSkill02`. **verified**, A09

### 2.9 Moving a clip to a different body

- **Same body type: free.** Welt, Mydei, Phainon, Archer, Gilgamesh and the `aml_minion02` enemy have exactly the same body skeleton (every main joint 0.0000 m apart, rest turns 0.00° apart). Any of their clips plays on the others with no change to the body. Saber is a different body (joints up to 24 cm apart; shoulders 0.21 of hip height against 0.30). **verified** [T6]
- **Uma Musume works the same way:** "四肢の長さと比率は全ウマ娘で共通" (limb length and proportions are shared by every character), with height set by scaling the whole model, so a 135 cm and a 180 cm character have the same proportions; collision on clothes and body stops shared poses' hands sinking in. **reported** (press report of a Cygames talk) [S12]
- B02 and B05 found Genshin and Wuthering Waves files sorted by body type too. **reported**, B02, B05
- **A different body loses detail.** The repo already holds two Star Rail basics ported onto Gintoki with `--fit-body`. I compared them with the originals, each measure divided by that body's size: **verified** [T6]

| Measure | Saber → Gintoki (shoulders 1.78 times wider for his size) | Phainon → Gintoki (same proportions, other head and neck) |
|---|---|---|
| Hands at their closest | 1.5 cm → **10 cm** | about the same |
| Fastest hand speed per arm length | **−14%** | **−29%** |
| Hand height at contact per hip height | same | **+22%** |
| Contact frame | +2 frames | −1 frame |
| Stance width per leg length | −5% | −1% |

- Gleicher (1998): copied motion leaves feet "not touching the floor and 'skating'" and hands missing their object, and short legs "in the footsteps of a longer-legged character" look unnatural. **verified** [S4]
- Unreal scales hip travel by body size and recommends its "Interpolated" chain mode "for targets with ... different proportions". **verified** [S9]
- Why the strike gets slower after a port: probably the body-clearance and grip passes in `--fit-body`, which move the hands and are capped. **guess** [P3]

## 3. Rules table

| Rule (an instruction) | Numbers (60 fps) | Which moves | How to check it | Source | Mark |
|---|---|---|---|---|---|
| Retime a whole attack only between 0.85 and 1.3 | Strike stays 3 to 8 frames | Attacks, skills | Script: strike frames ÷ speed (T1); `move.sh` pop warning | T1, A03 | verified limits, guess band |
| Retime walking, idle and loops only by 15 to 20% | 0.8 to 1.2 | Idle, walk, run, loops | Eye | S8 | reported |
| To change length more, change the speed of the wind-up, wait and way home, and keep the strike and 6 frames each side of contact at 1.0 | Strike piece speed 1.0 | Attacks | Read the `.move.json`: the piece holding contact has no `speed` | S10, T7 | verified method |
| When one clip is cut into pieces, set `"blend": 0` and start each next piece one frame later in the source | next `from` = last `to` + next speed ÷ 60 | Every multi-piece `.move.json` of one clip | Script T2: no frame with every main bone under 0.05° | T2 | verified |
| Never leave the default 0.15 blend between pieces of the same clip | 0.15 s = 9 frozen frames | Same | Script T2 | T2 | verified |
| Make a long wait by playing the still piece slowly, not with `hold` | Speed 0.3 to 0.4 on the still piece | Wind-up wait, held end pose | Script T2: no frozen frames | T7, A03 | verified for one move |
| Move the hit mark after every retime or trim | New contact frame | Every reused attack | Compare the new clip's fastest frame with its mark | A03 | verified |
| Trim on a still or slow frame | Hand under 10% of its top speed; gap to the next pose under 0.2 m | Every trim | Script (A09 gap) | A09, T1 | 0.2 m from A09; 10% is a guess |
| Mirror the body by name swap: turns (x, −y, −z), hips position (−x, y, z) | Exact on our rigs (0.0 cm) | Any move | Script T3: mirrored pose against mirror image | T3, P2 | verified |
| Mirror costume bones by a twin found by position, not by name; drop the tracks of bones with no twin and let the spring bones move them | Twin within 1 cm of the mirrored rest position | Any mirrored imported clip | Script T3b | T3 | verified count, guess fix |
| Before keeping a mirrored move, look at it from the battle camera | Both forearms visible at contact | Attacks | Eye, or A05's visibility script | A05 | verified |
| Mirror a move only if the weapon may change hands, or the move has no weapon | | Weapon moves | Eye | P1 | guess |
| Put a layer only on a clip within 0.2 m of the pose it was made on, and only on spine, chest, neck, head or arms | Fade in and out over 12 frames | Leans, flinches, small fixes | Script: gap of the base to the layer's pose | S7, P5 | reported idea, guess numbers |
| Exaggerate only back, chest, neck, head, shoulders and upper arms | ×1.15 to ×1.5, from the clip's first pose | Attacks, victory, entrance | Script T5: no elbow past straight, feet unchanged | T5 | verified |
| If forearms or legs are exaggerated, stop the elbow at straight and re-plant the feet with leg IK | Forearm: faults from ×1.15. Whole body: feet slide from ×1.15 | Same | Script T5 | T5, S1, S2 | verified |
| Never exaggerate a turn past 180° | Check the largest turn before scaling | Same | Script | T5 | verified |
| Splice two attacks only after a search for the closest pair of frames | Cut A at least 6 frames after contact; enter B at least 8 frames before its strike | Combos from two clips | Script T4 | T4 | verified |
| Use the splice only if the gap is small; otherwise go through the idle or ready pose, a Star Rail in-between clip, or a bridge recipe pose | Under 0.2 m: join 5 to 9 frames. 0.2 to 0.5 m: 9 to 15 frames. Over 0.5 m: bridge | Same | Script T4 + A09 | T4, A09 | verified gaps, A09 lengths |
| Splice only moves that hold the weapon the same way | Hands are the farthest point in half the cuts | Weapon combos | Script T4b | T4 | verified |
| Share clips freely inside one body type | Main joints 0.0000 m apart | Welt, Mydei, Phainon, Archer, Gilgamesh, `aml_minion02` | Script T6: compare joint positions | T6 | verified |
| When choosing a new model, prefer one that matches an existing body type, or scale the whole model evenly | Same proportions | New characters | Script T6 | S12, T6 | reported practice, guess for us |
| Port to a different body with `--fit-body`, then check three numbers against the source | Closest hands within 3 cm on a two-hand grip; fastest hand per arm length within 15%; contact hand height per hip height within 10% | Ports | Script T6 (`dump_pose.gd` + `t6_cmp.py`) | T6 | verified measures, guess limits |
| If a port's strike got slower, speed up only the strike piece | Speed 1.1 to 1.2 on the strike piece | Ports | Script T6 | T6 | guess |
| Keep timing in frames when the body size changes; do not slow big characters down | Same frame counts | Anime-style moves | Eye | S12 | guess (Uma Musume uses the same motions at 135 to 180 cm) |

## 4. Symptoms table

| What looks wrong | Likely cause | Fix |
|---|---|---|
| The body stops dead for a moment in the middle of a reused move | Join blend between two pieces of the same clip, or a `hold` | `"blend": 0` and the one-frame step; a slow piece instead of `hold` |
| The strike vanishes or the hand teleports | Whole clip sped up past 1.3 | Keep the strike piece at 1.0, speed up only the slow parts |
| The move feels soft and floaty | Whole clip slowed below 0.85 | Slow only the wind-up, wait and way home |
| The hit lands at the wrong moment | Hit mark not moved after a retime or trim | Set the mark at the new contact frame |
| A pop at the start of a trimmed piece | Cut on a fast frame | Cut on a still or slow frame (gap under 0.2 m) |
| Cloth, belt or hair swings on the wrong side in a mirrored move | Costume bones with no twin, or named without Left/Right | Twin by position; drop the tracks of bones with no twin |
| The sword is in the wrong hand after a mirror | Weapon follows its hand | Mirror only moves where that is fine |
| A mirrored attack hides the arms | The fixed camera sees the other side | Keep the original, or aim the strike 30° up or down (A05) |
| Elbow bends backwards after exaggeration | Forearm turns scaled | Leave forearms and hands out, or stop at straight |
| Feet skate or sink after exaggeration | Legs or hips scaled | Leave hips and legs out, or re-plant with leg IK |
| An arm flips round in one frame after exaggeration | A big turn scaled past 180° | Scale less, or cap the turn |
| Spliced combo pops or slides between the two moves | Gap over 0.5 m | Go through the idle or ready pose, or a bridge pose |
| A layered lean puts a hand into the body or a foot off the floor | Layer added on a base far from its own pose, or on hips and legs | Layer only upper bones, only on close bases |
| Two-hand grip opens after a port | Different shoulder width | Hand IK to the weapon, or re-run the grip pass |
| A ported strike looks slower than the original | Fit passes soften the arm | Speed up only the strike piece; check the clearance caps |

## 5. Worked examples

### Example A: a slower "heavy" version of Welt's basic attack (built and measured)

Goal: a heavier-feeling cane strike from `Ani_Skill01` (151 frames, strike frames 61 to 64), with a longer wind-up and wait, the same strike, and a quicker way home. Built in Godot 4.8 with `move_clip.gd`: **verified** [T7]

```json
{"blend": 0.0, "parts": [
  {"clip": "imported/Ani_Skill01", "to": 0.85, "speed": 0.8},
  {"clip": "imported/Ani_Skill01", "from": 0.8558, "to": 0.95, "speed": 0.35},
  {"clip": "imported/Ani_Skill01", "from": 0.9667, "to": 1.25},
  {"clip": "imported/Ani_Skill01", "from": 1.2717, "speed": 1.3}
]}
```

(The `from` numbers are the last `to` plus the next piece's speed ÷ 60: 0.85 + 0.35/60, 0.95 + 1/60, 1.25 + 1.3/60.)

| Frames of the new clip | Piece | What the body does |
|---|---|---|
| 0 to 64 | Source 0 to 0.85 s at 0.8 | Wind-up, a quarter slower than the original |
| 65 to 81 | Source 0.86 to 0.95 s at 0.35 | The wait, stretched; still drifts |
| 82 to 99 | Source 0.97 to 1.25 s at 1.0 | End of wait, **strike 85 to 88 (4 frames, same as the original)**, contact about frame 88, follow-through |
| 100 to 157 | Source 1.27 to 2.5 s at 1.3 | Way home, quicker |

Measured: 158 frames (the original is 151); still frames before the strike 25 (original 10); strike 4 frames (original 4); fastest hand 0.16 m a frame (original 0.16); biggest turn 32° a frame (original 33°); **no frozen frame**. With `hold` in place of the slow piece the same move had 8 frozen frames, and with the default blend each join adds 9. Move the hit mark from frame 64 to frame 88. Welt's contact is later than A03's heavy range (36 to 54) already in the original; that is the source clip's timing, not the edit's.

### Example B: a left-handed copy of an imported attack (recipe for a future tool, not built)

1. For each main body bone: take the turn of its other-side twin, flip y and z. Hips position: flip x. (Exact on our rigs, T3.)
2. For each costume bone: find the bone whose rest position is the mirror of its own within 1 cm; copy that bone's turn the same way. No twin: remove its tracks so the spring bones move it.
3. Swap the weapon tracks' hand, or skip the mirror for weapon moves.
4. Find the new contact frame (unchanged) and copy the hit mark.
5. Look at it from the battle camera: both forearms visible at contact (A05).

### Example C: a two-move combo by splicing (Gilgamesh, measured)

Gilgamesh's basic (`Ani_Skill01`, contact frame 22) into his skill (`Ani_Skill02`, contact 103): the best pair is basic frame 115 → skill frame 71, gap 0.12 m. That is under 0.2 m, so a 5 to 9 frame join is enough: `{"clip": "imported/Ani_Skill01", "to": 1.917, "blend": 0.12}, {"clip": "imported/Ani_Skill02", "from": 1.183}`. Most other pairs measured over 0.5 m and need the idle or ready pose between them. **verified** gap [T4]; join length from A09.

## 6. What is unknown or disputed

- **Nobody has watched any of these clips in the running battle.** The limits come from earlier topics' frame rules and from scripts.
- **The 0.85 to 1.3 band** is judged on 10 attacks only. Epic's 15 to 20% is for walking, and it is a reported guideline with no named study behind it.
- **Layering over different base clips was not tested.** The rule comes from Unreal's documentation.
- **The exaggeration test used one simple method** (scale from the first pose). The Cartoon Animation Filter with its own settings (amplitude 3) was not run; the filter's σ comes from the motion's main frequency, which I did not reproduce.
- **Why ported strikes get slower** (−14% and −29%) is a guess; only two ports were measured.
- **Splice gaps use a strict measure** (the farthest of seven body points). A looser measure would pass more pairs.
- **Mirroring costume by position** was counted, not built. Hair that hangs to one side may still look wrong when mirrored.
- **Keeping timing the same across body sizes** is a guess for combat. Physics would slow big bodies down; Uma Musume's shared motions do not, but that source is about conversation scenes.
- **Not found:** a developer talk from HoYoverse, Kuro or Arc System Works on retiming or mirroring rules; a Japanese source on keeping anime timing when sharing motions across body sizes beyond the Uma Musume report.

## 7. Sources

Outside sources (all opened 2026-12-23):

- [S1] Wang, Drucker, Agrawala, Cohen, "The Cartoon Animation Filter", SIGGRAPH 2006: https://grail.cs.washington.edu/wp-content/uploads/2015/08/wang-2006-tca.pdf (verified)
- [S2] Bruderlin, Williams, "Motion Signal Processing", SIGGRAPH 1995: https://perso.liris.cnrs.fr/alexandre.meyer/teaching/master_charanim/papers_pdf/bruderlin95motionSignalProcessing.pdf (verified)
- [S3] Heck, Kovar, Gleicher, "Splicing Upper-Body Actions with Locomotion", Eurographics 2006: https://graphics.cs.wisc.edu/Papers/2006/HKG06/Splicing.pdf (verified)
- [S4] Gleicher, "Retargetting Motion to New Characters", SIGGRAPH 1998 (preprint): https://research.cs.wisc.edu/graphics/Courses/cs-838-1999/Papers/retarget-preprint.pdf (verified)
- [S5] Gleicher, Litwinowicz, "Constraint-Based Motion Adaptation", 1996 (cites Witkin and Popović's "Motion Warping"): https://core.ac.uk/download/206900998.pdf (verified; Motion Warping itself reported)
- [S6] Epic Games, "Mirroring Animation in Unreal Engine": https://dev.epicgames.com/documentation/en-us/unreal-engine/mirroring-animation-in-unreal-engine (verified)
- [S7] Epic Games, "Additive Animations" (UE3): https://docs.unrealengine.com/udk/Three/AdditiveAnimations.html (verified)
- [S8] Epic Games tech blog, "Adapting Lyra animation to your UE5 game": https://www.unrealengine.com/tech-blog/adapting-lyra-animation-to-your-ue5-game (verified that it says so; the guideline is reported)
- [S9] Epic Games, "Retargeting Operation Stack in Unreal Engine 5.8": https://dev.epicgames.com/documentation/en-us/unreal-engine/retargeting-operation-stack-in-unreal-engine-5-8 (verified)
- [S10] JC Delannoy, "Common Mistakes in Game Animation", Game Developer: https://www.gamedeveloper.com/programming/common-mistakes-in-game-animation (verified that it says so)
- [S11] V-Sekai, "Use the Humanoid Profile for Character Motion Mirroring": https://v-sekai.github.io/manuals/decisions/20240608-for-skeleton-mirroring-use-the-godot-humanoid.html (reported)
- [S12] GAME Watch, 「ウマ娘」魅力的な会話シーンは物量×演出の賜物！ (Cygames talk, 2021-11-13): https://game.watch.impress.co.jp/docs/kikaku/1366170.html (reported)
- [S13] Godot 4.8-stable class reference, generated with `--doctool` from the official build (verified)

Repo files read:

- [P1] `tools/anim/move_clip.gd` (parts, join blend, hold), `tools/anim/move.py`
- [P2] `tools/anim/pose_lib.gd` (`mirror_key`, `mirror_value`)
- [P3] `tools/anim/fit_body.gd`, `tools/anim/import_clip.gd` (`--fit-body`), `pipeline/gintoki/clips.json`
- [P5] `tools/anim/fix_clips.gd` (`bone_offsets`)
- [P6] `.claude/skills/animate-moves/SKILL.md`
- Earlier results: A01, A02, A03, A05, A09, B02, B05, B06, C01, D03, E02, E04, `../../results/13-animation-quality-and-retargeting.md`

Own tests (scripts in [`E05-scripts/`](E05-scripts/)):

- [T1] Strike length and hand step at 11 speeds, 10 Star Rail attacks
- [T2] One clip cut into two pieces, three join settings, in Godot 4.8 (`specs/`)
- [T3] Mirroring 6 heroes' basics two ways; costume bones without a twin
- [T4] 32 splices between basic, skill and ultimate of 6 heroes
- [T5] Exaggeration ×1.15, ×1.25, ×1.5 on 6 heroes, three bone sets
- [T6] Body proportions of 9 characters; two `--fit-body` ports compared in Godot 4.8
- [T7] Worked example A built in Godot 4.8 and measured
