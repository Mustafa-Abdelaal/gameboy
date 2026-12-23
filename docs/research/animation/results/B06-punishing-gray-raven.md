# B06: Character animation in Punishing: Gray Raven

Researched and tested on 2026-12-23 against commit `007e711`. All sources were opened on that date unless the line says otherwise. **Every frame number is at 60 frames per second** unless it says "logic frames". Punishing: Gray Raven (PGR, Chinese name 战双帕弥什, made by Kuro Games) counts its own animation data in **logic frames at 20 a second**: multiply by 3 to get frames at 60. Seconds = frames ÷ 60.

## 1. Read this first

1. **The answer:** PGR's moves feel fast and sharp because the body travels *into* the hit (about half of the forward lunge is done when the hit lands), the hit lands very early (about 0.2 s in), every hit shakes the target for 0.2 s and picks a left or right, light or heavy reaction that is pushed away fast (half the push in 0.1 s), most melee hits get a small camera kick, and freezes are kept for finishers and heavy characters only. The moves are hand keyed in 3ds Max, built on a Biped skeleton, and played in Unity on a 20-per-second fight clock.
2. **How sure:** sure about the numbers (read in the game's own data files: 65 basic attacks of 8 characters (13 models) in an early 2020 build, and clip lengths of 235 playable models in the 2026 build) and about what the team says it does (the technical director's only public talk, a 2021 write-up). Not sure about anything only video would show (held frames, smears, exact poses), because no developer has published it and video could not be studied here.
3. **Try first:** give hit reactions PGR's push curve: one hips key about **27 frames** (0.45 s) after the hit with the ease `out`. That puts 53 % of the push at frame 6 and 91 % at frame 15, the same as PGR's own reactions. The recipe in section 5.2 passed lint with no problems.

**Marks.** **verified** = I read the original page or file, or ran the measurement or test myself (then it says *measured* or *tested*). **reported** = someone else says so, or I read a write-up. **guess** = my judgement; test it. Codes such as S3 and M1 are listed in section 7.

**What other reports own.** General frame counts and ease words: A03. Weight and impact through the body, and what our game already does at a hit: A08. Joining clips: A09. Genshin: B02. Wuthering Waves, Kuro's newer game, is B05. This report owns *what PGR does and what we can copy from it*.

## 2. Findings

### 2.1 Words used here

| Word | Meaning |
|---|---|
| **Frame** | One picture out of 60 in a second |
| **Logic frame** | One step of PGR's fight clock. There are 20 a second, so one logic frame = 3 frames at 60 |
| **Clip** | One stored animation, such as "Attack01" or "Hit1" |
| **Root motion** | Movement of the whole character that comes from the clip itself (the clip says "now move 0.3 m forward"), instead of from game code |
| **Hit frame** | The frame where a hit lands, counted from the start of the attack |
| **Commit time** | PGR's `CastTime`: how long an attack must play before the player can do something else |
| **Recovery** | PGR's `AfterTime`: the rest of the clip after the commit time. The player can cut it off with the next action |
| **Hit stop** | A short stop or slow-down at the moment of a hit (PGR's data calls it "change time scale") |
| **Target shake** | The struck body shaking for a moment around the point that was hit |
| **Camera kick** | A tiny, quick turn of the camera at a hit (often called camera shake) |
| **Hit reaction** | The clip the struck character plays |
| **Crossfade** (blend) | Fading from one clip into the next over a few frames so nothing pops |
| **Hitbox** | An invisible shape that deals the damage. PGR calls it a "missile", even for a sword swing |
| **Hand keying** | An animator posing the character by hand, key pose by key pose |
| **Motion capture** (mocap) | Recording a real actor's movement and putting it on the 3D character |
| **3ds Max Biped** | The standard human skeleton of Autodesk's 3ds Max program. Its bones are named `Bip001 Pelvis`, `Bip001 R Hand` and so on |
| **Datamined tables** | The game's own data files, copied out of the game by players and posted online |
| **Unity** | The game engine PGR runs on |

### 2.2 What the developers say

Kuro has given one public talk on how PGR's combat feel is made that I could find (the write-up calls it Kuro's first). Everything else is short remarks in interviews, a job post and outside studios' showreels.

**F1. The combat-feel talk (IGDC 2020, Guangzhou, 6 January 2021).** Kuro's technical director 林晨晨 (Lin Chenchen) spoke about security and combat feel. The games news site 手游那点事 wrote it up on 8 January 2021 and GameRes reposted it. **reported** (write-up of a talk) [S1]. The same speaker gave a talk on PGR's "core technology" at UWA DAY 2020, listed as covering combat security, keeping the combat feel, and large GPU particle effects. **verified** (the listing) [S2]

What he said about animation, in order:

- **Attacker side, four parts.** (1) Fierce combat moves made the feet slide, "so we export the bone movement of *every frame* of a move and feed it into the character's movement". After that, "basically on every frame the motion cannot come apart from the movement and slip against the ground". (2) Screen shake. (3) "On the few frames around the point where the hit lands we slow time down, to get a hit-stop effect." (4) "A complete set of camera tracks."
- **Target side.** (1) "A library of hit-reaction clips. Which one the target plays is decided by the attacker and the target together." (2) On top of that, a shake: "according to where the attacker really struck the target, we make the bones around the struck spot ripple." A before-and-after picture was shown. (3) A physics module for knock-up curves, with a matching knock-back module. "The result is that the target plays a reaction that fits the attack, timed to the attacker's hit frame, so the hit point is very precise."
- **Effects, eight layers:** the attack and hit clips themselves; scene and character lights; normal effects; radial blur over the struck area; large numbers of particles moved from the processor to the graphics card; air distortion "so the sword seems to cut the air"; and a change of the scene's colours when a skill goes off.
- The fight itself runs without the engine, so the server can replay a battle frame by frame to catch cheats. **reported** [S1]. This is why PGR needs a fixed fight clock (2.3).

The game's data matches almost all of this (sections 2.3 to 2.8): per-frame root movement, hit stops as time-scale changes, a per-hit target shake with a direction, reactions chosen per hit, knock-up physics settings and camera tracks. **verified** (my reading of the tables [M1]-[M3])

**F2. How the moves are made.**

- **Hand keyed in 3ds Max for Unity.** A Kuro job post for PGR's "3D 动作" (3D animator) asks for "2-3 years of 3D animation experience", to be "expert in Max" and fluent in Unity, and to "hand key (手K) smooth, lively moves". It also covers "performance clips for the story". It does not mention motion capture. **verified** (the post; the page shows only that it is about five years old) [S5]
- **The skeleton is a 3ds Max Biped with the spaces taken out.** The 2026 data names bones such as `Bip001RForearm`, `Bip001Head`, `Bip001Spine2`, `Bip001RForeTwist` (a twist bone) and `Bip001Prop1` and `Bip001Prop2` (Biped's slots for weapons), next to Kuro's own helper bones such as `WeaponCase1`, `CaughtCase` and `HitCase`. **verified** [M4]
- **Outside help early on.** A small studio, 白葱工作室 (White Onion Studio), posted in October 2019 a demo of skills it designed for PGR's main character: "action design and system setup", with the note that "the moves in the video are not final game assets". **verified** (the video page) [S4]
- **Early mentoring.** Before launch the publisher's president, Daniel of 英雄互娱, had the producer of the action game 《极无双》 visit Kuro "to share about action, including how every frame should be tuned", and stationed a six-person technical-art team at Kuro for half a year to build its pipeline. Kuro was then a team of about 30. **reported** (GameGrape, March 2020) [S3]
- **Later, in house.** In 2024 the team said Kuro now has a shared, full animation pipeline "from storyboards to action design to the final trailer" that can be done in house. **verified** (interview text) [S6]
- **Martial-arts direction.** For the character 曲·启明 (Qu) in November 2023, the national wushu heir 含亮 was the martial-arts director of the move design, and her moves show "a lot of him". **reported** (Gamersky's report of the official videos) [S8]. Whether his moves were captured or used as reference is not said.
- **Scale.** About 300 people worked on PGR in 2022, with a new version every five to seven weeks, and no lead-artist titles. **reported** (producer interview) [S7]

**What this adds up to.** PGR's combat moves are **hand keyed** on a Biped skeleton, with outside reference (martial arts) for some characters. **verified** for the job post and the skeleton; that no combat move uses motion capture is a **guess**: no source says either way.

### 2.3 The game's own data, and its clock

Two copies of PGR's data files are public on GitHub: an early Chinese build from March 2020 that still holds the skill, hitbox and hit-reaction tables [S9], and the Chinese build 4.9 of November 2026 that holds clip lengths, root motion, crossfades and camera clips but not the skill tables [S10]. A table index in the game's own code gives each field's type [S9]. **verified** (read)

**The clock is 20 logic frames a second.** Four checks agree: **verified** (measured [M1])

- Lucia's entrance clip is 74 frames long and its skill row says it takes 3.7 s: 74 ÷ 3.7 = 20.
- Her ultimate is 88 frames and takes 4.0 + 0.4 s = 4.4 s: 20 a second.
- Her first basic attack is 34 frames and takes 0.5 + 1.2 = 1.7 s: 20 a second.
- At the end of her run start she moves 0.23-0.25 m a frame. At 20 a second that is 4.6-5 m/s, and the run speed in the stats table is 5.
- The leftover times in the clip table are 0, 1/60 and 2/60 of a second (a few 3/60), which fits clips counted in steps of 1/20 of a second (my reading).

So hit frames, commit times and root motion all move in steps of 50 ms (3 frames at 60). How the picture is drawn between those steps (smooth or held) is not in the data. **verified** for the clock; **guess** that the clips play smoothly on screen.

### 2.4 Timing of basic attacks

I joined the 2020 tables for every playable model: each basic attack's clip, its hitboxes, the frame each hitbox appears, and its commit and recovery times. That gives **65 basic attacks from 13 models of 8 characters** (Lucia, Liv, Lee, Bianca, Watanabe, Karenina and two the data calls 神威 and 休; some have two or three models). **verified** (measured [M1])

| Measure | Typical (median) | Range | At 60 fps |
|---|---|---|---|
| First hit lands | logic frame 4 | 1 to 11 | **12** (3 to 33) |
| Hits per attack | 2 | 1 to 7 | |
| Commit time | 0.7 s | 0.3 to 1.5 s | **42** |
| Recovery | 0.9 s | 0.25 to 3.6 s | **54** |
| Whole clip | 33 logic frames | | **99** (1.65 s) |
| Share of the forward lunge done when the first hit lands | **53 %** | middle half 24-78 % (49 attacks that move forward) | |

- **The hit lands very early and the body is still travelling.** Half the lunge is done at the hit frame; the rest follows straight after. The strike and the step are one movement. **verified** [M1]
- **Weight shows as a later first hit.** The greatsword character the data calls 神威 (most likely Kamui) lands his first hit at frame **21**; Lucia (sword) at 9; Watanabe (katana) at 6 to 12. His clips are about 1.4 times longer (138-153 frames against 90-108). **verified** [M1]. Genshin shows the same pattern (claymore about twice a sword's wind-up, B02).
- **The recovery is long and cancellable.** Commit 0.7 s, then 0.9 s that the next button press cuts off. In the 2026 build the clips are longer still: a playable character's `Attack01` is a median 51 logic frames (2.55 s), with the same structure. **verified** [M2]
- **Multi-hit attacks are common.** About half the attacks hit two or more times; some of the gun user Lee's attacks hit 4 to 7 times. **verified** [M1]

Compare our game: A03's tested light attack lands at frame 26 and lasts 80. PGR's hit is at 12 because nothing waits on a wind-up in a real-time game. Copy PGR's *body travel into the hit* and its *reaction and shake rules*, not its early hit frame. **verified** for the numbers; **guess** for the advice.

### 2.5 Hit stop: rare, short, and eased back

- **Most basic hits have no hit stop at all.** Of 130 damaging hits in the 65 basic attacks, **16** change the time scale. **verified** [M1]
- **Where it is used:** the third or last attack of a chain (Lucia's third and sixth, Karenina's third, Lee's fifth, Watanabe's seventh) and **every hit but one knock-down of the heavy greatsword character** (神威). **verified** [M1]
- **How much.** A freeze (speed 0) for **2 to 3 logic frames (6 to 9 frames)** on a finisher, or a slow-down to 15-50 % for 2 to 6 logic frames (6 to 18 frames) on heavy hits. Lucia's knock-up finisher: freeze 3, then a second number of 2. Her ultimate's last hit: freeze 4, then 2. **verified** for the values [M1]
- **The second number is probably an ease back.** The hit-stop entry has four numbers: speed, length in logic frames, and two whole numbers that are 0 to 3 on player hits. The hitbox table, which can also set a hit stop, names its fields `TimeScale`, `TimeScaleDuration`, `TimeScaleEaseIn`, `TimeScaleEaseOut` [S9]. So "freeze 3, ease out 2" is likely: the game comes back to full speed over 2 logic frames (6 frames) instead of snapping. **guess** (same field order; not confirmed in code)
- The talk calls it "slowing time down on the few frames around the hit" [S1]. Whether it slows the whole fight or only the two fighters is not in the data. **reported** / unknown.

Our game freezes every hit: 6 frames light, 12 heavy, 16 critical, 20 kill (A03 F6). PGR suggests the light freeze can be small or none when shake and camera kick carry the hit, and that a short ease back (6 frames) makes even a long freeze feel less like a pause button. **guess** for our use.

### 2.6 Target shake and camera kick

**Target shake on every hit.** Every hitbox carries `HitShakeDuration`, `HitShakeIntensity` and `HitShakeDirection` [S9]. In the 65 basic attacks: **verified** [M1]

- Length **0.2 s (12 frames)** on 115 of 130 hits; 0.1-0.15 s on the rest.
- Strength 0.1 (0.07 to 0.15; the unit is not stated, probably metres).
- A direction in degrees set per hit: 330 and 30 most often, then 270 and 90, and others. It changes with the swing within one chain. This is the talk's "bones ripple around the struck spot" [S1].

A08 found that our game already shakes the target along the blow. PGR's numbers say keep it short (12 frames) and on every hit. **verified** for PGR; **guess** that 12 frames suits us.

**Camera kick on most melee hits.** 80 of the 130 basic hits shake the camera, through a per-hit setting whose six numbers differ from hit to hit (their meaning is not documented). The two gun users, Liv and Lee, have **one** in 45 basic hits; Bianca with her bow has one on every hit. **verified** [M1]

The 2026 build also holds 39 short camera clips (the data calls them blend animations; from their curves they are shakes), named for example "SlashDownToTheLeft", "SmashLeft", "SweepDownToRight", "HugeSlashToLeft". **verified** for the clips; **guess** that "shake" is what they are used for [M3]

- Most **only turn** the camera. 8 of the 39 also move it, mostly one character's (a puppet bear's) clips.
- Peak turn: **2.0°** median, 3.0° for the upper quarter, about 4.7° for a "huge slash", one at 15°.
- Each starts at 0, peaks on the first or second sample, swings back and forth while shrinking, and ends at 0 (the sample rate is not stated). Lucia's camera shakes are listed as 0.15 to 0.2 s (9 to 12 frames) on her ordinary basic hits and 0.2 to 0.3 s on her finisher and skills. **verified** [M1], [M3]
- They are named by the direction of the blow, so the camera kicks the way the weapon moves. **verified** that they are named so; **guess** that they are always used that way.

### 2.7 Hit reactions

**Seven reaction types, chosen per hit.** The game's newer fight scripts name them: light from the left (左轻), light from the right (右轻), knock-up (击飞), knock-down (击倒), heavy from the left (左重), heavy from the right (右重), and suppress (压制) [S10]. Each hitbox points to one. **verified**

How they are used in the 2020 basic attacks, counted per hit: **verified** [M1]

| Where in the chain (hits) | Light | Heavy | Knock-up or knock-down |
|---|---|---|---|
| First attack (13 chains) | 12 | 2 | 1 |
| Middle attacks | 68 | 19 | 1 |
| Last attack | 17 | 7 | 3 |

- Left and right alternate with the swing: Lucia's chain goes left, right then heavy right, left, heavy right, left twice, knock-up. **verified** [M1]
- Most light and heavy reaction entries lock the target for **1 s** (`Time` 1), with 0.2-0.3 s of `HoverTime`. A knock-up usually sends the target 0.6 to 1.2 m up; Lucia's finisher uses 1 m with rise, hang and fall times of 0.2, 0.6 and 0.2 s. **verified** [M1]. The 2026 fight settings add gravity for knock-ups (up -15, down 30), a ceiling of 3 m and a damping of 0.8. **verified** [S10]

**How far and how fast the target moves.** From the root motion of the 2026 clips: **verified** (measured [M2])

| Clip | Characters | Typical length | Pushed back | Half the push done | 90 % done |
|---|---|---|---|---|---|
| Enemy `Hit1` / `Hit2` | 263 / 261 | 29 logic frames (**87**) | 0.25 m | logic frame 2 (**6**) | 4 (**12**) |
| Enemy `Hit3` / `Hit4` | 252 / 251 | 34-35 (**102-105**) | 0.77-0.78 m | 2.5 (**8**) | 5 (**15**) |
| Playable `Hit1` / `Hit2` | 222 | 37-38.5 (**111-116**) | 0.28-0.39 m | 1 (**3**) | 2 (**6**) |
| Playable `Hit3` / `Hit4` | 222 | 40.5-42 (**122-126**) | 0.95-1.0 m | 2.5 (**8**) | 5 (**15**) |
| Playable `Hitdown` (knock-down) | 216 | 29 (**87**) | 4.9 m | 9 (**27**) | 15 (**45**) |

- **The push is front-loaded.** Half of it happens in the first 0.1 s; nine tenths by 0.25 s. **verified** [M2]
- **Heavy reactions travel about three times as far** (0.78 against 0.25 m for enemies) and last about 1.2 times as long. A08 found four times in Star Rail's hero clips. **verified** [M2]
- That `Hit1`-`Hit4` are light-left, light-right, heavy-left and heavy-right is my reading: the code lists the types in that order and the push distances split the same way. **guess** (strongly supported)

### 2.8 Joining clips

The 2026 crossfade table, over 235 playable models: **verified** (measured [M3])

| Into | Crossfade |
|---|---|
| Any attack | **0.1 s (6 frames)** (7,624 of about 7,900 entries) |
| Attack into the next attack | 0.1 or 0.2 s (6 or 12 frames) |
| Any hit reaction | **0.05 s (3 frames)** (all 1,472) |
| Idle | 0.1 s (6 frames) |
| Dodge | 0.1 s (6 frames) |
| Idle into run, run into idle, between run directions | 0.2 s (12 frames) |
| Hit reaction back to idle | none given (default), about 1,476 entries |

So reactions cut in twice as fast as anything else. A08 asked for 2 to 4 frames into hit clips instead of our shared 6; PGR uses 3. **verified**

### 2.9 Idle, entrance, victory, defeat, dodge and run

Typical clip lengths in the 2026 build, 235 playable models (fewer for some clips). **verified** (measured [M2])

| Clip | Logic frames | Seconds | At 60 fps | Note |
|---|---|---|---|---|
| `Stand1` (idle) | 67 | 3.35 | 201 | 2020 Lucia: 41 (2.05 s) |
| `Stand2` (second idle) | 54 | 2.7 | 162 | Most characters have both |
| `Standchange` | 67 | 3.35 | 201 | Probably the switch between the two idles (guess) |
| `Born` (entrance) | 107 | 5.35 | 321 | 2020 Lucia: 74 (3.7 s) |
| `Win` (victory) | 114 | 5.7 | 342 | |
| `Death` (defeat) | 40 | 2.0 | 120 | Slides back about 1 m |
| `Move1` / `Move2` (dodge forward / back) | 42 / 47 | 2.1 / 2.35 | 126 / 141 | 6 m forward / 4.8 m back; half the distance in 0.2 s |
| `Run` (one cycle) | 14 | 0.7 | 42 | Two steps, 5 m/s |
| `RunStart` | 15 | 0.75 | 45 | |

- **Later characters have longer clips.** Lucia, one of the first characters, has a 41-frame idle and a 74-frame entrance (3.7 s); the medians over all 235 models, most of them added later, are 67 and 107 (5.35 s). **verified** for the numbers [M2]. That the team spends more on each new character fits its own remarks about rising quality [S6], [S7]. **guess** for the link.
- **Lucia's dodge leaves an afterimage.** Her dodge adds a 1-s effect called `FxR1LuxiyaCanying` (残影, "afterimage"). **verified** (name read [M1])
- **Story clips come in threes.** In the 3D story scenes each mood is three clips: into the mood, its loop, and back out (`PlotStand1ToAngry1`, `PlotAngry1Loop`, `PlotAngry1ToStand1`). **verified** [M4]

### 2.10 Faces, hands, camera cheats, bone scaling, frame rate, smears

- **Faces in story scenes** use a separate face object (`R4LuxiyaMd010011Face`) with face clips per mood (`FaceAngry1`, `FaceTalk1`, `FaceWorry1`, `FaceDefault`) and a face asset ending in `FaceStoryVC`. **verified** [M4]. Whether faces change during combat moves, and whether they use bones or blend shapes (stored face shapes), was not found.
- **Hands and weapons:** the Biped's 15 finger bones and its two prop bones exist [M4]. How hand poses are set was not found.
- **Camera:** the data holds camera tracks, camera shakes, position and rotation offsets, depth of field and scene-colour effects as hit or skill events [S9]. Ordinary attacks use the shake clips in 2.6. No source talks about posing the body for the camera.
- **Bone scaling:** the 2020 effects can scale a whole model (`ChangeModelScale`, 32 entries, for example in steps from 1.2 to 2.2) and hide a model (`HideJoint`, for example on `Root`). No bone scaling was found in basic attacks. **verified** [M1]
- **Swapped meshes:** not found.
- **Frame rate on screen and held frames:** not found. The data counts in 20ths of a second (2.3); no source says whether any move uses held poses.
- **Smears:** none documented. Speed is sold with effects instead: the eight layers in F1, the dodge afterimage, and effects named per attack (`FxR1LuxiyaAttack31` and so on). **verified** for the names; **guess** for "instead".

### 2.11 Corrections to what our files say

| Where | Says | What is true | Mark |
|---|---|---|---|
| `first-pass/anime-games.md`, PGR section | "Nothing found from the developers about animation method" | The technical director's 2021 talk describes per-frame root motion, slow-downs at hits, a reaction library, bone ripple at the hit point and knock-up physics; a job post says moves are hand keyed in 3ds Max | reported [S1]; verified [S5] |
| `first-pass/anime-games.md` | Many PGR developers moved to Wuthering Waves | Not checked here; PGR still had about 300 people in 2022 | reported [S7] |
| A08, section 2.4 | "Nobody I found gives distances for a 3D anime battle" | PGR's clips push enemies 0.25 m (light) and 0.78 m (heavy), half of it in 6 frames | verified [M2] |
| A03, F6 | Freezes compared with Genshin and Guilty Gear | PGR uses none on most basic hits, 6-9 frames on finishers, a slow-down (not a freeze) on heavy-weapon hits, probably with an ease back | verified [M1]; guess for the ease |

## 3. Rules table

"Our recipe" means the JSON recipe format in `docs/pipeline/authoring-animations.md`. "Lint" is `python3 tools/anim/lint_recipe.py <recipe.json> --moment <moment>`. PGR's numbers are real-time; the Numbers column says where a value is our adaptation.

| Rule (an instruction) | Numbers (frames at 60 fps, degrees, metres) | Which moves | How to check it (script or eye) | Source | Mark |
|---|---|---|---|---|---|
| Push a hit reaction away fast, then let it slow down | One hips key 27 frames (0.45 s) after the hit with `out`: 50 % of the push by frame 6, 90 % by frame 15 | Light and heavy hit reactions | Script: `curve_check.py` (section 7) prints the share of the push per frame | 2.7 [M2], tested [M5] | verified for PGR; tested in lint |
| Make heavy reactions travel about three times as far as light ones | PGR: 0.25 m light, 0.78 m heavy. In our game the push belongs to the game's slide (A08); keep the clip's own hips travel ≤ 0.10 m | Hit reactions | Script: hips travel of the two clips | 2.7 [M2], A08 | verified for PGR; guess for ours |
| Pick the reaction side from the swing: a blow from the left plays the "hit from the left" clip | Alternate left and right through a chain as the swings alternate | Every hit of a multi-hit move | Eye: the target is knocked the way the weapon travels | F1 [S1], 2.7 [M1] | reported / verified |
| Keep knock-up and knock-down for the last attack of a set or a skill | In PGR's chains: 3 of the 27 hits of last attacks knock, against 1 of 15 in first attacks and 1 of 88 in middle ones | Finishers, skills | Read the move's hit list | 2.7 [M1] | verified |
| Crossfade into a hit reaction over 3 frames | 0.05 s; attacks, idle and dodges 6 frames; run changes 12 frames | Hit reactions | Read the blend time in the battle code or `battle_presentation.tres` | 2.8 [M3] | verified for PGR |
| Shake the target on every hit, briefly, along the blow | 12 frames (0.2 s); 6-9 frames on very light hits | All hits | Read the feedback settings; eye: the shake stops before the target's push ends | 2.6 [M1] | verified for PGR; guess for ours |
| Kick the camera with a small turn, in the direction of the blow | Turn only, peak ≤ 2° (normal hit), 3° (strong), 4-5° (huge slash); 9-12 frames for basics, 12-18 for finishers and skills; start at 0, peak at once, shrink while swinging back and forth, end at 0 | Melee hits | Script: the camera shake curve's peak and length | 2.6 [M1], [M3] | verified for PGR |
| Give gun basic attacks no camera kick | 1 kick in 45 basic hits of the two gun users | Gun basics | Read the move's feedback | 2.6 [M1] | verified for PGR; guess that it suits us |
| Skip the hit stop on ordinary light hits when the shake and camera kick carry the hit | PGR: 16 of 130 basic hits have one | Basic attacks | Read the feedback value | 2.5 [M1] | verified for PGR; guess for ours (our light freeze is 6) |
| Freeze finishers briefly, then ease back to full speed | Freeze 6-9 frames, then back to normal over about 6 frames | Last attack of a set, skills' last hit | Script: the time scale is back to 1 within 6 frames after the freeze | 2.5 [M1] | verified for the freeze; guess for the ease |
| On a heavy-weapon character, slow every hit down instead of freezing it | Speed 0.2-0.5 for 9 frames on every ordinary hit | Greatswords, hammers | Read the feedback value per hit | 2.5 [M1] | verified for PGR |
| Let a heavy weapon land its first hit later | About 2 to 2.3 × a sword's first-hit frame (PGR: 21 against 9) | Attacks with a two-handed heavy weapon | Script: contact frame per weapon | 2.4 [M1] | verified for PGR; matches B02 |
| Carry the body into the hit: finish about half of the forward step by the contact frame | 40-60 % of the attack's largest forward hips travel at contact (PGR median 53 %) | Attacks that step forward | Script: `Hips_pos` z at contact ÷ largest z in the clip | 2.4 [M1] | verified for PGR; guess for our recipes |
| Move the feet with the body so nothing slides | Every hips travel over 0.1 m comes with a `FootPos` step | Attacks, dodges, hits | Eye: picture strip from the side; feet do not glide | F1 [S1] | reported |
| Write each move as a hit list, one line per hit | Hit frame, reaction (light-left ... knock-up), shake length and direction, hit stop, camera kick | Every attack and skill | Read the move's data: no hit without all five | 2.4-2.7 [S9] | verified that PGR stores them so |
| Give a dodge or dash an afterimage | About 60 frames (1 s) of trail on the body | Dodges, dashes | Eye | 2.9 [M1] | verified for PGR |
| Give each character two idle loops and a clip that switches between them | PGR: idle 67 logic frames (3.35 s), second idle 54 (2.7 s), switch 67 | Idle | Read the moveset plan | 2.9 [M2] | verified for PGR |
| Build a mood or idle action as three clips: into it, its loop, back out | e.g. Stand→Angry, Angry loop, Angry→Stand | Idle actions, victory loops, story poses | Read the clip list | 2.9 [M4] | verified for PGR |
| Keep entrance and victory long and showy only where nothing waits on them | PGR: entrance 5.35 s, victory 5.7 s (2026 medians) | Entrance, victory | Compare with `docs/art/target.md`'s pace budget | 2.9 [M2] | verified for PGR; our budget wins |
| Let the defeat clip slide the body back about 1 m in 2 s | 120 frames | Defeat | Script: hips travel | 2.9 [M2] | verified for PGR; guess for ours |

## 4. Symptoms table

| What looks wrong | Likely cause | Fix |
|---|---|---|
| The hit reaction looks floaty or late | The push is evenly spread or starts slowly | One `out` key at 0.45 s: half the push in 6 frames (5.2) |
| Every hit looks the same | One reaction clip for all hits | Choose light or heavy, left or right per hit from the swing; knocks only on finishers |
| A heavy hit looks like a light one | Same push and length | Heavy push about 3 × light, about 1.2 × as long |
| Basic attacks feel sticky, like a pause button | A freeze on every hit, ending in a snap | Drop or shorten the freeze on light hits; ease back over 6 frames after a finisher's freeze |
| A greatsword feels as light as a sword | Same wind-up and freeze | Later first hit (about 2 ×) and a slow-down on every hit |
| The camera shake looks like an earthquake | Large shake, or moving the camera instead of turning it | Turn only, ≤ 2°, 9-12 frames, in the blow's direction |
| Gunshots feel too heavy | The camera kicks on every bullet | No camera kick on gun basics; keep the target shake |
| The target's shake runs on after it has moved away | Shake longer than the push | 12 frames of shake; the push takes about 15 |
| The reaction pops in | The shared 6-frame fade starts from the old pose, or no fade | A 3-frame fade into hit clips |
| Feet slide during a lunge | The hips travel while the feet stay keyed in place | Step the feet with the body (`FootPos`) |
| The lunge looks like a walk, then a swing | The body stops before the strike | Finish about half the forward step by contact; the rest straight after |
| Idle looks like a looping GIF | One short idle | Two idle loops (about 3 s each) and a switch clip |

## 5. Worked examples

### 5.1 Lucia's first basic attack, frame by frame (PGR, 2020 data)

From the game's tables: clip `Attack01`, skill 100208, hitbox 10020801. Root motion is the clip's own forward travel. **verified** (read [M1])

| Frame (60 fps) | Logic frame | Forward travel | What happens |
|---|---|---|---|
| 0 | 0 | 0 | Start; crossfade 6 frames from the previous clip |
| 3 | 1 | 0.09 m | Lunge begins |
| 6 | 2 | 0.47 m | Lunge at full speed; the fastest step (0.49 m) comes next |
| **9** | **3** | **0.96 m** | **Hit:** a hitbox that lives 0.1 s, reaction "light from the left", target shake 0.2 s at 270°, no hit stop |
| 12 | 4 | 1.11 m | First lunge done |
| 15-39 | 5-13 | 1.11 → 1.05 m | Body settles back 6 cm |
| **30** | 10 | | **Commit ends** (0.5 s): the next button press can cut in from here |
| 42-60 | 14-20 | 1.06 → 1.41 m | A second small step forward |
| 60-75 | 20-25 | 1.41 → 1.16 m | Steps back into stance |
| 102 | 34 | 1.16 m | Clip ends (commit 0.5 s + recovery 1.2 s) |

**Her whole chain** (same source; frames at 60): **verified** [M1]

| Attack | Hits at | Reaction | Hit stop | Forward travel | Commit ends | Clip |
|---|---|---|---|---|---|---|
| 1 | 9 | light left | none | 1.16 m | 30 | 102 |
| 2 | 6, 24 | light right, heavy right | none | 1.72 m | 48 | 108 |
| 3 | 9 | light left | freeze 2 logic frames | 1.54 m | 30 | 84 |
| 4 | 15 | heavy right | none | 1.85 m | 36 | 90 |
| 5 | 6, 15 | light left, light left | none | 0.44 m | 36 | 90 |
| 6 (finisher) | 18 | knock-up (1 m high) | freeze 3, then 2 | 4.88 m | 42 | 90 |

**Her skill** (the "red orb" skill, `Attack11`): she dashes 5.7 m in logic frames 1 to 5 (frames 3 to 15), the hit lands at frame 9 mid-dash with a light reaction and a 0.1-s target shake, the camera plays a 0.3-s noise clip from frame 9, a second hitbox pulls the enemy in, the commit ends at 36 and the clip at 96. **verified** [M1]

**Her ultimate** (`Attack51`): hits at logic frames 27 and 58 (frames 81 and 174), the last with a freeze of 4 logic frames (12 frames) then 2; 4.4 s in all. **verified** [M1]

What this shows: the strike and the lunge are one movement, the hit lands mid-lunge, freezes are kept for the third and last hits, and the reaction side alternates with the swings.

### 5.2 A PGR-timed light hit for our game (tested)

`B06HitLeft`: the target is struck from its left. The upper body and head flinch within 5-6 frames, the hips are pushed to the right and a little back and down along PGR's curve, the pose holds briefly, then returns. The hips travel is kept small (8 cm) because our game adds its own slide (A08). The first flinch keys at 0.08-0.1 s keep lint's "a hit moves you at once" check happy.

| Key pose | What the body does | Ease | Frame |
|---|---|---|---|
| Hit | Standing pose; the game's freeze, shake and slide happen here | | 0 |
| Flinch | Head turned 14° and tipped back 12°, chest and arms jolted | `out` | 5-6 |
| Pushed | Hips 8 cm to the right, 4 cm down, 3 cm back, turned 8°; upper body leaning away | `out` | 27 (head 24) |
| Held | Same pose, drifting 0.5-1° | `inout` | 36 |
| Home | Standing; head 2 frames later, arms 3 frames later | `inout` | 60-63 |
| End | Still | | 66 |
| *Clip length* | | | *1.1 s* |

**Tested** [M5]: lint gives **0 FAIL and 0 WARN** for the `light_hit` moment. Measured with lint's own easing maths: the hips reach **29.8 %** of their push at frame 3, **52.9 %** at frame 6, **82.9 %** at frame 12, **91.2 %** at frame 15 and 100 % at frame 27. PGR's reactions reach 50 % at frame 6-8 and 90 % at frame 12-15 (2.7). It was **not** built on a model or looked at, because Godot is not installed in the research machine. The side lean uses the axis notes in `authoring-animations.md`; check on the picture strip that the body leans away from the blow, and flip the sign of `z` on `Spine`, `Chest`, `UpperChest`, `Neck` and `Head` if it does not.

Save as `tools/anim/recipes/B06HitLeft.json`. For a blow from the right, build it with `"mirror": true` (or `--mirror-variants`). For a heavy hit, keep the same times, double the angles within lint's limits, and let the game's heavy slide do the travel.

```json
{
 "name":"B06HitLeft",
 "length":1.1,
 "loop":false,
 "hold_end":false,
 "interp":"eased",
 "side":"none",
 "base":"stance_relaxed",
 "keys":{
  "Hips_pos":[[0.45,-0.08,-0.052,-0.03,"out"],[0.6,-0.08,-0.052,-0.03,"inout"],[1.0,0,-0.012,0,"inout"]],
  "Hips":[[0.45,-3,-8,4,"out"],[0.6,-3,-8,4,"inout"],[1.0,0,0,0,"inout"]],
  "Spine":[[0.1,-3,-4,5,"out"],[0.45,-4,-6,8,"out"],[0.6,-4,-6,8.5,"inout"],[1.0,2,0,0,"inout"]],
  "Chest":[[0.1,-3,-3,4,"out"],[0.45,-4,-5,7,"out"],[0.6,-4,-5,7.5,"inout"],[1.0,1,0,0,"inout"]],
  "UpperChest":[[0.1,-2,-2,3,"out"],[0.45,-3,-4,5,"out"],[0.6,-3,-4,5,"inout"],[1.0,0,0,0,"inout"]],
  "Neck":[[0.08,-6,-8,5,"out"],[0.4,-5,-10,6,"out"],[0.6,-4,-10,6,"inout"],[1.03,-2,0,0,"inout"]],
  "Head":[[0.08,-12,-14,8,"out"],[0.4,-8,-16,8,"out"],[0.6,-7,-15,8,"inout"],[1.03,-1,0,0,"inout"]],
  "L_UpperArm":[[0.1,16,0,-36,"out"],[0.45,12,0,-42,"out"],[0.6,12,0,-43,"inout"],[1.05,-4,0,-54,"inout"]],
  "L_LowerArm":[[0.1,-32,0,0,"out"],[0.45,-28,0,0,"out"],[0.6,-28,0,0,"inout"],[1.05,-16,0,0,"inout"]],
  "R_UpperArm":[[0.1,12,0,44,"out"],[0.45,8,0,48,"out"],[0.6,8,0,49,"inout"],[1.05,-4,0,54,"inout"]],
  "R_LowerArm":[[0.1,-28,0,0,"out"],[0.45,-24,0,0,"out"],[0.6,-24,0,0,"inout"],[1.05,-16,0,0,"inout"]],
  "L_curl":[[0.1,0.1,"out"],[0.6,0.1,"inout"],[1.0,0.25,"inout"]],
  "R_curl":[[0.1,0.1,"out"],[0.6,0.1,"inout"],[1.0,0.25,"inout"]],
  "R_FootPos":[[0.45,-0.06,0,-0.02,"out"],[0.6,-0.06,0,-0.02,"inout"],[1.0,0,0,0,"inout"]]
 }
}
```

**To give any hit reaction PGR's push:** put the pushed-away pose about 0.45 s after the hit with `out`, nothing in between for the hips; let the head and chest reach a first flinch by 0.08-0.1 s with `out`; hold 9 frames; go home with `inout`. Run lint, then look at the picture strip.

### 5.3 What a small model can copy, ranked by gain for the effort

| Rank | What | Effort | Gain | Mark |
|---|---|---|---|---|
| 1 | The push curve on every hit reaction (5.2) | Retime 1-2 keys per reaction recipe | Hits stop looking floaty | tested in lint; guess for the look |
| 2 | Left or right, light or heavy reaction per hit from the swing; knocks only on finishers | Pick one of four clips per hit in the move's data | Chains read as a series of different blows | verified for PGR |
| 3 | A 3-frame crossfade into hit clips | One number in the battle view | Reactions start at once (also A08) | verified for PGR |
| 4 | Directional camera turn ≤ 2°, 9-12 frames, on melee hits; none on gun basics | A few curves and a table lookup | Hits feel solid without shaking the screen | verified for PGR |
| 5 | Hit stop only on finishers (with a 6-frame ease back) and a slow-down for heavy weapons | Change feedback values | Light hits stay snappy, finishers stand out | verified for PGR; guess for us |
| 6 | Body travel into the hit (half the step done at contact) | Retime `Hips_pos` keys | Attacks look committed, not a walk then a swing | verified for PGR |
| 7 | A hit list per move (frame, reaction, shake, stop, camera) | A table in each move's notes | The AI writer never forgets a hit's feedback | verified that PGR does it |
| 8 | Afterimage on dodges and dashes | One effect | Speed reads without a teleport (A04) | verified for PGR |
| 9 | Two idles plus a switch clip; moods as in, loop, out | More recipes per character | Characters look alive | verified for PGR |

## 6. What is unknown or disputed

- **What the brief asked and could not be found:** frame-by-frame poses, held frames and smears inside any PGR move. The data gives the clock, hit frames, root motion and reactions, not the poses. Video could not be downloaded here (an earlier report found the proxy blocks it), so I could not count frames myself. The owner can count them from his own recordings with the script in `docs/research/results/12-ultimate-cinematics.md` section 1.7.
- **The 20-per-second clock is the fight's clock.** How the picture is drawn between logic frames, and at which rate the animators keyed the clips, is not in the data.
- **The skill and hitbox tables are from March 2020** (an early build; 15 playable models, 13 with basic attacks). Later characters may use hit stop, shake and camera kicks differently. The 2026 data shows clips got longer; it has no hitbox table.
- **Field meanings I inferred:** the last two numbers of a hit stop (ease in and out, by analogy), the six camera-shake numbers (not interpreted), the unit of the target shake's strength, and `Hit1`-`Hit4` as light-left, light-right, heavy-left and heavy-right. Names such as 神威 = Kamui are my reading of the Chinese names.
- **Motion capture:** no source says PGR's combat moves use it, and none says they do not. The job post asks only for hand keying. Whether 含亮's martial arts were captured or only used as reference is not said.
- **The talk is known only through a write-up** by 手游那点事, reposted on GameRes. The UWA DAY 2020 talk's content beyond its listing was not found.
- **Whether a hit stop slows the whole fight or only the two fighters** is not in the data.
- **Combat faces:** how and whether faces change in combat was not found; story faces use a separate face object with mood clips.
- **Not opened:** Zhihu articles (blocked for automated reading, including "借战双帕弥什来谈谈打击感设计"), a GamerBraves interview (did not load), 游戏葡萄's other articles on PGR (CSDN copy did not load), 手游那点事's own page of the talk (would not load; the GameRes copy was read), and the official videos themselves (video not watchable here).
- **Datamined data is a copy made by players.** It matched the game's own logic in every check I could make (2.3), but it is not an official release.

## 7. Sources

All opened on 2026-12-23 unless the line says otherwise. "verified" means the original page or file was read; "reported" means someone else collected or summarised it.

**Outside sources**

| Id | Source | Used for | Mark |
|---|---|---|---|
| S1 | 手游那点事 (winjoo), "库洛游戏首次公开分享：《战双帕弥什》的动作打击感是怎么做出来的", 8 January 2021, write-up of 林晨晨's talk at IGDC 2020 (Guangzhou, 6 January), reposted on GameRes: https://www.gameres.com/879272.html | F1 | reported |
| S2 | UWA, "UWA DAY 2020 火热报名中", talk listing "手游《战双帕弥什》的核心技术分享" by 林晨晨: https://blog.uwa4d.com/archives/UWADAY2020_Launch.html | F1 | verified (listing only) |
| S3 | 新浪游戏 / 游戏葡萄, "《战双帕弥什》的幕后英雄：如何让30人草根团队用3年做到畅销第3", 27 March 2020: https://games.sina.cn/cyfw/cyxw/2020-03-27/detail-iimxyqwa3573341.d.html | F2 | reported |
| S4 | 吃葱会死掉 (白葱工作室), "战双：帕弥什-动作设计-【白葱工作室】-主角部分技能演示", Bilibili, 17 October 2019: https://www.bilibili.com/video/BV1iE411C72c/ | F2 | verified (page and description; video not watched) |
| S5 | CGJoy forum, "广州库洛游戏急招美术动作-特效-场景地编", job post for 《战双帕尼什》 (page copy of 2026-10-03; posted about five years earlier): https://www.cgjoy.com/thread-243074-1-1.html | F2 | verified |
| S6 | 手游那点事, "专访《战双帕弥什》团队：永远保持做内容的'执着'与'灵性'", 4 August 2024, on Tencent News: https://news.qq.com/rain/a/20240804A07CVO00 (page copy of 2026-10-22) | F2, 2.9 | verified |
| S7 | 游戏日报, "披荆斩棘，《战双帕弥什》背后不为人知的故事", interview with producer Solon, 16 June 2022, on Sohu: https://www.sohu.com/a/557944675_118576 | F2 | reported |
| S8 | 游民星空, "战双帕弥什联动国家武术传承人 打造游戏动作新风采", 7 November 2023: https://shouyou.gamersky.com/news/202311/1667064.shtml | F2 | reported |
| S9 | Kengxxiao, Punishing_GrayRaven_Tab (Chinese client data, early 2020), commit `d36135613b5fc3323cabe42a1cb6238e7f4aea4f` (14 March 2020): `table/share/fight/skill`, `missile`, `magic`, `npc`, `table/share/attrib`, `lua/xcommon/XTable.lua`: https://github.com/Kengxxiao/Punishing_GrayRaven_Tab | 2.3-2.7, 5.1 | verified (players' copy of game data) |
| S10 | alt3ri, PGR_Data (Chinese client data, App 4.9.0), commit `e7c752ff9914b20272d5dc287e4d0b7c7223d0c6` (4 November 2026): `ZH/bytes/share/fight/npc/npcanimationmotion`, `npcanimationtransition`, `npcboneoffset`, `FightConfig.json`, `ZH/bytes/client/camera/blendanimation`, `ZH/bytes/client/movie/movie3d`, `ZH/lua/dlcfight/XDlcFightEnum.lua`: https://github.com/alt3ri/PGR_Data | 2.3, 2.6-2.10 | verified (players' copy of game data) |
| S11 | Wikipedia, "Punishing: Gray Raven" (engine Unity; China release 5 December 2019): https://en.wikipedia.org/wiki/Punishing:_Gray_Raven (page copy of 2026-09-04) | background | reported |

Also read, with nothing usable for this topic: 手游那点事's 2026 interview with PGR's story team (https://news.qq.com/rain/a/20260606A08SRU00), 格隆汇's "六年大变样，这还是我认识的战双吗" (https://m.gelonghui.com/p/3193598; it says the Devil May Cry 5 crossover taught the team about "recreating moves"), mochi's note on PGR's time-stop mechanics (https://note.com/mochi93975761/n/nc3a5a0ae96ad, 12 July 2023), and the GRAY RAVENS interview with Bambinata's designer D.K. (https://grayravens.com/wiki/D.K._Interview).

**This project's files** (commit `007e711`, verified): `docs/research/animation/first-pass/anime-games.md`, `docs/research/animation/results/A03-timing-and-spacing.md`, `A08-impact-and-weight.md`, `B02-genshin-impact.md`, `docs/pipeline/authoring-animations.md`, `tools/anim/lint_recipe.py`, `tools/anim/recipes/Hit.json`, `tools/anim/stances/stance_relaxed.json`, `docs/art/target.md`.

**Our own tests** (scripts and the recipe are in `B06-scripts/` next to this report; nothing in the game was changed)

| Id | Test | Limits |
|---|---|---|
| M1 | Joined the 2020 skill, keyframe, hitbox, effect and reaction tables for every playable model: hit frames, commit and recovery, hit stop, target shake, camera shake, reaction types, root travel (`pgrtab.py`, `b06_attacks.py`, `b06_chains.py`, `b06_misc.py`) | Early 2020 build; 8 characters, 13 models with basic attacks, 65 basic attacks |
| M2 | Clip lengths and root-motion timing of 235 playable and about 300 enemy models in the 2026 build (`b06_motion2026.py`, `b06_profiles.py`) | Root travel only (no poses); medians over all models |
| M3 | Crossfade times and camera-shake clips in the 2026 build (`b06_misc.py`) | 39 camera clips; their sample rate is not stated |
| M4 | Bone names, face objects and story clips read from the 2026 tables (`grep` over `ZH/bytes`) | Names only; no model files were opened |
| M5 | `B06HitLeft` linted with `lint_recipe.py --moment light_hit`, and the hips curve printed with the lint script's own easing (`curve_check.py`) | Not built on a model, not watched; Godot is not installed in the research machine |
