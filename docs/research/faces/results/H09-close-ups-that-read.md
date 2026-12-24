# H09: Close-ups where an expression reads

Researched on 2026-12-24 against commit `f97733f`. **Every outside source in section 7 was opened on 2026-12-24, and every measurement was made on that date** with the scripts in [`H09-scripts/`](H09-scripts/); pictures are in [`H09-pictures/`](H09-pictures/). Every frame number is at 60 frames per second. Every lens number is the vertical angle of view in degrees, as Godot uses it.

**Checked again at the end** against `main` at `8f004d8`: the face shaders, Alice's face shapes and the numbers of the cameras used here are unchanged; one stage is new (2.6).

**Nothing here was run in Godot.** I drew the project's own models with a small drawing program of my own that copies the face shader, the cast shadow and the final colour curve. It has no outlines, no rim light, no hair shading and no effects. Trust its angles, sizes and "hidden" numbers most, its brightness numbers less.

## 1. Read this first

1. **The answer:** stand **0.9 m or further away with a narrow lens (10 to 20°)**, on the side of the face with the least hair, turned **no more than 30° from straight on** and between **20° below and 10° above**. Draw the **brows and lashes through the fringe**. Give the face **its own light direction** instead of the stage's. Keep flashes off the face while it changes. The safe ranges are in [section 8](#8-safe-ranges).
2. **How sure:** sure about the angles, sizes, hidden parts and today's light directions (measured or computed from the project's files, mostly on one model, Alice) and about what the makers say (read in their own talks). Medium on brightness limits. The exact cut-off lines are my own judgement. Nothing was judged in the running game.
3. **Try first:** draw Alice's `Brow` mesh a second time, see-through at **0.6**, where her fringe covers it. It is its own small mesh, and result 06 already tested the method in Godot 4.8. Her left brow is **83 % hidden** today even from straight in front, so half of every brow pose is thrown away.

**Marks.** **verified** = I read the original page or code, or measured it myself (then it says *measured*). **reported** = someone else says so. **guess** = my own judgement; test it. Codes such as S3, P2 and M4 are listed in section 7.

## 2. Findings

### 2.1 Words used here

| Word | Plain meaning |
|---|---|
| **Yaw** | How far to the side the camera (or light) stands, seen from the face. 0 = straight in front. In this report **+ is the hero's left, − is the hero's right** |
| **Pitch** | How far above (+) or below (−) the face it stands |
| **Lens** (field of view, FOV) | How wide the camera sees. Small number = narrow, like a telephoto lens |
| **Face height** | Chin to hairline, 0.165 m here (Welt 163, Saber 166, Archer 164 mm). **Share** = that height divided by the picture height |
| **Fringe** | The hair over the forehead |
| **Lightness (L\*)** | How light a colour looks, 0 = black, 100 = white. **Gap** = lightness of the skin minus lightness of the part next to it |
| **Key light** | The one main light of a stage |
| **Cast shadow** | The shadow one thing drops on another, such as hat on face. Different from shading, the dark side of a surface itself |
| **Painted face map** | A picture that says, for each spot of the face, at which light angle it turns dark. Artists draw the nose and cheek shadow this way |
| **Exposure, glow (bloom)** | Exposure = how bright the whole picture is made. Glow = light that spills out of very bright things |
| **Veil** | Even light lying over the face (from glow or a flash). Given as a share of the lit skin's own light |
| **Depth of field** | Blur in front of or behind the point in focus |
| **Stencil** | A small number written per pixel, so that a later drawing step can ask "is there hair here?" |

### 2.2 The five things that matter, by how much they changed the picture

All *measured* on Alice (M1, M4, M5, M6). "Expression signal" = how many pixels change when she goes from neutral to an expression, averaged over 8 expressions, compared with the view from straight in front.

| What | From → to | Effect |
|---|---|---|
| Camera height | 0° → 30° above | **−40 %** signal, because the hat brim covers the brows |
| Camera side | 0° → 45° | **−29 %** from her right, **−35 %** from her left |
| Brows and lashes drawn through the fringe | off → 0.6 | **+27 to +37 %** of the eye and brow signal |
| Too much light | light × exposure 0.5 → 3 | mouth line gap **15 → 7**: half of it is gone |
| Shadow or lit face | lit → in cast shadow (`alice_ultimate` stage) | mouth line gap **17 → 17**: almost nothing |

The last line matters. **In our game a face in shadow still reads, because our shadow colour is faint (only 2.5 to 5.4 L\* darker).** The light direction changes how good the face *looks*, not whether you can read it.

### 2.3 Camera angle

**Side angle, camera level** (*measured* on Alice, 1.6 m, 12° lens, M1)

| Yaw | Signal, from her right (−) | Signal, from her left (+) | Far eye, pixels drawn compared with front | Far half of the mouth |
|---|---|---|---|---|
| 0° | 1.00 | 1.00 | 100 % | 100 % |
| 20° | 0.95 | 0.93 | about 70 % | about 77 % |
| 30° | 0.87 | 0.83 | 54 % | 63 % |
| 45° | 0.71 | 0.65 | 28 to 31 % | 37 % |
| 60° | 0.50 | 0.43 | about 7 % | 11 % |
| 90° | 0.15 | 0.14 | gone | gone |

- Up to **30°** both eyes and most of the mouth still act. At **45°** the far eye is a sliver. From **60°** you see half a face. **verified** (*measured*). Calling 30° "safe" and 45° "limit" is my line: **guess**.
- **Each face has a good side.** From straight in front, hair covers 83 % of Alice's left brow, 35 % of her right brow, 11 % of the left eye and 4 % of the right. From her left at 45° the right brow is 96 % hidden too. From her right it stays 38 % hidden. So film her from **her right**. **verified** (*measured*). In our camera files a positive `side` value stands on the hero's right, so Alice's close-ups are already on the good side **verified** (read, P4).
- **Height** (camera in front): −30° 0.98, −20° 1.03, −10° 1.04, 0° 1.00, **+10° 0.96, +20° 0.84, +30° 0.60**, +40° 0.28. Slightly below is as good as level; above is bad **for a hero with a hat**. Turned 30° to her right it falls faster: +20° 0.63, +30° 0.13. **verified** (*measured*).
- **Height changes the mood.** A Noh mask tilted forward (seen from above) was judged happier, tilted back (from below) sadder; a scanned human face gave a similar effect. Japanese viewers reversed it at an extreme forward tilt. **verified** (abstract, S12). For an anime face: **guess**, but a cheap test: a proud or cruel smile a little from below, a sweet one a little from above.
- **People read a full side view worse too.** Fear, anger and sadness were recognised less well in full profile (132 students, real faces); the other emotions were not **verified** (abstract, S10). In a second study a profile made **every** expression look weaker **verified** (abstract, S11).
- **What to protect first.** On cartoon versions of faces the mouth alone was enough to show happiness, and the brows alone to show sadness **verified** (abstract, S9). So never hide the mouth of a smile or the brows of a sad face.
- **Live2D** (the tool behind many moving 2D anime faces) gives head turns a normal range of **−30 to +30**, and −45 to +45 for models that need more **verified** (S8). It matches the limits above. That is a match, not a proof.

![Alice, angry, at twelve camera angles](H09-pictures/angles.jpg)

### 2.4 Lens and distance

- **Distance swells the nose. The lens only crops.** The closer the camera, the bigger the nose looks next to the eyes: **0.5 m 8 %, 0.7 m 5.8 %, 0.85 m 4.7 %, 1.0 m 4.0 %, 1.4 m 2.8 %, 2 m 1.9 %** (Welt, nose tip 38 mm in front of the eyes; Alice 29 to 46 mm depending on the point used). **verified** (*measured*, M2).
- **Real photos point the same way:** the same men photographed at 45 cm were rated less trustworthy, competent and attractive than at 135 cm; small effects, 18 faces **verified** (S13). Carrying that over to anime faces: **guess**.
- **Star Rail's ultimates:** the close-ups measured in result F02 start at **9.8 to 16.6° of lens from 0.9 to 2.1 m**, within 42° of straight on. With a 0.165 m face they fill **35 to 96 %** of the picture height **verified** (measured in F02; the share is my sum, M3).
- **Arc System Works flattens its battle picture:** 30 % perspective mixed with 70 % without perspective. In cutscenes they keep the lens and stretch the character instead **verified** (S1).
- **Our cut-in** (0.7 m, 22°) can become **1.0 m, 15.5°**: same size, nose swell 5.8 → 4.0 %. Our two worst are the end of `alice_ult` (0.68 m, 35°) and `face_close` (0.75 → 0.68 m, 43 → 42°). **verified** (*computed*, P4, M3).

**Lens that gives a face its share of the picture** (0.165 m face). Our camera key refuses lenses under 10°, so stay above it **verified** (F02, P4).

| Share (pixels at 1080p) | 1.0 m | 1.2 m | 1.4 m | 1.6 m | 2.0 m |
|---|---|---|---|---|---|
| 20 % (216) | 44.8 | 37.9 | 32.8 | 28.9 | 23.3 |
| 30 % (324) | 30.8 | 25.8 | 22.2 | 19.5 | 15.7 |
| 39 % (421) | 23.9 | 20.0 | 17.2 | 15.1 | 12.1 |
| 50 % (540) | 18.7 | 15.7 | 13.4 | 11.8 | too narrow |
| 63 % (680) | 14.9 | 12.5 | 10.7 | too narrow | too narrow |
| 80 % (864) | 11.8 | too narrow | too narrow | too narrow | too narrow |

### 2.5 How big the face should be

**What each shape needs.** Face height in pixels at which a shape at full weight moves something by 2 pixels (*measured* on Alice, M7). At weight 0.5 double it. The 2-pixel line is a **guess**.

| Shape | Pixels | Shape | Pixels |
|---|---|---|---|
| Mouth_A01, Mouth_Smile02 | 23 | Mouth_Smile01 | 56 |
| Brow_Down | 27 | Mouth_Angry02 | 66 |
| Eye_WinkA | 30 | Mouth_Doya01 | 82 |
| Brow_Angry | 37 | Eye_Ha | 84 |
| Brow_Up | 38 | Mouth_Doya02 | 91 |
| Eye_Hostility, Eye_Jito | 48, 49 | Brow_Smily | 104 |
| Brow_Trouble | 55 | **Eye_Lowereyelid** | **141** |

So her **smug** and **half smile** are close-up faces: at 100 pixels they are almost not there. **Open mouth, frown and wink** survive in battle shots.

**Size per kind of beat.** The kinds and lines are my **guess**, set from the table above, F02's Star Rail shots and our own shots. No maker gives such numbers in what I read.

| Beat | Share of picture height | Pixels | What to act with |
|---|---|---|---|
| Battle camera | under 7 % | 15 to 70 (D02) | Eyes shut, mouth open, big smile |
| Reaction (hit, glance) | 7 to 20 % | 75 to 216 | Plus brows and lids |
| Talk or idle close-up | 20 to 40 % | 216 to 430 | Everything, weights 0.5 and up |
| Ultimate or taunt close-up | 35 to 70 % | 380 to 760 | Everything, small moves too |
| Eyes only | 70 to 110 % | 760 and up | Eyes and brows; the mouth may leave the picture |

- **Kafka's** ultimate still fills 32 to 37 % **verified** (*measured* on one still, M8).
- The team of the cel-look game Madoka Magica Magia Exedra keeps weapons off the face and faces inside the middle 4:3 part of the picture **reported** (F02 read the report of their talk).

### 2.6 Face light: today it comes from behind

**The finding.** Heroes stand facing the enemies. I computed from the stage files where each stage's key light comes from, seen from the hero's face (M5, P2, P3):

| Stage | Light yaw | Light height | Painted-map face that is lit (Welt / Saber) |
|---|---|---|---|
| plain | −91° | 45° | 53 / 49 % |
| cave | −101° | 55° | 36 / 34 % |
| ultimate, welt_ultimate | −136° | 38° | 9 / 9 % |
| marsh | −151° | 42° | 7 / 9 % |
| ruins, obsidian_duel | −156° | 40°, 55° | 7 / 9 % |
| forest | −161° | 45° | 7 / 9 % |
| ember_wastes | −171° | 30° | 4 / 6 % |
| boss_arena, alice_ultimate | 179° | 35°, 30° | 3 / 5 % |

- **In 9 of 11 stages the key light is 136 to 179° round, behind the hero.** The painted nose and cheek shadow we already built is then almost never seen: the whole face is one flat shadow colour. In `plain` the light sits at 91°, in the zone where the painted shadow jumps. Alice's face skin is 100 % in the cast shadow of her own hair and hat in every stage but `plain` (80 %). **verified** (*computed* from the files; not seen in the engine; a head that turns changes it by up to 35°).
- **Newer stage:** `dirt_duel` arrived on `main` (commit `8f004d8`) after I measured. Its light comes from +114°, 38° high: again behind the side of the face. So on today's `main` no stage of the 12 lights a hero's face from the front. Its key light is also strong (1.7), so rule 15 needs a look there. **verified** (*computed*)
- Nothing in our code turns the light for a face **verified** (read, P2).

**What the makers do**

- **Star Rail turns the characters' light with the camera.** Its battle data calls `SyncCharLightAndCameraDir` 134 times across 45 heroes **verified** that it exists and is used (F03); how it works inside: **guess** from its name.
- **Arc System Works:** each fighter has its own light direction, chosen to look best in the idle pose and changed by hand **every frame** in cutscenes **verified** (S1, S2). In Guilty Gear Strive a system can force the light and shade of single parts "even if it isn't accurate" **verified** (S5).
- **Granblue Fantasy: Relink:** separate lights for every character in every shot, face brighter than the rest, shadow colour tuned per shot **verified** (S4).
- Shadow is the hardest thing to leave to the computer, says Arc System Works' Junya Motomura; its edges go ragged. His 2015 rule: "It's either lit or not", because every bit of noise on the surface distracts **verified** (S2, S3).

**Where to put the light** (*measured* on Welt's and Saber's painted maps, M4)

| Light yaw from the face | Lit part of the face (Welt) | Look |
|---|---|---|
| 0 to 40° | 98 to 99 % | Clean face, no shadow shape. For sweet, open, surprised |
| **50 to 65°** | 95 to about 80 % | **Nose and cheek shadow shows.** For sly, serious, angry |
| 65 to 100° | about 80 to 37 % | Border runs over nose, eye and mouth and moves fastest. Avoid |
| 110 to 180° | 29 to 3 % | All shadow. Only for a dark-face shot |

- The light's **height does nothing to the painted shadow**: the shader flattens the light onto the head's level plane **verified** (read, P1). Height only matters for cast shadows.
- **Cast shadow on the eyes** (Alice, light in front, part of left / right eye in shadow): light 0° high 6 / 5 %, **15° 15 / 11 %, 30° 27 / 41 %, 45° 86 / 75 %**. From 45° to the side even a level light covers one eye by 41 to 44 %. **verified** (*measured*). So keep a real light **15° high or lower**, or let the face take no cast shadow in close-ups.

### 2.7 Painted map or surface shape, and flicker

- **Painted map wins on shape.** With the light 50° round, Welt's painted shadow has 2 dark patches and a border 919 pixels long; shading from the surface has 6 patches and 2,255 pixels. Saber: 732 against 1,705. **verified** (*measured*, M4)
- **It does not flicker less.** When the light turns by 2°, up to **5.0 %** of Welt's face flips with the map against 3.0 % with the surface (Saber 3.6 against 4.0 %). The map jumps near 50, 70 and 95°. **verified** (*measured*). So the fix for flicker is not the map. It is **not moving the light across the jumps**:
  1. Fix the light to the **head**, not the stage, for the whole shot.
  2. Change it only **on a cut**.
  3. If it must travel in a shot, stay inside 0 to 45°.
  4. A border softness of **0.03** (Welt's value) leaves a half-lit band over about 3 % of the face, 0.1 over 9 %. Keep 0.02 to 0.05.
- **Alice has no shadow shape at all.** Her face uses the body shader with a flat colour strip, so only cast shadows ever show **verified** (read, P1). Result 27 already has `face_sdf_from_masks.py`, which builds a painted map from 5 to 7 painted masks. That is the way to give her one. Until then keep her face **fully lit** in close-ups.
- miHoYo's 2018 talk also weakens normal shading on faces with a painted mask **verified** (S6). Unity's free toon shader has painted "shading position maps" for fixed shadows **verified** (G3).

![Rows: Welt painted map, Welt surface shape, Saber painted map, Saber surface shape. Light yaw 30, 50, 60, 70, 80, 95, 120](H09-pictures/shadow-painted-vs-surface.jpg)

### 2.8 Eyes, brows and the fringe

- **Drawing brows and lashes through the fringe** (*measured*, M6; four expressions, eye and brow pixels that change):

| Camera | off | 0.4 | 0.6 | 0.8 |
|---|---|---|---|---|
| In front | 12,971 | +20 % | **+27 %** | +28 % |
| 25° to her right | 11,613 | +24 % | **+32 %** | +32 % |
| 25° to her left | 11,139 | +28 % | **+37 %** | +38 % |
| 15° above | 11,114 | +27 % | **+35 %** | +36 % |

  Above 0.6 nothing more is won. Half smile gains most (about +70 %), angry least (+13 %).
- **Do it on the right meshes.** `Brow` holds only brows, so it can go through whole. **`Face_Eye` also holds the forehead skin**, so only its dark lash pixels may go through, or her forehead shows on top of her hair. That happened in my first try. Only the fringe may be see-through, never the hat. Lashes laid over the long side locks look odd, so leave those out. **verified** (*measured* and looked at)
- **Star Rail does this**: a fan rebuild of its shader makes the hair see-through over the eyes and fades the effect with the view angle: gone at 70° to the side or 45° up or down **verified** for the rebuild's code (G1), **reported** for the game. Copy the idea, not the code: it is under the GPL.
- **Today's cheapest gain:** the half smile raises the **left** brow, the hidden one. Swap left and right: brow pixels **+43 %** from 20° to her right, +27 % in front, +23 % from her left. Leave **smug** as it is: swapped it gets slightly worse. **verified** (*measured*, M6)
- **Eye light.** In the same fan rebuild the eyes never take the face's hard shadow. They have a softer one of their own and stay at least partly lit **reported** (G1). In ours, bone-face eyes take the same shadow as the skin **verified** (read, P1). Size and movement of the eye light: see H03.
- **A dark face is carried by the eyes.** In Kafka's ultimate still the whole face lies in shadow (skin L\* 33). Her irises are at 62 with spots of 92 to 94, there is a lit patch on the nose (64) and a thin lit edge on the cheek (63). The mouth line is only 8 to 12 darker than the skin. **verified** (*measured* on one still, M8). So for a dark shot make the eyes at least **25 lighter** than the skin, and do not count on the mouth.
- **Shade under the fringe.** The fan rebuild draws a small fringe shadow on the forehead, shifted on screen by a fixed amount instead of cast by the light **reported** (G1). It never slides over the eyes. A real cast shadow does (2.6).

![Rows: in front, 25° to her right, 25° to her left. Columns: off, 0.4, 0.6, 0.8](H09-pictures/brows-through-hair.jpg)

### 2.9 Blush and shade marks

- **How it is stored:** Star Rail faces carry one extra picture with three channels: blush, a "shy" mark, and darkening of the face. Each fades from 0 to 1 per expression **reported** (result 06, G1). Live2D has a standard blush slider from 0 to 1, with a default for each character **verified** (S8).
- Arc System Works swaps parts or pictures for comic eyes and anger marks, and adds small extra pieces of mesh for a shadow or crease it wants **verified** (S1, S7). It also turned the surface directions under Sol's eye so that a clean triangle goes dark there at its own moment **verified** (S3).
- **When do games add them? Not found.** No talk or document I opened gives a rule. My **guess**: blush 0.3 to 0.6 with embarrassment, delight or strong effort, over 20 to 30 frames, off again over 60 or more. Face darkening for menace or shock only, on a cut or over 4 to 8 frames.
- Alice's face picture has a faint painted blush. We have no code for more **verified** (read, P1).

### 2.10 The mouth at three-quarter view

- **The drawn cheat:** in a three-quarter view the mouth is drawn further toward the viewer's side than a real head would have it, so that it stays readable. 3D studios copy it by reshaping the face for that camera.
  - **Arc System Works** moves eyes, nose and mouth a long way for a single shot: what looks right on the player's screen is right. When the camera circles, the nose is corrected **every frame** **verified** (S1).
  - **Motomura:** "Every feature adjusted every keyframe." A part that keeps its shape perfectly while it turns is recognised at once as a stiff 3D object **verified** (S2).
  - **Granblue Fantasy: Relink** automates it: the face reshapes itself by view angle. For Lyria seen from below the cheek shrinks and ear and brow move; from above the chin and brow gap are corrected. Ultimate cut-ins get their own face outline, mouth place and vowel mouths **verified** (S4).
- **On Alice** I slid the mouth toward the camera (*measured*, M9). Width of the far half compared with the near half:

| Camera yaw | 0 mm | 3 mm | 6 mm | 9 mm | 14 mm |
|---|---|---|---|---|---|
| 25°, half smile | 63 % | 67 % | **70 %** | 74 % | 83 % |
| 35°, big grin | 69 % | 72 % | **76 %** | 80 % | 89 % |
| 45°, angry | 41 % | 44 % | 48 % | **52 %** | 61 % |
| 60°, surprised | 37 % | 42 % | 47 % | 52 % | 63 % |

  By eye it stays clean to about **6 mm at 25 to 35°** and **9 mm at 45°**. Beyond that the jaw outline dents. The gain is modest: +7 points at 6 mm. Do it after the camera, brow and light rules.
- **No shape we have moves her mouth sideways** **verified** (read, P5). It needs a new shape, which is H06's subject: move the lips and the skin around them, fading to 0 at the jaw line.

![Rows: 25, 35, 45, 60°. Columns: 0, 3, 6, 9, 14 mm](H09-pictures/mouth-shift.jpg)

### 2.11 What washes a face out

**Total light on the face** (key light plus the stage's even light, × exposure; Godot's AgX colour curve as our stages set it; *measured* on Alice, M10). The numbers are gaps to the skin.

| Light × exposure | Skin L\* | Mouth line | Brow | Iris |
|---|---|---|---|---|
| 0.1 | 33 | 12 | 18 | 20 |
| 0.2 | 48 | 15 | 23 | 25 |
| **0.35 to 0.5** | **60 to 67** | **16** | **25** | **28** |
| 1.0 | 79 | 13 | 21 | 25 |
| 1.5 | 85 | 11 | 19 | 22 |
| 3.0 | 91 | 7 | 14 | 16 |
| 5.0 | 95 | 5 | 10 | 12 |

- **Best near 0.35 to 0.5, fine up to about 1.5, half gone at 3.**
- **Veil:** 10 % of the skin's own light costs 2 of the 13 points of mouth gap, 20 % costs 4, 50 % costs 7. Keep it to **10 %**, never over **20 %** while the face changes.
- **Our glow at normal light is fine:** 4 % (`plain`), 5 % (`alice_ultimate`), 9 % (`welt_ultimate`). **During a flash that pushes the skin's light to 3 it is 70, 42 and 76 %.** So the flash itself, not the glow setting, kills the face. **verified** (*computed* from Godot 4.8's own glow formula, G2; glow from bright effects next to the face is not counted, so the real number is higher)
- **Coloured light:** full purple or orange costs little (mouth gap 13 → 11) and blue nothing. **Red is the dangerous one on Alice**: 25 % red 11, 50 % 9, 100 % 6, because pale skin turns the colour of her lips and eyes. Keep red to **25 %** on the face, 50 % for a moment.
- **Arc System Works** does not let glowing effects light their surroundings **verified** (S1). **MToon**, a free toon shader, never lets the lit skin get brighter than its painted colour, and has one slider that turns coloured light grey **verified** (G4). **Unity Toon Shader** has "Limit Light Intensity" against white-out and lets one material ignore the light's colour **verified** (G3).
- **Depth of field:** we have none **verified** (read, P2). If it is added: Godot's blur is `amount × 64` pixels at most **verified** (G2). Start the far blur at least **0.10 m behind the face**: the far ear stays sharp, and a wall 3 m back blurs by 3 to 10 pixels at amount 0.05 to 0.15 **verified** (*computed*). A blur that starts at the face softens it by about half a pixel.

## 3. Rules table

★ = [`check_closeup.py`](H09-scripts/check_closeup.py) checks it. "Share" = face height ÷ picture height. Mark: the facts behind the rule / the exact number.

| # | Rule (an instruction) | Numbers | Which moments | How to check it | Source | Mark |
|---|---|---|---|---|---|---|
| 1 | Film a face from 0.9 m or further and set its size with the lens | 0.9 to 1.6 m; lens 10 to 20° (up to 26° for a talk close-up); never under 0.85 m | Every close-up | Script: read the camera keys | M2, F02, S13 | verified / guess |
| 2 | Turn the camera at most 30° from the face | 0 to 30°; 45° at most and only for a mood shot; 60° never for a face that acts | Every close-up | Script: camera yaw against the head bone | M1, S8, S10, S11 | verified / guess |
| 3 | Stand on the side with less hair | Alice: her right, `side` **+**. For another hero draw both sides and take the one with fewer hidden pixels | Every close-up | ★ brow and eye hidden | M1, P4 | verified |
| 4 | Keep the camera level or a little below | −20 to +10°; +20° at most; with a hat never above that | Every close-up | Script: camera pitch | M1 | verified / guess |
| 5 | Make the face as big as its smallest move needs | Talk 0.20 to 0.40, ultimate 0.35 to 0.70, eyes 0.70 and up; smug and half smile from 180 px | Per beat (2.5) | ★ face height | M7, F02 | verified / guess |
| 6 | Hold the camera still while the face changes | No cut, shake or flash for the frames of the change and 20 after it | Every key change | Script: compare cues with the move | D02, M10 | guess |
| 7 | Draw the brows through the fringe | Alpha 0.6 (0.4 to 0.7) up to about 42° yaw, then fading to 0 at 70° (5.4) | All views, fringe only, never the hat | ★ brow hidden ≤ 0.5 | M6, G1, result 06 | verified / the fade is reported |
| 8 | Draw lashes and pupils through it too, with a mask | Same alpha; only pixels of `Face_Eye` that are lash | Close-ups | Eye: no forehead skin on top of hair | M6 | verified |
| 9 | Act with the brow that shows | Alice half smile: `Brow_Up_R` 0.35, `Brow_Smily_L` 0.6 (swap of today). Leave smug as it is | Half smile | ★ signal; eye | M6 | verified |
| 10 | Give the face its own light direction, tied to the head | See 2.6: the stage light is behind the hero in 9 of 11 stages | Every close-up | Script: light yaw in the head's space | S1, S2, S4, S5, F03, M5 | verified |
| 11 | Pick the light side angle by mood | Open and sweet 20 to 40°; sly, serious, angry 50 to 65°; never 65 to 100° | Painted-map faces | Script | M4 | verified / guess |
| 12 | Keep the light still in a shot | Change it on the cut; a move inside a shot stays in 0 to 45° | Every close-up | Script: light angle per frame; eye for jumps | M4 | verified |
| 13 | Keep cast shadows off the eyes | Real light 0 to 15° high and under 45° round, or `shadow_receive` 0 on all face parts | Close-ups, above all with a hat | Eye; ★ iris gap | M4 | verified |
| 14 | Keep Alice's face fully lit until she has a painted map | `shadow_receive` 0 on `Face`, `Face_Eye`, `Brow`, `Pupil`, `EyeStar` | Her close-ups | Eye | P1, M5 | verified / guess |
| 15 | Keep the face's light in the middle | Light × exposure 0.35 to 1.5; skin L\* 45 to 90 | Every close-up | ★ skin lightness | M10 | verified / guess |
| 16 | Cap the face's brightness | Total light on the skin never over 1.5, whatever the effects do | Flashes, ultimates | ★ burnt pixels ≤ 2 % | M10, G3, G4 | verified / guess |
| 17 | Keep a flash off the face change | Flash before frame 0 or after the hold; veil ≤ 10 %, 20 % at most | Every key change | ★ mouth gap ≥ 8, brow ≥ 12, iris ≥ 15 | M10, G2 | verified / guess |
| 18 | Limit red light on pale skin | ≤ 25 % red, 50 % for under 10 frames; purple, orange and blue are safe | Red stages, crimson flashes | ★ mouth gap | M10 | verified / guess |
| 19 | Dark face: let the eyes carry it | Skin L\* 28 to 45, eyes at least 25 lighter, small lit patch on the nose | Menace, once per ultimate at most | ★ iris gap ≥ 25 | M8 | verified on one still / guess |
| 20 | Give the eyes their own, softer shadow | Eyes at least 0.8 lit when the skin is in shadow | Bone faces | ★ iris gap | G1 | reported / guess |
| 21 | Never blur the face | Far blur starts ≥ 0.10 m behind it, amount 0.05 to 0.15 | If depth of field is added | Eye: far ear sharp | G2, M11 | verified / guess |
| 22 | Slide the mouth toward the camera | 3 to 6 mm at 25 to 35°, up to 9 mm at 45°; 0 under 15° | Held three-quarter close-ups, new shape needed | Eye: no dent in the jaw | S1, S2, S4, M9 | verified / guess |
| 23 | Keep props, hands and effects off mouth and brows | Mouth hidden ≤ 10 %, eye ≤ 25 %, brow ≤ 50 % | Every close-up | ★ hidden | S9, F02 | guess for the numbers |
| 24 | Blush only on purpose | 0.3 to 0.6; 20 to 30 frames in, 60 or more out | Embarrassed, delighted, effort | Eye | S8; timing none | guess |

**The checker.** `python check_closeup.py SHOT.png --ids IDS.png --bare BARE.png --neutral NEUTRAL.png --beat cutin` prints PASS, WARN or FAIL per line. `IDS` is the same frame in flat colours (skin red, iris green, mouth blue, brows yellow, eye white cyan, all else black), `BARE` the same without hair and hat, `NEUTRAL` the frame with the neutral face. I tried it on three drawn frames: a good one passes with one warning, a bad one (40° to the side, 25° above, light 4) gets 8 fails, a too dark one fails on the eyes. It has **never seen a real game frame**, so tune the limits on the first ten.

## 4. Symptoms table

| What looks wrong | Likely cause | Fix |
|---|---|---|
| The smirk is there in the data but nobody sees it | Face too small: `Mouth_Doya01/02` need 82 to 91 px at full weight | Rule 5: share 0.20 or more, or use a bigger mouth for that shot |
| Brow poses do nothing | They are under the fringe | Rules 7 and 9 |
| Nose looks big, face looks like a selfie | Camera at 0.7 m or closer with a wide lens | Rule 1: step back, narrow the lens |
| One eye vanishes | Yaw over 45° | Rule 2 |
| The hat brim cuts off the brows | Camera more than 10 to 20° above | Rule 4 |
| Face is one flat, slightly dull colour | Key light behind the hero, all in shadow colour | Rule 10 |
| The nose shadow never shows although the map exists | Same | Rules 10 and 11 |
| Shadow hops across the face when the head turns | Light passes 50, 70 or 95° | Rule 12: tie the light to the head |
| Dark band over the eyes | Cast shadow of hat or fringe, light over 15° high | Rule 13 |
| Face goes white in the ultimate | Flash or effect light pushes the skin over 1.5 to 3 | Rules 16 and 17 |
| Mouth disappears in the red flash | Red light on pale skin | Rule 18 |
| Forehead skin shows on top of the hair | All of `Face_Eye` was drawn through | Rule 8: lash mask |
| Face lies "flat on its side", mouth slides off the edge at 35 to 45° | Correct 3D, but not how anime draws it | Rule 22, or less yaw |
| Jaw has a dent at three-quarter view | Mouth slid too far | At most 6 mm at 35° |
| The dark shot looks dead | Eyes as dark as the skin | Rule 19: eyes 25 lighter |

## 5. Worked examples

### 5.1 "I know something you don't": Alice's first ultimate close-up, 80 frames

The camera is the one the shot has today: 1.07 m, 14° lens, 20° to her right, face 63 % of the picture height. Shot frame 0 is move frame −255. Only the face, the light and the fringe change. The timing follows H01 (lids and brows 18 frames, mouth 24, starting 3 frames later); the choice of beat is mine (**guess**). If a voice line plays over it, the lip movement owns the mouth keys and the lids and brows stay as they are (H07).

| Frame | What | Key |
|---|---|---|
| 0 | Cut. Face light on, tied to the head | Light yaw −25° (her right, camera side), 10° up; light × exposure 0.5; `shadow_receive` 0 on the face parts; brows and lashes through the fringe 0.6 |
| 0 to 12 | Quiet face, so there is something to change from | `Mouth_Doya01` 0.3, all else 0 |
| 12 to 30 | Lids narrow and brows part, slow-fast-slow | `Eye_Jito` 0 → 0.55, `Brow_Up_L` 0 → 0.8, `Brow_Down_R` 0 → 0.5 |
| 15 to 39 | The smirk follows | `Mouth_Doya01` 0.3 → 0, `Mouth_Doya02` 0 → 0.8 |
| 39 to 72 | Hold. The smile swells a little, no blink | `Mouth_Doya02` 0.8 → 0.85 |
| 0 to 72 | Nothing else | No shake, no flash, no camera move |
| 72 to 80 | Flash or whip into the next shot is allowed now | Cut at 80 |

![Top: as drawn today. Bottom: brows, lashes and pupils through the fringe at 0.6. Frames 0, 21, 30, 39, 72](H09-pictures/worked-example.jpg)

I drew it at five frames and ran the checker (M12). **Today's way fails on every frame** (her left brow is 83 to 85 % hidden). **With the fringe trick nothing fails from frame 21 on.** Frame 0 fails only "the expression changes", as it should: it is the start face. One warning stays: her narrowed eyes are 14 lighter than the skin and the limit is 15, so give the eye light a small lift there (H03).

### 5.2 The final push-in of the same ultimate (shot frames 598 to 646)

| | Frame 598 | Frame 646 | Result |
|---|---|---|---|
| Today | `back` −2.397, `side` 0.51, `height` −0.30, lens 35° | `back` −0.659, `side` 0.14, `height` 0.08, lens 35° | 0.68 m, share 39 %, nose swell about 6 % |
| Proposed | the same | `back` −1.174, `side` 0.25, `height` 0.08, lens **20°** | 1.2 m, share 39 %, nose swell about 3.3 % |

Same picture size at the end, calmer face. The camera travels less, so if the rush feels weaker, start it further back. For `face_close`: `back` −1.157 → −1.068, `side` 0.32 → 0.28, lens 26° gives 30 to 33 % from 1.2 → 1.1 m (today 28 to 32 %). **verified** (*computed*); that nothing stands between camera and face at the new distance is **not checked**.

### 5.3 Code for the face light (not run)

In `toon_face.gdshader`. The shader already receives `head_forward` and `head_right` per fighter, so this adds one more value. Godot allows 16 of these per shader **verified** (G2).

```glsl
instance uniform vec4 face_light = vec4(0.0);  // xyz: where the light comes FROM, world space. w: 0 = stage light, 1 = this light

// in light(), directional branch, replace the first and the shadow line:
vec3 L = face_light.w > 0.5 ? normalize(face_light.xyz) : normalize((INV_VIEW_MATRIX * vec4(LIGHT, 0.0)).xyz);
float shadow = mix(1.0, ATTENUATION, face_light.w > 0.5 ? 0.0 : shadow_receive);
```

The game side, once per tick while the close-up runs, next to the line that sets `head_forward`. `yaw` is + for the hero's left:

```gdscript
var up := right.cross(forward)
var y := deg_to_rad(yaw); var p := deg_to_rad(pitch)
var dir := (forward * cos(y) - right * sin(y)) * cos(p) + up * sin(p)
mesh.set_instance_shader_parameter("face_light", Vector4(dir.x, dir.y, dir.z, 1.0))
```

It is an on/off switch on purpose: fading from a light behind the head to one in front would cross all three jumps. Alice's face parts use `toon_body.gdshader`, so for her set `shadow_receive` to 0 for the shot instead. The sums are checked on paper only.

### 5.4 Brows through the fringe, step by step (method tested in result 06, not on Alice)

1. The fringe material writes stencil **4** after the brows are drawn. Hat and other hair do not.
2. The `Brow` material gets a `next_pass`: same look, see-through, `stencil_mode read, compare_equal, 4;`, depth test off, alpha **0.6**.
3. Fade it in side views, or the far brow shows through the side of the head. The fan rebuild's rule, turned round (G1): alpha = the smallest of `0.6`, `1 − (1 − cos yaw) ÷ 0.658` and `1 − (1 − cos pitch) ÷ 0.293`, never under 0. That stays at 0.6 up to 42° to the side and 28° up or down, and reaches 0 at 70° and 45°.
4. Lashes and pupils: the same pass, with a mask picture that is white only on the lash pixels.
5. **Watch out:** the impact frames use stencil value **1** (`impact_ink.gdshader` writes it, `impact_paper.gdshader` reads it) **verified** (read, P1). A pixel holds one value, so during impact frames switch this trick off.

### 5.5 Order of work

1. Swap the half smile's brows: two names in `face_shapes.json` (rule 9).
2. Brow mesh through the fringe (rule 7).
3. New numbers for the two close cameras (5.2).
4. Face light for bone faces, no cast shadow for Alice's face in close-ups (rules 10, 13, 14).
5. Brightness cap in both face shaders (rule 16).
6. Lash mask (rule 8), then Alice's painted map with result 27's tool, then the mouth slide.

## 6. What is unknown or disputed

- **Not seen in the engine.** All light, glow and hiding numbers come from my own drawing program and from formulas. Rim light, outlines, hair shading and effects are missing in it. I looked at the project's saved captures: the faces there are too small or too stylised to prove or disprove the light finding. **First job: one real close-up in `boss_arena`, with and without the face light.**
- **Most angle and hiding numbers are Alice's**: hat, heavy fringe, pale skin. For a hero without a hat the "from above" limit is probably looser. Run `angle_sweep.py` once per hero.
- **"Signal" counts changed pixels.** It does not ask people what they read. No study on anime 3D faces by angle was found.
- **How Star Rail's light sync works** is only known by its name and its use. How its shader treats faces comes from fans, not from miHoYo. No first-party Chinese page about face shading was found; the bilibili article search showed no results in my browser.
- **When games add blush and shade marks:** not found in any first-party source.
- **Light direction and reading an expression:** one PubMed search, first 20 of 43 titles read, no study found.
- **Painted map or surface?** The makers disagree in method. miHoYo weakens the normal shading with a painted mask, Cygames lights every character by hand in every shot, Arc System Works turns surface directions by hand and moves the light per frame. All end at the same goal: few, clean, planned shadow shapes.
- **Could not be read:** Arc System Works' academy page did not load. Web search is switched off for this account, so I went to known makers' pages directly and may have missed talks. One shell command that would have installed graphics packages and fetched another page of a 4Gamer article was blocked by a rule on this account, and I left both out. The GDC talks on Genshin Impact and Star Rail were not opened. miHoYo's 2021 talk on Genshin for consoles was read up to slide 49 of 86 and says nothing about faces.

## 7. Sources

All opened on 2026-12-24. S = read on the web, G = code read at the named commit, P = this project, F/D/H = earlier results, M = my measurements.

| Code | Source |
|---|---|
| S1 | 4Gamer, Zenji Nishikawa on Guilty Gear Xrd's 3D graphics, part 2, with Arc System Works (Japanese, 2014-07-26): https://www.4gamer.net/games/216/G021678/20140714079/ |
| S2 | Junya Motomura, Arc System Works, GDC 2015 slides, pages 9 to 29: https://media.gdcvault.com/gdc2015/presentations/Motomura_Junya_GuiltyGearXrd.pdf |
| S3 | CGWORLD, CEDEC 2016 round table on cel-look animation (Japanese, 2016-09-21): https://cgworld.jp/article/201609-cedec-cell.html |
| S4 | CGWORLD vol. 309 on Granblue Fantasy: Relink (Japanese, 2024-05): faces https://cgworld.jp/article/202405-cgw309-relink01.html, cut-in and mouths https://cgworld.jp/article/202405-cgw309-relink03.html, light https://cgworld.jp/article/202405-cgw309-relink04.html |
| S5 | Unreal Engine interview on Guilty Gear Strive (2021-06-23): https://www.unrealengine.com/developer-interviews/how-guilty-gear--strive--hits-an-ultra-combo-with-groundbreaking-visuals-and-gameplay |
| S6 | miHoYo, Unite Tokyo 2018 slides (Japanese), slides 17 to 29 and 55: https://www.docswell.com/s/UnityJapan/KWLQP5-unite-tokyo-20183rd |
| S7 | CGWORLD, Arc System Works interview (Japanese, 2025-08-08, promotional): https://cgworld.jp/special-feature/202508-asw.html |
| S8 | Live2D, standard parameter list (updated 2021-08-26): https://docs.live2d.com/en/cubism-editor-manual/standard-parameter-list/ |
| S9 | Zhang and others 2021, facial features and emotion in cartoon faces (abstract and captions): https://pubmed.ncbi.nlm.nih.gov/34447333/ |
| S10 | Surcinelli and others 2022, frontal and profile views (abstract): https://pubmed.ncbi.nlm.nih.gov/34039106/ |
| S11 | Guo and Shaw 2015, viewing angle and perceived strength (abstract): https://pubmed.ncbi.nlm.nih.gov/25531122/ |
| S12 | Lyons and others 2000, the Noh mask effect (abstract): https://pubmed.ncbi.nlm.nih.gov/11413638/ |
| S13 | Bryan and others 2012, camera distance and social judgement: https://pmc.ncbi.nlm.nih.gov/articles/PMC3448657/ |
| G1 | StarRailNPRShader, a fan rebuild for Unity, GPL, commit `bf44567`, `Shaders/Character/CharFaceCore.hlsl` and `CharHairCore.hlsl` lines 221 to 226: https://github.com/stalomeow/starrailnprshader |
| G2 | Godot 4.8-stable, commit `6b1d992`: glow in `servers/rendering/renderer_rd/shaders/effects/copy.glsl`, blur in `bokeh_dof.glsl`, AgX in `environment_storage.cpp`, the 16 limit in `shader_language.h`: https://github.com/godotengine/godot |
| G3 | Unity Toon Shader, commit `531c4de`, `SceneLight.md` and `Basic.md`: https://github.com/Unity-Technologies/com.unity.toonshader |
| G4 | MToon, commit `42b0316`, `MToonCore.cginc` lines 180 to 222: https://github.com/Santarh/mtoon |
| P1 | `game/battle/toon_face.gdshader`, `toon_body.gdshader`, `impact_ink.gdshader`, `impact_paper.gdshader`; `welt_toon.tres` and Alice's materials |
| P2 | `game/battle/lighting_director.gd`, `content/lighting/*.tres` |
| P3 | `content/presentation/battle_presentation.tres` (where both sides stand) |
| P4 | `game/battle/battle_camera.gd`, `game/content_types/camera_key.gd`, `content/presentation/camera/moves/*.tres` |
| P5 | `pipeline/alice/face_shapes.json` and the shape names in Alice's model |
| F02, F03, D02, 06, 27, H01, H03, H07 | Results in `docs/research/`: Star Rail ultimate shots, Star Rail battle data (TurnBasedGameData `9e0b4bda`), faces and eyes, toon shader, face map tool; `docs/research/faces/results/` for H01, H03 and H07 |
| M1 | `angle_sweep.py`, `angle_table.py`, `angle_sheet.py` |
| M2, M3 | `geometry.py`, `alice_depth_and_glow.py`, `blur_and_moves.py` |
| M4 | `light_yaw.py`, `shadow_compare.py`, `cast_eyes.py` |
| M5 | `stage_light_on_faces.py` |
| M6 | `brows_through_hair.py`, `swap_brows.py` |
| M7 | `shape_size.py` |
| M8 | `measure_still.py` on `docs/art/reference/ref-02-hsr-ult-cutin-2.png`; the boxes were placed by eye |
| M9 | `mouth_shift.py` |
| M10 | `washout.py`, `alice_depth_and_glow.py` |
| M11 | `blur_and_moves.py` |
| M12 | `worked_example.py`, `check_closeup.py`, `make_check_inputs.py`, `make_check_ids.py`; all scripts draw with `face_render.py` (needs `numpy numba pillow pygltflib`) |

## 8. Safe ranges

The numbers are from sections 2.3 to 2.11. **Safe** = use without looking twice. **Limit** = look at the frame first. The edges are my own lines (**guess**) drawn through measured curves.

| What | Safe | Limit | Broken | Why |
|---|---|---|---|---|
| **Camera yaw** (from straight on) | 0 to 30°, on the side with less hair | 45° | 60° and more | Far eye 54 % of its size at 30°, about 30 % at 45°, 7 % at 60° |
| **Camera pitch** | −20 to +10° | −40 or +20° | +30° with a hat | Signal 0.96 at +10°, 0.84 at +20°, 0.60 at +30° |
| **Distance** | 0.9 to 1.6 m | 0.85 m | 0.7 m and closer | Nose swell 4 % at 1 m, 6 % at 0.7 m, 8 % at 0.5 m |
| **Lens** (vertical) | 10 to 20° | 26° for a talk close-up | 35° and more with a face over 30 % | It forces the camera too close |
| **Face height in the frame** | Talk 0.20 to 0.40; ultimate 0.35 to 0.70; eyes 0.70 to 1.10 | 0.07 to 0.20 for a quick reaction | Subtle faces under 180 px | Smug and half smile need 82 to 91 px at full weight |
| **Light yaw** (from the face) | 20 to 40° clean; 50 to 65° with a shadow shape | 0 to 20° (flat) | 65 to 100°; behind the head | Shadow border jumps at 50, 70 and 95°; all shadow from 110° |
| **Light height** | 0 to 15° | 30° | 45° | Hat and fringe shadow covers 11 to 15 %, 27 to 41 %, 75 to 86 % of the eyes |
| **Light × exposure on the face** | 0.35 to 1.5 | 0.2 or 2 | 3 and more | Mouth gap 16, 9, 7 |
| **Veil** (glow, flash) | up to 10 % | 20 % | 50 % | Mouth gap 11, 9, 6 of 13 |
| **Red light share** | up to 25 % | 50 % | 100 % | Mouth gap 11, 9, 6 of 13 |
| **Hidden by hair, hat, hands** | mouth ≤ 10 %, eye ≤ 25 %, brow ≤ 50 % | | brow over 80 % (Alice's left, today) | Guess, set on Alice |
| **Mouth slide toward the camera** | 3 to 6 mm at 25 to 35° | 9 mm at 45° | 14 mm | The jaw outline dents |
