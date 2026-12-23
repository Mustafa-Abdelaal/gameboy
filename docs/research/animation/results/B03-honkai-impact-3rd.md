# B03: Character animation in Honkai Impact 3rd

Researched and tested on 2026-12-23 against commit `4bae6cd`. Every web page in section 7 was opened on that date unless its line says otherwise. **Every frame number is at 60 frames per second.** Seconds = frames ÷ 60.

## 1. Read this first

1. **The answer:** what Honkai Impact 3rd's makers have published about its characters is about the *shape* of the body and face while it moves, not about timing. Faces are mixed from separate eye, brow and mouth shape sets. Elbows and knees are fixed with shapes that fade in by joint angle (a report of the talk says one for 90° and one for 140°). In its hand-keyed 2018 promotional film, almost every part of the rig also has a scale control, so a hand or foot can be made bigger towards the camera. Nothing frame-level about its in-game combat moves has been published, and I could not count frames from video here.
2. **How sure:** sure about those methods, because I read the developer's 2018 slides and a 2018 making-of in which the animators speak. Sure about my own tests on our two Honkai Impact models and three Star Rail rigs. Not sure about anything inside a single in-game move: no source gives held frames, smears or frame counts.
3. **Try first:** the **bend budget**. On our fan-made Kiana and Raiden Mei, keep elbows and knees at 110° or less in any pose that holds for more than about 6 frames. In my test, the share of joint skin that caves in grows two to eight times between 90° and 140°, the two angles where Honkai Impact adds its fixes.

**Marks.** **verified** = I read the original page or slides, or ran the measurement myself (then it says *measured* or *tested*). **reported** = someone else says so, or I read only a report or summary. **guess** = my judgement; test it. Codes such as S3 and M2 are listed in section 7.

**What other reports own.** General frame counts and ease words: A03. Showing speed: A04. Poses: A05. Overlap and settle: A06. Impact and weight: A08. Star Rail: B01. Genshin: B02. Ultimates: `../../results/12-ultimate-cinematics.md` and the F topics. This report owns *what Honkai Impact 3rd does and what we can copy from it*.

## 2. Findings

### 2.1 Words used here

| Word | Meaning |
|---|---|
| **Frame** | One picture out of 60 in a second |
| **HI3** | Honkai Impact 3rd (Chinese name 崩坏3, Japanese 崩壊3rd), a real-time 3D action game by miHoYo (now HoYoverse), released in 2016, made in Unity |
| **Valkyrie, battlesuit** | HI3's playable characters, and each version of one (Kiana has many battlesuits, each with its own moves) |
| **Evade** | HI3's dodge. A **perfect evade** is a dodge at the last moment before an enemy hit |
| **Time Fracture** (时空断裂) | What a perfect evade sets off: the enemies slow down sharply for a while |
| **Tag-in attack, QTE** | Switching characters in battle makes the new one arrive with an attack. A QTE (quick-time event) is a stronger tag-in that is offered when the enemy is in a special state (thrown in the air, frozen, stunned) |
| **Part 2** | HI3's second story arc, released 29 February 2024, with a reworked game |
| **PV** | Promotional video. HI3's PVs and animated shorts are made separately from the game, like a short anime film |
| **Hand keying** | An animator posing the character by hand, key pose by key pose |
| **Motion capture** (mocap) | Recording a real actor's movement and putting it on the character |
| **Rig** | The skeleton (bones) inside a model plus the controls the animator uses |
| **Skinning** | How the mesh (the model's surface) follows the bones. Each point of the mesh follows a few bones, each by a share called a **weight** |
| **Linear blend skinning** | The plain, standard kind of skinning used by game engines, Godot included. Where two bones meet at a sharp angle, the skin between them caves in, like a bent drinking straw |
| **Blend shape** (morph target, shape key) | A stored change of a mesh's shape, such as "smile", that can be faded in from 0 to 100 % |
| **Corrective shape** | A blend shape that fixes the caved-in skin at a joint. It is faded in automatically as the joint bends |
| **Helper bone** (twist bone) | An extra bone near a joint that takes part of a turn so the skin does not pinch. Star Rail uses these (`ElbowPart1` ...) |
| **Scale control** | A rig control that makes a bone, and everything it carries, bigger or smaller |
| **Cheat perspective** (嘘パース, "lie perspective") | Making a body part bigger or smaller than it should be so it looks closer to or further from the camera, as drawn anime does |
| **Bend angle** | How far a joint is folded: 0° is a straight arm or leg; 90° is a right angle |

### 2.2 What the developers say

HoYoverse has never given a public talk about how HI3's in-game combat moves are animated, that I could find in English, Chinese or Japanese. What exists is a 2018 technical talk, a 2018 making-of about a PV, a 2023 interview with the team that makes the animated shorts, and press interviews.

**F1. Unite Tokyo 2018 talk by Jack He, miHoYo's technical director** ("『崩壊3rd』開発者が語るアニメ風レンダリングの極意", the secrets of HI3's anime-style rendering). Most of it is about drawing style. The parts about moving characters: [S1] slides **verified**, [S2] report **reported**

- **Faces are blend shapes, in separate sets for eyes, brows and mouth**, with a "facial expression helper for animation mapping" (slide 55). The report adds that a custom face plugin and automatic mapping combine the sets into many expressions.
- **Bent joints are fixed with blend shapes that blend "between angles"** (slide 56). The report gives the detail: **each joint has two corrective shapes, one for 90° and one for 140°**, faded in by a Unity script by the joint's rotation, because a humanoid skeleton in Unity "deforms the joints and loses the human outline". The slide adds that extra bones "could also" be used; the speaker chose blend shapes because they look better.
- Fluids and destruction are made in Houdini and played back as Alembic files or as vertex-animation textures (slide 57). That is effects, not characters.
- A rain effect uses time-scaled slow motion and stretches each drop by its speed (slide 19). Again effects, not characters.

**F2. The PV "Queen descends" (女王降臨), CGWorld making-of, September 2018.** miHoYo wrote the storyboards and designs; the Japanese studio Wonderium animated it. The animators speak: [S3], [S4] **verified**, but **this is a PV, not the game**.

- "From the main body motion to the face, **99.9 % is hand-keyed animation**." Only some secondary motion (small jiggles) is automatic. [S3]
- **Almost every part of the character rigs has a scale control**, for anime-style cheat perspective. Example: a hand reaching towards the camera is scaled up more and more towards the fingertips. Scale controls were added for low, side and wide-angle shots that a real lens could not give. [S3]
- Faces start from blend shapes with some face bones added, tuned to the camera. **Blend shapes made for one shot only** were made "whenever needed", and many shots were fixed further by hand. The faces aim for "the best cel look as seen from the camera" even where the model's shape "breaks". [S3]
- Hair: a simple control sets the whole shape, a second control the detail, both inverse kinematics with forward kinematics on top (inverse kinematics: you place the end of a chain and the bones in between follow; forward kinematics: you turn each bone yourself). Kiana's skirt: a spline (a bendable curve) with forward kinematics on top. [S3]
- Eyes are built from separate objects (pupil, white, highlight) so the parts can move, and brow creases, nostrils and eyelid lines are separate parts switched on and off by the rig. [S4]
- In the robot sequence, "limited and full motion were mixed" with "tricky handling", and nearly every shot passed on the first try. [S3] (Limited motion means fewer poses, each held for several frames, as in drawn anime.)
- Effects: blurred trailing sparks were made to look like the brush strokes of hand-drawn anime effects, and lightning and smoke were drawn by hand. [S5]

**F3. The miHoYo animated-shorts team, interview, March 2023.** [S6] **verified** (the interview text; the team speaks about its films, not the game)

- "Don't fake it outright: **get the motion right first, then fake it for what the shot needs**" (不要直接“作假”，而是动作先做到位，再根据镜头表现力去“作假”).
- "Expression sets have to be made and bound into the 3D model in advance."
- Many "refined" effects still depend on frame-by-frame checking by hand.
- For the martial-arts short 渡尘, they consulted martial-arts teachers and studied tai chi to build starting moves, shoulder sinks and elbow drops into the storyboards.

**F4. Press interviews and official posts.**

- President Forrest Wei Liu, 2018: "We took inspiration from some classic action console games, such as Bayonetta and Devil May Cry", and the hardest part was fitting console-style combos onto a phone's virtual joystick. [S8] **verified**
- For Part 2 (2024), the official information says "all characters in Part 2's main story were given 'knees' and have jumping moves" (所有角色都加了“膝盖”，有了跳跃动作). [S9] **reported** (a GameGrape article quoting official information). The development team told GamesRadar "all characters will be able to jump freely". [S10] **verified**
- An official storyboard post for a story film says the hits on three heroes knocked into a wall are **staggered slightly in time** "to vary the rhythm and show Kevin's strength". [S11] **verified** (a story film, not combat)
- A professional motion-capture actor, in a video of their own playthrough of Part 2, writes that "most moves in HI3 parts 1 and 2 are not things a creature of Earth could do". They do **not** say they worked on the game. [S12] **reported**

**What this adds up to.** For the game's own combat moves there is no first-party word on hand keying or capture. HI3's moves are acrobatic and weapon-led, its PVs are 99.9 % hand-keyed, and a capture actor says the moves are not humanly possible. So hand keying is likely. **guess**

### 2.3 Timing: what is known

No frame counts for HI3 attacks, idles, hit reactions or returns were found anywhere: not in wikis, not in community spreadsheets, and not from datamining. Video sites are blocked from this machine (`www.bilibili.com` returned 403 through the proxy, and so did direct downloads from the HI3 wiki `houkai3rd.fandom.com`), so I could not count frames myself.

What players have written down, all **reported**:

| What | Number | Frames | Source |
|---|---|---|---|
| Evade animation | about 1 s | about 60 | [S7] |
| Untouchable time in an evade | about 0.8 s | about 48 | [S7] |
| Perfect-evade window | about 0.6 s | about 36 | [S7] |
| Slow-down after a perfect evade | 0.2 s | 12 | [S7] |
| Evade cooldown | about 1 s | about 60 | [S7] |
| Freeze, paralyse and stun effects (since version 5.6) | 5 s | 300 | [S15] |
| Frame-rate setting (2017) | 30 or 60 frames a second | | [S14] |

- **Time Fracture** slows the enemies "sharply" (急剧减慢) after a perfect evade, while the player keeps full speed. [S16] **reported**. Its length was not found.
- Some characters chain two evades; one has a short pause after its evade that a second evade can cut off; one battlesuit stays untouchable only "until its foot rises to waist height". [S17] **reported** (a 2016 guide)

So HI3's known timing tricks are **slow motion for everyone but the hero** and quick, untouchable dodges. Both are game rules played around the clips, not things inside a clip.

### 2.4 Faces

- **Three separate sets (eyes, brows, mouth)**, mixed to make many expressions. **verified** for HI3's game [S1]
- **Expression overlays in the shader.** A community rebuild of HI3's Part 2 character shader (HoyoToon) reads a face expression texture with four channels: one blush colour and three shadow colours, each with its own 0-1 strength (`_ExpBlushIntensityR`, `_ExpShadowIntensityG`, `_ExpShadowIntensityB`, `_ExpShadowIntensityA`), and an option to let the expression change the outline width. [S13] **reported** (a community rebuild, not the game's own file). So an HI3 face can blush or darken under the eyes by turning up a number, without changing its shape.
- **Shot-only shapes** in the films: faces are made to look right from the camera even if the model breaks. [S3] **verified** for the PV

### 2.5 How the models are built, and what our two models are

The project holds three files of HI3 characters. I read them. [M1] **verified** (measured)

| File | What it is | Bones | Extra bones (hair, skirt, helpers) | Blend shapes |
|---|---|---|---|---|
| `assets/characters/kiana_honkai_impact.glb` | Fan model from Sketchfab (CC-BY 4.0, by ilyakardailskiy), no skeleton | 0 | 0 | 0 |
| `assets/characters/kiana_rigged.glb` | The same kind of model with a Mixamo skeleton added | 65 (`mixamorig:...`) | 0 | 0 |
| `assets/characters/raiden_mei/raiden_mei.glb` | Fan model with a Mixamo skeleton added (`pipeline/raiden_mei/manifest.json`) | 65 (`mixamorig:...`) | 0 | 0 |

- **These are not HI3's own rigs.** They have no hair, skirt or helper bones and **no blend shapes at all**, so their faces cannot change and their hair and skirts move rigidly with the body. Their mesh names were already lost (replaced by broken characters) before they reached the project.
- **We have no HI3 game rig to read**, and I found no public description of one. How many bones HI3's own models have, and how its hair and cloth move in play, is not known here.
- Polygon counts: HI3's models had 10,000 to 20,000 polygons, against about 40,000 in Star Rail. **reported** here; B01 verified it in a 4Gamer report of a GDC 2025 talk.
- Compare: Star Rail fixes its joints with **helper bones**, not corrective shapes (B01, verified there), and Genshin uses twist bones (B02). HI3, in 2018, chose **corrective blend shapes** [S1]. All three solve the same problem: plain skinning caves in at a bent joint.

### 2.6 My test: how much skin a joint loses, and how often it bends that far

**Test 1, the cave-in.** I bent the elbows and knees of our Kiana and Raiden Mei to 45°, 90°, 120° and 140° with plain linear blend skinning (what Godot does), and measured how far each point of the skin near the joint stays from the bone, compared with the straight limb. [M2] **verified** (tested in Python on the model files; not rendered or looked at)

| Bend | Points that lost more than 30 % of their distance (8 joints: 2 models × 2 elbows and 2 knees) | Worst tenth of points keep |
|---|---|---|
| 45° | 0 to 5 % | 83 to 92 % |
| 90° | 3 to 12 % | 69 to 81 % |
| 120° | 8 to 23 % | 47 to 75 % |
| 140° | **15 to 32 %** | **33 to 67 %** |

- Up to 90° the joints mostly hold. **From 90° to 140° the caved-in share grows two to eight times**; Kiana's knees are the worst joints measured. This matches the two angles HI3 chose for its fixes [S1]: one shape where the trouble starts, one where it is worst. **verified** for our models; the link to HI3's choice is a **guess**
- Some of the inner skin of a real elbow does fold, so not every lost point is a fault. The test counts all of them, so it overstates the fault a little.

**Test 2, how often the Star Rail clips bend that far.** I measured the elbow and knee bend in every frame of all 70 clips of Welt, Mydei and Phainon (battle and field moves). [M3] **verified** (measured)

- **Elbows pass 90° in 13 to 27 % of all frames** (per arm and character), and pass 140° in at most 0.2 %.
- **Knees pass 140° only in defeat and revive clips** (up to 5.8 % of frames); they pass 120° also in a few lunges and strikes.
- How long matters. Mydei's `Ani_Skill21` passes 120° for only **5 frames** (87 to 91) during the swing. Welt's `Ani_Ultimate` **holds** the left elbow above 120° (up to 140°) from frame 101 to frame 165, more than a second (section 5.1).

So if Star Rail clips are put on Kiana or Raiden Mei, deep bends will happen (our own recipes so far stay well inside, section 5.2). A deep bend that **passes** in a few frames is hard to see. A deep bend that **holds** shows the cave-in. **guess** for the "hard to see" part; it was not rendered.

### 2.7 Bone scaling, swapped meshes, smears, camera, hands

- **Bone scaling:** almost every rig part has a scale control in the 2018 PV [S3] **verified**. Whether in-game moves use bone scaling was **not found**.
- **Swapped meshes:** eyes, brow creases, nostrils and eyelid lines are separate parts switched on and off in the PV [S4] **verified**. In the game, not found.
- **Smears and afterimages:** none documented for the game. The PV's sparks were blurred to look like drawn effects [S5].
- **Camera cheats:** the PV faces and scale controls are tuned per shot, from the camera [S3]. In-game, not found.
- **Hands:** not found.
- **Frame rate:** the game renders at 30 or 60 frames a second, the player's choice [S14]. Whether any move uses held frames (limited motion) was **not found**. The PV mixes limited and full motion for robots [S3].

### 2.8 What a one-person project can copy, ranked by gain for the effort

| Rank | What | Gain | Effort | Mark |
|---|---|---|---|---|
| 1 | **Bend budget:** keep held elbows and knees at 110° or less on models without helper bones or corrective shapes (our Kiana and Raiden Mei) | Removes the most visible skin fault | Nothing: a rule for recipes, and a look at the strip | tested [M2], [M3]; the 110° line is a guess |
| 2 | **Get the motion right first, then cheat for the battle camera:** look at every key pose from the battle camera last, and fix only what that camera sees | Better poses with no new tools | Low | verified for HI3's films [S6]; guess for our use |
| 3 | **Slow everyone but the hero** at the big moment, about 12 frames (0.2 s) | A clear "now" beat, cheap | Low: a time-scale on the other actors | reported [S7]; guess for our use |
| 4 | **Faces from separate eye, brow and mouth sets** | Many expressions from few shapes | Medium: our HI3 fan models have no blend shapes, so they need sculpting in Blender; Star Rail faces already work through `FacePlayer` (bones) | verified [S1] |
| 5 | **Blush and under-eye shadow as shader numbers** keyed in the clip | Strong anime feeling on hits and victories without new shapes | Low to medium: a face mask texture and two shader numbers | reported [S13]; guess for our use |
| 6 | **Corrective shapes at 90° and 140°** on key heroes, faded in by a script from the joint angle | Allows deep held bends | Medium per model (two shapes per joint, made in Blender) | verified as HI3's method [S1], [S2]; untested here |
| 7 | **Scale "cheat perspective"** on a hand or foot towards the camera | Bigger, closer-looking strikes | Needs recipe support for scale, which does not exist yet; better kept for ultimates | verified for HI3's PV [S3] |

**Not worth copying for this game** (guess): HI3's **tag-in entrance**, where a character arrives already attacking, suits a real-time game where the player switches mid-fight. Star Rail's calm entrances (B01; the lint's `entrance` moment expects slow arms) fit a turn-based game better. HI3's **whole-scene Time Fracture** needs a dodge, which our combat does not have; only the short "slow the others" beat (rank 3) carries over.

## 3. Rules table

"Our recipe" means the JSON recipe format in `docs/pipeline/authoring-animations.md`. In a recipe, a `LowerArm` key's x is about minus the elbow bend (x -90 ≈ a 90° bend). "Lint" is `python3 tools/anim/lint_recipe.py <recipe.json> --moment <moment>`. "Bend script" is `python3 -I docs/research/animation/results/B03-scripts/bend_frames.py <character> <clip> <elbow_L|elbow_R|knee_L|knee_R>`.

| Rule (an instruction) | Numbers (frames at 60 fps, degrees, metres) | Which moves | How to check it (script or eye) | Source | Mark |
|---|---|---|---|---|---|
| On a model with no helper bones and no corrective shapes, keep held elbows and knees within the bend budget | Held more than 6 frames: bend ≤ 110°. Passing through: up to 140° for ≤ 6 frames. Never past 145° (the lint limit) | Every move on Kiana, Raiden Mei and other Mixamo-rigged models | Script: bend script on the built clip (frames over 110, over 120). In a recipe: `LowerArm` x ≥ -110 on any key that is held | [M2], [M3], [S1] | tested for the cave-in; guess for the 110° and 6-frame lines |
| Let a deep bend happen in the fast part of a strike, not in the hold | Over 120° for at most 5 to 6 frames (Mydei's swing: 5) | Attacks, heavy attacks | Bend script: each run over 120° is ≤ 6 frames | [M3] | verified for Mydei; guess as a rule |
| Fold the knee deeply only where the body goes down | Knee past 140° only in defeat, revive and kneel; past 120° also in a deep lunge | Defeat, revive, heavy lunge | Bend script on the knees | [M3] | verified for 70 Star Rail clips |
| On a hero who must hold a deep bend, add two corrective shapes per joint | One shape for 90°, one for 140°; strength 0 at the lower angle, 1 at its own angle (blend between) | Key heroes, close-up poses | Eye: elbow strip at 90° and 140° from the battle camera | [S1], [S2] | verified as HI3's method; untested in Godot |
| Mix faces from separate eye, brow and mouth sets | One shape each from eyes, brows, mouth; strength 0-1 | Faces on any model with face shapes | Script: list the model's blend shapes; expect three groups | [S1] | verified as HI3's method |
| For a blush or a dark look, raise a shader number, not the mesh | Blush 0 → 1 over about 10 frames, hold, back over 20 (guess) | Victory, hurt, defeat faces | Eye: face strip | [S13] | reported for HI3; guess for the numbers |
| Pose for the truth first, then cheat for the battle camera | Check every key pose from the battle camera after the motion is right | All moves | Eye: picture strip from the battle camera | [S6] | verified for HI3's films |
| Cheat perspective with scale only towards the camera, and only in close shots | Scale grows towards the fingertip or toe (HI3's PV) | Ultimates and close-ups (separate cinematic skill) | Eye: from the shot's camera only | [S3] | verified for HI3's PV; not available in recipes yet |
| Slow the others, not the hero, on a dodge or counter beat | Others at slow motion for 12 frames (0.2 s); hero at full speed | A dodged or countered attack | Script: the other actors' animation speed is below 1 for 12 frames | [S7] | reported; guess for our use |
| Make a dodge untouchable for most of its length | About 48 of 60 frames untouchable (0.8 of 1 s) | Dodge (if the game ever adds one) | Read the dodge rule | [S7] | reported |
| Stagger several hits on several targets slightly in time | Targets react a few frames apart, not on the same frame (frame gap not given) | Hits on several targets | Eye: reactions do not start on one frame | [S11] | verified (story film); guess for the gap |
| Keep a stun as a held, looping state that lasts much longer than one clip | HI3's freeze, paralyse and stun last 5 s (300 frames); loop the stagger clip | Stagger loop | Read the stagger state's length against the loop clip | [S15] | reported |

## 4. Symptoms table

| What looks wrong | Likely cause | Fix |
|---|---|---|
| The inside of the elbow or knee caves in, like a bent straw | A deep bend held on a model with plain skinning, no helper bones and no corrective shapes | Keep held bends ≤ 110°; or add two corrective shapes (90°, 140°) |
| The cave-in flickers only during the swing | A deep bend in the fast part | Usually leave it; check it is ≤ 6 frames |
| Kiana's or Mei's face never changes | Our fan models have no blend shapes and no face bones | Sculpt eye, brow and mouth shapes in Blender, or use a face texture swap |
| A face looks fine in the editor but odd in battle | Tuned from the front, not from the battle camera | Check and fix from the battle camera only |
| Hair and skirt move like hard plastic on Kiana or Mei | No hair or skirt bones in these models | Add chains in Blender, or keep the hair and skirt short; see `docs/research/results/07-cloth-hair-and-physics-bones.md` |
| Three enemies react at the very same frame and it looks mechanical | Reactions triggered together | Offset each target by a few frames |
| A dodge or counter beat does not read | Everything moves at the same speed | Slow the others for about 12 frames; keep the hero at full speed |
| A hand reaching at the camera looks small | No cheat perspective | In an ultimate close-up, scale the hand up towards the fingertips (needs scale tracks) |
| A deep kneel or lunge on Kiana looks broken at the knee | Knee past 140° with plain skinning | Raise the hips or open the knee to ≤ 120°, or add a knee corrective shape |

## 5. Worked examples

### 5.1 Where the bend budget bites in real Star Rail clips (measured)

Bend angles from the bend script, every 6 frames. **verified** (measured [M3])

**Welt, `Ani_Ultimate`, left elbow (205 frames).** A held deep bend: the case the budget is for.

| Phase | Frames | Left elbow bend | On Kiana or Mei |
|---|---|---|---|
| Arm almost straight | 0-90 | 6° | fine |
| Arm folds in | 90-101 | 6° → 120° | passes the 90° line at frame 98 |
| **Held deep fold** | **101-165** | **over 120°, up to 140°** (140° at frames 117-118) | **65 frames past 120°: over a second of visible cave-in** |
| Unfolds | 165-186 | 128° → 30° | back under 90° at frame 172 |
| Settles | 186-204 | 25° to 40° | fine |

**Mydei, `Ani_Skill21`, right elbow (251 frames).** A passing deep bend.

| Phase | Frames | Right elbow bend | On Kiana or Mei |
|---|---|---|---|
| Ready and wind-up | 0-84 | 46° to 67° | fine |
| **Strike** | **86-92** | **past 90°, peak 134° at frame 88** | 5 frames past 120°: hard to see |
| Follow-through and hold | 96-174 | 24° to 78° | fine |
| End | 180-250 | 23° | fine |

**What to do with Welt's ultimate on Kiana:** open the held elbow to 110° (in a recipe: `LowerArm` x no lower than -110 on the held keys), or add the 140° corrective shape for that one pose. Mydei's swing can stay.

### 5.2 A basic attack checked against the bend budget

The B02 closing-pose heavy recipe (`research/B02-genshin-impact/B02ClosingPose.json` in the shared project files) was read key by key for its elbows. **verified** (read; lint run [M3])

| Key pose | Frame | Right elbow (`R_LowerArm` x) | Left elbow (`L_LowerArm` x) | Inside the budget? |
|---|---|---|---|---|
| Wind-up | 26 | -65 (65° bend) | -38 | yes |
| Wait (held) | 26-40 | -65 | -38 | yes, held 14 frames at 65° |
| Contact | 45 | -6 | -32 | yes |
| Follow-through and slide | 54-66 | -14 | -32 | yes |
| Closing pose (held) | 66-90 | -14 | -32 | yes |
| Home | 130-133 | -16 | -16 | yes |

Lint for the heavy moment: 0 FAIL, 0 WARN. **tested**. So the recipes written so far already stay well inside the budget; the budget matters for **imported** clips (Star Rail, Mixamo) put on Kiana or Raiden Mei, and for recipes with a guard, a fist at the chest or a kneel.

### 5.3 How a corrective shape would be driven (not tested)

For a hero who must hold a deep bend, HI3's method in Godot terms: **guess** for the code, **verified** for the method [S1], [S2]

1. In Blender, bend the elbow to 90° and sculpt the inside back into shape. Save it as a shape key `fix_elbow_L_90`. Do the same at 140° (`fix_elbow_L_140`, sculpted on top of the 90° fix).
2. In the game, each frame, read the elbow bend angle *a* (the angle between upper arm and forearm, as the bend script computes it).
3. Set `fix_elbow_L_90` to clamp(*a* ÷ 90, 0, 1) and `fix_elbow_L_140` to clamp((*a* − 90) ÷ 50, 0, 1). Godot's `MeshInstance3D.set_blend_shape_value()` sets a shape's strength.
4. Check from the battle camera at 90°, 120° and 140°.

Not built or looked at: Godot is not installed on the research machine, and our two models have no shape keys yet.

## 6. What is unknown or disputed

- **Everything frame-level about HI3's in-game moves:** frames per phase of an idle, a basic attack, a skill, a hit reaction and a return; held frames; smears. No developer, wiki or community source gives them. I could not count frames from video: `www.bilibili.com` and direct downloads from `houkai3rd.fandom.com` are blocked from this machine (403 through the proxy), as YouTube was for earlier reports. The owner can count from their own recordings with the script in `docs/research/results/12-ultimate-cinematics.md` section 1.7.
- **Hand keying or motion capture for the game's combat moves:** not stated anywhere. The PV is 99.9 % hand-keyed [S3]; a capture actor says the moves are not humanly possible [S12]. Hand keying is a **guess**.
- **The 90° and 140° numbers** come from a journalist's report of the talk [S2]. The slides themselves say only "using blendshape interpolate between angles" [S1]. Treat the angles as **reported**.
- **HI3's own rigs** (bone count, hair and cloth bones, helper bones) are unknown here: the project holds only fan models, and I found no public description.
- **Bone scaling, swapped meshes and per-shot fixes** are documented for the 2018 PV only. Whether the game uses them is unknown.
- **What "given knees" means for Part 2** [S9] is not explained. Read with GamesRadar's quote [S10], it most likely means every main-story character gained jump moves. **guess**
- **The expression overlay** comes from a community rebuild of the shader [S13], not from HoYoverse.
- **Player numbers** (evade 1 s, 0.8 s untouchable, 0.6 s window, 0.2 s slow-down) are from an old wiki revision [S7]; they may have changed since. Time Fracture's length was not found.
- **My cave-in test** measures distance to the bone, not looks. Real skin folds a little on the inside of a bent joint, so the test overstates the fault. Nothing was rendered. The 110° budget and the 6-frame line are my judgement from the table, not a measured threshold.
- **Not opened:** Zhihu (blocks automated reading, including "《崩坏3》的战斗节奏拆解分析", an analysis of HI3's combat rhythm), the HI3 English fandom wiki (returned an error), the mihoyo fandom transcript of the Unite Beijing 2018 talk (returned an error), an official Bilibili article on the interlude PV team (no text shown), and every official video (not watchable here).

## 7. Sources

All opened on 2026-12-23 unless the line says otherwise. Some pages were read from a stored copy; the date of that copy is given.

**Outside sources**

| Id | Source | Used for | Mark |
|---|---|---|---|
| S1 | Jack He (miHoYo), "【Unite Tokyo 2018】『崩壊3rd』開発者が語るアニメ風レンダリングの極意", slides, May 2018, slides 19 and 55-57: https://www.docswell.com/s/UnityJapan/KWLQP5-unite-tokyo-20183rd (stored copy of 2026-12-22) | F1, 2.4, rules | verified (slide text) |
| S2 | 宮居春馬, gamebiz, "【Unite Tokyo 2018】『崩壊3rd』流のアニメ風レンダリング技術を開発者が語る…", 24 May 2018: https://gamebiz.jp/news/211367 (stored copy of 2026-12-22) | F1 (the 90° and 140° shapes) | reported |
| S3 | 峯沢琢也 and others, CGWORLD.jp, "限られた時間で最大限の成果を生んだリギング＆アニメーション～…『崩壊3rd』PV『女王降臨』Vol.2", 11 September 2018: https://cgworld.jp/feature/201809-cgw241hs-houkai3rd02.html and https://cgworld.jp/feature/201809-cgw241hs-houkai3rd02-2.html | F2, 2.7, rules | verified (for the PV) |
| S4 | CGWORLD.jp, same feature, Vol.1, 7 September 2018: https://cgworld.jp/feature/201809-cgw241hs-houkai3rd01.html | F2 | verified |
| S5 | CGWORLD.jp, same feature, Vol.3 (effects and compositing): https://cgworld.jp/feature/201809-cgw241hs-houkai3rd03.html | F2, 2.7 | verified |
| S6 | Pel, 机核 GCORES, "独家丨六年陪伴上亿播放，《崩坏3》动画团队赤诚分享", 18 March 2023: https://www.gcores.com/articles/163503 | F3, rules | verified |
| S7 | Houkai Impact 3rd Wiki, "Combat system", revision 8887: https://houkai3rd.fandom.com/wiki/Combat_system?oldid=8887 | 2.3, rules | reported |
| S8 | Iain Harris, PocketGamer.biz, "Hack and slash: The making of MIHOYO's Honkai Impact 3rd", 2 May 2018: https://www.pocketgamer.biz/asia/interview/68023/the-making-of-mihoyos-honkai-impact-3rd/ | F4 | verified |
| S9 | 灰信鸽, GameGrape on Tencent News, "米哈游这款「新」游，做了整整7年", 1 February 2024: https://news.qq.com/rain/a/20240201A09O6C00 | F4 | reported |
| S10 | Austin Wood, GamesRadar+, "What's next for Honkai Impact 3rd ...", 5 April 2024: https://www.gamesradar.com/uk/whats-next-for-honkai-impact-3rd-the-genshin-impact-devs-original-hit-rpg-girl-friends-aerial-combat-and-a-point-of-entry-for-newcomers-after-7-years-of-lore/ | F4 | verified |
| S11 | 崩壊3rd公式 (official account), HoYoLAB, "【デザイン秘話】「真理の名を以て」絵コンテ" (no date shown; images from December 2022): https://www.hoyolab.com/article/14747999 | F4, rules | verified |
| S12 | 曦曦鱼SAKANA, Bilibili video description, "用动捕演员的方式打开崩坏3第二部", 4 February 2024: https://www.bilibili.com/video/BV1HJ4m1b75X/ (description only; video not watched) | F4, 6 | reported |
| S13 | HoyoToon, commit `d9e5ca2f312bf16fba89dee67d32c08b482dcda4` (10 August 2026), `Shaders/Honkai Impact/HoyoToonHonkaiImpactPart2.shader` lines 70-84 and `Includes/Part2-common.hlsl` lines 94-104: https://github.com/Hoyotoon/HoyoToon | 2.4, rules | reported (community rebuild); the code read is verified |
| S14 | 游民星空 GamerSky, "崩坏3画质配置功能详解", 7 February 2017: https://wap.gamersky.com/sygl/Content-865455_3.html | 2.3, 2.7 | reported |
| S15 | Inari_Wolf, HoYoLAB, "[5.6 Beta Guide] Status Ailments/Debuffs/Trauma": https://www.hoyolab.com/article/4159571 | 2.3, rules | reported |
| S16 | Tencent 游戏学堂, "《崩坏3rd》给你一个战斗公式，如何为世界上所有的美好而战", 18 September 2017 (a player's analysis): https://gwb.tencent.com/community/detail/117428 | 2.3 | reported |
| S17 | 17173, "崩坏3闪避技能是什么? 崩坏3闪避技能详解", 9 December 2016: https://news.17173.com/z/bh3/content/12092016/150439770.shtml | 2.3 | reported |

Also read, with nothing usable on how the characters move: Famitsu's 2017 interview with Cai Haoyu and Li Chengtian (https://app.famitsu.com/20170412_1016097/), Famitsu on the 2023 documentary "そして、物語が残る" (https://www.famitsu.com/news/202304/14298504.html), GameGrape's 2021 review of the game (https://www.sohu.com/a/509015709_204824), 電腦王阿達 on the TGS 2023 interview (https://www.kocpc.com.tw/archives/513417), Tencent Cloud's repost on the Unite Beijing 2018 talk (https://cloud.tencent.com/developer/news/659874, rendering only), GCORES 2018 on mobile action games (https://www.gcores.com/articles/96966), GameRes 2016 (https://www.gameres.com/696283.html), 爱范儿 2016 (https://www.ifanr.com/app/731138), the HoYoLAB designer interviews https://www.hoyolab.com/article/17123881 and https://www.hoyolab.com/article/28582045, and the Wikipedia article (https://en.wikipedia.org/wiki/Honkai_Impact_3rd, stored copy of 2026-12-07).

**This project's files** (commit `4bae6cd`, verified): `assets/characters/kiana_honkai_impact.glb`, `assets/characters/kiana_rigged.glb`, `assets/characters/raiden_mei/raiden_mei.glb`, `pipeline/raiden_mei/manifest.json`, `assets/characters/{welt,mydei,phainon}/*_imported.res` and `*_reset.res`, `docs/assets.md`, `docs/pipeline/authoring-animations.md`, `docs/pipeline/face-expressions.md`, `tools/anim/lint_recipe.py`, `docs/research/animation/results/B01-honkai-star-rail.md`, `docs/research/animation/results/B02-genshin-impact.md`, `docs/research/animation/first-pass/anime-games.md`.

**Our own tests** (scripts in `B03-scripts/`; the forward-kinematics helpers `fk.py`, `anims.py`, `gdres.py` and `glbskel.py` are copied from the A06 research scripts in the shared project files; nothing in the game was changed)

| Id | Test | Limits |
|---|---|---|
| M1 | Bones, blend shapes and mesh parts read from the three HI3 `.glb` files (`glbinfo.py`) | Fan models only; no HI3 game rig was available |
| M2 | Elbows and knees of Kiana and Raiden Mei bent to 45°, 90°, 120° and 140° with linear blend skinning; share of skin points near the joint whose distance to the bone fell by more than 30 % (`limb_collapse.py`) | Python maths, not rendered; bends forward (elbow) and backward (knee) only; counts natural inner folds as loss |
| M3 | Elbow and knee bend per frame in all 70 Star Rail clips of Welt, Mydei and Phainon (`bend.py`, `bend_frames.py`), and the lint run on the B02 closing-pose recipe | Three characters; bend = angle between upper and lower limb from forward kinematics without Godot |

### Corrections to what our files say

| Where | Says | What is true | Mark |
|---|---|---|---|
| `first-pass/anime-games.md`, tricks table | Swapped eyes and mouths: Naruto, HI3, by blend shapes "or swap the face texture by key" | For HI3 the source shows blend-shape sets (eyes, brows, mouth); no face-texture swap is documented for HI3 | verified [S1] |
| `first-pass/anime-games.md`, HI3 section | "Nothing found about how body moves are made" | Still true for the game. For its PVs: 99.9 % hand-keyed, with scale controls on almost every rig part | verified [S3] |
| `tools/anim/lint_recipe.py` | Elbow FAIL only past 145° | Right as a hard limit. On models without helper bones or corrective shapes, held bends past about 110-120° already cave in visibly; a WARN for held keys below `LowerArm` x -110 would catch it (not added; a suggestion) | tested [M2]; guess for the WARN |
