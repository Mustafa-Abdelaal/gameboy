# F03 result: cheating for the camera

Research date: 2026-12-23. Every web page in the source list was opened on that date, or its stored copy was read that day. Star Rail's battle data comes from TurnBasedGameData commit `9e0b4bda` (game version 4.8.0, 2026-12-23). The Godot tests ran on the official Godot 4.8-stable Linux build (`4.8.stable.official.6b1d9928d`), drawing real pictures with the Compatibility renderer on a virtual screen, in a throwaway project with copies of this repo's Saber, Saber sword and mannequin models. Repo files are from `main` at commit `d77c3d5`. All frame counts are at 60 frames per second (1 frame = 1/60 s, so 30 frames = 0.5 s).

## 1. Read this first

1. **The answer:** a camera cheat is anything that is wrong in 3D but looks right from the one camera that sees it: a bigger hand or weapon, a limb bent or turned past what a body can do, a part or a whole character hidden, a model swapped for another one, enemies shrunk or moved, or the arena hidden so the hero plays on an empty stage. Star Rail does these in its ultimates as ordinary data steps: in 41 heroes' moves it rescales enemies (shrinks them to fit the shot, or to almost nothing to hide them), 121 heroes' cameras list which characters each shot draws, and 90 heroes hide the arena. Switch each cheat on at a cut, or under a flash or wipe, and back the same way, as film crews do between shots.
2. **How sure:** sure about what Star Rail's data contains and that each trick works in Godot 4.8 (tested). Unsure about some exact meanings in Star Rail's data (marked guess) and about how far to push the numbers in this game (the owner must look).
3. **Try first:** in the first ultimate, show only the hero in the solo shots (the game's existing `only_actor_visible` plus render layers), hide the arena (the existing `hide_arena`), and turn the hero's chest and head 20 to 40° toward the camera in those shots. These need no new tools. The next step is a bone scale channel for recipes, so a hand or weapon can grow 1.3 to 1.45 times for the frames it comes at the camera.

## 2. Words used here

| Word | Meaning |
|---|---|
| Camera cheat | Something placed, sized or turned wrongly in 3D on purpose, because the camera can only see it from one side. Film crews call moving an actor or a prop between shots "cheating" it. |
| Shot | One unbroken stretch of camera. A **cut** is the jump from one shot to the next. |
| Bone | One joint of the character's skeleton. The mesh (the skin) follows the bones. Scaling a bone makes the skin around it bigger or smaller. |
| Bone scale | Making a bone, and every bone under it, bigger or smaller. In Godot: `Skeleton3D.set_bone_pose_scale()`. |
| Attachment | A weapon or prop carried by a bone. In Godot: a `BoneAttachment3D` node under the skeleton. |
| Render layer | Godot can sort every visible object into up to 20 layers (`VisualInstance3D.layers`). A camera draws only the layers in its `cull_mask`. So one camera can leave out a character that another camera shows. |
| Stage | The arena: the floor, background and props, but not the fighters. |
| FOV | Field of view: how wide the camera sees, in degrees. Godot measures it top to bottom. Small numbers are close-ups. |
| Near clip | The distance from the camera below which nothing is drawn. If it is too large, a face very close to the camera gets cut open. |
| Dither fade | Fading something out with a fine dot pattern instead of real see-through, so it can vanish when the camera gets too close to it. |
| Outline | The ink line around a toon character. Ours is drawn by `game/battle/toon_outline.gdshader`. |
| Recipe | Our small JSON file of key poses that builds a clip. It has rotations, hip and foot positions and finger curl, but no bone scale yet. |

## 3. Findings

### 3.1 What Star Rail's own data does (M1)

Star Rail's ability files list each move as small steps. I counted the steps that cheat the camera in every hero's ability file (`Config/ConfigAbility/Avatar/Avatar_*_00_Ability.json`) and camera file (`.../Camera/Avatar_*_00_Camera.json`). Scripts: `F03-scripts/tbgd_cheats.py`, `summarize.py`, `scale_kinds.py`, `size_table.py`. Mark: **verified** for the counts and values; the meaning of each step comes from its name and fields, so it is **guess** unless stated.

| Step (Star Rail's own name) | Uses | Heroes | What it does |
|---|---|---|---|
| `ShowEntityConfig` (inside camera shots) | 274 shots show only the caster, 234 show caster plus all enemies | 121 have it; 95 have a caster-only shot, 62 a caster-plus-enemies shot | Each camera shot names who is drawn. Everyone else disappears for that shot. |
| `HideLevelStage` | 331 | 90 | Hides the arena, later shows it again. Most of its hide steps sit in the ultimate (`Skill03`, 92 of them). |
| `SetTeamFormation` | 408 | 104 | Moves a whole team into another layout for the shot, then back to normal. |
| `ScaleCharacterModel` | 152 | 41 | Rescales whole characters, mostly the enemies, mostly in the ultimate. Details in 3.2. |
| `SetEntityVisible` | 204 | 35 | Shows or hides one character, mostly the caster. |
| `SyncCharLightAndCameraDir` | 134 | 45 | Turns the characters' light to follow the camera, so a face lit from the front stays lit when the camera swings round. |
| `MoveStageOnTargetForward` | 35 | 18 | Slides the arena along the hero's facing, by 3 to 72 m where a number is given (most uses give none). Guess: so the right part of the background sits behind the shot. |
| `SetTeamRootOffset` | 30 | 22 | Moves the whole enemy team. Real values: 1, 2 (Welt), 3, 5 and 20 m back; Tohsaka Rin 54 and 71 m, which takes the enemies off screen entirely. Then `Reset`. |
| `SetAttachmentScale` | 25 | 8 | Scales an attached part to 0 to hide it: Tribbie's weapon, Phainon's wings, Evernight's tentacle, Feixiao's weapons, Black Swan's cards, an arrow. |
| `SetAttachmentVisibility` | 27 | 9 | Shows or hides a weapon, wings or an effect part (Cipher, Cyrene, Evernight, Aglaea, Silver Wolf). |
| `SetCharacterPartsVisibility` | 17 | 3 | Shows only listed pieces of a weapon or body (`ShowPartList: [1, 3]`): Evernight, Aglaea, Constance. The model is built in numbered pieces for this. |
| Camera `FOV` | 578 values | – | 10° to 77°, median 45°, middle half 38° to 50°. |
| Camera `NearClipping` | 12 | 2 (Ren, Cerydra) | Near clip set to 0.06 m for very close shots. |
| Camera `IsTargetIgnoreCameraDither` | 104 | – | Star Rail fades characters that block the camera; this flag keeps the target from fading. `SetEntityForbidCameraDither` does the same for one character (Robin's servant). Guess from the names. |

What this tells us: Star Rail almost never bends or rescales a hero's body in this data. Its cheats are about **who is on screen, where, and how big the enemies are**. Hand-made body cheats, if any, would sit inside the animation clips, which this data does not contain (see section 6).

### 3.2 Star Rail rescales enemies, not heroes (M1)

Of the 152 `ScaleCharacterModel` steps, only 2 scale the caster (Himeko Nova, 0.5). The rest scale enemies or targets. **verified**

| Kind | Heroes | Examples |
|---|---|---|
| Shrink enemies to between 0.05 and 0.99 | 18 | Acheron 0.5, Jade 0.7, Anaxa 0.75, Feixiao 0.6, The Herta 0.5, Fugue 0.5 |
| Shrink enemies to almost nothing (0.03 or less), which hides them | 11 | Black Swan 0.001, Tribbie 0.001, Qingque 0.03 |
| Enlarge the target | 3 | Ren 3, Jiaoqiu 1.5 |
| Shrink teammates | 1 | Yao Guang 0.7 |
| Set back to 1 afterwards | 38 | almost every hero that scales |

Two more facts from the same steps:

- **A size table.** 31 steps carry a `Multiplier` table such as Acheron's `{0: 1, 2: 1, 4: 0.8, 5: 0.7, 8: 0.6}` or Dan Heng IL's `{0: 1, 2: 0.8, 4: 0.5, 5: 0.3, 8: 0.2}`. The bigger the key, the smaller the factor. **verified** (values). The monster files hold hit box heights such as 0.4, 1, 1.5, 2.8 and 5 m. **verified** That suggests the keys are enemy heights in metres, so a big boss is shrunk more than a small one so that both fit the same shot. **guess** Under that guess, a 2 m enemy ends at a median of 1.6 m on screen and a 5 m enemy at a median of 1.5 m: close to hero height (`size_table.py`).
- **Outline width is reset with the size.** 71 of the 152 steps also set `OutlineWidthScale`, for example 0.707 with a scale of 0.5 (Acheron, the square root of 0.5). **verified** (values). Guess: a shrunk model's ink line would look too thick or too thin otherwise.

Star Rail also hides by scale, not only by a visibility switch: 0.001 (written as `0.0009999999`) for whole enemies, 0 for weapons and wings. **verified** This project's clip importer already notes that Star Rail hides a weapon bone with scale 0 in its clips and copies those scale keys (`tools/anim/import_clip.gd`, lines 623-624). **verified** (read the code)

### 3.3 What other studios say they do

**Bigger near parts (hands, fists, feet, weapons).**
- Guilty Gear Xrd: scale animation is used "a lot", for exaggeration, for hiding and showing parts, and for squash and stretch; the engine was changed so bones can scale per axis. Fists are made slightly bigger in punches, legs longer in kicks, parts near the camera bigger and far parts thinner. When an arm thrusts at the camera they kept the lens and stretched the arm. **verified** (B08 sources S1, S2, S4)
- CyberConnect2 (Naruto Storm): things near the camera are drawn at proportions that could not really happen; for a punch at the viewer "we actually made the hand bigger" with scale animation. **verified** (B07 sources S1, S2)
- Zenless Zone Zero: the cutscene rig was rebuilt on top of the game rig with "dozens of controllers for the face alone" and "hands and feet freely scalable" (手足も自由にスケーリングできるようにしました), and more controllers are added when a camera shot needs them. **verified** [S1]
- B07's test T1: at this game's shot distances, a fist moving 0.6 m toward the camera grows only 4 to 15 % on screen, so to make it 50 % bigger the hand bone must be scaled about 1.3 to 1.45 times. **verified** (B07, calculated)

**Bent and turned limbs.**
- CyberConnect2 bends limbs where there is no joint to get a drawn look. **verified** (B07 S1) Guilty Gear Xrd re-shapes the body for the one camera that sees it, and judges every pose only from that camera. **verified** (B08 S2)
- A limb can be turned further than a real joint allows, if the camera cannot see the broken side. This is the general rule behind all the above. **guess** (it follows from them; no source gives numbers)

**Facing the camera ("cheating out").**
- In film, when the camera moves for a new shot, "it is possible to move things around a little to improve the new composition"; both actors and furniture "can be cheated", for example "we're going to cheat you in a little". **verified** [S2]
- Star Rail's Welt ultimate clip turns the hips 123° in one frame at the cut at 4.83 s: the body is re-staged for the next camera angle. **verified** (result 11, [P3])
- Persona 5's call-and-pose test turned the back and neck 39° toward the camera side and held it. **verified** (B10 M1)

**Hiding parts and characters.**
- Guilty Gear Xrd story mode hides foreground objects inside a cylinder around the cutscene camera automatically, and uses bones inside the room model to stretch walls per shot. **verified** (B08 S6)
- Punishing: Gray Raven scales whole models (`ChangeModelScale`, 32 entries, 1.2 to 2.2) and hides a model with `HideJoint`. **verified** (B06)
- Star Rail: section 3.1.

**Swapped models.**
- Guilty Gear Xrd uses a separate battle head with bigger features because battle faces are small on screen, and swaps prepared parts for manga symbols; Zato's melt swaps the body for an effect model halfway. **verified** (B08 S2, S3)
- Persona 5 keeps a detailed model for real-time cutscenes and a general model for play. **reported** (B10, from Wikipedia citing a print magazine)
- Star Rail's Phainon transforms in his ultimate and fights alone while his teammates leave the field for a while. **reported** [S3] (headline only)

**Separate stages.**
- Star Rail hides the arena in 90 heroes' moves and moves teams for the shot (3.1). In Welt's ultimate the arena is hidden at the start, only the caster is drawn from 0.35 to 0.65 of the clip, the enemies are moved 2 m at 0.594 and the arena comes back at 0.604. **verified** (result 12)

### 3.4 How each cheat works in Godot 4.8 (G1, tested)

Test: `F03-scripts/render_test.gd`, pictures in `F03-scripts/g1_sheet.png` (left to right: normal, hand 1.4, hand hidden, second figure hidden by the camera, second figure at half size). All **verified** by drawing real frames unless marked.

| Cheat | How in Godot | What the test showed |
|---|---|---|
| Bigger hand or fist | `skeleton.set_bone_pose_scale(skeleton.find_bone("Wrist_R"), Vector3.ONE * 1.4)` | The hand measured 36.1 px on screen, then 50.5 px: 1.40 times. The fingers grew with it (each finger bone's scale became 1.4), because Godot bones inherit their parent's scale. |
| Bigger weapon | Scale the hand bone (the weapon grows too) or scale the weapon node itself | The sword on a `BoneAttachment3D` under `Wrist_R` grew to 1.4 with the hand. Scaling only the weapon node changes only the weapon. |
| Hide a part | Bone scale to 0.001, like Star Rail | The whole hand and the sword vanished (1,436 pixels changed). Setting it back to 1 gave a picture identical to the first (0 pixels changed). |
| Hide with exactly 0 | `Vector3.ZERO` | Also hid it, with no error in the log. The attachment's transform became all zeros. Star Rail uses 0.001 for whole characters; guess: some code that divides by the scale would break at 0, so prefer 0.001. |
| Hide a character from one camera only | Put its meshes on layer 2 (`mesh.layers = 2`) and leave layer 2 out of that camera's `cull_mask` | The second figure vanished from the picture (20,532 pixels changed). Another camera with layer 2 in its mask would still draw it. |
| Shrink an enemy | `enemy.scale = Vector3.ONE * 0.5` | It shrank around its feet and stayed on the floor (the model's origin is at its feet). |
| Hide a whole character | `visible = false` | Gone (37,988 pixels changed). |
| Stretch one limb | Non-uniform bone scale | Not run here. B08 calculated that a 20 % forearm stretch skews the hand by 10° at a 45° wrist, because the hand inherits the stretch. Uniform scale of an end bone is safe. **verified** (calculated, B08 M9) |

What this project already has (**verified**, read the code):

- **Only the acting hero shown:** `BattlePresentationConfig.only_actor_visible` and `BattleCamera.party_visible()` in `game/battle/battle.gd`. This is Star Rail's caster-only shot for ordinary turns.
- **Arena hidden:** `FxSchedule.hide_arena` hides the floor and the stage's meshes and particles but keeps the lights (`game/battle/fx_schedule_player.gd`).
- **Render layers already in use:** toon characters sit on their own layer and the stage's rim light leaves it out with `light_cull_mask` (`game/battle/toon_look.gd`, `stage_builder.gd`); `pose_cover_probe.gd` switches a camera's `cull_mask` for a test.
- **Recorded cameras that follow a clip:** `SkinData.clip_cameras` (`game/content_types/timeline_cue.gd`).
- **Bone scale from imported clips:** `tools/anim/import_clip.gd` copies the scale of extra bones.
- **Outline in screen pixels:** `toon_outline.gdshader` draws the line `width_px` pixels wide, scaled by distance and clamped between 0.5 and 1.5 times. So, unlike a line measured in metres, our line does **not** get thinner when a model is shrunk. A half-size enemy keeps its full line on a body half as tall, so the line looks twice as heavy for its size. **verified** (code); how it looks is **guess**.

What is missing: a bone scale channel in recipes, a cue that scales a character for some frames, per-shot "who is drawn" lists for ultimates, a cue that moves the enemy team, and a model swap.

### 3.5 Foreshortening: weapons pointing at the camera

A blade pointing straight at the camera shows almost no length. Its on-screen length is about its real length times the sine of the angle between blade and camera line (ignoring perspective): 90° shows all of it, 30° shows half, 10° shows 17 %. **verified** (geometry) So when a weapon must read in a shot, aim it at least 30° off the camera line, or scale it up if it must point at the lens. Guilty Gear Xrd chose to stretch the arm rather than widen the lens for the same reason. **verified** (B08 S2)

## 4. Rules table

| Rule (an instruction) | Numbers | Which moves | How to check it | Source | Mark |
|---|---|---|---|---|---|
| R1. Judge every cheat only from the camera that sees it. From any other angle it may look broken, and that is fine. | – | All cheats | Eye: a still from the shot's camera, never a free 3D view | B08 S2, B07 S1 | verified |
| R2. Switch a cheat on or off only at a cut, or under a flash, wipe or full-screen effect. Never during a continuous shot. | 0 frames of visible change | All cheats | Eye: play the shot and look for a pop; script: the cheat's frame must match a cut frame of the camera track | S2 (film) | verified (film practice), guess (for games) |
| R3. Show only the hero in solo shots, and hero plus targets in impact shots. | Welt: hero only from 0.35 to 0.65 of the clip | Ultimates, big skills | Eye: no teammate or enemy in the solo shot; code: layers and `cull_mask` or `visible` | M1, result 12 | verified (Star Rail) |
| R4. Hide the arena in solo shots and bring it back before the impact shot. | Star Rail median: hide at 0, restore at 0.80 of the clip | Ultimates | Eye; use `FxSchedule.hide_arena` | M1, result 12 | verified |
| R5. Turn the hero's chest and head toward the camera in shots where they face sideways. | 20 to 40° (Persona test 39°) | Poses, held frames, ultimates | Eye: both eyes visible in a three-quarter view | S2, B10 M1 | verified (method), guess (range) |
| R6. When a fist, foot or weapon comes at a close camera, scale that bone up for the contact frames, then back. | 1.3 to 1.45 times; only when the camera is within about 6 m; nothing in the wide battle view | Punches, kicks, thrusts, weapon pokes at the lens | Script: B07 T1 for the needed scale; eye: bigger but not a balloon | B07, B08, S1; G1 | verified (method), guess (numbers) |
| R7. Scale end bones (fist, foot, weapon) evenly. Stretch a limb along its length only while the joint below it is straight. | Even scale is safe; 20 % forearm stretch at a 45° wrist skews the hand 10° | Same | Script: B08 `bone_stretch.py` | B08 M9 | verified (calculated) |
| R8. To hide a weapon, wings or a body part, set its bone scale to 0.001, and set it back to 1 on the next cut. | 0.001 (Star Rail's value) | Weapon draw and put away, transformations, props | Script: hidden part changes 0 pixels after restore (G1) | M1, G1 | verified |
| R9. To fit a big enemy in the same shot as the hero, shrink it for that shot and restore it after. | Star Rail: 0.5 to 0.8 for most; tables down to 0.2 to 0.3 for 5 to 8 m bosses, ending near hero height | Ultimates, finishers | Eye: enemy's head inside the frame; scale back to 1 at the end | M1 | verified (values), guess (height keys) |
| R10. Move the enemy team back instead of widening the lens when the shot is too crowded. | 1 to 5 m (Welt 2 m); far away (50 m or more) to take them off screen | Ultimates | Eye; reset after | M1 | verified |
| R11. When a model is shrunk, thin its outline in the same step. | Star Rail: 0.707 with scale 0.5. For ours, multiply `width_px` by about the square root of the scale | Every rescale | Eye: line weight matches the other characters | M1; our shader | verified (Star Rail values), guess (our factor) |
| R12. Keep a weapon at least 30° off the camera line when it must read. | 30° shows half its length, 10° only 17 % | Weapon poses, held frames | Script: angle between blade and camera ray; eye | geometry | verified |
| R13. Light the hero from the camera side in close-ups, by turning the key light with the camera for that shot. | – | Ultimate close-ups | Eye: the face is not dark when the camera swings round | M1 (`SyncCharLightAndCameraDir`, 45 heroes) | verified (exists), guess (exact behaviour) |
| R14. Use a separate cutscene model only when the shot is much closer than battle shots; otherwise cheat the battle model. | – | Ultimates | Eye | B08 S3, B10, S1 | reported or verified per studio |
| R15. Swap models only under a cut, flash or wipe, with both models in the same pose at the swap frame. | 0 frames of mismatch | Transformations, cutscene models | Eye: no pop; script: same bone rotations at the swap frame | B08 S2 (Zato), R2 | guess |
| R16. Set near clip to about 0.05 m in extreme face close-ups. | Star Rail 0.06; Godot's default `near` is 0.05 | Close-ups | Eye: no face cut open | M1 | verified |
| R17. Keep ordinary moves free of cheats except R5 and R6; put the rest in the ultimate's cinematic. | – | All ordinary moves | – | M1 (most of Star Rail's rescale and arena-hide steps are in `Skill03`) | verified (Star Rail), guess (for us) |

## 5. Symptoms table

| What looks wrong | Likely cause | Fix |
|---|---|---|
| A punch at the camera looks weak, not close | Real perspective adds only 4 to 15 % at our shot distances | R6: scale the fist 1.3 to 1.45 times for the contact frames |
| The scaled fist looks like a balloon | Too big or held too long | Stay at 1.45 or less, only on the contact frames, only in close shots |
| A stretched arm makes the hand look warped | The hand inherits an uneven stretch | R7: scale the hand evenly; straighten the wrist |
| A hand or weapon pops bigger in mid-shot | The scale changed during a continuous shot | R2: change it on a cut, or blend it over the strike's fast frames only |
| The weapon looks like a stub | It points at the camera | R12: aim it 30° or more off the camera line, or scale it |
| A big boss's head is cut off in the hero's shot | Boss too tall for the frame | R9: shrink it for the shot, or R10: move it back |
| A shrunk enemy's ink line looks heavy | Our outline stays the same width in pixels | R11: thin `width_px` with the scale |
| A teammate stands in the solo shot | Everyone is still drawn | R3: hide others with layers and `cull_mask` or `visible` |
| The arena looks wrong behind a low or high angle | The stage was built for the battle camera | R4: hide it and use a plain or patterned backdrop |
| A face goes dark when the camera swings round | The light stays fixed in the world | R13: turn the key light with the camera for that shot |
| The face is cut open in a close-up | Near clip too far | R16: near about 0.05 m |
| A hidden part comes back in the wrong shot | The restore step is missing or on the wrong frame | Pair every hide with a restore; R8 |
| The hero is seen from the back or in pure profile | The pose was made for the battle camera, not this shot | R5: turn chest and head toward the camera |
| A swapped model jumps | Poses differ at the swap | R15: same pose, swap under a flash |

## 6. Worked example: a 6-second sword ultimate with its cheats

A plan for Saber at 60 frames a second (360 frames), using shots like Star Rail's: solo hero, then hero and enemies for the hit. Frames count from the start of the ultimate. The structure and camera beats belong to F01 and F02; this only shows where each cheat goes. **guess** (a plan built from the rules, not yet built or looked at)

| Frames | Shot | Body | Cheats on | Cheats off |
|---|---|---|---|---|
| 0 | Cut to a medium shot of Saber, low angle | Ready pose | HUD hidden; arena hidden (`hide_arena`, R4); only Saber drawn (R3); key light follows the camera (R13); chest and head turned 30° toward the camera (R5) | – |
| 0 to 90 | Same shot, slow push in | Draws the sword | Sword hidden until frame 20 (bone scale 0.001, R8), shown under the draw flash at frame 20 | – |
| 90 | Cut to a face close-up, FOV about 30° | Eyes open, line | Near clip 0.05 m (R16) | – |
| 150 | Cut to a front shot, camera 3 to 4 m away | Thrust toward the camera, hit pose at frame 186 | Right wrist scale 1.0 → 1.35 at frames 180 to 186, held to frame 194, back to 1.0 by frame 200 (R6, R7); blade kept about 30° off the camera line (R12) | – |
| 210 | Wipe, then a wide shot of Saber and the enemies | Big slash, contact at frame 270 | Enemies drawn again; arena back (R4); a 5 m boss shown at 0.3 (R9) with its outline at about 0.55 of normal (R11); enemy team moved 2 m back (R10) | Chest and head turn ends (cut at 210) |
| 270 to 330 | Same shot, enemies at 0.2 speed for 1 real second (result 12) | Follow-through and hold | – | – |
| 330 | Flash, cut to the normal battle camera | Return to idle | – | Boss scale 1 and outline 1, enemy team back in place, light back, HUD back, all under the flash (R2) |

Check: every "on" and "off" sits on frame 0, 20 (flash), 90, 150, 210 (wipe) or 330 (flash): R2 holds.

## 7. What is unknown or disputed

- **Hero body cheats inside Star Rail's clips.** The ability data has no bone scaling or limb bending for heroes; that would live in the animation clips. Our exported copies cannot show it. On the owner's machine, in the folder of a hero's exported `.anim` files, `grep -l "m_ScaleCurves:" *.anim` lists clips with scale curves (B01's command). Not done here.
- **What Star Rail's size-table keys mean.** Enemy height in metres is a guess. They could be another size class.
- **How `ModelScaleBase` and the size table combine.** Not worked out; the base value and the table may multiply, or the table may replace the base.
- **Camera dither.** The flag names say Star Rail fades whatever blocks the camera and spares the target. How far away the fade starts is not in these files. Our toon shader has no such fade.
- **Persona 5's two models** come from a summary of a print magazine (reported).
- **Numbers for this game.** The 1.3 to 1.45 hand scale, the 20 to 40° turn and the outline factor are not yet looked at on our characters in our shots. The owner judges them by eye.
- **Bending where there is no joint.** Needs extra bones or shape keys (stored mesh shapes made in Blender). Star Rail's skeleton has helper bones named `ElbowPart1`, `ShoulderPart1` and `HipPart1` (seen in Saber's model), which may help a little. Not tested.
- **Separate stage in another world.** Godot can give a `SubViewport` its own 3D world (`own_world_3d`, used by our gallery), but the hero would need a copy in that world. Hiding the arena in the same world is cheaper; not compared.

## 8. Sources

| ID | Source | Used for | Mark |
|---|---|---|---|
| S1 | Game*Spark, Zenless Zone Zero design and animation team interview (from Animedia), 11 Dec 2024 (Japanese): https://www.gamespark.jp/article/2024/12/11/147674.html | cutscene rig, scalable hands and feet, controllers added per camera shot | verified |
| S2 | Film Connection glossary, "Cheat": https://www.filmconnection.com/glossary/cheat/ | film meaning of cheating actors and props between shots | verified |
| S3 | Game*Spark, Phainon's ultimate transformation, 20 Jun 2025 (Japanese): https://www.gamespark.jp/article/img/2025/06/20/154237/999456.html | teammates leave, hero fights alone | reported (headline only) |
| S4 | Dimbreath, TurnBasedGameData, commit `9e0b4bdad9cb742669d712f1b89569db39614746` (OSPRODWin4.8.0, 2026-12-23): `Config/ConfigAbility/Avatar/*_Ability.json`, `Config/ConfigAbility/Avatar/Camera/*_Camera.json`, `Config/ConfigCharacter/Monster/*_Config.json`. https://gitlab.com/Dimbreath/turnbasedgamedata | M1 | verified |
| S5 | Godot 4.8-stable class reference (`Skeleton3D.set_bone_pose_scale`, `BoneAttachment3D`, `VisualInstance3D.layers`, `Camera3D.cull_mask`, `Camera3D.near`, `Light3D.light_cull_mask`, `Viewport.own_world_3d`): https://github.com/godotengine/godot/tree/4.8-stable/doc/classes | section 3.4 | verified by running them in G1 (pages not reread) |
| P1 | This repo: `docs/research/animation/results/B07-naruto-storm.md` (CC2 sources S1, S2, S3; test T1) | bigger near parts, bending | verified (earlier session read the sources) |
| P2 | This repo: `docs/research/animation/results/B08-arc-system-works.md` (Motomura GDC 2015, 4Gamer July 2014 parts 1 and 2, Famitsu CEDEC 2015, CGWORLD 2016; M9) | scale animation, re-shaping per camera, battle head model, Zato swap, camera cylinder hiding | verified (earlier session) |
| P3 | This repo: `docs/research/results/11-camera-direction-turn-based.md`, `docs/research/results/12-ultimate-cinematics.md` | Welt's re-staging at the cut, Welt's ultimate steps | verified (earlier session) |
| P4 | This repo: `docs/research/animation/results/B06-punishing-gray-raven.md`, `B10-persona-metaphor.md`, `B01-honkai-star-rail.md` | PGR model scale and hide, Persona models and pose turn, Star Rail clip checks | verified or reported as marked there |
| P5 | This repo at `d77c3d5`: `game/battle/toon_outline.gdshader`, `toon_look.gd`, `stage_builder.gd`, `battle.gd`, `fx_schedule_player.gd`, `pose_cover_probe.gd`, `game/content_types/timeline_cue.gd`, `battle_presentation_config.gd`, `tools/anim/import_clip.gd`, `assets/characters/saber/saber.glb` | what exists today | verified (read) |

### Measurements and tests

| ID | What | Files in `F03-scripts/` |
|---|---|---|
| M1 | Star Rail's camera-cheat steps counted across every hero's ability and camera file | `tbgd_cheats.py` (makes `cheats.json`), `summarize.py`, `scale_kinds.py`, `size_table.py` |
| G1 | Bone scale, hiding by scale, per-camera layers, shrinking and hiding, drawn in Godot 4.8 | `render_test.gd`, `g1_sheet.png` |

How to run G1: make an empty Godot 4.8 project with `renderer/rendering_method="gl_compatibility"`, copy `saber.glb` and its textures, `Mannequin_F.glb` and `saber_sword.glb` into `models/`, import once (`godot --headless --import`), then run `godot --rendering-driver opengl3 --path . -s render_test.gd` (on a machine without a screen, inside `xvfb-run`). Pictures land in `out/`.
