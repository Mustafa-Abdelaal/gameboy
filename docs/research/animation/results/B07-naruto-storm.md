# B07: what makes the character animation in Naruto Ultimate Ninja Storm and other CyberConnect2 games feel the way it does, and how it is made

Research date: 2026-12-23. Every web page in the source list was opened on that date. Every test was run on that date, on the clips and recipes in this repository.

## 1. Read this first

1. **The answer:** CyberConnect2 (CC2, the studio behind Naruto Ultimate Ninja Storm, JoJo All-Star Battle, Asura's Wrath, Dragon Ball Z Kakarot and Demon Slayer Hinokami Chronicles) hand-keys its fight moves and builds them **pose first**: the hit pose, then the pose before it, then the follow-through, and only last the timing between them. It copies the "timing and pauses" of Japanese TV anime: move only what must move, hold the rest. On top it breaks the 3D on purpose: limbs bend where there is no joint, a fist coming at the camera is scaled up, and a stretched shape trails a fast limb (its "anime blur").
2. **How sure:** high for the methods, because the studio's own talks (2008 to 2011), its staff blog and its hiring page say so. Low for exact frame counts: CC2 has published none, and I could not measure the game's own clips. All frame numbers below are from our own tests and are marked so.
3. **Try this first:** rebuild one basic attack in CC2's order (rule R1) with two pauses: hold the wind-up about 8 frames and the hit pose about 12 frames while hair and cloth keep moving (R3, R4). Section 5 has a ready recipe that passes our lint.

**How to read the marks**

- **verified**: I read the original source (the studio's own page, or a press report of the studio's own talk), or I measured it myself. My tests are called T1 to T3 (section 2.6). Their scripts and outputs are in the project's shared folder under `research/B07-naruto-storm/`.
- **reported**: somebody else says so: a person who sat in a talk and wrote notes, fans, forum posts, or people who took the game's files apart.
- **guess**: my judgement. Test it before you trust it.

## 2. Findings

### 2.1 Words you need

| Word | Meaning |
|---|---|
| Frame | One picture. All counts here are at 60 frames per second unless the line says 30, so 1 frame is 1/60 second. |
| Clip | One saved movement, such as one attack. |
| Bone | An invisible stick inside the model that moves part of it. The set of bones is the **skeleton**; the skeleton with its controls is the **rig**. |
| Key pose | A pose somebody set at one time. The computer fills in the frames between (these filled frames are the **in-betweens**). |
| Hand keyed | A person posed every key by hand. The opposite is **motion capture (mocap)**: recording a real performer. |
| Limited animation | The Japanese TV anime way: fewer drawings per second, each pose held for several frames, and only the parts that matter redrawn. Full animation draws every frame. |
| 間 (ma) | Japanese for "the pause" or "the timing gap": the held moment before or after an action that gives it weight. CC2 says this is the heart of anime. |
| Hold | Staying in a pose on purpose. A **frozen hold** does not move at all. A **moving hold** drifts very slowly. |
| Free bone | An extra bone added to the skeleton where a real body has no joint, so a limb can curve like rubber. |
| Bone scaling | Making a bone (and the skin on it) bigger or longer for a few frames. |
| Mesh swap | Hiding one part of the model and showing another, for example a hand-drawn mouth shape. |
| Anime blur | CC2's name for a stretched, same-colour shape that trails behind a fast limb, like the smeared drawings in anime. In this project the nearest tool is the weapon trail ribbon (`game/battle/weapon_trail.gd`). |
| Smear | A drawing in hand-drawn animation where a fast limb is stretched along its path for 1 to 3 frames. Anime blur is CC2's 3D version. |
| Hit pose | The pose at the moment the blow lands. **Pre-hit pose**: the wind-up before it. **Follow-through**: what the body does after the blow. |
| Perspective | Near things look bigger than far things. **Exaggerated perspective** makes near things even bigger than real. |
| Field of view (FOV) | How wide the camera sees, in degrees. Small numbers are close-ups. |
| Hand length | In our tests, the distance from the wrist bone to the tip of the middle finger. On the six Star Rail heroes in this repository it is 0.105 of the body height (median, T2). |
| Recipe | This project's small JSON file of key poses that the builder turns into a clip (`docs/pipeline/authoring-animations.md`). |

### 2.2 What CC2 aims for: anime timing, not smooth 3D

- CC2's president Hiroshi Matsuyama says the core of anime is its **movement and its pauses** (動きと間), and that the trick is "how to skilfully slack off while using CG" (CGを使いながらどううまくサボるか): move what should move, hold everything else (**verified**, S1, 2010).
- He says Japanese anime is "not full animation but limited, at 8 drawings a second" (フルではなく秒間8コマのリミテッド) (**verified**, S2, 2010). He does **not** say that the game itself is stepped at 8 a second. No source I found says how often the game shows a new pose.
- Because the look borrows anime rules, "in the end it has to be finished by hand" (最終的には手付けで仕上げなければいけない) (**verified**, S1). He calls this the most enjoyable part (**verified**, S1).
- Staff desks have three screens: the tool, the game running on a TV, and anime episodes playing all day "to absorb good 間" (**verified**, S1). The studio buys about 60 manga a month and 15 copies of each Naruto volume (**verified**, S1, S2; the counts differ a little between reports).
- The goal for Storm 2 was 神作画 ("god-tier drawing", the anime fans' word for the best-drawn episodes) (**verified**, S6, S7, 2011).
- A paused frame must still look like a good picture (**verified**, S1). The project's A01 and A05 reports already use this rule.

### 2.3 How the moves are made: poses first, by hand

- **The work order** (CC2's player-motion artist Nagisa Miyakawa, on Storm Generations, 2012): first a rough "motion storyboard" sketch, but not much time on it. Then four steps: **1. the hit pose, 2. the pre-hit pose, 3. the follow-through pose and its motion, 4. the motion into the hit**. She puts most care into poses 1 to 3, so that "from one pose alone you can tell what kind of character it is" (**verified**, S9).
- **Hand keyed, not captured.** CC2's own hiring page (a cinematic animator who joined in 2023) says nearly all motion at CC2 is hand keyed from scratch, worked as animatic, then rough blocking, then final blocking (**verified**, S10; this is about cutscenes, said as true of the studio). None of the Storm talks mentions motion capture at all (**verified**, S1 to S7). So battle moves are very likely hand keyed (**guess**, from both).
- **Tools and team, first Storm (2008):** 3ds Max with its Biped rig (**reported**, S3). Eight motion artists in a team of about 50 (**verified**, S4). Storm 2 took 23 months with up to about 80 people (**verified**, S7).
- **From the source drawings.** For JoJo All-Star Battle CC2 picked 7 to 15 manga panels for one basic action, and about 90% of Jonathan's attack moves copy panel poses (**verified**, S11, S12, S13, 2013). For Naruto, each character gets a concept sheet with four parts: combos (action), ninjutsu (play), the ultimate (flash) and awakening (character) (**verified**, S12).
- **Moves serve a feeling.** Asura's Wrath's battle motion artist built every move around anger, for example the upper body twisting too far from the swing of a punch (**verified**, S20, 2012).

### 2.4 Breaking the 3D on purpose

**Limbs that bend where there is no joint.**
- CC2 adds bones a human does not have so a kick can curve like a manga drawing (**verified**, S2). The first Storm used "free bones" that flex with speed, ignoring the joints (**verified**, S4, 2008).
- An attendee's notes from a 2009 CC2 seminar give the rig: 52 basic bones, 22 free bones, 67 face bones, and 30 to 80 extra bones for clothes and the like. Joints bend along an oval path that depends on speed, so a kick curves around an oval instead of only turning at the knee (**reported**, S3).
- Dragon Ball Z Kakarot's Goku has 338 bones (**verified**, S19, 2020), so later games kept large rigs.
- Our recipes cannot add bones. The nearest copy is a **whip**: the upper arm arrives a frame before the forearm straightens, so the arm looks curved for a frame (used in section 5, **guess** that it reads the same).

**Near parts made bigger than real.**
- "Things near the camera are drawn at proportions that could not really happen" to push perspective (**verified**, S1). For a punch at the viewer "we actually made the hand bigger", with scale animation, because CG only moves what it is told to (**verified**, S2). The seminar notes say the same with hands reaching toward the camera, and add that scale data is heavy but became affordable on the PS3 (**reported**, S3).
- Test T1 shows why: in our battle shots a fist moving 0.6 m toward the camera grows only 4 to 15% on screen. To make it 50% bigger, the hand bone must be scaled about 1.3 to 1.45 times (**verified**, T1). Recipes have no scale channel yet; imported clips can already carry scale tracks (`tools/anim/import_clip.gd`) (**verified**, read the code).

**Anime blur.**
- Storm 1: same-coloured triangles sit hidden at the ends of the limbs and are stretched to trail the limb. Physics moves them, and artists fix them by hand where physics gets it wrong (**verified**, S1, S2; "stretched by bones", **reported**, S3).
- Storm 2: a drawn after-image picture shown on one flat polygon for a moment; impossible after-images on purpose, such as a frozen copy at the start of a move, or stretched limbs (**verified**, S7). The lead artist says it is "barely visible in play, but it matters that it is there" (**verified**, S6).
- No source gives its length in frames. Test T2 gives a usable speed rule from our own Star Rail clips (section 2.6).

**Faces.**
- Face bones arranged in a way no human skull is, so a punched face can squash; three layers (brow up, nose to brow, chin to nose) (**verified** that the face uses non-human bones, S1, S2; the three layers are **reported**, S3).
- Eyes and mouths are not moved by physics: hand-drawn versions are swapped in (目元や口元は…実際に描き込んだものを切り替える) (**verified**, S1).
- For strong emotion Storm 2 lays a texture of rough ink lines over the face, placed along the way the character is moving (**verified**, S6, S7).
- A rig and face tool let artists pose any bone freely, save expressions to a list and mirror half a face (**verified**, S6, S7; the saved pose list also **reported**, S3).

**Camera and background (for the cinematic topics F02 and F03).**
- In fast action the background is spun on purpose so the move feels fast; in two-fighter scenes the camera circles them; missile paths wobble in real time ("Itano circus") (**verified**, S6, S7).
- Smoke and water are a few flat two-colour pictures, made to look right only from the planned camera angle (**verified**, S6).

### 2.5 Frame rate and how the clips are stored

- The console Storm games are reported to run at 30 frames a second, and the PC ports of Storm 3 and Revolution were locked at 30 (**reported**, S21, 2014). Digital Foundry found the PC version of Storm 4 capped at 30 at launch (**reported**, a forum quote of the article, S22, 2016); a later patch allowed 60 on PC (**reported**, S22 thread title; a 2025 player guide is written at 60, S23).
- People who took the game files apart store CC2 clip times in units of 1/100 of a frame and load the clips at 30 frames a second (**reported**, S24, S25). Every bone can carry position, rotation **and scale** tracks, which fits the scaled hands (**reported**, S24, S26). Some rotation and position formats are marked "no interp", meaning stepped keys that jump instead of blending (**reported**, S24). In JoJo All-Star Battle R each move entry has fields the modders call `frame_skip`, `no_frame_skip` and `enable_face_animation` (**reported**, S26; the names are the modders' guesses).
- So stepped (held) frames are possible in CC2's engine, but I found no source that says which moves use them (**guess** that some do).

### 2.6 Our own tests

| Test | What it measures | Result |
|---|---|---|
| T1 (`perspective.py`) | How much bigger a fist gets on screen when it moves 0.6 m toward the camera, at this project's battle shot distances (from `content/presentation/camera/`). Godot's FOV is the vertical angle. | Close punch shot (about 4.6 m, FOV 37.5): +15%. Attack tracking shot (5.9 m): +11%. Basic strike wide key (10.8 m): +6%. Overview camera (14.8 m): +4%. Scale needed for +50%: 1.30 to 1.44 times. A fist is 21 to 62 pixels tall on a 1080-line screen. The shot distances are my reading of `back`, `side` and `height`, so treat them as rough. |
| T2 (`blur_gate.py`) | How far hands and feet move in one frame, measured from the hips, in 6 Star Rail heroes' battle clips (Welt, Saber, Archer, Mydei, Phainon, Gilgamesh; 184 limb tracks). Question: if a blur showed whenever a hand or foot moved more than one hand length per frame, where would it show? | Basic attacks: 19 of 44 limbs pass the line, for a median of 6 frames. Skills: 16 of 44, 4 frames. Hits: 8 of 48, 2 frames. Stagger: 14 of 24, 1 frame. Defeat: 8 of 24, 1 frame. At 30 frames a second more limbs pass (28 of 44 in basic attacks), because each shown frame covers twice the distance. So the rule shows the blur only on the fast part of strikes, which matches "barely visible but there" (S6). |
| T3 (`eval_example.py`) | Rebuilds the section 5 recipe and the project's punch template with the A06 Python copy of the recipe maths, on Saber and on Welt. | Section 5 recipe: wind-up hold frames 12 to 19, strike frames 21 to 24, blur frames 21 to 23, hit-pose hold frames 25 to 36. Top hand speed 3.5 (Saber) and 3.8 (Welt) hand lengths per frame. The template punch: blur frames 24 to 25 and one long hold. `tools/anim/lint_recipe.py --moment basic`: 0 FAIL, 0 WARN. Nothing was built or looked at in Godot. |

### 2.7 Other CyberConnect2 games

- **JoJo's Bizarre Adventure: All-Star Battle (2013):** moves copied from manga panels, 7 to 15 panels per basic action, up to three a day of motion checks, and 3 to 3.5 times the motion count of a usual fighting game (**verified**, S11 to S13). The same "pose from the source drawing" idea as Naruto, pushed further.
- **Asura's Wrath (2012):** moves designed around one emotion (anger) (**verified**, S20).
- **Dragon Ball Z Kakarot (2020):** 338 bones on Goku, cel shading, outlines drawn after the picture is made (**verified**, S19). Nothing found on how its moves are animated.
- **Demon Slayer Hinokami Chronicles (2021):** I found an Unreal Fest 2022 talk on CC2's effects (S28) and many press articles, but **nothing on body animation**.

### 2.8 What a one-person project can copy, ranked by gain for the effort

1. **Pose first, in CC2's order** (hit pose, pre-hit pose, follow-through, then timing). Costs nothing but discipline, and it suits a small AI model, because it can check each pose alone before timing anything. Gain: high (**guess**); method **verified** (S9).
2. **Two pauses (間):** hold the wind-up and the hit pose, keep hair, cloth and effects moving. One recipe edit per move. Gain: high (**guess**); principle **verified** (S1); numbers from T3.
3. **Speed-gated limb blur:** put the existing weapon trail ribbon on a hand or foot and switch it on only while that limb moves more than one hand length per frame. Small code change. Gain: medium (**guess**); CC2 does it (**verified**, S1, S6, S7); the gate comes from T2.
4. **Bigger fist in close shots only:** scale the striking hand 1.3 to 1.45 times for the contact frames when the camera is within about 6 m. Needs a scale channel in recipes (tool work). Gain: medium in close shots, nearly nothing in the wide battle view (T1).
5. **Swapped eye and mouth shapes for big moments:** a few drawn shapes per character. Medium effort; overlaps topic D02.
6. **Background and camera motion for speed:** for the cinematic topics F02 and F03, not ordinary moves.
7. **Not worth it now:** extra free bones and oval joint paths (rig work on every model), physics-driven blur triangles, hand-drawn ink textures on faces.

## 3. Rules table

| # | Rule (an instruction) | Numbers (frames at 60 per second, degrees, metres) | Which moves | How to check it | Source | Mark |
|---|---|---|---|---|---|---|
| R1 | Write the hit pose first, then the pre-hit pose, then the follow-through pose. Set the timing between them last. | none | every attack and skill | eye: the hit pose alone must say who the character is and what the move does | S9 | verified (method) |
| R2 | Check each key pose as a still picture from the battle camera: it must look like a good drawing when paused. | none | every move | eye: one still per key pose (`tools/anim/sheet.sh`) | S1; A05 | verified |
| R3 | Hold the pre-hit pose before the strike: body still, hair and cloth still swinging. | 6 to 8 frames | basic attacks, skills | script: still frames before the strike (T3 prints them) | 間 principle S1; numbers T3 | guess (numbers) |
| R4 | Hold the hit pose right after contact, then let the follow-through move. | 8 to 12 frames (a hit-stop, if the engine adds one, comes on top) | basic attacks, skills | script: still frames after the peak | S1; T3 | guess (numbers) |
| R5 | Make the strike itself very short, with almost no in-between poses. | 3 to 4 frames from the end of the wind-up hold to the hit pose | basic attacks, skills | script: frames above a quarter of top speed (`lint_recipe.py` "burst") | anime limited timing S1, S2; Star Rail strikes 3 to 9 frames (B01) | guess |
| R6 | Move only what must move. In a hold, leave every main body part still and let only secondary parts (hair, coat, effects) move. | body under 0.05° per frame during a hold | holds in every move | script: chest turn per frame (T3) | S1 | verified (principle), guess (number) |
| R7 | Show a limb blur only while a hand or foot moves more than one hand length in one frame, measured from the hips. | 1 hand length = 0.105 of body height; expect 2 to 6 frames per strike | basic attacks, skills; not hits | script: T2 / T3 rule on the built clip | CC2 uses blur S1, S6, S7; gate T2 | guess (gate) |
| R8 | Keep the blur faint and short; it should be "barely seen". | stays on only the gated frames | same as R7 | eye: play at full speed; if you notice it as an object, it is too strong | S6 | verified (aim), guess (how) |
| R9 | When a fist or foot comes at a close camera, scale that hand or foot up for the contact frames, then back. | 1.3 to 1.45 times, camera within about 6 m; skip in the wide battle view | punches, kicks, thrusts toward the camera | script: T1 for the shot; eye: the fist must look bigger but not broken | S1, S2, S3; T1 | verified (method), guess (numbers) |
| R10 | Fake a curved limb with a whip: let the upper arm (or thigh) reach its strike angle one frame before the forearm (or shin) straightens. | 1 frame lead | strikes | eye; T3 shows the frames | CC2 bends limbs S2, S3, S4; the whip is our stand-in | guess |
| R11 | For a strong emotion, swap the eyes and mouth to a drawn shape instead of moving face bones a little. | none found | hit reactions, skills, entrances | eye | S1 | verified (method) |
| R12 | Build each move around one feeling or one source picture of the character, and name it before posing. | none | every move | eye: say the feeling in one word; does the hit pose show it? | S9, S11, S20 | verified (method) |

## 4. Symptoms table

| What looks wrong | Likely cause | Fix |
|---|---|---|
| The attack looks smooth but weak, like a 3D demo | No pauses; every part moves all the time | Add the wind-up hold and the hit hold (R3, R4); keep the body still in them (R6) |
| You cannot tell who the character is from the hit frame | The hit pose was not designed on its own | Redo the hit pose first (R1), check it as a still (R2) |
| The strike looks slow and floaty | Too many in-betweens on the strike | Cut the strike to 3 or 4 frames (R5) |
| A hold looks like the game froze | Everything stops, hair and cloth too | Let secondary parts and effects keep moving (R6); shorten the hold |
| The blur shows the whole time and looks like a ribbon stuck to the arm | Gate too low or no gate | Use the one-hand-length gate (R7); fade it fast (R8) |
| A punch at the camera does not feel close | Real perspective adds only 4 to 15% at our distances (T1) | Scale the fist for the contact frames in close shots (R9) |
| The scaled fist looks like a balloon | Scale too large or held too long | Stay under 1.45 times and only on the contact frames; skip it in wide shots |
| The arm looks stiff, like a rod | Upper arm and forearm arrive together | Add the one-frame whip lead (R10) |
| A big hit reaction face looks dead | Face moved only a little by bones | Swap to a drawn eye and mouth shape (R11) |

## 5. Worked example: a Storm-style straight punch, frame by frame

This is **our** move, written to CC2's order and timing ideas. It is not taken from the game; no frame-by-frame data of a real Storm move was available (section 6). The poses are copied from the project's punch template (`.claude/skills/animate-moves/templates/punch.json`), so the angles are already tested. Only the order, the pauses and the timing change.

**Step order (R1):** first the hit pose (frame 24), then the pre-hit pose (frame 12), then the follow-through (frame 48), and last the timing between them.

| Frame | Time (s) | Key pose | What happens | Mark |
|---|---|---|---|---|
| 0 | 0.00 | stance | standing, from the relaxed stance | - |
| 12 | 0.20 | pre-hit pose | hips turned back 24°, fist pulled to the shoulder, head turned to the target; eased out (slows into the pose) | guess |
| 12 to 20 | 0.20 to 0.333 | hold (間) | body frozen 8 frames; hair and cloth keep moving | guess |
| 23 | 0.383 | whip key | upper arm already at its strike angle, forearm still bent 60° | guess |
| 24 | 0.40 | hit pose | hips turned forward 18°, arm straight, rear foot turned; arrives with "snap" | guess |
| 24 to 36 | 0.40 to 0.60 | hold | hit pose frozen 12 frames (a hit-stop, if added, comes on top) | guess |
| 48 | 0.80 | follow-through | hips turn on to 23°, head follows; eased out | guess |
| 84 | 1.40 | stance | back to the stance | - |

What T3 measured on the built motion (Saber; Welt gives the same frames, top speed 3.8): wind-up hold frames 12 to 19, strike frames 21 to 24, top hand speed 3.5 hand lengths per frame at frame 21, blur frames 21 to 23 under rule R7, hit hold frames 25 to 36. `lint_recipe.py --moment basic` gives 0 FAIL, 0 WARN. If the camera is a close punch shot (about 4.6 m), R9 would scale the right hand 1.3 times from frame 22 to frame 30; recipes cannot do this yet.

```json
{"name": "B07_StormPunch", "length": 1.4, "loop": false, "hold_end": false, "interp": "eased", "side": "right", "base": "stance_relaxed", "keys": {
    "Hips_pos": [[0.2, -0.01, -0.08, -0.06, "out"], [0.333, -0.01, -0.08, -0.06, "inout"], [0.4, 0, -0.1, 0.14, "snap"], [0.6, 0, -0.1, 0.14, "inout"], [0.8, 0, -0.11, 0.17, "out"]],
    "Hips": [[0.2, 0, -24, 0, "out"], [0.333, 0, -24, 0, "inout"], [0.4, 4, 18, 0, "snap"], [0.6, 4, 18, 0, "inout"], [0.8, 4, 23, 0, "out"]],
    "Spine": [[0.2, 1.4, -7.7, 0, "out"], [0.333, 1.4, -7.7, 0, "inout"], [0.4, 4.2, 8.4, 0, "snap"], [0.6, 4.2, 8.4, 0, "inout"], [0.8, 4.9, 10.5, 0, "out"]],
    "Chest": [[0.2, 1.4, -7.7, 0, "out"], [0.333, 1.4, -7.7, 0, "inout"], [0.4, 4.2, 8.4, 0, "snap"], [0.6, 4.2, 8.4, 0, "inout"], [0.8, 4.9, 10.5, 0, "out"]],
    "UpperChest": [[0.2, 1.2, -6.6, 0, "out"], [0.333, 1.2, -6.6, 0, "inout"], [0.4, 3.6, 7.2, 0, "snap"], [0.6, 3.6, 7.2, 0, "inout"], [0.8, 4.2, 9.0, 0, "out"]],
    "Neck": [[0.2, 3, 20, 0, "out"], [0.333, 3, 20, 0, "inout"], [0.4, -2, -20, 0, "snap"], [0.6, -2, -20, 0, "inout"], [0.8, -2, -26, 0, "out"]],
    "Head": [[0.2, 3, 20, 0, "out"], [0.333, 3, 20, 0, "inout"], [0.4, -2, -20, 0, "snap"], [0.6, -2, -20, 0, "inout"], [0.8, -2, -26, 0, "out"]],
    "L_UpperArm": [[0.2, -42, 0, -48, "out"], [0.333, -42, 0, -48, "inout"], [0.4, 20, 0, -44, "snap"], [0.6, 20, 0, -44, "inout"], [0.8, 20, 0, -44, "out"]],
    "L_LowerArm": [[0.2, -100, 0, 0, "out"], [0.333, -100, 0, 0, "inout"], [0.4, -125, 0, 0, "snap"], [0.6, -125, 0, 0, "inout"], [0.8, -125, 0, 0, "out"]],
    "L_curl": [[0.2, 1.0, "out"], [0.333, 1.0, "inout"], [0.4, 1.0, "snap"], [0.6, 1.0, "inout"], [0.8, 1.0, "out"]],
    "L_FootPos": [[0.2, 0.07, 0, 0.12, "out"], [0.333, 0.07, 0, 0.12, "inout"], [0.4, 0.08, 0, 0.24, "snap"], [0.6, 0.08, 0, 0.24, "inout"], [0.8, 0.08, 0, 0.24, "out"]],
    "R_Shoulder": [[0.2, 0, 0, 5, "out"], [0.333, 0, 0, 5, "inout"], [0.4, 0, 14, 2, "snap"], [0.6, 0, 14, 2, "inout"], [0.8, 0, 14, 2, "out"]],
    "R_UpperArm": [[0.2, 20, 20, 36, "out"], [0.333, 20, 20, 36, "inout"], [0.383, -37, 48, 0, "in"], [0.4, -37, 48, 0, "snap"], [0.6, -37, 48, 0, "inout"], [0.8, -37, 38, 0, "out"]],
    "R_LowerArm": [[0.2, -125, 0, 0, "out"], [0.333, -125, 0, 0, "inout"], [0.383, -60, 0, 0, "in"], [0.4, -3, 0, 0, "snap"], [0.6, -3, 0, 0, "inout"], [0.8, -3, 0, 0, "out"]],
    "R_curl": [[0.2, 1.0, "out"], [0.333, 1.0, "inout"], [0.4, 1.0, "snap"], [0.6, 1.0, "inout"], [0.8, 1.0, "out"]],
    "R_FootPos": [[0.2, -0.05, 0, -0.14, "out"], [0.333, -0.05, 0, -0.14, "inout"], [0.4, -0.04, 0, -0.14, "snap"], [0.6, -0.04, 0, -0.14, "inout"], [0.8, -0.04, 0, -0.14, "out"]],
    "R_Foot": [[0.2, 0, -30, 0, "out"], [0.333, 0, -30, 0, "inout"], [0.4, 0, -5, 0, "snap"], [0.6, 0, -5, 0, "inout"], [0.8, 0, -5, 0, "out"]]
}}
```

To try it: save it as `pipeline/<id>/recipes/B07_StormPunch.json`, then build, check and look with the three commands in `.claude/skills/animate-moves/templates/README.md`.

## 6. What is unknown or disputed

- **No frame counts from CC2.** No talk, interview, blog post or player guide I found gives frames for a Storm idle, attack, skill, hit or return. The frame-by-frame breakdown the brief asks for could not be done from the real game: there are no Storm clips in this repository, and I could not watch or step through video from here. Every frame number in this report is from our own tests (T1 to T3) and marked as such.
- **Is the game stepped like anime?** CC2 says anime is 8 drawings a second (S2), and its engine has stepped key formats and a per-move "frame skip" field (S24, S26). But no source says which moves, if any, play stepped. The game itself is reported to run at 30 frames a second on consoles (S21, S22).
- **Frozen or moving holds?** CC2's "hold everything that need not move" (S1) points to frozen body holds. Star Rail uses slow moving holds instead (B01). Our rule R6 freezes the body but keeps hair and cloth moving; whether that reads as "anime pause" or "game froze" on our models is untested in Godot.
- **Motion capture.** No Storm source mentions it. CC2's hiring page says "nearly all" motion is hand keyed (S10), which leaves room for some capture somewhere.
- **The rig numbers** (52, 22, 67, 30 to 80 bones; oval joint paths; three face layers) come from one attendee's notes (S3), not from CC2's slides. They fit what CC2 said in public (S2, S4).
- **Format details** (1/100 frame units, 30 frames a second, "no interp" keys, `frame_skip`) come from people who reverse-engineered the files (S24 to S26). The names are theirs, not CC2's.
- **Ultimate (奥義) length:** one report says the first rule was "up to 6 seconds" (S12), another says 6 to 12 seconds (S11). This belongs to the cinematic topics.
- **Brief out of date:** the brief says recipes cannot set easing per key. They can: `in`, `out`, `inout`, `snap`, `over`, `hold` and `linear` (`docs/pipeline/authoring-animations.md`). They still cannot scale bones.
- **Nothing found** on Demon Slayer Hinokami Chronicles' or Dragon Ball Z Kakarot's body animation; on idles in any CC2 game; on how hands and fingers are animated.

## 7. Sources

All opened 2026-12-23. Japanese titles shortened.

| # | Source | Used for | Mark |
|---|---|---|---|
| S1 | 4Gamer, Hiroshi Matsuyama (CC2) at the 13th Japan Media Arts Festival symposium, 15 Feb 2010 (Japanese): https://www.4gamer.net/games/074/G007477/20100215011/ | 動きと間, hand finishing, bending past joints, near parts enlarged, anime blur, face bones, swapped eyes and mouths, still-picture rule | verified (press report of his talk) |
| S2 | GAME Watch, same symposium, Feb 2010 (Japanese): https://game.watch.impress.co.jp/docs/news/349166.html | "8 drawings a second", extra bones for kicks, enlarged hand, anime blur, face bones | verified (press report) |
| S3 | Attendee's notes, Born Digital student seminar by CC2 director Seiji Shimoda, 2 Oct 2009 (Japanese): https://yara-naika.hatenadiary.org/entry/20091002/1254478993 | rig bone counts, oval joint paths, scale for hands, blur triangles on bones, face layers, 3ds Max | reported |
| S4 | Inside Games, CEDEC 2008 talk by Matsuyama and Shimoda, 16 Sep 2008 (Japanese): https://www.inside-games.jp/article/2008/09/16/31187.html | free bones that flex with speed, team of 8 motion artists | verified (press report) |
| S5 | CEDEC 2008 session page: https://cedec.cesa.or.jp/2008/contents/prg/va_05.html | talk scope (battle motion, cel shading) | verified |
| S6 | GAME Watch, GDC 2011 talk by Matsuyama and lead artist Isao Takeshita on Storm 2, 5 Mar 2011 (Japanese): https://game.watch.impress.co.jp/docs/news/431431.html | blur "barely visible but there", spun background, orbiting camera, ink lines on faces, rig and face tool | verified (press report) |
| S7 | 4Gamer, same GDC 2011 talk, 4 Mar 2011 (Japanese): https://www.4gamer.net/games/114/G011406/20110304091/ | 神作画 goal, drawn after-image on one polygon, frozen start image, 23 months and 80 staff | verified (press report) |
| S8 | GDC Vault session page for that talk: https://gdcvault.com/play/1014373/PS3-Xbox360-NARUTO-SHIPPUDEN-ULTIMATE | title and speakers only; no slides could be read | verified |
| S9 | CC2 staff blog, Nagisa Miyakawa (player motion), "Player motion basics", 24 Feb 2012 (Japanese): https://www.cc2.co.jp/naruto_generation/?tag=宮川なぎ沙 | the four-step work order, one pose shows the character | verified |
| S10 | CC2 hiring page, staff interview (cinematic animator): https://www.cc2.co.jp/recruit/?page_id=10668 | nearly all motion hand keyed; animatic, rough, final | verified |
| S11 | GAME Watch, CEDEC 2013 talk by Matsuyama and Ken Nakaya, 23 Aug 2013 (Japanese): https://game.watch.impress.co.jp/docs/news/612470.html | JoJo panels per move, 90% from panels, 6 to 12 second ultimates | verified (press report) |
| S12 | Famitsu, same talk, Aug 2013 (Japanese): https://www.famitsu.com/news/201308/24038898.html | Naruto concept sheet parts, 6 second ultimate rule, checks up to 3 a day | verified (press report) |
| S13 | Dengeki Online, same talk, Aug 2013 (Japanese): https://dengekionline.com/elem/000/000/700/700709/index-2.html | JoJo motion count 3 to 3.5 times a usual fighter | verified (press report) |
| S14 | GameBusiness, Kyushu CEDEC 2015 talk on Storm 4 rendering, 3 Nov 2015 (Japanese): https://www.gamebusiness.jp/article/2015/11/03/11586.html | checked: rendering only, nothing on motion | verified |
| S15 | CEDiL session page for that talk: https://cedil.cesa.or.jp/cedil_sessions/view/1399 | checked: nothing on motion | verified |
| S16 | Gamasutra (Game Developer), Q&A with Matsuyama, 4 Jun 2008: https://www.gamedeveloper.com/game-platforms/q-a-cyberconnect2-s-matsuyama-on-i-naruto-i-tech-plans | own engine and toon shader; nothing on motion | verified |
| S17 | GAME Watch interview, Matsuyama and Yuki Nishikawa, 27 Dec 2010 (Japanese): https://game.watch.impress.co.jp/docs/interview/417718.html | "limited-animation style direction"; mirror room for acting out moves | verified (press report) |
| S18 | GameBusiness, CEDEC 2010 talk on the NU library, 3 Sep 2010 (Japanese): https://www.gamebusiness.jp/article/2010/09/03/2067.html | checked: studio size only | verified |
| S19 | CGWORLD, Dragon Ball Z Kakarot making-of, 31 Mar 2020 (Japanese): https://cgworld.jp/feature/202003-cgw260t1-dbzkkrt.html | 338 bones on Goku, cel shading, outlines | verified |
| S20 | CC2 Asura's Wrath staff blog no. 8, Koichi Umeda (character motion), 2012 (Japanese): https://www.cc2.co.jp/asura/?p=416 | moves built around anger | verified |
| S21 | Steam forum, Storm Revolution "30 fps lock", 10 Aug 2014: https://steamcommunity.com/app/272510/discussions/0/34094415888072437/ | 30 fps on PC | reported |
| S22 | NeoGAF thread quoting Digital Foundry's Storm 4 face-off, 12 Feb 2016: https://www.neogaf.com/threads/df-face-off-naruto-shippuden-ultimate-ninja-storm-4-ps4-xb1-pc.1183323/ and the later "now allows 60 FPS" thread: https://www.neogaf.com/threads/naruto-ultimate-ninja-storm-4-now-allows-60fps-and-4k-resolution-on-pc.1340451/page-2 | 30 cap at launch, 60 later on PC | reported |
| S23 | Steam guide "The Foundation: Online Mechanics and Strategy", Prince Xaine, updated 12 Oct 2025: https://steamcommunity.com/sharedfiles/filedetails/?id=2085597351 | written at 60 fps on PC; no move frame data | reported |
| S24 | maxcabd, `cc2_xfbin_blender_anm` (Blender importer for CC2 files), commit 0adffc6: https://github.com/maxcabd/cc2_xfbin_blender_anm | 1/100 frame units, 30 fps import, position, rotation and scale tracks, "no interp" formats | reported |
| S25 | maxcabd, `cc2_anm_export_blender`, commit ae4c9bf: https://github.com/maxcabd/cc2_anm_export_blender | frame count times 100 on export | reported |
| S26 | Kojo Bailey, `NUCC-010-Template-Library`, commit 4ecd16f (`nuccAnm.bt`, `All-Star Battle R/prm_mot.bt`): https://github.com/KojoBailey/NUCC-010-Template-Library | clip format, per-move `frame_skip` fields | reported |
| S27 | GAMER'S EXPRESS, Bandai Namco technical animator Tetsuya Kanakubo, 26 Jul 2011 (Japanese): http://g-x.jp/4e24ef4f-fad0-4b7c-88e9-3d03caac1ca2 | limited animation is one thing capture cannot give, so it stays hand-made (not about CC2) | verified (interview) |
| S28 | Unreal Fest Extreme 2022 Summer, CC2 effects talk page: https://unrealengine.jp/unrealfest/extreme2022summer/program/game_cyberconnect2.html | checked: effects only | verified |
| P1 | This project: `docs/research/animation/results/B01-honkai-star-rail.md`, `A01`, `A05`, `A07`; `docs/pipeline/authoring-animations.md`; `content/presentation/camera/`; `tools/anim/lint_recipe.py`; `game/battle/weapon_trail.gd`; `tools/anim/import_clip.gd` | Star Rail comparison, recipe rules, camera distances, existing tools | verified (read) |
| P2 | Our tests T1 to T3: shared project folder `research/B07-naruto-storm/` (scripts, outputs, the recipe); they reuse the A06 helper scripts in `research/A06 arcs overlap settle/scripts/` | all frame numbers in this report | verified (own measurement) |
