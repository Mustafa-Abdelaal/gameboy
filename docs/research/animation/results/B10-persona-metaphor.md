# B10: Character animation in Persona 5 and Metaphor: ReFantazio

Researched and tested on 2026-12-23 against commit `4bae6cd`. Every outside source was opened on that date unless its line in section 7 says otherwise. **Every frame number is at 60 frames per second.** Seconds = frames ÷ 60.

## 1. Read this first

1. **The answer:** Persona 5's battles feel the way they do mostly because of *direction*, not special body tricks. Atlus built its screens on "move, then stop dead and show the pose", and the studio that reused Persona 5's motion calls it "sharp" and "anime-like". The battle is cut like anime: show what needs showing and skip the rest. Poses are aimed at the camera, and 2D art is drawn to match the last 3D pose. The bodies come from about a dozen in-house motion designers plus a motion capture studio with actors, on 3ds Max "Biped" skeletons, in Atlus's own GFD engine. Metaphor: ReFantazio comes from the same studio and runs on a newer GFD, and for its story scenes its director chose cut-together anime-style staging over long CG shots.
2. **How sure:** fairly sure about the direction ideas (the makers' own words in five interviews and talk reports; the "stop dead" words were said of the screens, and that battle moves follow them is my reading) and about what the engine can do (two open-source rebuilds of its file format and engine). Not sure about anything at frame level. No developer has published frame counts, and video could not be studied here, so this report gives **no frame numbers for Persona or Metaphor moves**. The numbers in sections 3 and 5 are our own, tested in our recipe checker.
3. **Try first:** end the basic attack on a held **finishing pose** that turns the chest and head toward the battle camera: recipe `B10KimeBasic` in section 5.1. It passes the recipe check with no warnings and costs 10 frames over A03's light slash.

**Marks.** **verified** = I read the original page, file or code, or ran the test myself (then it says *tested* or *measured*). **reported** = someone else says so, or I read a press report, a wiki or a forum. **guess** = my judgement; test it. Codes such as S3 and M1 are listed in section 7.

**What other reports own.** Strike timing and ease words: A03. Showing speed: A04. Poses and the battle camera: A05. Held anime frames: A07. Star Rail: B01. Genshin: B02. Holding a finishing pose in general: B11 (its *kime*, rule R1) and B02 (a closing pose with a slide back). Ultimates, All-Out Attacks and Showtimes: F01 to F06 and `docs/research/results/12-ultimate-cinematics.md`. This report owns *what Persona 5 and Metaphor do with ordinary battle moves, how they are made, and what we can copy*.

## 2. Findings

### 2.1 Words used here

| Word | Meaning |
|---|---|
| **Frame** | One picture out of 60 in a second |
| **Pose** | The whole body's position at one moment |
| **Finishing pose** (Japanese *kime*, 決め) | The pose a move ends on, held so the viewer can look at it. *Kime-cut* is a drawn picture of that moment |
| **Stop dead** (Japanese *bitatto*, ビタっと) | Coming to rest quickly and cleanly, with no slow drift and no bounce |
| **Cut** | A jump from one camera shot to another. Anime builds scenes from many short cuts |
| **Hand keying** (手付け) | An animator sets the key poses by hand, and the computer fills the frames between |
| **Motion capture** (mocap) | Cameras record a real actor's movement and put it on the 3D character |
| **Motion designer** | Atlus's job title for an animator who makes 3D character motion |
| **Rig, bone** | The invisible skeleton inside a model. Each bone moves part of the mesh |
| **3ds Max Biped** | The ready-made human skeleton of the 3ds Max program. Its bones are named `Bip01 Pelvis`, `Bip01 L UpperArm` and so on, and it has a special `Footsteps` node |
| **Key** | One stored value (a pose of one bone) at one time |
| **Interpolation** | The engine working out the frames between two keys. *Linear* goes in a straight line, *step* jumps from one key to the next |
| **Blend shape** (morph) | A stored change of the mesh's shape, such as a smile, faded in from 0 to 100 % |
| **IK** (inverse kinematics) | Code that bends a leg or arm so its end reaches a target, such as a foot on the floor |
| **Post effect** | A filter on the whole picture after it is drawn, such as a blur |
| **GFD** | Atlus's own game engine, used by Persona 5, Persona 5 Royal, Metaphor, Catherine: Full Body and the Persona dancing games. Its files are `.GMD` (models) and `.GAP` (animation packs) |
| **One More, Down, Hold Up, All-Out Attack** | Persona 5 battle terms: a hit on a weakness knocks the enemy *Down* and gives *One More* turn; when every enemy is down the party points guns at them (*Hold Up*) and can finish with an *All-Out Attack* |
| **Fast and Squad, Archetype** | Metaphor terms: *Fast* is real-time fighting on the field; *Squad* is the turn-based command battle; an *Archetype* is a job class the hero transforms into during command battles |
| **Lint** | `python3 tools/anim/lint_recipe.py <recipe.json> --moment <moment>`, our recipe checker |

### 2.2 What the makers say about Persona 5

**F1. Move, stop dead, show the pose.** Mumon Usuda of Atlus (lead cutscene event designer on Persona 5 [S10], director on Persona 5 Strikers) said that Persona 5's interface was built so that "a character moves and then stops dead and shows off with a pose" (キャラクターが動いた後にビタっと動きを止めて"ポーズで魅せる"). For the action spin-off they changed it, because that would feel stale in an action game. **verified** (interview read [S1]). He said it of the interface screens, not of battle moves; that the same idea drives the battle moves is a **guess**, supported by F2 and F4.

**F2. The motion was already sharp and anime-like.** Koei Tecmo's CG director for Persona 5 Strikers, Toshiharu Suzuki, said they aimed for "anime-like, stylish, sharp movement" (アニメ的な、スタイリッシュでキレのある動き), and that Persona 5's own character motion "was originally made that way", so they kept it. They reused Persona 5's motion and say it came with "beautiful animation" to build on. **verified** [S1]. In the same interview: **verified** [S1]

- Suzuki thinks earlier titles moved Joker's coat hem with a program that makes cloth sway automatically; Strikers keyed it by hand, which cost much more work but gave cleaner movement. He did not say which earlier titles, so whether Persona 5 itself simulated the coat is **unknown**. **verified** that he said it [S1].
- On the advice of character designer Shigenori Soejima, the enemies (Shadows) were made to move without personality, "like a wooden drawing mannequin" (デッサン人形), in contrast to the heroes. **verified** for Strikers; whether Persona 5's Shadows follow the same idea is a **guess**.

**F3. A picaresque cast should look cool doing it.** Director Katsura Hashino, 2016: in Persona 5, "the character movement too" was made with the aim that the villain-heroes' behaviour "looks cool", because the game is a picaresque story. The Hold Up came from films where villains point a gun and make demands. **verified** (interview read [S6])

**F4. The 3D pose comes first; the 2D art matches its last frame.** At CEDEC+KYUSHU 2017, producer Kazuhisa Wada and art director Masaki Sudo explained Persona 5's interface: **reported** (press report of the talk [S2])

- The interface is known for "3D models that move around with the player's input".
- Order of work: a layout in Photoshop, then a **motion designer makes the pose**, which is placed with an in-house tool. Once the 3D motion is fixed, the **2D finishing-pose picture is drawn to match the model's last pose** "as closely as possible".
- Designers sat next to the programmers and adjusted "one pixel, one frame" at a time. They described motion with gestures and sounds ("like *sharara~n*").
- A pose of the hero was based on a Hollywood star holding a hand up **toward the camera** to stop a paparazzo's photo.

**F5. Cut it like anime: show what matters, skip the rest.** Hashino in 2023, talking with Star Rail's producer: **verified** (the original Japanese interview [S3]; also a Chinese repost [S3b])

- The point is "bringing anime's and manga's way of cutting and joining scenes into game battle": "show the scenes that should be shown, and don't show the ones you don't want to show" (見せるべきシーンは見せて、見せたくないシーンは見せない).
- "In an action film, when a strong enemy or a rival appears, the cutting and the flow of time change." Putting those moments into an RPG makes a turn-based battle feel right visually.
- In Persona 5 they made sure one button press goes straight into an attack or a Persona call, so the battle keeps its sense of being there.
- Turn-based battle breaks the flow of a game, so they give rhythm (light and heavy moments) to the whole game, before and after battles too.

**F6. The same team's newest making-of (Persona 3 Reload, 2024).** No making-of for Persona 5's battle motion could be read (F11). The nearest is CGWORLD's article on Persona 3 Reload, with lead motion designer Hirokazu Tabata, who also led motion on Persona 5 Royal and was a motion designer on Persona 5 [S12]. **verified** [S4]

- "In P5, being Phantom Thieves, the world allowed the characters themselves to move superhumanly." Persona 3 Reload holds back on back flips and impossibly high jumps, because its heroes are ordinary students, and keeps superhuman motion for the big Persona skills.
- "Motion during battle is basically hand-keyed." Everyday motion outside battle uses physics control, which also smooths the jolt when one motion changes to the next.
- Lip sync uses five mouth shapes (a, i, u, e, o); **in battle and other fixed-camera scenes the mouths are keyed by hand** instead.
- For skill cut-ins and special expressions, **the face is reshaped to suit the camera angle** so that it looks like an illustration: "from the camera it looks like an illustration, but from another angle the model is broken".
- With Persona 3 Reload the team moved from **3ds Max to Maya** and built a new rig; humanoids share one base rig, and non-humans get their own.

**F7. The early event team made its own models and motion.** Wada, 2024: in Atlus's early days the event team made every asset for its scenes, "models, motion and backgrounds". **reported** (press report of a keynote [S23])

### 2.3 What the makers say about Metaphor: ReFantazio

Nobody at Atlus has said anything in public about Metaphor's *battle* motion that I could find. What exists:

- **Cut-together scenes, not long CG shots.** Hashino, 2024: early on some of the team wanted every scene as CG cutscenes. He contrasted "anime-style staging, which draws only the needed scenes, cuts them and joins them" with "CG staging that puts motion on 3D models and shows the full length", and chose the first because joining sections suits the RPGs his team makes better than chaining real-time sequences. Hiroyuki Kobayashi of GPTRACK50, a producer from another studio talking with Hashino, said that showing character close-ups over 3D characters who keep moving behind them "doubles the work" from a producer's point of view. **verified** [S5]
- **A cut-in at the switch from field fight to command battle**, to raise the feeling before the command battle. **reported** (press report of the GDC 2025 interface panel, lead interface designer Koji Ise [S7])
- **Archetypes change the hero's look in battle.** "The appearance of each character changes based on the equipped Archetype", and heroes "transform at any time during a battle". **reported** (Atlus's announcement as printed by Gematsu [S8])
- **Fast battles are real-time** on the field, with lock-on, dash and dodge; a strong enemy moves the fight into turn-based Squad battle. **reported** [S9]
- **Motion capture was used.** SEGA's motion capture studio lists Metaphor, and Persona 3 Reload, among its works. **verified** (the studio's own site [S13]); what was captured (events or battle) is not said. A blog claims a named actress did one character's capture; its only source is an unrelated TV tweet. **unconfirmed** [S29]
- **Same engine family.** The open-source rebuild of GFD lists Metaphor beside Persona 5 Royal, with a version-2 core for Metaphor. **verified** (README and code [S15])
- **Frame rate.** Digital Foundry found that the PS5 version aims at 60 frames a second and drops to about 40 to 45. **reported** (PPE.pl summarising the video [S21])
- The battle designer's GDC 2025 talk is about the battle *system* and testing, not animation. **reported** [S25], [S26]; session page **verified** [S28].

### 2.4 Who makes the motion (credits)

From the games' end credits as copied on the Megami Tensei Wiki. **reported** [S10], [S11]

| | Persona 5 (2016) | Persona 5 Royal (PS4, 2019) |
|---|---|---|
| In-house motion designers | 1 lead + 11 | 1 lead + 10 (two outside companies named among them) |
| Battle and effects designers | 1 lead + 4 | 1 lead + 6 |
| Battle planners, battle programmers | 1 + 7, 1 + 1 | 2 + 3, 1 + 1 |
| Outside motion studios | Thinkgarage (2 motion, 2 modelling), Neuron-Age (4 character motion) | not repeated |
| Motion capture | Dynamo Pictures: 5 capture editors and managers, **5 motion actors** (Neo Agency) | **SEGA Motion Capture Team**: 6 "animation staff", 5 filming staff; 5 motion actors and 1 actor-choreographer |
| 3D event scenes | Shirogumi (5 CGI designers, 1 technical artist) | |
| 2D anime scenes | Production I.G and domerica | MAPPA (opening), domerica |

- MobyGames lists SEGA motion-capture people as "Animation Staff" on Persona 5 Royal, and the lead motion designer of Persona 5 Royal and Persona 3 Reload as Hirokazu Tabata. **reported** [S12]
- A current Atlus job advert for motion designers asks for **hand-keying skill**, lists "processing and fixing motion capture data", and accepts Maya, 3ds Max or MotionBuilder. **reported** (job board, updated 2026-10-20 [S22])

**What this adds up to:** Persona 5's motion is **both**: a dozen people keying by hand, plus a capture studio with actors. Which moves were captured is not published. That *battle* moves were mainly hand-keyed is a **guess** from three facts: the same team's Persona 3 Reload keys battle by hand (F6), Persona 5's heroes do superhuman moves (F6), and the moves end on designed poses (F1, F4). Metaphor's credits could not be read (section 6).

### 2.5 What the engine stores and does

I read two community rebuilds of GFD: GFD-Studio (a model and animation editor) and opengfd (a partial re-implementation of the engine in Rust). They are reverse-engineered, so they show what the **file format and engine can do**, not what any one move uses. **verified** that the code says so; **reported** for the game itself [S14], [S15]

- **Keys are timed in seconds and filled in by the engine.** A bone's key holds position, rotation and, in some key types, **scale**. The editor's preview fills the gap with a straight line for position and scale and a smooth turn for rotation. There are no curve handles in the file, so a curve made in 3ds Max must be saved as many keys ("baked").
- **Some key types can step, ease (cosine or sine) or blend.** The interpolation list is `Step, Blend, Cosine, Sine` [S15]. So held frames are *possible* in the format; whether battle moves use them is unknown.
- **Scale keys exist, so bones *can* be stretched.** No source shows Persona or Metaphor stretching limbs. **unknown**.
- **One animation can carry more than bones:** material values, camera, blend shapes (morphs), lights, **effects to fire** (`HasEffect`), a **root movement track** (`AnimationTranslation`) and a **playback speed** [S14], [S15].
- **Layers on top of the clip:** up to 32 animations blended with weights; a **neck** layer that holds four neck animations, each with an angle, plus a blend time (`AnimationNeck`, `neck_blend_time`), which reads like a head look-at; and **IK** for up to 8 limb chains with joint limits and a ground node (`BipedIK`), which reads like foot planting [S15]. What the layers are for is the rebuilders' naming and my reading.
- **Screen effects** in the Persona 5 Royal core: radial, straight, noise, distortion and **afterimage** blur, motion blur, fill, lens flare, colour change, monotone. The Metaphor core adds chromatic aberration and a colour change that skips the toon shading [S15]. So speed can be sold with screen filters instead of stretched meshes.
- **The rigs are 3ds Max Bipeds.** The editor renames Japanese-named `Bip01` bones of enemy and Persona models (`Bip01 Spine`, `Neck`, `Footsteps`), and its retargeting tool has a fix for `Bip01` collarbones and upper arms. **verified** in the code [S14]. Together with F6 (they left 3ds Max for Maya only with Persona 3 Reload), Persona 5 was animated in 3ds Max. **reported** for the tool, **guess** that it was Character Studio's Biped all through.
- **Two models per hero.** Persona 5's main cast has a detailed model for real-time cutscenes and a general model for ordinary scenes and play. **reported** (Wikipedia, summarising CGWORLD No. 218 [S18]; the magazine could not be read). The model folders also hold duplicates "used for cutscenes or battle". **reported** [S16]
- **The engine's base rate.** opengfd notes that a graphics field `fps` is "always 30". **reported** [S15]. Persona 5 ran at 30 frames a second on PS3 and PS4. An emulator's 60-frame patch "may accelerate some game effects by 2x", and parts of it are left switched off because they double the camera or movement speed, so some systems count frames. **reported** [S19], [S20]. Because bone keys are timed in seconds and filled in every frame, the body still moves smoothly at 60 (Persona 5 Royal's newer releases run at 60). **guess** from the code.

### 2.6 What a character's battle set contains

The Cutting Room Floor lists unused battle animations from Persona 5's files: a **critical-hit** version of Joker's attack ("he corkscrews during it and it's longer than the final"), an earlier **Persona call**, **item use**, **tactics selection** sets, a **guard**, a **Hold Up**, Crow's **battle-order** set and a recovery from being knocked down. **reported** [S17]

So each Persona 5 hero has many small acting clips beside the attack: choosing tactics, using an item, guarding, calling a Persona, a separate longer critical hit, getting knocked down and getting up. **reported** for the list; **guess** for "each hero".

### 2.7 The method checklist the brief asked for

| Method | Persona 5 | Metaphor | Mark |
|---|---|---|---|
| Hand keyed or motion capture | Both (12 motion designers, 2 outside motion studios, a capture studio with 5 actors). Battle mainly by hand: guess | Capture at SEGA's studio; the rest not published | reported (credits); verified (SEGA site) |
| Frame rate | Game ran at 30 on PS3/PS4, 60 on newer releases; keys timed in seconds | PS5 aims at 60 | reported |
| Held frames | Possible in the format; no source says battle uses them | unknown | verified (format); unknown (use) |
| Smears | None documented; the engine has afterimage and motion blur filters | unknown | verified (filters exist) |
| Bone scaling | Possible in the format; no source shows it used | unknown | verified (format) |
| Swapped meshes | Two models per hero (cutscene and general); battle duplicates of models | Archetype transformation changes the look | reported |
| Extra bones | Biped skeleton; cloth and hair bones not documented | unknown | reported |
| Camera cheats | Pose aimed at the camera; 2D art matched to the 3D pose. Persona 3 Reload reshapes faces for the camera | unknown | reported / verified (P3R) |
| Faces | Persona 3 Reload: hand-keyed mouths in battle, faces reshaped per angle. Persona 5: blend shapes possible | unknown | verified (P3R); verified (format) |
| Hands | Not found | Not found | unknown |
| Look-at and foot planting | Engine has a neck layer that reads like a look-at, and IK with a ground node | Same engine family | reported |

### 2.8 Frame-by-frame breakdown: not possible here

The brief asked for frames per phase of an idle, a basic attack, a skill, a hit reaction and a return. **I could not count them.** No developer has published them; no community frame data exists for Persona battles (unlike fighting games); the game files are not in this project and may not be shared; and video could not be downloaded here (an earlier report found the proxy blocks it). I give no Persona or Metaphor frame numbers.

What is known without numbers:

- **Basic attack:** a melee hit, a separate gun attack, and a separate longer **critical-hit** version. **reported** [S17]
- **Skill:** the hero calls a Persona, which appears and does the skill. **guess** (how the game plays; I found no written source).
- **Hit reaction:** a hit on a weakness knocks the enemy **Down** and gives One More turn. **reported** [S18]
- **Return:** turn-based heroes in Persona 5 fight from their place; I found nothing on how they get there or back. **unknown**

The owner can count frames from his own recordings with the timing script in `docs/research/results/12-ultimate-cinematics.md` section 1.7. Count: first motion after the command, contact, the first fully still frame after contact, how long the pose is held, and when the next shot cuts in.

### 2.9 What a one-person project can copy, ranked by gain for the effort

| Rank | Idea | Cost for us | Gain | Mark |
|---|---|---|---|---|
| 1 | **Finishing pose:** after the follow-through, move into a *new* clean pose, stop dead and hold it (F1, F2). B11 and B02 already hold the end pose; the Persona addition is that it is a separate pose made to be looked at | 2 extra keys per body part; 10 frames; tested (5.1) | Every move ends on a picture instead of drifting | idea reported/verified; numbers tested |
| 2 | **Aim the finishing pose at the camera** (F4): chest and head turn toward the camera side | 3 numbers; tested | The hero's face shows in the strike camera | idea reported; numbers guess |
| 3 | **Cut, don't show everything** (F5, 2.3): cut away from walking up, walking back and long waits | Camera cut or fade; no new clips | Shorter turns, fewer clips to make | verified idea |
| 4 | **Call and pose skills:** the body calls and holds, an effect or summoned figure does the hit | One cheap clip; tested (5.2) | Many skills from one body clip plus different effects | guess (from how the game plays); tested in lint |
| 5 | **Plain enemies, stylish heroes** (F2) | Keep minion clips simple | Heroes stand out | verified for Strikers |
| 6 | **Match a 2D end card to the last 3D pose** (F4) | One drawing per hero, made from a screenshot of the held pose | A finisher card that does not jump | reported |
| 7 | **Hand-set the face in battle**, no lip sync (F6) | A few face keys per move | Faces that match the pose | verified (P3R) |
| 8 | **A longer critical-hit version** of the basic (2.6) | One clip per hero | Crits feel special | reported |
| 9 | **Reshape the face toward the camera** (F6) | Hard: needs per-shot face edits | Illustration-like close-ups | verified (P3R); not for us now |
| 10 | **Stretch bones** | Our recipes cannot | none proven for Persona | unknown |

### 2.10 Corrections to what our files say

| Where | Says | What is true | Mark |
|---|---|---|---|
| `docs/research/results/11-camera-direction-turn-based.md` section 2.1 | "Its producer said..." from a TapTap repost | The speaker was director **Katsura Hashino**, in a 電ファミニコゲーマー interview of 25 April 2023. Original words: アニメーションや漫画のシーンの切り貼りの手法をゲームのバトルに持ち込める. He also gave the action-film example and "show what should be shown" | verified [S3] |
| `docs/research/results/11-camera-direction-turn-based.md` section 6 | A "Famitsu 2017/11 Persona 5 interview" was found but not read | Famitsu's November 2017 report on the CEDEC+KYUSHU interface talk is read here (F4); it is probably the same piece | reported [S2] |
| A03 symptom "The hit is a dead stop, like hitting a wall" | Fix with a follow-through | Still right *at contact*. The Persona "stop dead" belongs **after** the follow-through, on the finishing pose (5.1) | tested |

## 3. Rules table

"Strike camera side" means the hero's **own right**, where our strike camera stands behind the hero (A05 section 2.5). In recipes, a negative `y` on `Spine`, `Chest`, `UpperChest`, `Neck` and `Head` turns toward it. `measure.py` is `docs/research/animation/results/B10-scripts/measure.py`.

| Rule (an instruction) | Numbers (frames at 60 fps, degrees, metres) | Which moves | How to check it (script or eye) | Source | Mark |
|---|---|---|---|---|---|
| End each attack on a **finishing pose**: after the follow-through, move into a new pose and stop dead there | Follow-through ends 5 frames after contact; finishing-pose key 7-9 frames later with `inout`; body fully still by contact + 13 | Basic, light, heavy | `measure.py`: "stopped at"; lint 0 FAIL | F1, F2, M1 | idea verified (Atlus on P5's interface; Koei Tecmo on P5's motion); numbers tested, look a guess |
| Hold the finishing pose | At least 20 still frames (B10KimeBasic: 22); drift 0.6° on back and head only | Basic, light, heavy | `measure.py`: "still for" | F1, A03 3b, M1 | tested; length guess |
| Keep the move into the finishing pose much slower than the strike | Its top speed at most a quarter of the strike's (tested: 12 against 61° a frame) | All attacks with a finishing pose | `measure.py`: "after-move top" | M1, M2 | tested; limit guess |
| Use `inout` on the finishing-pose key, not `snap`, `out`, `in` or `linear` | `snap` and `out` put the fastest frame first (up to 38° a frame for `snap`, 62 % of the strike), so the pose change starts like a second hit; `in` and `linear` arrive at full speed, like hitting a wall; `inout` peaks in the middle at 10-13° and stops from about a quarter of that in 4-5 frames | Finishing poses | `ease_compare.py` | M2 | tested; which reads best on screen is a guess |
| Turn the finishing pose toward the camera | Back + neck about 35-40° toward the strike camera side, at most 12° of it in the back (tested: -11 back, -28 neck and head) | Basic, light, heavy, victory | `measure.py`: "back+neck y"; eye: the face shows in the strike camera | F4, A05 | idea reported; numbers guess, within lint's limits |
| Bring the free hand up in the finishing pose | Free forearm bent about 95°, upper arm forward 30° | Finishing poses | Eye, from the strike camera | F4 | guess |
| Fit the finishing pose inside the turn budget | Light: clip 90 + game freeze 6 = 96 (the limit). Take frames from the wait or the return, never from the strike | Basic | Clip length × 60 + freeze ≤ 96 / 160 / 180 | A03, `docs/art/target.md` | verified (arithmetic) |
| Cut away from what does not need showing | No number from Atlus. Cut during walk-ups and walk-backs instead of animating them | Moving to the target and back (C04) | Eye: no shot shows only travelling | F5, 2.3 | verified idea; how to cut is a guess |
| Change the cutting at big moments | Different shots or a slow-down only for a boss's entrance or a finisher, not for every basic | Boss entrance, finishers | Eye | F5 | verified idea |
| Start the move at once after the command | No walk-up or idle frames before the wind-up begins | All player moves | Script: the first key after frame 0 is the wind-up | F5 | verified idea; guess for our use |
| For a skill, let the body **call and pose**, and let an effect do the hit | Call (hand up) 18 frames `out`, wait to 24, fling out in 4 frames `in`, hold at least 45 still frames while the effect plays | Skills that are spells or summons | Lint `--moment light` 0 FAIL; `measure.py`: "still for" (tested 51) | 2.8, M3 | gesture a guess; tested in lint |
| Give heroes superhuman moves only if the world allows it | Flips and huge jumps for "superhuman" casts; grounded casts keep them for big skills only | Moveset planning (C08) | Read the moveset plan | F6 | verified |
| Make enemies move plainly | Minions: no personal gestures, no finishing pose | Enemy clips | Eye: an enemy never strikes a showy pose | F2 | verified for Strikers; guess for us |
| When a 2D picture follows a 3D pose, copy the pose | Draw or choose the end card from a screenshot of the held frame | Finisher end cards (research 12) | Eye: no jump between the 3D frame and the card | F4 | reported |
| Key the face by hand in battle | Set eyes, brows and mouth on the finishing pose; no lip sync | Attacks, skills | Eye | F6 | verified (P3R) |
| Make the critical hit its own longer clip | Same opening, a bigger turn and a longer finishing pose; no source gives numbers | Basic attack crits | Read the moveset | 2.6 | reported |
| Leave long cloth to physics; pose it by hand only where it must look clean | Spring bones on coats; hand keys only in ultimates (Strikers keyed Joker's coat by hand and found it cleaner but costly) | Coats, skirts | Eye | F2 | verified that Koei Tecmo said it; guess for our use |
| Sell speed with screen filters, not stretched bones | Afterimage or radial blur for 2-6 frames at the strike (frames a guess) | Fast moves | Eye | 2.5 | the filters exist (verified); use a guess |
| Do not copy bone stretching or face reshaping yet | Our recipes cannot stretch bones; face reshaping needs per-shot work | All | | 2.5, F6, A05 | verified (our format) |

## 4. Symptoms table

| What looks wrong | Likely cause | Fix |
|---|---|---|
| The move ends in mush: the body drifts back to idle | No finishing pose; the follow-through just fades out | Add a finishing-pose key 7-9 frames after the follow-through, `inout`, then hold 20 frames |
| The finishing pose looks like a second attack | The move into it is too fast (`snap`, or under 6 frames) | Keep its top speed under a quarter of the strike's; give it 8 frames with `inout` |
| The pose stops like hitting a wall | `in` or `linear` on the finishing-pose key | Use `inout` |
| The pose change jerks off fast, then slows into place | `out` or `snap` on the finishing-pose key | Use `inout` |
| The hero's face is never seen in the strike camera | The pose faces the enemy only | Turn back + neck 35-40° toward the camera side on the finishing pose |
| The battle feels slow although each move is short | Every walk-up, walk-back and wait is shown in full | Cut away from travel (F5) |
| The basic attack is over its turn budget | The finishing pose was added without taking time elsewhere | Shorten the wait or the return; the light budget is 96 frames with the freeze |
| Every skill needs a new body animation | The body is made to do each skill's hit | Use one call-and-pose clip and change the effect |
| Heroes and enemies blur together | Enemies have showy poses too | Plain enemy motion, finishing poses for heroes only |
| The 2D end card jumps from the last 3D frame | The card was drawn on its own | Make it from a screenshot of the held finishing pose |
| The face is blank on a strong pose | No face keys; lip sync is off | Key eyes, brows and mouth on the finishing pose |
| A coat flaps through the pose | Physics left to fight the held pose | Stiffer springs during the hold, or pose it by hand for the shot |

## 5. Worked examples

### 5.1 A basic slash that ends on a finishing pose (tested)

This is A03's light slash (same poses, same strike), with the end changed after F1, F2 and F4: a 5-frame follow-through, then an 8-frame move into a new **finishing pose** (hips settle, the chest opens and the head turns toward the strike camera, the free hand comes up), a 21-frame hold, and the way home. Lead frames as A03 says: hips and feet 2 frames early, back 1 frame early; arms, forearms and head get home 2-4 frames late.

| Key pose | What the body does | Ease | Frame |
|---|---|---|---|
| Stand | Relaxed stance | | 0 |
| Wind-up | Right arm up and back, hips turned 22° away and 9 cm back | `out` | 16 (hips 14, back 15) |
| Wait | Same pose, creeping a little further | `inout` | 22 (hips 20, back 21) |
| **Contact** | Arm across the front, hips forward 20 cm; the game adds 6 frames of freeze here | `in` | **26** (hips 24, back 25) |
| Follow-through | Arm past the body; hips turn 14° more | `out` | 31 |
| **Finishing pose** | Hips turn back to 12°, rise 2 cm and draw back 2 cm into a settled stance; the back ends turned 11° toward the camera side and the neck and head 28° more; free forearm bent 95° in front of the chest; the blade arm comes back a little | `inout` | **39** |
| End of hold | Same pose; back and head drift 0.6° | `inout` | 60 |
| Home | Standing; arms 86, forearms 87, hand and head 88 | `inout` | 84 |
| End | Still | | 90 |
| *Clip length* | | | *1.50 s; with the 6-frame freeze 1.60 s, at the light budget of 96 frames* |

**Tested** [M1], [M2]. Lint gives 0 FAIL and 0 WARN for the basic moment. Measured with the lint script's own curve maths, against A03's light timing as the control:

| | A03 light (control) | B10KimeBasic |
|---|---|---|
| Strike (fast frames) | 4 (frames 24-27) | 4 (frames 24-27) |
| Top upper-arm speed | 61° a frame at frame 25 | the same |
| First fully still frame | 32 (6 after contact) | **39** (13 after contact) |
| Still frames in the hold | 17 | **22** |
| Fastest move after the strike | 12° a frame (follow-through) | 12° a frame (a fifth of the strike) |
| Back + neck turn toward the camera side in the hold | -14° | **-39°** |
| Clip length | 80 frames | 90 frames |

How the ease word on the finishing-pose key changes the stop (follow-through ends at 31):

| Finishing-pose key at | Ease | Top speed of that move | Speed on its last moving frame | Frames from top speed to still |
|---|---|---|---|---|
| 38 | `in` | 23° | 23° (100 %): stops like a wall | 1 |
| 38 | `linear` | 9° | 9° (100 %): stops like a wall | 6 |
| 38 | `inout` | 13° | 3.5° (26 %) | 4 |
| 38 | `out` | 23° | 1.3° (6 %): fast start, slow end | 6 |
| 38 | `snap` | 38° | 1.8° (5 %): fast start reads as a second hit | 4 |
| 40 | `inout` | 10.5° | 2.2° (21 %) | 5 |
| 40 | `snap` | 32° | 1.4° (4 %) | 5 |

`inout` is the only ease that keeps the move slow (under a quarter of the strike) without starting at its fastest or arriving at full speed. That this is what "stop dead" looks like on screen is a **guess**: nobody has watched it in Godot, because Godot is not installed in the research machine.

The recipe is `docs/research/animation/results/B10-scripts/B10KimeBasic.json`; `make_recipes.py` in the same folder writes it again (SHA-256 `8349b1b5...e671`). To try it in the game, copy it to `pipeline/<id>/recipes/` and build it as `docs/pipeline/authoring-animations.md` says. Then look at the strip from the strike camera: is the face visible, and does the pose read as one clean picture?

### 5.2 A "call and pose" skill (tested in lint)

The idea: in a Persona-style skill the hero does not swing at the enemy. The hero calls (here: the right hand comes up in front of the face, then is flung out and up) and holds a strong pose while an effect, a summoned figure or a projectile does the hit. One body clip can serve many skills; only the effect changes. **guess** for the gesture, from how the games play; no source describes the frames.

| Key pose | What the body does | Ease | Frame |
|---|---|---|---|
| Stand | Relaxed stance | | 0 |
| Call | Right hand in front of the face (elbow bent 118°), head down 8°, hips turned 8° to the right | `out` | 18 (hips 16, back 17) |
| Wait | Same pose, a little tighter | `inout` | 24 (hips 22, back 23) |
| **Fling** | Right arm flung out and up beside the head, hand open; chest lifts 6°, head up 8° and turned 12° toward the camera side; the effect starts here | `in` | **28** (hips 26, back 27) |
| Settle | Arm 4° further; head turned 14° | `out` | 33 |
| **Hold** | Held while the effect does the hit; back and head drift 0.6° | `inout` | 33-80 |
| Home | Standing; arms 112, forearm 113, head 114 | `inout` | 110 |
| End | Still | | 116 |

**Tested** [M3]: lint gives 0 FAIL and 0 WARN for the light moment. The fling lasts 2 fast frames at 38° a frame; the body is fully still from frame 30 for 51 frames, so a hit effect has 0.85 s to play on a still pose. A first version with a 2-frame fling got two warnings (a 94° forearm jump in one frame, "the whole swing happens in one frame"); giving the fling 4 frames fixed both. Not built on a model or watched.

```json
{
 "name":"B10CallPose",
 "length":1.9333,
 "loop":false,
 "hold_end":false,
 "interp":"eased",
 "side":"right",
 "base":"stance_relaxed",
 "keys":{
  "Hips_pos":[[0.2667,0,-0.03,-0.03,"out"],[0.3667,0,-0.035,-0.035,"inout"],[0.4333,0,-0.07,0.04,"in"],[0.55,0,-0.08,0.05,"out"],[1.3333,0,-0.08,0.05,"inout"],[1.8333,0,-0.012,0,"inout"]],
  "Hips":[[0.2667,0,-8,0,"out"],[0.3667,0,-9,0,"inout"],[0.4333,0,6,0,"in"],[0.55,0,8,0,"out"],[1.3333,0,8,0,"inout"],[1.8333,0,0,0,"inout"]],
  "Spine":[[0.2833,4,-6,0,"out"],[0.3833,4,-7,0,"inout"],[0.45,-6,2,0,"in"],[0.55,-7,3,0,"out"],[1.3333,-6.4,3,0,"inout"],[1.8333,2,0,0,"inout"]],
  "Chest":[[0.2833,4,-6,0,"out"],[0.3833,4,-7,0,"inout"],[0.45,-6,2,0,"in"],[0.55,-7,3,0,"out"],[1.3333,-7,3,0,"inout"],[1.8333,1,0,0,"inout"]],
  "Neck":[[0.3,8,-6,0,"out"],[0.4,9,-6,0,"inout"],[0.4666,-8,-12,0,"in"],[0.55,-10,-14,0,"out"],[1.3333,-10,-14,0,"inout"],[1.9,-2,0,0,"inout"]],
  "Head":[[0.3,8,-6,0,"out"],[0.4,9,-6,0,"inout"],[0.4666,-8,-12,0,"in"],[0.55,-10,-14,0,"out"],[1.3333,-9.4,-14,0,"inout"],[1.9,-1,0,0,"inout"]],
  "R_Shoulder":[[0.3,0,0,-8,"out"],[0.4,0,0,-8,"inout"],[0.4666,0,0,-14,"in"],[0.55,0,0,-14,"out"],[1.3333,0,0,-14,"inout"],[1.8333,0,0,5,"inout"]],
  "R_UpperArm":[[0.3,-35,60,-45,"out"],[0.4,-36,62,-46,"inout"],[0.4666,-8,8,-88,"in"],[0.55,-6,4,-92,"out"],[1.3333,-6,4,-92,"inout"],[1.8667,-4,0,54,"inout"]],
  "R_LowerArm":[[0.3,-118,0,0,"out"],[0.4,-120,0,0,"inout"],[0.4666,-12,0,0,"in"],[0.55,-8,0,0,"out"],[1.3333,-8,0,0,"inout"],[1.8833,-16,0,0,"inout"]],
  "R_Hand":[[0.3,-25,0,0,"out"],[0.4,-25,0,0,"inout"],[0.4666,10,0,-10,"in"],[0.55,12,0,-12,"out"],[1.3333,12,0,-12,"inout"],[1.9,0,0,0,"inout"]],
  "R_curl":[[0.3,0.6,"out"],[0.4,0.7,"inout"],[0.4666,0.1,"in"],[1.3333,0.1,"inout"],[1.8333,0.25,"inout"]],
  "L_UpperArm":[[0.3,-10,0,-46,"out"],[0.4,-10,0,-46,"inout"],[0.4666,-4,0,-38,"in"],[0.55,-2,0,-36,"out"],[1.3333,-2,0,-36,"inout"],[1.8667,-4,0,-54,"inout"]],
  "L_LowerArm":[[0.3,-30,0,0,"out"],[0.4,-30,0,0,"inout"],[0.4666,-20,0,0,"in"],[1.3333,-20,0,0,"inout"],[1.8833,-16,0,0,"inout"]],
  "L_FootPos":[[0.2667,0.05,0,0.05,"out"],[0.3667,0.05,0,0.05,"inout"],[0.4333,0.08,0,0.1,"in"],[1.3333,0.08,0,0.1,"inout"],[1.8333,0,0,0,"inout"]],
  "R_FootPos":[[0.2667,-0.04,0,-0.08,"out"],[0.3667,-0.04,0,-0.08,"inout"],[0.4333,-0.05,0,-0.1,"in"],[1.3333,-0.05,0,-0.1,"inout"],[1.8333,0,0,0,"inout"]]
 }
}
```

In the game, put the hit mark (the frame the damage and effect fire) at frame 28, the fling.

## 6. What is unknown or disputed

- **No frame counts.** Nothing in this report times a Persona 5 or Metaphor move (section 2.8). The owner's own recordings and the timing script in research 12 are the way to get them.
- **"Stop dead" was said of the interface.** Usuda's words (F1) are about Persona 5's menu screens. Koei Tecmo's words (F2) say the battle motion was "sharp" and "anime-like" but give no method. Using finishing poses in battle is my reading of both.
- **How much of Persona 5 is captured.** The credits show a capture studio with five actors, but not which moves it was used for. Battle mainly by hand is a guess from Persona 3 Reload (F6).
- **Metaphor's motion credits** could not be read: MobyGames, the Megami Tensei Wiki's Metaphor page, the Megami Tensei staff wiki, Sega Retro and IMDb all refused automated reading. Only SEGA's capture studio site confirms capture.
- **Metaphor's battle motion** has no developer source at all. Everything about it here comes from the engine, the studio and the announced systems.
- **Held frames, bone stretching, smears** are possible in the engine (2.5) but no source shows them used in ordinary battle moves.
- **The engine notes are community reverse engineering** of shipped files. Names such as `AnimationNeck` and the meaning of "fps is always 30" are the rebuilders' reading.
- **Two models per hero** comes from Wikipedia's summary of a print magazine (CGWORLD No. 218, September 2016) that I could not read.
- **The Persona call** as "the body poses, the Persona hits" is how the game plays, but I found no written source; 5.2 is our design, not a copy of Atlus's frames.
- **Our two recipes were not built or watched.** They pass lint, and their numbers come from the lint script's curve maths. Whether the finishing pose reads as Persona-like on our models is for the owner to judge.
- **Turn budget.** The finishing pose puts the light attack exactly at the 96-frame budget. If the owner wants it, the wait or the return should give up frames.
- **Not opened or not usable:** Persona 5's CGWORLD No. 218 article (print), the Famitsu 2016 Persona 5 issue cited on Wikipedia (print), the official art books (print), Atlus's "This is Metaphor" video and the GDC 2025 talk videos (video), Digital Foundry's video (video; read through PPE.pl), the Amicitia modding wiki (refused automated reading), a Persona 5 Royal Steam forum thread about 30-frame animation (no text shown).

## 7. Sources

All opened on 2026-12-23 unless the line says otherwise.

**Outside sources**

| Id | Source | Used for | Mark |
|---|---|---|---|
| S1 | 電撃オンライン, 『ペルソナ5S』特別インタビュー《アートユニット編》 (Persona 5 Strikers art interview: Mumon Usuda, Atlus; Toshiharu Suzuki, Koei Tecmo), 21 April 2020: https://dengekionline.com/articles/31306/ | F1, F2 | verified |
| S2 | ファミ通.com, 『ペルソナ5』のカッコよすぎるUIの制作工程を紹介！【CEDEC＋KYUSHU 2017】 (talk by Kazuhisa Wada and Masaki Sudo), 13 November 2017: https://www.famitsu.com/news/201711/13145540.html | F4 | reported (press report) |
| S3 | 電ファミニコゲーマー, ターン制RPGが世界中で愛される理由とは (Katsura Hashino and Star Rail producer David Jiang), 25 April 2023: https://news.denfaminicogamer.jp/interview/230425q (page 2: https://news.denfaminicogamer.jp/interview/230425q/2) | F5 | verified |
| S3b | Sohu repost in Chinese of S3, 25 April 2023: https://www.sohu.com/a/670185777_119573 ; and https://www.sohu.com/a/670308089_628730 | F5 | reported |
| S4 | CGWORLD, UE＆Mayaを本格採用して再起動した『ペルソナ３ リロード』, 24 April 2024: https://cgworld.jp/article/202404-cgw308-p3r.html | F6 | verified |
| S5 | ファミ通.com, GPTRACK50小林裕幸×アトラス橋野桂対談, 26 December 2024: https://www.famitsu.com/article/202412/27693 | 2.3 | verified |
| S6 | 4Gamer.net, 「ペルソナ5」橋野 桂氏インタビュー, 20 August 2016: https://www.4gamer.net/games/272/G027222/20160613013/ | F3 | verified |
| S7 | Game*Spark, UIデザインが『メタファー:リファンタジオ』の顔になったとき (GDC 2025 panel, Koji Ise), 21 March 2025: https://www.gamespark.jp/article/2025/03/21/150591.html | 2.3 | reported |
| S8 | Gematsu, "Metaphor: ReFantazio 'Awaken' trailer; 'ATLUS Exclusive' introduces Archetype job system", 7 June 2024: https://www.gematsu.com/2024/06/metaphor-refantazio-awaken-trailer-atlus-exclusive-introduces-archetype-job-system | 2.3 | reported |
| S9 | Gematsu, "Metaphor: ReFantazio details 'Fast & Squad' battle system...", 7 May 2024: https://www.gematsu.com/2024/05/metaphor-refantazio-details-fast-squad-battle-system-party-formation-gauntlet-runner-facilities-more | 2.3 | reported |
| S10 | Megami Tensei Wiki, "Credits in Persona 5": https://megatenwiki.com/wiki/Credits_in_Persona_5 | 2.4 | reported (copy of the game's credits) |
| S11 | Megami Tensei Wiki, "Credits in Persona 5 Royal": https://megatenwiki.com/wiki/Credits_in_Persona_5_Royal | 2.4 | reported |
| S12 | MobyGames: Hirokazu Tabata https://www.mobygames.com/person/342357/hirokazu-tabata/ ; Shinya Sanada https://www.mobygames.com/person/477424/shinya-sanada/credits/ ; Takahiro Kakidaira https://www.mobygames.com/person/454281/takahiro-kakidaira/ ; Mitsuru Okayasu https://www.mobygames.com/person/565889/ (stored copies, date not shown) | 2.4, F6 | reported |
| S13 | SEGA Motion Capture Studio, works list: https://mocap.sega.com/ | 2.3 | verified |
| S14 | GFD-Studio by TGE and others, commit `21ddc99496e949433828abba105ac41830e29777` (10 September 2025): `GFDLibrary/Animations/AnimationLayer.cs`, `KeyType.cs`, `Keys/PRSKey.cs`, `Animation.cs`, `GFDLibrary/Models/Model.cs`, `GFDLibrary.Rendering.OpenGL/GLModel.cs`, `GFDLibrary.Conversion.AssimpNet/AssimpNetAnimationConverter.cs`: https://github.com/tge-was-taken/GFD-Studio | 2.5 | verified (code read); reported (for the game) |
| S15 | opengfd by rirurin, commit `167739405d2e1f0520980186b7ad6fbcf3f9e559` (19 March 2026): `README.md`, `opengfd/src/anim/key.rs`, `animation.rs`, `anim_effector.rs`, `biped_ik.rs`, `timeline.rs`, `opengfd/src/effect/post_effect.rs`, `opengfd/src/kernel/graphics.rs`: https://github.com/rirurin/opengfd | 2.3, 2.5 | verified (code read); reported (for the game) |
| S16 | ShrineFox, "P5R Modding Guide (2025) #8: Models & Animations (GMD, GAP)", 25 October 2025: https://shrinefox.com/blog/2025/10/25/p5r-modding-guide-2025-8-models-animations-gmd-gap/ | 2.5 | reported |
| S17 | The Cutting Room Floor, "Persona 5/Unused Animations": https://tcrf.net/Persona_5/Unused_Animations (stored copy, date not shown) | 2.6, 2.8 | reported |
| S18 | Wikipedia, "Persona 5" (its sources include CGWORLD No. 218, 10 September 2016, and GameSpot's review, 29 March 2017): https://en.wikipedia.org/wiki/Persona_5 (stored copy of 21 December 2026) | 2.5, 2.8 | reported |
| S19 | RPCS3 wiki, "Persona 5": https://wiki.rpcs3.net/index.php?title=P5 | 2.5 | reported |
| S20 | Game Informer, "Check Out Persona 5 Royal Running At 60 FPS On Xbox Series X", 10 August 2022: https://gameinformer.com/2022/08/10/check-out-persona-5-royal-running-at-60-fps-on-xbox-series-x | 2.5 | reported |
| S21 | PPE.pl, Digital Foundry's analysis of Metaphor summarised, 9 October 2024: https://www.ppe.pl/news/353706/grafika-jak-z-ps3-i-niestabilna-animacja-na-ps5-analiza-jednej-z-najlepiej-ocenianych-gier-roku.html (video: https://youtu.be/PaF5z9J0YWQ, not watched) | 2.3 | reported |
| S22 | Atlus motion designer job advert on geeq, updated 20 October 2026: https://hr.geeq.co.jp/job/92130/ | 2.4 | reported |
| S23 | 電ファミニコゲーマー, report on Kazuhisa Wada's CEDEC+KYUSHU 2024 keynote, 25 December 2024: https://news.denfaminicogamer.jp/kikakuthetower/241225x | F7 | reported |
| S25 | 4Gamer.net, report on Kenichi Goto's GDC 2025 talk, 22 March 2025: https://www.4gamer.net/games/367/G036702/20250322011/ | 2.3 | reported |
| S26 | RPG Site, "Atlus discusses the potential of turn-based battle systems through the lens of Metaphor: ReFantazio", 28 March 2025: https://www.rpgsite.net/feature/17065-atlus-discusses-the-potential-of-turn-based-battle-systems-through-the-lens-of-metaphor-refantazio | 2.3 | reported |
| S28 | GDC Vault session page, "Developing 'Metaphor: ReFantazio' and the Potential of RPG Command Battle Systems": https://gdcvault.com/play/1035147/Developing-Metaphor-ReFantazio-and-the | 2.3 | verified (page only) |
| S29 | ryokutya2089, claim about one Metaphor character's motion capture: https://ryokutya2089.com/archives/86407 | 2.3 | unconfirmed |

Also read, with nothing usable for this topic: the Atlus recruitment page for Metaphor (https://www.atlus.co.jp/recruit/jobs/pj-metaphor-re-fantazio/), CRIWARE's Persona 5 sound interview (https://game.criware.jp/interview/persona5/), Famitsu's Metaphor interview of 23 April 2024 (https://www.famitsu.com/article/202404/3093), 4Gamer's Hashino interview of 2025 (https://www.4gamer.net/games/717/G071766/20250316001/), 4Gamer's "The Tenth Mosaic" talk report (https://www.4gamer.net/games/272/G027222/20261006012/), TechRadar on Hashino's turn-based comments (https://techradar.com/news/persona-5-director-talks-combat-systems-defends-turn-based-games), RPG Site's Soejima Q&A (https://www.rpgsite.net/interview/4887-persona-5-q-a-with-character-designer-shigenori-soejima), the Persona 5X interviews (https://news.denfaminicogamer.jp/interview/241009p/3 and /4), Dengeki and Famitsu previews of the Persona 5 Royal art book's Showtime interview (https://dengekionline.com/articles/223612/, https://www.famitsu.com/news/202403/11336834.html), Sakuga Blog on Persona 5's 2D cutscenes (https://blog.sakugabooru.com/2017/05/08/the-animation-of-persona-5/), the Megami Tensei Wiki's Baton Pass page and a Game Developer blog post on Persona 5's battles (https://www.gamedeveloper.com/design/learn-how-to-make-turn-based-battles-from-persona-5).

**This project's files** (commit `4bae6cd`, verified): `docs/research/animation/README.md`, `B10-persona-metaphor.md`, `results/A03-timing-and-spacing.md`, `results/A05-posing.md`, `results/A07-frame-rate-style.md`, `results/B02-genshin-impact.md`, `docs/research/results/11-camera-direction-turn-based.md`, `docs/research/results/12-ultimate-cinematics.md`, `docs/pipeline/authoring-animations.md`, `tools/anim/lint_recipe.py`, `tools/anim/stances/stance_relaxed.json`.

**Our own tests** (scripts and recipes in `docs/research/animation/results/B10-scripts/`; nothing in the game was changed)

| Id | Test | Limits |
|---|---|---|
| M1 | `B10KimeBasic` against `B10Control` (A03's light timing): lint for the basic moment, then `measure.py` | Recipe curves only, not built on a model, not watched |
| M2 | `ease_compare.py`: five ease words on the finishing-pose key, at frames 38 and 40 | The same |
| M3 | `B10CallPose`: lint for the light moment, then `measure.py` | The same |
