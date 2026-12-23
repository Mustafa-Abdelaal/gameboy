# B09: Character animation in Granblue Fantasy Versus and Relink

Researched and tested on 2026-12-23 against commit `4bae6cd`. Every outside source was opened on that date unless the line says otherwise. **Every frame number is at 60 frames per second** unless the line says otherwise. Seconds = frames ÷ 60.

## 1. Read this first

1. **The answer:** the two Granblue games put the same art on screen in two opposite ways. *Versus* (Arc System Works, 2020) poses every frame by hand, holds poses like TV anime and even animates capes and hair by hand with no physics. *Relink* (Cygames, 2024) starts its moves from motion capture, plays them smoothly and runs the cloth and hair in a physics system that its artists push away from realism. What both share is the part we can copy: **one timing standard for the whole cast, with each character's personality put into poses, limbs and small habits**, a clear speed class per character (fast, standard, heavy), hit stop that grows in fixed steps with the hit's strength, and per-camera fixes to faces and joints.
2. **How sure:** sure about the methods (the makers' own interviews and articles, read in Japanese and English). Sure about Versus timing patterns (frame data for 24 fighters from two community sources that agree). Fairly sure about Relink's speed classes (four numbers in one magazine article; the frame rate of those numbers is not stated). Not sure about anything inside one move, such as how many frames each pose is held in Versus, because video could not be studied here.
3. **Try first:** give every character a speed class and retime their attacks with the script in section 5.3: wind-up × 0.7 for fast fighters, × 1.6 for heavy-bodied ones, the strike itself unchanged. Both tested variants of A03's heavy slash pass lint with no faults.

**Marks.** **verified** = I read the original page or file, or ran the measurement or test myself (then it says *measured* or *tested*). **reported** = someone else says so, or I read a press report of a talk. **guess** = my judgement; test it. Codes such as S3 and M1 are listed in section 7.

**What other reports own.** Frame counts and ease words in general: A03. Held frames against smooth motion: A07 (it covers Guilty Gear Xrd's stepped poses in depth). Impact: A08. Star Rail: B01. Genshin: B02. Arc System Works' other games: B08. Ultimates (Skybound Arts) and cut-ins: F01-F06. This report owns *what Versus and Relink do and what we can copy from them*.

## 2. Findings

### 2.1 Words used here

| Word | Meaning |
|---|---|
| **Frame** | One picture out of 60 in a second |
| **Versus** | *Granblue Fantasy Versus* (2020), a fighting game made by Arc System Works for Cygames. *Versus: Rising* (2023) is its updated version |
| **Relink** | *Granblue Fantasy: Relink* (2024), an action RPG made by Cygames' Osaka studio |
| **Hand keying** | An animator setting each key pose by hand |
| **Motion capture** (mocap) | Recording a real actor's movement and putting it on the 3D character |
| **Limited animation** (Japanese コマ打ち) | The TV anime habit of showing few poses and holding each for several frames |
| **Full frames** (フルコマ) | A new pose on every frame, the opposite of limited animation |
| **MotionBuilder** | Autodesk's animation program, used by Relink's animators. **HumanIK** is its system that lets one skeleton drive another |
| **Rig** | The skeleton (bones) inside a model, plus the controls an animator uses to move it |
| **Skinning** | Tying each part of the model's surface to the bones that move it |
| **Shader** | The small program that decides the colour and light of each pixel of a model |
| **Frame data** | Fighting-game players' tables of how many frames each part of a move lasts |
| **Helper joint** (補助骨) | An extra bone that moves by itself when a main bone moves, to keep the skin's shape (a bulging muscle, a cape that does not cut into the body) |
| **Universal mesh** | One shared base body that every character model starts from. Relink has one for men and one for women |
| **Swing parts** (揺れもの) | Cloth, hair, ribbons and capes that swing after the body moves |
| **Guide motion** | Relink's name for keying the bones of a swing part by hand and blending that with the physics result, to fix one bad pose |
| **Smear** | A stretched shape that shows fast movement in one frame |
| **Startup** | In fighting-game frame data: the frame on which the hit first lands, counted from the button press |
| **Active** | The frames during which the hit can land |
| **Recovery** | The frames after the active ones until the fighter can act again |
| **Attack level** | Versus' number (1 to 5) that sets how long the hit stop and the reaction last |
| **Hit stop** | The few frames where attacker and target freeze when a hit lands |
| **Hitstun** | The frames after hit stop during which the target is stuck in its hit reaction |
| **Auto combo** | Versus' easy chain: press the same button again and again to get a fixed 3-hit string |
| **Skybound Art** (奥義) | Granblue's ultimate attack; belongs to the separate cinematic topic |

### 2.2 Who made what

- **Versus:** Arc System Works made the 3D models, the technical work and the scenes; Cygames supervised the direction. **verified** (Fukuhara, Unreal Engine interview [S1]). It runs at 60 frames a second. **verified** (Ambe, Famitsu [S2]); "GBVS runs at 60fps on both PS4 and PS4 Pro" **reported** (Fukuhara to GamingBolt [S3]).
- **Relink:** made in house by Cygames after "the major switch from a third-party developer". **verified** [S4]. The team "remade the game engine and started from scratch with our graphics tools". **verified** [S5]. Gameplay on PS5 runs at 60 frames a second in performance mode and 30 in fidelity mode; PS4 runs at 30. **reported** [S6]. The cutscene team says the game "moves at 30 frames a second in full frames" (秒間30フレームのフルコマ). **verified** [S7]

### 2.3 Versus: every frame by hand, cloth included

**F1. Limited animation on purpose.** Cygames' director Tetsuya Fukuhara chose Arc System Works because of "the wonderful limited animation and art style created in Guilty Gear Xrd". He explains the trade: "you can use 3D physics to create something like a moving cape, but with limited animation you can add cool movements and silhouettes one frame at a time, though this does take a little bit more time to create." **verified** [S1]

**F2. Capes and hair are hand-keyed, with no physics engine.** Asked about costume changes, Fukuhara said Versus animates "capes and hair" for a showy, anime-like look (ケレン味のあるアニメ的表現) "without a physics engine, by hand, one by one" (いわゆる物理エンジンなどは使わずに、ひとつひとつ手付けでアニメーションさせている). So a new costume means remaking every motion, which costs as much as a new character. **verified** [S8]

**F3. Looks hand-drawn, changes with the angle.** Art director Hideaki Sawada: the models were made "so that facial expressions and body movements are drawn differently depending on the motion and the angle", and the team aimed for "a crookedness as if drawn by hand" (手描きであるかのようないびつさ). **verified** [S1]

**F4. Faces fixed shot by shot.** Percival's face "broke a little when he turned diagonally", so the team "adjusted the eye and nose positions for every cut" (カットごとに目や鼻の位置を調整). Cygames still asked for retakes. **verified** [S2]

**F5. Personality lives in small motions.**
- Percival walks with his chin up, "with a king's dignity", and looks displeased when defeated. **verified** [S2]
- Gran "fights like a teenager; his kicks are unpolished, and he has a self-taught sword fighting style. Katalina is a strict swordswoman, so she doesn't use martial arts like punches or kicks." **verified** (Fukuhara, Cygames Magazine [S9])
- Arc System Works often rearranged attack motions and invented new attacks; many small touches were their ideas. **verified** [S10]

**F6. Reuse a reaction for a new effect.** A move that frightens the opponent reused an existing knock-down motion where the fighter falls on their bottom. **verified** [S2]

**F7. Hit stop on the long side.** Lead battle planner Kazutoshi Sekine: Versus "is not a game that is centered around continuous combos, so we set the hit stop to be on the longer side overall", at "the maximum threshold without losing the sense of speed". **verified** [S1]

**F8. Camera zooms only where they help.** One of Percival's moves pulls the camera in when it hits up close, and his self-buff changes the staging, but "too much staging makes the fight hard to see". **verified** (Sekine, Famitsu [S2])

**F9. The bones are easy to add to.** Lead modeler Souichi Kawasaki: in Unreal Engine "it is easy to update model data, such as adding bones, and the existing data will largely not be affected". **verified** [S1]. How many bones Versus uses, and whether it scales bones like Guilty Gear Xrd does (A04), was not found.

### 2.4 Versus: what the frame data shows

The community frame-data tool GBVS-FrameTool stores startup, active and recovery frames for all 24 fighters of the original Versus (data last changed August 2022; the game version is not stated). **reported** (community counts [S11]). A Japanese frame-data wiki gives the same numbers for the four fighters I compared (Gran, Lancelot, Vaseraga, and Gran in Rising). **reported** [S12]. The counts and ratios below are my own calculation. **verified** ([M1], scripts in `B09-scripts/`)

**F10. One timing standard for the whole cast.**

| Move | Startup (hit lands) | How many of the fighters share it | Recovery |
|---|---|---|---|
| Close light | **5** | 18 of 23 (the rest 6-7) | 6 for 19 of 23 |
| Close medium | 6 | 14 of 23 (the rest 7-8) | 12 (9 to 16) |
| Close heavy | 9 (7 to 15) | spread | 18 (12 to 21) |
| Auto combo, hit 2 | **9** | **24 of 24** | 15 for 22 |
| Auto combo, hit 3 | **12** | **23 of 24** | 18 for 23 |
| Pre-jump | 4 | 22 of 24 | |
| Backdash (whole move) | 22 | 15 of 24 (17 to 26) | |

So the light and the 3-hit chain are almost a fixed template; only the heavy button spreads out. **verified** [M1]

**F11. The body's weight shows most on the heavy button.**

| Fighter (body) | Close light | Close heavy | Ratio heavy ÷ light |
|---|---|---|---|
| Lancelot (quick swordsman) | 5 | 7 | 1.4 |
| Gran, Djeeta (standard) | 5 | 8 | 1.6 |
| Ladiva (big wrestler) | 6 | 12 | 2.0 |
| Vaseraga (big scythe) | 7 | **15** | 2.1 |
| Median of 23 | 5 | 9 | **1.8** (1.4 to 2.1) |

Per fighter, the close heavy's recovery is **3.0 times** the close light's and its whole move **2.4 times** as long. **verified** [M1]. Vaseraga's heavy is about twice Gran's (15 against 8); his light is 1.4 times (7 against 5).

**F12. The chain grows towards its last hit.** Gran's auto combo: hits land at 5, then 9, then 12 frames after each press, and the recovery grows 6, 15, 18. The last hit's startup is **2.4 times** the first's and its recovery **3 times**. The whole cast shares these numbers (F10). **verified** [M1]. Genshin's chains show the same shape (B02: last hit 2.0 times later, 2.6 times the rest).

**F13. Hit stop and reaction grow in steps of 2 frames.** On the ground, by attack level: **reported** (frame-data wiki notes page [S13]; the page does not say which version)

| Attack level | 1 | 2 | 3 | 4 | 5 |
|---|---|---|---|---|---|
| Hit stop | **8** | 10 | 12 | 14 | **16** |
| Hitstun (reaction after the stop) | 14 | 16 | 18 | 20 | 22 |
| Extra stun on a counter hit | +2 | +2 | +4 | +8 | +12 |

- Exceptions: the heavy attacks of the big fighters stop longer: Vaseraga 22-24, Siegfried 20, Ladiva 20. A "big counter" stops for 35. **reported** [S13]
- In the frame tool the close light is level 1 for 21 of 23 fighters, the close medium level 3 for 22 of 23, the close heavy level 5 for all 23, and the chain's second and third hits levels 3 and 4 for all 24. **verified** [M1]. So a light stops for 8 frames and a heavy for 16, twice as long, and a heavy-bodied fighter's heavy for up to 24.
- Our game's freeze is 6 (light), 12 (heavy), 16 (critical) and 20 (kill) frames (A03 F6). Versus' light is 2 frames longer.

### 2.5 Relink: motion capture, then artists push it

**F14. Built from motion capture, finished by hand.** Each character's Skybound Art "is based on motion capture, which an animator then polishes and finalizes in MotionBuilder". "Actions other than Skybound Arts are also created based on motion capture", but some cannot be captured: "for air movements such as the air spin slash, only the initial jump and the finishing motion of landing and slashing are recorded in motion capture, and an animator adds the main air spin slash movement." **verified** (Autodesk interview with the lead character animator Yasui and others [S14]; Japanese original [S7])

**F15. Fast iteration.** "For short actions, you can create temporary data from the capture in as little as 15 minutes." MotionBuilder's takes let the team keep a connected combo, with its start, loop and end, in one scene. **verified** [S7], [S14]. Combo tables were written in meetings of director, planners, engineers and motion staff, sometimes with rough motions made the same day; for a character's attack motions, prototyping took about **2 to 6 months** and polish **5 to 7 months**. **verified** (CGWORLD [S15])

**F16. Mocap for personality too.** For Cagliostro, a character whose appeal is being "cute", the team studied reference material and "made full use of motion capture" (モーションキャプチャもフルに活用) to find her poses. **verified** [S15]. The game director "personally attended every motion capture session". **verified** (Automaton interview with Sanshiro Hidaka, 2026 [S16])

**F17. Same system numbers, different poses.** "Walk, run, jump and the other basic actions show each character's personality in their poses, but there is almost no difference in the system", and attack motions carry most of the feel. Jump height, running speed, the distance of the combo's first step and knock-back distance were kept close across characters. Run cycles were built for Gran, a small character (Yodarha) and a big one (Gandagoza), and the sizes in between were worked out from those. **verified** [S15]
- Jump height is set by the system, so the big Gandagoza only *looks* higher and cannot reach places others cannot. **verified** [S15]
- **Small characters lunge further:** Charlotta and Yodarha get a bigger first-hit movement, so their first hit lands at the same distance as Gran's or Gandagoza's. **verified** [S15]
- The team built standard idle and walk frameworks first and fitted each character into them; for the new characters of the 2026 expansion *Endless Ragnarok* it broke them on purpose: the heavy Gallanza got a clunky dodge instead of a roll, because "there's no way he'd roll so gracefully". **verified** [S16]

**F18. Speed classes by the first hit.** "The number of frames to the first hit is 17 for Gran, 12 for Lancelot, 27 for Siegfried and 25 for Vane." **verified** [S15]. Lancelot is the game's fast reference and Siegfried its heavy one. **verified** [S15]. As ratios to Gran: Lancelot **0.71**, Vane **1.47**, Siegfried **1.59**. **verified** (my arithmetic). The article does not say whether these are frames at 60 or 30 a second; the ratios hold either way.

**F19. Remove the hitch at a jump's start.** The jump used to have a clearer anticipation, but "when you press jump while running, it looks as if it stops for a moment". The team changed the jump's start pose to a crouch and tuned the momentum to reduce the stop. **verified** [S15]

**F20. Many attacks, told apart by small angles.** Narmaya has the game's most attack motions, **47**. In her sheathed stance every slash is instant and always "left to right", so the team told them apart by the angle of the sheath, the body's direction and the slash's angle. **verified** [S15]

**F21. A whip needs clean rotations.** Feri's whip must have its rotation values keyed "cleanly", or under the *slow* status effect "frames between keys that were never planned" show and the whip looks warped. **verified** [S15]. The same risk applies to any slowed-down playback (B02's 1 % slow-down hit stop).

### 2.6 Relink: the model, rig and face

**F22. Helper joints, seven kinds.** Skeletons are built and skinned in Maya, helper joints are added, then everything goes to MotionBuilder for the rig. Helper joints "move automatically with the driving bones", at run time in the engine as well as in the art tools, and there are **seven ways** to drive them. They sit in the joints, in capes and armour (Katalina) and at the roots of long hair (Narmaya), avoid the skin cutting into itself and cut animation work. **verified** [S14], [S17]. They are linked "not only to push-out but also to scale", to show volume on the inside of a bend. **verified** [S17]. A second layer of joints under the helpers lets the motion team fix clipping themselves. **verified** [S14]
- The rig had to cover sitting on the knees, crossed arms, crossed legs and sitting cross-legged; helper joints keep the thighs and calves from sinking into each other when the knee bends. **verified** [S17]
- Bone budgets are set per category: playable characters and bosses get plenty, crowds of NPCs and small enemies few. No number is given. **verified** [S17]
- Each model is about 100,000 polygons and took about 7 months. **verified** [S17]

**F23. Faces change shape with the camera.** "The face is automatically adjusted by camera angle so it reads closer to the illustration": seen from below, the puffed cheeks are reduced, and the ear position, brow shape, the wide look between the eyes and the jaw are adjusted. **verified** [S17]. Earlier the team said: "we move their joints so that the model looks as good as it can from that angle". **verified** [S4]. Shaders also change the lighting on the nose and the rim light by the face's direction. **verified** [S5]

**F24. Faces in cutscenes: capture, then a little "limited".** Cutscene faces were captured with the iOS app MocapX so they match the captured bodies, then brows and expressions were adjusted in Maya. Because the game runs "in full frames", anime-style exaggeration stands out. The team skipped some mouth frames, "like in Limited", where both rows of teeth would show, but did not make the whole lip sync limited, because "it would not match the body motion". Hand-keyed limited animation for faces was considered and dropped because it could not carry "subtle changes of expression and tempo". **verified** [S7], [S14], [S18]

**F25. Skybound Art faces are built at run time.** A base expression is *added to* (not overwritten), one mouth shape per vowel is made for the cut-in camera, and only two "transition mouths" exist, "a" and "i"; "u", "e" and "o" pass through "a", because too many in-between shapes make the mouth flail. A "lingering mouth" holds after speech. **verified** [S15]. The cinematic topic (F05) owns this.

### 2.7 Relink: swing parts and smears

**F26. Fewer joints, better collisions.** Many swinging parts cost performance, so the team reduced the joints in them; with too few joints the cloth cuts into the body, so they reworked the collisions and rebuilt the tool that makes swing parts. **verified** [S5]

**F27. Physics pushed toward the illustration.** The rigging lead Kanda: "Sometimes we would emphasize the swaying of hair or clothing, or at high speeds we would incorporate parameter controls to make the swaying objects behave as if they were in zero gravity." The engineers copied an idea from Maya's cloth simulator (nCloth), the "wind shadow": the wind gets weaker when the body faces along the wind, so long hair does not break when a character turns their back to it. A test room checked every character's swing parts in six wind settings, from no wind to strong mountain gusts. **verified** [S14]

**F28. Guide motion fixes what physics cannot.** Where a parameter change was not enough, the team "applied animations directly to the skeleton of the moving parts" and blended them per case, for example on Narmaya's victory pose; they also blended "hand-animated jiggle with the simulation". **verified** [S14]. In cutscenes they run the physics on the real game, export the result, fix it in the art tool, and a merge tool keeps the fixes when the body animation changes later. **reported** (CEDEC 2024 talk, as reported by 4Gamer [S19])

**F29. The smear is the weapon itself, bent.** At the end of a combo the weapon leaves an afterimage along its path. "This is not an effect: the weapon is deformed on the model." The weapon mesh is cut into pieces so the afterimage looks smooth, and a MotionBuilder rig lets the animator set "the timing of how many frames the afterimage follows". Kanda: "you could pause it at any frame, and the image would still look coherent." **verified** [S7], [S14]

### 2.8 Hands, idle, hit reactions, return: what was not found

- **Hands:** no source on how either game poses hands or grips.
- **Idle:** no frame counts for either game. Relink built a shared idle framework first (F17).
- **Hit reactions:** Versus' reaction lengths come only from frame data (F13). Relink kept knock-back distance similar across characters (F17); no frame counts were found.
- **Return to place:** neither game has a turn-based return. Versus' backdash, the nearest move, lasts 22 frames for most fighters (F10).
- **Bone scaling:** Relink's helper joints scale (F22). Whether Versus scales bones, as Guilty Gear Xrd does (A04), was not found.
- **Camera cheats in ordinary moves:** Versus pulls the camera in on some close hits (F8); Relink reshapes faces by camera angle (F23). Nothing else was found.
- **Swapped meshes:** Rosetta's thorns were first several models mixed in one motion and were later merged into one model to save drawing cost. **verified** [S15]. Nothing was found for Versus.
- **Held frames inside a Versus move:** not found. Forum posters guess "about 12 poses a second" or "15" for intros. **reported** (Steam forum posts [S20]). These are guesses by players, not measurements.

### 2.9 What a one-person project can copy, ranked by gain for the effort

| Rank | What | Effort | Gain | Mark |
|---|---|---|---|---|
| 1 | One timing table per move type for the whole cast; personality only in poses and limbs | Write the table once | Every new character is consistent; the small model has fewer choices to get wrong | verified for both games |
| 2 | Speed class per character: wind-up × 0.7 / 1 / 1.6, strike unchanged (section 5.3) | One script run per attack | Lancelot-style quick and Siegfried-style heavy fighters read at a glance | tested in lint; verified ratios |
| 3 | Hit stop in fixed steps by strength, heavy-bodied heavies a step or two longer | Change numbers in `feedback.tres` | Hits rank by strength without new clips | reported for Versus; guess for our numbers |
| 4 | A personality line per character: which limbs they attack with, how they walk, how they lose | A few sentences in the moveset plan | Characters stop sharing generic moves | verified |
| 5 | Check every attack from the fixed battle camera and fix the head and neck for that view | One picture strip per move | No ugly face angles on screen | verified method |
| 6 | Real clips for take-off and landing, recipe only for the impossible middle | Uses our existing "joined parts" tools | Air moves keep real weight at both ends | verified method |
| 7 | Small characters lunge further so every first hit lands at the same distance | One hips offset per body size | Short characters do not swing at air | verified |
| 8 | Crouched start pose for jumps and dashes from a run | One key | No "stop for a moment" before a dash | verified |
| 9 | Swing parts: lower gravity during the fastest frames, weaker wind along the body | Spring-bone settings by clip phase (code) | Capes and hair look drawn, not dragged | guess for our implementation |
| 10 | Reuse reaction clips for status effects (fear = a fall onto the bottom) | Pick an existing clip | More variety for free | verified |
| 11 | Weapon smear by bending the weapon | Needs a weapon with its own bones | Strong finisher look | verified method; costly for us |
| 12 | Hand-keyed capes and hair, Versus style | Every motion keyed twice | A drawn look | verified; far too costly for us |

## 3. Rules table

"Lint" is `python3 tools/anim/lint_recipe.py <recipe.json> --moment <moment>`. "Retime" is `python3 docs/research/animation/results/B09-scripts/retime_class.py`. Versus and Relink numbers come from fighting or action games; where a number is our adaptation, the mark says so.

| Rule (an instruction) | Numbers (frames at 60 fps, degrees, metres) | Which moves | How to check it (script or eye) | Source | Mark |
|---|---|---|---|---|---|
| Use one timing table per move type for every character; change poses, not times | Basic contact and strike from A03 for everyone in a speed class; only rule 2 changes them | All attacks, idle, run, jump | Script: contact frames of all characters' basics differ only by their class factor | F10 [M1], F17 [S15] | verified for both games; guess for our use |
| Give each character a speed class and scale only the wind-up and wait | Fast × 0.7, standard × 1.0, heavy-bodied × 1.6 (Relink 12 : 17 : 27; Versus heavies 7 : 8 : 15). Strike stays 4 (basic) or 5 (heavy) frames | Basic, light, heavy | Retime, then lint. Contact frame ÷ standard contact ≈ the factor | F11, F18 | verified ratios; tested in lint; guess for the look |
| Let body weight show more on heavy moves than on light ones | Heavy-bodied basic × 1.3-1.5, heavy × 1.6-1.9 (Vaseraga light 1.4 ×, heavy 1.9 × Gran) | Basic vs heavy of big characters | Script: compare the two factors | F11 [M1] | verified for Versus; guess for our use |
| Make the heavy's strength visible in the rest, not only the wind-up | Recovery after contact ≈ 3 × the light's; whole move ≈ 2.4 × (Versus median) | Basic vs heavy | Script: frames after contact, compared | F11 [M1] | verified for Versus; our pace budget may cap it (section 6) |
| In a 3-hit chain, each hit comes later and rests longer | Startup 5 : 9 : 12, recovery 6 : 15 : 18 (last ≈ 2.4 × and 3 × the first) | Multi-hit basics and finishers | Script: gaps between hit marks grow; A03's 12-24 frames between contacts still apply | F12 [M1] | verified for Versus; guess for our use |
| Step the hit stop by strength, 2 frames per level | Versus: 8, 10, 12, 14, 16. Ours today: light 6, heavy 12, critical 16, kill 20. Option: light 8 (4 in the file's 30ths) | All hits | Read `content/presentation/feedback.tres` (30ths of a second) | F13 [S13], F7 [S1] | reported; guess for the change |
| Give a heavy-bodied character's heavy a longer hit stop | +4 to +8 frames over the normal heavy (Versus 20-24 against 16) | Heavies of big characters | Read the move's feedback value | F13 [S13] | reported; guess for our use |
| Keep the hit stop long, not short, in a game without fast combos | Choose the long end that still feels quick: Versus chose it on purpose | All hits | Eye: does the hit read? Does the turn still feel quick? | F7 [S1] | verified |
| Let the reaction run after the stop, longer for stronger hits | About 14 frames after a light stop, 22 after a heavy one, then the target may act | Light and heavy hit reactions | Lint `--moment light_hit` / `heavy_hit`; frames from hit to settle | F13 [S13] | reported; guess for our use |
| Write one personality line per character before posing anything | Which limbs attack (a strict swordswoman never punches or kicks; a self-taught teen kicks roughly), the walk (chin up for a proud king), the defeat (displeased) | Whole moveset | Eye: read the line, then the picture strip; every move obeys it | F5 [S2], [S9] | verified |
| Tell similar attacks apart by small angles when the timing must stay the same | Change body direction, blade angle and the weapon's rest angle by 15-30° between moves | Characters with many similar slashes | Eye: picture strip of contact poses side by side | F20 [S15] | verified for the method; guess for the degrees |
| Build shared idle and walk frameworks, then break one on purpose when the body demands it | Big, heavy characters: no rolls; a clumsy step or stumble instead | Dodge, idle, walk of heavy characters | Eye: would this body really move like that? | F17 [S16] | verified |
| Make small characters lunge further so every first hit lands at the same distance | Extra forward hips travel on the first hit ≈ the difference in arm and weapon reach | First hit of small characters | Script: weapon tip or hand position at contact, compared across characters | F17 [S15] | verified for the method; guess for the size |
| Keep run speed and jump height the same for every body; let only poses differ | Same distance per second, same jump height | Run, dash, jump | Script: hips travel per frame and top height | F17 [S15] | verified |
| Start a jump or dash from a run with a crouched pose, not a still anticipation | Crouch key on the first frames; no frames where the hips stand still | Dash-in, jump, leap attacks | Script: no run of frames with hips speed near 0 between run and jump | F19 [S15] | verified for the method; guess for our use |
| For moves a body cannot do, keep real clips for take-off and landing and pose only the middle | Real clip ends; recipe middle part | Air attacks, flips | Eye: picture strip; script: the joins (A09) | F14 [S14] | verified for the method |
| Check every move from the battle camera and fix the face's outline there | Low camera puffs cheeks: lift the chin or turn the head a few degrees; nudge the eyes and nose if the face uses bones | Every move, above all held poses | Eye: picture strip from the battle camera | F4 [S2], F23 [S4], [S17] | verified for the method; guess for the degrees |
| When a long prop spins, key its rotations cleanly | Turns under 180° between keys; no flips between keys | Whips, chains, spinning weapons | Lint "turns ... in one frame"; eye at 10 % speed | F21 [S15] | verified for the method |
| Push swing parts towards the drawing: more sway, less gravity in the fastest frames | During the strike: gravity down (e.g. to a fifth), sway up; wind weaker when the body faces along it | Cloth, hair, capes | Eye: picture strip at contact; nothing hides the weapon | F27 [S14] | verified for the method; guess for the numbers |
| Fix a bad cloth pose by blending a keyed pose onto the cloth bones | Blend only on hero poses (contact, closing pose) | Victory, closing poses, emotes | Eye: picture strip | F28 [S14] | verified for the method |
| Reuse a reaction clip for a status effect | Fear = the fall onto the bottom; stun = the stagger loop | Status effects | Read the moveset plan | F6 [S2] | verified |
| Keep the body smooth; skip frames only in the mouth | Lip sync: drop frames where both rows of teeth show | Faces in cut-ins and cutscenes | Eye: frame by frame on the mouth | F24 [S14] | verified |
| If a weapon has its own bones, bend it along its path on the finisher | Afterimage lasts a few frames after contact; every frame must look right when paused | Finishers with blades | Eye: pause on each frame of the smear | F29 [S14] | verified for the method; no frame count given |

## 4. Symptoms table

| What looks wrong | Likely cause | Fix |
|---|---|---|
| All characters feel the same | Same poses and limbs for everyone | Keep the timings, change the poses: a personality line per character (section 3) |
| Characters feel inconsistent, some basics drag | Each recipe got its own invented timing | One timing table per move type; only the speed-class factor changes it |
| A quick character still looks slow | Its wind-up is standard length | Wind-up × 0.7 with the retime script; the strike stays the same |
| A huge character swings like a standard one | Wind-up and hit stop the same as everyone's | Wind-up × 1.6 on heavies (× 1.3-1.5 on basics) and 4-8 more frames of hit stop |
| The heavy feels like a longer basic | Only the wind-up grew | Let the rest after contact grow too (Versus: about 3 ×), inside the pace budget |
| Light and heavy hits feel alike | Hit stop barely differs | Step the stop: about 8 and 16 frames, two levels apart |
| The hit feels weak in slow-motion but fine at full speed | A short stop, rushed | Choose the long end (Versus does on purpose) |
| A short character's first hit misses the target | Same lunge for every body | Add forward hips travel on the first hit |
| A pause before the dash-in after a run | A still anticipation pose | Start from a crouch, keep the hips moving |
| The face looks wrong only in battle | Posed in front view, seen from below | Check from the battle camera; lift the chin or turn the head a little |
| A whip or chain warps when slowed | Bad rotations between keys | Key rotations cleanly; no flips over 180° |
| The cape lags like wet cloth in a fast strike | Realistic physics | Lower its gravity during the strike; more sway |
| Long hair breaks when the character turns its back | Wind pushes straight into the body | Weaken wind when the body faces along it |
| A victory pose has cloth cutting the body | Physics left alone on a still pose | Blend a keyed cloth pose on that pose |
| Thinned frames look like lag | Smooth clip shown stepped | Do not: Relink keeps full frames; Versus poses every held frame by hand (A07) |

## 5. Worked examples

### 5.1 A Versus close heavy and auto combo, frame by frame (Gran)

From frame data. **reported** [S11], [S12]. A move's whole length is startup - 1 + active + recovery.

| Move | Wind-up (frames before the hit) | Hit lands | Hit can land for | Recovery | Whole move | Hit stop on hit (level) | Target stuck after the stop |
|---|---|---|---|---|---|---|---|
| Close light | 1-4 | **5** | 3 frames (5-7) | 6 (8-13) | 13 | 8 (level 1) | 14 |
| Close medium | 1-5 | **6** | 3 | 12 | 20 | 12 (level 3) | 18 |
| Close heavy | 1-7 | **8** | 4 (8-11) | 18 (12-29) | 29 | 16 (level 5) | 22 |
| Chain hit 2 | 1-8 after the press | **9** | 3 | 15 | 26 | 12 (level 3) | 18 |
| Chain hit 3 | 1-11 after the press | **12** | 4 | 18 | 33 | 14 (level 4) | 20 |
| Skill "Reginleiv" (light version, a sword wave) | 1-14 | **15** | travels for 51 | | 46 | | |

What it shows: the wind-up is short in a fighting game and grows slowly (5, 8; 5, 9, 12), the rest grows fast (6, 18; 6, 15, 18), and the stop doubles from light to heavy (8 to 16). On screen with the stop, Gran's close heavy takes 29 + 16 = 45 frames. Big Vaseraga's close heavy lands at **15** with 21 frames of recovery and stops for 22-24. **reported**

### 5.2 Relink's speed classes (first hit of the combo)

**verified** [S15]. Frame rate not stated in the source.

| Character | Role | First hit lands | Ratio to Gran |
|---|---|---|---|
| Lancelot | Fast reference | 12 | 0.71 |
| Gran | Standard (the hero) | 17 | 1.00 |
| Vane | Heavy weapon | 25 | 1.47 |
| Siegfried | Heavy reference | 27 | 1.59 |

### 5.3 Speed classes for our game (tested)

This keeps A03's heavy slash exactly (the same poses, the same 5-frame strike, the same follow-through) and changes only when the wind-up and wait happen. For the heavy-bodied version, 12 frames come out of the hold after the follow-through so the clip stays inside the heavy pace budget (`docs/art/target.md`: 2.5-3.0 s for the whole heavy turn).

```
python3 docs/research/animation/results/B09-scripts/retime_class.py A03Heavy.json B09HeavyFast.json --contact 45 --strike 5 --factor 0.7 --name B09HeavyFast
python3 docs/research/animation/results/B09-scripts/retime_class.py A03Heavy.json B09HeavyBig.json --contact 45 --strike 5 --factor 1.6 --trim-hold 12 --name B09HeavyBig
```

(`A03Heavy.json` is the complete recipe in A03 section 5.)

| Key pose | What the body does | Ease | Fast (× 0.7) | Standard (A03) | Heavy-bodied (× 1.6) |
|---|---|---|---|---|---|
| Stand | Relaxed stance | | 0 | 0 | 0 |
| Wind-up | Right arm up and back, hips turned 22° away and 9 cm back | `out` | 18 (hips 16) | 26 (hips 24) | 42 (hips 40) |
| Wait | Same pose, creeping a little further | `inout` | 28 | 40 | 64 |
| **Contact** | Arm across the front, hips 20 cm forward; the game freezes here | `in` | **33** | **45** | **69** |
| Follow-through | Arm past the body; hips turn 14° more | `out` | 42 | 54 | 78 |
| End of the hold | Same pose with a slight drift | `inout` | 70 | 82 | 94 |
| Home | Standing (hips); head and arms arrive 2-4 frames later | `inout` | 109 | 121 | 133 |
| *Clip length* | | | *115 (1.92 s)* | *127 (2.12 s)* | *139 (2.32 s)* |
| *Suggested freeze* | | | *12* | *12* | *16-20* |

**Tested** [M2]: lint `--moment heavy` gives **0 FAIL, 0 WARN** for all three. The script moves every key with the arm beat it belongs to, so the hips still lead by 2 frames and the back by 1 at every beat (checked in the files). The strike is still 5 frames, so A03's measured hand speed is unchanged. **Not built on a model or watched**, because Godot is not installed here. The two finished files are `B09-scripts/B09HeavyFast.json` and `B09-scripts/B09HeavyBig.json`; save one as `pipeline/<id>/recipes/<Name>.json` to try it on a character.

**For a basic attack:** run the same script on A03's light basic with `--contact 26 --strike 4`, factor 0.7 for fast or 1.4 for heavy-bodied (rule 3). Watch the basic pace budget (1.6-1.8 s for the whole turn, dash included); a heavy-bodied basic may need `--trim-hold` too.

## 6. What is unknown or disputed

- **Held frames inside a Versus move.** The makers confirm limited animation and hand keying (F1, F2) but no source gives frames per pose for Versus. Players guess 12 or 15 poses a second [S20]; these are not measurements. A07 has Guilty Gear Xrd's real hold lists. Video could not be studied here: YouTube is blocked for this machine, and the Dustloop wiki (with its move pictures) refused both the web reader and the browser.
- **Smears in Versus.** Not found. Relink's is documented (F29).
- **Relink's frame rate for F18.** The magazine gives frames without a rate. PS5 performance mode is 60 [S6], and the cutscene team speaks of 30 "full frames" [S7]. The ratios are safe; the absolute numbers are not.
- **Versus data version.** The frame tool's data dates from October 2021 to August 2022 and does not name a game version; the hit-stop table's page does not say whether it is Versus or Rising. Two community sources agree on the four fighters I compared. Numbers may differ by a frame after balance patches.
- **Fighting-game numbers in a turn-based game.** Versus' wind-ups are 5 to 15 frames because players must react; ours are 26 to 60 (A03). Copy **ratios and steps**, not the absolute wind-ups. The hit stop and hitstun numbers transfer better, because they are about reading the hit, not about reaction time (**guess**).
- **The rest ratio and our pace budget pull apart.** Versus' heavy rests 3 times as long as its light, Genshin's last hit 2.6 times (B02). A03's tested light and heavy rest 54 and 82 frames after contact (1.5 times). Where they disagree, keep A03's budget (**guess**, same choice as B02).
- **Bone counts and bone scaling in Versus.** Not found. That Versus inherits Xrd's bone scaling is a **guess**.
- **How the Relink cloth parameters are set.** "Zero gravity at high speed" and "weaker wind along the body" are verified ideas with no numbers. Our spring bones (`*_cloth.tres`) could try the idea; the "a fifth of the gravity" in the rules table is a **guess**.
- **Hands, idle frame counts, hit reaction frames in Relink, the return to place.** Not found (section 2.8).
- **Who made Relink's early version.** The makers say only "a third-party developer" [S4]. That it was PlatinumGames is widely reported but was not checked here.
- **Not opened:** Dustloop (refused), YouTube and all video (blocked), the CGWORLD print issue's pages on enemy motion and effects (only the web excerpt was read), CGWORLD's part 2 (world art, not motion), the Cygames Magazine 2026 art retrospectives (about illustrations), the CEDEC 2024 programme pages (refused).

**Corrections to our files**

| Where | Says | What is true | Mark |
|---|---|---|---|
| The research brief (every B file, "The project") | A recipe "cannot yet ... set easing per key" | Recipes can set easing per key with ease words, including `hold` (`docs/pipeline/authoring-animations.md`, "Easing") | verified |
| `first-pass/anime-games.md`, Versus | Faces fixed "for that particular shot" | Right: the eye and nose positions were adjusted cut by cut, and Cygames still asked for retakes | verified [S2] |
| `docs/art/target.md` | "brief 2–3 frame hit-stop (freeze-frame) on heavy blows" | Versus uses 16 frames for a heavy and up to 24 for a big fighter's; our own heavy is 12. A03 already flags this gap | reported [S13] |

## 7. Sources

All opened on 2026-12-23 unless the line says otherwise. "verified" means the original page was read; "reported" means someone else collected or summarised it.

**Outside sources**

| Id | Source | Used for | Mark |
|---|---|---|---|
| S1 | Unreal Engine, "Inventive combat in 'Granblue Fantasy: Versus' combines accessibility with new layers of depth", interview with Fukuhara (Cygames), Sawada, Kawasaki, Kazuhito, Sekine and Ambe (Arc System Works), 8 June 2020. English: https://www.unrealengine.com/en-US/developer-interviews/inventive-combat-in-granblue-fantasy-versus-combines-accessibility-with-new-layers-of-depth . Japanese: https://www.unrealengine.com/ja/developer-interviews/inventive-combat-in-granblue-fantasy-versus-combines-accessibility-with-new-layers-of-depth | F1, F3, F7, F9 | verified |
| S2 | Famitsu, "アークシステムワークス開発スタッフの『グラブル』愛がすごい！", interview with Ambe, Sawada and Sekine (Arc System Works), 10 February 2020: https://www.famitsu.com/news/202002/10191907.html | 2.2, F4, F5, F6, F8 | verified |
| S3 | GamingBolt, "Granblue Fantasy: Versus Interview – Fight and Flight", Fukuhara: https://gamingbolt.com/granblue-fantasy-versus-interview-fight-and-flight | 2.2 | reported |
| S4 | Cygames Magazine, "A Breakdown of Granblue Fantasy: Relink's Graphics – Part One: Aiming for Perfection from All Angles", 14 December 2020: https://magazine.cygames.co.jp/en/archives/922927098/ | 2.2, F23 | verified (read in a browser) |
| S5 | Cygames Magazine, "... Part Two: Capturing the Granblue Spirit in Motion", 14 December 2020: https://magazine.cygames.co.jp/en/archives/1311813507/ | 2.2, F23, F26 | verified (read in a browser) |
| S6 | Sportskeeda, "Granblue Fantasy Relink: All PlayStation graphics modes compared" (undated, 2024): https://sportskeeda.com/esports/granblue-fantasy-relink-all-playstation-graphics-modes-compared | 2.2 | reported |
| S7 | Autodesk AREA Japan, Granblue Fantasy: Relink case study (Japanese original of S14), pages 1 and 2: https://area.autodesk.jp/case/game/granbluefantasy-relink/ , https://area.autodesk.jp/case/game/granbluefantasy-relink/index-2.html | 2.2, F14, F15, F24, F29 | verified |
| S8 | Famitsu, "『グラブルVS』ディレクター・福原哲也氏に訊く制作秘話", 13 February 2020: https://www.famitsu.com/news/202002/13191767.html | F2 | verified |
| S9 | Cygames Magazine, "Tetsuya Fukuhara—Creative Director of Granblue Fantasy: Versus—Shares Behind-the-Scenes Secrets", 20 February 2020: https://magazine.cygames.co.jp/en/archives/2007982529/ | F5 | verified (read in a browser) |
| S10 | Same as S8 (Arc System Works rearranged attack motions; many small touches were theirs) | F5 | verified |
| S11 | kenthiroi, GBVS-FrameTool, commit `e831c3026e9c28a5e0a1d724d80ea2dc80231a77` (3 August 2022), `src/data/*.js`: https://github.com/kenthiroi/GBVS-FrameTool | F10-F12, 5.1 | reported (community counts); my counts verified |
| S12 | GBVS frame-data wiki (wikiwiki.jp), pages グラン, ランスロット, バザラガ and グラン (GBVSR), and the guide はじめに: https://wikiwiki.jp/gbvs-frame/ | F10 cross-check, 5.1 | reported |
| S13 | GBVS frame-data wiki, notes page 雑記 (hit stop and hitstun by attack level): https://wikiwiki.jp/gbvs-frame/%E9%9B%91%E8%A8%98 | F13 | reported |
| S14 | Autodesk, "'Granblue Fantasy: Relink' brings iconic 2D aesthetics into 3D with flexible creative tools", interview with Tanaka, Yasui, Kanda and Shiba (Cygames), 27 November 2024: https://www.autodesk.com/blogs/media-and-entertainment/granblue-fantasy-relink-brings-iconic-2d-aesthetics-into-3d-with-flexible-creative-tools/ | F14, F15, F22, F24, F27-F29 | verified (read in a browser) |
| S15 | CGWORLD, "キャラクターの個性と爽快感を両立するための工夫～『グランブルーファンタジー リリンク』（3）アクション編", 29 May 2024 (from CGWORLD vol. 309): https://cgworld.jp/article/202405-cgw309-relink03.html | F15-F21, F25, 5.2 | verified |
| S16 | Automaton West, "Granblue Fantasy: Relink – Endless Ragnarok evolved by 'breaking what needed to be broken in Relink'", interview with Fukuhara and Hidaka, 20 June 2026: https://automaton-media.com/en/interviews/granblue-fantasy-relink-endless-ragnarok-evolved-by-breaking-what-needed-to-be-broken-in-relink-we-talk-to-the-developers/ | F16, F17 | verified |
| S17 | CGWORLD, "『グラブル』らしいキャラクター表現の追求～『グランブルーファンタジー リリンク』（1）キャラクター編", 27 May 2024: https://cgworld.jp/article/202405-cgw309-relink01.html | F22, F23 | verified |
| S18 | CGWORLD, "『リリンク』世界の物語へ没入させる映像表現～（4）カットシーン編", 30 May 2024: https://cgworld.jp/article/202405-cgw309-relink04.html | F24 | verified |
| S19 | 4Gamer, report on Daigo Nakamura's CEDEC 2024 talk on Relink's cutscenes, 27 August 2024: https://www.4gamer.net/games/609/G060981/20240827030/ ; also Denfaminicogamer's report of the CEDEC+KYUSHU 2024 version, 14 January 2025: https://news.denfaminicogamer.jp/kikakuthetower/241227m | F28 | reported |
| S20 | Steam forums: "Are animations really composed of like 5 sprites?" (Versus, June 2020): https://steamcommunity.com/app/1090630/discussions/0/2523653167119867052/ ; "says 60fps, but sure dosent feel like it" (Rising): https://steamcommunity.com/app/2157560/discussions/0/4286936086674569328/ | 2.8 | reported (player opinions) |

Also read, with nothing usable for motion: Anime News Network's Versus hands-on and interview (2020), Siliconera's Versus interview, 4Gamer's 2023 Relink interview with Fukuhara and Kaji.

**Own measurements and tests**

| Id | What | Where |
|---|---|---|
| M1 | Parsed the frame tool's 24 character files without running them, counted shared values and ratios | `B09-scripts/gbvs_parse.py`, `gbvs_stats.py`, output in `gbvs_stats_output.txt` |
| M2 | Retimed A03's heavy recipe into fast and heavy-bodied versions; lint `--moment heavy` on all three: 0 FAIL, 0 WARN | `B09-scripts/retime_class.py`, `B09HeavyFast.json`, `B09HeavyBig.json` |

To repeat M1: clone S11 into an empty folder, then `python3 -I gbvs_parse.py <clone>/src/data > gbvs.json` and `python3 -I gbvs_stats.py gbvs.json`.
