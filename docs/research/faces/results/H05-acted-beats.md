# H05: Acted beats

Researched and measured on 2026-12-24 against `main` at `8f004d8`. Every outside source in section 7 was opened that day. **Every frame number is at 60 frames a second** (1 frame = 1/60 s). Degrees and weights are for Alice unless a line says otherwise.

**Marks.** **verified** = I read the original page, file or code, or measured it myself (then it says *measured*). **reported** = someone else says so and I did not check it. **guess** = my own judgement: test it. Codes such as [G1] or [R1] are listed in section 7.

**What is not proven:** no beat here has run in Godot, and nobody has judged one in motion. I looked at still pictures from a small renderer that uses the game's real models. **All per-beat frame numbers and weights are my design (guess)**, set inside measured limits and checked in those pictures. Where a number was measured somewhere, the line says so.

## 1. Read this first

1. **The answer:** play each acted moment as a short clip with its own keys, in this order: a small opposite move (2 to 5 frames), then eyes, then brows, then mouth, each up to 6 frames after the last, then a hold of about 30 frames or more in which one small thing keeps changing. Section 8 has 22 ready beats and 3 chains. Pain is the exception: the whole face is there on frame 0.
2. **How sure:** high on what can be seen on Alice, Raiden Shogun and La Signora (measured), on how long Genshin holds a face (4,904 cases measured) and on the order of faces in real scenes. Medium on the exact frames inside a beat: nobody publishes them, so those are mine.
3. **Try first:** build `smug_long`, `oh_long`, `comic_pause_long` and `innocent_smile_short` from `H05-scripts/baked_alice.json` and put them in Alice's heavy attack with the cue lines in section 5. It needs two small changes: one in `tools/anim/face_shapes.gd` and one word list in `tools/anim/check_form.py` (section 2.12).

## 2. Findings

### 2.1 Words used here

| Word | Plain meaning |
|---|---|
| **Beat** | One short acted moment, such as "smug" |
| **Blend shape** | A stored change of the face, such as "mouth open", mixed in from 0 to 1 |
| **Weight** | How much of a shape is mixed in |
| **Key** | "On this frame, this shape has this weight." The game fills in the frames between |
| **Anticipation** | A small move the wrong way just before the real one, so the eye is ready |
| **Hold** | The time the finished face stays |
| **Hold life** | The one small thing that moves during a hold, so it does not look frozen |
| **Crossfade** | A gradual mix from the old face to the new one. Today it is 5 frames |
| **Cue** | A line in a move's timing list that says "on this frame, show this face" |
| **Hit-stop** | A short freeze of the fighters at contact |
| **Datamine** | Game data that fans took out of the released game and published |

### 2.2 No game or developer I could read publishes frame numbers inside a face

I looked in game data, papers and developer articles. What exists is **when** a face changes, **how long** it stays and **what follows it**. How the lids, brows and mouth move inside the change is baked into binary files (Genshin, Star Rail, Wuthering Waves) or not written down. So I measured the outside of the beat from real scenes and designed the inside.

### 2.3 What Genshin's story scenes do (measured)

I read all 22,749 story-talk files of Genshin Impact 7.3 [G1]. They hold 252,428 orders to change a face. **verified** (measured), except where a line says otherwise.

- **Eyes with brows, and the mouth, are two separate orders.** They can change at different times. The names match our shape names (`Angry_01`, `Doya`, `Smile`, `WinkA`).
- **How long a face stays before the next one in the same line:** 10% of holds are under 67 frames, half are under 151 frames, and only 2.6% are under 30 frames. These are talking scenes. Battle is shorter.
- **Median hold by face:**

| Face | Frames | Face | Frames |
|---|---|---|---|
| Eyes shut, neutral | 90 | Surprise | 120 (10% are under 65) |
| Happy | 108 | Angry | 158 |
| Eyes-shut smile | 114 | Sad, sweat | 165 |
| `WinkA`, happy shut eyes | 115 | Neutral | 189 |

- **A slow blink hides the change.** In 82 places the eyes shut for less than 36 frames before the next face. The median is 17 frames; the middle 80% run from 10 to 31.
- **Eyes that are shut by the face do not blink.** Faces with shut eyes carry the no-blink mark in 92 to 100% of uses. Wuthering Waves does the same: automatic blinking is off in 122 of 122 "half-shut smile" faces and 123 of 124 "eyes-shut smile" faces [W1].
- **Eye moves:** 74% of 99,359 gaze orders take 12 frames. 6% take 1 frame. Half of the moves are 3 degrees or less and 90% are 6 degrees or less.
- **Head turns:** 90% take 30 frames.
- **Fear shakes the eyes.** One preset turns them 0.3 degrees in a small square, one step every 3 frames, with the pupil at 0.8 size.

**What usually follows what** (first face held for the median shown):

| Pair | Times seen | First face held |
|---|---|---|
| Closed-mouth smile, then open smile | 406 | 111 frames |
| Shut eyes, then neutral | 370 | 99 |
| Surprise, then neutral | 153 | 122 |
| Surprise, then open smile | 33 | 124 |
| Surprise, then angry | 32 | 139 |
| **Surprise, then eyes-shut smile** ("oh", then innocent) | 26 | 131 (10% under 86) |
| Smile, then surprise | 18 | 164 |

So "oh, then innocent smile" is a real pattern in the genre, and it is held about 2 seconds in talk. Alice's heavy gives the silent "oh" 30 frames before the blast [R1]. That is quicker than nine in ten surprises in talk, which is why the oh must be big and clean.

### 2.4 What people do (measured by others)

- A smile made on purpose takes 0.54 s to form, about 33 frames. A felt smile takes 0.60 s, 36 frames. A brow raise takes 29 frames on purpose and 44 when felt [P1]. **verified**
- **So a real face takes 6 to 9 times as long as today's 5-frame crossfade.** Anime is faster than life on purpose. My beats sit between: the mouth arrives by frame 11 to 18 in most of them, and by 44 to 86 in calm menace.
- **H01 is the report for everyday faces** and uses 16 to 24 frames for each part, with no going past the target. These beats are quicker and go past it on purpose, because they are acted jokes and hits. H01 says the same: use H05 for an acted moment and H01 for everything else.
- When people pose a smile, the **left** corner of the mouth starts faster and wider than the right [P2]. **verified** (abstract, introduction and method read; the numbers were not). `Mouth_Doya02` also rises on Alice's left, so a smug grin that leads on her left fits.
- About 30 frames is the shortest time in which a new expression registers. **reported** (Brian Lemay's timing notes, quoted in this repo's D02)

### 2.5 What can be seen on our three faces (measured)

**Act on the brow that shows.** Alice's fringe hides most of her left brow. Today's `half_smile` and `smug` raise exactly that one. **verified** (measured: share of the changed brow pixels that stay visible past hair and mask)

| Shape | Alice left / right | Raiden left / right | Signora left / right |
|---|---|---|---|
| `Brow_Up` | 12% / 51% | 17% / 64% | 60% / 0% |
| `Brow_Angry` | 24% / 67% | 32% / 85% | 97% / 0% |
| `Brow_Smily` | 17% / 61% | 21% / 70% | 68% / 0% |
| `Brow_Trouble` | 28% / 46% | 22% / 64% | 62% / 0% |

**H09 found a way to win the hidden brow back:** draw the brows see-through over the fringe. If that is built, one-sided beats may use both brows.

La Signora's mask covers her right eye and brow. One-sided beats must be mirrored for her: wink with the **left** eye.

**Mouth weights that read** (Alice, close-up, looked at): **verified** (measured by eye in test pictures)

- Below about 0.35, `A01`, `Smile02` and `Angry03` look like a thin line.
- A clearly open mouth needs `Mouth_A01` or `Mouth_Fury01` at 0.5 or more.
- `Mouth_Doya02` shows teeth from about 0.5.
- A round "oh" needs `Mouth_A01` 1 with `Mouth_Line02` 0.6 (picture: `oh_mouths.jpg`). `Mouth_A01` alone is wider than it is tall. The idea of adding `Mouth_Line02` is from H06.

**Which shut eye is which** (looked at): **verified**

| Shape | Looks like | Use for |
|---|---|---|
| `Eye_WinkA` | closed, curved up like an arch | happy, innocent, wink |
| `Eye_WinkB` | closed, curved down | blink, relief, calm |
| `Eye_WinkC` | closed, flat and tight | pain, effort, the dip before "oh" |

This corrects D02, which guessed that `WinkB` was the happy eye.

**Wide eyes have a limit.** H03 found that a strip of skin opens between lash and eye when `Eye_Ha` goes over 0.35. I drew the same test and saw it too: thin at 0.6, wide at 1.0 and up with `Eye_Tired` below 0 (`H05-scripts/wide_eyes_limit.jpg`). **verified** (measured). At 0.35 alone Alice hardly looked surprised to me. So the beats **pop** to 1.3 for 2 frames, then **settle** at `Eye_Ha` 0.6 with `Eye_Tired` -0.3, and shrink the iris to 0.75. The strip stays, but it is thin.

### 2.6 Strength: close-up against battle camera (measured)

At the battle camera (10.9 m, head in a 48-pixel square), I counted the pixels that change against the neutral face. **verified** (measured in my renderer, without the game's outline and shading)

| Beat | Strength 1.0 | Strength 1.3 | 1.3 plus the head move |
|---|---|---|---|
| smug | 41 | 46 | 863 |
| oh | 65 | 60 | 612 |
| innocent smile | 60 | 60 | 985 |
| pain | 51 | 52 | 912 |
| calm menace | 34 | 42 | 767 |
| comic pause | 54 | 52 | 52 (the head stays still) |

- **Turning the face weights up does almost nothing at battle distance. Moving the head changes about 8 to 25 times as many pixels.**
- At that size these read: oh, innocent smile, effort, pain, any shut eyes, and smug (by its white teeth). These hardly read: pleased, calm menace, determined, comic pause.
- In close-up, seven beats drawn at 0.6, 0.8, 1.0 and 1.3 all still read at 0.6, and none broke at 1.3.

| Camera | Face strength | Head strength | Which version |
|---|---|---|---|
| Battle, face about 32 px | 1.0 | 1.3 to 1.5 | short; only beats that read there |
| `face_front`, 1.65 m back | 1.0 | 1.0 | short or long |
| `face_close`, 0.72 m (H09 advises 0.9 m or more) | 0.8 to 1.0 | 0.7 to 1.0 | long |
| Eyes-only cut-in | 0.6 to 0.8 | 0.5 | long; no big mouth |

This table is a **guess** built on the measurements above.

**How the scale works:** multiply every weight by the strength, except lids that shut fully (a half-shut lid is a different face). Mouth weights stop at 1.0, because the game now cuts them there while she speaks. Other shapes stop at 1.6.

### 2.7 Things in the game that change how beats play (read in the code)

All **verified** by reading `game/battle/face_player.gd` and `tools/anim/face_shapes.gd` at `8f004d8` [R1].

- **A clip with many keys already plays.** The player advances the clip and holds its last pose. Nothing new is needed there.
- **While Alice speaks, her mouth shapes drop to 0.3 of their weight** and the voice opens `Mouth_A01`. So a smile or grin nearly disappears during a voice line. Put the mouth's peak before or after the line. During it, act with eyes, brows and head.
- **While she speaks, mouth weights over 1 are cut to 1.**
- **Asking for the face that is already showing does nothing.** A second hit during `pain_short` will not restart it. Use `pain_long`, or cue another face between.
- **The 5-frame crossfade is laid over the start of every clip.** It is fine for all beats except pain, where it makes the first frames weak. Call `set_expression(id, true)` for pain: that skips the fade.
- **The face does not advance in a hit-stop.** A pain face cued on the frozen frame shows only after the freeze. Cue it 1 frame earlier, or advance the face once by a tiny step when the hit lands.
- **`hurt` is cut after 0.9 s** (54 frames) by `hold_seconds`. `pain_long` needs 1.4.
- **A chance blink must not land on shut or staring eyes.** Add those clips to `eyes_shut`. `add_to_map.py` prints the list.

### 2.8 The beats, short and long

How to read the tables: "3 to 10" means the change starts at frame 3 and is finished at frame 10. Head: **nod** plus is chin down, **turn** plus is to her left, **tilt** plus is towards her left shoulder. Full keys are in section 8. Pictures: `H05-scripts/beats_alice.jpg`, `beats_raiden.jpg`, `beats_signora.jpg`.

Every beat also has an **exit** clip, `<name>_out`: eyes let go first, brows 2 frames later, mouth 4 frames later. "With a blink" means a blink covers it. Do not play the exit when another beat follows; let that beat take over.

#### Smug
| | Short, 60 frames | Long, 132 frames |
|---|---|---|
| Anticipation | 0 to 4: chin dips 1.5 degrees, lids start to narrow | same |
| Change | Lids 3 to 10, right brow 4 to 12, grin 8 to 17 | Lids 3 to 10, right brow 4 to 12, **closed** smirk 8 to 16 |
| Peak | 17: `Mouth_Doya02` 1, `Brow_Up_R` 1.1, `Eye_Jito` 0.68 | 72: grin opens to 1, right brow jumps to 1.25 |
| Hold and its life | 23 to 60: lids narrow a little more at 40 to 48 | 16 to 62 looking aside, blink at 42 as the eyes come back. 80 to 132: lower lid lifts at 106 to 114 |
| Exit | 14 frames, with a blink | same |
| Head and gaze | Nod -4, turn 3, tilt 5. Eyes 3 right and 2 down | Nod -3 to -5, tilt 3 to 7. Eyes 4 left, then back |

#### Pleased
| | Short, 54 frames | Long, 120 frames |
|---|---|---|
| Anticipation | 0 to 5: head goes 1 degree the wrong way | none, it grows slowly |
| Change | Lower lids 2 to 12, brows 4 to 14, mouth 4 to 18 | Lower lids 2 to 14, closed smile 4 to 20 |
| Peak | 18: `Mouth_Smile01` 1, `Eye_Lowereyelid` 1.1, `Brow_Smily` 1.2 | 58: eyes shut in arches, `Mouth_Smile02` 0.75 |
| Hold and its life | 24 to 54: only the head sinks half a degree | 20 to 46 closed smile. 64 to 92 eyes-shut smile. Eyes open again at 92 to 99 |
| Exit | 20 frames, no blink | same |
| Head | Nod 3, tilt 5 | Nod 2, then -3, tilt 3, then 7 |

#### "Oh"
| | Short, 48 frames | Long, 84 frames |
|---|---|---|
| Anticipation | 0 to 5: eyes squeeze to 0.75, brows pinch, mouth goes tiny, chin dips 4 degrees | same |
| Change | Lids and brows 5 to 9, mouth 6 to 11, head back 4 to 10 | same, but the mouth opens only to 0.55 |
| Peak | 9 to 11: `Eye_Ha` 1.3, `Brow_Up` 1.6, `Mouth_A01` 1 with `Mouth_Line02` 0.6 | 9 for the eyes, 56 for the mouth |
| Hold and its life | 16 to 48: `Eye_Ha` 0.6, one eye flick of 1.5 degrees at 28 to 40 | 16 to 84: eyes go 6 degrees to the thing at 34, back at 48. Mouth opens fully at 50 to 56 |
| Exit | 12 frames, with a blink | same |
| Head and iris | Nod -6, settles at -4. Iris shrinks to 0.75 | Then nod -6, tilt -3 |

#### Comic pause
| | Short, 48 frames | Long, 108 frames |
|---|---|---|
| Anticipation | None. The sudden stop is the joke | same |
| Change and peak | 0 to 3: eyes a bit too wide, flat line mouth (`Mouth_Line01` 0.9) | same |
| Hold and its life | 3 to 48: **nothing moves**, then one blink at 30 to 39 | 3 to 82: nothing until 36, blinks at 36 and 52, eyes slide 6 degrees away at 72 |
| Exit | 12 frames, with a blink | From 82 the mouth goes wavy and the brows go up in the middle: she knows |
| Head | Still. Do not add breathing here | Still |

#### Innocent smile
| | Short, 66 frames | Long, 120 frames |
|---|---|---|
| Anticipation | 0 to 4: head nods 2 and tilts 2 the wrong way | same |
| Change | Eyes shut to arches 2 to 7, brows 2 to 10, big smile 5 to 13 | same |
| Peak | 13: `Eye_WinkA` 1, `Mouth_Smile02` 1 | same |
| Hold and its life | 19 to 66: head settles 1 degree | 19 to 62, then she **peeks**: eyes open at 62 to 69 with a closed smile, look away at 86, back at 108 |
| Exit | 14 frames, no blink | same |
| Head | Tilt 9, settles at 8 | Tilt 8, then 4 |

#### Effort
| | Short, 36 frames, contact at 12 | Long, 90 frames, contact at 45 |
|---|---|---|
| Anticipation | 0 to 10: eyes half squeezed, teeth together, chin down 5 | 0 to 42: the same, and it tightens slowly. Chin down 7 |
| Change | 10 to 13: eyes open hard, mouth opens to a shout | 42 to 45 |
| Peak | 13: `Mouth_Fury01` 1, `Brow_Angry` 1.3, `Eye_Hostility` 1 | 45: the same, brows 1.4 |
| Hold and its life | 13 to 24: mouth closes a little | 45 to 66: mouth closes a little, brows ease |
| Exit | 24 to 36 back to clenched teeth, then 12 frames | 66 to 90, then 12 frames |
| Head | 5 down, then 3 back | 7 down, then 5 back |

#### Calm menace
| | Short, 72 frames | Long, 150 frames |
|---|---|---|
| Anticipation | None. Slow is the point | 0 to 28: she **shuts her eyes** |
| Change | Lids 0 to 16, brows 4 to 20 | Eyes open at 28 to 44, already on the target |
| Peak | 44: one corner of the mouth lifts (`Mouth_Doya01` 0.8), 24 frames after the brows | 86: `Mouth_Doya01` 0.85 |
| Hold and its life | 44 to 72: a dead stare, no blink | 86 to 150: head tilts 5 at 86 to 110, lids narrow at 116 to 132 |
| Exit | 28 frames, no blink | same |
| Head and gaze | Chin **down** 6, eyes **up** 3, so she looks at you from under her brows | Chin down 7 |

#### Pain
| | Short, 32 frames, contact at 0 | Long, 84 frames, contact at 0 |
|---|---|---|
| Anticipation | **None.** The blow is the surprise | same |
| Change and peak | 0: everything at once. `Eye_WinkC` 1, `Brow_Trouble` 1.2, `Mouth_Angry03` 1 | 0: the same eyes, but a cry: `Mouth_Fury01` 0.9 |
| Hold and its life | 0 to 10 eyes shut. They open over 10 to 26 **while the mouth stays clenched** until 22 | Cry becomes clenched teeth at 10 to 16. Her **left eye opens first** (26 to 36), the right at 48 to 60 |
| Exit | 22 to 32, then 18 frames with a blink | 48 to 84, then 18 frames with a blink |
| Head | Snaps back 5 and aside, then forward 6 at frame 8 | Back 7, then down 9 at frame 14 |

This follows Star Rail's own hurt clip: lids are squeezed on frame 0 and relax over 32 frames, while brows and mouth hold. **verified** in D02.

#### Relief
| | Short, 72 frames | Long, 132 frames |
|---|---|---|
| Anticipation | 0 to 8: head lifts 3 degrees, a breath in | 0 to 14: frozen, eyes a bit wide, mouth tiny. She waits to be sure |
| Change | Eyes shut 2 to 10, mouth opens for the breath 6 to 16 | Eyes shut 14 to 24, mouth 20 to 30 |
| Peak | 16: `Mouth_A01` 0.55, eyes shut | 30: `Mouth_A01` 0.6 |
| Hold and its life | 16 to 34: head sinks to 7 down as the air goes out. **Mouth closes at 34 to 44, eyes stay shut** | 30 to 60, mouth closes by 72 |
| Exit | Small smile 38 to 52, eyes open 44 to 56, then 24 frames | Smile 70 to 92, eyes open 86 to 100 |
| Head | -3, then 7, then 2 | -4, then 9, then 1 |

The mouth closing while the eyes stay shut is copied from Genshin: Faruzan's "Phew..." closes the mouth 44 frames after it opens and keeps the eyes shut. **verified** (measured)

#### Four extras that anime combat uses often
| Beat | Frames | What happens | Use |
|---|---|---|---|
| **determined** | 60 | Blink 0 to 12 with a nod of 4, eyes open **into** a glare at 6 to 13, small frown 8 to 16 | before a big move |
| **shock_tremble** | 60 | Eyes pop 0 to 4, wavy mouth, eyes shake 0.3 degrees in a square, one step every 3 frames | real fear |
| **wink** | 48 | Right eye shuts 2 to 6, stays to 28, opens by 34; grin 4 to 11; tilt 7 | taunt, win pose |
| **winded** | 96, loops 28 to 92 | Heavy lids 0.7, mouth opens and half closes every 32 frames, head goes with it | low health, after a heavy move |

### 2.9 Chains

**Rule for joining two beats:** the new beat starts from whatever the face shows now. Mix for 4 to 8 frames. Never go back to neutral in between. If the new beat begins with shut or squeezed eyes, those eyes hide the join. **guess**, drawn and looked at in `H05-scripts/chains_alice.jpg`.

| Chain | Beats and start frames | How one flows into the next |
|---|---|---|
| **Smug, oh, pause, innocent smile** (222 frames) | `smug_short` 0, `oh_short` 60, `comic_pause_short` 108, `innocent_smile_short` 156 | The oh's squeeze (60 to 65) wipes the grin off. The pause keeps the wide eyes and only flattens the mouth. The smile shuts the eyes, so the wide look vanishes under the lids |
| **Effort, winded, relief** (226 frames) | `effort_long` 0, `winded` 90, `relief_short` 154 | The shout ends in clenched teeth, which fall open into panting. Relief starts on an open mouth and shuts the eyes |
| **Pain, determined** (144 frames) | `pain_long` 0, `determined` 84 | One eye is already open. A blink covers the change, and the eyes open into the glare |

With today's fixed 5-frame crossfade the chains need no new code. The best mix lengths are 4, 5 and 0 frames for the first chain, 8 and 8 for the second, 6 for the third.

### 2.10 A reference moment for each beat

**How to look them up.** I could not watch video: YouTube asked for a sign-in and bilibili showed a login wall. So the Genshin moments below come from the game's own scene data: quest, dialogue number and seconds after the line starts. **verified** (measured in [G1]). To see one, play the quest or search a video for the quest name and the line. Moments with a video time were watched for H02 in this repo and are **reported** here. I have **no anime episode with a time** that I could check, so I give none.

| Beat | Moment | What the face does |
|---|---|---|
| Smug | Genshin, Dori, "Give Her Surprises", 401660529 | Half-shut eyes at 0 s, surprise at 0.65 s, sharp eyes with the `Doya02` grin at 8.82 s |
| Smug | Genshin, Arataki Itto, "The Unexpected Guest", 10190428 | Sharp eyes and the same grin from 0 to 2.24 s |
| Smug or menace | Star Rail, Sparkle's ultimate, official video BV1oZ421C73X, 4:03 to 4:08 | Four small changes, one after another, in 36 to 48 frames: lids, gaze, mouth corner, eye light |
| Pleased | Genshin, "Calamitous Tread", 40101517, "Ahhhh!! Sooo delicious!!" | Smile at 0 s, eyes shut into the smile at 1.99 s |
| Oh | Genshin, Traveler, "Ritou Escape Plan", 20130235 | Surprise at 0.45 s, eyes shut at 0.84 s, neutral at 1.27 s |
| Oh, then innocent smile | Genshin, Klee, 705500227 | Surprise with an O mouth at 0 s, eyes-shut smile at 3.51 s |
| Oh, then innocent smile | Genshin, Traveler, "Shaped by Fame", 140441120 | Surprise 0 s, smile 1.65 s, eyes-shut smile 3.25 s |
| Comic pause | Genshin, Marionette, "Those We Have Kept", 402461106, "...Huh!?" | Eyes shut at 0 s, doubt at 0.96 s, surprise at 2.23 s |
| Comic pause | Genshin, Paimon, "As the Sun Rises and Sets", 50230610, "..." | Surprise held 3.66 s without a word |
| Effort | Genshin, Monica, "Ice-Frosted Endgame", 140461410, "Hyah!" | Clenched face at 0 s, opens at 0.50 s |
| Effort | Dragon Ball FighterZ, launch trailer on Steam (app 678950), 10.6 to 11.5 s | Vegeta: one face held through the whole power-up, while light and hair move |
| Calm menace | Genshin, Durin, "Revelation Beneath the Stars", 160030211 | Eyes turn 7 degrees at 7.92 s, **then** angry eyes with an open smile at 8.13 s |
| Pain | Genshin, Traveler, "A Forest of Change", 30000311, "Ugh! Uh oh..." | Clenched face at 0 s, eyes shut at 1.14 s |
| Pain | Genshin, Ineffa, "Flamelets", 60041021, "Argh...!" | Eyes shut 3.05 s, sweat face 3.50 s, eyes shut 4.65 s |
| Relief | Genshin, Faruzan, "Give Her Sweetness", 401671245, "Phew..." | Eyes shut and mouth open at 0 s, mouth shut at 0.74 s, eyes stay shut |
| Relief | Genshin, Paimon, 771142610, "Phew... That was close" | Eyes shut at 0.10 s, neutral at 2.02 s |
| Shock tremble | Genshin, Furina, "Apocalypse", 40221572 | Eye tremble starts at 15.15 s |

Two more hints from game data. Genshin's photo mode builds **confidence** from sharp eyes with a smirk or cat mouth, in the same way as the smug beat. Wuthering Waves gives characters a standard face named `WeiXie` (威胁, threat) and one named `Contempt`. **verified** (measured) [G1] [W1]

### 2.11 Shapes that are missing

These would make a beat stronger. None is needed to use section 8. H06 shows how to make shapes with a script, and names ending in (H06) are its names. What each would add is a **guess**.

| Name to use | What it looks like | Beat it helps | Stand-in used now |
|---|---|---|---|
| `Mouth_Corner_L` (H06) | Closed mouth, left corner 4 to 6 mm up and out, right corner still | smug, calm menace | `Mouth_Doya01`, very slight |
| `Eye_Jito_L/R`, `Eye_Lowereyelid_L/R` (H06) | One eye narrows more than the other | smug, wink | both eyes together |
| `Eye_WinkX_L/R` | Hard squeezed eye like ">" and "<" | pain, comic hurt | `Eye_WinkC` |
| `Mouth_Grit01` | Lips shut and pressed, corners pulled wide | effort wind-up | `Mouth_Angry02` |
| `Mouth_Puff01` | Both cheeks full of air | relief, comic pause | none |
| `Eye_Contempt` | Lids at half, straight, inner corners **not** lowered | calm menace, smug | `Eye_Jito` |
| Sweat drop (small picture card at the temple) | Blue drop, slides down 20 mm in 30 frames | comic pause | none |

`Mouth_Wave` and `Mouth_Angry04` exist on Alice but not on Raiden or Signora. The `fallback` line in the JSON swaps in `Mouth_Line01` and `Mouth_Angry01`. **verified** (read from the models)

### 2.12 Building it in the game

1. **Teach the build script one more field.** In `tools/anim/face_shapes.gd`, an expression may carry `tracks` and `length`. **Not run in Godot.** After the line `var times: Array = ...`:

```gdscript
var tracks: Dictionary = spec.get("tracks", {})   # {mesh: {shape: [[seconds, weight], ...]}}
```

Check the names, as the script does for ordinary shapes. Put this beside its own check:

```gdscript
for mesh_name in tracks:
	for shape in tracks[mesh_name]:
		if not shapes.has(mesh_name) or not shapes[mesh_name].has(shape):
			problems.append("%s: '%s' has no shape '%s'" % [id, mesh_name, shape])
```

After the line that sets `anim.length`:

```gdscript
if spec.has("length"):
	anim.length = float(spec["length"])
```

Put this just before the last loop (`for key in (times if ...`), so a shape with its own keys uses them:

```gdscript
var own: Array = tracks.get(mesh_name, {}).get(shape, [])
if not own.is_empty():
	for key in own:
		anim.track_insert_key(t, float(key[0]), float(key[1]))
	continue
# the old loop stays below, unchanged
```

2. **Add the clips to Alice's map:** `python3 add_to_map.py pipeline/alice/face_shapes.json baked_alice.json out.json`. I ran this on her real map: 44 clips added, 22 beats and 22 exits. Check the result, replace the map, and build with `tools/anim/face_shapes.sh alice`.
3. **Add the printed names to `eyes_shut`** in `content/presentation/face_expressions.tres`, and `&"pain_long": 1.4` to `hold_seconds`.
4. **Cue them by name.** `hold()` accepts a clip's own name. `tools/anim/check_form.py` accepts only its own face words, so add the beat names to the `F` list in its `LANE` line, and to the face words in `form-lists.md`. **verified** (read)
5. **Head:** the face player does not move the head. Give the head numbers to the body clip as an extra turn on the head bone. Half the effect of a beat at a distance is the head (section 2.6).
6. **Eyes and iris:** nothing drives the eye bones yet. H03 has a script for that. Until then ignore `gaze` and `pupil`: every beat still reads without them. The baked files do not contain the eye shake.
7. **Outlines:** H06 found that `smoothed_mesh()` in `game/battle/toon_look.gd` drops blend shapes. Do not give a shape face an outline until that is fixed, or no beat will show. **reported** (H06)

**Star Rail characters have face bones, not shapes.** Keep the same frames and order and swap the shape for the nearest bone move. `Eye_WinkB` 1 is the lid fully shut. H04 measured that `Eye_Tired` 0.4 leaves 75% of the pupil showing and `Eye_Jito` 0.5 leaves 77%, so close the bone lid until the same share shows. **reported** (H04). For the mouth, only open and closed matter at battle size. **guess**

## 3. Rules table

| Rule | Numbers | Which moments | How to check it | Source | Mark |
|---|---|---|---|---|---|
| Start the parts one after another: eyes, brows, mouth | Brows 0 to 4 frames after eyes, mouth 0 to 6 after brows. Calm menace: mouth 4 to 12 after the brows finish | all except pain and comic pause. In relief the brows go first | script: first moving keys are not all on one frame | [T1]; order seen in Sparkle's ultimate (H02) | guess on numbers, order reported |
| Move the wrong way first | 2 to 5 frames, 1 to 5 degrees of head, lids 0.15 to 0.75 | smug, oh, innocent smile, effort | eye: step through frames 0 to 5 | classic animation rule; numbers mine | guess |
| Give pain no build-up and no fade | Full pose on frame 0. `set_expression(id, true)` | pain | script: first keys at full weight on frame 0 | D02, [R1] | verified |
| Let the lids go before the mouth | Lids open over 10 to 26, mouth clenched until 22 | pain | script: lid under 0.5 while mouth is over 0.7 | Star Rail hurt clip, D02 | order verified, numbers guess |
| Overshoot, then settle | Peak 5 to 15% above the hold, settle in 5 to 6 frames | smug, pleased, oh, innocent smile | script: hold value is below the peak | [T1] | guess |
| Hold a face long enough to register | 28 frames or more. Shorter on purpose: effort shout 11 to 21, pain 10, wink 17, relief's breath 18 | all | script: `marks.hold` | Lemay via D02; [G1] shows only 2.6% under 30 | reported and verified |
| Never leave everything still | Something changes every 32 frames: 0.04 of a weight, or 0.4 degrees | all except comic pause | `play.py check` | [T1] | guess |
| Make a comic pause truly still | 27 frames in the short one, 33 in the long one, then one blink | comic pause | `play.py check` lists it as on purpose | Alice's heavy form: "the pause is the joke" [R1] | guess |
| Raise the brow that shows | Alice and Raiden: right. Signora: left | smug, wink | eye: the picture changes when only that brow moves | [T2] | verified |
| Mirror one-sided beats for Signora | `faces.json`, `mirror` | smug, wink | eye: her visible eye winks | [T2] | verified |
| Stop mouth weights at 1.0 | 1.0 | all | `play.py check` | [R1] | verified |
| Open the mouth properly or not at all | `A01` or `Fury01` 0.5 or more. Under 0.35 is a line | oh, effort, pain, relief | eye | [T1] | verified |
| Use one big mouth at a time | Two of `A01`, `Fury01`, `Smile02`, `Angry03`, `Doya02` never both over 0.6 | all | `play.py check` | [T1] | guess |
| Use one shut-eye shape at a time | Sum of `WinkA`, `WinkB`, `WinkC` on one eye is 1.05 or less | all | `play.py check` | [T1] | verified in pictures |
| Pop the eyes, then settle | `Eye_Ha` 1.3 for 2 frames, then 0.6 with `Eye_Tired` -0.3 | oh, shock | `play.py check`: over 0.65 for 10 frames at most | [T1], H03 | guess, from my pictures |
| Keep Raiden's `Eye_Tired` at 0 or more | 0. `Eye_Ha` 1.3 at most | oh, pause, shock on Raiden | eye: no grey band over the iris | [T2] | verified |
| Shrink the iris for shock | 0.75 to 0.8 over 3 to 6 frames (H03 saw 8 to 18 in Live2D samples) | oh, pause, shock | eye | Genshin uses 0.8 in 4,567 of 5,643 orders [G1] | size verified, speed guess |
| Turn eyes little and fast | 6 degrees sideways, 5 up, 8 down at most. 2 to 4 frames for a flick, 12 for a calm look, or as slow as the head when they stay on a target | all | `play.py check` | H03; [G1]: 90% are 6 degrees or less | verified |
| Lower the chin and raise the eyes | Chin 6 to 7 down, eyes 3 up | calm menace | eye | [T1] | guess |
| Stop chance blinks on shut or staring eyes | Name in `eyes_shut` | oh, pause, innocent smile, effort, menace, pain, relief, wink | script: names in the list | [G1]: 92 to 100%; [W1] | verified |
| Hide a calm change in a blink | Shut 3, stay 1, open 4 frames; or a slow one of 17 frames | exits, determined | eye | D02; [G1] | verified |
| Put strength into the head at a distance | Head 1.3 to 1.5, face 1.0 | battle camera | script: compare pixels as in `t3.py` | [T1] | measured, factor guess |
| Keep the mouth's peak off a voice line | Peak at least 5 frames before the line, or after it | smug, pleased, innocent smile, oh | script: compare peak with voice cues | [R1] | verified |
| Change face before or after a fast move, not during | Effort is the exception: it opens on contact | all | eye | D02 (Lasseter) | verified there |
| Go straight from beat to beat | Mix 4 to 8 frames, no neutral between | chains | script: no neutral cue between | [T1] | guess |

## 4. Symptoms table

| What looks wrong | Likely cause | Fix |
|---|---|---|
| Face snaps like a slide show | All shapes start and end on the same frames | Use the beat's own tracks. Delay brows by 2 and mouth by 4 frames |
| Face is a mask during the hold | Nothing moves for more than about half a second | Add one small change: lid 0.1, blink, 1.5-degree eye flick, or 1 degree of head |
| "Oh" reads as "bored" | No squeeze before it, or eyes only at 0.35 | Keep frames 0 to 5. Pop `Eye_Ha` to 1.3 at frame 9 |
| Pale strip above wide eyes | `Eye_Ha` stays over 0.65, or `Eye_Tired` is below -0.35 | Settle at 0.6 and -0.3 by frame 16. Shrink the iris instead |
| Smug looks merely friendly | The hidden left brow is raised, or the smile is closed and small | Raise `Brow_Up_R`, use `Mouth_Doya02` at 0.85 or more |
| The joke is lost | The pause has breathing, sway or an early blink | Freeze the face and head for 27 frames, then blink once |
| The smile vanishes when she talks | The speaking layer drops the mouth to 0.3 | Move the voice cue 14 frames later, or act with shut happy eyes and head tilt |
| Hurt feels late or soft | 5-frame crossfade, or cued inside the freeze | `set_expression(id, true)`, one frame before the freeze |
| Second hit shows no new pain | Asking for the current face does nothing | Alternate `pain_short` and `pain_long` |
| Eyes blink through a glare | Clip missing from `eyes_shut` | Add it |
| Star or iris shows through shut lids | `eye_shut_l` or `eye_shut_r` is not 1 | Use the baked file: it sets them when a lid is at 0.95 or more |
| Lids fold into a strange shape | Another eye shape is still on while the lids shut | Fade other eye shapes out as the lids shut. The baked file does this |
| Nothing reads in the battle view | The beat acts with brows and small mouth shapes | Choose oh, innocent smile, effort or pain. Move the head |
| Menace looks angry instead of calm | Brows over 0.6, mouth open, or everything too fast | Brows 0.45, closed mouth, mouth last, no blink |

## 5. Worked example: Alice's heavy attack, "smug, oh, pause, innocent smile"

Frame 0 is the blast. The left column is the frame in the move. These five lines replace the seven `F` lines in `pipeline/alice/forms/Alice_Heavy_TooMuchPowder.form.md`. Both blinks are now inside the pause. The old lines were read at `8f004d8`. The new timing is a **guess** that fits the order in that form: proud, silent "oh", blast, two blinks, big innocent smile.

```text
F | -208>-162 | pleased_short       | prop   | looks down at the dot, then chin follows the bomb
F | -162>-30  | smug_long           | prop   | proud of the giant bomb beside her
F | -30>42    | oh_long             | target | level
F | 42>110    | comic_pause_long    | camera | level
F | 110>192   | innocent_smile_short | camera | tilts 8 degrees to her left
```

| Move frame | Beat frame | What to see |
|---|---|---|
| -208 | pleased 0 | Head goes a hair the wrong way |
| -190 | pleased 18 | Closed smile and lifted lower lids are at their peak |
| -162 | smug 0 | The smile stays; lids start to narrow |
| -146 | smug 16 | Closed smirk, right brow up |
| -120 | smug 42 | Blink; the eyes come back |
| -90 | smug 72 | The grin opens and the brow jumps, 18 frames before the finger pokes the bomb at -72 |
| -48 | smug 114 | Lower lid lifts. Still proud |
| -30 | oh 0 | Squeeze: eyes nearly shut, mouth tiny |
| -21 | oh 9 | Eyes pop, brows high |
| -14 | oh 16 | Settled. She stares |
| 0 to 10 | oh 30 | Blast. The freeze holds the face too |
| 26 | oh 56 | The mouth falls fully open in the blast wind |
| 42 | pause 0 | Mouth goes flat. Nothing moves |
| 78 | pause 36 | First blink, the same frame as today |
| 94 | pause 52 | Second blink, the same frame as today |
| 110 | smile 0 | Head goes 2 degrees the wrong way |
| 117 | smile 7 | Eyes shut in happy arches |
| 123 | smile 13 | Big smile, head tilted 9 |
| 176 | smile 66 | The clip ends and holds its last pose until 192. If the move ever runs to 230, use `innocent_smile_long`: she opens her eyes at 172 for one peek |

**Three things to know:**

- **The hit-stop** freezes the fighter for 10 frames at frame 0, so everything after it is 10 real frames later. The numbers above are on the fighter's own clock.
- **The "...Oh." voice line starts at -30.** While it sounds, the voice drives her mouth. That suits this moment: the eyes and brows do the acting.
- **"Hehe... oops!" starts at 114**, before the smile's peak at 123, so the big smile would be cut to 0.3 while she speaks. Move the line to 128, and the smile is seen first.

**The "oh" as keys** (`oh_short`, weights, from the JSON):

| Shape | 0 | 3 | 5 | 9 | 11 | 16 | 48 |
|---|---|---|---|---|---|---|---|
| `Eye_WinkC` both | 0 | 0.75 | 0.75 | 0 (from 7) | 0 | 0 | 0 |
| `Eye_Ha` | 0 | 0 | 0 | 1.3 | 1.3 | 0.6 | 0.6 |
| `Eye_Tired` | 0 | 0 | 0 | -0.8 | -0.8 | -0.3 | -0.3 |
| `Brow_Up` both | 0 | 0 | 0 | 1.6 | settling | 1.35 (from 14) | 1.35 |
| `Mouth_Line02` | 0 | 1 | 1 | falling | 0.6 | 0.6 | 0.6 |
| `Mouth_A01` | 0 | 0 | 0 (starts at 6) | opening | 1 | 0.95 | 0.95 |

## 6. What is unknown or disputed

- **Nothing was run in Godot.** The build-script change in 2.12 is untested. The beats were checked by script and in still pictures from my renderer, which has no outline or toon shading.
- **No source gives keys inside a face change.** Genshin's faces are named poses in the readable data; the blend is in binary files.
- **Which mark means "blinks".** Genshin's `_B` endings look like "with blinking". That is an inference from which faces carry it.
- **Talk is not battle.** All Genshin hold times come from story scenes. Star Rail's battle data only shows that automatic faces are switched off while a hero attacks.
- **Skin strip or bigger eyes.** H03 says never over `Eye_Ha` 0.35. Today's game uses 1.5. I settled at 0.6 because 0.35 did not read as shock in my pictures. If the strip bothers you in a close-up, use 0.35 with the iris at 0.75. The real cure is to let the eye hole move with the lids.
- **H01 and this report differ on speed.** H01 finds that measured anime samples rarely go past the target. Mine do, by 5 to 15%. If a beat feels rubbery, set the peak equal to the hold value.
- **How much the head may tilt** with Alice's hat and hair was not tested. My largest is 9 degrees; the owner already uses 8.
- **Not found or not reachable:** classic books on the "take" (surprise) timing are not free to read; a CGWORLD article on acting in 3D anime gave no face timing [J1]; YouTube and bilibili would not play; web search was off. I found **no Japanese or Chinese developer text with face frame numbers**. The Chinese-made evidence here is game data, not an interview.
- **Raiden and Signora** were looked at in one frame per beat, not the full motion.

## 7. Sources

All opened on 2026-12-24.

**Game data (fan datamines of the released games)**
- **[G1]** Genshin Impact 7.3.0: https://github.com/DimbreathBot/AnimeGameData at `660786898272e87b5c80560aa4b1e0f6b7cd908c`. Folder `BinOutput/InterAction/QuestDialogue`, 22,749 files, plus the photo-face table.
- **[W1]** Wuthering Waves 4.0.0: https://github.com/Arikatsu/WutheringWaves_Data at `fb2fb23e26d5b6ccbae1c5a871e5262ce4704344`. Folder `BinData/FaceExpressionData`.
- **[S1]** Honkai: Star Rail 4.8.0: https://github.com/DimbreathBot/TurnBasedGameData at `dde48a7383175f4f12782d145f57c3054d3a5c93`. Attack settings: automatic face off on entering an attack state, on again when leaving.

**Studies**
- **[P1]** Schmidt, Bhattacharya and Denlinger 2009, smiles and brow raises made on purpose and felt: https://pmc.ncbi.nlm.nih.gov/articles/PMC2843933/
- **[P2]** Straulino and others 2023, posed smiles start on the left: https://pmc.ncbi.nlm.nih.gov/articles/PMC10525663/ (read in part: abstract, introduction, method)

**Developer article**
- **[J1]** CGWORLD, 2026-12-24, MAPPA's Dorohedoro season 2, acting and action (Japanese): https://cgworld.jp/article/202612-dorohedoro-4.html . Read whole. It is about walks and kicks and has no face timing.

**This repo**
- **[R1]** `game/battle/face_player.gd`, `tools/anim/face_shapes.gd`, `content/presentation/face_expressions.tres`, `pipeline/alice/face_shapes.json`, `pipeline/alice/forms/Alice_Heavy_TooMuchPowder.form.md`, all at `8f004d8`.
- **D02**: `docs/research/animation/results/D02-faces-and-eyes.md`.
- **H01, H02 (draft), H03, H04, H06, H09**: the other answers of this round, in this folder when they land. The video times in 2.10 come from H02's draft.

**My measurements**, scripts in `H05-scripts/`
- **[T1]** Pictures and pixel counts on Alice: `facelab.py`, `strips.py`, `t2.py`, `t3.py`.
- **[T2]** Raiden and Signora, and brow visibility: `t4.py`, `m10_brow.py`.

| File in `H05-scripts/` | What it is |
|---|---|
| `beats.json` | The same data as section 8 |
| `baked_alice.json`, `baked_raiden_shogun.json`, `baked_lasignora.json` | Ready keys in seconds, all rules worked in. **Load these** |
| `play.py` | Plays and checks: `python3 play.py check beats.json shapes_alice.json` |
| `bake.py`, `faces.json` | Makes the baked files; holds each face's limits |
| `add_to_map.py` | Adds the baked clips to a character's `face_shapes.json` |
| `beats_src.py` | Edit this to change a beat, then run it: `python3 beats_src.py beats.json` |

Result of the check on all three faces: `OK: 22 beats, 3 chains`. The baked keys differ from the smooth originals by 0.0102 at most on Alice. **verified** (measured)

## 8. The JSON for every beat

**What I changed from the suggested shape, and why**

| Change | Why |
|---|---|
| `marks` (change, peak, hold) | A script can place voice lines and check holds without guessing |
| `gaze`, `pupil`, `gaze_shake` | Eyes move apart from the head |
| `auto_blink` | Says whether a chance blink is allowed |
| `out` | How the beat lets go, so it never just stops |
| `fallback` | Two mouth shapes are missing on Raiden and Signora |
| No `eye_shut_l/r` keys | They follow the lids: 1 when a lid is at 0.95 or more. Keying them by hand invites mistakes |
| Frames, with smooth curves | Easier to write. `bake.py` turns them into seconds with straight lines, which is what Godot plays |

**How to read a line:** `"Eye_Jito": [[0,0],[3,0.15],[10,0.68]]` means weight 0 on frame 0, 0.15 on frame 3, 0.68 on frame 10. Between keys the change starts and ends softly. After the last key the value stays. `head` is `[frame, nod, turn, tilt]`. `gaze` is `[frame, to her left, up]`. All in degrees. `out` is the exit length in frames.

```json
{
 "about": "H05 acted beats. 60 frames a second.",
 "easing": "smooth (slow in, slow out) between keys",
 "fallback": {"Mouth_Wave": "Mouth_Line01", "Mouth_Angry04": "Mouth_Angry01"},
 "beats": [
  {"name": "smug_short", "length": 60, "strength": 1, "use": "before a trick lands; a taunt",
   "tracks": {
    "Eye_Jito": [[0,0],[3,0.15],[10,0.68],[16,0.6],[40,0.6],[48,0.72],[60,0.7]], "Eye_Lowereyelid": [[6,0],[14,0.35],[40,0.35],[48,0.55],[60,0.55]],
    "Brow_Up_R": [[4,0],[12,1.1],[18,0.95],[60,0.95]], "Brow_Angry_L": [[4,0],[12,0.5],[60,0.5]], "Mouth_Doya02": [[8,0],[17,1],[23,0.88],[60,0.88]]},
   "marks": {"change": 2, "peak": 17, "hold": [23,60], "exit": 60}, "blink_at": [], "auto_blink": true, "head": [[0,0,0,0],[4,1.5,0,0],[16,-4,3,5],[60,-3.5,3,5]], "gaze": [[0,0,0],[2,0,0],[6,-3,-2],[60,-3,-2]], "out": {"frames": 14, "blink": true}},
  {"name": "smug_long", "length": 132, "strength": 1, "use": "close-up: closed smile, eyes come back, then the grin opens",
   "tracks": {
    "Eye_Jito": [[0,0],[3,0.15],[10,0.68],[16,0.55],[66,0.55],[74,0.72],[132,0.68]],
    "Eye_Lowereyelid": [[6,0],[14,0.35],[66,0.35],[74,0.55],[106,0.5],[114,0.75],[132,0.7]],
    "Brow_Up_R": [[4,0],[12,1.1],[18,0.9],[64,0.9],[72,1.25],[80,1.1],[132,1.05]], "Brow_Angry_L": [[4,0],[12,0.5],[132,0.5]],
    "Mouth_Doya01": [[8,0],[16,0.9],[62,0.9],[70,0],[132,0]], "Mouth_Doya02": [[62,0],[72,1],[80,0.9],[132,0.88]]},
   "marks": {"change": 2, "peak": 16, "hold": [80,132], "exit": 132}, "blink_at": [42], "auto_blink": true, "head": [[0,0,0,0],[4,1.5,0,0],[16,-3,3,3],[62,-2.5,3,3],[78,-5,4,7],[132,-4.5,4,7]], "gaze": [[0,0,0],[2,0,0],[6,4,0],[40,4,0],[44,-3,-2],[132,-3,-2]], "out": {"frames": 14, "blink": true}},
  {"name": "pleased_short", "length": 54, "strength": 1, "use": "a small win, a plan going well",
   "tracks": {
    "Eye_Wail": [[2,0],[12,0.5],[54,0.45]], "Eye_Lowereyelid": [[2,0],[12,1.1],[18,1],[54,1]], "Brow_Smily_L": [[4,0],[14,1.2],[20,1],[54,1]],
    "Brow_Smily_R": [[4,0],[14,1.2],[20,1],[54,1]], "Mouth_Smile01": [[4,0],[18,1],[24,0.9],[54,0.9]]},
   "marks": {"change": 2, "peak": 18, "hold": [24,54], "exit": 54}, "blink_at": [], "auto_blink": true, "head": [[0,0,0,0],[5,-1,0,-1],[20,3,0,5],[54,2.5,0,5]], "gaze": [[0,0,0]], "out": {"frames": 20, "blink": false}},
  {"name": "pleased_long", "length": 120, "strength": 1, "use": "smile, then eyes-shut smile, then eyes open again",
   "tracks": {
    "Eye_Lowereyelid": [[2,0],[14,0.8],[48,0.8],[56,0],[92,0],[100,0.7],[120,0.7]], "Eye_Wail": [[2,0],[14,0.3],[48,0.3],[54,0],[120,0]],
    "Eye_WinkA_L": [[48,0],[53,1],[92,1],[99,0]], "Eye_WinkA_R": [[48,0],[53,1],[92,1],[99,0]], "Brow_Smily_L": [[4,0],[14,0.7],[48,0.7],[56,1],[120,0.8]],
    "Brow_Smily_R": [[4,0],[14,0.7],[48,0.7],[56,1],[120,0.8]], "Mouth_Smile01": [[4,0],[20,1],[46,0.95],[56,0],[100,0],[110,0.6],[120,0.6]],
    "Mouth_Smile02": [[46,0],[58,0.75],[64,0.65],[98,0.6],[108,0]]},
   "marks": {"change": 2, "peak": 58, "hold": [64,92], "exit": 120}, "blink_at": [], "auto_blink": false, "head": [[0,0,0,0],[20,2,0,3],[46,2,0,3],[60,-3,0,7],[98,-2,0,6],[120,0,0,3]], "gaze": [[0,0,0]], "out": {"frames": 20, "blink": false}},
  {"name": "oh_short", "length": 48, "strength": 1, "use": "the thing goes wrong",
   "tracks": {
    "Eye_WinkC_L": [[0,0],[3,0.75],[5,0.75],[7,0]], "Eye_WinkC_R": [[0,0],[3,0.75],[5,0.75],[7,0]], "Eye_Ha": [[5,0],[9,1.3],[11,1.3],[16,0.6],[48,0.6]],
    "Eye_Tired": [[5,0],[9,-0.8],[11,-0.8],[16,-0.3],[48,-0.3]], "Brow_Trouble_L": [[0,0],[3,0.4],[5,0.4],[7,0]],
    "Brow_Trouble_R": [[0,0],[3,0.4],[5,0.4],[7,0]], "Brow_Up_L": [[5,0],[9,1.6],[14,1.35],[48,1.35]], "Brow_Up_R": [[5,0],[9,1.6],[14,1.35],[48,1.35]],
    "Mouth_Line02": [[0,0],[3,1],[5,1],[11,0.6],[48,0.6]], "Mouth_A01": [[6,0],[11,1],[16,0.95],[48,0.95]]},
   "marks": {"change": 5, "peak": 9, "hold": [16,48], "exit": 48}, "blink_at": [], "auto_blink": false, "head": [[0,0,0,0],[4,4,0,0],[10,-6,0,0],[16,-4,0,0],[48,-4,0,0]], "gaze": [[0,0,0],[4,0,-2],[6,0,0],[28,0,0],[30,1.5,0],[38,1.5,0],[40,0,0]], "pupil": [[5,1],[11,0.75],[48,0.75]], "out": {"frames": 12, "blink": true}},
  {"name": "oh_long", "length": 84, "strength": 1, "use": "close-up: looks at the thing, looks back, mouth opens more",
   "tracks": {
    "Eye_WinkC_L": [[0,0],[3,0.75],[5,0.75],[7,0]], "Eye_WinkC_R": [[0,0],[3,0.75],[5,0.75],[7,0]], "Eye_Ha": [[5,0],[9,1.3],[11,1.3],[16,0.6],[84,0.6]],
    "Eye_Tired": [[5,0],[9,-0.8],[11,-0.8],[16,-0.3],[84,-0.3]], "Brow_Trouble_L": [[0,0],[3,0.4],[5,0.4],[7,0]],
    "Brow_Trouble_R": [[0,0],[3,0.4],[5,0.4],[7,0]], "Brow_Up_L": [[5,0],[9,1.6],[14,1.35],[84,1.35]], "Brow_Up_R": [[5,0],[9,1.6],[14,1.35],[84,1.35]],
    "Mouth_Line02": [[0,0],[3,1],[5,1],[11,0.6],[84,0.6]], "Mouth_A01": [[6,0],[11,0.55],[16,0.45],[50,0.45],[56,1],[62,0.95],[84,0.95]]},
   "marks": {"change": 5, "peak": 9, "hold": [16,84], "exit": 84}, "blink_at": [], "auto_blink": false, "head": [[0,0,0,0],[4,4,0,0],[10,-6,0,0],[16,-4,0,0],[50,-4,0,0],[58,-6,0,-3],[84,-5.5,0,-3]], "gaze": [[0,0,0],[4,0,-2],[6,0,0],[34,0,0],[36,6,-2],[48,6,-2],[50,0,0]], "pupil": [[5,1],[11,0.75],[84,0.75]], "out": {"frames": 12, "blink": true}},
  {"name": "comic_pause_short", "length": 48, "strength": 1, "use": "nothing moves; the blink is the joke",
   "tracks": {
    "Eye_Ha": [[0,0],[3,0.6],[48,0.6]], "Eye_Tired": [[0,0],[3,-0.3],[48,-0.3]], "Eye_WinkB_L": [[30,0],[33,1],[35,1],[39,0]],
    "Eye_WinkB_R": [[30,0],[33,1],[35,1],[39,0]], "Brow_Up_L": [[0,0],[3,0.7],[48,0.7]], "Brow_Up_R": [[0,0],[3,0.7],[48,0.7]],
    "Mouth_Line01": [[0,0],[3,0.9],[48,0.9]]},
   "marks": {"change": 0, "peak": 3, "hold": [3,48], "exit": 48}, "blink_at": [], "auto_blink": false, "head": [[0,0,0,0]], "gaze": [[0,0,0]], "pupil": [[0,1],[3,0.8],[48,0.8]], "out": {"frames": 12, "blink": true}, "still_on_purpose": true},
  {"name": "comic_pause_long", "length": 108, "strength": 1, "use": "two blinks, eyes slide away, mouth goes wavy",
   "tracks": {
    "Eye_Ha": [[0,0],[3,0.6],[84,0.6],[92,0]], "Eye_Tired": [[0,0],[3,-0.3],[84,-0.3],[92,0]], "Eye_Jito": [[84,0],[92,0.5],[108,0.5]],
    "Eye_WinkB_L": [[36,0],[39,1],[41,1],[45,0],[52,0],[55,1],[57,1],[61,0]], "Eye_WinkB_R": [[36,0],[39,1],[41,1],[45,0],[52,0],[55,1],[57,1],[61,0]],
    "Brow_Up_L": [[0,0],[3,0.7],[84,0.7],[92,0.2],[108,0.2]], "Brow_Up_R": [[0,0],[3,0.7],[84,0.7],[92,0.2],[108,0.2]],
    "Brow_Trouble_L": [[84,0],[92,0.7],[108,0.7]], "Brow_Trouble_R": [[84,0],[92,0.7],[108,0.7]], "Mouth_Line01": [[0,0],[3,0.9],[82,0.9],[88,0]],
    "Mouth_Wave": [[82,0],[88,1],[108,1]]},
   "marks": {"change": 0, "peak": 3, "hold": [3,82], "exit": 108}, "blink_at": [], "auto_blink": false, "head": [[0,0,0,0]], "gaze": [[0,0,0],[72,0,0],[74,6,0],[108,6,0]], "pupil": [[0,1],[3,0.8],[84,0.8],[92,1]], "out": {"frames": 12, "blink": true}, "still_on_purpose": true},
  {"name": "innocent_smile_short", "length": 66, "strength": 1, "use": "pay-off after a disaster",
   "tracks": {
    "Eye_WinkA_L": [[2,0],[7,1],[66,1]], "Eye_WinkA_R": [[2,0],[7,1],[66,1]], "Brow_Smily_L": [[2,0],[10,1],[66,1]], "Brow_Smily_R": [[2,0],[10,1],[66,1]],
    "Brow_Up_L": [[2,0],[10,0.6],[66,0.5]], "Brow_Up_R": [[2,0],[10,0.6],[66,0.5]], "Mouth_Smile02": [[5,0],[13,1],[19,0.9],[66,0.9]]},
   "marks": {"change": 2, "peak": 13, "hold": [19,66], "exit": 66}, "blink_at": [], "auto_blink": false, "head": [[0,0,0,0],[4,2,0,-2],[16,-2,0,9],[22,-1,0,8],[66,-1,0,8]], "gaze": [[0,0,0]], "out": {"frames": 14, "blink": false}},
  {"name": "innocent_smile_long", "length": 120, "strength": 1, "use": "smile held, one peek, glances away, back",
   "tracks": {
    "Eye_WinkA_L": [[2,0],[7,1],[62,1],[69,0]], "Eye_WinkA_R": [[2,0],[7,1],[62,1],[69,0]], "Eye_WDown": [[62,0],[72,0.6],[120,0.6]],
    "Eye_Lowereyelid": [[62,0],[72,0.5],[120,0.5]], "Brow_Smily_L": [[2,0],[10,1],[120,0.9]], "Brow_Smily_R": [[2,0],[10,1],[120,0.9]],
    "Brow_Up_L": [[2,0],[10,0.6],[62,0.5],[70,0.9],[120,0.8]], "Brow_Up_R": [[2,0],[10,0.6],[62,0.5],[70,0.9],[120,0.8]],
    "Mouth_Smile02": [[5,0],[13,1],[19,0.9],[60,0.9],[72,0]], "Mouth_Smile01": [[60,0],[72,1],[120,0.95]]},
   "marks": {"change": 2, "peak": 13, "hold": [19,62], "exit": 120}, "blink_at": [], "auto_blink": false, "head": [[0,0,0,0],[4,2,0,-2],[16,-2,0,9],[22,-1,0,8],[60,-1,0,8],[74,1,0,4],[120,1,0,4]], "gaze": [[0,0,0],[86,0,0],[88,6,1],[108,6,1],[110,0,0]], "out": {"frames": 14, "blink": false}},
  {"name": "effort_short", "length": 36, "strength": 1, "use": "light or normal hit; frame 12 = contact",
   "tracks": {
    "Eye_WinkC_L": [[0,0],[4,0.45],[10,0.45],[12,0]], "Eye_WinkC_R": [[0,0],[4,0.45],[10,0.45],[12,0]], "Eye_Hostility": [[8,0],[12,1],[36,0.7]],
    "Brow_Angry_L": [[0,0],[4,1],[12,1.3],[36,0.8]], "Brow_Angry_R": [[0,0],[4,1],[12,1.3],[36,0.8]],
    "Mouth_Angry02": [[0,0],[4,0.9],[10,0.9],[12,0],[26,0],[32,0.6],[36,0.6]], "Mouth_Fury01": [[10,0],[13,1],[18,0.85],[24,0.8],[31,0]]},
   "marks": {"change": 10, "peak": 13, "hold": [13,24], "exit": 36}, "blink_at": [], "auto_blink": false, "head": [[0,0,0,0],[8,5,0,0],[14,-3,0,0],[36,0,0,0]], "gaze": [[0,0,0]], "out": {"frames": 12, "blink": false}},
  {"name": "effort_long", "length": 90, "strength": 1, "use": "heavy wind-up; frame 45 = contact",
   "tracks": {
    "Eye_WinkC_L": [[0,0],[8,0.45],[40,0.5],[44,0]], "Eye_WinkC_R": [[0,0],[8,0.45],[40,0.5],[44,0]], "Eye_Hostility": [[40,0],[44,1],[74,0.9],[90,0.4]],
    "Brow_Angry_L": [[0,0],[8,0.9],[40,1.2],[44,1.4],[74,1.1],[90,0.4]], "Brow_Angry_R": [[0,0],[8,0.9],[40,1.2],[44,1.4],[74,1.1],[90,0.4]],
    "Mouth_Angry02": [[0,0],[8,0.8],[42,1],[44,0],[70,0],[78,0.6],[90,0.3]], "Mouth_Fury01": [[42,0],[45,1],[52,0.95],[66,0.85],[76,0]]},
   "marks": {"change": 42, "peak": 45, "hold": [45,66], "exit": 90}, "blink_at": [], "auto_blink": false, "head": [[0,0,0,0],[20,6,0,0],[40,7,0,0],[47,-5,0,0],[66,-3,0,0],[90,0,0,0]], "gaze": [[0,0,0]], "out": {"frames": 12, "blink": false}},
  {"name": "calm_menace_short", "length": 72, "strength": 1, "use": "eyes stay on the target while the chin drops",
   "tracks": {
    "Eye_Jito": [[0,0],[16,0.55],[72,0.55]], "Eye_Hostility": [[0,0],[16,0.35],[72,0.35]], "Brow_Angry_L": [[4,0],[20,0.45],[72,0.45]],
    "Brow_Angry_R": [[4,0],[20,0.45],[72,0.45]], "Mouth_Doya01": [[24,0],[44,0.8],[72,0.8]]},
   "marks": {"change": 0, "peak": 44, "hold": [44,72], "exit": 72}, "blink_at": [], "auto_blink": false, "head": [[0,0,0,0],[30,6,0,0],[72,6,0,0]], "gaze": [[0,0,0],[8,0,0],[30,0,3],[72,0,3]], "out": {"frames": 28, "blink": false}},
  {"name": "calm_menace_long", "length": 150, "strength": 1, "use": "shuts the eyes, opens them already on the target, then smiles",
   "tracks": {
    "Eye_Jito": [[36,0],[52,0.5],[116,0.5],[132,0.7],[150,0.7]], "Eye_Hostility": [[36,0],[52,0.35],[150,0.45]], "Eye_WinkB_L": [[0,0],[10,1],[28,1],[44,0]],
    "Eye_WinkB_R": [[0,0],[10,1],[28,1],[44,0]], "Brow_Angry_L": [[30,0],[50,0.45],[150,0.5]], "Brow_Angry_R": [[30,0],[50,0.45],[150,0.5]],
    "Mouth_Doya01": [[62,0],[86,0.85],[150,0.85]]},
   "marks": {"change": 0, "peak": 86, "hold": [86,150], "exit": 150}, "blink_at": [], "auto_blink": false, "head": [[0,0,0,0],[24,5,0,0],[60,7,0,0],[86,7,0,0],[110,6,0,5],[150,6,0,5]], "gaze": [[0,0,0],[28,0,0],[30,0,3],[150,0,3]], "out": {"frames": 28, "blink": false}},
  {"name": "pain_short", "length": 32, "strength": 1, "use": "an ordinary hit; frame 0 = contact, the pose is there at once",
   "tracks": {
    "Eye_WinkC_L": [[0,1],[10,1],[26,0.3],[32,0.2]], "Eye_WinkC_R": [[0,1],[10,1],[26,0.3],[32,0.2]], "Brow_Trouble_L": [[0,1.2],[22,1],[32,0.6]],
    "Brow_Trouble_R": [[0,1.2],[22,1],[32,0.6]], "Mouth_Angry03": [[0,1],[22,0.85],[32,0.3]]},
   "marks": {"change": 0, "peak": 0, "hold": [0,10], "exit": 32}, "blink_at": [], "auto_blink": false, "head": [[0,0,0,0],[2,-5,4,3],[8,6,3,4],[32,2,0,0]], "gaze": [[0,0,0]], "out": {"frames": 18, "blink": true}, "all_at_once": true},
  {"name": "pain_long", "length": 84, "strength": 1, "use": "big hit: cry, clench, one eye opens before the other",
   "tracks": {
    "Eye_WinkC_L": [[0,1],[26,1],[36,0.4],[60,0.35],[84,0.15]], "Eye_WinkC_R": [[0,1],[48,1],[60,0.35],[84,0.15]],
    "Brow_Trouble_L": [[0,1.3],[48,1.1],[84,0.7]], "Brow_Trouble_R": [[0,1.3],[48,1.1],[84,0.7]], "Mouth_Fury01": [[0,0.9],[10,0.7],[16,0]],
    "Mouth_Angry03": [[10,0],[16,0.95],[48,0.8],[84,0.3]]},
   "marks": {"change": 0, "peak": 0, "hold": [16,48], "exit": 84}, "blink_at": [], "auto_blink": false, "head": [[0,0,0,0],[2,-7,5,4],[14,9,3,6],[48,8,2,5],[84,3,0,1]], "gaze": [[0,0,0]], "out": {"frames": 18, "blink": true}, "all_at_once": true},
  {"name": "relief_short", "length": 72, "strength": 1, "use": "it is over: breath out, then a small smile",
   "tracks": {
    "Eye_WinkB_L": [[2,0],[10,1],[44,1],[56,0]], "Eye_WinkB_R": [[2,0],[10,1],[44,1],[56,0]], "Eye_Wail": [[44,0],[56,0.5],[72,0.5]],
    "Eye_Lowereyelid": [[44,0],[56,0.7],[72,0.7]], "Brow_Trouble_L": [[0,0],[8,0.8],[30,0.6],[56,0.2],[72,0.2]],
    "Brow_Trouble_R": [[0,0],[8,0.8],[30,0.6],[56,0.2],[72,0.2]], "Brow_Smily_L": [[30,0],[50,0.6],[72,0.6]], "Brow_Smily_R": [[30,0],[50,0.6],[72,0.6]],
    "Mouth_A01": [[6,0],[16,0.55],[34,0.42],[44,0]], "Mouth_Smile01": [[38,0],[52,1],[72,1]]},
   "marks": {"change": 2, "peak": 16, "hold": [16,34], "exit": 72}, "blink_at": [], "auto_blink": false, "head": [[0,0,0,0],[8,-3,0,0],[36,7,0,2],[58,2,0,3],[72,2,0,3]], "gaze": [[0,0,0]], "out": {"frames": 24, "blink": false}},
  {"name": "relief_long", "length": 132, "strength": 1, "use": "waits to be sure, long breath out, opens the eyes",
   "tracks": {
    "Eye_Ha": [[0,0.5],[14,0.5],[22,0]], "Eye_WinkB_L": [[14,0],[24,1],[86,1],[100,0]], "Eye_WinkB_R": [[14,0],[24,1],[86,1],[100,0]],
    "Eye_Wail": [[86,0],[100,0.5],[132,0.5]], "Eye_Lowereyelid": [[86,0],[100,0.7],[132,0.7]],
    "Brow_Trouble_L": [[0,0.6],[14,0.6],[24,1],[60,0.6],[100,0.2],[132,0.2]], "Brow_Trouble_R": [[0,0.6],[14,0.6],[24,1],[60,0.6],[100,0.2],[132,0.2]],
    "Brow_Smily_L": [[60,0],[90,0.7],[132,0.7]], "Brow_Smily_R": [[60,0],[90,0.7],[132,0.7]], "Mouth_Line02": [[0,0.8],[14,0.8],[20,0]],
    "Mouth_A01": [[20,0],[30,0.6],[60,0.42],[72,0]], "Mouth_Smile01": [[70,0],[92,0.9],[132,0.85]]},
   "marks": {"change": 14, "peak": 30, "hold": [30,60], "exit": 132}, "blink_at": [], "auto_blink": false, "head": [[0,0,0,0],[20,-4,0,0],[62,9,0,2],[92,2,0,4],[132,1,0,4]], "gaze": [[0,0,0]], "out": {"frames": 24, "blink": false}},
  {"name": "determined", "length": 60, "strength": 1, "use": "before a big move: blink, then a hard look",
   "tracks": {
    "Eye_WinkB_L": [[0,0],[4,1],[6,1],[12,0]], "Eye_WinkB_R": [[0,0],[4,1],[6,1],[12,0]], "Eye_Hostility": [[6,0],[13,0.8],[60,0.7]],
    "Brow_Angry_L": [[6,0],[13,0.9],[60,0.8]], "Brow_Angry_R": [[6,0],[13,0.9],[60,0.8]], "Mouth_Angry04": [[8,0],[16,0.8],[60,0.7]]},
   "marks": {"change": 6, "peak": 13, "hold": [16,60], "exit": 60}, "blink_at": [], "auto_blink": true, "head": [[0,0,0,0],[5,4,0,0],[14,1,0,0],[60,1,0,0]], "gaze": [[0,0,0]], "out": {"frames": 14, "blink": true}},
  {"name": "shock_tremble", "length": 60, "strength": 1, "use": "real fear; the eyes shake",
   "tracks": {
    "Eye_Ha": [[0,0],[4,1.3],[6,1.3],[11,0.6],[60,0.6]], "Eye_Tired": [[0,0],[4,-0.8],[6,-0.8],[11,-0.3],[60,-0.3]],
    "Brow_Trouble_L": [[0,0],[5,1.2],[60,1.2]], "Brow_Trouble_R": [[0,0],[5,1.2],[60,1.2]], "Mouth_A01": [[2,0],[7,0.4],[60,0.35]],
    "Mouth_Wave": [[2,0],[7,0.6],[60,0.6]]},
   "marks": {"change": 0, "peak": 4, "hold": [7,60], "exit": 60}, "blink_at": [], "auto_blink": false, "head": [[0,0,0,0],[5,-4,0,0],[60,-4,0,0]], "gaze": [[0,0,0]], "gaze_shake": {"start": 8, "end": 60, "every": 3, "step": 1, "size": 0.3, "pattern": "square"}, "pupil": [[0,1],[5,0.8],[60,0.8]], "out": {"frames": 14, "blink": true}},
  {"name": "wink", "length": 48, "strength": 1, "use": "taunt or win pose",
   "tracks": {
    "Eye_WinkA_R": [[2,0],[6,1],[28,1],[34,0]], "Eye_Lowereyelid": [[2,0],[8,0.6],[48,0.4]], "Brow_Smily_L": [[2,0],[8,0.8],[48,0.6]],
    "Brow_Smily_R": [[2,0],[8,0.8],[48,0.6]], "Mouth_Doya02": [[4,0],[11,0.95],[16,0.85],[48,0.8]]},
   "marks": {"change": 2, "peak": 11, "hold": [11,28], "exit": 48}, "blink_at": [], "auto_blink": false, "head": [[0,0,0,0],[3,0,0,-2],[10,-2,0,7],[48,-1,0,5]], "gaze": [[0,0,0]], "out": {"frames": 12, "blink": false}},
  {"name": "winded", "length": 96, "strength": 1, "use": "low health; loops from 28 to 92",
   "tracks": {
    "Eye_Tired": [[0,0],[12,0.7],[96,0.6]], "Brow_Trouble_L": [[0,0],[12,0.8],[96,0.7]], "Brow_Trouble_R": [[0,0],[12,0.8],[96,0.7]],
    "Mouth_A01": [[4,0],[12,0.6],[28,0.35],[42,0.6],[60,0.35],[74,0.6],[92,0.35],[96,0.35]]},
   "marks": {"change": 0, "peak": 12, "hold": [12,96], "exit": 96}, "blink_at": [], "auto_blink": true, "head": [[0,0,0,0],[12,2,0,0],[28,5,0,0],[42,2,0,0],[60,5,0,0],[74,2,0,0],[92,5,0,0],[96,5,0,0]], "gaze": [[0,0,0]], "loop": [28,92], "out": {"frames": 16, "blink": true}}
 ],
 "chains": {
  "smug_oh_innocent": {"about": "The Alice joke: sure of herself, it goes wrong, she grins it off.", "parts": [["smug_short",0],["oh_short",60],["comic_pause_short",108],["innocent_smile_short",156]], "blend": [0,4,5,0]},
  "effort_winded_relief": {"about": "A heavy swing, the cost, then it worked.", "parts": [["effort_long",0],["winded",90,64],["relief_short",154]], "blend": [0,8,8]},
  "pain_determined": {"about": "Hit hard, then a hard look back.", "parts": [["pain_long",0],["determined",84]], "blend": [0,6]}
 }
}
```
