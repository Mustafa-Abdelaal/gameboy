# B11: Hand-drawn anime action (sakuga) that 3D games copy

Researched and tested on 2026-12-23 against commit `4bae6cd`. Every outside source was opened on that date unless its row says otherwise. **Every frame number here is at 60 frames per second unless the line says "koma" (anime frames, 24 a second).** Seconds = frames ÷ 60. One koma = 2.5 of our frames.

**Marks.** **verified** = I read the original source, read the project's code, or ran the test myself (then it says *tested* or *calculated*). **reported** = someone else says so: a press report of a talk, a translation, a critic or a fan site. **guess** = my judgement; test it. Codes such as S3, P2 and T1 are listed in section 7.

**What other reports own.** Smears, limb stretch, afterimages and the weapon trail's arc fill: A04. Held frames and stepped playback: A07. Impact on the body: A08. Frame counts and ease words: A03. Overlap and settle: A06. The impact frame's build and the hit-stop: research brief 10. Ultimates and cinematics: the F reports and brief 12. This report owns *what anime action does, which parts survive the trip into this game's 3D, and how to copy them here.*

## 1. Read this first

1. **The answer:** great anime action is built on **contrast**: a strong pose held still (with hair and cloth still moving), then a change over very few frames, then another held pose, while drawn effects (smears, impact frames, focus lines, debris, smoke trails) carry the speed and the force. Copy the contrast in the body and the drawing in the effects. Keep the body smooth, step only the effects, keep every cheat facing the fixed battle camera, and curve and stagger projectiles the way Itano does.
2. **How sure:** sure about what the makers did, because it comes from their own interviews and talks (Itano, Hashimoto, CyberConnect2, Arc System Works, Sanzigen, the Spider-Verse and Slam Dunk crews; many are press reports, marked so). Sure about the test numbers: I measured projectile paths through this game's own attack camera and drew them in Godot 4.8. Not sure about the feel: nobody has watched these in a battle, and every anime number started at 24 drawings a second.
3. **Try first:** give the next volley of projectiles (Archer's arrows or one of Welt's casts) **curved paths, flight times spread over 34 to 50 frames, and an accelerating (ease-in) speed**. In our attack camera a straight, even-speed shot looks 5 times slower on arrival than at launch (44 → 8.5 pixels a frame). The curved ease-in volley arrives at about 21 pixels a frame, covers 35 × 53 % of the screen instead of 29 × 29 %, and spreads 8 hits over 13 frames (test T1, section 2.7).

## 2. Findings

### 2.1 Words used here

| Word | Meaning |
|---|---|
| **Sakuga** (作画) | Japanese for "drawing the animation". Fans use it for the stand-out, specially well-animated moments of a show |
| **Key drawing** (原画, genga) | A drawing of an important pose. In a 3D game this is a key pose |
| **In-between** (中割り, nakawari) | The drawings between two key drawings. In 3D the computer makes them (interpolation) |
| **Koma** (コマ) | One anime frame, 1/24 of a second. "On 2s" (2コマ打ち) = one drawing held for 2 koma, 12 drawings a second. "On 3s" = 8 a second |
| **Tame** (溜め) | Holding back before a burst: the wind-up pose held, often with a tiny creep |
| **Tsume** (詰め) | Where the in-betweens bunch up. *Sakizume* (先詰め) = slow start, fast end = the ease word `in`. *Atozume* (後詰め) = fast start, slow end = `out` [S15] |
| **Kime** (決め) | The finishing pose that is held so it reads |
| **Hold** (止め) | A pose that stays on screen with no change of drawing |
| **Smear / obake** (オバケ) | A deliberately stretched or doubled drawing between two poses, shown for a frame or two, that the eye reads as speed |
| **Impact frame** | 1 to 3 frames where the picture turns two-tone (usually black and white) at a hit. This game has one (`impact_frame.gd`) |
| **Focus lines** (集中線) | Lines radiating from one point, for force or emphasis. This game draws them at each hit ("hit lines") |
| **Speed lines / flow lines** (流線, スピード線) | Parallel lines, usually across the background, for travel |
| **Itano circus** (板野サーカス) | Ichirō Itano's way of animating missile swarms: twisting smoke trails, missiles at different speeds, the camera inside the action |
| **Follow pan** (付けPAN) | The camera turns to follow a moving object, so the background streams past [S1] |
| **Stepped** | Showing poses that jump from one to the next with nothing in between (A07) |
| **Billboard** | A flat picture that always turns to face the camera |
| **Flipbook** | A strip of pictures played in order, like a hand-drawn effect |
| **Hit-stop** | The game freezes attacker and target for a few frames when a blow lands (12 frames on a heavy hit here, P1) |
| **Springs** (spring bones) | The game's code that swings hair, skirts and coats after the body moves (A07) |
| **Pixels a frame** | How far something moves on a 1920 × 1080 screen from one frame to the next |

Tame and kime are everyday animator words; the short meanings above are mine. Only tsume's meaning comes from a written source [S15].

### 2.2 The one idea under all of it: still, then sudden

Every source, from every side, describes the same engine: stillness against sudden change.

- Itano tells animators never to draw a straight line from A to B: "warp it, whatever you do" (A地点からB地点までまっすぐ線を引くな、とにかく歪ませろ). He also says time should run differently by depth: if the middle of the picture is normal time, the far part runs **4 times slower** and the near part **2 times faster**. **verified** (Itano interview, Denfaminicogamer, 2021 [S1])
- Itano teaches that "whether hand-drawn key drawings or CG keyframes, animators make each frame, frame by frame", so any frame cut out looks good. **verified** [S2]
- Yutaka Nakamura, on the sword descent in *Escaflowne*: "the timing had to be just right, with an emphasis on quick and slow movements, especially the slow ones". **reported** (translation of a 2003 WEB Anime Style interview [S10])
- Effects animator Takashi Hashimoto times by feel: "crisp is one second, snappy is half a second" (カッチリ1秒、カッカだと0.5秒). **reported** (GIGAZINE report of CEDEC 2011 [S6])
- Kanada's signature, as the critic Matteo Watzky describes it, is "varying the timing of a given motion in both a frequent and irregular fashion", with a 6-frame hold, a gun on 3s and 4s and a snake on 1s and 3s in one cut. **reported** [S11]
- Director Naoki Miyahara on *The First Slam Dunk*, a 3D CG film: made mainly at a **3-koma tempo**, with 1-koma timing "at key points", because full animation looked too smooth ("ヌルっとした感じ"). **verified** (MOVIE WALKER PRESS interview [S16])
- Arc System Works says the same about 3D fighting games (A07, F1): full 60-frame motion did not look 2D, so poses are set by hand, frame by frame. **verified in A07** [S29]

**What it means here:** A07 measured that thinning a smooth clip into steps looks like lag and hides the hit. So this game copies the *contrast* (held poses, short strikes, varied timing between moves) inside smooth 60-frame bodies, which A03 and A06 already give in numbers. **guess** that this is enough; it is the route A07 tested.

### 2.3 The anime toolbox, one technique at a time

| Technique | What the anime does | Source | Mark |
|---|---|---|---|
| **Held poses with movement inside** | Nakamura on *Cowboy Bebop*: "I forcefully fluttered what I could. Spike's fro, and especially his hands." He calls the basis of action "to deceive the eye" | [S9] | reported |
| | Dragon Ball FighterZ "hold their poses for seconds at a time with only their mouths moving" | [S22] | reported |
| **Varied timing** | Yasuo Otsuka's giant on 3s and 4s while the hero is on 1s and 2s (*Hols*, 1968); Kanada made the changes irregular | [S11] | reported |
| | *Spider-Verse 2*: Hobie's body on 3s (sometimes 2s), his jacket on 4s, his guitar "6s sometimes" | [S18] | verified |
| **Fewer in-betweens on the strike** | In a spiral-staircase cut of *Utena* (episode 1), Nakamura drew one element on 2 frames, judged a gap of about 4 "wouldn't do", and the director's check cut it to 1 | [S9] | reported |
| | Hashimoto and Sega's Iwade: strength shown by leaving out the hit drawing itself (「当たった絵がない」), as in *Ashita no Joe* and *Naruto* | [S6] | reported |
| **Smears** | Nakamura: a motion "touch isn't just motion blurs, but has to have a straight line in it or else it's no good" | [S9] | reported |
| | A paper in the Japanese Journal of Animation Studies argues obake are not meaningless shapes but "perceptual information that identifies movement" | [S14] | verified (abstract) |
| **Impact frames** | Kanada changed them to black and/or white; the critic dates the first black-and-white one to *Getter Robo G* #39 | [S11] | reported |
| | Kanada-school impact frames today: "simple, geometrical", often abstract | [S12] | reported |
| **Focus and speed lines** | Focus lines radiate from a point for force; speed (flow) lines cross the background for travel | [S25] | reported |
| **Drawn light** | Kanada's light is "drawn light, handled by the animator", not added by the photography staff | [S11] | reported |
| **Debris and sparks** | Hashimoto alternates big and small sparks so the eye can follow, varies the density of debris between frames, adds pre-drawn sprinkles (フリカケ), and sometimes swaps or reverses drawing numbers to break regularity | [S6] | reported |
| | "Even one frame of sparks reads through the flow" (1コマだけあっても流れで分かる) | [S6] | reported |
| | Fire: 6 to 8 drawings, 16 with a loop. A 3-second smoke cut down to about 1.5 seconds. For Ghibli he slowed explosions about 1.3 times | [S6] | reported |
| | Effects "must move as a silhouette" (シルエットで動くものにしないといけない) | [S6] | reported |
| **Itano circus** | Origin: fireworks fired from a moving vehicle at friends on a beach; the rockets "snake all around you", "some were moving faster, others slower", the smoke drifted in other directions | [S4][S5] | reported |
| | Missiles without curves "look like UFOs"; the parallel trails "make the air visible" | [S1] | verified |
| | Camera: the pilot's-eye view is shot "the way that a camera would see it"; the action director "puts you inside the action" | [S4] | reported |
| **Camera and lens** | Itano: a wide lens gives speed to whatever passes close; he tells a young animator "35 mm? No, make it 28 mm, and lower the eye line" | [S2] | verified |
| | Itano: Kanada used one-point perspective and extreme wide-angle distortion for speed; Itano used three-point perspective and depth of field | [S1] | verified |
| | Itano on CG: "everything is in focus", lines "always go straight to the vanishing point. It's stiff." His fix: bend the footage afterwards | [S1] | verified |
| | Nakamura on *Bebop*'s café fight: "The camera work should be attached to the movements" | [S9] | reported |

### 2.4 Famous animators' habits, in one table

| Animator | Habit a 3D game can copy | Source | Mark |
|---|---|---|---|
| **Yoshinori Kanada** | Irregular timing between and inside moves; "Kanada poses" with limbs flung out; one-point perspective with wide-angle distortion; black-and-white impact frames; angular lightning and drawn light | [S1][S11][S12] | reported (Itano's lines on perspective verified) |
| **Ichirō Itano** | Curved, never straight paths; missiles at different speeds; near fast, far slow; the camera inside the swarm and following it; 28 mm wide lens; every single frame posed well | [S1][S2][S4] | verified for his own words, reported for the origin story |
| **Yutaka Nakamura** | Quick against slow, "especially the slow ones"; keep hair and hands moving through holds; smears with a straight edge; camera tied to the movement; big reactions to hits (from Hong Kong films) | [S9][S10] | reported |
| **Takashi Hashimoto** (effects) | Timing by gut (1 s crisp, 0.5 s snappy); silhouettes first; big and small sparks; debris density that changes frame to frame; fire in 6 to 8 drawings | [S6] | reported |
| **Alan Hawkins** (Spider-Verse 2) | Different rates for different parts of one character, as that character's whole style | [S18] | verified |

The critic's later article adds that Nakamura's own work is "generally on 1's or 2's", not the irregular Kanada timing [S12] (**reported**). So "sakuga" is not one frame rate.

### 2.5 How 3D makers copied these, in their own words

| Who | What they did | Source | Mark |
|---|---|---|---|
| **CyberConnect2**, *Naruto Shippuden: Ultimate Ninja Storm 2* (GDC 2011, Matsuyama and Takeshita) | Smears painted as anime-style textures, "barely visible in play", "but it matters that they exist" | [S7] | reported |
| | The background is actually spun during fast moves: "without moving it, it lacks dynamism"; the camera circles two fighters | [S7] | reported |
| | Itano circus from pre-made paths, "making the path itself undulate adds power" | [S7] | reported |
| | Smoke from simple two-colour sprite layers; "detailing the shadow parts matters" | [S7] | reported |
| | **Failure case:** an explosion made of one flat polygon "breaks when seen from anywhere but the planned camera positions" | [S7] | reported |
| | Rigs that let each bone move alone, because anime exaggeration "ignores the rules of the human body" | [S7] | reported |
| **Arc System Works**, *Guilty Gear Xrd* | Stepped poses by hand, bone scaling for the camera, smoke modelled in 3D frame by frame, hit effects and speed lines as animated 2D textures | [S22][S29] | verified in A07 and A04; reported for the video essay |
| | *Strive* (2021): aims at "a distinct Guilty Gear style rather than an imitation of hand-drawn anime"; a lighting override forces the shading of hands, legs and weapons "even if it isn't accurate" | [S23] | verified |
| **Sanzigen**, *Bubuki Buranki* (CEDEC 2016 roundtable) | "Basically 3 koma, with 2 koma and full animation mixed in depending on the movement". Asked hand-drawn animators for a rule and were told "that's just experience!" About 80 face shapes per character | [S8] | reported |
| | Sometimes "we need to disintegrate a character" (break the model) to get a good animated pose | [S27] | verified |
| **Toei**, *The First Slam Dunk* (CG film, 2022) | Mainly 3 koma, 1 koma at key points; painted strokes in 3D that follow the camera and character ("AnimStroke") instead of retouching every frame | [S16][S17] | verified |
| **Sony Imageworks**, *Spider-Verse* films | Stepped character animation fights simulation, "which needs evaluation on a constant per-frame basis"; first film "only partially solved"; second film built a dedicated pipeline layer | [S19] | verified (abstract) |
| | 2D effects drawn per shot beat reused effect cards placed in 3D: card reuse "doesn't produce the same level of quality as custom drawings for each shot" | [S20] | verified |
| **Tango Gameworks**, *Hi-Fi Rush* (2023) | No motion blur on characters; speed shown by speed-line effects and a colour-split afterimage in post-processing; hit effects big and gone fast, no lingering; poses placed on the musical beat | [S21] | verified |
| **Cygames**, *Granblue Fantasy: Relink* | The finisher's afterimage is the weapon mesh itself, cut into pieces and bent along its path; the animator sets how many frames it follows; "you could pause it at any frame, and the image would still look coherent" | B09 F29 | verified in B09 |
| **Orange**, *Land of the Lustrous* | Matching a hand-drawn animator's layout in CG was hard: "CG expresses things differently"; face shadows are "CG's weakest area" | [S28] | verified |

Hashimoto and Sega's Iwade at CEDEC 2011 add two game-side warnings [S6] (**reported**): game effects can be seen "from any angle over 360 degrees", so they must hold up from every camera; and a designer should be able to lock one frame as the "hero" moment, for example a stronger debris pattern held longer.

### 2.6 What reads well in this game's 3D, and what falls apart

This game's ordinary moves are seen from a **fixed battle camera** with keyed camera moves and one whip-pan (`docs/STATE.md`). That helps: cheats made for one view stay hidden.

| Copy this | Why it works here | Evidence | Mark |
|---|---|---|---|
| Held poses (tame and kime) with hair, cloth, coat and face still moving | The springs run every frame already; Star Rail holds the body while hair swings (B01) | [S9][S22], B01, A07 F5 | verified for B01 and A07; reported for anime |
| Short strikes inside smooth motion | A03 and A06 give the numbers; A07 tested that stepped bodies look like lag | A03, A06, A07 | verified |
| Smears as effects: the weapon trail and A04's limb smear | They change the outline from the camera, which is what a smear must do (A04's paper rule) | A04, [S9] | verified in A04 |
| The two-tone impact frame on crits, kills and the ultimate's last hit | Built, tested and safety-gated | P1, P2, brief 10 | verified |
| Focus lines at the hit point | Built (`_lines_pulse`, 70 lines, 0.18 s), switch off with the flashes setting | P3, P4 | verified |
| Effects animated in steps (12 to 24 poses a second) while bodies stay smooth | Arc System Works and CyberConnect2 drew or modelled effects frame by frame; Hashimoto's fire uses 6 to 8 drawings | [S6][S7][S22] | reported; for us a **guess**, not tested (section 2.9) |
| Billboards and camera-facing cards for smoke, sparks and debris | They face any camera, so the whip-pan does not expose them | [S7] (the failure is a flat card *not* facing the camera) | reported; guess for us |
| Curved, staggered projectile volleys with an accelerating speed | Test T1 below | T1, [S1][S7] | verified (calculated and drawn) |
| Background motion for travel (the camera follows, the floor streams past) | CyberConnect2 spins the background; Itano's follow pan | [S1][S7] | reported; guess for us |
| Camera-only shape cheats (a bigger fist, a longer leg) on one strike frame | The camera holds still for ordinary moves | A04 [S7 of A04], [S7] | verified in A04 |

| Avoid this | What goes wrong | Evidence | Mark |
|---|---|---|---|
| Thinning a whole smooth clip to 2s or 3s | Looks like lag; hides the contact pose in 31 of 68 hits on 2s | A07 F4 | verified |
| Stepped body with simulated cloth | Cloth keeps moving on a frozen body, or swings wrong | A07 F5, [S19] | verified |
| Flat, one-angle effect cards (not billboards) | Break when the camera moves off its planned spot | [S7] | reported |
| Computed motion blur on characters | Blurs the poses away; Hi-Fi Rush switched it off | A04 (Tartakovsky), [S21] | reported |
| Itano's "near 2×, far 4× slower" time rule on top of our camera | Our camera already does it: launch jumps to 234 pixels a frame, arrival crawls at 6.4 | T1 | verified (calculated) |
| Straight, even-speed projectiles | Look 5 times slower on arrival than at launch from the attack camera | T1 | verified (calculated) |
| Full-screen flashes or regular radial patterns on every hit | Photosensitivity risk: UK guidance warns of flashing over 3 a second and of stripes, spirals and "dartboard" patterns | [S24], P5 | verified (as quoted by Japan's ministry) |
| Mixed rates for one move only | Spider-Verse used them as a whole character's style; A07 R17 says the same | [S18], A07 | verified |
| Copying a famous animator's timing frame for frame | Sanzigen was told the rules are "experience"; Orange found direct conversion "changes the mood" | [S8][S28] | reported |

### 2.7 Test T1: missiles through this game's attack camera

I rebuilt the attack camera from the data (`attack_track.tres`: back 4.2 m, side 3.6 m, height 3.4 m, look share 0.4, look height −0.5 m, roll 3°, field of view 45.5°) for a hero at the party centre firing at the enemy centre, 11.2 m away. I projected 1920 × 1080 pictures at 60 frames a second and measured how far each missile moves on screen per frame. Then I drew the same paths in Godot 4.8 (compatibility renderer) through the same camera. Scripts: `B11-scripts/itano_paths.py` and `itano_render.gd` [T1]. **verified** (calculated and drawn)

| Variant | Missiles | Median pixels a frame | Biggest jump | First 5 frames | Last 3 frames (arrival) | Hits arrive on frames | Screen covered (width × height) |
|---|---|---|---|---|---|---|---|
| A. Straight, even speed, 30 frames | 1 | 16.9 | 53.2 | 44.0 | **8.5** | 30 | 29 × 29 % |
| B. Straight, ease-in (u²) | 1 | 22.9 | **28.4** | 8.9 | **17.3** | 30 | 29 × 29 % |
| C. Curved + spiral + Itano's depth rule | 8 | 7.2 | **234.3** | 108.5 | **6.4** | 36 to 49 | 35 × 53 % |
| D. Curved + spiral + "near 2× faster" only | 8 | 11.6 | 137.5 | 88.8 | 11.5 | 36 to 49 | 35 × 54 % |
| E. Curved, even speed | 8 | 10.8 | 78.9 | 63.8 | 12.8 | 36 to 47 | 33 × 44 % |
| **F. Curved + spiral + ease-in** | 8 | 21.5 | 52.2 | 6.6 | **21.5** | 36 to 49 | 35 × 53 % |
| G. Straight back toward the hero, even | 1 | 16.9 | 53.2 | 8.9 | 48.2 | 30 | 29 × 29 % |
| H. Straight back toward the hero, ease-out | 1 | 22.9 | 28.4 | 18.1 | 5.5 | 30 | 29 × 29 % |

What it shows:

- **Our camera already does Itano's depth trick.** It sits behind the hero, so a shot flying away shrinks and slows on screen by itself: 44 pixels a frame at launch, 8.5 at arrival, a factor of 5.2 (A). Adding Itano's time rule doubles the effect (C): the launch jumps up to 234 pixels in one frame (12 % of the screen width) and the arrival crawls. A hit that arrives slowly reads as weak (A08's rule that the blow must land fast). **verified** for the numbers; the "weak" reading is a **guess**.
- **An ease-in path cancels the camera's slow-down.** The straight ease-in shot (B) moves 9 to 28 pixels a frame all the way and arrives twice as fast as the even one. The curved ease-in volley (F) arrives at 21.5. **verified** (calculated)
- **For a shot toward the hero** (G, H), even speed already speeds up on screen (48 pixels a frame on arrival). Note that enemy turns use other camera shots; I tested only the hero's attack shot. **verified** for this shot only.
- **Curves and staggered flight times give the swarm look.** Eight curved paths with flight times of 34 to 50 frames cover about half the screen's height instead of a thin line, and spread the hits over 13 frames. **verified** (calculated). In the pictures (`B11-scripts/itano_paths_whole.png`, `itano_paths_frame20.png`) the ease-in volley at frame 20 is a fan of long, clear trails near the hero, while the Itano-rule volley at frame 20 is a small knot near the enemy.
- **Nothing gets close to the camera.** The nearest point of any path was 5.4 m from the lens, so Itano's "passes close to the camera" moment is impossible in this shot. It needs its own camera move (an ultimate or a cinematic: brief 12 and the F reports). **verified** (calculated)
- **Limits:** capsules instead of models, one camera shot, no hit-stop, no smoke drift, and the curve numbers are my choice (fixed random seed). In variant F, 9 of the 351 missile positions (one per missile per frame) were above the top of the screen.

### 2.8 Test T2: anime numbers in our frames, and our lenses in film terms

Calculated by `B11-scripts/koma_table.py` [T2]. **verified** (arithmetic)

| Anime timing | Our frames (60 a second) | Poses a second | Rounded holds that keep the beat |
|---|---|---|---|
| On 1s (1 koma) | 2.5 | 24 | 2, 3, 3, 2, 2, 3 … |
| On 2s | 5 | 12 | 5, 5, 5 … |
| On 3s | 7.5 | 8 | 8, 7, 7, 8, 8, 7 … |
| On 4s | 10 | 6 | 10 … |
| On 6s (Hobie's guitar) | 15 | 4 | 15 … |
| This game's impact frame (2 frames at 30) | 4 | | = 1.6 koma |

| Camera | Field of view (up and down) | Same picture on 35 mm film |
|---|---|---|
| Main battle camera | 34° | 39 mm |
| Actor idle shot | 44° | 30 mm |
| Attack track shot | 45.5° | 29 mm, close to Itano's 28 mm [S2] |

So the attack shot already has the wide lens Itano asks for. What it lacks is closeness: the hero is about 6 m away, so the near-and-far stretch of a wide lens stays small. **verified** for the numbers; the reading is a **guess**.

### 2.9 What this game already has, and what is missing

| Sakuga tool | State here | Where | Mark |
|---|---|---|---|
| Impact frame (ink on paper, radial lines) | Built: crits, kills, ultimate finisher; 2 frames at 30 | `feedback.tres` "Impact frame" group, `impact_frame.gd` [P1][P2] | verified |
| Focus lines at the hit | Built: 70 lines, 0.18 s, alpha 0.3 | `vfx.tres`, `effects_player.gd` [P3][P4] | verified |
| One gate for big flashes | Built: one at a time, a gap of just over a third of a second | `flash_limiter.gd` [P5] | verified |
| Weapon trail (the smear of a blade) | Built; arc fill proposed in A04 | `weapon_trail.gd`, A04 | verified |
| Shards and rings at hits | Built as `SceneFxLayer` shapes (SHARDS, RING) | `scene_fx_layer.gd` [P6] | verified |
| Held poses with ease words (`hold`, `snap`, `out`) | Built in recipes | `docs/pipeline/authoring-animations.md` [P7] | verified. The brief says recipes cannot set easing per key; they now can |
| Stepped effects | **Missing.** Every `SceneFx` layer is driven by a smooth life share `f` each frame | `scene_fx.gd` [P8] | verified |
| Curved, staggered volleys | **Missing** as a tool; each move's effects are made by hand | | verified (no such field found) |
| Afterimages, limb smears, bone stretch | Tested in a scratch project in A04, not in the game | A04 | verified in A04 |
| Parallel flow lines or a moving background for travel | Not found. What exists is radial lines and hit streaks that fly out from the hit (`effects_player.gd`) | [P4] | verified (searched `game/battle` for speed lines, streaks and flow) |

**Stepped effects, a sketch (not run).** The cheapest way to give effects the drawn, stepped look is to hold the life share `f` that `scene_fx.gd` feeds every layer. A new field on `SceneFxLayer`, for example `step_fps` (0 = smooth, today's behaviour), would make `f` jump in steps:

```gdscript
# in SceneFx, where each layer's life share f is worked out (before it is used for size, move and "progress"):
if layer.step_fps > 0.0:
	var life := maxf(life_seconds, 0.001)            # the layer's life in seconds, as SceneFx already knows it
	var step := 1.0 / (layer.step_fps * life)         # one step, as a share of the life
	f = floorf(f / step) * step
```

12 poses a second matches anime on 2s (a hold of 5 frames); 8 matches 3s (7 or 8 frames). This follows the A07 rule: the body stays smooth, only drawn-looking effects step. The variable names are placeholders: I did not run this in the game. **guess**

## 3. Rules table

| Rule (an instruction) | Numbers (frames at 60 fps, degrees, metres) | Which moves | How to check it (script or eye) | Source | Mark |
|---|---|---|---|---|---|
| R1. Build every attack on contrast: a held wind-up (tame), a strike of a few frames, a held finishing pose (kime) | Wait and hold lengths from A03: basic 6 / 15, heavy 14 / 28, finisher 21 / 40. Strike 4 to 6 frames (A03, A06) | All attacks | Script: `lint_recipe.py --moment heavy` passes; holds found by its hold check | [S1][S10][S16], A03, A06 | reported for anime; A03's numbers are its own guesses |
| R2. Keep the body smooth (a new pose every frame); never thin a clip into steps to look "anime" | 60 poses a second | All body clips | Script: A07's held-frame count = 0 | A07; Slam Dunk and Sanzigen show the opposite can work in CG shows with per-shot hand work (section 6) | verified (A07) |
| R3. During every hold, keep hair, cloth, coat and face moving; freeze them only inside hit-stop | Body bones under 1° a frame; spring bones still moving | Wind-up holds, finishing poses, idles | Script: in a hold, body turn < 1°/frame while any spring bone moves > 0.5°/frame | [S9][S22], B01, A07 F5 | reported for anime, verified for Star Rail (B01) |
| R4. Turn anime frame counts into ours by × 2.5; never round 3s to 6 or 9 everywhere | 1 koma = 2.5 frames; 2s = 5; 3s = 8, 7, 7, 8 … | Any number copied from anime | Script: `koma_table.py` | T2 | verified (calculated) |
| R5. Use the impact frame only on crits, kills and the ultimate's last hit, and keep today's length | 4 frames (2 at 30); at most one big flash per just over 1/3 s | Heavy hits, finishers | Read `feedback.tres`; FlashLimiter tests | [S11], P1, P5, brief 10 | verified for the game; reported for the anime origin |
| R6. Show the true contact pose under the hit-stop; if you want anime's "no contact drawing" punch, let the impact frame cover it, don't skip the pose | Contact pose on the hit frame (A07 R6) | All hits | Script: the pose frozen by hit-stop equals the clip's pose at the hit mark | [S6], A07 | reported for anime; verified (A07) for the game |
| R7. Put focus lines on the hit point and keep them short | Today 70 lines, 0.18 s (11 frames), alpha 0.3 | All landed hits | Read `vfx.tres`; eye: lines centre on the hit | P3, P4, [S25] | verified |
| R8. Never flash or pulse regular radial or striped patterns more than 3 times a second; keep them behind the flashes setting | ≤ 3 a second; under 10 % of the picture when near that limit | Hit lines, impact frames, ultimate bursts | Script: FlashLimiter; eye at normal speed | [S24], P5 | verified (UK guidance as quoted by Japan's ministry) |
| R9. Show speed of travel with effects and the camera, never with computed motion blur on characters | Motion blur off on characters | Dashes, lunges, knock-backs | Read the camera and environment settings | [S7][S21], A04 | reported |
| R10. Smear with the weapon trail (and A04's limb smear for unarmed swings); a smear must change the outline from the battle camera and have one straight, crisp edge | 1 to 2 frames for a body smear (A04) | Fast swings | Eye: picture strip from the battle camera; the smear frame's outline differs from both neighbours | A04, [S9][S14] | verified (A04); reported (Nakamura) |
| R11. Make every flat effect a billboard (it faces the camera), or show it only from the camera it was made for | | Smoke, sparks, debris, explosions | Eye: play the move with the whip-pan and the keyed camera moves | [S6][S7] | reported |
| R12. Step drawn-looking effects; keep bodies, trails and the camera smooth | 12 poses a second (holds of 5 frames) or 8 (7 or 8 frames); proposed `step_fps` | Smoke, fire, sparks, debris | Eye: side by side with the smooth version; script: `f` changes only on step frames | [S6][S7][S22], A07 R12 | reported for others; guess for us (not run) |
| R13. Mix big and small pieces in debris and sparks, and make the first frames the strongest (the "hero" frame) | No source gives counts | Hits, landings | Eye | [S6] | reported; counts unknown |
| R14. Never fly a volley straight from A to B: curve each path and vary each flight time | Control points 1 to 4.5 m up, up to ±3 m sideways, 0.5 to 2 m toward the camera; flight times 34 to 50 frames; hits spread over about 13 frames | Volleys, homing shots, magic bolts | Script: `itano_paths.py` | [S1][S4][S7], T1 | verified (calculated); the ranges are my choice |
| R15. From the hero's attack camera, accelerate shots that fly away (ease-in) and slow shots that fly toward the hero (ease-out) | Straight even: 44 → 8.5 px/frame; ease-in: 8.9 → 17.3, biggest jump 28; curved ease-in volley arrives at 21.5 | Projectiles | Script: `itano_paths.py` on the shot used | T1 | verified (calculated, one shot) |
| R16. Do not add Itano's depth time rule on top of our camera | Adds jumps up to 234 px/frame and a 6.4 px/frame arrival | Projectiles | Script: `itano_paths.py` | T1, [S1] | verified (calculated) |
| R17. Only one hit of a volley gets the big flash or impact frame; the others get sparks | FlashLimiter gap just over 1/3 s; a volley lands within 13 frames | Volleys | Script: count flash requests per volley | P5, T1 | verified |
| R18. Pose every frame of the strike so it would look good as a still from the battle camera | A05's paper check on wind-up, contact and hold | Attacks | Eye: picture strip; A05 checks | [S2], B09 F29, A05 | verified (Itano's and Relink's words) |
| R19. Keep the attack shot's wide lens; don't narrow it for strikes | Attack shot 45.5° ≈ 29 mm; main camera 34° ≈ 39 mm | Ordinary moves | Read `attack_track.tres` | [S2], T2 | verified for numbers; guess for the rule |
| R20. Mixed rates for parts of one body, or a stepped style, belong to a whole character or skin, never to one move | e.g. body on 3s, jacket on 4s | Character level | Eye: the cast still looks like one game | [S18], A07 R17 | verified (Spider-Verse); guess for us |
| R21. Leave the camera-inside-the-swarm moment, close fly-bys and follow pans to the cinematic skill | Nearest point of a volley to the attack camera: 5.4 m | Ultimates, cinematics | | T1, [S1][S4], brief 12 | verified (calculated) |
| R22. Use the recipe's ease words for anime spacing: `in` (sakizume) into the strike, `out` (atozume) into holds, `hold` only for a true instant change | | Recipes | Read the recipe | [S15], P7 | verified |

## 4. Symptoms table

| What looks wrong | Likely cause | Fix |
|---|---|---|
| "It looks like CG", smooth and soft | No contrast: no held wind-up or finishing pose, even spacing | Add tame and kime holds and a 4 to 6 frame strike (R1, R22) |
| A held pose looks dead or frozen | Hair and cloth stopped too | Keep the springs running in holds (R3) |
| The move looks like the game is lagging | The body was stepped to look anime | Smooth body, stepped effects only (R2, R12) |
| An anime-timed copy feels a little off-beat | 3s rounded to 6 or 9 frames everywhere | Alternate 8 and 7 (R4) |
| The impact frame feels like a strobe | Used on every hit, or several in one second | Crits, kills and finishers only; one per gap (R5, R17) |
| The blow freezes on a pose before it lands | Contact pose skipped for the "anime" punch | Show contact under the hit-stop; let the impact frame cover it (R6) |
| A smoke or explosion card looks paper-thin when the camera moves | A flat card that does not face the camera | Billboard it or keep it to its camera (R11) |
| The dash looks blurry and muddy | Motion blur on characters | Switch it off; use speed lines, afterimages, the camera (R9) |
| A smear looks like a melted body | It averages the two poses, or has no crisp edge, or does not change the outline from the camera | Stretch along the path with one straight edge; one or two frames (R10, A04) |
| Missiles look like a laser beam | One straight path, one speed | Curve and stagger (R14) |
| The volley crawls into the target | Even speed (or Itano's depth rule) seen from behind the hero | Ease-in (R15, R16) |
| Missiles jump across the screen at launch | Itano's "near 2× faster" added to our perspective | Remove the time rule (R16) |
| Eight hits flash eight times | Each projectile asks for a big flash | One flash per volley (R17) |
| A strike frame looks broken when paused | Only the key poses were checked | Check every strike frame as a still (R18) |
| Debris looks like a uniform cloud | All pieces the same size, same density every frame | Mix sizes, strongest first frames (R13) |

## 5. Worked examples

### 5.1 A heavy slash with anime timing

This is A06's tested slash (the A06 worked example) with only the key **times** changed: every key from frame 24 on moves 12 frames later (a longer tame), and every key from frame 64 on moves 12 more (a longer kime). Angles are A06's, so its overlap and arcs stay as tested. Recipe: `B11-scripts/B11SakugaHeavy.json`; script: `sakuga_retime.py` [T3]. `lint_recipe.py --moment heavy`: **0 FAIL, 0 WARN** (**verified**, tested). Not built on a model and not watched.

| Beat | Anime name | Body (key frames: hips / chest / upper arm / forearm / head) | Frame | Effects and camera cue (all already in the game unless marked) | Koma |
|---|---|---|---|---|---|
| Stand | | Relaxed stance | 0 | | 0 |
| Into the wind-up | atozume (`out`) | Wind-up reached: 20 / 21 / 23 / 23 / 21 | 20 to 23 | | 8 to 9 |
| **Hold back** | **tame** | Same pose, creeping a few degrees; hair and coat settle | 23 to 36 (hips) … 45 (forearm) | None. The stillness is the point | 9 to 18 |
| Unwind | | End of wait: hips 36, chest 41, upper arm 44, forearm 45, head 42; hips lead (A06) | 36 to 49 | Weapon trail on (with A04's arc fill) | |
| Strike | sakizume (`in`) | Fast part about 6 frames, as in A06 | 44 to 49 | | |
| **Contact** | | Arm contact key 49 (hips 47, chest 48, head 50) | **49** | Hit-stop 12 frames; focus lines 11 frames; shards thrown away from the blow; white flash 2 + 3 frames at 30 (4 + 6 at 60). On a crit or kill: impact frame 4 frames instead of the flash | 19.6 |
| Follow-through | | Farthest, 15 % past: hips 53, chest 52, upper arm 53, forearm 55, head 54 | 52 to 55 | Debris may step at 12 a second (proposed, R12) | |
| Settle | | Settled: hips 64, chest 60, upper arm 68, forearm 69, head 67 | 60 to 69 | | |
| **Finishing pose** | **kime** | Held with a slight drift; springs keep the hair and coat moving | 69 to 90 (hips) … 96 (head) | | 28 to 38 |
| Home | | Home: hips 122, chest 123, upper arm 126, forearm 127, head 120 (head leads) | 120 to 128 | | |
| End | | Still | 144 | | 58 |

The game adds the hit-stop on top, so on screen the contact lasts 12 frames longer. Compared with A06's basic slash, the wind-up hold grows from about 9 to about 21 frames (upper arm 23 → 44) and the finishing hold from about 14 to about 26 frames (upper arm 68 → 94), which lands inside A03's heavy wait (14) and hold (28).

### 5.2 An Itano-style volley for a ranged skill

Variant F of test T1, ready to copy into a projectile effect. Frame 0 is the release from the hand (1.3 m up, 0.3 m in front of the hero); the target point is the enemy's chest (1 m up), 11.2 m away.

| Step | What to set | Numbers | Mark |
|---|---|---|---|
| 1. Count | Eight projectiles | 8 (an example, not a rule) | guess |
| 2. Path | A cubic Bézier curve (a smooth curve pulled by two control points) from hand to target | First control point: 1.5 to 4.5 m up, up to ±3 m sideways, 0.5 to 2 m toward the camera's side, 0.5 m back. Second: 0.5 to 2.5 m above the target, up to ±2 m sideways, 1 to 3 m short of it | verified (tested, my ranges) |
| 3. Twist | A spiral around the path that dies out at the target | Radius setting 0.3 to 0.8 m (the widest point reaches about three quarters of it), 0.75 to 1.5 turns | verified (tested, my ranges) |
| 4. Flight time | Each its own | 34 to 50 frames | verified (tested) |
| 5. Speed | Accelerate along the path: share of the path at time u = u² | Arrival about 21 px/frame; biggest jump 52 px/frame | verified (calculated) |
| 6. Trail | A smoke or light ribbon behind each head | 12 frames long in the test pictures | guess |
| 7. Hits | Small sparks on each arrival; one flash or impact frame on the last | Arrivals on frames 36 to 49 | verified (FlashLimiter); guess for the choice |
| 8. Camera | The hero's attack shot as it is; no time rule by depth | | verified (T1) |

## 6. What is unknown or disputed

- **Nobody has watched any of this in a battle.** T1 used capsules and one camera shot; T3 passed the recipe check but was not built on a model. The first real test is the volley of section 5.2 on Archer, captured next to today's version, and judged by the owner.
- **Stepped effects are untested.** The `step_fps` sketch was not run. Whether 12 or 8 a second looks better on this game's procedural effects is a matter of taste.
- **Anime frame counts for impact frames, smears and holds** come from critics, fans and press reports, not from timesheets. No primary source gave the length of a typical impact frame. Hashimoto's timings are a press report of a talk.
- **Kanada's timing** is described here through Matteo Watzky's articles [S11][S12] and his peer-reviewed paper's abstract [S13]; I found no interview where Kanada explains his timing in numbers.
- **Nakamura's debris.** Fans talk of his blocky rubble, but I found no interview where he explains it, so nothing here depends on it.
- **The Itano origin story differs between tellings**: fireworks on a motorbike [S4] or on the front of a car [S5]. It does not change any rule.
- **Itano's depth rule (near 2×, far 4×) is for hand-drawn, flat pictures.** In 3D, perspective already does part of it. T1 shows that adding it hurts in our attack shot; it may still help a cinematic camera that sits inside a swarm. Untested.
- **Stepped CG can work.** *The First Slam Dunk* (mainly 3 koma) and Sanzigen's TV work (mainly 3 koma) are 3D shown in steps, made to look hand-drawn [S8][S16]. Slam Dunk's director gave timing notes cut by cut and drew corrections on the CG [S16][S17]; Sanzigen chose the rate per movement by experience [S8]. This game plays clips not posed for steps, which A07 measured to look like lag. If the owner ever wants a stepped character, A07 R17 and R20 here say how to try it on one whole character.
- **Enemy shots.** Enemy turns use other camera shots; R15's ease-out for incoming shots was tested only from the hero's attack shot.
- **Star Rail and other HoYoverse games.** B01 found no stepped bodies in Star Rail; nobody has measured whether its effects are stepped.
- **Not opened:** the GDC Vault and CEDEC videos themselves (only reports), the Japanese government's robot-anime guide (2013) that covers the Itano circus, Sakugabooru, and the full papers behind the Spider-Verse and Kanada abstracts (paywalled or not found).

## 7. Sources

**Outside sources.** All opened on 2026-12-23 unless the row says otherwise.

| Id | Source | Used for | Mark |
|---|---|---|---|
| S1 | Denfaminicogamer, interview with Ichirō Itano and his student Kashiwakura, by Itō Seinosuke, 11 June 2021, page 1 (Japanese): https://news.denfaminicogamer.jp/interview/210611a | 2.2, 2.3, 2.4, R14, R16 | verified |
| S2 | Same interview, page 2: https://news.denfaminicogamer.jp/interview/210611a/2 | 2.2, 2.3, R18, R19 | verified |
| S3 | Same interview, page 3: https://news.denfaminicogamer.jp/interview/210611a/3 | "make 70 % in the engine and 30 % by hand"; CG stiffness | verified |
| S4 | Jonathan Clements, "Entering the Itano Circus", SFX Total Anime #3 (2010), on his blog: https://schoolgirlmilkycrisis.com/tag/ichiro-itano/ | 2.3, 2.4 | reported (Itano quoted by a historian) |
| S5 | Wikipedia, "Ichirō Itano": https://en.wikipedia.org/wiki/Ichir%C5%8D_Itano | origin story, name | reported |
| S6 | GIGAZINE, report of CEDEC 2011 talk "アニメのエフェクト、ゲームのエフェクト" by Takashi Hashimoto and Kei Iwade (Sega), 19 Oct 2011 (Japanese): https://www.gigazine.net/news/20111019_anime_effect_cedec2011/ | 2.2, 2.3, 2.5, R6, R11 to R13 | reported |
| S7 | GAME Watch, report of GDC 2011 talk by Hiroshi Matsuyama and Isao Takeshita (CyberConnect2) on *Naruto Shippuden: Ultimate Ninja Storm 2*, 5 March 2011 (Japanese): https://game.watch.impress.co.jp/docs/news/431431.html | 2.5, 2.6, R9, R11, R14 | reported |
| S8 | CGWORLD, report of the CEDEC 2016 roundtable on cel-look 3D (Ashizuka of CyberConnect2, Motomura of Arc System Works, Suzuki of Sanzigen, Nakamichi of Kamikaze Douga), 21 Sept 2016 (Japanese): https://cgworld.jp/article/201609-cedec-cell.html | 2.5, 2.6 | reported |
| S9 | Yutaka Nakamura interview, WEB Anime Style, 19 July 2003, part 2, English translation: https://wavemotioncannon.com/2016/11/02/interview-yutaka-nakamura-web-anime-style-7192003-part-2/ | 2.3, 2.4, R3, R10 | reported |
| S10 | Same interview, part 1: https://wavemotioncannon.com/2016/10/05/interview-yutaka-nakamura-web-anime-style-7192003-part-1/ | 2.2, 2.4 | reported |
| S11 | Matteo Watzky, Animétudes, "The Kanada style in context", 6 March 2021: https://animetudes.com/2021/03/06/the-kanada-style-in-context/ | 2.2, 2.3, 2.4, R5 | reported |
| S12 | Matteo Watzky, Animétudes, "The Kanada style now", 9 July 2021: https://animetudes.com/2021/07/09/the-kanada-style-now/ | 2.3, 2.4 | reported |
| S13 | Matteo Watzky, "The Dynamism of Anime Images", Journal of Anime and Manga Studies 4 (2023), abstract via DOAJ: https://doaj.org/article/6bfbcb7922884fedbacc7299dad2dde8 | section 6 | verified (abstract only) |
| S14 | Toshiharu Saburi, "The Proposal of the Definition of 'Obake'…", The Japanese Journal of Animation Studies 21(2), 2021: https://www.jstage.jst.go.jp/article/jjas/21/2/21_210201/_article/-char/en | 2.3, R10 | verified (abstract only) |
| S15 | Ryōsuke Aoike, "アニメーションで大切な「詰め」について考える", TECH+ (Mynavi), 16 April 2010 (Japanese): https://news.mynavi.jp/techplus/article/kurieita-23/ | 2.1, R22 | verified |
| S16 | MOVIE WALKER PRESS, interview on *The First Slam Dunk* (tagged Naoki Miyahara), page 2 (Japanese): https://press.moviewalker.jp/news/article/1133272/p2/ | 2.2, 2.5 | verified (speaker named only by the page's tags) |
| S17 | Real Sound, *The First Slam Dunk* CG director Daiki Nakazawa, April 2023 (Japanese): https://realsound.jp/movie/2023/04/post-1306272_2.html | 2.5 | verified |
| S18 | befores & afters, Ian Failes with Alan Hawkins on Hobie in *Across the Spider-Verse*, 17 June 2023: https://beforesandafters.com/2023/06/17/the-across-the-spider-verse-spider-punk-character-hobie-was-animated-with-different-frame-rates-for-different-parts-of-his-own-body-and-accessories/ | 2.3, 2.4, R20 | verified |
| S19 | Oskarsson and Chazot, "Fitting variable rate animation into a modern feature film pipeline", SIGGRAPH 2023 Talks: https://history.siggraph.org/learning/fitting-variable-rate-animation-into-a-modern-feature-film-pipeline-by-oskarsson-and-chazot | 2.5, 2.6 | verified (abstract only) |
| S20 | Toon Boom, "Behind the amazing 2DFX in Spider-Man: Across The Spider-Verse" (Pav Grochola, Nikolaos Finizio): https://www.toonboom.com/?p=16859 | 2.5 | verified |
| S21 | CGWORLD, "*Hi-Fi RUSH* (1) characters, motion and effects", 12 June 2023 (Japanese): https://cgworld.jp/article/202306-hifirush01.html | 2.5, 2.6, R9 | verified |
| S22 | Dan Floyd (New Frame Plus), "The Animation of Guilty Gear Xrd & Dragon Ball FighterZ", subtitles: https://amara.org/videos/bDmpkclvfB5I/info/the-animation-of-guilty-gear-xrd-dragon-ball-fighterz | 2.3, 2.5, R3 | reported (video essay; opened as subtitles) |
| S23 | Unreal Engine, "How Guilty Gear -Strive- hits an ultra combo…" (Hidehiko Sakamura, Takashi Yamanaka): https://www.unrealengine.com/en-US/developer-interviews/how-guilty-gear--strive--hits-an-ultra-combo-with-groundbreaking-visuals-and-gameplay | 2.5 | verified |
| S24 | Japan's Ministry of Internal Affairs and Communications, policy report chapter 4 "映像表示手法の在り方", quoting the UK ITC guidance on flashing and patterns (Japanese): https://www.soumu.go.jp/main_sosiki/joho_tsusin/policyreports/japanese/papers/press/Japanese/Housou/0626J16.html | 2.6, R8 | verified (as quoted there) |
| S25 | Japanese with Anime, "Motion lines", March 2020: https://www.japanesewithanime.com/2020/03/motion-lines.html?m=1 | 2.1, 2.3, R7 | reported |
| S26 | Artist Unknown, Yutaka Nakamura × Masahiro Ando talk (*Sword of the Stranger*): https://artistunknown.info/?p=1480 | background only (Nakamura: no time to prepare 3D, so all by hand) | reported |
| S27 | pixivision, visit to Sanzigen ("Making 3DCG look like a traditional anime"): https://www.pixivision.net/ms/a/3122 | 2.5 | verified |
| S28 | CGWORLD, interview with Orange's young staff, May 2018 (Japanese): https://cgworld.jp/interview/201805-orange-2.html | 2.5, 2.6 | verified |
| S29 | 4Gamer, Nishikawa Zenji on *Guilty Gear Xrd -SIGN-*, July 2014 (Japanese): https://www.4gamer.net/games/216/G021678/20140714079/ ; Junya Motomura, GDC 2015 slides: https://www.ggxrd.com/Motomura_Junya_GuiltyGearXrd.pdf | 2.2, 2.5 | verified in A07 and A04 on the same day; not reopened here |

A lead not used as a source: a Korean e-book on WikiDocs, "타격감은 어떻게 만들어지는가" ("How hit feel is made"), chapter 04-5: https://wikidocs.net/461487. It pointed me to the Slam Dunk interview and the Spider-Verse talk, which I then read myself.

**Project files** (commit `4bae6cd`)

| Id | File | Used for |
|---|---|---|
| P1 | `content/presentation/feedback.tres` and `game/content_types/feedback_library.gd` (`FPS := 30`, `impact_frames = 2`, heavy hit-stop 6 frames at 30) | 2.8, 2.9, R5, 5.1 |
| P2 | `game/battle/impact_frame.gd`, `game/battle/README.md` | 2.9 |
| P3 | `content/presentation/vfx.tres` (`hit_lines_count = 70`, `hit_lines_time = 0.18`, `hit_lines_alpha = 0.3`) | 2.9, R7 |
| P4 | `game/battle/effects_player.gd` (`_lines_pulse`, gated by the flashes setting) | 2.9, R7 |
| P5 | `game/battle/flash_limiter.gd` | 2.9, R8, R17 |
| P6 | `game/content_types/scene_fx_layer.gd` (shapes SHARDS, RING, SLASH …) | 2.9 |
| P7 | `docs/pipeline/authoring-animations.md` (ease words `in`, `out`, `inout`, `snap`, `over`, `hold`) | 2.9, R22 |
| P8 | `game/battle/scene_fx.gd` (every layer driven by its life share `f`) | 2.9 |
| P9 | `content/presentation/battle_presentation.tres`, `content/presentation/camera/attack_track.tres`, `actor_idle.tres`, `game/battle/battle_camera.gd` | T1, T2 |

**Tests** (scripts in `B11-scripts/`, all run on 2026-12-23; they read the repo and change nothing)

| Id | What | Files | Mark |
|---|---|---|---|
| T1 | Projectile paths through the attack camera: measured in Python, drawn in Godot 4.8-stable (compatibility renderer, software OpenGL, a blank scratch project) | `itano_paths.py`, `itano_render.gd`, `itano_table.txt`, `itano_paths_whole.png` (top left A, top right B, bottom left E, bottom right C; dots are frames), `itano_paths_frame20.png` (frame 20 with a 12-frame tail: top left A, top right E, bottom left C, bottom right F) | verified |
| T2 | Anime frames to game frames; camera lenses in film terms | `koma_table.py`, `koma.txt` | verified |
| T3 | A06's slash retimed with longer tame and kime; checked with `tools/anim/lint_recipe.py --moment heavy` (0 FAIL, 0 WARN) | `sakuga_retime.py`, `B11SakugaHeavy.json` | verified |

To run T1 again: `python3 -I itano_paths.py /tmp/itano.json`, then, in a blank Godot project that holds `itano_render.gd`, `xvfb-run -a godot --path <project> --rendering-driver opengl3 --script res://itano_render.gd -- /tmp/itano.json <out_dir>`. T3 needs A06's example recipe, which is in the shared project folder under `research/A06 arcs overlap settle/data/A06_example_slash.json`.
