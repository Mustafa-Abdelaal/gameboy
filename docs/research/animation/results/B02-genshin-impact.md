# B02: Character animation in Genshin Impact

Researched and tested on 2026-12-23 against commit `daf6986`. All sources were opened on that date unless the line says otherwise. **Every frame number is at 60 frames per second.** Seconds = frames ÷ 60.

## 1. Read this first

1. **The answer:** Genshin's moves feel the way they do because each character's moves are designed as a short *performance* of that person (an opening pose, a story in the idle, a closing pose), built (at least for Xiao) from motion capture that animators then push past what a real body can do, with cloth and hair simulated and then hand-fixed, a tiny slow-down at each hit instead of a freeze, and chains where the last hit comes about twice as late as the first and rests about two and a half times as long.
2. **How sure:** sure about the method (the animation team's own words for three characters) and about the timing pattern (community frame counts for 111 characters). Not sure about anything inside a single move (held frames, smears, exact key poses): no developer has published that and video could not be studied here.
3. **Try first:** end every heavy or finisher recipe on a held **closing pose** with a small slide back and a slow turn out, as in section 5. It passed the lint check unchanged and costs only three extra keys.

**Marks.** **verified** = I read the original page or file, or ran the measurement or test myself (then it says *measured* or *tested*). **reported** = someone else says so, or I read only a transcript or summary. **guess** = my judgement; test it. Codes such as S3 and M1 are listed in section 7.

**What other reports own.** General frame counts and ease words: A03. Showing speed: A04. Poses: A05. Overlap and settle: A06. Honkai: Star Rail: B01. This report owns *what Genshin does and what we can copy from it*.

## 2. Findings

### 2.1 Words used here

| Word | Meaning |
|---|---|
| **Frame** | One picture out of 60 in a second |
| **Normal attack chain** | Genshin's basic attack: pressing attack again and again plays hit 1, hit 2 and so on, usually 4 hits (N1, N2 ... in community notes) |
| **Hit mark** | The frame where the hit lands, counted from the start of that attack |
| **Recovery** | The frames after the hit mark before the character is back in its idle |
| **Cancel** | Starting another action (dash, jump, skill) before the recovery has finished, which cuts the recovery off |
| **Hit stop** (Genshin players say *hitlag*) | The short stop or slow-down at the moment of a hit |
| **Poise** | A hidden toughness bar on every fighter. While it is unbroken, hits do not interrupt them |
| **Stagger** | The reaction a fighter plays when a hit does interrupt them |
| **Motion capture** (mocap) | Recording a real actor's movement with cameras and putting it on the 3D character |
| **Optical motion capture** | Mocap with cameras that track markers on the actor's suit |
| **Hand keying** | An animator posing the character by hand, key pose by key pose |
| **Technical animator** (TA) | A person who builds the rigs, tools and controllers the animators use |
| **Rig** | The skeleton (bones) inside a model that the animation moves |
| **Twist bone** | An extra bone in the upper arm or forearm that takes part of the wrist's or shoulder's turn, so the skin does not collapse like a twisted sweet wrapper |
| **Blend shape** (morph target, shape key) | A stored change of a mesh's shape, such as "smile", that can be faded in from 0 to 100 % |
| **3ds Max Biped** | The standard human skeleton of Autodesk's 3ds Max program. Its bones are named `Bip001 Pelvis`, `Bip001 L UpperArm` and so on |
| **Body type** | One of Genshin's five standard body sizes. Each playable character is filed under one |
| **Idle action** | A special, longer idle performance that a character plays now and then while standing still |
| **Elemental skill / burst** | Genshin's skill and ultimate. Ultimates belong to the separate cinematic topic (F01-F06) |

### 2.2 What the developers say

HoYoverse has never given a public talk on Genshin's character animation that I could find. What exists is the animation team's own short accounts in official "making of" material. Three of them are useful.

**F1. Xiao (official developer article, 5 February 2021).** The animation lead (signed 小龙) wrote: **verified** [S1]

- They used **optical motion capture**, run by the animation TA team, and its data "accurately restores the details of the mocap actor's body movement".
- "Many complex combat moves that are hard to do in real life" were then fixed by animators who "correct by hand the position of every bone and the swing of every ribbon".
- Xiao's third normal attack has a side-flip. A real body would visibly absorb the landing, but they **left the absorb out on purpose** so he looks light and quick, after the wuxia idea "light as a leaf" and parkour. Two martial-arts fantasy films are shown as references.
- At the end of his skill they added "some sliding steps and a slow turn out", so he looks at ease.
- Cloth and ribbons: they ran the physics simulation "countless times", picked the best result, then **refined its keyframes by hand** so the flowing parts show power, speed and a clear outline.
- His idle action tells a piece of his story: a small light comes near, he reaches for it, and it flies away because of what he is. His mask appears in both the idle and the ultimate.

**F2. Yun Jin (official making-of video, January 2022, read as a transcript).** The game animation team said: **reported** [S2], [S3]

- They asked "how can a single move convey her temperament" and borrowed the Chinese opera *liàngxiàng*: a held pose that an actor strikes on entering or leaving the stage. **The start and end of her whole normal attack chain are her entrance and exit**, with a one-blade and a two-blade pose.
- Her spinning attack is built on an opera spin, mixed with classical dance and martial arts. "She swings her arms to drive her waist" while spinning, and the spear comes out of that.
- Her idle action is a spear-twirling routine with a kick-and-catch, adapted from an opera routine that normally needs partners, so she "kicks and catches it herself, like a shuttlecock".
- The 3D character team re-did skinning and bone animation to avoid ugly clipping, and the concept artists chose her skirt partly so it would not clip in daily and combat moves.
- The same team, quoted in an analysis of this video: "a character's set of attacks can be seen as one complete story, with an opening and a curtain call", and "combat animation is not about flash but about whether it conveys the character's traits precisely". **reported** [S3]

**F3. Azhdaha, a boss (official making-of video, July 2021, read through a report).** **reported** [S4], [S5]

- The technical art team built controllers for the animators: **automatic secondary motion**, **automatic volume keeping** when the body bends, and **free control of joint proportions** (bones that can be scaled). The report says these kept the detail and shortened production time.
- Its collision box would not let the tail point down without clipping, so the tail is held high and became the focus of its attacks. The movement was based on reptiles such as snapping turtles and Komodo dragons.

**F4. Other first-party facts.**

- miHoYo's CEO, at GDC 2021: after a character's model is made, "character motion and the like" is set up together with the game design department. **reported** (4Gamer's report of the talk [S6])
- An analysis of Genshin's character design by GameGrape (2022) says the weapon decides the fighting style and the personality decides the details, and that some characters break that on purpose: Zhongli "controls everything and the weapon follows him", Tartaglia swaps his bow for water blades, Klee drops her book. **reported** [S3] (the writer's analysis, not a developer quote)
- A Wikipedia article says Gaming's moves were motion-captured by a professional lion dance team and his pole-jumping attack was revised over twenty times. **disputed**: the newspaper it cites (Jiefang Daily, 31 January 2024) only says his moves borrow from lion dance (leaps, low stances, rolls, bow stances) and says nothing about motion capture. [S14]
- A 2022 news story about a 3-second clip that seemed to show miHoYo's CEO doing motion capture for a cutscene dance is unconfirmed by its own writer. **reported** [S16]

**What this adds up to.** Genshin's combat moves are **motion capture plus heavy hand work**, not pure hand keying and not raw capture. The hand work goes where reality stops: impossible flips, landings without weight, cloth that shows the motion. **verified** for Xiao [S1]; that all characters are made this way is a **guess**.

### 2.3 Timing: what the frame counts show

The community simulator gcsim stores frame counts for every playable character's normal attacks, counted from 60 frames-a-second video by its players (credits per character are in each `config.yml`). **reported** [S7]. I took typical (median) values over 111 characters, by weapon. **verified** (my calculation [M1])

| Weapon (characters) | Hit 1 lands | Hit 1 back to idle | Last hit lands | Last hit back to idle | Frames after the last hit | Hit 1 to hit 2 |
|---|---|---|---|---|---|---|
| Sword (24) | 12.5 (11-15) | 27 (23-33) | 26 (21-31) | 66 (60-70) | 39 (34-44) | 19 |
| Polearm (22) | 12 (11-14) | 27.5 (24-31) | 27 (22-34) | 64 (58-70) | 35.5 (26-40) | 18.5 |
| Catalyst (26) | 13 (11-17) | 30 (27-34) | 33.5 (31-38) | 67 (62-77) | 36 (28-42) | 20 |
| Bow (20) | 14 (13-16) | 26 (24-31) | 30 (21-38) | 67 (59-73) | 37 (33-49) | 20 |
| Claymore (19) | **24** (23-26) | 40 (32-47) | **41** (35-48) | **93** (82-101) | **48** (38-52) | 31 |

Brackets are the middle half of the characters. "Hit 1 to hit 2" is the earliest frame the second attack can start, over the characters where it was counted (5 to 23 per weapon).

- **A chain has 4 hits** (3 to 6). Per character, the last hit lands **2.0 times** later than the first, and rests **2.6 times** longer after landing. **verified** [M1]
- **A claymore takes about twice as long as a sword** before its first hit (24 against 12.5 frames), and its last hit rests longest. The narrow spread inside each weapon (sword 11-15) suggests a shared timing standard per weapon. **verified** for the numbers; the shared standard is a **guess**.
- **Skills:** hit at 21 frames (15-32), back to idle at 46 (39-53), over 51 characters. **verified** [M1]
- **Every normal attack can be cut off at its hit mark** by a dash, jump, skill, ultimate or character swap, which is how the simulator models it. **verified** in the code [S7]; "most normal attacks can be animation cancelled at any time" **reported** [S8]. So the long recovery is a decoration that plays only when the player does nothing.
- **Other actions:** a dash is 20 frames, a jump 30, and an animation starts about 2 frames after the button press. **reported** [S8]
- Many timers and animations depend on the frame rate the game runs at. **reported** [S8]

Compare Star Rail, a turn-based game from the same company: its battle basic attacks hold still for about 22 frames and land about 40 frames in, against Genshin's 12.5. **verified** (A03's measurement of our own clips). A real-time game cuts the wind-up to the bone; a turn-based one can let it breathe. Copy Genshin's **ratios**, not its wind-up lengths.

### 2.4 Hit stop: a slow-down, not a freeze

- At a hit, the **character's animation drops to 1 % speed** (sometimes 5 %) for a set time, "while the enemies and environment continue moving". **reported** [S8], [S9]
- Each hit has three numbers in the game data: how long (`hitHaltTime`), the speed during it (`hitHaltTimeScale`) and whether it gets longer against a tough target. **reported** [S9]. In gcsim's data the speed is 0.01 for 331 of 348 hits with these numbers, 0.05 for 11 and 0.03 for 6. **verified** [M1]
- **Against a target whose poise is unbroken, 0.06 s is added.** Frames = round up ((time + 0.06) × 60). Keqing's first hit: 6 frames against an unbroken target, 2 against a broken one, checked frame by frame on video by gcsim's writers. **reported** [S9]. A Chinese study found the same rule. **reported** [S10]
- Typical hit stop by weapon, normal attacks **before** that 0.06 s: **verified** [M1] from gcsim data

| Weapon | Normal attack hits | Typical | Range | Skills |
|---|---|---|---|---|
| Sword | 110 | 0.03 s (2 frames) | 0.01-0.12 s | 0.09 s (6 frames) |
| Polearm | 78 | 0.03 s (2 frames) | 0.01-0.10 s | 0.06 s (4 frames) |
| Catalyst | 13 | 0.03 s (2 frames) | 0.01-0.12 s | too few |
| Bow | 7 | 0.06 s (4 frames) | 0.03-0.12 s | too few |
| Claymore | 66 | **0.10 s (6 frames)** | 0.06-0.15 s | 0.09 s (6 frames) |

- **The last hit of a chain stops longest.** Of 49 characters with hit-stop values on at least three hits, 41 give the last hit a longer stop than the first, 6 the same and 2 a shorter one; typical values are 0.03 s for the first hit and 0.09 s for the last. **verified** [M1] from gcsim data
- So Genshin's hit stop is **light** (2 to 6 frames, plus 4 against tough enemies) and scales with weapon weight. Our game uses 6 to 20 frames (A03 F6), which suits a turn-based game where nobody needs to act during it. **guess** for the reason.

### 2.5 Hit reactions

Every fighter has a hidden poise bar. When it is empty, the next hit staggers them at a level set by the attack. **reported** [S11]

| Level | Reaction name | Push sideways / up (game units) |
|---|---|---|
| 0 | Mute (nothing plays) | |
| 1 | Shake | 0 / 0 |
| 2 | Light | 200 / 0 |
| 3 | Heavy | 200 / 0 |
| 4 | Heavy, pushed further | 800 / 0 |
| 5-9 | Air (knocked up) | 480-1200 / 600-900 |

A new hit during a stagger can replace it with another level. **reported** [S11]. No frame counts for the reactions were found.

So Genshin has **four kinds of reaction** (shake, light, heavy, airborne) plus "no reaction" for tough fighters. That matches the hit, stagger and knock-back clips our game needs (C03).

### 2.6 How the models are built

Our project holds three Genshin models (Raiden Shogun and the boss La Signora, both with Genshin texture names such as `Avatar_Lady_Pole_Shougun_...`, and the non-playable Alice). I read their skeletons and face shapes. **verified** (measured [M2]; these are the owner's rips, so true of these three files only)

| What | Raiden Shogun | La Signora | Alice |
|---|---|---|---|
| Bones that move the skin | 128 | 140 | 172 |
| Standard 3ds Max Biped bones (`Bip001 ...`) | 53 | 53 | 53 |
| Extra bones, named with `+` | 75 | 87 | 15 |
| Extra bones, named `Bone_...` | 0 | 0 | 104 |
| Face blend shapes | 47 | 47 | 49 |

- **The body is a 3ds Max Biped**, with all five fingers in three parts. The extra `+` bones are: **twist bones** (`+UpperArmTwist`, `+ForearmArmTwist`, `+PelvisTwist`), **cloth and hair chains** (`+HemB`, `+SkirtS`, `+SleeveB`, `+HairB`, `+BowknotF`, `+AmiceS` ...), `+Breast`, two **eye bones** per eye and two **tooth bones** (upper and lower jaw). **verified** [M2]
- **The face moves with blend shapes, not bones.** The same names appear on all three: 15 brow shapes (`Brow_Angry_L`, `Brow_Shy_R`, `Brow_Trouble_L` ...), 17 mouth shapes (`Mouth_A01`, `Mouth_Open01`, `Mouth_Smile01`, `Mouth_Angry01`, `Mouth_Doya01` (smug), `Mouth_Pero01` (tongue out) ...) and 15 eye shapes (`Eye_WinkA_L`, `Eye_Jito` (flat stare), `Eye_Hostility`, `Eye_Tired`, `Eye_Lowereyelid` ...). **verified** [M2]. A community rigging tool drives exactly these names. **reported** [S13]
- **Star Rail is built differently.** Mydei's rig has 296 bones with other names (`Hip_L`, `Knee_L`, `..._JNT`), and Welt's face moves with **73 face bones and no blend shapes**. **verified** ([M2], `docs/pipeline/face-expressions.md`). So our `FacePlayer`, made for bones, cannot drive a Genshin face as it is.
- **Five body types.** gcsim's character list, generated from game data, files every playable character under one of five: Girl 50, Boy 30, Lady 23, Male 16, Loli (small child) 11 (travellers counted per element). **reported** [S7]. The texture names put body type and weapon first (`Avatar_Lady_Pole_...`). That characters of one body type share walking, running and climbing clips while their attacks are their own is a **guess**; I found no source for it.
- That the animators work in 3ds Max is a **guess** from the Biped skeleton. Star Rail's different names suggest a different tool.
- **Bone scaling** (stretching limbs) on playable characters: no source found. The boss controllers in F3 include joint-proportion control. **reported** [S4]

### 2.7 Faces, hands, camera, frame rate

- **Faces:** the shapes above allow winks, a flat stare, hostility, tiredness, smug and angry mouths. Which ones play in combat was not found.
- **Hands:** the Biped has 15 bones per hand. How hand poses are set was not found.
- **Camera:** normal attacks and skills use the player's free camera; only ultimates cut to authored shots (see `docs/research/results/11-camera-direction-turn-based.md`). **guess**, as in that report. No source on camera cheats in ordinary moves was found.
- **Frame rate:** players count frames at 60 a second and the animations look smooth. No source says whether any move uses held frames. **guess**: they are smooth.
- **Smears and afterimages:** none documented. Speed is sold with particle effects in the attacks (Xiao's teal particles) **reported** (Wikipedia citing a GameGrape article [S15]) and, for Xiao, with ribbons and cloth that trail the motion [S1].

### 2.8 Corrections to what our files say

| Where | Says | What is true | Mark |
|---|---|---|---|
| `first-pass/anime-games.md`, A01, A02, `first-pass/jank-and-fixes.md` | No developer source on how Genshin animates | The animation team described its method for Xiao (mocap, then hand-fixed bones and ribbons) and Yun Jin (opera poses as the chain's opening and ending) | verified [S1], reported [S2] |
| `docs/research/results/07-cloth-hair-and-physics-bones.md` | No first-party source on Genshin's cloth and hair | For Xiao's combat moves, cloth was simulated many times, the best run picked and its keys refined by hand. How cloth works while playing is still unknown | verified [S1] |
| `tools/anim/bonemaps/bip001.json` | Maps 21 bones | Genshin rigs also carry twist bones (`+UpperArmTwist L A01`, `A02` ...). Leave them out of the map and let them follow; keying them could fight the skinning | verified that they exist [M2]; guess for the advice |
| A03, F6 | Genshin hit stop about 2 to 4 frames (sword), 5 to 7 (claymore) | Right for the base value. Add 4 frames against a tough (unbroken) target, and note it is a slow-down to 1 %, not a freeze | reported [S9] |

## 3. Rules table

"Our recipe" means the JSON recipe format in `docs/pipeline/authoring-animations.md`. "Lint" is `python3 tools/anim/lint_recipe.py <recipe.json> --moment <moment>`. Real-time Genshin numbers are given where they exist; the column says when a number is our adaptation.

| Rule (an instruction) | Numbers (frames at 60 fps, degrees, metres) | Which moves | How to check it (script or eye) | Source | Mark |
|---|---|---|---|---|---|
| Treat the moveset as one performance: an opening pose, the moves, a closing pose | Closing pose held 24-36 frames before going home (A03 heavy hold 28) | Basic, light, heavy | Eye: pause on the first and last held frames; each should read as a pose of *this* character | F2 [S2], A03 | reported for the idea; guess for the numbers |
| Make the last attack of a set land about twice as late as the first | Contact frame of the heavy or finisher = 1.7-2.1 × the basic's (Genshin chains: 2.0) | Basic vs heavy, finisher | Script: compare the contact frames of the two recipes | F5 table [M1] | verified for Genshin; guess for our use |
| Let the last attack rest much longer than the first | Frames after contact: finisher = 2.5-3 × the basic's (Genshin: 2.6) | Basic vs finisher | Script: clip length minus contact frame, compared | [M1] | verified for Genshin; guess for our use |
| Give heavy weapons a longer wind-up than light ones | Greatsword first hit ≈ 2 × a sword's (Genshin: 24 vs 12.5) | All attacks with a two-handed heavy weapon | Script: contact frame per weapon class | [M1] | verified for Genshin; guess for our use |
| Give heavy weapons a longer hit stop | Greatsword ≈ 3 × sword (Genshin: 0.10 vs 0.03 s). In our `feedback.tres` units (30ths): use the heavy value for greatsword basics | Basic attacks by weapon class | Read the move's feedback value | 2.4 [M1] | verified for Genshin; guess for our use |
| Give the last hit of a set the longest hit stop | About 3 × the first hit's (Genshin typical 0.03 s first, 0.09 s last; 41 of 49 characters) | Multi-hit moves, basic vs finisher | Read the feedback value per hit | 2.4 [M1] | verified for Genshin; guess for our use |
| Optional: slow the attacker to 1 % instead of stopping them during hit stop | Time scale 0.01 on the attacker; target keeps reacting | All hits | Script: the attacker's animation speed during the stop is above 0 | [S8], [S9] | reported for Genshin; guess that it looks better here |
| Add a little hit stop when the target does not stagger | +4 frames (0.06 s) when the target ignores the hit | Hits on bosses or armoured enemies | Read the feedback rule | [S9], [S10] | reported |
| Pick a hit reaction from four levels by the attack's strength | None, shake (no step), light (small push), heavy (bigger push, 4 × the light one), airborne | All hit reactions | Eye: a basic never knocks into the air; only big hits do | 2.5 [S11] | reported for the levels; guess for the mapping |
| Break real physics when it shows who the character is | A light, agile character lands from a flip with no knee bend (hips drop ≤ 2 cm); a heavy one sinks 5-10 cm over 4-6 frames | Landings, flips, jumps | Script: hips height after the landing key | F1 [S1] | verified for the idea; guess for the numbers |
| Leave a skill or heavy with a short slide back and a slow turn, to look at ease | Slide 10-15 cm over about 12 frames (`out`), hold, then a 36-46-frame turn home (`inout`), head leading by 6 frames | Skills, heavies, finishers | Script: hip slide speed ≤ ⅓ of the strike's top speed (section 5 measured ¼) | F1 [S1], [M3] | verified for the idea; tested in lint; guess for the look |
| Drive the spin of a weapon from the arms and waist, not the weapon | Arms swing first, waist follows, the weapon comes out last: start hips and chest 1-2 frames before the arm | Spins and sweeps with spears or long weapons | Script: order of hips, chest, arm (A03 "Order" column) | F2 [S2], A03 | reported for Genshin; tested in A03 |
| Decide per character who leads: the weapon or the person | Weapon leads: big arcs that follow the weapon's weight. Person leads: the body moves first and the weapon trails | Whole moveset | Eye: does the weapon tip or the hips start each strike? | 2.2 F4 [S3] | reported (writer's analysis) |
| Give each character one idle action that tells something about them | One story beat, played now and then over the breathing loop; it never moves the feet off their spots | Idle | Eye: can you name the character from the idle alone? | F1 [S1], F2 [S2] | verified / reported for the idea; trigger timing not found |
| Keep the attack readable from one frozen frame | The contact and closing poses alone should show the character | Basic, light, heavy | Eye: picture strip at those two frames | [S3] | reported |
| Hand-fix the cloth on hero moments; leave physics for the rest | On the contact and closing poses the skirt and hair trail the motion and keep the outline clear | Attacks with long cloth or hair | Eye: picture strip; nothing hides the hands or weapon at contact | F1 [S1] | verified for the method; guess for our use |
| On a Genshin model, drive the face through blend shapes | Use `Eye_*`, `Brow_*`, `Mouth_*` shapes, 0-1 | Faces on Genshin models | Script: list the model's morph targets; expect 47 names | 2.6 [M2] | verified that they exist |
| On a Genshin model, leave the twist bones to follow | Do not key `+UpperArmTwist`, `+ForearmArmTwist`, `+PelvisTwist` | Every clip on a Genshin rig | Script: no recipe channel or bonemap entry names them | 2.6 [M2] | guess |
| Share reactions per body type, keep attacks per character | Hit, stagger, defeat shared within a body profile; three attacks unique | Moveset planning | Read the moveset plan | 2.6 [S7] | guess |
| Keep the frames after contact skippable | Nothing important may happen after contact + hit stop + 20 frames; the next actor may start then | Basic attacks | Eye: cut the clip there; does anything get lost? | 2.3 [S7] | guess for our use |

## 4. Symptoms table

| What looks wrong | Likely cause | Fix |
|---|---|---|
| All characters feel the same | Same timings and generic poses; no personal opening or closing pose | Give each a closing pose and one idle action of its own (section 3) |
| The heavy feels like a longer basic | Its contact frame is only a little later and its rest is the same length | Contact about 2 × later, rest about 2.6 × longer than the basic |
| A greatsword looks as light as a sword | Same wind-up and hit stop for both | Double the wind-up; triple the hit stop |
| A light, agile character looks heavy on landing | The landing has a realistic knee bend and hip drop | Cut the absorb to almost nothing (Xiao) |
| A strong character looks floaty on landing | No absorb at all | Sink 5-10 cm over 4-6 frames |
| The end of a skill looks stiff | The pose snaps or walks straight back to idle | A short slide back, a held pose, then a slow turn with the head first |
| Cloth hides the weapon at contact | Raw physics left as it came out | Pose the cloth by hand on the contact and closing poses |
| A spear spin looks like the weapon drags the body | The weapon is keyed first | Lead with arms and waist; the weapon follows |
| The hit stop looks like a pause button | The whole scene freezes for long | Slow only the attacker to 1 %; keep the target's reaction going |
| A boss ignores hits and the hit feels weak | No reaction and no extra stop | Add 4 frames of hit stop when the target does not stagger |
| A Genshin model's face never changes | `FacePlayer` drives bones; the face uses blend shapes | Drive `Eye_*`, `Brow_*`, `Mouth_*` blend shapes instead |
| The forearm skin collapses when the wrist turns | Twist bones keyed or locked by the retarget | Leave twist bones out of the bone map |

## 5. Worked examples

### 5.1 A Genshin sword chain, frame by frame (Keqing)

From gcsim's frame counts. **reported** [S7]. "Next" is the earliest frame the next attack may start.

| Hit | Hit lands | Next hit may start | Back to idle | Hit stop |
|---|---|---|---|---|
| 1 | 10 | 15 | 19 | 0.03 s |
| 2 | 10 | 16 | 24 | 0.03 s |
| 3 | 14 | 27 | 36 | 0.06 s |
| 4 (two hits) | 11 and 21 | 31 | 58 | none, then 0.03 s |
| 5 (last) | 22 | | **66** | |

What it shows: the first two hits are quick and nearly the same; the third adds a little time; the fourth splits into two; the last lands latest and rests **44 frames**, more than twice any other. Skill (first press): hit at 25, back to idle at 37.

### 5.2 A closing-pose heavy for our game (tested)

This is A03's heavy slash (same poses, same strike) with three changes taken from Xiao and Yun Jin: after the follow-through the hips **slide back 12 cm** and turn 6° further, the closing pose is **held** with a slight drift, and the turn home is **slow**, with the head leading by 6 frames.

| Key pose | What the body does | Ease | Frame |
|---|---|---|---|
| Stand | Relaxed stance | | 0 |
| Wind-up | Right arm up and back, hips turned 22° away and 9 cm back | `out` | 26 (hips and feet 24, back 25) |
| Wait | Same pose, creeping a little further | `inout` | 40 (hips 38, back 39) |
| **Contact** | Arm across the front, hips turned forward and 20 cm ahead; the game adds hit stop here | `in` | **45** (hips 43, back 44) |
| Follow-through | Arm past the body; hips turn 14° more | `out` | 54 |
| **Slide** | Hips slide 12 cm back and turn to 26°; front foot drags back 10 cm; arms keep the pose | `out` | 66 |
| **Closing pose** | Held; back and head drift 0.6° | `inout` | 66-90 |
| Home | Standing; head arrives at 124, arms at 132-134 | `inout` | 130 |
| End | Still | | 136 |
| *Clip length* | | | *2.27 s; with 12 frames of hit stop 2.47 s, inside the heavy budget of 160 frames* |

**Tested** [M3]: lint gives 0 FAIL and 0 WARN for the heavy moment, the same as A03's version. Measured from the recipe's own curves (the lint script's maths, not a built model): the hips move 0.105 recipe metres (scaled to the model's size) in the fastest frame of the strike but at most **0.028** a frame in the slide, a quarter as fast, so the slide reads as an after-move, not a second attack; the right upper arm turns 51.5° in its fastest strike frame and 0° in the slide; the arms are still and the head drifts 0.04° a frame during the hold. It was **not** built on a model or looked at, because Godot is not installed here.

Save as `pipeline/<id>/recipes/B02ClosingPose.json` (or in `tools/anim/recipes/`):

```json
{
 "name":"B02ClosingPose",
 "length":2.2667,
 "loop":false,
 "hold_end":false,
 "interp":"eased",
 "side":"right",
 "base":"stance_relaxed",
 "keys":{
  "Hips_pos":[[0.4,-0.02,-0.06,-0.08,"out"],[0.6333,-0.02,-0.07,-0.09,"inout"],[0.7167,0,-0.11,0.12,"in"],[0.9,0.02,-0.14,0.15,"out"],[1.1,0.02,-0.12,0.03,"out"],[1.5,0.02,-0.115,0.03,"inout"],[2.1667,0,-0.012,0,"inout"]],
  "Hips":[[0.4,0,-22,0,"out"],[0.6333,0,-22,0,"inout"],[0.7167,4,6,0,"in"],[0.9,5,20,0,"out"],[1.1,5,26,0,"out"],[1.5,5,26,0,"inout"],[2.1667,0,0,0,"inout"]],
  "Spine":[[0.4167,-2.1,-9.1,0.0,"out"],[0.65,-2.4,-10.5,0.0,"inout"],[0.7333,3.5,4.2,0.0,"in"],[0.9,4.9,10.5,0.0,"out"],[1.1,5.5,10.5,0.0,"out"],[1.5,6.1,10.5,0.0,"inout"],[2.1667,2,0,0,"inout"]],
  "Chest":[[0.4167,-2.1,-9.1,0.0,"out"],[0.65,-2.4,-10.5,0.0,"inout"],[0.7333,3.5,4.2,0.0,"in"],[0.9,4.9,10.5,0.0,"out"],[1.1,5.5,10.5,0.0,"out"],[1.5,6.1,10.5,0.0,"inout"],[2.1667,1,0,0,"inout"]],
  "UpperChest":[[0.4167,-1.8,-7.8,0.0,"out"],[0.65,-2.1,-9.0,0.0,"inout"],[0.7333,3.0,3.6,0.0,"in"],[0.9,4.2,9.0,0.0,"out"],[1.1,4.2,9.0,0.0,"out"],[1.5,4.2,9.0,0.0,"inout"],[2.1667,0,0,0,"inout"]],
  "Neck":[[0.4333,0.0,22.0,0.0,"out"],[0.6667,0.0,25.0,0.0,"inout"],[0.75,-2.0,-8.0,0.0,"in"],[0.9,0.0,-22.0,0.0,"out"],[1.1,0.0,-22.0,0.0,"out"],[1.5,0.6,-22.0,0.0,"inout"],[2.0667,-2,0,0,"inout"]],
  "Head":[[0.4333,0.0,22.0,0.0,"out"],[0.6667,0.0,25.0,0.0,"inout"],[0.75,-2.0,-8.0,0.0,"in"],[0.9,0.0,-22.0,0.0,"out"],[1.1,0.6,-22.0,0.0,"out"],[1.5,1.2,-22.0,0.0,"inout"],[2.0667,-1,0,0,"inout"]],
  "L_UpperArm":[[0.4333,-42,0,-48,"out"],[0.6667,-42,0,-48,"inout"],[0.75,5,0,-44,"in"],[0.9,18,0,-40,"out"],[1.1,18,0,-40,"out"],[1.5,18,0,-40,"inout"],[2.2,-4,0,-54,"inout"]],
  "L_LowerArm":[[0.4333,-38,0,0,"out"],[0.6667,-38,0,0,"inout"],[0.75,-32,0,0,"in"],[0.9,-32,0,0,"out"],[1.1,-32,0,0,"out"],[1.5,-32,0,0,"inout"],[2.2167,-16,0,0,"inout"]],
  "L_curl":[[0.4333,0.3,"out"],[0.6667,0.3,"inout"],[0.75,0.3,"in"],[0.9,0.3,"out"],[1.1,0.3,"out"],[1.5,0.3,"inout"],[2.1667,0.25,"inout"]],
  "L_FootPos":[[0.4,0.06,0,0.08,"out"],[0.6333,0.06,0,0.08,"inout"],[0.7167,0.1,0,0.2,"in"],[0.9,0.1,0,0.2,"out"],[1.1,0.1,0,0.1,"out"],[1.5,0.1,0,0.1,"inout"],[2.1667,0,0,0,"inout"]],
  "L_Foot":[[0.4,0,-5,0,"out"],[0.6333,0,-5,0,"inout"],[0.7167,0,0,0,"in"],[0.9,0,0,0,"out"],[1.1,0,0,0,"out"],[1.5,0,0,0,"inout"],[2.1667,0,0,0,"inout"]],
  "R_Shoulder":[[0.4333,0,0,-10,"out"],[0.6667,0,0,-10,"inout"],[0.75,0,14,0,"in"],[0.9,0,14,0,"out"],[1.1,0,14,0,"out"],[1.5,0,14,0,"inout"],[2.1667,0,0,5,"inout"]],
  "R_UpperArm":[[0.4333,-22,0,-70,"out"],[0.6667,-25,0,-74,"inout"],[0.75,-22,74,0,"in"],[0.9,34,108,0,"out"],[1.1,34,108,0,"out"],[1.5,34,108,0,"inout"],[2.2,-4,0,54,"inout"]],
  "R_LowerArm":[[0.4333,-65,0,0,"out"],[0.6667,-65,0,0,"inout"],[0.75,-6,0,0,"in"],[0.9,-14,0,0,"out"],[1.1,-14,0,0,"out"],[1.5,-14,0,0,"inout"],[2.2167,-16,0,0,"inout"]],
  "R_Hand":[[0.4333,-20,0,0,"out"],[0.6667,-20,0,0,"inout"],[0.75,0,0,45,"in"],[0.9,0,0,60,"out"],[1.1,0,0,60,"out"],[1.5,0,0,60,"inout"],[2.2333,0,0,0,"inout"]],
  "R_curl":[[0.4333,1.0,"out"],[0.6667,1.0,"inout"],[0.75,1.0,"in"],[0.9,1.0,"out"],[1.1,1.0,"out"],[1.5,1.0,"inout"],[2.1667,0.25,"inout"]],
  "R_FootPos":[[0.4,-0.04,0,-0.16,"out"],[0.6333,-0.04,0,-0.16,"inout"],[0.7167,-0.04,0,-0.14,"in"],[0.9,-0.04,0,-0.14,"out"],[1.1,-0.04,0,-0.14,"out"],[1.5,-0.04,0,-0.14,"inout"],[2.1667,0,0,0,"inout"]],
  "R_Foot":[[0.4,0,-30,0,"out"],[0.6333,0,-30,0,"inout"],[0.7167,0,-25,0,"in"],[0.9,0,-25,0,"out"],[1.1,0,-25,0,"out"],[1.5,0,-25,0,"inout"],[2.1667,0,0,0,"inout"]]
 }
}
```

**To add the same ending to another recipe:** keep its keys up to the follow-through. Add a key 12 frames later in the same pose, except `Hips_pos` moved 0.10-0.15 m back (z smaller) and `Hips` turned 5-6° further, and the front foot's `FootPos` z pulled back by half of that, all with `out`. Hold that pose for 24 frames with a 0.5-1° drift on `Spine`, `Chest`, `Neck` and `Head` (`inout`). Go home over 36-46 frames (`inout`), head 6 frames before the body, arms 2-4 frames after. Run lint, then look at the picture strip.

### 5.3 What a small model can copy, ranked by gain for the effort

| Rank | What | Effort | Gain | Mark |
|---|---|---|---|---|
| 1 | Closing pose with slide and slow turn (5.2) on every heavy and finisher | 3 keys per recipe | Every big move ends looking deliberate | tested in lint; guess for the look |
| 2 | Chain ratios: heavy contact ≈ 2 × basic, rest ≈ 2.6 × | Change times only | Heavy finally feels different from basic | verified for Genshin |
| 3 | Weapon class sets wind-up and hit stop (greatsword 2 × wind-up, 3 × stop) | A table lookup | Weapons feel their weight | verified for Genshin |
| 4 | Four hit-reaction levels chosen by attack strength | Pick one of 4 clips | Hits read as small or big | reported |
| 5 | One idle action per character | One extra recipe per character | Characters look alive and distinct | verified / reported idea |
| 6 | Face blend shapes on Genshin models (hostility at wind-up, angry mouth at contact) | Code change in `FacePlayer` | Faces stop looking frozen | verified that shapes exist; guess for the mapping |
| 7 | Hit stop as a 1 % slow-down of the attacker only | Code change in the battle view | Softer, less "paused" stops | reported for Genshin; guess here |
| 8 | Hand-posed cloth on contact and closing poses | Needs keyable cloth bones | Cleaner outlines | guess; costly for us |

## 6. What is unknown or disputed

- **What the brief asked and could not be found:** frame counts for an idle, a hit reaction and the return to idle beyond the totals in section 2.3. Genshin has no "return to place" like a turn-based game; its return is the recovery after the hit mark.
- **Inside a move:** how many frames each phase lasts *within* one attack (wind-up, strike, follow-through), whether any frames are held, whether smears exist, and exact key poses. No developer has published this. YouTube and other video could not be downloaded here (an earlier report found the proxy blocks it), so I could not count frames myself. The owner can count them from his own recordings with the script in `docs/research/results/12-ultimate-cinematics.md` section 1.7.
- **How much is motion capture.** Confirmed only for Xiao (2021). The Gaming lion-dance capture claim is not in the source Wikipedia cites. Yun Jin's account never mentions capture. Whether later characters use more or less capture is unknown.
- **Tools.** 3ds Max is inferred from the skeleton only. No job posting for Genshin animation could be read (the pages did not load). A HoYoverse posting for another game asks for hand-keying skill and prefers motion capture experience. **reported** [S17]
- **Idle actions:** when they trigger and how long they are was not found.
- **Shared clips per body type** is a guess (section 2.6).
- **Frame counts are community counts**, made from video at 60 frames a second, usually with about 20 ms network delay; KQM suggests adding about 10 frames for a human player. **reported** [S8]. Different counters may differ by a frame or two.
- **The 1 % slow-down** is read from game data by players, not from a developer. gcsim itself treats it as a full freeze because the difference is tiny. **reported** [S9]
- **The rest ratio and our pace budget pull apart.** Genshin's last hit rests 2.6 times longer than its first, but A03's tested basic already holds and returns for 54 frames after contact and its finisher for 98 (1.8 times), inside `docs/art/target.md`'s turn budget. Where the two disagree, keep A03's budget and lengthen the finisher's held pose before its return. **verified** for the numbers; **guess** for the choice.
- **Hit reaction lengths** in frames were not found.
- **Bone scaling on playable characters** was not found; only the boss controllers mention joint proportions.
- **Only three Genshin models were measured,** all from the owner's files. Other characters may have more or fewer extra bones; the face shape names are the same on all three.
- **The worked recipe was not built or watched.** Its numbers come from the lint script's maths on the recipe.
- **Not opened:** the official English Genshin news pages (they need scripts to show their text, so the Chinese copy on the official Bilibili account was read instead), Zhihu (blocked for automated reading, including a frame-by-frame skill analysis), the Internet Archive (blocked), GameGrape's 2023 design article (did not load), and the official making-of videos themselves (video not watchable here).

## 7. Sources

All opened on 2026-12-23 unless the line says otherwise. "verified" means the original page was read; "reported" means someone else collected or summarised it.

**Outside sources**

| Id | Source | Used for | Mark |
|---|---|---|---|
| S1 | Genshin Impact team, "开发者共研计划第四期——角色篇01丨护法夜叉·魈" (Developer Insight #4: Xiao), animation part by 小龙, official Bilibili article, edited 5 February 2021: https://www.bilibili.com/read/cv9657877/ . English page (did not show its text): https://genshin.hoyoverse.com/en/news/detail/103849 | F1, rules | verified |
| S2 | GameGrape (游戏葡萄), "原神团队自述：我们如何设计出这个火到出圈的角色？", transcript of the official video 《戏中人间——〈原神〉云堇创作的幕后》, 14 January 2022: https://www.sohu.com/a/516664617_204824 | F2 | reported |
| S3 | GameGrape, "从《原神》看米哈游的人设方法论", 4 August 2022: https://www.sohu.com/a/574282698_204824 | F2, F4 | reported (analysis quoting the animation team) |
| S4 | 游戏茶馆, "从1.1做到1.5,「若陀龙王」是《原神》设计能力的一次爆发", 20 July 2021: https://youxichaguan.com/archives/144483 | F3 | reported |
| S5 | Wikipedia, "Azhdaha (Genshin Impact)", citing the official video "The Birth of a Dragon", 15 July 2021: https://en.wikipedia.org/wiki/Azhdaha_(Genshin_Impact) , https://www.youtube.com/watch?v=fwOlW3ndDa8 (video not watched) | F3 | reported |
| S6 | 4Gamer, report on Haoyu Cai's GDC 2021 talk "Genshin Impact: Crafting an Anime Style Open World", 24 July 2021: https://www.4gamer.net/games/486/G048621/20210724002/ | F4 | reported |
| S7 | gcsim, commit `e86d15dd460a02491ad4d9305525c434d0763de4` (22 December 2026): `internal/characters/*/attack.go`, `skill.go`, `burst.go`, `config.yml`, `internal/frames/frames.go`, `ui/packages/ui/src/data/character.dm.json`: https://github.com/genshinsim/gcsim | 2.3-2.6, 5.1 | reported (community counts); my medians verified |
| S8 | KeqingMains Theorycrafting Library, "Frames": https://library.keqingmains.com/combat-mechanics/frames (page copy of 2026-12-22) | 2.3, 2.4, 6 | reported |
| S9 | gcsim documentation, "Hitlag": https://evilsim-docs.pages.dev/mechanics/hitlag | 2.4 | reported |
| S10 | mc-ctrl, "揭秘原神卡肉系统——原神卡肉系统的量化研究", Bilibili, 10 January 2023: https://www.bilibili.com/opus/749446925487439874 | 2.4 | reported |
| S11 | KeqingMains Theorycrafting Library, "Poise": https://library.keqingmains.com/combat-mechanics/poise | 2.5 | reported |
| S13 | michael-gh1 and others, Setup Wizard for Blender, commit `fb942ecc30d9ed3889f5afb0dfb3a23c13601a54` (10 August 2026), `setup_wizard/character_rig_setup/rig_script.py`: https://github.com/michael-gh1/Addons-And-Tools-For-Blender-miHoYo-Shaders | 2.6 | reported (community tool) |
| S14 | Wikipedia, "Gaming (Genshin Impact)": https://en.wikipedia.org/wiki/Gaming_(Genshin_Impact) ; its source, Jiefang Daily, 31 January 2024: https://m.jfdaily.com/wx/detail.do?id=711513 | F4 | disputed |
| S15 | Wikipedia, "Xiao (Genshin Impact)", citing S1 and a GameGrape article of 15 March 2023: https://en.wikipedia.org/wiki/Xiao_(Genshin_Impact) | 2.7 | reported |
| S16 | Game Rant, "Genshin Impact Behind the Scenes Video Shows Da Wei Motion Capture for Ayaka Dance", 18 January 2022: https://gamerant.com/genshin-impact-da-wei-motion-capture-ayaka-dance-video/ (page copy of 2026-12-04) | F4 | reported, unconfirmed |
| S17 | HoYoverse job posting "Gameplay Animator - Varsapura" (not Genshin): https://job-boards.greenhouse.io/hoyoverse/jobs/4988359007 | 6 | reported |

S12 is our own measurement (below). Also read, with nothing usable for this topic: the Developer Insight period 1 page (https://genshin.hoyoverse.com/en/news/detail/103673, no text shown), Famitsu's GDC 2021 report (https://www.famitsu.com/news/202107/23228135.html), an Apple App Store story on miHoYo (https://apps.apple.com/jp/story/id1527991813), Huxiu on Genshin's animated shorts (https://www.huxiu.com/article/4834522.html, 11 February 2026; it says character demos still use in-game footage for combat).

**This project's files** (commit `daf6986`, verified): `assets/characters/raiden_shogun/raiden_shogun.glb`, `assets/characters/lasignora/lasignora.glb`, `assets/characters/alice/alice.glb`, `assets/characters/mydei/mydei.glb`, `tools/anim/bonemaps/bip001.json`, `docs/pipeline/face-expressions.md`, `docs/pipeline/authoring-animations.md`, `tools/anim/lint_recipe.py`, `docs/assets.md`, `docs/research/animation/results/A03-timing-and-spacing.md`, `docs/research/results/07-cloth-hair-and-physics-bones.md`.

**Our own tests** (scripts and the recipe are in the shared project files under `research/B02-genshin-impact/`; nothing in the game was changed)

| Id | Test | Limits |
|---|---|---|
| M1 | Medians of gcsim's frame counts and hit-stop values per weapon, chain ratios per character, first against last hit stop (`gc_frames.py`, `gc_hitlag.py`, `gc_abil.py`, `gc_chain.py`) | Community counts; the hit-stop script reads only hits written in gcsim's usual layout (348 hits) |
| M2 | Bones and blend shapes read from the four `.glb` files (`glb_info.py`) | Three Genshin models, all from the owner's files |
| M3 | `B02ClosingPose` linted with `lint_recipe.py` for the heavy moment, and per-frame movement read from the same script's curves (`speeds.py`) | Not built on a model, not watched; Godot is not installed in the research machine |
