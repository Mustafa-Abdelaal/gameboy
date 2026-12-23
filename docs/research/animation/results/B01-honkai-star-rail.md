# B01: what makes Honkai: Star Rail's character animation feel the way it does, and how it is made

Research date: 2026-12-23. Every web page in the source list was opened on that date unless the list says otherwise. Every measurement was run on that date on the clips in this repository.

## 1. Read this first

1. **The answer:** Star Rail's ordinary battle moves are smooth 60-frames-a-second motion built from a few clear rules: the idle only breathes in the upper chest, every strike is a 3 to 9 frame spike that stops dead, the body then holds while hair and coat keep swinging, hit reactions are at full speed by frame 1 to 3, and clips are built to meet: each ends on the exact first pose of the next one, usually the idle. Bigger tricks (pose jumps, moving the whole body, a new lens) are kept for camera cuts in ultimates.
2. **How sure:** high for the numbers, because I measured them myself on 185 Star Rail clips from 9 models in this repository. Low for *how* the studio makes them (hand keyed or motion capture, which tools): HoYoverse has published almost nothing about body animation, so those parts are marked guess.
3. **Try this first:** make every clip of one character start and end on the exact idle pose (largest bone difference under 1°), and give its idle the breathing numbers in rule R3. Both are cheap, and Star Rail does both in most of its heroes' clips.

**How to read the marks**

- **verified**: I read the original source, or I measured it myself. My measurements are called M1 to M8 (section 2.2) and can be run again with the scripts in `B01-scripts/`.
- **reported**: somebody else says so. The project's own earlier measurements and notes are in this group when I did not repeat them.
- **guess**: my judgement. Test it before you trust it.

## 2. Findings

### 2.1 Words you need

| Word | Meaning |
|---|---|
| Frame | One picture. All counts here are at 60 frames per second, so 1 frame is 1/60 second. |
| Clip | One saved movement, such as one attack. |
| Bone | An invisible stick inside the model that moves part of it. The set of bones is the **skeleton**; the skeleton with its controls is the **rig**. |
| Main bones | The 20 bones this report measures for the body: hips, spine, chest, upper chest, neck, head, both shoulders, upper arms, forearms, hands, thighs, shins and feet. |
| Secondary bones | Bones for things that hang off the body: hair, coat tails, belts, skirts, ribbons. |
| Helper bone (twist bone) | An extra bone near a joint that takes part of a turn so the skin does not pinch, like twisting a towel at two points instead of one. Star Rail's are called `ElbowPart1`, `ShoulderPart1`, `HipPart1`. |
| Key pose | A pose somebody set at one time. The computer fills in the frames between. |
| Degrees per frame (°/frame) | How far a bone turns from one frame to the next. Fast strikes reach 30 to 70 per bone, sometimes more. A body that looks still is under about 0.3. |
| Strike | The fast part of an attack, from wind-up to contact. |
| Hard stop | A fast part that stops in 1 to 3 frames instead of slowing down gently. |
| Hold | Staying in a pose on purpose. A **frozen hold** does not move at all. A **moving hold** drifts very slowly (0.1 to 0.3°/frame) so the picture never looks paused. |
| Follow-through | Parts that keep moving after the main action has stopped, such as hair after a swing. |
| Idle | The stand-and-wait loop. Star Rail calls it `StandBy`. |
| Ready pose | The pose a hero takes when the player picks a move and before it is confirmed. Star Rail calls the clip `Skill01_Ready`, then loops `Skill01_Ready_Loop`. |
| Loop seam | The jump between the last and first frame of a looping clip. |
| Camera cut | A jump from one camera shot to the next, with no movement in between. |
| Field of view (FOV) | How wide the camera sees, in degrees. Small numbers are zoomed-in close-ups, big numbers are wide shots. |
| Motion capture (mocap) | Recording a real performer's movement. **Hand keyed** means a person posed it instead. |
| Mesh swap | Hiding one model part and showing another (for example a different hand shape). |
| Bone scaling | Making a bone longer, shorter or thicker for a few frames, used for stretched "smear" poses. |

**Star Rail clip names used below.** `StandBy` is the idle. `Skill01` is the basic attack. `Skill02` is the skill (the project's catalog calls Welt's `Skill02` its "light" attack). `Skill03` is the ultimate. `Hit_L` and `Hit_H` are light and heavy hit reactions. `State_Stun` is the weakness-break stagger, then `State_Stun_Loop` and `State_Stun_Recover`. `Die`, `Revive`, `TeamStandBy`. `Maze*` clips belong to the exploration map, not to battle. Enemies have hit reactions for each side: `Hit_HF`, `Hit_HB`, `Hit_HL`, `Hit_HR` (front, back, left, right) (**verified**, clip lists in M1).

### 2.2 What I measured, and how far to trust it

The project already holds Star Rail battle clips, imported at 60 samples a second into `assets/characters/<id>/<id>_imported.res`. I wrote a small reader for Godot's binary resource format and measured every clip directly (scripts in `B01-scripts/`). Nine models: Welt, Archer, Saber, Mydei, Phainon, Gilgamesh (heroes) and three enemies (Flame Reaver and two small minions). 185 clips in all.

| Test | What it measures |
|---|---|
| M1 | Every clip's length, bones and track types. |
| M2 | Idle: how much each body part moves, the loop seam, and which secondary bones move (`b01_tables.py`, table T1). |
| M3 | Strikes: for the fastest arm or leg, how many frames it takes to rise from a quarter of top speed to the top, and to fall back (T2). |
| M4 | Start and end poses compared with the idle's first frame (T3). |
| M5 | Hit, stagger, defeat and revive: speed on the first frames, last moving frame, still frames at the end (T4). |
| M6 | Frozen frames (every main bone under 0.02°/frame) and one-frame jumps of the whole body (T5). |
| M7 | Frame-by-frame breakdown of Welt's basic attack, skill and heavy hit (`keyposes.py` and section 5). |
| M8 | Bone lists of the six heroes, and the export tool's source code. |

**Limits of these copies (verified, read in `pipeline/<id>/clips.json` and `tools/anim/import_clip.gd`):**

- For bones that exist on both sides, the importer copies turns as they are. It keeps the hips' position but not the top bone `Main`, so travel that Star Rail stores on `Main` is not in our copies.
- Many clips were cut by 0.05 to 0.08 seconds at the start (`trim`), and some had their sideways travel removed (`in-place`, `no-root-motion`). That changes start poses and travel. Welt's clips are the least changed (only the back coat chain `ClothBack` left out), so Welt is the main worked example.
- Archer, Saber, Mydei and Phainon had most hair and skirt chains left out at import, because the project re-simulates them. Secondary-bone numbers are only complete for Welt.
- The import keeps turns and the hips' position only for the main body, so any bone scaling on main bones would be lost. See 2.6.
- My first noise check found that my angle formula had a floor of 0.08°/frame from rounding. I replaced it with an exact one (floor under 0.0001°) and re-ran every table. All numbers below are from the fixed version.

### 2.3 What the makers have said

Almost nothing about body animation. I searched in English, Chinese and Japanese: developer talks, interviews, job posts and credits.

- **GDC 2025, lead game designer Chengnan An.** Two reports of the talk agree: models went from 10,000 to 20,000 polygons in Honkai Impact 3rd to about 40,000 in Star Rail, with more than 10,000 for the face alone, "to show richer feeling"; battle animations are planned with "film-like storyboards" and designed "like one scene of a film" (a storyboard for an attack was shown); skills are cut into small pieces to keep a fast, action-game-like pace (**verified**, 4Gamer report [S1]; **reported**, QQ News report [S2]; the talk itself is behind the GDC Vault [S3]).
- **Interview with Chengnan An, Anime News Network, 2025.** Team members who know swordsmanship advise on sword characters, and the team "consult[s] them on how to create the right postures" (**verified**, [S6]).
- **4Gamer interview, 2023, written answers from HoYoverse.** They keep improving "character motion design" and work so each character's expressions match their personality. No word on motion capture or method (**verified**, [S4]).
- **Making of the 2D animated shorts.** These are hand-drawn anime made with an outside studio; for dance scenes they filmed professional dancers from several cameras as reference, "because animators are not dancers". This is about the shorts, not the game's 3D battle moves (**verified**, [S5]).
- **Team size.** The producer said most HoYoverse games are made by teams of 400 to 500 people (**verified**, [S9]).
- **Not found:** any talk or article on how battle moves are animated, whether motion capture is used, frame counts, rig tools or hit stop. Job posts on Zhihu and the official site could not be read here (robots block, or the page needs a script). The credits page on GameFAQs failed to load. **This is the main gap of this report.**

### 2.4 What the game's own clips show

#### 2.4.1 The idle: breathing in the upper chest, nothing else

Table T1 (**verified**, M2):

| Hero | Loop length | Upper chest | Chest | Head | Upper arm | Fastest main bone | Loop seam | Hips up and down |
|---|---|---|---|---|---|---|---|---|
| Welt | 101 frames | 1.5° | 0.8° | 1.1° | 1.1° | 0.15°/frame | 0.0° | 0.15 cm |
| Archer | 141 | 1.3° | 0.9° | 1.3° | 2.1° | 0.13 | 0.0 | 0.0 |
| Saber | 120 | 2.9° | 2.0° | 1.0° | 2.5° | 0.16 | 0.0 | 0.0 |
| Mydei | 141 | 1.0° | 0.9° | 1.0° | 3.1° | 0.15 | 0.0 | 0.0 |
| Phainon | 120 | 2.8° | 2.0° | 1.4° | 2.4° | 0.10 | 0.0 | 0.02 |
| Gilgamesh | 120 | 1.2° | 0.4° | 0.8° | 0.7° | 0.13 | 0.0 | 0.10 |

What this means:

- The idle is a slow breath, not a sway. The upper chest turns 1 to 3 degrees, the head and arms follow by about as much, and the hips and feet are locked.
- The loop is perfect: the last frame equals the first.
- The fingers do not move in any hero's idle (0 of 24 to 30 finger bones move more than 10°).
- Hair and coat: in Welt's idle, 53 of his 56 secondary bones move more than 5°. In Gilgamesh's (0 of 54) and Phainon's (0 of 28) they do not move at all. So a swaying coat in the idle is a per-character choice, not a rule (**verified**, M2).
- The stagger loop (`State_Stun_Loop`) is the same idea but heavier: upper chest 2.4 to 12°, head 1.7 to 7.9°, hips up and down 0.5 to 1.6 cm (**verified**, M2 on 6 heroes).

#### 2.4.2 The flow of one action, clip by clip

Star Rail does not ask one clip to do everything. One basic attack is a chain (**verified**, M1 and M4):

1. `StandBy` (idle loop).
2. `Skill01_Ready` (80 to 201 frames) when the player picks the basic attack: the hero raises the weapon. It ends on the first pose of `Skill01_Ready_Loop`, a still breathing loop (difference 0° for Archer, Saber, Mydei and Phainon).
3. `Skill01`, the attack itself. For Phainon it starts 2° from the ready loop, for Welt 13°, for Saber 32° (Saber's clip was trimmed by 3 frames). For Archer and Mydei the start differs by 86 to 139°, so either their trims hide the joint or the game blends there (**guess**).
4. The attack ends on the idle pose: largest bone difference 0° (Archer), 1° (Gilgamesh), 5° (Phainon), 7° (Mydei). Welt ends 38° away and Saber 29° away. Saber ends *every* clip 20° from its imported idle, so its idle copy itself probably differs (**guess**).
5. Some skills hand over to a separate return clip with an exact match: Saber's `Skill02` ends on the first frame of `Skill02_End` (0°), and Phainon's `Skill01toSkill02` on `Skill02_Ready_Loop` (0°).

Hit reactions, revive and stun recovery end exactly on the idle pose for Archer, Mydei, Phainon and Gilgamesh (0° to 1°), and within 7 to 16° for Welt (**verified**, M4).

**Why this matters:** pops at clip changes are the first fault the project's A01 report ranks. Star Rail avoids them by building the clips to meet, not by long blends.

#### 2.4.3 The strike: a spike that stops dead

Table T2 (**verified**, M3). "Rise" is frames from a quarter of top speed to the top, "fall" is frames from the top back to a quarter, for the fastest three-bone chain (upper arm, forearm, hand, or the same for a leg).

| Hero | Basic attack: length, rise, fall | Skill: length, rise, fall |
|---|---|---|
| Welt | 150 frames, 3, 2 | 206 frames, 6, 2 |
| Archer | 173, 1, 4 | 269, 2, 1 |
| Saber | 163, 1, 2 | 225, 4, 1 |
| Mydei | 117, 2, 3 | 201, 5, 12 |
| Phainon | 135, 3, 2 | 231, 1, 1 |
| Gilgamesh | 131, 3, 6 | 198, 3, 12 |

What this means:

- The fast part of a basic attack climbs to full speed in 1 to 3 frames and is back under a quarter of it 2 to 6 frames later. The whole visible "whoosh" is 3 to 9 frames out of a 2 to 3 second clip. The project's first pass found the same from hand speed: a median burst of 8 frames for basic attacks [S22, reported].
- There is no long, soft slow-down after contact. Welt's striking arm goes 72 → 39 → 3°/frame in two frames.
- The slow part is **before** the strike. Welt waits 13 frames (frames 47 to 60) in an almost still pose while the arm creeps from 1 to 10°/frame, then fires. During that wait the fingers move 8 to 9°/frame: he re-grips the cane (**verified**, M7).
- The two skills with slower falls (Mydei's and Gilgamesh's, 12 frames) are big whole-body moves (a kick, a long gesture), not a single swing.

#### 2.4.4 After the strike: the body holds, the hair keeps going

In Welt's basic attack (**verified**, M7):

- Hair and coat peak on the same frame as the arm (frame 62), not later. Hair then slows from 26 to 8°/frame by frame 68 and to 4°/frame by frame 73.
- The body is under 1°/frame from frame 73 for 24 frames, while the hair and coat are still at 3 to 8°/frame.
- So the "life" after the hit comes from the secondary bones, while the body holds the strike pose.

How common this is: after the strike, the body holds (every main bone under 1°/frame) for 24 frames in Welt's and Saber's basic attacks, 13 in Archer's, 39 in Gilgamesh's, and only 1 to 4 in Mydei's and Phainon's, who move straight on (**verified**, M3). Secondary bones are still moving at the start of that hold in Welt (7.5°/frame), Archer (6.6) and Mydei (4.0) (**verified**; the others had their hair left out at import).

#### 2.4.5 Holds are moving holds, not frozen frames

- In ordinary moves (idle, basic attack, skill, hits, defeat), the body is almost never truly frozen: 0 to 4 frozen frames per clip, mostly 0 (**verified**, M6).
- Instead there are moving holds under 0.3°/frame. In basic attacks the longest such stretch is 0 to 29 frames, in skills 4 to 114 frames (**verified**, M6 table in `rows.json` output of `aggregate.py`).
- Frozen stretches do exist in ultimates (Welt 151 frames, Saber 206, Mydei 114 in their full ultimates) and in a few special clips. They line up with the times the camera is elsewhere, so they are probably "the body waits off screen" (**guess**, from the camera tracks in 2.5).
- This is the opposite of the held drawings used by Guilty Gear and Zenless Zone Zero cinematics: Star Rail's ordinary moves are smooth, every frame different, at 60 samples a second.

#### 2.4.6 Hit reactions: no warning, full speed on frame 1

Table T4 (**verified**, M5, on 6 heroes):

| Clip | Length | Peak body speed on frame | Last moving frame | Still frames at the end |
|---|---|---|---|---|
| Light hit (`Hit_L`) | 62 to 98 | 1 to 3 | 53 to 90 | 3 to 42 |
| Heavy hit (`Hit_H`) | 122 to 137 | 1 to 3 | 95 to 129 | 8 to 27 |
| Stagger start (`State_Stun`) | 99 to 110 | 1 to 2 | 53 to 77 | 30 to 57 |
| Defeat (`Die`) | 86 to 120 | 1 to 2 (Mydei and Phainon: about 60) | 83 to 89 | 3 to 36 |
| Revive | 90 | 5 to 31 | 56 to 74 | 16 to 34 |

- The stagger start has the biggest first frame of any clip: 200 to 775°/frame summed over 20 bones on frame 1. It is close to a one-frame jump into the hurt pose (part of this may come from the 0.05 s trim).
- Welt's heavy hit pushes him 0.29 m back and 9 cm down by frame 12, settles by frame 27, walks back to his spot from frame 48 to 93, and is still for the last 27 frames (**verified**, M7; Welt kept his root travel).
- Revive and getting up build slowly: peak at frame 5 to 31.

#### 2.4.7 Hands, faces and extra bones

- **Skeleton size.** The heroes have 194 to 300 bones: 30 finger bones, 73 to 74 face bones, roughly 16 to 65 hair bones and 44 to 104 cloth, belt, skirt and ribbon bones (sorted by name, so the split is rough), 6 to 14 helper bones, plus extras such as glasses, collars, shoelaces, earrings and knee armour (**verified**, M8).
- **Fingers** are animated in every attack (20 to 30 of 30 finger bones move more than 10°) and still in every idle (**verified**, M2).
- **Helper bones** turn with the limb: Welt's `ElbowPart1_R` turns up to 39° in his basic attack and 65° in his defeat (**verified**, M1). Whether they are driven by a rule or keyed by hand cannot be told from the data.
- **Faces** are not animated in the body clips: all face bones stay still there. Star Rail ships the face as a separate set of clips (`Emo_<Name>_00_*`), which move the face bones. Welt's model has no blend shapes, and the face clips also carry 17 material curves for the face shader. The game has no open-mouth face clip for Welt (**reported**, `docs/pipeline/face-expressions.md` [R7]).
- **The rig tool.** The body bones are named `Root_M`, `Spine1_M`, `Chest_M`, `Scapula_L`, `Shoulder_L`, `Elbow_L`, `Wrist_L`, `Hip_L`, `Knee_L`, `Ankle_L`, `Toes_L`, `PinkyFinger1_L`, and the helper bones `ShoulderPart1_L`, `ElbowPart1_L`, `HipPart1_L` (**verified**, M8). This is exactly the naming of AdvancedSkeleton, a free rigging tool for Maya: its code builds twist bones as `<joint>Part<number>_<side>` and uses `Root_M`, `Chest_M`, `Scapula`, `Wrist` with `_M`, `_L`, `_R` endings (**verified**, read in a public copy of its code [S13]). So Star Rail's body rigs were very likely built with AdvancedSkeleton in Maya, and animated in Maya (**guess**, strong evidence for the rig, none for the animation tool).

### 2.5 Camera cheats (in ultimates and some skills)

Ultimates belong to the separate cinematic skill, but the brief asks about camera cheats, and the project already holds the data. Three cheats are visible:

1. **The body changes pose on the cut.** One-frame whole-body jumps happen almost only in ultimates and special moves, and they fall exactly on camera cuts: Saber's full ultimate jumps at frame 63 (cut at 63), Archer's at 122 and 288 (cuts at 53, 122 and 288) (**verified**, M6 against the cut lists in `content/presentation/camera/tracks/*.tres` [R5]).
2. **The whole body is moved or hidden for a shot.** In Archer's ultimate the top bone moves the body 38.6 m down at the cut on frame 122 (out of sight) and 17.5 m back at the cut on frame 288, then slides it 8 m further over frames 416 to 421 (**verified**, read in the camera track; how the project found it: `tools/anim/hsr_camera_bake.py` [R4], **reported**).
3. **A new lens per shot.** Field of view jumps between shots and zooms inside them: Archer 9.8° to 51°, Saber 12° to 77°, Mydei 15° to 69° (vertical, as the project's tool computes it from a 24 mm sensor) (**reported**, values read in [R5]).

Also from the game's own files, decoded by the project [R6] (**reported**, I read the decoded lists):

- Archer's **skill** (not only the ultimate) has its own 7.7 s camera clip on a timeline.
- Ultimate timelines drive, besides the camera, character lights (`LightControlTrack`, `EffectLightControlTrack`, `SceneLightControlTrack`), radial blur, speed lines, vignette, chromatic aberration, depth of field, colour grading, lens distortion, camera shakes (0.13 to 0.98 s long) and environment changes. None of the decoded clips changes playback speed.
- An outside effects artist who studied two ultimates by eye saw an inverted black-and-white flash before the explosion, a camera pull-back with radial blur, a short still close-up on Bronya's boots, and hair and cloth that "sway strongly once, then settle" at the end of a pan (**guess**, the artist's own observations [S10][S11]). Correction to the project's first pass: the Bronya study is about her ultimate, not her skill.

### 2.6 Methods: what is known, what is not

| Question | Answer | Mark |
|---|---|---|
| Hand keyed or motion capture? | No source says. The data cannot tell either: the game stores clips compressed as one value per bone per sample, so keyed and captured motion look the same [R9]. The hard stops and per-character poses in 2.4 look hand-polished, but captured motion can be edited to look like that. | unknown; the "polished" impression is a **guess** |
| Frame rate of the clips | Our copies hold 60 different poses per second, and frames do not come in identical pairs (which they would if the game stored 30 and our tools filled in the middle). So the game very likely stores 60. | **verified** that our copies have 60; the game's own rate is a **guess**, checkable with `m_SampleRate` |
| Held frames (anime style) | Not in ordinary moves. See 2.4.5. | **verified** |
| Smears (stretched shapes) | None found in the body turns: the biggest one-frame jumps are at camera cuts. Bone scaling could not be checked (next row). | **verified** for turns |
| Bone scaling | Not in our copies, because the importer drops scale on main bones. Only one enemy, Flame Reaver, has scale tracks, on 3 extra bones (**verified**, M1); the project's first pass saw its weapon shrink to 0.11, a way to hide it (**reported**, [S22]). The export tool AnimeStudio does read scale for Star Rail clips: its decoder writes 10 values per bone when a clip has scale, and its YAML writer saves scale curves. This corrects the note in research 01b that scale decoding was switched off. | **verified** (code read [S12]); whether hero clips use scale is unknown |
| Mesh swaps | None seen. Our converter drops the curve types a swap would use (object on/off, model references), so this is unknown. | unknown |
| Extra bones | Yes: hair, coat, belt and skirt chains, helper bones, accessories (2.4.7). The chains are keyed inside each battle clip. | **verified** |
| Camera cheats | Yes, in ultimates: pose jumps and body moves on cuts, lens per shot, per-shot lights (2.5). | **verified** / **reported** |
| Faces | Separate face clips moving 73 face bones, plus face-shader curves (2.4.7). | **reported** |
| Hands | Fingers keyed in every attack, still in idles (2.4.7). | **verified** |
| Hit stop (both fighters freeze on impact) | Not in the clips. No source says whether the game adds it. | unknown |

### 2.7 What a one-person project can copy, ranked by gain for the effort

For models exported from Star Rail, the best move is still to use their own clips, which already follow these rules. The ranking below is for the free and bought models and for recipes. My ranking (**guess**, reasoned from the findings and from the project's A01 fault ranking):

| Rank | Copy this | Gain | Effort |
|---|---|---|---|
| 1 | Every clip starts from and ends on the exact idle or ready pose (R1, R2) | Removes pops on every turn | Very low: copy the idle's first-frame values into the first and last key |
| 2 | Idle as a slow upper-chest breath, hips and feet locked, perfect loop (R3) | The idle is on screen longest | Low: 3 keys per body part |
| 3 | Strike as a 3 to 6 frame spike with a hard stop, slow part before it (R5, R6) | The moment the player waits for | Low: key timing only |
| 4 | Hit reactions at full speed on frame 1, ending on idle (R8) | Makes hits read instantly | Low |
| 5 | Hair and coat on spring bones, so they keep swinging while the body holds (R7) | Life without extra keys | Medium: one-time setup per model; Godot 4.8 has `SpringBoneSimulator3D` |
| 6 | Moving holds instead of frozen ones (R10) | No "paused" look | Very low |
| 7 | Fingers: re-grip during the wait, curl on the strike, still in idle (R4) | Hands stop looking like mittens | Low with the recipe's finger curl |
| 8 | A separate face layer: blink plus 4 to 6 expressions (R14) | Faces are big on this camera | Medium; the project already has Welt's |
| 9 | Pose jumps and body moves only on camera cuts (R12) | Only for cinematics | Belongs to the cinematic skill |
| Skip | Bone-scaling smears, motion capture | No evidence Star Rail's ordinary moves use smears; mocap is costly | High |

## 3. Rules table

Numbers are frames at 60 per second unless the column says degrees or metres. "Script" checks name a table of `B01-scripts/b01_tables.py`.

| # | Rule | Numbers | Which moves | How to check | Source | Mark |
|---|---|---|---|---|---|---|
| R1 | End every clip on the exact first pose of the clip that follows (usually the idle). | Largest bone difference 0° to 7° in Star Rail; aim under 1° | Attacks, skills or their return clip, hits, revive, stagger recover | Script T3, or compare last and first keys | M4 | verified (4 of 6 heroes fully) |
| R2 | When the player picks a move, play a short "raise the weapon" clip, then a still breathing loop; start the attack from that pose. | Ready clip 80 to 201; ready loop 100 to 120, upper chest 1.6 to 2.3° | Basic attack, skill | Eye; script T3 for the start pose | M1, M4 | verified for 3 heroes |
| R3 | Idle: breathe with the upper chest; let chest, head and arms follow; lock hips and feet; loop perfectly. | Loop 100 to 141; upper chest 1 to 3°, chest 0.4 to 2°, head 0.8 to 1.4°, upper arm 0.7 to 3.1°; hips height under 0.2 cm; every main bone under 0.16°/frame; seam 0° | Idle, team idle | Script T1 (per-bone turn; A10 measures the whole chain, see section 6) | M2 | verified |
| R4 | Keep the fingers still in the idle; move them in attacks, re-gripping during the wait before the strike. | Idle: no finger over 10°. Attacks: 20 to 30 of 30 finger bones move. Welt re-grips at 8 to 9°/frame over 7 frames before his strike | Idle, attacks | Script `measure.py` (fingers_moving) | M1, M7 | verified |
| R5 | Make the strike a spike: full speed within 1 to 3 frames, back under a quarter of it within 2 to 4 (6 at most). Do not ease out slowly after contact. | Basic attacks: rise 1 to 3, fall 2 to 6; skills: rise 1 to 6, fall 1 to 12 (big whole-body moves) | Basic attack, skill | Script T2 | M3 | verified |
| R6 | Put the slow part before the strike: a near-still "loaded" wait that speeds up into the hit. | Welt: 13 frames, arm 1 → 10°/frame, then 40 → 72 | Basic attack | Script `keyposes.py` | M7 | verified for Welt; the project's first pass found wind-ups of 8 to 64 [S22] |
| R7 | After contact, hold the body and let hair and cloth carry the motion: they peak on the strike frame, then slow down over about 10 frames. | Body under 1°/frame for 13 to 39 frames in 4 of 6 heroes (Welt 24; Mydei and Phainon move straight on); Welt's hair 26 → 8 → 4°/frame at +0, +6, +11 frames | Basic attack, skill | Script `keyposes.py`; eye | M3, M7 | verified for Welt; partly for Archer and Mydei |
| R8 | Hit reactions have no wind-up: top speed on frame 1 to 3, then settle and walk back to the idle pose. | Light hit 62 to 98 long, moving until 53 to 90; heavy hit 122 to 137, moving until 95 to 129; 3 to 42 still frames at the end | Light and heavy hit | Script T4 | M5 | verified |
| R9 | Stagger start: snap into the hurt pose on frame 1, then settle and loop a heavy breath. | Frame 1 body speed 200 to 775°/frame (sum of 20 bones); loop: upper chest 2.4 to 12°, hips 0.5 to 1.6 cm | Stagger start, stagger loop | Script T4, T1 style | M2, M5 | verified (trim caveat) |
| R10 | Never freeze the whole body in an ordinary move; hold with a slow drift instead. | 0 to 4 frozen frames per clip; drift 0.1 to 0.3°/frame | All ordinary moves | Script T5 | M6 | verified |
| R11 | Build getting-up moves slowly. | Revive peaks at frame 5 to 31, ends 16 to 34 frames before the clip end | Revive, stagger recover | Script T4 | M5 | verified |
| R12 | Change pose, move the body or change the lens only on a camera cut. | Pose jumps exactly on cut frames; body moved 17.5 to 38.6 m; FOV 10° to 77° | Ultimates and other cinematics only | Compare jump frames (T5) with the camera cut list | M6, R5 | verified / reported |
| R13 | Treat hair, coat and belt chains as part of the performance, even in the idle for long-coated characters. | Welt: 53 of 56 secondary bones move over 5° in idle; Gilgamesh and Phainon 0 | Idle (per character), all attacks | Script T1 | M2 | verified |
| R14 | Animate the face on its own layer, not inside the body clip. | 73 to 74 face bones, still in all body clips | All | Eye | M1, R7 | verified (still in body clips); reported (face clips) |
| R15 | Use the clip lengths Star Rail uses as a starting point. | Basic attack 117 to 173; skill 198 to 269; light hit 62 to 98; heavy hit 122 to 137; defeat 86 to 120; revive 90 | All | Clip length | M1 | verified |
| R16 | A ranged or short-range hero may step in and back inside the basic attack. | Welt: hips 0.45 m forward by frame 55, back by frame 150 | Basic attack | Hips position track | M7 | verified for Welt only |

## 4. Symptoms table

| What looks wrong | Likely cause | Fix |
|---|---|---|
| A pop when an attack or hit ends | The last frame is not the idle's first frame | R1: copy the idle's first pose into the last key, or add a short return clip that starts where the attack ends |
| A pop when the attack starts | The attack starts from the idle, but the character was in a different pose | R2: start from the ready pose, and play the ready clip when the move is picked |
| The idle looks like a statue | No breathing | R3: 1 to 3° on the upper chest, head and arms following, loop 100 to 140 frames |
| The idle looks restless or floaty | Hips bob, or everything sways | R3: hips height under 0.2 cm, every main bone under 0.16°/frame |
| The strike looks soft | Slow ease-out after contact | R5: from top speed to a quarter in 2 to 4 frames |
| The strike looks weak even though it is fast | No slow part before it | R6: a near-still wait of 8 to 15 frames that speeds up into the hit |
| After the hit the character looks like a paused video | Body and hair stop together | R7: keep hair and cloth moving (spring bones), body drifting 0.1 to 0.3°/frame |
| A hit reaction feels late | It has a wind-up or eases in | R8: top speed on frame 1 to 3 |
| Getting up looks robotic | The recovery is as fast as the fall | R11: let it build over 5 to 30 frames |
| Hands look like mittens in attacks | Fingers never move | R4: re-grip before the strike, curl on contact |
| Hands twitch in the idle | Fingers animated in the idle | R4: keep idle fingers still |
| Elbows or shoulders pinch when the arm turns | No twist helper bones | Use the rig's helper bones; for other models Godot 4.8's `BoneTwistDisperser3D` can spread a twist |
| A cut-in shows the body jump | Pose changed without a camera cut | R12: change pose only on a cut |
| The face is frozen in an angry battle | The face is part of the body clip | R14: a separate face layer with blinks |

## 5. Worked example: Welt's basic attack, frame by frame

Source: `Ani_Skill01` in `assets/characters/welt/welt_imported.res`, 150 frames (2.5 s), measured with `keyposes.py` (**verified**, M7). Welt keeps his hips' travel. Speeds are degrees per frame, summed over upper arm, forearm and hand for "arm".

| Pose or phase | Frames | What the body does | Numbers |
|---|---|---|---|
| Start | 0 | Idle-like stance with the cane | |
| Step in, first flourish | 0 to 33 | Walks forward; at frames 26 to 31 the head turns hard toward the target, the body follows | Hips 0 → 0.35 m forward; head 15.7°/frame at frame 28; head 92° from start at frame 33 |
| Cane twirl, two pulses | 34 to 46 | Two quick arm pulses while still stepping | Arm 33.6°/frame at frame 37, 27.6 at frame 43; hips reach 0.44 m |
| Loaded wait | 47 to 60 | Almost still; the arm creeps back; the fingers re-grip | Arm 1 → 10°/frame; fingers 8 to 9°/frame at frames 50 to 57 |
| **Strike** | 61 to 64 | Arm, head and body fire together; hair and coat fire on the same frame | Arm 40, 70, **72**, 39°/frame on frames 61 to 64; head 14.7; hair peak 25.8 at frame 62 |
| Hard stop | 65 | Arm stops dead | Arm 3°/frame |
| Hold with follow-through | 65 to 96 | Body holds the strike pose; hair and coat keep swinging and slow down | Body under 1°/frame from frame 73; hair 17.5 → 4°/frame from frame 65 to 73 |
| Return | 96 to 150 | Walks back to the starting spot | Hips 0.44 → 0 m; legs 6 to 12°/frame |
| End | 150 | Back in place | |

**The same timing as a recipe for another model** (**guess**: Star Rail's frames, with poses left to the recipe writer; the recipe system now takes an ease word per key, as A01 found):

1. Frame 0: copy the ready pose (or the idle) exactly.
2. Frames 0 to 33: step in. Turn the head toward the target first (keys at 24 and 33), the chest 2 frames later.
3. Frames 33 to 46: one flourish, or skip it for a plain attack. Key the extreme at 37 and 43.
4. Frame 47: the "loaded" pose. Key it again at frame 60 with the arm pulled back 5 to 10° more and the fingers tightened, ease `in` (slow start, fast end).
5. Frame 62: contact, ease `in`. Frame 64: the same pose with 2 to 4° more in the swing direction, ease `out`. Nothing slower.
6. Frames 64 to 96: hold. Key frame 96 with 1 to 2° of drift, ease `inout`.
7. Frames 96 to 150: return; the last key copies frame 0 exactly.
8. Hair and coat: the recipe cannot move them. Put them on spring bones so they swing after frame 62 on their own.
9. Check: `b01_tables.py` T2 on the built clip should show a rise of 1 to 3 and a fall of 2 to 4 frames; T3 should show 0° at the end.

**Welt's skill (`Ani_Skill02`, 206 frames), in short** (**verified**, M7): frames 0 to 9, a quick left-arm gesture (43°/frame at frame 6) with a small step; frames 15 to 30, right-arm pulses (up to 34°/frame); frames 33 to 51, a loaded wait while the fingers move 4 to 8°/frame; frames 54 to 64, the big burst of the whole body (legs 47, back 31 and head 29°/frame at frame 60, right arm 47 at frame 63; rise 6, fall 2 frames); frame 66, hard stop; frames 75 to 138, the body holds for about 60 frames under 1°/frame while the long coat keeps swinging at 7 to 21°/frame; frames 141 to 195, gestures back and a step back to the start; still to frame 206, ending exactly on the idle pose (0°).

**Welt's heavy hit, in short** (**verified**, M7): frames 1 to 3 at top speed (legs 82°/frame, hair 54°/frame); pushed 0.29 m back and 9 cm down by frame 12; settled by frame 27; walks back to his spot from frame 48 to 93; still from frame 95 to 122.

## 6. What is unknown or disputed

- **How the moves are made.** No developer source on hand keying, motion capture or the animation software. The rig naming points to AdvancedSkeleton in Maya (2.4.7), but that says nothing about whether the motion was captured.
- **Bone scaling and mesh swaps in hero clips.** Our copies cannot show them. The raw exports can. On the owner's machine, in the folder of a hero's exported `.anim` files: `grep -l "m_ScaleCurves:" *.anim | xargs grep -c "path:"` (scale curves per clip), `grep -h "m_SampleRate" *.anim | sort | uniq -c` (the game's real sample rate), and `grep -l "m_IsActive\|m_PPtrCurves: *$" *.anim` (on/off and model-swap curves). Research 01b lists the same checks.
- **Keyed or simulated secondary bones.** The hair and coat are inside the clips, but whether an artist keyed them or a simulation was saved into the clip is unknown, and so is whether the game adds live physics on top.
- **Camera cuts that do not line up.** Mydei's one-frame jump at frame 374 is 12 frames after a cut at 362, and Welt's jumps at frames 234 and 290 could not be checked, because the project's Welt camera track is short and has no cuts.
- **Hit stop and playback speed.** Not in the clips; no source.
- **Archer's and Mydei's attack starts** differ by 86 to 139° from their ready loops. Either the game blends there, or the trims in our import hide it.
- **Idle size, measured two ways.** A10 reports Star Rail heroes' chest under 1.0°. It measures the whole spine chain's turn in the world, on one axis at a time. My R3 numbers are each bone's own turn at its joint, which is what a recipe key sets: upper chest 1 to 3°, chest 0.4 to 2°. Both are true at once if the bones partly cancel each other (the upper chest breathes while the head stays nearly level). For a recipe, use the per-bone numbers here; to check a finished clip against A10, use A10's method.
- **Saber's 20° offset** at the end of every clip is probably a different idle copy, not a Star Rail rule.
- **Correction to the project's first pass:** the effects study cited for "Bronya's skill" is about her ultimate (S10).
- **Correction to research 01b:** AnimeStudio's Star Rail decoder at commit `76234e9` writes scale values and the YAML writer saves scale curves (S12). The note that scale decoding is commented out does not match this commit.
- **GDC 2025 talk:** I read two press reports, not the talk; the slides were not available.

## 7. Sources

All web pages opened on 2026-12-23. "Read" means I read the page itself, through a summarising tool, so check the original before quoting it word for word.

**The makers**

- **S1** 4Gamer, report on Chengnan An's GDC 2025 talk, Japanese. Read. https://www.4gamer.net/games/599/G059954/20250321048/
- **S2** QQ News, report on the same talk, Chinese. Read. https://news.qq.com/rain/a/20250324A09YYC00
- **S3** GDC Vault listing of the talk. Read; the talk itself is members only. https://gdcvault.com/play/1035480/-Honkai-Star-Rail-Reimagining
- **S4** 4Gamer interview with HoYoverse (written answers), 2023-12-26, Japanese. Read. https://www.4gamer.net/games/599/G059954/20231226029/
- **S5** Tencent News reprint of the official interview on the animated shorts, 2024, Chinese. Read. https://news.qq.com/rain/a/20240427A082D200
- **S6** Anime News Network, interview with Chengnan An, 2025-04-28. Read. https://www.animenewsnetwork.com/interview/2025-04-28/honkai-star-rail-lead-game-designer-chengnan-an-on-creating-an-immersive-world/.223853
- **S7** TechRadar, interview with Chengnan An. Read; nothing on animation or camera. https://www.techradar.com/gaming/how-honkai-star-rail-rejuvenated-turn-based-rpgs-with-the-feel-of-action-games
- **S8** Push Square, interview with Chengnan An. Read; nothing on animation. https://www.pushsquare.com/features/interview-inside-honkai-star-rail-ps5s-biggest-and-most-ambitious-live-service-rpg
- **S9** Sohu reprint of a Famitsu talk between the Star Rail producer and Falcom's president, Chinese. Read. https://www.sohu.com/a/662523579_204824

**Outside observers**

- **S10** Kurie's VFX Knowledge (a game effects artist in Japan), study of Bronya's ultimate, Zenn, Japanese. Read. https://zenn.dev/kurie/articles/930717cf688b86
- **S11** The same author, study of Archer's ultimate, 2025-08-15. Read. https://zenn.dev/kurie/articles/92d28d010313b5
- **S14** Fan analysis of the battle system, Bilibili, Chinese. Read; no presentation facts. https://www.bilibili.com/opus/788980226894856199

**Code**

- **S12** AnimeStudio, the tool the project uses to export Star Rail files, commit `76234e9f6f5a839504f41f9612719529fe2309a5` (2026-11-14). Read `AnimeStudio.ACL/AnimeStudio.ACL.SR/dllmain.cpp`, `AnimeStudio.Utility/ACL/ACLExtensions.cs`, `AnimeStudio.Utility/YAML/AnimationClipConverter.cs`, `AnimeStudio/Classes/AnimationClip.cs`. https://github.com/Escartem/AnimeStudio
- **S13** AdvancedSkeleton's `asProcedures.mel`, in a public 2015 copy inside the helga project (commit `80f44393`). Read lines 3572, 4538 and 5897 for the twist-bone and root naming. https://github.com/timmwagener/helga/blob/master/helga/maya/setup/scripts/AdvancedSkeleton/asProcedures.mel

**Searched with no useful result:** Star Rail animator job posts (Zhihu pages blocked to tools), the GameFAQs credits page (failed to load), searches for motion capture performers, ArtStation and Bilibili animator breakdowns, and an "animator ranks all combat animations" video (video only).

**This project**

- **R1** The imported clips: `assets/characters/{welt,archer,saber,mydei,phainon,gilgamesh,flame_reaver,aml_minion02,aml_minion03}/*_imported.res`, and the models `assets/characters/*/*.glb` for the bone lists.
- **R2** / **S22** `docs/research/animation/first-pass/our-clips-measured.md`: the project's earlier measurement of the same 185 clips by hand speed.
- **R3** `tools/anim/unity_anim_to_glb.py` and `tools/anim/import_clip.gd`: what the import keeps and drops.
- **R4** `tools/anim/hsr_camera_bake.py`: how camera clips, cuts and body moves were read.
- **R5** `content/presentation/camera/tracks/{archer,saber,mydei,welt}_ultimate.tres`: cuts, field of view and body moves.
- **R6** `docs/research/results/hsr-ult-timing/*_timeline_decoded.json`: decoded Star Rail timelines.
- **R7** `docs/pipeline/face-expressions.md` and `pipeline/welt/face_clips.json`: the face clips.
- **R8** `pipeline/<id>/clips.json`: trims and left-out bones per clip.
- **R9** `docs/research/results/01b-extract-models-and-animations-second-run.md`: why key density cannot tell keyed from captured motion.
- **R10** `docs/research/animation/first-pass/anime-games.md` and `results/A01-stiff-and-janky.md`: the earlier passes this report builds on.
- **Scripts** `docs/research/animation/results/B01-scripts/`: `godot_res.py` (reads Godot binary resources as data), `measure.py`, `keyposes.py`, `aggregate.py`, `b01_tables.py`. Run from the repository root, for example `python3 -I docs/research/animation/results/B01-scripts/b01_tables.py`.
