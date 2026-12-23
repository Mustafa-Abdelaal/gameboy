# B05: Character animation in Wuthering Waves

Researched and tested on 2026-12-23 against commit `4bae6cd` (lint script unchanged at `55c9f10`). All sources were opened on that date unless the line says otherwise. **Every frame number is at 60 frames per second.** Seconds = frames ÷ 60.

## 1. Read this first

1. **The answer:** Wuthering Waves (by Kuro Games, made in Unreal Engine 4.26) builds almost every character's moves from motion capture in its own 36-camera studio, around a real-world movement theme (dance, rhythmic gymnastics, lion dance with kung fu), then lets animators push or replace what a body cannot do. Star Rail's turn-based battles hold a long wind-up; Wuthering Waves does the opposite. Every opening hit lands fast and at about the same time whatever the weapon (12 frames), and the weight goes **after** the hit, into a later finisher, a longer recovery and a short hit stop that slows the attacker to a crawl instead of freezing them.
2. **How sure:** sure about the timing (read by a community tool from the game's own animation files for 61 characters, 49 of them with a basic chain, not counted from video) and fairly sure about the method (two official developer videos, read as transcripts, and two interviews). Not sure about anything inside a single move (held frames, smears, key poses): nobody has published that and video could not be studied here.
3. **Try first:** for quick fighters, keep the heavy's wind-up as short as the basic's and spend the extra time after contact: a 12-frame follow-through, a held guard and a 30-frame blend home, as in section 5.3. It passed the lint check with no warnings.

**Marks.** **verified** = I read the original page or file, or ran the measurement or test myself (then it says *measured* or *tested*). **reported** = someone else says so, or I read only a transcript, a summary or a community extraction of the game files. **guess** = my judgement; test it. Codes such as S3 and M1 are listed in section 7.

**What other reports own.** General frame counts and ease words: A03. Showing speed: A04. Overlap and settle: A06. Held frames: A07. Impact: A08. Star Rail: B01. Genshin: B02. Punishing: Gray Raven (Kuro's earlier game): B06. This report owns *what Wuthering Waves does and what we can copy from it*.

## 2. Findings

### 2.1 Words used here

| Word | Meaning |
|---|---|
| **Frame** | One picture out of 60 in a second |
| **Montage** | Unreal Engine's name for one playable animation clip with markers on it, such as `AM_Attack01` |
| **Notify** | A marker placed on a frame (or a span of frames) of a montage that tells the game to do something there: spawn a hit, open the input window, move the camera |
| **Basic chain** | Pressing attack again and again plays attack 1, attack 2 and so on. "Opener" here is attack 1, "finisher" the last attack of the chain |
| **Hit frame** | The frame where the attack's damage is created, counted from the start of that montage |
| **Next input** | The frame from which the next attack can be queued (Kuro's marker `StateNextAtt`, "next skill") |
| **Control back** | The frame where the game ends the skill (marker `EndSkill`); the player can do anything from here |
| **Battle stand** | The marker `FightStand` ("set battle standby"), late in the montage; the clip's last stretch after it blends to the idle |
| **Hit stop** | The short stop or slow-down at the moment of a hit. Kuro calls the attacker's one 攻击顿帧 ("attack stop frame") |
| **Motion capture** (mocap) | Recording a real actor's movement with cameras and putting it on the 3D character |
| **Optical / inertial capture** | Optical: cameras track markers on the actor's suit. Inertial: small motion sensors (here in gloves) measure the movement themselves |
| **Hand keying** | An animator posing the character by hand, key pose by key pose |
| **Blend shape** (morph target) | A stored change of a mesh's shape, such as "smile", that can be faded in from 0 to 100 % |
| **RBF** (radial basis function) | A maths method rigs use to blend corrective shapes or helper bones from the angle of a joint, so an elbow or shoulder keeps its volume |
| **Root motion** | Movement of the whole character that is stored in the clip itself rather than added by code |
| **Socket** | A named attachment point on the skeleton, such as the right hand or the back, where a weapon can hang |
| **Intro skill** | The attack a character plays when switched into the fight |
| **Tune Break** | A finishing move on a weakened enemy, played with a cut-in |
| **Resonance Liberation** | Wuthering Waves' ultimate. Ultimates belong to the separate cinematic topic (F01-F06) |

### 2.2 What the developers say

Kuro Games has given no public talk on combat animation that I could find. Its own words come from official developer videos and interviews. The useful ones:

**F1. Combat art lead 阿鹏 and combat designer 小赖, official developer video "art" episode (22 October 2025), read through 17173's write-up of 23 October.** **reported** [S2]

- They build combat moves on a **theme** (主题化): "real-world movement elements", then extend it with the gameplay mechanics.
- For Iuno (尤诺) the theme is rhythmic gymnastics and dance, for a light, moonlit look.
- The animators **sometimes perform the moves themselves** "to feel how force is generated, then extract the core motions".
- **Personality lives in the timing.** Zani (赞妮) moves in a lazy, sleepy way before her flame form, so her skill **recovery (后摇) is slower**; after the change she moves with more force.
- Cartethyia (卡提希娅) has two forms: the small one is light and agile, the big one chains skills more tightly to show her presence. The big form got its own set of exploring moves because one combat entrance would have locked her into one skill.
- Characters start from a concept that the writers and combat designers agree on; the combat designers then brainstorm "what the battle looks like" together with the animation and effects artists.
- A boss, the false Sovereign (伪作的神王), moves lightly and fast on purpose, as the opposite of its heavy black serpent; the serpent was first planned as its arm but was split off because it did not look striking enough.
- The team wants "more varied hit reactions", such as local damage when one body part is hit again and again.

**F2. Performance team (牧夫), combat designer (Go策划) and level designer (J策划), official developer video on cutscenes and trailers (3 June 2026), read through 游戏葡萄's write-up of 4 June.** **reported** [S1]

- "We used more motion capture than ever", with both big expressive acting and subtle small movements. As a new try, they **recorded the voice before the capture**, so the actor moved to the voice's feeling and rhythm.
- Faces: expression planning starts with the concept art. Artists first draw a **2D sheet of expressions, deliberately exaggerated** "to test the limits of the emotion", then build them into a 3D expression library, then keep tuning them in each scene.
- Their early expression library was made for the **front view**. Low and side camera angles showed "dead angles" in the 3D-drawn-as-2D look, so on close-ups they **check every frame and redraw or add shapes**. Example: from a low camera the face looks rounder, so they **narrow the face** for that shot.
- A villain, Nabomo (娜波摩), was rebuilt as a wooden-puppet structure with a puppet-like, stuttering movement set: "the held frames of every action were made specially". The capture actors could not imagine how a puppet moves, so the first capture "was not a puppet, it was a zombie" and took several rounds. (The write-up puts the held-frame line under the interviewer's label Q策划, though it reads like J策划's answer.)
- A mech's low gliding moves "would feel floaty, with no sense of weight" on a normal character; jets in the design make players accept them.
- Mech hits use sparks from metal hitting metal, "purely for realism", and the sound team leads each mech hit with a high metal-tearing sound and a deep rumble for the explosion.

**F3. The studio itself (AUTOMATON visit, published 23 December 2026).** **verified** (I read the report) [S5]

- Kuro's own capture studio uses an **optical system of 36 cameras** plus **two sets of inertial gloves for the fingers**. It works only on Kuro's own projects.
- The actor Nora (six years in the job) works out each character's personality with the director before recording. Body type changes the posture, and **one character can be played by more than one actor**.
- An engineer watches marker tracking, hidden markers, jitter and body-to-finger sync live and asks for retakes, so the data is clean before animators get it.
- Shown on the day: Chixia's idle (a small jump, right hand and right foot raised, her catchphrase), with the hand and foot angles adjusted again and again to match the game; Anna's calm idle with fine hand movements; Lucherl's idles (swaying, looking around, one built on her tail, one fishing).
- The report does not describe what animators change after capture.

**F4. Unreal Engine interview with Solon Li (CEO and producer), 21 May 2024, and its fuller Chinese version.** **verified** (English page) and **reported** (Chinese reprints) [S3], [S4]

- Engine: UE 4.26 with selected UE5 features moved in.
- Faces: "in the early and middle stages we used a pure bone setup for expressions", but many expressions were hard to reproduce quickly and accurately, so they **switched to blend shapes**. Face lighting was changed so cutscenes can have custom face shadows.
- Joints and other complex parts "were especially prone to problems", so they brought in **RBF** corrections.
- Lingyang's moves combine **lion dance with Hung Ga kung fu** (洪拳).
- The English page says ultimate "shake intensity and frequency can be finely adjusted to align with camera requirements". The Chinese version shows this is about the **glowing star mark on the character** during an ultimate, not a camera shake. **verified** (both read)
- "As a fast action game we demand a high frame rate"; multithreading work is planned to raise it. [S4]

**F5. Who else says what.**

- A 17173 columnist: "nearly all" characters' moves used motion-capture performers (Verina, Jinhsi, Changli, Carlotta named); some moves "come mainly from the animators' imagination", such as Augusta's. **reported** [S6]. The columnist gives no source.
- Hair physics: the author of the free Unreal plugin **KawaiiPhysics** (spring bones for hair and soft parts) lists Wuthering Waves among the games using it. **reported** [S8]. An outside technical artist guesses that faces and eye movement are hand keyed and that Camellya's one-leg moves use leg IK (bending the leg so the foot reaches a target). **guess** (his own word) [S7]
- A Kuro job posting for an on-site contractor is entirely about **ribbons, skirts, capes and long hair**: adding animation and physics to them so they suit idle, run, combat and story scenes, in 3ds Max and Maya. **reported** [S9]. Kuro posts separate roles for in-game performance and for **"motion-capture refinement"**, which asks for 3ds Max, MotionBuilder and hand keying (seen only as a listing). **reported** [S10]
- Kuro says a large part of the team came from Punishing: Gray Raven. **reported** [S15]
- A games writer says each character has "over 200 action modules" and that camera shake and hit stop were retuned for the 2024 launch. **reported**, the writer's words, no source [S14]

**What this adds up to.** Wuthering Waves' moves are **motion capture shaped by a theme and a personality, then pushed by animators**, with hand-made exceptions (Augusta, the puppet). **reported** for the method; that this holds for every character is a **guess**.

### 2.3 Timing: what the game's own files show

A community damage simulator, WuWaSim, reads the markers on every combat montage straight from the game's files (game version 3.8, generated 20 December 2026) and publishes them per ability [S11]. It also checked one value in the game: Sanhua's first attack hits at 0.2102 s in the file, and 60 timed tests in the game agreed. **reported** [S11]. I took typical (median) values by weapon type. **verified** (my calculation [M1])

**Opener and finisher of the basic chain** (brackets = middle half of the characters):

| Weapon (characters) | Opener hit | Next input | Control back | Finisher hit | Finisher control back | Hit stop, opener | Hit stop, finisher |
|---|---|---|---|---|---|---|---|
| Sword (13) | 11 (10-13) | 18 | 36 | 14 (8-20) | 66 | 3 | 6 |
| Broadblade, a greatsword (8) | 11 (10-13) | 23 | 39 | **25** (20-37) | **87** | 4 | **8** |
| Gauntlets (9) | 12 (10-14) | 20 | 50 | 23 (21-26) | 80 | 2 | 6 |
| Pistols (8) | 12 (11-16) | 19 | 40 | 26 (12-28) | 74 | **0** | **0** |
| Rectifier, a magic focus (11) | 14 (12-15) | 25 | 53 | 23 (10-36) | 68 | 0 | 3 |
| All (49) | **12** (10-14) | 21 | 41 | **21** (11-26) | **70** | 2 | 5 |

"Hit stop" is how many frames the attacker loses to the slow-down (section 2.4), read from the same data.

- **The opener is fast and the same for every weapon**: 11 to 14 frames, a greatsword as quick as a sword. **verified** [M1]. This differs from Genshin, where a claymore's first hit comes twice as late as a sword's (B02). **verified** (B02's table)
- **Weight goes into the finisher and what comes after.** The finisher lands 1.6 times later than the opener (median per character, 47 characters) and the time from hit to control back is 1.8 times longer. For heavy weapons (broadblade, gauntlets, pistols) the finisher's hit comes about twice as late; for swords only a little later. **verified** [M1]
- **A chain has 4 attacks** (29 of 49 characters; 3 or 5 for 9 each). Inside one attack, hits are about 10 frames apart (6-16). **verified** [M1]
- **Other moves:** skill hit at 17 (12-24), control back at 64; dodge counter hit at 14, control back at 65; intro skill hit at 45, control back at 92. **verified** [M1]
- **The long tail.** After control back the montage keeps playing: about **145 frames** (91-242) later comes the battle-stand marker, and about **30 frames** (20-52) after that the clip ends (236 montages). WuWaSim calls this whole stretch "the idle-return tail" that plays when nothing cancels it. **verified** for the numbers [M1]; what the body does in it (a held guard, a settle) is a **guess**: I could not watch it.
- **Tune Breaks look shared per weapon.** Each one is named after its weapon type, not the character (迅刃破弱 "sword tune break", 大剑破弱 "broadblade tune break", and so on), and within one weapon type they hit at the same times and give control back within a frame or two of each other: sword 89-91, rectifier 90, gauntlets 92-94, broadblade 94, pistols 96-97 (61 characters). **verified** for the numbers and names [M1]; that one animation is shared per weapon is a **guess**.
- **The game ranks what can interrupt what**: basic attacks 2, dodge 6, charge states 10 (Tune Break 11). **reported** [S11]

Compare our game: A03's tested basic lands at frame 26 because a turn-based game can let the wind-up breathe (A03 F5). Copy Wuthering Waves' **ratios and where it puts the weight**, not its 12-frame wind-up.

### 2.4 Hit stop: a deep slow-down on the attacker, eased out

- When a hit lands, the client calls a time-scale change on the **attacker's whole animation** for a set time. Each entry has a length (时长), a speed value (值), a priority and an optional curve. **reported** (WuWaSim's reading of the client code [S11])
- Typical values: the animation slows "often to 5 % speed or less, for 0.03 to 0.6 s". Example: one of Changli's skill hits holds 0.30 s at 5 % speed. **reported** [S12]
- **The slow-down eases out.** The most used curve (470 rows) keeps full depth for 80 % of the time and then returns to normal speed over the last 20 %; the next (188 rows, `Cv_HitTime`) is similar. 1,078 rows use no curve. **reported** [S12]. Its average depth, 0.8 × 1 + 0.2 × ½ = 0.9, matches the 0.897 the simulator reports. **verified** (my arithmetic)
- Only the strongest entry counts at a time; overlapping stops do not add up. The target has its own, separate hit stop. **reported** [S11], [S12]
- **How much the attacker loses** (from the data, in frames): opener 2, middle attacks 3, finisher 5; broadblade finisher 8, pistols nothing, rectifier 0 to 3. 129 of 184 basic attacks have some. In 30 of 45 characters the finisher's stop is longer than the opener's (7 the same, 8 shorter). **verified** [M1]
- So the hit stop is **short and scales with weapon weight and with the place in the chain**; ranged attackers barely stop at all. Our game freezes attacker and target completely for 3 to 10 frames at 30 a second, which is 6 to 20 at 60 (`feedback.tres`: light 3, heavy 6, critical 8, kill 10; `combatant_view.gd` `freeze_body` on both fighters). **verified** in our files

### 2.5 Hit reactions

- The game data names only **four special hit-reaction state machines** (for Lynae, Aemeath, one more character and a mech); everyone else uses the shared ones. **reported** (community extraction of the game tables [S13]; my count verified)
- A notify can **swap the hit effect** a target shows for the length of a move (替换受击效果). **reported** [S11]
- No frame counts for reactions were found. A player's analysis calls the enemy reactions after hit stop "not enough". **reported**, opinion [S16]

### 2.6 What each animation can do: the markers

WuWaSim also lists all 211 notify kinds in the game client, with the designer-facing name each one reports. **reported** [S11]. The ones that matter for character animation:

| Notify (Kuro's label) | What it does | Our nearest tool |
|---|---|---|
| `StatePositionTarget` 位移到目标身前 | Moves the character **to just in front of the target**, with a speed and a speed curve | Our dash-in tween |
| `StateSetRootMotionScale` | Scales the clip's own root motion so the move reaches | Scale `Hips_pos` |
| `StateCurveMove`, `StatePosition` | Moves along a curve or to a point with a speed curve | Tween with a curve |
| `StateRotate`, `StateRotateBonesToTarget` | Turns the body, or several bones, toward the target | Look-at on head and chest |
| `StateMontageSpeedChange` | Changes the clip's playback speed inside the move | Speed key per phase |
| `StateWeaponHide`, `StateWeaponHang`, `ChangeSlot` | Hides the weapon, or moves it to another socket (back, other hand) mid-move | Weapon visibility and reparenting |
| `StateHideMesh`, `StateMeshVisibility`, `StateSubMeshControl`, `HideBone` | Shows or hides whole meshes, sub-meshes or bones, with materials and effects at start and end: **swapped meshes** | Visibility keys |
| `StateModifyMeshLocation` | Offsets the visible mesh from the character's position | Mesh offset |
| `SwitchSequenceCamera` 特写镜头 | Cuts to a close-up camera shot | Cinematic camera (F02) |
| `StateCameraModify` | Changes the camera for a stretch, with fade-in and fade-out curves | Battle camera nudge |
| `CameraShake`, `ControllerShake` | Screen shake and pad rumble | Our shake |
| `StateAttackWindUp` 前摇配置 | Marks the wind-up and plays an effect at a socket; used with counter timing | Telegraph flash on enemies |
| `StateAbsoluteTimeStop` 动画和子弹冻结 | "Animation and bullet freeze" for a stretch (intros carry about 46 frames of it) | none |
| `StateTimeStopRequest` | Freezes the fight's timers and cooldowns (ultimates, Tune Breaks) | not needed |

There is **no notify for stretching or scaling bones**. If bones are scaled, it is inside the animation curves, which this data does not show. **verified** (the list has none) for the notify; bone scaling itself is **unknown**.

### 2.7 Bodies, faces and hands

- **Body types.** Montages sit in folders by body: `FemaleS`, `FemaleM`, `FemaleMS`, `FemaleXL`, `MaleS`, `MaleM`, `MaleXL`, plus two special ones (the letters look like sizes, small to extra large: **guess**). For example `FemaleS` holds Encore, Verina, Youhu, Roccia and Suoming, and `MaleXL` holds Jiyan, Calcharo, Brant and five more. Clip names repeat across characters: `AM_Attack01` to `AM_Attack05`, `AM_Skill01`, `AM_SkillQte` (intro), `AM_Burst01` (ultimate), `AM_Attack02_LimitDodge` (dodge counter). **reported** (paths in the game data [S11]; my count verified)
- **Faces in the game data.** 3,075 face entries: 2,442 are animation clips, 606 swap a face **texture**, 27 swap textures on several slots. A shared set of thirteen named emotions is reused about 125 times each: angry, sad, happy, serious, eyes closed, smiling with eyes closed, surprised, speechless, afraid, sorry, contempt, half-closed smile, threatening. 521 entries **switch the automatic blink off**. **reported** (community extraction [S13]; counts verified [M2]). These are mostly dialogue faces; which faces play in combat was not found.
- **Hands:** the studio captures fingers with inertial gloves [S5]. Nothing else about hands was found.
- **Official models:** Kuro publishes official MMD (a free hobby animation program) versions of its characters; a hobbyist showed Chisa's with a very large number of hair and cloth bones. **reported** [S17]. These are conversions, not the game rigs.
- Our project holds **no Wuthering Waves model** (searched `assets/`). **verified**

### 2.8 Frame rate, held frames, smears, camera

- **Frame rate:** smooth, "high frame rate" as a stated goal [S4]. The only held-frame style found is the puppet villain (F2). **reported**
- **Smears and afterimages:** no source found.
- **Camera in ordinary moves:** the player controls it; the notifies above let a move change the camera for a stretch, cut to a close-up or shake it. How often ordinary attacks do this was not found.

### 2.9 Corrections to what our files say

| Where | Says | What is true | Mark |
|---|---|---|---|
| `first-pass/anime-games.md` | Developer points from the TapTap write-up are **verified** | They come from a reporter's write-up of an official video, so **reported** under this guide's marks | verified (read the write-up) |
| `first-pass/anime-games.md` | "A wooden-puppet **enemy** gets its jerky feel from deliberate held frames" | It is the villain Nabomo's reworked puppet body with its own stuttering movement set; every action's held frames were made by hand | reported [S1] |
| `first-pass/anime-games.md` | Faces "fixed frame by frame for low and **high** camera angles" | They check close-ups frame by frame and redraw; the example is a **low** camera making the face rounder, so they narrow it. High angles are not mentioned | reported [S1] |
| `first-pass/anime-games.md` | KawaiiPhysics for hair is an outside artist's guess | The plugin's author lists Wuthering Waves as a user | reported [S8] |
| Unreal interview (S3), as quoted anywhere | Ultimate camera shake is tuned per shot | The Chinese original is about the star-mark glow on the character, not the camera | verified [S4] |
| A03 F5 | Genshin's pattern (heavy weapon = slower first hit) | Wuthering Waves keeps the first hit equally fast for all weapons and slows only the finisher | verified [M1] |

## 3. Rules table

"Our recipe" means the JSON recipe format in `docs/pipeline/authoring-animations.md`. "Lint" is `python3 tools/anim/lint_recipe.py <recipe.json> --moment <moment>`. Wuthering Waves' numbers are real-time; where a number is our adaptation, the mark says so.

| Rule (an instruction) | Numbers (frames at 60 fps, degrees, metres) | Which moves | How to check it (script or eye) | Source | Mark |
|---|---|---|---|---|---|
| Give every weapon class the same opening wind-up | Basic contact the same for sword, greatsword, fists, guns and magic (WW: 11-14). Ours: keep A03's basic contact (26) for all | Basic | Script: contact frames of the basics, compared by weapon | 2.3 [M1] | verified for WW; guess for our use |
| For quick fighters, keep the heavy's wind-up near the basic's | Heavy contact ≤ 1.3 × the basic's (WW sword finisher 14 vs 11) | Heavy, finisher of sword, dagger and fist users | Script: contact frame ratio | 2.3 [M1] | verified for WW; tested in lint (5.3); guess for the look |
| For heavy weapons and guns, make the finisher land later | Finisher contact ≈ 1.8-2.1 × the basic's (WW broadblade 25 vs 11, pistols 26 vs 12) | Heavy, finisher of greatsword, gun and gauntlet users | Script: contact frame ratio | 2.3 [M1] | verified for WW; guess for our use |
| Spend the extra time of a big move after contact | Frames from contact to the end of the move ≈ 1.8 × the basic's (WW 1.76) | Heavy, finisher | Script: clip length minus contact frame, compared | 2.3 [M1] | verified for WW; tested in lint |
| After the follow-through, hold a guard pose, then blend home over about 30 frames | Follow-through 10-12 frames (`out`), guard reached 12-14 frames later (`out`), held with 0.5-1° drift, home in 30 (20-52) frames (`inout`) | Heavy, finisher, skill | Script: the last key minus the hold's last key ≈ 30 frames | 2.3 [M1] | reported for the 30-frame blend; guess that the tail is a guard |
| Use a short hit stop that grows along the chain | Last hit ≈ 2.5-3 × the first (WW 5 vs 2 frames lost) | Multi-hit moves, basic vs finisher | Read the feedback value per hit | 2.4 [M1] | verified for WW; guess for our use |
| Give heavy weapons a slightly longer hit stop | Greatsword ≈ 1.3-1.5 × sword (WW finisher 8 vs 6) | Basics by weapon class | Read the feedback value | 2.4 [M1] | verified for WW; guess for our use |
| Give guns and magic little or no hit stop on the attacker | 0-3 frames lost; the target still reacts | Ranged and magic attacks | Read the feedback value | 2.4 [M1] | verified for WW; guess for our use |
| Optional: slow the attacker instead of freezing them, and ease back out | Speed 0.05 or less for the stop's length; full depth for 80 %, back to normal over the last 20 % | All hits | Script: the attacker's speed during the stop is above 0 and rises at the end | 2.4 [S12] | reported for WW; guess that it looks better here |
| Space hits inside one attack so each can be read | About 10 frames apart (6-16) | Multi-hit attacks | Subtract the hit marks | 2.3 [M1] | verified for WW |
| Build each character's moves on one real movement theme | Write the theme in the moveset plan: a dance, a sport, a martial art; every attack borrows from it | Whole moveset | Eye: could someone name the theme from the three attacks? | F1 [S2], F4 [S3] | reported |
| Put personality into the recovery | A lazy or sleepy character: recovery 30-50 % slower than the template; a forceful one: tighter | Basic, skill, heavy | Script: frames from contact to home, compared with the template | F1 [S2] | reported for the idea; guess for the numbers |
| For a doll, puppet or robot, hold frames by hand on every action | Held frames as in A07 (2-4 frames per hold) | All moves of that character only | Eye: the stutter shows on every move | F2 [S1], A07 | reported |
| Move to the target in code with a speed curve; keep the clip's own steps | Dash ends just in front of the target; scale the clip's hip travel if it would overshoot | Dash in, attacks that step forward | Eye: feet do not slide at arrival | 2.6 [S11] | reported for WW; guess for our use |
| Hide or move the weapon in the clip instead of making two models | Weapon visible only during the moves that use it; moved to back or other hand when needed | Draw, sheathe, two-weapon moves | Eye: no weapon floats or clips through the body | 2.6 [S11] | reported |
| Share generic moves per weapon class; keep attacks per character | Hit, stagger, defeat and any execution move shared within a weapon or body class | Moveset planning | Read the moveset plan | 2.3, 2.5 [S11], [S13] | reported for the data; guess for the sharing |
| Draw the faces flat first, exaggerated, then build them | A sheet of expressions per character, pushed further than needed; then the 3D shapes | Faces | Eye: compare the sheet with the battle-camera capture | F2 [S1] | reported |
| Use a standard emotion list and turn the blink off on closed-eye faces | Thirteen names: angry, sad, happy, serious, eyes closed, smile eyes closed, surprised, speechless, afraid, sorry, contempt, half-closed smile, threatening | Faces | Script: every character has all thirteen; blink off on the closed-eye ones | 2.7 [S13] | reported |
| Fix the face for the camera that sees it | From a low camera, narrow the face a little; check close-ups frame by frame | Faces seen from our battle camera | Eye: capture from the battle camera | F2 [S1] | reported |
| Use spring physics on hair; pose ribbons and skirts by hand where they matter | Godot `SpringBoneSimulator3D` on hair; hand keys on long ribbons for attacks | Hair, cloth | Eye: picture strip; nothing hides the hands at contact | F5 [S8], [S9] | reported |

## 4. Symptoms table

| What looks wrong | Likely cause | Fix |
|---|---|---|
| A greatsword basic feels sluggish next to a sword | Its wind-up was doubled on every attack | Keep the opener as quick as the sword's; make only the finisher later |
| The heavy feels like a slow basic | Extra time was all put before the hit | Spend it after contact: bigger follow-through, held guard, longer way home |
| The move ends with a pop into idle | It goes straight from the follow-through to the idle | Hold a guard pose, then blend home over about 30 frames |
| Hit stop looks like a pause button | Full freeze of everyone, too long | Slow only the attacker to about 5 % and ease back over the last fifth |
| Every hit of a chain feels the same | Same hit stop on every hit | First hits short (2 frames), last hit 2.5-3 × longer |
| A gun or magic attack stutters | Attacker hit stop on a ranged move | Little or none on the attacker; keep the target's reaction |
| All characters move the same way | Generic clips with no theme | Pick one real movement theme per character and borrow from it |
| A character's personality does not show | Template recovery timing | Slow or tighten the recovery to match the personality |
| Captured motion looks lifeless on a stylised character | Raw capture of something no actor can be | Hand-key or hold frames on purpose (the puppet) |
| The face looks round or blank in battle | Expressions made for the front view | Narrow the face for low angles; check from the battle camera |
| A closed-eye smile flickers | Automatic blink runs over it | Turn the blink off for closed-eye faces |
| Feet slide when the attacker arrives | The dash and the clip's own steps fight | Move to the target with a speed curve and scale the clip's hip travel |
| The weapon floats or doubles in a draw or switch | Two models swapped at the wrong time | Hide or reparent the one weapon on the frame it moves |

## 5. Worked examples

### 5.1 A Wuthering Waves sword chain (Sanhua)

From the game's own markers [S11]; my reading [M1]. "Hit" is montage time; "frames lost" is the hit stop.

| Attack | Hit | Next input | Control back | Battle stand | Clip ends | Frames lost to hit stop |
|---|---|---|---|---|---|---|
| 1 | 13 | 20 | 41 | 122 | 176 | 3 |
| 2 | 24 | 30 | 63 | 141 | 160 | 3 |
| 3 | 18 | 36 | 72 | 144 | 186 | 0 (four quick hits from 18) |
| 4 | 12 and 24 | 32 | 81 | | 250 | 3 |
| 5 (finisher) | **32** | | **100** | 225 | 284 | **10** |

What it shows: attacks 1 to 4 hit within 12 to 24 frames; the finisher lands later (32), takes the longest to give control back (68 frames after the hit) and has by far the longest hit stop. Each clip runs on for 2 to 3 seconds after control back if nothing interrupts it.

A greatsword chain (Jiyan) has the same shape with more weight at the end: hits at 13, 5, 15, 14 and 20, the finisher a five-hit sweep from 20 to 80 with control back at 143 and 10 frames lost to hit stop. **verified** [M1]

### 5.2 Why the openers can be so short

Attacks 2 to 5 start from the previous attack's follow-through, so their wind-up is partly done already (Jiyan's second attack hits at frame 5). Only attack 1 starts from standing, and it still hits at 12. **guess** for the reason; numbers **verified**. Our basic starts from standing after a dash, so A03's 26 frames stays.

### 5.3 A heavy that spends its weight after the hit (tested)

This is B02's closing-pose heavy (built on A03's heavy slash) with its times moved: the wind-up, wait and strike take the **basic's** timing (contact at 26 instead of 45), the follow-through is longer (12 frames instead of 9), the guard pose is held for 40 frames, and the blend home takes **30 frames**, Wuthering Waves' median.

| Key pose | What the body does | Ease | Frame |
|---|---|---|---|
| Stand | Relaxed stance | | 0 |
| Wind-up | Right arm up and back, hips turned 22° away and 9 cm back | `out` | 16 (hips and feet 14, back 15) |
| Wait | Same pose, creeping a little further | `inout` | 22 (hips 20, back 21) |
| **Contact** | Arm across the front, hips forward 20 cm; the game adds hit stop here | `in` | **26** (hips 24, back 25) |
| Follow-through | Arm past the body; hips turn 14° more | `out` | 38 |
| **Guard** | Hips 12 cm back and turned to 26°, front foot drawn back, arms keep the pose | `out` | 52 |
| **Hold** | Held; back and head drift 0.6° | `inout` | 52-92 |
| Home | Standing; head arrives at 118, arms at 124-126 | `inout` | 122 |
| End | Still | | 128 |
| *Clip length* | | | *2.13 s; with 12 frames of hit stop 2.33 s, inside the heavy budget of 160 frames* |

**Tested** [M3]: lint gives 0 FAIL and 0 WARN for the heavy moment. Measured from the recipe's own curves (the lint script's maths, not a built model): the right upper arm turns **60.8°** in its fastest strike frame (A03's range is 25-60, lint warns at 80), 15° a frame at most in the follow-through and 0° during the guard and hold; the hips move 0.124 recipe metres in the fastest strike frame and at most 0.024 while settling into the guard. Contact to end is 102 frames, 1.9 times A03's basic (54), close to Wuthering Waves' 1.8. It was **not** built on a model or looked at, because Godot is not installed here.

Save as `pipeline/<id>/recipes/B05AfterHitHeavy.json` (or in `tools/anim/recipes/`):

```json
{
 "name":"B05AfterHitHeavy",
 "length":2.1333,
 "loop":false,
 "hold_end":false,
 "interp":"eased",
 "side":"right",
 "base":"stance_relaxed",
 "keys":{
  "Hips_pos":[[0.2333,-0.02,-0.06,-0.08,"out"],[0.3333,-0.02,-0.07,-0.09,"inout"],[0.4,0,-0.11,0.12,"in"],[0.6333,0.02,-0.14,0.15,"out"],[0.8667,0.02,-0.12,0.03,"out"],[1.5333,0.02,-0.115,0.03,"inout"],[2.0333,0,-0.012,0,"inout"]],
  "Hips":[[0.2333,0,-22,0,"out"],[0.3333,0,-22,0,"inout"],[0.4,4,6,0,"in"],[0.6333,5,20,0,"out"],[0.8667,5,26,0,"out"],[1.5333,5,26,0,"inout"],[2.0333,0,0,0,"inout"]],
  "Spine":[[0.25,-2.1,-9.1,0.0,"out"],[0.35,-2.4,-10.5,0.0,"inout"],[0.4167,3.5,4.2,0.0,"in"],[0.6333,4.9,10.5,0.0,"out"],[0.8667,5.5,10.5,0.0,"out"],[1.5333,6.1,10.5,0.0,"inout"],[2.0333,2,0,0,"inout"]],
  "Chest":[[0.25,-2.1,-9.1,0.0,"out"],[0.35,-2.4,-10.5,0.0,"inout"],[0.4167,3.5,4.2,0.0,"in"],[0.6333,4.9,10.5,0.0,"out"],[0.8667,5.5,10.5,0.0,"out"],[1.5333,6.1,10.5,0.0,"inout"],[2.0333,1,0,0,"inout"]],
  "UpperChest":[[0.25,-1.8,-7.8,0.0,"out"],[0.35,-2.1,-9.0,0.0,"inout"],[0.4167,3.0,3.6,0.0,"in"],[0.6333,4.2,9.0,0.0,"out"],[0.8667,4.2,9.0,0.0,"out"],[1.5333,4.2,9.0,0.0,"inout"],[2.0333,0,0,0,"inout"]],
  "Neck":[[0.2667,0.0,22.0,0.0,"out"],[0.3667,0.0,25.0,0.0,"inout"],[0.4333,-2.0,-8.0,0.0,"in"],[0.6333,0.0,-22.0,0.0,"out"],[0.8667,0.0,-22.0,0.0,"out"],[1.5333,0.6,-22.0,0.0,"inout"],[1.9667,-2,0,0,"inout"]],
  "Head":[[0.2667,0.0,22.0,0.0,"out"],[0.3667,0.0,25.0,0.0,"inout"],[0.4333,-2.0,-8.0,0.0,"in"],[0.6333,0.0,-22.0,0.0,"out"],[0.8667,0.6,-22.0,0.0,"out"],[1.5333,1.2,-22.0,0.0,"inout"],[1.9667,-1,0,0,"inout"]],
  "L_UpperArm":[[0.2667,-42,0,-48,"out"],[0.3667,-42,0,-48,"inout"],[0.4333,5,0,-44,"in"],[0.6333,18,0,-40,"out"],[0.8667,18,0,-40,"out"],[1.5333,18,0,-40,"inout"],[2.0667,-4,0,-54,"inout"]],
  "L_LowerArm":[[0.2667,-38,0,0,"out"],[0.3667,-38,0,0,"inout"],[0.4333,-32,0,0,"in"],[0.6333,-32,0,0,"out"],[0.8667,-32,0,0,"out"],[1.5333,-32,0,0,"inout"],[2.0833,-16,0,0,"inout"]],
  "L_curl":[[0.2667,0.3,"out"],[0.3667,0.3,"inout"],[0.4333,0.3,"in"],[0.6333,0.3,"out"],[0.8667,0.3,"out"],[1.5333,0.3,"inout"],[2.0333,0.25,"inout"]],
  "L_FootPos":[[0.2333,0.06,0,0.08,"out"],[0.3333,0.06,0,0.08,"inout"],[0.4,0.1,0,0.2,"in"],[0.6333,0.1,0,0.2,"out"],[0.8667,0.1,0,0.1,"out"],[1.5333,0.1,0,0.1,"inout"],[2.0333,0,0,0,"inout"]],
  "L_Foot":[[0.2333,0,-5,0,"out"],[0.3333,0,-5,0,"inout"],[0.4,0,0,0,"in"],[0.6333,0,0,0,"out"],[0.8667,0,0,0,"out"],[1.5333,0,0,0,"inout"],[2.0333,0,0,0,"inout"]],
  "R_Shoulder":[[0.2667,0,0,-10,"out"],[0.3667,0,0,-10,"inout"],[0.4333,0,14,0,"in"],[0.6333,0,14,0,"out"],[0.8667,0,14,0,"out"],[1.5333,0,14,0,"inout"],[2.0333,0,0,5,"inout"]],
  "R_UpperArm":[[0.2667,-22,0,-70,"out"],[0.3667,-25,0,-74,"inout"],[0.4333,-22,74,0,"in"],[0.6333,34,108,0,"out"],[0.8667,34,108,0,"out"],[1.5333,34,108,0,"inout"],[2.0667,-4,0,54,"inout"]],
  "R_LowerArm":[[0.2667,-65,0,0,"out"],[0.3667,-65,0,0,"inout"],[0.4333,-6,0,0,"in"],[0.6333,-14,0,0,"out"],[0.8667,-14,0,0,"out"],[1.5333,-14,0,0,"inout"],[2.0833,-16,0,0,"inout"]],
  "R_Hand":[[0.2667,-20,0,0,"out"],[0.3667,-20,0,0,"inout"],[0.4333,0,0,45,"in"],[0.6333,0,0,60,"out"],[0.8667,0,0,60,"out"],[1.5333,0,0,60,"inout"],[2.1,0,0,0,"inout"]],
  "R_curl":[[0.2667,1.0,"out"],[0.3667,1.0,"inout"],[0.4333,1.0,"in"],[0.6333,1.0,"out"],[0.8667,1.0,"out"],[1.5333,1.0,"inout"],[2.0333,0.25,"inout"]],
  "R_FootPos":[[0.2333,-0.04,0,-0.16,"out"],[0.3333,-0.04,0,-0.16,"inout"],[0.4,-0.04,0,-0.14,"in"],[0.6333,-0.04,0,-0.14,"out"],[0.8667,-0.04,0,-0.14,"out"],[1.5333,-0.04,0,-0.14,"inout"],[2.0333,0,0,0,"inout"]],
  "R_Foot":[[0.2333,0,-30,0,"out"],[0.3333,0,-30,0,"inout"],[0.4,0,-25,0,"in"],[0.6333,0,-25,0,"out"],[0.8667,0,-25,0,"out"],[1.5333,0,-25,0,"inout"],[2.0333,0,0,0,"inout"]]
 }
}
```

**To make any heavy this way:** keep its poses. Move the wind-up key to the basic's wind-up frame (A03: 16), the wait to 22 and contact to 26, with the hips 2 frames and the back 1 frame early. Put the follow-through 12 frames after contact (`out`), the guard 14 frames after that (`out`), hold it for about 40 frames with a 0.5-1° drift on back and head (`inout`), then go home over 30 frames (`inout`), head 4 frames early, arms 2-4 frames late. Run lint and look at the picture strip. Use this for quick fighters; for a greatsword, keep A03's later contact.

### 5.4 What a small model can copy, ranked by gain for the effort

| Rank | What | Effort | Gain | Mark |
|---|---|---|---|---|
| 1 | Weight after the hit on quick fighters' heavies (5.3) | Retime keys only | Heavies feel big without slow openings | tested in lint; guess for the look |
| 2 | Weapon class table: same opener for all, later finisher for heavy weapons and guns | A table lookup | Weapons feel different without sluggish basics | verified for WW |
| 3 | Hit stop that grows along the chain, little on ranged attackers | Change feedback values | Finishers land harder; guns stop stuttering | verified for WW |
| 4 | Guard hold then a 30-frame blend home | Two keys per recipe | No pop at the end of moves | reported; guess for the tail's pose |
| 5 | One movement theme and one personality rule per character | One line in the moveset plan | Characters stop looking the same | reported |
| 6 | Thirteen standard expressions, blink off on closed eyes, faces checked from the battle camera | Shape list per model | Faces that read in battle | reported |
| 7 | Attacker slowed to 5 % with an eased exit instead of a full freeze | Code change in `combatant_view.gd` | Softer, less "paused" hits | reported for WW; guess here |
| 8 | Speed-curved move to target, clip's hip travel scaled | Code change in the dash | Less foot sliding on arrival | reported; guess here |

## 6. What is unknown or disputed

- **What the brief asked and could not be found:** frames per phase *inside* an idle, a hit reaction and a return; held frames, smears, exact key poses, bone scaling, camera cheats in ordinary moves. No developer has published them, and the markers only give where hits, input and endings fall. YouTube and Bilibili videos could not be studied here (the Bilibili site's data service was blocked, a YouTube video essay hit a fetch limit). The owner can count frames from his own recordings with the script in `docs/research/results/12-ultimate-cinematics.md` section 1.7.
- **The long tail after control back** (about 145 + 30 frames): its length is read from the files, but what the body does there is a guess.
- **How much is capture.** "Nearly all" is a columnist's claim [S6]; the developers say "more capture than ever" for cutscenes [S1] and describe themes and acting for combat [S2]. Which combat moves are hand-keyed, apart from Augusta (columnist) and the puppet, is unknown.
- **The data is a community extraction.** WuWaSim's markers come from the game's files and one value was checked in the game, but the hit-stop curve maths is the writers' own model of Unreal's curve code, "hypothesis, unverified" in their words. Hit-stop lengths are reported as frames *lost*, which equals the stop's length only when the speed is near 0. **reported** [S11]
- **Pistol and rectifier hit frames** are when the bullet appears. WuWaSim says no ability has meaningful travel time, so this is also when it hits. **reported** [S11]
- **Heavy attacks** (held button) were left out of the ratios: their charge often sits in a separate montage, so "hit at 15" undercounts.
- **The skill counts are small** (4 to 8 characters per weapon), so the skill numbers are rough.
- **KawaiiPhysics** is listed by its author, not confirmed by Kuro.
- **The puppet line** is printed under the interviewer's label in the write-up; who said it is unclear.
- **The worked recipe was not built or watched.** Its numbers come from the lint script's maths on the recipe. Its strike arm speed (60.8° a frame) is just above A03's range; if the strip looks too fast, move contact to 27.
- **Not opened:** Famitsu's 2026 interview with Kuro (the copy on Yahoo refused automated reading), the official developer videos themselves, Zhihu, and the full Kuro job postings (one needs a log-in). Unreal Fest Tokyo 2025's Kuro talk was seen only through search titles; they are about ray tracing, not animation.

## 7. Sources

All opened on 2026-12-23 unless the line says otherwise.

**Outside sources**

| Id | Source | Used for | Mark |
|---|---|---|---|
| S1 | 游戏葡萄 (compiled by 秋秋), "《鸣潮》首曝海量研发内幕：库洛最「蠢驴」的一集", TapTap, 4 June 2026: https://www.taptap.cn/moment/813736610259534358 ; copy on Sohu: https://www.sohu.com/a/1032172506_204824 . Write-up of the official video 《鸣潮》开发组特别对谈——鸣潮演出&PV制作揭秘, 3 June 2026: https://www.bilibili.com/video/BV1s7Vm6VEUw/ (video not watched) | F2, faces, puppet | reported |
| S2 | 7.GAME, "《鸣潮》公布独家研发内幕：我们靠什么翻盘？一手制作资料公开", 17173, 23 October 2025: https://news.17173.com/content/10232025/220600715.shtml . Write-up of the official video 《鸣潮》开发组特别对谈——美术篇, 22 October 2025: https://www.bilibili.com/video/BV1ZSs8zoEGb/ (video not watched) | F1 | reported |
| S3 | Unreal Engine, "Exploring the Post-Apocalyptic Charm of ASG Open Worlds in Wuthering Waves" (Solon Li), 21 May 2024: https://www.unrealengine.com/developer-interviews/exploring-the-post-apocalyptic-charm-of-asg-open-worlds-in-wuthering-waves | F4 | verified |
| S4 | Chinese version of the same interview: GameRes, 2 April 2024: https://www.gameres.com/905377.html ; Gcores (YT17), 16 May 2024: https://www.gcores.com/articles/181970 | F4 | reported (reprints) |
| S5 | Ryuichi Kataoka, "『鳴潮』のキャラの動きはここで生まれる。KURO GAMES自社モーションキャプチャースタジオ潜入記事", AUTOMATON, 23 December 2026: https://automaton-media.com/articles/reportjp/wuwa-20261223-486593/ | F3 | verified |
| S6 | 二游说事, "《鸣潮，要走"流畅"路了》", 17173, 20 October 2025: https://news.17173.com/content/10202025/223610149.shtml | F5 | reported (columnist) |
| S7 | Koutaro Sato with Masahiko Nakamura (Indie-us Games), AUTOMATON WEST: https://automaton-media.com/en/column/wuthering-waves-is-full-of-beautiful-technical-headaches-that-would-make-the-average-ue-developer-say-please-dont-make-me-do-this/ (Japanese original April 2026: https://automaton-media.com/articles/columnjp/wuwa-20260406-434901/, not reopened) | F5 | guess (his own word) |
| S8 | KawaiiPhysics adoption list: https://pafuhana1213.github.io/KawaiiPhysics-Portal/adoption ; plugin repo, commit `a8bd4c7ac8653dbc3914367b84e96d7ffe7333e8` (20 December 2026): https://github.com/pafuhana1213/KawaiiPhysics | F5 | reported |
| S9 | Job posting "广州｜库洛 驻场外包‑3D动作（飘带专项）", GameRes forum, dated 18 August (year not shown): https://www.gameres.com/forum/t/917967 | F5 | reported |
| S10 | Kuro Games posting "NAMI-3D动作（局内演出）", 29 May 2026, with a linked "NAMI-3D动作（动捕精修）" listing: https://www.mianshima.com/job/66/7645236621252512063 | F5 | reported (part of the page only) |
| S11 | WuWaSim, commit `cc34d74dd0099267d037d027acca9d37efb9ce01` (21 December 2026): `data/actionable-times.json` (generated 20 December 2026, game 3.8), `data/notify-semantics.json`, `data/wuwa-data.json`, `docs/TIMING_MODEL.md`, `docs/GLOSSARY.md`, `tools/extract/hit-stop.mjs`, `tools/extract/scan_bullet_timings.py`, `docs/history/2026-12-04-step-11-attacker-hit-stop.md`: https://github.com/Philipp-DI/WuWaSim | 2.3-2.7, 5.1 | reported (community extraction); my medians verified |
| S12 | WuWaSim issue #74, "Research: does attacker hit-stop delay later bullet spawns?": https://github.com/Philipp-DI/WuWaSim/issues/74 | 2.4 | reported |
| S13 | Arikatsu, WutheringWaves_Data, commit `fb2fb23e26d5b6ccbae1c5a871e5262ce4704344` (22 December 2026, game 4.0.0): `BinData/FaceExpressionData/faceexpressiondata.json`, `BinData/RoleBeHitMap/rolebehitmap.json`: https://github.com/Arikatsu/WutheringWaves_Data | 2.5, 2.7 | reported (community extraction); counts verified |
| S14 | 游戏茶馆, "ACT为骨，库洛想用《鸣潮》定义"开放世界动作游戏"？", Tencent News, 23 May 2024: https://news.qq.com/rain/a/20240523A0AIEC00 | F5 | reported (writer) |
| S15 | Jess Reyes, Epic Games Store interview with Kuro Games, 26 August 2024: https://store.epicgames.com/news/wuthering-waves-interview-kuro-games-launch-struggles-future-plans | F5 | reported |
| S16 | 秋月何休, "浅析《绝区零》与《鸣潮》战斗动作系统对比", TapTap, 6 July 2024: https://www.taptap.cn/moment/558724601387942464 | 2.5 | reported (player opinion) |
| S17 | 80.lv, "Chisa's Wuthering Waves 3D Model Has Mind-Blowing Number of Bones", 6 February 2026: https://80.lv/articles/chisa-s-wuthering-waves-3d-model-has-mind-blowing-number-of-bones | 2.7 | reported |

Also read, with nothing usable for this topic: 游戏日报 on Tencent News, 23 May 2025 (https://news.qq.com/rain/a/20250523A099TC00; writer's notes on Zani's parry feedback and Carlotta's dance steps), 游戏那点事Gamez on Tencent News, 22 July 2026 (https://news.qq.com/rain/a/20260722A0D0T100; a collaboration's cutscenes), PocketGamer.biz, 24 March 2026 (https://www.pocketgamer.biz/developing-wuthering-waves-every-addition-requires-months-or-longer-to-meet-our-quality-standards).

**This project's files** (commit `4bae6cd`, verified): `docs/research/animation/B05-wuthering-waves.md`, `first-pass/anime-games.md`, `results/A01`, `A03`, `A07`, `B02`, `docs/art/target.md`, `game/battle/combatant_view.gd`, `tools/anim/lint_recipe.py`, `assets/` (searched for Wuthering Waves models; none).

**Our own tests** (scripts, output and the recipe are in [`B05-scripts/`](B05-scripts/) and in the shared project files under `research/B05-wuthering-waves/`; nothing in the game was changed)

| Id | Test | Limits |
|---|---|---|
| M1 | Medians by weapon of hit, next-input, control-back, battle-stand and clip-end frames, hit stop, chain ratios and hit spacing from WuWaSim's data (`ww_frames.py`, output in `frames_out.txt`) | Community extraction; 49 characters with a basic chain; skills 4-8 per weapon |
| M2 | Face entry kinds and names, special hit-reaction state machines (`faces.py`) | Mostly dialogue faces |
| M3 | `B05AfterHitHeavy` made from B02's recipe by moving key times (`make_recipe.py`), linted for the heavy moment, per-frame movement by phase (`speeds.py`) | Not built on a model, not watched; Godot is not installed in the research machine |
