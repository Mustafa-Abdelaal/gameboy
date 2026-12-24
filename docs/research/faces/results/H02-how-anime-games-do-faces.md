# H02: How anime 3D games do faces

> Answer to [`../H02-how-anime-games-do-faces.md`](../H02-how-anime-games-do-faces.md). All frames are at **60 a second**. Every source and clip was opened, watched or measured on **24 December 2026**, unless a line says otherwise. **verified** = I read the original, watched the footage or measured the data. **reported** = someone else says so, including earlier reports in this repo whose source I did not open again. **guess** = my reading or my choice.

## 1. Read this first

1. **The answer:** these games show **one clear face per camera shot**. The big change happens **on the camera cut**, in 1 or 2 frames, where nobody sees it as a jump. Inside the shot only **1 to 4 parts** of the face move, softly and not all together. Then the face **holds for about 22 frames or more** while the camera, hair and light keep moving. Subtle motion goes in the eyes, never in the whole face.
2. **How sure:** very sure for Honkai: Star Rail, because I found and measured the face keys inside its own attack and ultimate clips. Fairly sure for Dragon Ball FighterZ, Guilty Gear, Zenless Zone Zero and Wuthering Waves (one or two moments each). Not sure for Genshin Impact in battle. **Honkai Impact 3rd's battle face could not be timed at all.**
3. **Try first:** in Alice's heavy attack, move the `wide_smile` cue from frame **-104 to -106**, the frame of the camera cut, and give it a fade of **0**. Today it fades from -104 to -99, so the viewer sees the face jump just after the cut. Then play the eye shot from section 5 at the start of her ultimate.

## 2. Findings

Words used once and then assumed:

- **Blend shape**: a stored change of the face, such as "mouth open", mixed in from 0 to 1.
- **Face bone**: a small joint inside the face that pulls the skin near it. Turning or sliding it changes the face.
- **Blended**: the face passes through the shapes in between. **Swapped** (or snapped): it is one face on this frame and another on the next.
- **Cut**: the frame on which the camera jumps to a new view. **Shot**: the time between two cuts.
- **Hold**: the time a face stays as it is.
- **Key**: a stored value at one frame. **Clip**: one stored animation, such as "attack 1".
- **Ultimate**: the big finishing move with its own small film.

### 2.1 What drives the face in a Star Rail attack (the open question from D02)

**The face keys are inside the body clip.** The attack animation itself turns the face bones. **verified** [M1]

D02 looked at Welt and found his face bones still. That is right for Welt, an older hero. It is not the rule. I measured 54 attack, skill and ultimate clips of six heroes:

| Hero | Clips where a lid, brow, mouth or jaw bone turns 3° or more | All clips measured |
|---|---|---|
| Saber | 9 | 10 |
| Mydei | 5 | 8 |
| Phainon | 3 | 9 |
| Gilgamesh | 3 | 7 |
| Archer | 2 | 8 |
| Welt | **0** | 12 |

**verified** [M1]. H01 found the same thing on its own, with a wider set of clips.

- This explains D02's other finding, that most heroes switch the automatic expressions off during attacks. The attack brings its own face, so the automatic one must not fight it. **guess**, but the two facts fit.
- It is not a separate face track: the four ultimate timelines decoded in this repo (Archer, Mydei, Saber, Welt) hold none. **verified**
- What shows on **Welt's** face in an attack is still unknown. He has separate face clips (`Emo_Welt_...`, 73 bones, B01), and nothing I found says when they play in battle.
- The face is not busy all the time. Even in Saber's basic attack the lids, brows and mouth move only in frames 0 to 8, and then only the eyes move. **verified** [M1]

**Limit of the data:** our export kept the turning of face bones but lost their sliding. So the **timing is exact**, but the **sizes are a lower limit**, and a wide open mouth may look almost shut in my pictures.

### 2.2 Numbers from Star Rail's attack clips

From the 22 clips where the face moves. **verified** [M1]

| What | Middle value | Range |
|---|---|---|
| Changes per second (gaze included) | **0.6** | up to 2.0 |
| Length of one change | **22 frames** | middle half 8 to 49 |
| Longest completely still stretch in a clip | **75 frames** | 15 to 221 |
| Clips with a snap (a bone turns 3° or more in one frame) | **16 of 22** | 48 snaps in all |

So Star Rail also holds a face still for more than a second. A long hold alone is not what makes a face stiff. What differs from ours is **where** the change sits and **how** it starts.

### 2.3 The famous moments, frame by frame

The first three come straight from the game's own clips, so the frames are **exact**. They share one clock with the camera shots measured in [F02](../../animation/results/F02-cinematic-camera.md) (Saber's body clip and the timeline are both 428 frames). The snaps on frames 63, 138 and 363 fall on or one frame after F02's cuts, which confirms that the two start together.

**Moment 1. Saber's ultimate, Honkai: Star Rail.** The best example found. **verified** [M2], [picture](H02-scripts/saber-ultimate-face.jpg)

| Frames | Camera (F02) | Face |
|---|---|---|
| 0 to 62 | Face from above | Lids half down, brows calm, mouth shut. **Only the gaze moves**, 18 to 62 |
| 63 to 137 | Whole body | Still, apart from a small gaze snap on frame 63, the cut |
| **138** | **Cut to the eyes** | **Swap on this very frame**: lids turn 44°, brows 20° into a fierce frown. A smaller step on 139 finishes it |
| 138 to 170 | Eyes, camera pushes in | Blended: the jaw opens (42° in all, fastest at 148 to 153), the mouth goes with it, the gaze settles by 155 |
| 171 to 194 | Eyes | **Held for 24 frames.** Only a tiny drift in the brow |
| 195 to 205 | Cut to a far view | Held |
| 206 to 207 | Far view, face too small to see | Snaps back to normal, all parts at once |

One face before the cut, another after it. The change you *notice* is the jaw, because the brow change is hidden by the cut. The reset is hidden by distance.

**Moment 2. Mydei's ultimate, Honkai: Star Rail.** **verified** [M2], [picture](H02-scripts/mydei-ultimate-face.jpg)

- 0 to 157, face pulling out to a wide view: brows (35°) and mouth settle into a scowl by frame 26. Lids get a fast flick at 28 to 31. Later only eyes and lids move.
- 158 to 228, scenery: his eyes and mouth change **while he is not in the picture**.
- 229 to 327, face close-up: mouth 233 to 275 and gaze 229 to 274, small and soft. The lids make small moves through most of the shot. The brows do not move at all. From 276 the mouth and gaze are held for **52 frames**.
- 362, cut to a wide view: the mouth snaps back within one frame of the cut (363).

**Moment 3. Archer's ultimate, Honkai: Star Rail.** **verified** [M2]

- 0 to 52, face: lids open 11 to 34, gaze 9 to 34, jaw and mouth 1 to 50. The brows turn only 2°. The parts start up to 10 frames apart.
- After the cut at 53 the face is almost still for the last 7 seconds (his jaw moves a little at 136 to 196, while he is hidden). No later shot shows his face close, which is probably why (**guess**).

The next ones were read by eye from video. Frames are worked out from the time between my samples, so they are **ranges, not exact frames**.

**Moment 4. Sparkle's ultimate, Honkai: Star Rail.** Official video, bilibili [BV1oZ421C73X](https://www.bilibili.com/video/BV1oZ421C73X) (29 February 2024), 4:03 to 4:08. One sample about every 12 frames. The video's own frame rate could not be read. **verified** (watched) [V1]

| Frame from the cut | Face |
|---|---|
| -60 to -14 | Wide turning shot. Eyes shut, small smile, **no change**. Hair, arms and camera move |
| 0 | Cut to close-up. Lids open a slit, the same smile |
| 12 | Lids open, eyes look low and to the side |
| 25 | Eyes reach the camera, corner of the smile higher |
| 36 | Bright flash in the iris, lips part a little |
| 48 | Iris glows pink, smile held, the mask begins to cover her |
| 62 | The mask covers the eye |

Four small blended changes in about 36 frames, **one after another: lids, gaze, mouth corner, eye light**. The brow hardly moves.

**Moment 5. Acheron's ultimate, Honkai: Star Rail.** Official video, bilibili [BV1Y1421D7Cx](https://www.bilibili.com/video/BV1Y1421D7Cx) (27 March 2024), 5:40 to 5:54. One sample every 15 to 54 frames. Two readable face shots, about 2 seconds of the 14. Each shows **one face that does not change**: half-shut lids, straight mouth. Hair, clothes and light change colour round it. **verified** (watched) [V2]

**Moment 6. Kid Buu's roar, Dragon Ball FighterZ.** Official launch trailer on [Steam](https://store.steampowered.com/app/678950/), 27.9 to 28.3 s. Samples about 5 frames apart; frame rate of the file not confirmed. Three different **held drawings**: mouth open with round pupils; mouth much larger with pupils squeezed to thin slits; an extreme mouth close-up. **No in-between seen**: swapped. **verified** (watched) that the drawings differ. The exact frame of each step is **not confirmed** [V3].

**Moment 7. Super Saiyan Blue Vegeta powers up, Dragon Ball FighterZ.** Same trailer, 10.6 to 11.5 s, samples about 7 frames apart. One face held for the whole side shot, **at least 27 frames**. Aura, camera and hair light move. **verified** (watched) [V3]

**Moment 8. Ragna speaks, Guilty Gear -Strive-.** Official Season 5 trailer on [Steam](https://store.steampowered.com/app/1384160/), 27.0 to 28.4 s, 60 frames a second (rate from G02). The mouth is redrawn about **every 6 frames** among three shapes: shut, half, wide. **Eyes and brow do not change.** The body pose is also held for part of the line. **verified** (watched) [V4]

**Moment 9. Hoshimi Miyabi's ultimate, Zenless Zone Zero 3.4.** **Player recording**, not an official upload: bilibili [BV1NTkizYEWc](https://www.bilibili.com/video/BV1NTkizYEWc), 0:05 to 0:06, samples about 10 to 12 frames apart. A face shot of about 36 frames with **one** change: wide open red eyes close fully in 12 to 22 frames as she sheathes the sword. In-between lids are visible: blended. Brow and mouth stay still. **verified** (watched) [V5]

**Moment 10. An ultimate in Wuthering Waves** (she looks like Phrolova; the video does not name her). **Player recording**: bilibili [BV1RZUTBiE6B](https://www.bilibili.com/video/BV1RZUTBiE6B), 7:54 to 7:56, samples 9 to 12 frames apart. One unbroken shot of 144 frames or more. It starts with the iris filling about a quarter of the screen and pulls back. **For the first 60 frames only the light in the iris and the camera change.** From about frame 75 the mouth opens into a smile over 25 to 35 frames, and then holds. The brow never changes. **verified** (watched) [V6]

**Genshin Impact.** The Raiden Shogun's official demo, bilibili [BV1kb4y1m7e7](https://www.bilibili.com/video/BV1kb4y1m7e7) (31 August 2021), 1:09 to 1:11, has a panel with only her eyes. They close in about 30 frames and stay shut for 50 frames or more. **verified** (watched). It may have been made only for the video, so do not call it her in-game ultimate [V7].

**Honkai Impact 3rd.** No usable battle face. The version 9.2 trailer shows gameplay with no readable face from second 14 on (I did not see seconds 0 to 14). The other official trailer is a drawn cartoon. **Not found.**

### 2.4 How many shapes, bones and named faces

| Game | How the face moves | Parts found | Named faces | Mark |
|---|---|---|---|---|
| Star Rail | Bones, plus a painted map for blush and face shadow | 73 to 74 face bones in the full files (B01); 63 to 64 in our models | 5 photo expressions and a default (D02) | reported; blush, shy and shadow strengths 0 to 1 **verified** in [C1] |
| Genshin Impact | Blend shapes | 47 (Raiden, La Signora) to 49 (Alice): 15 brow, 17 mouth, 15 eye (B02) | Not found for battle | reported |
| Honkai Impact 3rd | Separate shape sets for eyes, brows and mouth (Jack He, Unite Tokyo 2018, in B03); also a picture for blush and face shadow | Full count not found | Not found | reported; blush strength and pupil effect **verified** in [C1] |
| Zenless Zone Zero | In game: "blending and deformation" of the face. Story scenes: a richer rig with dozens of extra controls on the face alone [T3] | **25 names** in a converter: 14 mouth, 6 eye, 5 brow [C2]. The full set may be larger | Not found | verified |
| Wuthering Waves | Began with bones, then changed to blend shapes (B05). Some faces swap a picture | 20 names in a converter: 5 eye, 10 mouth, 5 brow [C2] | **13 shared emotions**, each used about 125 times. Photo mode: 10, plus one to unlock | verified [M3] |
| Guilty Gear (Xrd) | Bones and swapped parts, placed by hand on each drawing | Head about **170 bones, about 70 for the expression** [T1] | No list. A new face is made when a shot needs it | verified |
| Dragon Ball FighterZ | The same maker and method, with **one** head for near and far (B08) | Not found | Not found | reported |

- **Wuthering Waves data:** 3,075 face entries: 2,442 animation clips, 606 single picture swaps, 27 with several pictures. 521 entries switch the automatic blink off. One hero has an attack face with small pupils (`SmallEyeAttack`). **verified** [M3]
- The **Zenless and Wuthering names** come from a fan converter. It lists the shapes it knows, so read the counts as "at least".

### 2.5 What they exaggerate, and what they leave still

| Part | What they do | Seen in |
|---|---|---|
| **Lids** | The part that acts most. From half down to wide, or slowly shut | Saber, Archer, Sparkle, Miyabi |
| **Eye light and iris** | Flashes, glows, changes colour while the face is still | Sparkle, Wuthering Waves |
| **Pupils** | Slits or tiny dots for rage or attack | Kid Buu; `SmallEyeAttack` |
| **Mouth** | One big opening per shot. In Guilty Gear it grows until the shape of the face itself changes [T1] | Saber, Kid Buu |
| **Whole eyes, nose, mouth** | Arc System Works **moves them across the face** so the picture is right from that camera only; the nose is even moved every frame while a camera circles [T1] | Guilty Gear Xrd |
| **Brows** | **One pose per shot.** They set the mood on the cut, or early in the shot, then stay | Saber, Mydei (settled by frame 26), Archer, Sparkle, Acheron, Ragna, Miyabi, Wuthering Waves |
| **Brows and eyes through hair** | Drawn over the hair so the mood is never hidden | Star Rail, Genshin, Zenless and Wuthering shaders [C1]; seen in Acheron, Ragna |
| **Battle head** | Guilty Gear Xrd's fight model has eyes made larger on purpose. The close-up head comes in when the camera comes near [T1] | Guilty Gear Xrd |
| **Far away** | Nothing at all. The face is about 30 to 40 pixels and cannot be read | Ragna and Miyabi in the normal fight view |

### 2.6 Swapped or blended?

- **Star Rail: both, with a clear split.** Swapped **on the cut** and when unseen. Blended inside the shot. **verified** [M2]
- **Arc System Works: swapped.** The studio says it does not let the computer fill in between keys; every frame is placed by hand [T4]. **verified**
- **Zenless Zone Zero and Wuthering Waves ultimates: blended** in the one moment I timed in each. Wuthering Waves also swaps face pictures (606 entries), but where they play was not checked. **verified** for what I watched
- **Genshin Impact:** blend shapes exist. How they are timed in battle was **not found**.

### 2.7 Real tiny expressions, or anime clarity?

A **micro-expression** is a very short, small flash of real feeling. **I saw none in the ten moments.** Each shows a clear face you could draw as one picture. The nearest thing is a 4-frame flick of Mydei's lids (28 to 31). **verified** for the three exact clips. In the video moments my samples were up to 12 frames apart or more, so a shorter flicker could have slipped between them. For the games as a whole this is a **guess**.

They do use subtle motion, in three places:

1. **In the eyes**: gaze, lids, a light in the iris, while brow and mouth are still (Saber 18 to 62, Sparkle, Wuthering Waves).
2. **In the corner of the mouth**, one small step after the eyes (Sparkle).
3. **In story scenes, not in fights.** Wuthering Waves' performance team describes one close-up built from **four layers of feeling: shock, settling, a little sad, firm** [T2]. They ask how large, in how many steps, and how face and body work together.

So do not copy human flicker into an attack. Use clear faces, and put the small life in the eyes.

### 2.8 What the makers say

- **Make the face for the camera that sees it.** Wuthering Waves' shape library was made for the front view. High, low and side views broke it ("dead angles"), so they check close-ups frame by frame and redraw. From low down the face looks too round and they narrow it [T2]. **verified**
- **Exaggerate first, then pull back.** They draw the face too strong on paper to find the edge [T2]. **verified**
- **Decide the frames of the whole passage first**, then build the faces. The artist acts it in a mirror [T2]. **verified**
- **A shape may be used once.** For the Honkai Impact 3rd film *Queen's Descent* an outside studio made many shapes for a single shot. They looked broken from any other side. 99.9 % was keyed by hand [T5]. This is a promo film, not battle. **verified**
- **3D helps with big faces**, because the face can move apart from the body (Guilty Gear Xrd team) [T1]. **verified**

**Correction to B08.** B08 says each new Strive character must bring "one new expression", as if that meant a new face. The Japanese words 新しい表現 mean a new **way of showing something**: a shape, a movement or an effect. It is not a rule about faces.

### 2.9 Good face or stiff face?

| | Good (measured above) | Ours today |
|---|---|---|
| Where the big change sits | On the cut | 2 frames after a cut, or anywhere |
| Inside a shot | 1 to 4 parts, soft, not all on one frame | All parts, one frame, straight line, 5 frames |
| Busiest single frame | small | **20 %** of the whole change [M4] |
| Brow | One pose per shot | Changes with everything else |
| During the hold | Gaze, eye light, camera and hair move | Nothing on the face moves |
| Reset to normal | Unseen: on a cut or far away | Often on screen |

**H01 and this report agree** on soft curves and on 16 to 24 frames per part. They differ on one thing: H01 says parts normally start 0 to 3 frames apart. That is right for everyday changes, and it matches Star Rail's normal clips. **Sparkle's wide spacing (about 12 frames between parts) is a special effect for a slow, "she is waking up" close-up.** Use it once per ultimate at most.

### 2.10 The counts, together

| Moment | Face shot, frames | Changes in it | Longest hold, frames |
|---|---|---|---|
| Saber, eyes | 57 | 1 swap on the cut + 1 soft opening | 24 |
| Saber, opening | 63 | 0 (gaze only) | 63 |
| Mydei, close-up | 99 | 1 small soft change | 52 (mouth and gaze) |
| Archer, opening | 53 | 1 soft change | 2 at the end of the shot, then on after the cut |
| Sparkle | about 62 | 4 small ones, one after another | about 26, then the mask |
| Acheron | about 70 and 36 | 0 and 0 | the whole shot |
| Kid Buu | about 18 to 24 | 3 drawings | about 5 |
| Vegeta | 27 or more | 0 | 27 or more |
| Ragna, talking | about 55 | mouth about 8; eyes and brow 0 | 6 (mouth) |
| Miyabi | about 36 | 1 (lids) | about 11 |
| Wuthering Waves | 144 or more | 1 (mouth) | about 75 before it, 22 or more after |

**In short:** 0 to 2 changes in a face shot is normal. Four small ones is the most I saw without speech or a roar. Outside speech, roars and Sparkle, that is **about 0 to 2 changes a second** in a face shot, and **0.6** over a whole Star Rail attack clip.

## 3. Rules table

"Script" means `python3 -I face_shot_check.py` in [`H02-scripts/`](H02-scripts/) unless another way is named.

| # | Rule (an instruction) | Numbers | Which moments | How to check it | Source | Mark |
|---|---|---|---|---|---|---|
| 1 | Put a big face change on the first frame of a new shot | Fade 0; at most 2 frames after the cut | Every cut to a face | Script R1; or compare the face cue's frame with the `S` or `M` row | M2 (Saber 138, 139) | verified |
| 2 | Show one main face per shot | 0 to 2 changes in a shot of 30 to 100 frames | All face shots | Count face cues between two cuts | 2.10 | verified |
| 3 | Inside a shot, move only 1 to 4 parts | 1 to 4 part moves, gaze included | Face shots | Script R5 | 2.3 | verified |
| 4 | Inside a shot, blend softly | 16 to 24 frames for each part, S curve; busiest frame at most 12 % of the change | All blended changes | Script R3 | M1, H01; the 12 % limit is mine | verified; limit is a guess |
| 5 | Do not start every part on the same frame | 0 to 3 frames apart (everyday); 8 to 12 before the mouth (slow, smug, waking) | Smiles, smug, menace | Script R2 | H01; V1 | verified; 8 to 12 is a guess from about 12 seen |
| 6 | Order: lids, gaze, mouth corner, eye light | Sparkle: 0, 12 to 25, 25 to 36, 36 to 48 | One slow close-up per ultimate | Eye: step through the strip | V1 | verified |
| 7 | Hold the finished face before the cut | At least 22 frames; 24 to 52 is good | Every face shot with a change | Script R4 | M2, V6. Archer breaks it: his mouth ends 2 frames before the cut | verified; limit is a guess |
| 8 | Keep the brows in one pose per shot | Brow change during the shot at most 0.2 weight, unless the brow **is** the change | Attack and ultimate close-ups | Compare brow weights at the shot's first and last frame | 2.3, 2.5; the 0.2 is mine | verified; number is a guess |
| 9 | While the face holds, move something else | Camera, hair, light or gaze: at least one, all the time | Every hold over 30 frames | Eye: hide the face with your thumb; the picture must still move | V1, V2, V3, V6 | verified |
| 10 | Put the subtle motion in the eyes | One gaze move of 15 to 45 frames in a held face | Openings, holds of 60 frames or more | Eye | M2 (Saber 18 to 62; Archer 9 to 34) | verified |
| 11 | Open the mouth once and big, in the middle of the change | Starts on the cut, fastest 10 to 15 frames after it, done by 30 | A shout in a close-up | Frame-step | M2 (Saber: jaw 138 to 168, fastest 148 to 153) | verified |
| 12 | Snap the face back only when nobody can see it | 1 to 2 frames, on a cut or in a far view | End of a move | The reset frame must be on a cut or in a shot with no readable face | M2 (Saber 206; Mydei 363) | verified |
| 13 | For a roar or a comic shock, swap whole faces with no in-between | 2 or 3 faces, about 5 frames each | Roar, rage, joke | Frame-step: no mixed face | V3; exact frames not confirmed | reported |
| 14 | For a spoken line, move the mouth and leave eyes and brow still | New mouth about every 6 frames, among 3 shapes: shut, half, wide | Short battle lines. H07 has the full method | Eye | V4 | verified |
| 15 | Switch the automatic face off while an attack's own face plays | Off from first to last face cue. Blink off while the eyes are shut or narrow | All attacks | Script or eye: no random blink inside a face shot | D02; M3 (521 entries) | reported; verified for the 521 |
| 16 | Spend no work on a face nobody can read | Face under about 40 pixels high: no change, or one large mouth or lid shape | Normal battle camera | Measure the head in a screenshot | V4, V5, D02 | verified; limit is a guess |
| 17 | Judge every close-up from its own camera, and fix it for that camera | Look at the shot's first, middle and last frame. From below, narrow the face slightly (no number found) | High, low and side shots | Eye: a strip from the real shot camera | T1, T2 | verified |
| 18 | Let brows and eyes show through the hair | On in all face shots | Heroes with a fringe | Eye. H09 has the settings | C1 | verified |
| 19 | Keep pupil size for rage, shock or menace | Small or slit pupils; no weight found | Attack close-up | Eye | V3, M3 | verified that it exists |
| 20 | Do not use real-human flicker in battle | None seen in ten moments | Attacks, ultimates | If a change cannot be named in one word, remove it | 2.7 | guess |

**When two rules fight:** a cut wins over a soft blend (rule 1 before 4). A clear face wins over a clever one (rule 2 before 6). H01's special cases stay: hurt starts on frame 0, and surprise moves all parts together in 8 frames.

## 4. Symptoms table

| What looks wrong | Likely cause | Fix |
|---|---|---|
| The face jumps just after a cut | The change starts 1 to 10 frames after the cut | Move the cue **onto** the cut frame with fade 0 (rule 1) |
| The face "morphs" like rubber | All parts start and stop together in a straight line | Give the parts their own soft moves (rules 4, 5) |
| She looks frozen | The face holds and so does the rest | Add a gaze move, eye light, hair or camera motion first. Do not add more expressions (rules 9, 10) |
| She looks nervous or messy | Too many changes in one shot | One main face per shot (rule 2) |
| You feel something changed but cannot say what | The new face is cut away too soon | Hold it 22 frames or more (rule 7) |
| The shout looks weak | Brow, eyes and mouth all arrive softly | Swap brow and lids on the cut, then open the jaw (rules 1, 11) |
| The mood flips in the middle of a shot | The brow changes inside the shot | Set the brow on the cut and leave it (rule 8) |
| The face visibly resets at the end | It returns to normal in a close view | Reset on the cut to the far view (rule 12) |
| A blink ruins the big moment | The automatic blink is still on | Switch it off for the attack (rule 15) |
| Lovely from the front, wrong in the shot | The shapes were made for the front view | Change them for that camera, for that shot only (rule 17) |

## 5. Worked examples

### 5.1 The opening eye shot of Alice's ultimate (tested on her face data)

The first shot of "Storybook Rewrite" is a still close-up, frames -510 to -430, so 80 frames. Today `half_smile` changes to `wide_smile` at -474, all in 5 frames. New version, with 0 = the cut (-510):

| Frame in the shot | Clip frame | Part | Do this | Curve |
|---|---|---|---|---|
| 0 | -510 | all | Snap to `half_smile`: `Mouth_Doya01` 0.9, `Eye_Lowereyelid` 0.5, `Brow_Up_L` 0.35, `Brow_Smily_R` 0.6 | none (on the cut) |
| 0 to 26 | -510 to -484 | gaze | Hold low and to the side, about 8° (H03 has the limits) | hold |
| 26 to 32 | -484 to -478 | gaze | To the camera | soft |
| 28 to 46 | -482 to -464 | lids | `Eye_Jito` 0 to 0.65, `Eye_Lowereyelid` 0.5 to 1 | S curve |
| 30 to 46 | -480 to -464 | brows | `Brow_Up_L` and `Brow_Up_R` to 0.5, `Brow_Smily_R` to 0 | S curve |
| 38 to 58 | -472 to -452 | mouth | `Mouth_Doya01` 0.9 to 0, `Mouth_Smile02` 0 to 0.65 | S curve |
| 58 to 64 | -452 to -446 | eye light | The star in the eye gets brighter | soft |
| 58 to 80 | -452 to -430 | face | **Hold 22 frames.** Hat, hair and light still move | hold |

The brow moves here, against rule 8, because today's two faces need it. The better choice is to start with both brows already at 0.5.

**Test result** [M4], [picture](H02-scripts/alice-eyes-shot.jpg) (top row today, bottom row new), [track file](H02-scripts/alice_ultimate_eyes_shot.json):

| | Today | New |
|---|---|---|
| Frames of the 80 on which the face moves | 5 | 30 |
| Busiest frame's share of the change | 20 % | 6 % |
| Fastest mouth movement | 2.1 mm a frame | 0.8 mm a frame |
| Hold before the cut | 39 frames | 22 frames |
| Rules passed by the checker | 3 of 5 | 5 of 5 |

**verified** as numbers and still pictures. Gaze and eye light were **not** in the test, because our player does not drive them yet. It was **not played in the game**, so whether it *feels* better is still a **guess**.

### 5.2 A shout, copied from Saber's timing

Use it where the camera cuts to the face for a strike. Frame 0 = the cut. The timing is **verified** (M2). The Alice weights are a **guess**.

| Frame | Part | Do this |
|---|---|---|
| before 0 | all | Calm face: lids half down, brows level. Only the gaze moves |
| 0 | brows, lids | Swap: `Brow_Angry_L` and `Brow_Angry_R` 1, `Eye_Hostility` 0.9 |
| 0 to 17 | gaze | Settle on the target |
| 0 to 30 | mouth | Shut to wide (`Mouth_Fury01` or `Mouth_A01`, 0 to 1), S curve, fastest at 10 to 15 |
| 32 to 56 | face | Hold 24 frames. The camera pushes in |
| 57 | camera | Cut to the far view |
| 68 | all | Snap to neutral, unseen |

### 5.3 The heavy attack: three small moves of the cues

1. `wide_smile`: from -104 to **-106**, fade 0. That is the cut to the front view.
2. `surprised`: stays at **-30**. It is inside the close-up (-46 to 0), so the viewer sees it happen. Use H01's 8 frames, all parts together. It then has 22 frames before the hit.
3. `half_smile` (-208 to -106) is held for 102 frames. Star Rail holds that long too. Add **one gaze move** of 15 to 45 frames instead of another expression.

**guess**, built from rules 1, 7 and 10.

### 5.4 What the game needs for this

- A face cue needs its own **fade length**, with 0 allowed. Today one number, 0.08 seconds, serves all of them (`face_expressions.tres`). This alone makes rules 1 and 12 possible. H01 asks for the same change.
- After that, a **start delay for each part** (lids, brows, mouth) gives rules 4 to 6. H08's `facetrack.py` already writes such curves.
- The gaze and the eye light need H03's helper.

**Choices and their cost**

| Way | Gives | Costs |
|---|---|---|
| Move cues onto cuts, fade 0 | The largest gain for the work; safe for a small AI model | Only helps where there is a cut |
| Part delays and S curves | Soft changes inside a shot | A change to the face player |
| Keys for every frame, as Arc System Works does | The strongest faces | Hand work for every shot; we have no artist. Not advised |
| Shapes made for one shot, as in the Honkai film | Fixes a bad angle | One new shape per shot (H06). Only for the ultimate |

## 6. What is unknown or disputed

- **Honkai Impact 3rd battle faces:** no timing found, and no full shape count.
- **Genshin Impact battle faces:** no timing found. The Raiden panel may be made only for the video.
- **Welt-type Star Rail heroes:** what their face does in attacks. The body clip leaves it still.
- **Star Rail face sizes:** the sliding of the face bones is missing in our export, so 44° or 42° says "a big move", not how big it looks.
- **Six heroes are a small sample.** Only Welt's stays still. I did not check whether newer heroes get more face work in general. That Welt is still because he is older is a **guess**.
- **Kid Buu:** the exact frames. The trailer player cannot stop on an exact frame. "About 5" may be 4 to 7.
- **Moments 9 and 10** are player recordings at low size. The character name in moment 10 is my reading of her looks.
- **No published study** that times faces frame by frame in these games was found. Web search is switched off for this account, so I went to known pages directly and may have missed one.
- **H01 against this report** on how far apart parts start: see 2.9. It is a difference between everyday changes and one kind of close-up, not a contradiction.
- **The limits 12 %, 22 frames, 0.2 weight and 40 pixels** are my choices from the measured ranges. No maker gives such limits.
- **Could not be opened:** the slides of Arc System Works' CEDEC 2015 talk (CEDiL asks for a sign-in; only the summary was read); YouTube videos; bilibili's search. Sakuga image boards that forbid automatic tools were left alone.

**Self-review.** I checked every frame number in 2.3 for Saber, Mydei and Archer against the script output. I rejected my own first idea, "stagger everything by 10 to 14 frames", because Star Rail's own clips do not do that. My first measuring run counted tiny number noise as face movement and gave 1.4 changes a second. With an exact angle formula it is 0.6, and only that result is used here.

## 7. Sources

All opened 24 December 2026.

**Measured here** (scripts and outputs in [`H02-scripts/`](H02-scripts/))

| Id | What | Files |
|---|---|---|
| M1 | Face bones in 54 Star Rail attack clips, from this repo's `assets/characters/<hero>/<hero>_imported.res` at commit `f97733f` | `starrail_attack_faces.py`, `starrail_attack_faces_out.txt` |
| M2 | Those keys against F02's camera shots, for three ultimates, with drawn faces | `starrail_shots_vs_face.py`, its `_out.txt`, `starrail_face_strip.py`, two pictures |
| M3 | Wuthering Waves face entries, [Arikatsu/WutheringWaves_Data](https://github.com/Arikatsu/WutheringWaves_Data) at `fb2fb23` (game data copied by fans) | `wuwa_face_names.py` |
| M4 | Alice's first ultimate shot, today against new | `face_shot_check.py`, `alice_ultimate_eyes_shot.json`, `face_shot_check_out.txt`, one picture. The drawing code is H09's |

**Footage**

| Id | What | Kind |
|---|---|---|
| V1 | Sparkle: https://www.bilibili.com/video/BV1oZ421C73X at 4:03 | Official |
| V2 | Acheron: https://www.bilibili.com/video/BV1Y1421D7Cx at 5:40 | Official |
| V3 | Dragon Ball FighterZ launch trailer: https://store.steampowered.com/app/678950/ at 10.6 s and 27.9 s | Official |
| V4 | Guilty Gear -Strive- Season 5 trailer: https://store.steampowered.com/app/1384160/ at 27.0 s | Official |
| V5 | Zenless Zone Zero 3.4, all ultimates: https://www.bilibili.com/video/BV1NTkizYEWc at 0:05 | Player recording |
| V6 | Wuthering Waves, all ultimates (24 November 2025): https://www.bilibili.com/video/BV1RZUTBiE6B at 7:54 | Player recording |
| V7 | Raiden Shogun demo: https://www.bilibili.com/video/BV1kb4y1m7e7 at 1:09 | Official |

**Talks and interviews by the makers, read in the original language**

| Id | What |
|---|---|
| T1 | 4Gamer on Guilty Gear Xrd, part 1 (12 July 2014): https://www.4gamer.net/games/216/G021678/20140703095/ and part 2 (26 July 2014): https://www.4gamer.net/games/216/G021678/20140714079/ (Japanese) |
| T2 | Wuthering Waves performance team, text of three official videos (4 June 2026): https://www.taptap.cn/moment/813736610259534358 (Chinese) |
| T3 | Game*Spark, Zenless Zone Zero animation team (11 December 2024): https://www.gamespark.jp/article/2024/12/11/147674.html (Japanese) |
| T4 | CGWORLD, Arc System Works (8 August 2025): https://cgworld.jp/special-feature/202508-asw.html (Japanese) |
| T5 | CGWORLD, the Honkai Impact 3rd film "女王降臨", part 2 (11 September 2018): https://cgworld.jp/feature/201809-cgw241hs-houkai3rd02.html (Japanese) |
| T6 | CEDiL 1384, Arc System Works at CEDEC 2015 (27 August 2015): summary only, slides need a sign-in (Japanese) |

**Code read**

| Id | What |
|---|---|
| C1 | HoyoToon, fan-made copies of these games' shaders, commit `d9e5ca2`: expression maps, blush and shadow strengths, eyes and brows drawn through hair |
| C2 | Hoyo2VRC, fan-made converter, commit `8988b8e`: shape names per game |

**Other reports in this repo, quoted as reported:** [D02](../../animation/results/D02-faces-and-eyes.md), [F02](../../animation/results/F02-cinematic-camera.md), B01 to B05 and B08 in [`docs/research/animation/results/`](../../animation/results/), G02 (frame rate of the Strive trailer), and [H01](H01-living-face-timing.md).
