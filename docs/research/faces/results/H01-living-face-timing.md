# H01: How a living face moves

> Answer to [`../H01-living-face-timing.md`](../H01-living-face-timing.md). All frames are at **60 a second**. Every source was opened or measured on **24 December 2026**, unless a line says otherwise. Marks: **verified** = the original was read or the thing was measured here; **reported** = someone else says so, or only the summary (abstract) of a paper was read; **guess** = our choice, no source gives the number.

## 1. Read this first

1. **The answer:** give each part of the face its own slow-fast-slow move of **16 to 24 frames**, start them **0 to 3 frames apart** (lids, then brows, then mouth), let the change fade out over about **28 frames**, and keep a hold alive with the **head, one blink and a 5 % swell of the smile**, not with a frozen mix. Surprise is the quick one (**8 frames, all parts together**). Hurt is the instant one (**frame 0**). Today every change takes 5 frames in a straight line, three to five times faster than the usual hand-made change measured here. **All of this pays off in close-ups.** On the fixed battle camera only the length of a change, big mouth and eye shapes, and the head can be seen.
2. **How sure:** sure about smiles, surprise, curves, order and holds (measured in people, in Live2D's official samples and in Star Rail's own clips). **Not sure about anger, smugness, effort and relief: no source gives their frames**, so those numbers are marked guess. The faces were drawn with a script, not played in the game.
3. **Try first:** give each expression its own fade time in place of the one `blend_seconds = 0.08`: hurt **0**, surprised **0.13**, shut-eye smiles **0.15**, angry **0.27**, smiles **0.30**, smug **0.35**, back to neutral **0.45** seconds. It is a small code change and it already takes the busiest frame of a smile from 21 % of the whole change to 6 %. **Do not simply raise the one number:** hurt uses it too, and would then arrive late.

## 2. Findings

Words used: **onset** = from the first movement to the full face. **Apex** = the time at the full face. **Fade** (or offset) = back down. **Key** = a stored value at a frame; the computer fills in between. **S curve** (slow-in, slow-out) = starts slowly, is fastest in the middle, ends slowly; as a formula `x*x*(3-2*x)`. **Overshoot** = going past the target and coming back. **Median** = the middle value of a list; **middle half** = the range left after dropping the lowest and the highest quarter.

### 2.1 How long a change takes

**Real people**

| Face | Onset, frames | Full face held, frames | Fade, frames | Mark |
|---|---|---|---|---|
| Smile, real | 40 with others and 31 alone [P1]; 35 [P2]; 36 [P5]; 56 [P3]; 43 [P4] | 178 [P3]; 52, or 112 when the person holds it back [P1] | 33 [P2]; 66 [P3]; 40 with raised cheeks, 23 without [P1] | verified |
| Smile, posed | 33 [P2, P5]; 34 [P3]; 33 [P4] | 110 [P3] | 39 [P2]; 41 [P3] | verified |
| Surprise, real | **14** [P4] | not found | not found | verified |
| Surprise, posed | 25 [P4] | not found | not found | verified |
| Brow raise alone | 44 real, 29 on request [P5]; a quick greeting "brow flash" about 6 [P5 quoting Grammer 1988] | not found | not found | verified; the flash is reported |
| Disgust | 50 real, 23 posed [P4] | not found | not found | verified |
| Anger, smugness, effort, relief | **not found in frames** | not found | not found | |
| Pain | not found in frames; strongest at the start, then it weakens even while the pain grows [P6] | | | reported |

A whole smile, start to end, lasts about 244 frames when amused, 173 when embarrassed and 121 when only polite [P7] (**verified**).

**Hand-made animation**

| Part | Live2D official samples [M1]: median, key to key (middle half) | Star Rail clips [M2]: median, key to key (middle half) |
|---|---|---|
| Lids (not blinks) | 18 (10 to 27) | 24 (8 to 37) |
| Brows | 20 (14 to 35) | 15.5 (7 to 30) |
| Mouth shape | 24 (17 to 41) | 16 (7 to 31) |
| Jaw, mouth opening | 15 (10 to 22) | 21.5 (6 to 31) |
| Gaze | 27.5 | 22 (11 to 38) |
| Head | 30 | 66 (34 to 96) |

All **verified** (measured). The part of the move that the eye sees, from 5 % to 95 % done, is about three quarters or less of these. In Live2D's samples the way back is slower than the way in: brows 18 in and 26 out, mouth 24 in and 28 out.

By kind of face, hand-made (Live2D, **verified** but few): mouth corners down (sad, frowning and angry together, 16 changes) brows 30.5 and mouth 24; mouth corners up (6 changes) brows 62 and mouth 41; brows up with wide eyes (1 change only) lids 6 and brows 18. Live2D's own program fades a whole expression over 60 frames when a file gives no time [C1], and the 13 expression files in its samples ask for 30 [M1].

**What this means for us.** Two unrelated hand-made sources land on the same place, 15 to 24 frames, faster than a real smile and far slower than our 5. So copy hand-made speed, not real speed. That gives three speeds:

- **Quick, 8 to 12 frames:** near the lower quarter of the hand-made moves. For surprise, for effort, and when the camera stays under a second.
- **Normal, 16 to 24 frames:** near the medians. The default.
- **Slow, 30 to 40 frames:** near the upper quarter. For sadness, relief, and a thought that dawns.

Faster than that is a different tool: a **snap** (0 to 2 frames). Star Rail pops face parts in a single frame here and there [M2], and Unity's official Unity-chan swaps whole faces with no fade at all [C2]. A snap reads as a hit or a cut. It is right for hurt.

**Do not make surprise slow.** An animator at DreamWorks writes that real surprise happens "in just a few frames" and that a faked one grows too slowly [A1] (**verified**). Smiles that rise abruptly are more often judged posed [P8] (**verified**). Sadness reads best slow, happiness and partly surprise fast, anger in between [P9] (**reported**).

### 2.2 Which part moves first

| Change | Order and gaps in real people [P4] | In hand-made animation |
|---|---|---|
| Joy | Eyes, brows 1.4 frames later, mouth 1.6 after that (3 in all) | All parts start together at the median. The spread between first and last start is about 4 frames in Live2D (middle half 0 to 10) and 1.4 in Star Rail (0 to 5) |
| Surprise | Eyes, mouth, brows, all inside 1 frame | Not enough changes to say |
| Disgust | Brows and mouth together, eyes half a frame later | Not enough changes to say |
| Any posed face | Eyes always first, all inside 2 frames | |
| Pain, on a robot face | Viewers accept quick eyes that shut first, with the jaw dropping later [P10] | Star Rail: everything on the first frame (D02) |
| A sudden bitter or sour taste | A real reflex starts at the **mouth**; an acted one starts at the **eyes** [P11] | |

**Verified** (for P11 only the English summary page was read). In Star Rail the **gaze starts about 1 frame before the face** (middle half: 3 before to 0) [M2] (**verified**). The first part starts and the last part arrives about 25 frames later in Live2D and 16 in Star Rail (medians).

- **Order matters to viewers.** When a study swapped which parts of a computer face came early and late, right answers fell from 94 to 84 % for happy, 89 to 77 % for surprise and 80 to 57 % for fear. For anger it made no clear difference [P12] (**verified**, 10 viewers).
- **So the often-given advice "stagger everything a lot" is not supported.** Real and hand-made faces keep the gaps to a few frames. A mouth that starts 20 frames late looks like a second expression. The exception is on purpose: a slow, smug or dawning face, where the mouth may come 8 frames late (**guess**).
- **The head is slow and comes after.** Its move is two to four times as long as the face's (table in 2.1).

### 2.3 Left and right

- **Real smiles:** the two corners start about 4.5 frames apart when real and 2.7 when posed, and still move almost alike [P3] (**verified**). Uneven strength does not tell real from posed [P2, P5, P7] (**verified**).
- **Viewers:** on a 15-frame computer smile, a left side that starts **1.5 to 6 frames late** was liked more than a perfectly even smile. **7.5 frames or more was liked less** [P13] (**verified**, 802 raters).
- **Hand-made:** both sides start on the same frame in 211 of 219 Live2D moves and 70 of 113 Star Rail moves (90 of 113 within 2 frames) [M1, M2]. Star Rail makes its faces uneven in **size**, not in time: 22 of 113 moves differ by more than a fifth, most of them Saber's. (**verified**)
- **Rule from this:** same start frame on both sides. Make smug, doubtful and hurt faces uneven by **weight**. A 2 to 4 frame side delay is an extra for a smile in a close-up.
- **Perfectly even:** surprise, shut-eye smiles, strong anger and effort (**guess**; one study found 96 % of children's smiles at a film and 75 % of their unpleasant faces even [P3 quoting Ekman 1981], **reported**).
- **Alice's limit:** only her brows and `Eye_Wink` shapes exist per side. Her mouth cannot be timed left against right. Its lopsidedness has to come from `Mouth_Doya01` and `Mouth_Doya02`.

### 2.4 The curve

- **Real faces** start slowly, speed up and slow into the end, in every part and every emotion filmed at 250 pictures a second [P4] (**verified**). The same authors put straight-line changes on a computer face and many viewers called it stiff (ぎこちない). It was a small informal test.
- **Hand-made faces** use the same curve. The plain S curve is the nearest simple curve in 237 of 274 brow moves, 23 of 31 mouth moves, 31 of 34 jaw moves and 17 of 24 lid moves in Live2D [M1], and in about half to two thirds of Star Rail's lid, brow, mouth and gaze moves [M2] (**verified**). Live2D's own fades use a sine S curve [C1] (**verified**).
- **Overshoot is rare on a face.** More than 3 % past the target and back: Live2D lids 0 of 31, jaw 0 of 36, mouth 3 of 31, brows 12 of 278; Star Rail 5 of 169 for lids, brows, mouth and jaw together (**verified**). The **head** does it: 97 of 527 in Live2D (median 17 % too far, over 34 frames) and 16 of 50 in Star Rail.
- **A conflict, said plainly.** Shawn Kelly of ILM teaches to pass the pose for a couple of frames and settle back, eyes included [A2] (**verified**). He writes about whole-body film shots. The two anime sources measured here do not do it on the face. So: no overshoot by default; put it on the head; on the mouth keep it for comedy, at most 10 % over 6 to 10 frames (**guess**).

### 2.5 During a hold of 1 to 2 seconds

- **Frozen is wrong, but the face shapes are not what moves.** In 80 Live2D holds of 60 frames or more (median 109), the brows stay still in 71, the mouth in 79 and the lids in 79. The **head moves in 74**, the gaze in 36, and there is a **blink in 28** [M1] (**verified**).
- **Live2D's standard "breath" drift** swings the head all the time: turn, nod and tilt on three waves of 392, 212 and 332 frames, breathing on one of 194. Nothing on brows, lids or mouth [C3] (**verified**). Because the three lengths differ, it never visibly repeats.
- **Real held smiles swell.** Their size wobbles by about 7 % (posed 5 %), one swell about every 77 frames [P3] (**verified**).
- **Kelly:** a frozen character "instantly appears dead", unless the freeze is the joke; not everything may stop on the same frame [A2] (**verified**).
- **How much shows on Alice** (measured on her model, [M3]): 1 degree of head turn moves her nose tip 2.1 mm. A 6 % swell of the big smile moves her mouth 0.9 mm. On the fixed battle camera (a face of 32 pixels, counted as D02 counts it, with a face of 200 mm) that is 0.3 and 0.1 of a pixel. At the contact push-in (71 pixels) it is 0.7 and 0.3. In a close-up of 600 pixels it is 6.3 and 2.6. **So the head carries a hold, and the swell only shows in a close-up.**

### 2.6 Straight, through neutral, or through a blink

- **Start from the face that is there now.** No source read here asks for a stop at neutral on the way (this was not counted in the clips). On Alice, a smile turning to anger passes a nearly closed mouth by itself at frames 10 to 14 [M3] (**verified** by drawing it).
- **Through a blink:** 19 of 25 whole-face changes in Live2D pass through shut eyes. Chance alone would give about 12, so this is a real but modest habit [M1] (**verified**). The shut moment sits about 0.6 of the way through the change. Blink when the **thought changes**, near the middle or end of a quick head turn, or to hide a feeling; do not blink on a clock [A3] (**verified**).
- **Never through a blink:** surprise, hurt at the blow, a threat stare, effort before contact. A frightened, searching character may go 10 seconds or more without one [A3] (**verified** for the fear; the rest is a **guess**).

### 2.7 The least length

- **12 frames is the floor for recognising a face.** Answers stop getting better at 200 ms: 73.7 % right at 200 ms and 75.0 % at 300 ms. Between two neutral faces, 74.2 and 76.6 %. At 40 ms (2.4 frames) anger between two neutral faces was named only 35 % of the time [P14] (**verified**, 11 students, photographs).
- **30 frames is the working minimum.** Animation teacher Brian Lemay: 12 drawings at 24 a second is "just about enough for a facial expression to register", 6 is "the absolute minimum", and 24 or more is too long except in comedy [A4] (**verified**). In our frames: 30, 15 and 60. This agrees with D02's rule of 30.
- **Our holds of 74 to 106 frames are not too short or, for people, too long.** Real smiles stay 110 to 178. They look dead because nothing moves in them.

### 2.8 What changed in the project since the brief

- The brief says no mouth movement follows any sound. Since commit `9e75b99` Alice's mouth follows her voice files: `Mouth_A01` opens up to 0.7 and the expression's own mouth is cut to 0.3 of itself while she speaks. (**verified** in `face_player.gd` and `face_expressions.tres` at commit `8f004d8`.) So the mouth part of a beat must give way to a line.
- `hurt` is not instant today. `set_expression()` is called without `instant` for a hit, so it fades over the same 5 frames (**verified** in the same file).
- A correction to D02, which checked five of Welt's clips and found the face bones still: 49 to 64 body clips of Saber, Mydei, Phainon, Archer, Gilgamesh and Welt do move their face bones, for example Welt's `Ani_MazeAttack01` and Saber's `Ani_Hit_H` [M2] (**verified**). Our export kept the turning of those bones but not their sliding. The timing can be trusted, the size cannot.

## 3. Rules table

"Script" means `H01-scripts/face_beat.py check`, which tests a beat file for the rules marked so.

| # | Rule | Numbers | Which moments | How to check | Source | Mark |
|---|---|---|---|---|---|---|
| T1 | Give lids, brows, mouth and head each their own keys. Never fade the whole face as one | At least 3 parts, first keys on at least 2 different frames | All but surprise and hurt | Script | P4, P12, M1, M2 | verified |
| T2 | Take the normal speed unless a rule below says otherwise | Lids 16 to 18, brows 16 to 18, mouth 20 to 24 frames, first key to full | Smile, anger, smug, neutral | Script: a change under 6 frames fails | M1, M2 | verified |
| T3 | Use the quick speed for surprise, effort and shots under 1 second | 7 to 12 frames | Surprise, effort | Script | P4, M1, M2, A1 | verified for surprise; guess for effort |
| T4 | Snap only the hurt face | Full on frame 0, first key at full weight | Hit, defeat | Eye: the frame of contact shows the full face | D02 | reported (D02 measured it) |
| T5 | Start the parts in this order: gaze, lids, brows, mouth, jaw, head | Gaze -1 or 0; lids 0; brows +2; mouth and jaw +3; head +2 to +4 | Smile, smug, relief | Script: more than 12 frames apart fails | P4, M2 | verified for gaze, lids, brows, mouth (real joy; hand-made faces often start all at once); guess for the head |
| T6 | In surprise, start everything together | All within 1 frame | Surprise | Script allows it only with `"family": "surprise"` | P4 | verified |
| T7 | In anger and effort, let the brows lead | Brows 0, lids 0 to +1, mouth +2 to +3 | Anger, effort | Eye | none found for the order | guess |
| T8 | Use the S curve between every two keys. Never a straight line | `x*x*(3-2*x)`. In Godot, key transition **-1.7** on the earlier key is within 1 % of it | All | Script: any other curve fails | P4, M1, C1, C4 | verified |
| T9 | No overshoot on lids, brows, mouth | 0 | All but comedy | Script does not test this; look for a key above its hold | M1, M2 | verified |
| T10 | Put the settle on the head | 10 to 20 % too far, back within about 34 frames | Big smile, surprise, a taunt | Eye | M1 | verified for size and frames; guess for which moments |
| T11 | Make the way back slower than the way in | Lids 22 to 26, brows 26 to 28, mouth 28 to 30 frames | Smile, anger, smug | Eye | M1, P3 | verified |
| T12 | Start both sides on the same frame | 0 frames apart. Extra for a close-up smile: 2 to 4. Never 7 or more | All | Eye | M1, M2, P13 | verified |
| T13 | Make a face uneven by weight, not by time | One brow 0.3 to 0.8 more than the other; one lid shut and one at 0.35 for hurt | Smug, doubt, hurt | Eye | M2; Alice's present mixes | verified that it is done; the sizes are guess |
| T14 | Keep surprise, shut-eye smiles, anger and effort even | Left weight = right weight | Those four | Eye | P3 | guess |
| T15 | Keep a new face readable | Every part at half strength or more for at least 30 frames; 12 is the floor when another face follows straight on | All | Script | P14, A4 | verified; the half-strength test is ours |
| T16 | In a hold of 60 frames or more, move the head | About ±1.5° turn, ±0.8° nod, ±1° tilt on waves of 392, 212 and 332 frames. Skip it where the body clip already moves the head | Holds in close-ups and still poses | Script: a dead hold fails | C3, M1 | verified for the waves; the degrees are guess (Live2D's are on a flat drawing) |
| T17 | Swell a held smile a little | 5 to 6 % of its weight, one swell every 77 frames, faded in and out over 12 frames | Smiles in a close-up, face over about 200 pixels high | Script: over 8 % fails | P3, M3 | verified for people; hand-made faces mostly skip it |
| T18 | Do not drift brows, lids or an angry mouth | 0 | All but effort | Eye | M1 | verified |
| T19 | Put a blink where the thought changes | Shut at about 0.6 of a change; or once in a face that lasts over 90 frames in all | Smile to thinking, end of a head turn | Eye | M1, A3 | verified for the change; guess for the hold |
| T20 | No blink in these | 0 | Surprise, hurt, threat stare, effort before contact | Eye: no `blink_at` in the beat | A3 | guess |
| T21 | Go straight from face to face, from the weights shown now | First key `"now"`. A shape the new face does not use leaves over 16 frames | All | Script: `check_the_checker.py` cuts beats off and looks for jumps | M1, M3 | guess, tested on Alice |
| T22 | Count the slow start in | A normal mouth is half open 12 frames after its first key. Start it 12 frames before the moment it must be read | All with the S curve | Script: `show` prints the weights | M3 | verified |
| T23 | While she speaks, stop the mouth's swell and start no new open mouth | Expression mouth at 0.3 (the game does this already) | Any voice line | Eye | `face_expressions.tres` | verified that the game does it |
| T24 | When the face is under about 80 pixels high, do not spend work on start delays, side delays or the swell. Keep the lengths, the big shapes and the head | At the middle of the change, a 3-frame delay of the big smile is 0.4 pixel at 32, 0.9 at 71 and 7.9 at 600. The whole smile is 2.3, 5.1 and 43 | Fixed battle camera, contact push-in | Script: `face_test.py` prints pixels | M3 | verified |

## 4. Symptoms table

| What looks wrong | Likely cause | Fix |
|---|---|---|
| The face flicks from one mask to the next | The whole face changes in 5 frames | T1, T2, or the fade times in section 7 |
| The face slides like a machine | Straight-line fade | T8 |
| Soft but still like a mask | All parts start and arrive together | T5 |
| It looks like two faces at once | Parts start more than about 12 frames apart | T5 |
| Surprise looks faked | It grows too slowly, or the mouth comes late | T3, T6 |
| The hit has no sting | The hurt face fades in | T4 |
| A frozen smile | Nothing moves in a hold of a second or more | T16, T17, T19 |
| The face wobbles like jelly | Overshoot or drift on lids, brows and mouth | T9, T18 |
| The smile looks like a stroke or a sneer | One side starts 7 or more frames late | T12 |
| Smug looks merely happy | Both sides have the same weight | T13 |
| The face arrives after the hit or the word | The slow start of the S curve was not counted | T22 |
| A pop when a move is interrupted | The new face starts from 0 and not from what is shown | T21 |
| Nobody noticed the face | On screen under 30 frames, or a brow-only change on a small face | T15, T24, and D02 rule F11 |
| The eyes flash open or a hole shows in a shut eye | `eye_shut_l/r` set before the lids are down | Set it to 1 only when the lids are at 0.95 or more |

## 5. Worked examples

### 5.1 One smile on Alice, key by key (`big_grin`)

| Frame | Lids `Eye_Lowereyelid` | Brows `Brow_Smily_L/R` | Mouth `Mouth_Smile02` | Head | What the player sees |
|---|---|---|---|---|---|
| 0 | first key, weight now | | | | Nothing yet |
| 2 | | first key | | first key | |
| 3 | | | first key | | |
| 9 | **half** | | | | The eyes soften first |
| 11 | | **half** | | | |
| 15 | | | **half** | | Now it reads as a smile |
| 18, 20, 27 | full 0.8 | full 1.0 | full 0.9 | | The parts arrive one by one |
| 32 | | | | nod -3°, tilt 3° | The head is last |
| 27 to 84 | still | still | swells by 6 % | tilt creeps to 4° | Alive, but holding |
| 58 | blink: 3 to shut, 1 shut, 4 to open | | | | One blink, because the face lasts over 90 frames |
| 84, 84, 86 | starts to leave | starts to leave | starts to leave | starts to leave | |
| 110, 112, 116 | 0 | 0 | 0 | 0 at 116 | The mouth is last to go |

Drawn on Alice's model at ten frames, next to today's change: [`H01-scripts/H01-strip-start.jpg`](H01-scripts/H01-strip-start.jpg). Pain, effort and relief: [`H01-strip-rest.jpg`](H01-scripts/H01-strip-rest.jpg). Face to face, with and without a blink: [`H01-strip-blink.jpg`](H01-scripts/H01-strip-blink.jpg). In that view Alice's fringe hides most of her brows, so her lids, mouth and head must carry the face.

### 5.2 Alice's heavy attack, same cues, new timing (**guess**, built from the rules)

| Cue | Today | Change it to |
|---|---|---|
| `half_smile`, frames 0 to 104 | In by 5, frozen for 99 | Lids 0 to 18, brows 2 to 20, mouth 3 to 27; one blink at 62; the smile swells once |
| `wide_smile`, 104 to 178 | In by 5, frozen | Lids 104 to 120, brows 106 to 122, mouth 107 to 129; the head tips back 3° from 106 to 136 |
| `surprised`, 178 to 284 | In by 5, frozen | Everything 178 to 187; head back 5° from 179 to 193. Then a real freeze to 208 (that stillness is the joke), then a slow head drift |
| neutral and two blinks | 5 frames | Out over 28 frames, then the blinks |
| `innocent`, 82 frames | 5 frames | Lids shut over 9, mouth 3 frames after them over 20, head tilts last |

### 5.3 The test

Seven beats (smile, surprise, anger, pain, smug, effort, relief) were made with these numbers, checked by script and drawn on Alice's own model.

| Start of the face | Today: biggest share of the change on one frame | Fade times of section 7 | Full H01 beat |
|---|---|---|---|
| Smile | 21 % | 6 % | 6 % |
| Surprise | 21 % | 13 % | 19 % |
| Anger | 21 % | 6 % | 9 % |
| Smug | 21 % | 5 % | 7 % |

- The checker passes all seven beats and catches five faces broken on purpose: today's 5-frame change, a straight line, a hold that is too short, a dead hold, a late mouth.
- Beats were cut off on every third frame and sent into every other beat except the snapped hurt. The biggest step was 0.29 of a weight in one frame, on the eyes of surprise, which go to 1.5. Nothing jumped.
- One picture showed a practical point: because of the slow start, nothing is visible on the mouth for the first 6 to 8 frames of a normal smile (rule T22).
- **Not tested:** the running game, the toon shader, a moving camera, and how people like it. Someone has to look at it in the game.

## 6. What is unknown or disputed

- **No frame numbers were found for anger, smugness, effort or relief, in people or by name in animation.** Those rows are guesses built on the general hand-made speeds. Pain has an order and a shape over time, but no frames.
- **Overshoot:** film advice says yes, the two measured anime sources say almost never (2.4).
- **Start order in hand-made work** is weaker than in people: at the median all parts start together.
- **H05's draft** (seen in the shared folder on 24 December) uses quicker changes, about 8 to 10 frames, and lets some mouths go 10 to 14 % past and settle in 6. That fits the quick speed and comedy. Where the two differ, use H05 for an acted joke and this report for everything else (**guess**).
- **Star Rail sizes** are unknown, because our export dropped the sliding of the face bones. Whether its one-frame pops sit on camera cuts was not checked.
- **Small samples:** 24 people in the high-speed study, 11 and 10 viewers in two others. The Live2D set is 78 motions of six characters, a flat drawing and not 3D.
- **Real people differ a lot.** For a real brow raise the usual spread is about three quarters of the average [P5].
- **Could not be opened or found:** the papers by Hoffmann and others (2010) and Krumhuber and Kappas (2005) on onset speed; the full text of the papers marked reported; the full text of Masuda and Takahashi (2007), which needs an account; the video tutorial on organic facial animation at Animation Mentor. No talk by HoYoverse about face timing was found by the routes open here: a general web search was not available, only the search pages of PubMed and J-STAGE. Chinese material is thin for the same reason: one study from a Chinese institute [P14] was read.

## 7. How to build it

**Step 1, small.** In `face_set.gd` add a table of fade times per expression; in `set_expression()` use it in place of `blend_seconds`. Still a straight line, still all parts together, but the length is right. A straight fade shows from its very first frame, so these are a little shorter than the S-curve moves.

| Expression | Fade in, seconds | Frames |
|---|---|---|
| `hurt` | 0 | 0 |
| `surprised` | 0.13 | 8 |
| `eyes_shut_happy`, `innocent_smile` | 0.15 | 9 |
| `angry` | 0.27 | 16 |
| `half_smile`, `big_grin`, `delighted` | 0.30 | 18 |
| `smug` | 0.35 | 21 |
| `neutral` (every way back) | 0.45 | 27 |

Look at the two shut-eye faces in the game after this change: `eye_shut_l/r` would fade along with the lids.

**Step 2, the real one.** Build each beat as an animation from the file below, with `face_shapes.gd`. Godot can ease blend shape keys by itself: pass **-1.7** as the last value of `track_insert_key(track, time, value, -1.7)`. In Godot 4.8's own source this bends the way to the *next* key and lands within 1 % of the S curve [C4] (**verified** by reading and calculating, not by running the game). For `"now"`, either read the current weights and write them into the first keys, or keep a short crossfade of 4 frames in front.

### Machine-readable example

All seven beats are in [`H01-beats.json`](H01-beats.json). One of them:

```json
{ "beat": "smile", "length": 116, "hold": [27, 84], "use": "sudden joy, a win", "ends_on": "neutral", "gaze": [[0, 0, 0]], "head": [[2, 0, 0, 0], [32, -3, 0, 3], [84, -2, 0, 4], [116, 0, 0, 0]], "blink_at": [58], "drift": {"shapes": ["Mouth_Smile02"], "amount": 0.06, "every": 77},
  "parts": [
    {"part": "lids", "shape": "Eye_Lowereyelid", "keys": [[0, "now"], [18, 0.8], [84, 0.8], [110, 0]], "ease": "in_out"},
    {"part": "brows", "shape": "Brow_Smily_L", "keys": [[2, "now"], [20, 1], [84, 1], [112, 0]], "ease": "in_out"},
    {"part": "brows", "shape": "Brow_Smily_R", "keys": [[2, "now"], [20, 1], [84, 1], [112, 0]], "ease": "in_out"},
    {"part": "mouth", "shape": "Mouth_Smile02", "keys": [[3, "now"], [27, 0.9], [86, 0.9], [116, 0]], "ease": "in_out"} ] }
```

**What changed from the brief's shape, and why**

| Change | Why |
|---|---|
| `"now"` as a first weight | A face starts from what is shown (T21). A 0 there makes a pop |
| `ease` defaults to `in_out` for all parts | Measured faces use the S curve, not `out` (2.4) |
| `hold` | A script can check that the face can be read (T15) |
| `head`, `gaze`, `blink_at` | Holds live from these, not from the face shapes (2.5). Same names as in H05's draft |
| `drift` | The swell in one line, not as many small keys |
| `snap`, `slow`, `family`, `leads_on` | Say that a rule is broken on purpose, so the checker stays strict for the rest |

`head` is `[frame, nod down +, turn to her left +, tilt to her left +]` in degrees. `gaze` is `[frame, to her left +, up +]`.

**Scripts** in [`H01-scripts/`](H01-scripts/): `face_beat.py` plays and checks beats and needs nothing installed. `make_beats.py` writes the file. `face_test.py` measures and draws them on Alice; it needs numpy, numba, Pillow and H05's `facelab.py`, which belongs to H05 and is not copied here. The `l2d_*` and `starrail_faces.py` scripts made the measurements, and their full output is in the `_out.txt` files.

```
python3 face_beat.py check ../H01-beats.json
python3 face_beat.py show ../H01-beats.json smile
```

## 8. The table to build from

Frames from the start of the change. "Onset" is first key to full weight. **R** = real people, **H** = hand-made, **use** = what to build.

| Moment | Onset | Apex hold | Fade | Start delay: lids / brows / mouth / head | Left against right | Curve | Mark of "use" |
|---|---|---|---|---|---|---|---|
| **Smile** | R 31 to 56. H 41 mouth (6 only), 24 for any mouth move. **Use lids 18, brows 18, mouth 24** | R 52 to 178. **Use 30 or more; 60 is good** | R 23 to 66. H 26 to 28. **Use 28** | 0 / 2 / 3 / 2 | Even; in a close-up 2 to 4 frames | S | verified, scaled between R and H |
| **Surprise** | R 14 (posed 25). H lids 6 (1 only). **Use 7 to 8** | Not found. **Use 33** | Not found. **Use 16 to 20, or go straight into the next feeling** | 0 / 0 / 1 / 1 | Perfectly even | S | onset and order verified; rest guess |
| **Anger** | R not found. H brows 30, mouth 24 (with sad faces). **Use brows 16, lids 16, mouth 20** | **Use 60** | **Use 22 to 28** | 1 / 0 / 3 / 2 | Even | S | guess |
| **Pain** | R strongest at the start. H frame 0 (D02). **Use 0** | **Use 14** | H lids about 32 (D02). **Use lids 32, mouth 36, brows 40** | 0 / 0 / 0 / 0 | One eye shut, one at 0.35 | Snap in, S out | start reported (D02); fade guess |
| **Smug** | Not found. **Use lids 16, brows 18, mouth 22** | **Use 60 or more** | **Use 24 to 30** | 0 / 3 / 8 / 4 | One brow up 0.8, the other down 0.5 | S | guess |
| **Effort** | Not found. **Use 7** | **Until the contact frame, growing by about 20 %** | **Use 15** | 0 / 0 / 2 / 0 | Even | S | guess; frowning does grow with effort [P15] (reported) |
| **Relief** | Not found. **Use: lids shut over 10, rest to 26, open by 46; a small breath of the mouth 4 to 18, gone by 42; smile 34 to 58** | **Use 46** | **Use 28** | 0 / 2 / 4 / 0 | Even | S | guess |
| **Back to neutral** | H brows 26, mouth 28 | | | All leave within 2 frames; the mouth arrives last | Even | S | verified |

## 9. Sources

All opened on 24 December 2026.

**Measured here**

- **M1** Live2D's official sample motions, 78 files, six characters (Haru, Hiyori, Mao, Ren, Mark, Natori): [CubismWebSamples](https://github.com/Live2D/CubismWebSamples/tree/b7d5a30d92e545d06fa85fc3732fd7b3ac06be84/Samples/Resources), commit `b7d5a30`. Output: `l2d_out.txt`, `l2d_more_out.txt`, `l2d_blinkgate_out.txt`.
- **M2** Star Rail body clips in this repository, `assets/characters/{welt,saber,archer,mydei,phainon,gilgamesh}/*_imported.res`. Output: `sr_out.txt`.
- **M3** Alice's model in this repository, `assets/characters/alice/alice.glb`, with the mixes of `pipeline/alice/face_shapes.json`. Output: `face_test_out.txt`, `check_the_checker_out.txt`.

**Program source and manuals**

- **C1** [CubismNativeFramework](https://github.com/Live2D/CubismNativeFramework/tree/34797240210b2ad77a17c7ab43aa6fb83be88a95/src), commit `3479724`: `Motion/CubismExpressionMotion.cpp` line 29 (`DefaultFadeTime = 1.0f`), `Motion/ACubismMotion.cpp` lines 103 and 107, `Math/CubismMath.hpp` lines 98 to 104.
- **C2** [unitychan-crs](https://github.com/unity3d-jp/unitychan-crs/blob/149acd484bae86c706da05d758a4d64bf817bb34/Assets/UnityChan/Scripts/FaceUpdate.cs), commit `149acd4`: lines 26 and 70, `CrossFade(..., 0)`.
- **C3** Live2D manual, [Breath](https://docs.live2d.com/en/cubism-sdk-manual/breath/).
- **C4** Godot 4.8 source: [`math_funcs.cpp`](https://github.com/godotengine/godot/blob/4.8-stable/core/math/math_funcs.cpp) (`Math::ease`) and [`animation.cpp`](https://github.com/godotengine/godot/blob/4.8-stable/scene/resources/animation.cpp) (`_get_interpolation_weighted_time`).

**Studies of people.** Read in full or in the parts used, unless marked "summary only".

- **P1** Schmidt, Cohn, Tian 2003, [PMC2839541](https://pmc.ncbi.nlm.nih.gov/articles/PMC2839541/).
- **P2** Schmidt, Ambadar, Cohn, Reed 2006, [PMC2668537](https://pmc.ncbi.nlm.nih.gov/articles/PMC2668537/).
- **P3** Guo, Zhang, Liang, Yan 2018, [PMC5826373](https://pmc.ncbi.nlm.nih.gov/articles/PMC5826373/).
- **P4** 四倉達夫 (Yotsukura) and others 2001, 高速度カメラを用いた顔面動作の分析および表情合成 (face movement filmed with a high-speed camera), [doi 10.11485/itetr.25.58.0_15](https://doi.org/10.11485/itetr.25.58.0_15). Japanese.
- **P5** Schmidt, Bhattacharya, Denlinger 2009, [PMC2843933](https://pmc.ncbi.nlm.nih.gov/articles/PMC2843933/).
- **P6** Craig and Patrick 1985, [PubMed 3989673](https://pubmed.ncbi.nlm.nih.gov/3989673/). Summary only.
- **P7** Ambadar, Cohn, Reed 2009, [PMC2701206](https://pmc.ncbi.nlm.nih.gov/articles/PMC2701206/).
- **P8** Namba, Nakamura, Watanabe 2022, [PMC9286247](https://pmc.ncbi.nlm.nih.gov/articles/PMC9286247/).
- **P9** Kamachi and others 2001, [PubMed 11515959](https://pubmed.ncbi.nlm.nih.gov/11515959/). Summary only.
- **P10** Tan and others 2022, [PMC8913843](https://pmc.ncbi.nlm.nih.gov/articles/PMC8913843/). Its numbers are inside pictures, so none are quoted.
- **P11** 飛谷謙介 (Tobitani) and others 2011, 味覚刺激による表情表出過程の解析 (faces caused by taste), [doi 10.1541/ieejias.131.586](https://doi.org/10.1541/ieejias.131.586). English summary page only.
- **P12** Delis and others 2016, [PMC4927208](https://pmc.ncbi.nlm.nih.gov/articles/PMC4927208/).
- **P13** Helwig and others 2017, [PMC5489184](https://pmc.ncbi.nlm.nih.gov/articles/PMC5489184/).
- **P14** Shen, Wu, Fu 2012, [PMC3296074](https://pmc.ncbi.nlm.nih.gov/articles/PMC3296074/).
- **P15** de Morree and Marcora 2010, [PubMed 20832447](https://pubmed.ncbi.nlm.nih.gov/20832447/). Summary only.

**Animators**

- **A1** Chadd Ferron (DreamWorks), [Animating Surprise](https://www.animationmentor.com/blog/the-6-basic-emotions-animating-surprise-with-dreamworks-animator-chadd-ferron/).
- **A2** Shawn Kelly (ILM), [Why All Animators Need to Master the Moving Hold](https://www.animationmentor.com/blog/why-all-animators-need-to-master-the-moving-hold/).
- **A3** Shawn Kelly, [Blink for a Reason](https://www.animationmentor.com/blog/blink-for-a-reason-acting-advice-from-ilm-lead-animator-shawn-kelly/).
- **A4** Brian Lemay, [Timing](https://brianlemay.com/Pages/animationschool/animation/lipsyncbook/timing.html).

**Earlier in this project:** [D02, faces and eyes](../../animation/results/D02-faces-and-eyes.md). H05's draft in the project's shared folder.
