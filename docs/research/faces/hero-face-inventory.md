# What each hero's face can do (nine heroes, checked 2026-12-25)

> **Read this first.** Ready now: Raiden Shogun and La Signora (stored face shapes), Archer, Gilgamesh and Gintoki (face bones).
> Sonic is nearly there. Kenshiro's face bones were lost on the way in but sit in his original file.
> Raiden Mei needs face shapes made by hand. Madara has had his since 2026-12-26 (see his part below).

## Words used here

- **Mesh**: one piece of a 3D model's surface, made of points (vertices) joined into triangles.
- **Blend shape** (face shape): a stored second position of a mesh, such as "mouth open", mixed in from 0 to 1.
- **Bone**: a handle inside the model that drags the points attached to it. A bone with no points attached ("moves 0") does nothing.
- **Skeleton**: all the bones of one model. A **rig** is a model with its skeleton hooked up.
- **Texture**: the flat picture wrapped over a mesh to colour it.
- **Source file**: the download or export the game model was made from (under `inbox/`).
- **Mixamo**: a web service that adds a new skeleton to a model. It adds no face bones.

## How this was checked

`tools/pipeline/face_inventory.gd` (read-only) loaded the game model, the work file and the source file of each hero and
printed meshes, blend shapes, and how many points each face bone moves. Nothing was opened in a window. No expression was
tried on screen, so "ready" means the parts exist, not that they look good yet.

## Archer

1. **Face meshes:** `Face`, `Face_Mask`, `Hair`, `Body`. No blend shapes. Eyes, brows, teeth and tongue are inside `Face`.
2. **Face bones:** 64 listed, 61 move something.
   - Brows: `brow_*` and `eyebrow_*`.
   - Eyelids: `eyeup_*`, `eyedn_*`, `eyeconner_*`, `eyeEnd_*`. Whole eye: `eye_All_L/R` (`eye_L/R` move 0).
   - Mouth: `JawdnEnd_M`, `lipUpper_*`, `lipLower_*`, `lipConner_*`, `mouthUpper_*`, `mouthLower_M`, `UpTeeth`, `DownTeeth`, `tongue_01`-`04`.
3. **Source has more?** No face parts. The source has 4 extra knee and elbow shapes that were dropped.
4. **Drawn as:** real geometry moved by bones, coloured by one face texture.
5. **Verdict:** ready: has bones for blink, mouth and brows.

Archer is a Star Rail model like Welt, so Welt's method (copy the game's own face clips) should work. A **clip** is a saved
piece of animation. His face clips have not been exported yet, and I did not check that the game files have them.

## Gilgamesh

1. **Face meshes:** `Face`, `Face_Mask`, `Hair`, `Body`. No blend shapes.
2. **Face bones:** 65 listed, 62 move something. Same set and names as Archer, plus `JawupeerEnd_M` (upper jaw).
3. **Source has more?** No face parts (only the same 4 knee and elbow shapes).
4. **Drawn as:** real geometry moved by bones.
5. **Verdict:** ready: has bones for blink, mouth and brows (same route as Archer).

## Gintoki

1. **Face meshes:** separate pieces named `|model|arm_S_SKIN_*`; the material name tells them apart: two eyes (`EYE_R`, `EYE_L`),
   three teeth/mouth-inside pieces (`T_TEETH*`), face creases (`S_FACE_SIWA`), skin (`S_SKIN`). No blend shapes.
2. **Face bones:** 61 listed, 51 move something.
   - Lids: `EYE_up_01-03_L/R`, `EYE_down_01-03_L/R`, `CHEEK_EYE_L/R`. Brows: `EYEBROWS_01-04_L/R`.
   - Mouth: `CHIN` (the jaw), `MOUTH_up_*`, `MOUTH_down_*`, `CHEEK_*`, `TOOTH_*`.
   - Move nothing: the four `EYEBALL_*` bones and `TONGUE`.
3. **Source has more?** No. The 11 pieces left out on import are bike lights, parfaits and props. The source folder also holds
   extra eye textures (`028_gintoki_eye_c_l.001out.png`, `.002out.png`, same for the right eye); I did not look at them.
4. **Drawn as:** real geometry. The face texture has brows, lid lines and a mouth line painted on top of it.
5. **Verdict:** ready: has bones for blink, mouth and brows. The eyes cannot look around with bones.

## Kenshiro

1. **Face meshes:** `face_ken`, `eye_ken`, `iris_ken`, `eyelens_ken`, `eye_shadow`, `oniku_ken`, four eyelash pieces,
   `teeth_top_ken`, `teeth_under_ken`, `tongue_ken` (all with the `[l0]` prefix). No blend shapes.
2. **Face bones:** none. The game skeleton has 51 bones and only the head.
3. **Source has more? Yes, a lot.** `inbox/PlayStation 4 - Fist of the North Star_ Lost Paradise - Characters - Kenshiro (Default)/Kenshiro.dae`
   has **29 face bones with points attached**: jaw, both eyes, upper and lower eyelids, three brow bones a side and ten lip bones.
   `inbox/kenshiro/Kenshiro.glb`, the file the game model was made from, has no skeleton at all, and the Mixamo step
   added body bones only. The `.dae` (an older 3D file format) needs converting first, and `inbox/` is not saved in git,
   so this file exists only on this PC.
4. **Drawn as:** real geometry, including eyeballs, irises, teeth and tongue.
5. **Verdict:** partly: no way to move the face today; bring the 29 face bones back from the `.dae`.

## Madara

1. **Face meshes:** one single mesh, `SK_CHR_Madara`, with two materials (body and eyes). No blend shapes.
2. **Face bones:** 67 listed by name (`Brow*`, `EyeUp*`, `EyeDown*`, `LipMouth*`, teeth, tongue), but **only 3 move anything**:
   `FaceCenter`, `FaceHair`, `FaceJaw`. All the fine ones are empty.
3. **Source has more?** No. `madara.glb` is the same, and the other download (`NTB_MadaraUchiha.dae`) also has only those 3.
4. **Drawn as:** real geometry. The eyes are their own surface with a Sharingan (red ninja eye) texture.
5. **Verdict:** done on 2026-12-26: `pipeline/madara/make_face.sh` writes 14 face shapes into his model (4 for the lids, 3 for
   the brows, 7 for lips and jaw). His mouth was already open geometry with teeth and a tongue, so nothing had to be cut.

## Raiden Mei

1. **Face meshes:** 15 pieces with unreadable (badly encoded) names; which is which shows only from their texture. No blend shapes.
2. **Face bones:** none (Mixamo skeleton, 65 bones).
3. **Source has more?** No. `raiden_mei_honkai_impact.glb` has no skeleton and no blend shapes.
4. **Drawn as:** flat-coloured geometry pieces: the face texture (`raiden_mei_Image_2.png`) has separate drawn areas for lashes,
   eye outlines, brows, eye whites and a thin mouth line. I did not check whether the mouth can open (whether there is
   a real opening behind that line).
5. **Verdict:** needs shapes made (blink, mouth and brows). Swapping drawn pictures would be the other route.

## Raiden Shogun

1. **Face meshes:** `Face` (mouth, 17 shapes), `Face_Eye` (15), `Brow` (15), `EyeStar` (none).
   - `Face`: Mouth_Default, A01, Open01, Smile01, Smile02, Angry01, Angry02, Angry03, Fury01, Doya01, Doya02, Neko01, Pero01, Pero02, Line01, Line02, BigTongue01.
   - `Face_Eye`: Eye_Default, WinkA_L, WinkA_R, WinkB_L, WinkB_R, WinkC_L, WinkC_R, Ha, Jito, Wail, Hostility, Tired, WUp, WDown, Lowereyelid.
   - `Brow`: Brow_Default, and `_L`/`_R` of Trouble, Smily, Angry, Shy, Up, Down, Squeeze.
   - The `*_Default` shapes move nothing on purpose.
2. **Face bones:** `+EyeBone L/R A02` (the eyes, 225 points each), `+ToothBone U/D A01` (teeth). The `A01` eye bones move 0.
3. **Source has more?** No. Game, `RaidenShogun.fbx` and the shape count of `RaidenShogun.dae` match.
4. **Drawn as:** real geometry for eyes, brows and mouth.
5. **Verdict:** ready: has shapes for blink, mouth and brows.

The shape names are the same family as Alice's, so her recipe (`pipeline/alice/face_shapes.json`) is a good starting copy.
Her `eye_shut_l/r` settings belong to her own eye shader (the small program that colours her eyes); test a blink first.

## La Signora

1. **Face meshes:** `Face` (17 shapes), `Face_Eye` (15), `Brow` (15), `EyeStar` (none). Same names as Raiden Shogun.
2. **Face bones:** `+EyeBone L A02` (left eye only), `+ToothBone U/D A01`.
3. **Source has more?** No. The `.fbx` is the same; the `.dae` has no shapes.
4. **Drawn as:** real geometry.
5. **Verdict:** ready for the left side: blink, mouth and brows.

**All right-side eye and brow shapes (`*_R`) move nothing**, in the source too. There is also no right eye bone. I assume it
is because her mask covers that side; I did not look to confirm it.

## Sonic

1. **Face meshes:** `Sonic` (includes the `EyeL` and `EyeR` surfaces), `Sonic_MouthL`, `Sonic_MouthR`. No blend shapes.
2. **Face bones:** 40 listed, 29 move something: `BrowA_L/C/R`, and for each mouth `Jaw`, `Lip_L/C/R`, `Teeth_Up/Low`,
   `MouthTop`, `Nose`, `Cheek`, `UnderEye`. The nine eyelid bones move 0.
3. **Source has more? Yes: the eyelids.** `Sonic.FBX` has a fourth mesh, `Sonic_Eyelids`, that the eyelid bones move.
   The pipeline drops it on purpose (`pipeline/sonic/manifest.json`), because it rests shut and covered his eyes
   (visible in the old previews from before the drop).
4. **Drawn as:** eyes are geometry with a drawn iris texture (no eye bones); mouth is geometry.
5. **Verdict:** partly: brows and mouth ready; blink means bringing the eyelid mesh back and holding it open at rest.

Both mouth pieces are switched on at once. I think the original game shows one side at a time (a guess); check this before
moving either. The alternate skins (Shadow, Super Sonic, Super Shadow) were not checked.

## Verdicts

| Hero | Verdict |
|---|---|
| Archer | ready: bones for blink, mouth, brows |
| Gilgamesh | ready: bones for blink, mouth, brows |
| Gintoki | ready: bones for blink, mouth, brows (eyes can't look around) |
| Raiden Shogun | ready: shapes for blink, mouth, brows |
| La Signora | ready: shapes, left side of the face only |
| Sonic | partly: brows and mouth bones; eyelids must be brought back |
| Kenshiro | partly: nothing moves today; 29 face bones in the original file |
| Madara | ready since 2026-12-26: 14 shapes made by our own script |
| Raiden Mei | needs shapes made (or swapped pictures) |
