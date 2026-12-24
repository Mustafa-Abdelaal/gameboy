# H03: Eyes

Researched on 2026-12-24 against commit `f97733f`. The later commits up to `8f004d8` were checked too: they add mouth movement for voice and change nothing about eyes. Every outside source in section 7 was opened on 2026-12-24. Every measurement was made that day with the scripts in [`H03-scripts/`](H03-scripts/README.md). **All frames are at 60 per second.** Angles are in degrees from straight ahead of the face: **yaw +** is toward the character's own left, **pitch +** is up.

**Marks.** **verified** = I read the original page, file or code, or measured it myself (then it says *measured*). Where I could only read the summary (abstract) of a paper, section 7 says so. **reported** = someone else says so. **guess** = my own judgement; test it. Codes like S4 and M1 are listed in section 7.

## 1. Read this first

1. **The answer:** in a close-up, let the eyes move first, let the lids travel with them, hide the bigger moves under a blink, then hold still. For Alice: at most **6° toward the nose, 10° toward the ear, 5° up, 8° down**; upper lid shape **+0.1 per degree down**; iris size **0.7 to 1.15**; eye-light size **0 to 1.25**.
2. **How sure:** sure about Alice's limits and lid numbers (measured on her real model and looked at in test pictures) and about the human timings. Medium on the acting choices (where the eyes go for each feeling). **Nothing was run in Godot or seen in the game.**
3. **Try first:** in one close-up, turn `+EyeBone L A01` and `+EyeBone R A01` by 9° yaw and +4° pitch over 8 frames, with a normal blink that starts 1 frame before. Then look back at the target in 4 frames. If that reads as "she is thinking", add the rest with `eye_gaze.gd`.

![Alice's eyes in eight tested poses, and today's surprised](H03-scripts/poses.png)

*Test renders of Alice's model: flat colours, made in Blender, not in the game.*

## 2. Findings

### 2.1 Words used here

| Word | Plain meaning |
|---|---|
| **Saccade** | A quick jump of both eyes from one point to another. Below it is called an *eye jump* |
| **Glide** | A slower eye move made by an animator. It is acting, not biology |
| **Iris** | The coloured disc. In Alice's model the mesh called `Pupil` is the whole iris, with the pupil painted on it |
| **Eye light** (highlight) | The bright mark on the eye. Alice's is a yellow star in a mesh of its own, `EyeStar` |
| **Lid follow** | The lids moving up and down with the eye |
| **Inward / outward** | Toward the nose / toward the ear. When both eyes look left, the left eye turns outward and the right eye turns inward |
| **Blend shape** | A stored change of a mesh, such as "eye shut", mixed in from 0 to 1 |
| **Pivot** | The point a bone turns around |

### 2.2 How Alice's eyes are built

- Each eye has two bones. `+EyeBone L A01` is the pivot: turning it moves the gaze. Its child `+EyeBone L A02` holds the iris and the star: scaling it changes the iris size. The same for `R`. Raiden Shogun and La Signora have the same four bones. **verified** (M1, measured)
- Iris and star both hang fully on `A02`, so **the star cannot be sized alone with bones**. `add_star_shape.py` gives the star a blend shape of its own; it was run on `alice.glb` and changed nothing else in the face. **verified** (M1)
- The pivot sits 48.6 mm behind the iris. So **1° moves the iris 0.84 mm** (10° = 8.4 mm). On Welt, a Star Rail model, 1° is only 0.24 mm. **The same degrees are 3.5 times bigger on Alice.** **verified** (M1, M3)
- To compare models, use the iris shift as a share of the eye's width (Alice 40.5 mm, Star Rail 35 to 37 mm). Alice's limits are 12% inward and 21% outward. **verified** (M1)
- Her eyes sit behind a hole cut in the face skin. The hole does not move with the lids. That gives two traps. **verified** (M1; seen in test pictures, not yet in the game)
  - The upper lid can rise only about 1.4 mm (`Eye_Ha` 0.35). Above that a strip of pale skin opens between lash and eye. **Today's `surprised` (`Eye_Ha` 1.5 with `Eye_Tired` -1) shows a wide strip.**
  - Raising the lower lid (`Eye_Lowereyelid` 0.5 and more, or `Eye_Hostility`) lifts the lash line but leaves some white of the eye showing under it.
- miHoYo built its Honkai Impact 3rd film model the same way: iris, white and eye light are separate objects, the iris is shaped like a bowl, and each part can be moved freely while animating. In close-ups of the eyes they reworked them by hand, shot by shot, for the look from the camera. **verified** (S1, S2)

### 2.3 Which way of moving an eye is safest

| Way | Good | Bad | Use it |
|---|---|---|---|
| **Turn the eye bone, with separate inward and outward limits** | Keeps the iris on the curve of the eye. Works on Alice and on Star Rail models (`eye_L`, `eye_R`) | One limit for both sides fails: 8° for both already cuts the star at the nose corner | **Yes, always** |
| **Scale the iris bone** (`A02`) | Clean from 0.7 to 1.15 | Also scales the star; from 1.3 the iris pokes through the skin | Yes, for size only |
| **Blend shape on the eye-light mesh** | Sizes the light alone, down to nothing | Must be added to the model once | Yes, for the light only |
| **Slide the texture** (VRM, the common avatar format, allows it) | Fine where the iris is painted on the eye | Alice's iris is its own mesh, so its picture would slide off the disc | No |

**verified**: M1 for Alice, S3 for VRM. VRM keeps separate inner and outer ranges for this reason, and its best known Unity package, UniVRM, turns the eyes only 10° for a target 90° away unless you change it (S3, S4).

### 2.4 How real eyes and animated eyes move

- **People:** the bigger the jump, the longer it takes, in a straight line. Small jumps spend about half their time speeding up; big ones start fast and slow down for long. **verified** (S5)
- **Star Rail battle clips** (Saber, Mydei, Phainon, Welt; 75 eye moves): the eyes mostly **glide**: 5 to 9 frames for 2 to 5°, 9 to 13 for 5 to 10°, 9 to 17 for 10 to 20°. Only 6 of 75 were instant. Then they hold for about 45 frames. No clip changes the size of the eye. **verified** (M3)
- **Live2D's own sample performances** (77 clips by the makers of the Live2D anime puppets): eye moves take 26 to 32 frames in the middle case, and **62% of them have a blink within 9 frames; chance alone would give 32%**. **verified** (M4)
- So there are two speeds. **Jump (2 to 6 frames)** = the character *notices* or *checks*. **Glide (8 to 30 frames)** = the character *follows, drifts or acts*. **guess**, built on the numbers above
- **In conversation** a look at one spot lasts just under a second (about 55 frames). People look away from the other's face 29% of the time while speaking but only 10% while listening. Both looking at each other's eyes lasts just 0.36 s (22 frames) at a time. **verified** (S6)
- People tend to **look away as they start to speak and look back as they finish**. **verified** (S7)

### 2.5 Eyes before head

- People's eyes start about 2 frames before the head (D02).
- Star Rail's animators vary it: from the head 14 frames early to the eyes 14 frames early. In the clear "eyes first" cases the lead was 4 to 14 frames. **verified** (M3)
- Live2D's animators are split: eyes first in 26 of 96 moves, together in 21, head first in 49. **verified** (M4)
- So "eyes first" is a choice, not a law. Use it when the character **notices** something. Let the head lead, or both together, when the body **shows** something. **guess**
- **Coming back to centre:** do not key it. Work out *eyes = direction to target minus head turn* on every frame and cut it at the limits. As the head arrives, the eyes slide home by themselves. Real eyes do the same (D02). `eye_gaze.gd` works this way.
- A head turned aside does not mean eyes turned aside. While the head was turned more than 8°, Live2D's eyes looked the same way 46% of the time, straight ahead 25%, and **back the other way, at the viewer, 29%**. **verified** (M4)

### 2.6 Lids follow the gaze

- In people the upper lid turns with the eye almost one to one. **verified** (S8)
- Per 10° of eye turn the **upper lid moves about 2.6 mm and the lower lid about 0.7 mm**, a quarter as much. The lid is fastest after 3 to 4 frames, then settles slowly: 23 frames going down, 36 going up, for a 20° look. **verified** (S9, full text, 19 adults)
- Alice's iris travels 3.5 times as far per degree as a Star Rail iris, so human millimetres are too small for her. **Match the iris instead:** the upper lid should travel as far as the iris, 0.84 mm per degree down.
- What does it: `Eye_Tired` lowers the upper lid 8.4 mm at 1, so **+0.1 per degree down**. `Eye_Lowereyelid` moves the lower lid 2.4 mm at 1, so **-0.1 per degree down** lowers it 0.2 mm (a quarter, as in people). Looking up: `Eye_Ha` +0.09 per degree, never above 0.35, and `Eye_Lowereyelid` +0.1 per degree. **verified** (M1, measured and looked at)
- `Eye_WUp` and `Eye_WDown` are **not** lid-follow shapes, whatever their names suggest. They only move the outer lashes 0.4 mm. **verified** (M1)
- Live2D's samples do not animate a separate lid follow. **verified** (M4) So it is a refinement for close-ups, and it matters most when looking down: without it a white band shows above the iris.

### 2.7 Blinks

- People blink at natural breaks: when an action ends, when the main person leaves the picture. They hold blinks back while something important happens. **verified** (S10)
- A listener blinks 15 to 30 frames after the speaker's blink, but only at the end of a phrase or in a pause. **verified** (S11)
- A long blink (607 ms, 36 frames) from a listener made speakers give shorter answers than a short one (208 ms, 12 frames). A slow blink reads as "understood, go on". **verified** (S12)
- Live2D's blinks: 7 frames to close, 10 shut, 8 to open in the middle case; the quickest are 4, 4, 4. Their blink is shut **a quarter of the way into the eye move**. **verified** (M4)
- **Hide a swap under a blink.** Live2D's sparkle eyes come in and go out while the eye is shut. **verified** (M4)
- **A small fault in today's blink:** its clip sets every other eye shape to 0, so a smile's raised lower lid drops on the blink's first frame. Let the blink move only `Eye_WinkB` and `eye_shut`, and fade the others with it. **verified** (read in `tools/anim/face_shapes.gd`)

### 2.8 Iris size and eye light

- **Shrinking the iris means shock.** In Live2D's samples it happens only in surprise and always with wide lids. It shrinks in 8 to 18 frames and comes back slowly, over 30 to 66, or hidden in a blink. **verified** (M4)
- Live2D's official list of face controls has an eyeball size control: -1 small, 0 normal, +1 large, marked optional. It has **no** eye-light control. **verified** (S13)
- Wuthering Waves has an attack face named `SmallEyeAttack`, with small pupils. **reported** (H02, still a draft)
- Real pupils do the opposite: they **grow** with excitement, pleasant or not, over seconds. The anime shrink is a drawing convention. **verified** (S14)
- **Growing the iris barely shows on Alice.** At 1.08 the test picture looks almost like rest, and past 1.15 there is no white left at the nose side. Show joy with the lids, the smile and a bigger star. **verified** (M1)
- **Eye light off** makes the look flat and cold at once: under the star lies a darker flower-shaped pupil. Three small light spots are part of the iris and stay. **verified** (M1) That it means menace or emptiness is common in anime, but I found **no developer who gives numbers**. **guess**
- In a Star Rail ultimate (Sparkle) the order in the close-up is: lids open, eyes low and to the side, eyes to the camera at about frame 25, a flash on the iris at about 36. **reported** (H02, still a draft)

### 2.9 Where the eyes go for each feeling

Yaw may be mirrored. "Head" is what the head should do, because it carries the gaze at a distance.

| Moment | Eyes (yaw, pitch) | Lids, iris, light | Head | Backed by | Mark |
|---|---|---|---|---|---|
| **Thinking** | (9, 4) or any side; hold 60 to 120 frames, with one small shift inside | lids follow up | still, or a small tilt | People look away to think, about 1.1 s after a question, for about 6 s (S15, S16). **No source fixes a side or up or down** | looking away: verified; the direction: guess |
| **Idea arrives** | back to the target in 4 frames | `Eye_Ha` 0.3, iris 0.85, light 1.2, over 8 frames | follows 5 frames later | shrink and wide lids: M4 | guess |
| **Pride** | stay on the target; with the head back that is about (0, -4) | `Eye_Jito` 0.1 on top of the follow | tilted slightly **back** | Pride is a small smile, head slightly back, open posture (S17) | head: verified; eyes: guess |
| **Surprise** | **(0, 0)**, fixed on the thing | `Eye_Ha` 0.35, iris 0.75, light 0.6 | back a little | Live2D's wide-eyed moments look straight ahead or slightly up (M4). Wide eyes really do see more (S18) | verified |
| **Shy** | first (-8, -6), then a short look up at the person (0, 4) | lids follow | **down** 7 to 14° | Shame lowers the head and avoids the eyes (S19). Live2D's blushing moments lower the head 7° on average (M4) | head and avoiding: verified; angles: guess |
| **Aiming** | on the target, **no move and no blink** from 20 frames before the shot until 10 after | `Eye_WinkB` 0.12, iris 0.92 | on the target | The *quiet eye* is a last steady look of at least 6 frames before the shot. The best shooters start it earlier and hold it longer (S20) | steady look: verified; 20 and 10: guess |
| **Menace** | (0, 0), or eyes up from a lowered head (0, 4); no darts | `Eye_Hostility` 0.6, iris 0.85, light 0 | slightly down | `SmallEyeAttack` (H02); my test picture | guess |
| **Joy** | (0, 0) | eyes shut and smiling, or light 1.2 | bounces | Live2D shows joy with shut smiling eyes, or with a swapped sparkle eye (M4) | verified |

### 2.10 The limits

**Eye turn, in degrees**

| Model | Inward | Outward | Up | Down | From |
|---|---|---|---|---|---|
| **Alice** | 6 | 10 (12 is the last clean step; at 16 the iris leaks out under the lash) | 5 | 8 with lid follow, 4 without | verified (M1) |
| **Alice, other iris size** | 6 + 18 × (1 - size), at most 12. Size 0.85 → 8.7. Size 1.1 → 4 | same; 10 at most above size 1 | same | same | verified (M1); the formula is a line drawn through 7 measured sizes |
| **Alice with `Eye_Hostility`** | at 0.3: 4. At 0.6: 2, or 5 with iris 0.85. At 0.9: **0**, the lid already covers the nose side of the iris | 10 | 0 | 4 | inward verified (M1), rest guess |
| **Raiden Shogun, La Signora** | start with Alice's | same | same | same | guess: same bones, limits not measured |
| **Star Rail models** | 18 | 30 | 15 | 20 | guess: Alice's share of the eye width. Their own clips reach 43 sideways and 35 down for a moment (M3) |

**Sizes:** iris 0.7 to 1.15 (use 0.75 to 1.05). Eye light 0 to 1.25, counted on top of the iris size. `Eye_Ha` 0 to 0.35. **verified** (M1)

**Eye move table (close-up)**

| Kind | Size | Frames | Then hold | Blink | When | Mark |
|---|---|---|---|---|---|---|
| **Dart** | 2 to 4° | 2 to 3 | 40 to 120 | no | scanning a face, thinking, a held face | frames: people are this fast (D02, S5); hold: M3, S6 |
| **Look** | 4 to 10° | 3 to 6 | 45 or more | yes from 6° | notices, checks, turns to someone | guess between S5 and M3 |
| **Glide** | 4 to 10° | 8 to 13 | 45 or more | often | thinking, following, shy | verified (M3) |
| **Slow glide** | 5 to 12° | 20 to 30 | 60 or more | often | sleepy, dreamy, sad | verified as a speed (M4); the feeling is a guess |
| **At rest, far camera** | 0 | - | - | automatic only | the ordinary battle view | D02 |

**Blink table**

| Kind | Close / shut / open | How far shut | When | Reads as | Mark |
|---|---|---|---|---|---|
| **Normal** | 3 / 1 / 4 | 1 | 1 frame before an eye move of 6° or more; before a new expression; on a head turn of more than 17° (D02) | nothing: it hides the change | timing D02 (Star Rail), use M4 |
| **Snap** | 2 / 1 / 3 | 1 | startled, a sudden sound | "what?" | guess |
| **Half** | 3 / 2 / 4 | 0.5 (`Eye_WinkB` only) | doubt, tired, a small nod | "hm" | shape verified (M1), meaning guess |
| **Double** | 3 / 1 / 3, 3 open, 3 / 1 / 3 | 1 | cannot believe it | surprise, comic | guess |
| **Slow** | 8 / 6 / 12 | 1 | calm, fond, sure of herself | trust, ease | guess |
| **Long** | 8 / 16 / 12 | 1 | listening, giving in | "understood" | length verified (S12), split guess |
| **None** | - | - | from 20 frames before a shot or hit until 10 after; during attacks (D02); while staring someone down | full attention | S10, S20, D02 |

## 3. Rules table

Sizes are for Alice unless the rule says otherwise. "Script" means `python check_gaze.py track.json`.

| # | Rule | Numbers | Which moments | How to check | Source | Mark |
|---|---|---|---|---|---|---|
| 1 | Use an eye track only when the iris is large on screen | iris at least **20 pixels** tall (3° is then about 2 pixels) | close-ups only | eye: measure one frame | arithmetic from M1 | guess for the cut-off |
| 2 | Turn the `A01` bones, never the texture. Limit each eye on its own | inward 6°, outward 10°, up 5°, down 8° | every eye move | script | M1, S3 | verified |
| 3 | Turn the head for anything further | head up to 35° sideways (already in the game) | target to the side | script | D02, M1 | verified |
| 4 | Start the eyes first when she notices something | eyes at frame 0, arrive at 4; head starts at frame 5 and takes 15 | noticing, being called, being hit from the side | eye | D02, M3 | the start: verified; 5 frames: guess |
| 5 | Let the eyes come home by sum, not by keys | eyes = target - head, every frame | every look with a head turn | script: `--frames` shows yaw shrinking | D02 | verified in arithmetic |
| 6 | Move the lids with the eyes | per degree down: `Eye_Tired` +0.1, `Eye_Lowereyelid` -0.1. Per degree up: `Eye_Ha` +0.09 (total at most 0.35), `Eye_Lowereyelid` +0.1 | every pitch other than 0 | eye: no white above the iris | S8, S9, M1 | verified |
| 7 | Add the lid follow on top of the expression, and fade it out as the eye shuts | follow × (1 - blink) | always | eye: the lid does not overshoot | M1 | guess |
| 8 | Put a normal blink on eye moves of 6° or more | blink starts 1 frame before the move | close-ups, not in rule 10 | script gives a NOTE | M4 | verified |
| 9 | Blink before a new expression, and change it while the eye is shut | new shapes start on the shut frame | big changes, light swaps | eye | M4, D02 | verified for light swaps, guess for the rest |
| 10 | No blink and no eye move while aiming or striking | 20 frames before to 10 after | aiming, wind-up, contact | script: the `steady` field | S10, S20, D02 | the idea: verified; frames: guess |
| 11 | In a held close-up, make one small dart, hold, and sometimes go back | 2 to 4° in 2 to 3 frames; wait 40 to 120, never evenly | held faces longer than 60 frames | script: NOTE after 150 frames with nothing | S6, M3 | wait: verified; size: guess |
| 12 | Shrink the iris only for shock or threat | 0.75 in 8 to 12 frames; back over 30 to 60, or in a blink | surprise, menace | script | M4 | verified |
| 13 | Hardly grow the iris | at most 1.15, and then yaw within 4° | joy | script | M1 | verified |
| 14 | Size the eye light with its own shape | off 0; shock 0.6; idea or joy 1.2; over 8 frames or under a blink | menace, shock, idea, joy | script | M1 | limits verified, meanings guess |
| 15 | Open her eyes wide only to `Eye_Ha` 0.35 | 0.35, never with `Eye_Tired` below 0 | surprise | script; eye: no skin strip under the lash | M1 | verified in test pictures |
| 16 | No sideways look with angry lids | `Eye_Hostility` above 0.6: yaw 0. At 0.6 with iris 0.85: up to 5° | anger, menace | script | M1 | verified |
| 17 | Look away to think, look back when it is done | away over 8 frames, hold 60 to 120, back in 4 | thinking, before an answer | eye | S7, S15, S16 | verified; frames: guess |
| 18 | Look at the player only on purpose, and briefly | 60 to 130 frames, then away or blink | shared joke, end of an ultimate | eye | S6 (a shared look at the face lasts 2.2 s) | guess |
| 19 | Star Rail faces: turn `eye_L` and `eye_R`, never scale | inward 18°, outward 30°; 9 to 17 frames for 10 to 20° | their close-ups | script `--rig starrail` | M3 | speeds verified, limits guess |

## 4. Symptoms table

| What looks wrong | Likely cause | Fix |
|---|---|---|
| Iris cut off at the nose side | One limit for both eyes, or a grown iris | Rule 2; inward limit 6°, or 4° when the iris is above 1 |
| A piece of iris outside the eye at the ear side | Outward turn of 16° or more | Stop at 10, never above 12 |
| Eyes look cross-eyed or drift apart | The two eyes have different signs, or the gap is too wide | Same sign for both. A gap of up to 4° (6 in, 10 out) looked fine in the test pictures |
| White band above the iris: looks shocked or ill | Looking down without lid follow | Rule 6 |
| Pale strip between lash and eye | `Eye_Ha` above 0.35 | Rule 15; use a smaller iris for more shock. Later: make the eye hole move with the lids |
| Eye white under the lower lash | `Eye_Lowereyelid` or `Eye_Hostility` with the fixed eye hole | Keep it at 0.5 or less in close-ups, or fix the hole |
| Eyes roll like a doll's | Every eye move is a slow even slide | Jumps of 2 to 6 frames, then a real hold |
| Eyes twitch | Darts too often or evenly spaced | Wait 40 to 120 frames, uneven; 4° at most |
| She stares through people | Nothing moves for more than 150 frames, or eyes at (0, 0) while the head is turned | Rule 11; use `"look": "target"` instead of angles |
| Eyes arrive, then swing past as the head turns | The eyes were keyed, not worked out from the head | Rule 5 |
| Smile drops for a moment on a blink | The blink clip sets the other eye shapes to 0 | Section 2.7 |
| Shock looks like a zoom | Iris shrinks and comes back at the same speed | 8 to 12 frames in, 30 to 60 back |
| Eyes go dead in a happy shot | Eye light still at 0 from the last beat | End every track with light 1 and iris 1 |
| Nothing is visible | The camera is too far away | Rule 1; use the head instead |

## 5. Worked example: "she works it out and shares it"

A close-up, 240 frames (4 s). The enemy is 20° to her left, the camera 10° to her right. The file is [`example_thinks_then_sees.json`](H03-scripts/example_thinks_then_sees.json). It passes `check_gaze.py` and was drawn at 14 frames on Alice's model.

![The worked example at 14 frames](H03-scripts/example_strip.png)

| Frame | Eyes | Lids and blink | Iris / light | Head |
|---|---|---|---|---|
| 0 to 4 | jump to the enemy: left eye 10°, right eye 6° | - | 1 / 1 | still |
| 5 to 20 | slide back to 3° by themselves | - | 1 / 1 | turns 17° left |
| 43 to 51 | - | normal blink, shut at 46 | - | still |
| 44 to 52 | glide up and to the side, (9, 4) | follow: `Eye_Ha` 0.35, `Eye_Lowereyelid` 0.4 | - | still |
| 84 to 87 | small dart to (5, 4): still searching | - | - | still |
| 112 to 116 | **jump back to the enemy: got it** | `Eye_Ha` to 0.3 by frame 120 | iris 0.85, light 1.2 by frame 120 | still |
| 116 to 146 | **steady: nothing moves.** This is the beat | - | iris starts back at 130 | still |
| 149 to 157 | - | normal blink, shut at 152 | - | still |
| 150 to 156 | to the camera, cut at the limit: right eye 10°, left eye 6.5° | follow | back to 1 at 166 | starts at 156 |
| 156 to 171 | slide home to -3° | - | - | turns to the camera |
| 206 to 232 | on the camera | slow blink: "you see?" | light back to 1 at 240 | still |

**The same moment as data**

```json
{
  "id": "thinks_then_sees",
  "length": 240,
  "stage": { "target": [20, 0], "camera": [-10, 2] },
  "head": [[0, 0, 0], [5, 0, 0], [20, 17, 0], [120, 17, 0], [156, 17, 0], [171, -7, 0]],
  "gaze": [
    { "at": 0,   "look": "target", "frames": 4 },
    { "at": 44,  "yaw": 9, "pitch": 4, "frames": 8, "blink": "normal" },
    { "at": 84,  "yaw": 5, "pitch": 4, "frames": 3 },
    { "at": 112, "look": "target", "frames": 4 },
    { "at": 150, "look": "camera", "frames": 6, "blink": "normal" }
  ],
  "blinks": [ { "at": 206, "kind": "slow" } ],
  "steady": [[116, 146]],
  "pupil_scale":     [[0, 1.0], [112, 1.0], [120, 0.85], [130, 0.85], [166, 1.0]],
  "highlight_scale": [[0, 1.0], [112, 1.0], [120, 1.2], [200, 1.2], [240, 1.0]],
  "lid_shapes": { "Eye_Ha": [[112, 0], [120, 0.3], [150, 0.1], [240, 0.1]] }
}
```

**What I changed from the brief's shape, and why**

- `blink` names a **kind** (`normal`, `snap`, `half`, `slow`, `long`, `double`); `true` still works and means `normal`. Kinds carry the meaning.
- `blinks` holds blinks that come without an eye move.
- `steady` marks stretches where nothing may move, so a script can check the aim and strike rule.
- `lid_shapes` adds lid acting. **The lid follow is never written**: the player adds it, so a small model cannot forget it.
- `stage` and `head` are only for the checker. In the game the real target, camera and head are used. `head` rows are frame, yaw, pitch.
- `pupil_scale` means the whole iris. `highlight_scale` is counted on top of it.

**More recipes** (the eye part only). All four are written out in [`recipes.json`](H03-scripts/recipes.json) and pass `check_gaze.py`. They were not drawn as sequences; single poses of each were.

| Moment | Keys |
|---|---|
| **Shock**, 90 frames | f1 `look target` in 3 frames, blink `snap`. f2 to f10 `Eye_Ha` 0 → 0.35, iris 1 → 0.75, light 1 → 0.6. Steady f8 to f40. f40 to f80 all back to normal |
| **Aim and fire**, shot at f40 | f1 `look target` in 4 frames, blink `normal`. f6 to f14 `Eye_WinkB` to 0.12, iris 0.92. Steady f20 to f50. Blink `normal` at f54: it is done |
| **Shy**, 150 frames | Head down 10° over f0 to f16. f4 eyes to (-8, -6) in 8 frames, blink `normal`. f60 `look target` in 5 frames, no blink: this is the shy peek. f84 away to (-6, -6) in 4 frames, blink `snap`. f128 back to the target in 10 frames, blink `normal` |
| **Menace**, 120 frames | f0 blink `normal`; by the shut frame (f3) the light is at 0 and `Eye_Hostility` at 0.6. Iris 0.85 by f12. Steady f12 to f111. Blink at f112, light back to 1 by the shut frame (f115) |

### 5.1 Building it in the game

1. **Eye light shape, once:** `python add_star_shape.py alice.glb alice_star.glb` adds `Star_Small` to `EyeStar`. Size = 1 - weight, so 0.4 gives 60% and -0.25 gives 125%. Put the new file in place of `alice.glb` and let Godot import it. Skip this step if you do not need the light.
2. **Copy `eye_gaze.gd`** to `game/battle/`. In `CombatantView`, put `&"eyes"` right after `&"look_at"` in `BONE_HELPER_ORDER` and add the helper the way `_add_head_look()` does.
3. Give it `lids` (the `Face_Eye` mesh), `light` (the `EyeStar` mesh) and `target` (a function that returns the enemy's face point). Call `play()` with the loaded JSON.
4. **Why there:** the view runs the body clip, then the face (`_face.tick`), then the skeleton with its helpers. So the eyes see the finished head turn, and the lid follow lands on top of this frame's expression.
5. **While a track plays,** switch the automatic blink off (rules 8 to 10 choose the blinks), and fix the blink clip as in section 2.7.
6. **Check:** run `check_gaze.py`, then make a close-up strip with `tools/anim/face_sheet.sh` and compare it with the pictures here.

**What was tested:** the script's grammar, that the Godot functions it calls exist in Godot's own documentation (the 4.9 development version), and the same arithmetic in Python on the real model (5° moves the iris 4.0 to 4.1 mm, in the right direction, also with the head turned 20°). **What was not:** the script has never run in Godot.

## 6. What is unknown or disputed

- **Nothing was seen in the game.** The pictures come from Blender with flat colours. Toon shading, hair shadow and the camera may change what reads. The skin strip in `surprised` should be checked first.
- **Eye-light numbers:** I found no developer who states how much, or how fast, an anime eye light changes. The *limits* are measured; the *meanings and timings* are guesses.
- **Direction of thinking:** no source supports "up and left means remembering" or the like. People look away; the side is an art choice.
- **Eyes first or head first:** people lead with the eyes, Live2D's animators often do not. Section 2.5 is a way to choose, not a proven rule.
- **Pride, head back or head down:** my source for pride tilts the head slightly back (S17). H04 tilts it 4° down for a proud resting face, from a study of dominance. Both can be right: back for a happy "I did it", down for a cold "I am above you". With the head down, keep the eyes level: about (0, 4).
- **`Eye_Ha` at rest:** H04 keeps it at 0 for resting faces. The lid follow is the one exception: it may raise it to 0.35 while the eyes look up.
- **Star Rail:** the numbers come from battle clips, where eyes can hardly be seen. Its story close-ups may be animated differently. The clips' eyelid tracks seem incomplete, so I took no lid numbers from them.
- **Live2D's shrink** is stored as a share of the artist's own range, so the real size in millimetres is unknown. My 0.75 comes from what looks right on Alice.
- **Down 8°** works, but one test picture showed a thin bluish line above the lash. 6° is cleaner.
- **Could not open or search:** web search is switched off for this account, so I went straight to publishers, developers and code. "Eyes Alive" (the classic paper on animated eye jumps) stayed blank at the University of Pennsylvania's site. The Ruhland review of eye animation sat behind a robot check at HAL, which I left alone. CGWORLD's own search did not work. For Chinese sources I read only miHoYo's work as told in Japanese by CGWORLD; I found no Chinese developer text on eyes.
- **Other reports of this batch:** H01, H02 and H05 were not finished when this was written; H04 was, and I compared the two. Where H05's beats turn the eyes 7 or 8° sideways, the eye turning toward the nose must stop at 6°. H02's facts are quoted from its draft.

## 7. Sources

All opened on 2026-12-24.

**Developers and official documents**

| Code | Source | Read |
|---|---|---|
| S1 | CGWORLD 241, how miHoYo built the model for the Honkai Impact 3rd film, part 1 (Japanese): https://cgworld.jp/feature/201809-cgw241hs-houkai3rd01.html | full page |
| S2 | The same, part 2, animation: https://cgworld.jp/feature/201809-cgw241hs-houkai3rd02.html | full page |
| S3 | VRM 1.0 look-at specification (Japanese and English): https://github.com/vrm-c/vrm-specification/blob/master/specification/VRMC_vrm-1.0/lookAt.ja.md | full page |
| S4 | UniVRM source, default eye ranges: https://github.com/vrm-c/UniVRM (`VRM10ObjectLookAt.cs`) | code |
| S13 | Live2D standard parameter list (Japanese, updated 2021-08-26): https://docs.live2d.com/cubism-editor-manual/standard-parameter-list/ | full page |
| - | Godot documentation for `Skeleton3D`, `SkeletonModifier3D`, `MeshInstance3D`, `LookAtModifier3D`: https://github.com/godotengine/godot at commit `1d0a6fe` | code |

**Studies of people**

| Code | Source | Read |
|---|---|---|
| S5 | Collewijn, Erkelens, Steinman 1988, sideways eye jumps: https://doi.org/10.1113/jphysiol.1988.sp017284 | abstract |
| S6 | Rogers, Speelman, Guidetti, Longmuir 2018, gaze in conversation: https://doi.org/10.1038/s41598-018-22726-7 | results in full |
| S7 | Ho, Foulsham, Kingstone 2015, gaze and taking turns: https://doi.org/10.1371/journal.pone.0136905 | abstract |
| S8 | Becker, Fuchs 1988, lid and eye together: https://pubmed.ncbi.nlm.nih.gov/3193155/ | abstract |
| S9 | Malbouisson and others 2005, upper and lower lid movement: https://doi.org/10.1167/iovs.04-1086 | full text |
| S10 | Nakano and others 2009, when people blink: https://doi.org/10.1098/rspb.2009.0828 | abstract |
| S11 | Nakano, Kitazawa 2010, blinking with the speaker: https://doi.org/10.1007/s00221-010-2387-z | abstract |
| S12 | Hömke, Holler, Levinson 2018, long blinks: https://doi.org/10.1371/journal.pone.0208030 | abstract |
| S14 | Bradley and others 2008, pupils and emotion: https://pmc.ncbi.nlm.nih.gov/articles/PMC3612940/ | full text |
| S15 | Glenberg and others 1998, looking away to remember: https://pubmed.ncbi.nlm.nih.gov/9701957/ ; Doherty-Sneddon, Phelps 2005: https://pubmed.ncbi.nlm.nih.gov/16248336/ | abstracts |
| S16 | Servais and others 2023, when the look away starts and how long it lasts: https://pubmed.ncbi.nlm.nih.gov/37774488/ | abstract |
| S17 | Tracy, Robins 2004, the look of pride: https://doi.org/10.1111/j.0956-7976.2004.01503008.x | abstract |
| S18 | Susskind and others 2008, wide eyes see more: https://doi.org/10.1038/nn.2138 | abstract |
| S19 | Landers, Sznycer 2022, the look of shame: https://doi.org/10.1017/ehs.2022.43 | abstract |
| S20 | Causer and others 2010, the steady look of shotgun shooters: https://doi.org/10.1249/MSS.0b013e3181d1b059 | abstract |

**Measured for this report** (scripts in [`H03-scripts/measure/`](H03-scripts/README.md))

| Code | What |
|---|---|
| M1 | Alice's eye bones, iris, star, lids and limits, from `assets/characters/alice/alice.glb` and her face textures; pictures made with Blender 5.3.1. Bones also compared with Raiden Shogun and La Signora |
| M3 | Eye bones in this repo's Star Rail clips of Saber, Mydei, Phainon and Welt: 75 eye moves of 2° or more |
| M4 | Seven sample characters by Live2D Inc., 77 motions, about 6 minutes, 135 eye moves, 109 blinks: https://github.com/Live2D/CubismWebSamples at commit `b7d5a30` |

**Other reports in this repo:** [D02, faces and eyes](../../animation/results/D02-faces-and-eyes.md). H02 is quoted from its draft of 2026-12-24.
