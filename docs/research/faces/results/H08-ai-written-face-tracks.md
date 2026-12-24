# H08: Letting a small AI model write face tracks

> **Read this first**
> 1. **Answer:** the small model writes 1 to 4 **named beats** (which face, on which frame, how strong, looking where). A script turns them into full face movement and adds the delays, curves, blinks and small movements itself. A second script repairs, checks or refuses the result. The model never writes a shape name or a weight.
> 2. **How sure:** very sure that names beat raw numbers (a published test with 299 clips and my own small test agree). Fairly sure of the limits (measured on Alice's own model and on 34 professional anime clips). Not sure how it feels in the game: nothing here has been run in Godot.
> 3. **Try first:** `python3 facetrack.py build heavy.json heavy_marks.json` in [`H08-scripts/`](H08-scripts/), then play the resulting curves on Alice's heavy attack beside today's version.

Everything was checked on **2026-12-24** unless a line says otherwise. Frames are at **60 a second**, frame **0 is the hit**, and weights run from 0 to 1.

**Marks.** **verified** = I read the original or measured it. **reported** = someone else says so and I did not check it. **guess** = my judgement, to be tuned by eye.

**Words.** A *beat* is one named face with a start frame. A *lead* is the part of the face that moves first. A *hold* is the time between two changes. *Easing* means starting and ending a move gently. A *grammar* is a filter that lets an AI model write only text that fits a fixed form. *Closure* is how far a lid shape shuts the eye, where 1 is fully shut.

---

## 1. Findings

### 1.1 Which format: named beats win, clearly

| | Raw keys per shape | Named beats |
|---|---|---|
| What the model writes for "smug, then oh" | `Mouth_Doya02` 0 at -202, 0.64 at -183, 0.64 at -27, 0 at -20, and so on for 22 channels | `smug` at -208, `oh` at -30 |
| Size for the heavy attack | 538 keys after thinning | 3 beats, 243 characters |
| What it must know | 49 shape names, which ones clash, delays, curves, blinks | 11 names and a few frame rules |
| How it fails | A stiff or broken face that is still a valid file | A wrong name or frame, which a script can see |

**Published test (verified).** One paper compared these ideas on 299 clips of talking faces [S1, section 4.6, Table 4]. "Usable, strict" means the file was right with no repair. "Motion error" is relative to the paper's own notes format (1 = the same, higher = worse).

| What the language model wrote | Large model: usable, strict | Large: motion error | Small model: usable, strict | Small: motion error |
|---|---|---|---|---|
| Layered notes (named events with timing and level) | 0.963 | 1 | 0.656 (0.936 after repair) | 1 |
| Timeline with 16 named classes | 0.993 | 1.01 | 0.963 | 0.97 |
| Raw blend shape keys | 0.692 | 3.03 | 0.398 | 3.44 |
| Raw muscle ("action unit") keys | 0.642 | 3.08 | 0.425 | 3.52 |

- With raw keys "the face barely moves", the authors write. That is exactly our problem.
- Be fair to raw keys: in that paper they were joined with straight lines, while the notes went through a trained motion generator. On a smaller set written by another large model, raw keys were only 1.15 to 1.45 times worse [S1, Table S21]. The faces were realistic people, not anime.
- **Say the type of each entry out loud.** When the paper hid the entry type, the small model's usable rate after repair fell from 0.936 to 0.505.
- **Repair is worth writing.** Most small-model mistakes were invented field forms that fixed rules could mend (0.656 to 0.936).

**My test (verified, but small).** I ran the smallest model I could get here, SmolLM2 with 135 million parameters. It is far weaker than any model you would really use, so read it as the worst case. It got ten moments, once each, such as "smug, then oh, then an innocent smile".

| Format | Readable file | Passes every form check | Right faces in the right order |
|---|---|---|---|
| Named beats, free writing | 10 of 10 | 4 of 10 | 6 of 10 |
| Named beats, with a grammar | 10 of 10 | 6 of 10 | 8 of 10 |
| Raw keys, free writing | 0 of 10 | 0 of 10 | 0 of 10 |
| Raw keys, with a grammar | 10 of 10 | 0 of 10 | 0 of 10 |
| Named beats placed by a word ("windup") instead of a frame, free | 10 of 10 | 3 of 10 | 3 of 10 |
| The same, with a grammar | 10 of 10 | 6 of 10 | 4 of 10 |

- With raw keys it repeated one mouth shape on one frame until it ran out of room. A grammar made the file readable but not better.
- Replacing frame numbers with words did not help this model, so I kept frames.
- Its beat mistakes were few and simple: invented names (`grinn`, `an_innocent_smile`), two beats on one frame, strength 1.5 or -1.5.
- I then wrote `repair.py` for those mistakes and tried it on **35 new answers** it was not written for (40 were planned; the time limit cut 5):

| 35 new answers | Passes every form check | Passes, and with the right faces |
|---|---|---|
| Free writing (19): before, after repair | 8, then 14 | 6, then 9 |
| With a grammar (16): before, after repair | 11, then **16** | 8, then 11 |

It changed 0 of 200 good files. What is left after repair is meaning: the model wrote the wrong face or left one out. **No form check can find a wrong wish. A person or a second model must read the beats against the words.**

**A grammar is worth it, with one care.** Strict formats were found to lower a model's reasoning [S2, abstract only]. So let the model answer in plain words first ("smug on the wind-up, oh just before the hit") and write the file second (**guess**, not tested).

### 1.2 Others already do half of this

- **ChatVRM** by pixiv (verified in code) [S3]: the model writes only a tag such as `[happy]` inside its line, and code does the rest. Its code also turns automatic blinking off during an emotion and waits for the eyes to open first, because putting an emotion on shut eyes looks unnatural. But it swaps faces with no fade at all.
- **Open-LLM-VTuber** (verified in code) [S4]: the same idea for Live2D characters. The instruction gives the full list of names, shows two examples, and says not to use others. Unknown tags are not matched.
- **TalkingHead** (verified in code) [S5]: the model writes an emoji, and each emoji is a small timed recipe, for example 0.3 s in and 2 s held. Many are uneven left to right: the smirk uses squint 1 on one eye and 0.8 on the other.
- **FurChat** (2023, abstract only) [S6]: GPT-3.5 chooses facial expressions for a robot head through its instructions.
- **A Japanese dialogue system** (2023, abstract only) [S7]: GPT-4 names the emotion of each line, and the system picks a fitting face and gesture. Again names, not numbers.
- **The VRM 1.0 avatar standard** (verified) [S8]: each expression can say whether it blocks, or fades out, the blink, the gaze and the mouth. This is the ready answer to "which shapes must not add up".

None of these adds part delays, holds that stay alive, or checks. That is the missing half, and it is what the scripts here do.

### 1.3 What the script must add by itself

I measured 32 sample clips that Live2D publishes with its own anime characters [S9] (verified). They are the best free, professional anime face timing I could open. They are not Star Rail.

| Measured | Those clips | Alice today |
|---|---|---|
| Curves | 87% eased, 13% straight | all straight |
| Travel, middle value: brow / mouth / lids / gaze | 20 / 19 / 10 / 26 frames | 5 frames for everything |
| Spread between the first and last part to start | middle 5 frames, a quarter 14 or more | 0 |
| All parts start **and** arrive together | 19% of changes | 100% |
| Brow start, compared with the mouth | usually 0 to 4 frames earlier, sometimes 12 | 0 |
| Longest time nothing on the face or head moves | middle 51 frames, longest tenth 78 or more | 101 in the heavy attack |
| The same, without counting the head | middle 71 frames, longest tenth 109 or more | |
| Mouth and brow during a hold | do not drift | do not drift |

Two surprises:

- **The mouth and brows do not need drift.** Professionals hold them still. The life in a hold comes from blinks, a glance, or the head. So the script adds those and leaves the mouth alone.
- **All parts together is not a mistake by itself.** Professionals do it about one time in five. The trouble is doing it every time (**guess** that this is what looks like a switch).

No part always leads in those clips: the middle difference between brow, lids and mouth is 0 frames. So a lead is an acting choice stored with each face, not a law.

The script adds, without being asked:

1. **Part delays**, set by which part leads (eyes, brow or mouth).
2. **Easing** on every move (`3u² - 2u³`: slow, fast, slow).
3. **Travel time by speed word**: `snap`, `normal` or `slow`, stored with the face, not chosen by the model.
4. **Unevenness by weight, not by time**: uneven weights stored in the library for `smug`, `wink` and `hurt`. Both brows start on the same frame, as H01 measured.
5. **Blinks**, 4 frames shutting, 2 shut, 7 opening, every 110 to 230 frames, never during a change or in the hit freeze.
6. **Life in long holds**: after 45 still frames, a 4 to 6 degree glance and back, or a 2 degree head drift when the eyes are shut.
7. **Safe shut eyes**: every other eye shape fades out as a lid closes, and the painted shut eye switches on only when the lid is at 0.95 or more.

### 1.4 Limits measured on Alice's own model

- **Mouth (verified).** I tried all 153 pairs of mouth shapes. Both at full weight folded the lips in 88 pairs. Both at half weight folded none. So all mouth shapes together must stay **at or below 1.0**.
- **Opposite mouths cancel (verified).** `Smile01` 0.6 with `Angry01` 0.6 gives a flat line. No fold, but no face either.
- **Lids (verified).** Her neutral eye is open 12.4 mm. A full `WinkA`, `WinkB` or `WinkC` alone closes 1.35 to 1.41 times that, so it already overlaps. Anything added on top goes through the cheek. Limit per eye: **1.45**.

| Shape at weight 1 | Closure | Shape at weight 1 | Closure |
|---|---|---|---|
| `WinkA` (happy arc) | 1.41 | `Tired` | 0.56 |
| `WinkB` (calm shut) | 1.41 | `Wail`, `Hostility` | 0.45 |
| `WinkC` (squeezed) | 1.35 | `Jito` | 0.39 |
| `Lowereyelid` | 0.16 | `WDown` | 0.26 |
| `Ha` (opens the eye) | -0.35 | `WUp` (opens) | -0.10 |

- **Today's `surprised` breaks the limits (verified).** `Eye_Ha` 1.5 with `Eye_Tired` -1 pushes the upper lashes through the fringe in my drawing. In the library here, `oh` uses `Eye_Ha` 1.0 and brows 1.0, and still reads as wide open.

### 1.5 Checks from numbers: do they work?

I made 200 random good files, then planted 23 kinds of fault and counted (verified, `faults.py`):

- **1,239 of 1,239 planted faults were caught.** An earlier version, which started one brow 2 frames late, missed 12 of 1,251, all of them left and right swapped on nearly even faces.
- **0 false refusals** on the 200 good files, and 6 warnings.
- On all 34 Live2D clips the general checks refused only 3, all for quick mouth flaps like speech.
- **Today's heavy attack is refused:** four weights over the limit, and 5 of 5 changes with all parts on the same frame. It also gets warnings for 101 still frames, a 29 frame mouth hold, and 22 of 22 moves in a straight line.
- The heavy attack in section 4 passes with no message.

I wrote both the faults and the checks, so this shows that the checks work, **not** that they cover every fault a model can make.

**A number check cannot tell you that a face reads.** In a test of five systems that turn text into faces, the one with the smallest number error was not the best looking, and the authors say the two measures "do not consistently align" [S10] (verified).

### 1.6 Checks from pictures

**What works: compare pictures by script (verified).** I drew each face at 256 by 256 pixels and counted pixels that changed clearly from neutral.

| Face at full strength | Picture changed from neutral | Face at full strength | Picture changed from neutral |
|---|---|---|---|
| `half_smile` | **0.9%** | `oh` | 4.7% |
| `grin` | 2.6% | `angry` | 4.8% |
| `wink` | 3.3% | `hurt` | 5.6% |
| `smug` | 3.5% | `happy_shut` | 6.1% |
| `delighted` | 4.4% | `innocent_smile` | 7.6% |

`half_smile` is almost invisible, and today's heavy attack holds it for 104 frames. The closest pairs are `half_smile` and `neutral` (0.9%), `innocent_smile` and `happy_shut` (2.1%), and `half_smile` and `grin` (2.2%). The three closest pairs were the same at 64 pixels.

**What is weak: asking a vision model to name the face.**

- On 168 manga face crops with 7 emotions, majority answers were right for GPT-4o 0.708, and for the free models LLaVA-1.5-13B 0.512, LLaVA-NeXT-34B 0.494, CogVLM 0.485 and Qwen-VL-Chat 0.369. Pure chance is 0.143 [S11] (verified; 2024 models, black and white manga).
- **The order of the choices changes the answer.** Counting a face as right only when it was right in all 7 orders, the free models fell to between 0.024 and 0.414, and GPT-4o to 0.545 [S11] (verified).
- **Do not put several faces in one picture.** Open models "struggle with comparing the content of multiple panels shown in a single picture" [S11] (verified).
- **Do not ask about timing.** A strong vision model watching rendered face video found only 0.08 to 0.27 of the events, against 0.50 to 0.69 for a method that measures the curves [S1] (verified, 24 clips).
- A newer test says that common vision tests miss fine emotions and builds one with 40 kinds, on realistic AI-made faces [S12] (abstract only). I found no newer test on anime faces.

So a vision model may **warn**, never **refuse**. Ask with one close-up, a fixed list of names, and five different orders of the list, then take the most common answer. I could not run a free vision model here, so this step is **untested on Alice**.

**By my own eye** (I knew the recipes, so this is not a fair test): `smug` shows clenched teeth at both strengths and could be read as annoyed or unsure. Try the closed smirk `Mouth_Doya01` instead of `Mouth_Doya02`, and let a person choose.

### 1.7 Published work, and what failed

| Work | What it did | What failed or is missing |
|---|---|---|
| Layered Director Notes, Nov 2026 [S1] | A model writes named face events with timing | Raw keys gave a face that barely moves; small models invent field forms; hidden entry types break the files |
| EmoteGPT, Jul 2026 [S13] (abstract only) | Adds a special token that a trained part turns into face numbers | The language model does not write the numbers as text; single faces, no timing |
| Emo3D, Oct 2024 [S10] | 150,000 text, picture and face sets, 8 emotions | Still faces only; smallest number error was not the best look; its automatic shape readings are inaccurate, by its own account |
| FurChat 2023 [S6], Japanese system 2023 [S7] | A model names the emotion, code plays it | One label at a time, no written timing seen in the abstracts |

### 1.8 One change in the project since the brief was written

The brief says no mouth follows sound. The code on `main` (commit `8f004d8`) now has a speaking layer (verified in `docs/pipeline/face-expressions.md` and `content/audio/mouth/alice.tres`). While a line plays, every `Mouth_` shape is cut to 30% and the open mouth `A01` is added at up to 0.7. This means:

- **Face tracks must not write lip movement.** The voice does that.
- 0.3 + 0.7 = 1.0, so the mouth limit still holds.
- **A mouth beat that lands on a spoken line is mostly hidden.** The heavy attack's new lines start at -200, -30 and 114, right on its three beats. There the eyes, brows and head must carry the face.

### 1.9 Where this meets H01 and H05

Both came back while I was finishing, so I compared the main numbers only (**reported**: I did not repeat their measurements).

| Topic | Here | H01 or H05 | Use |
|---|---|---|---|
| Normal travel, first key to full | brow 14, mouth 14, lids 9 | brow 16 to 18, mouth 20 to 24, lids 16 to 18 (H01) | **H01.** It rests on more sources, Star Rail clips included. Mine is the fast end |
| Surprise | parts 1 to 3 frames apart, about 10 frames in all | all parts within 1 frame, 8 frames (H01) | Compare by eye; the gap is under a twentieth of a second |
| Both sides of the face | start together | start together (H01) | Agreed |
| Pain | `snap`, up to 10 frames | the whole face is there on frame 0 (H01, H05) | **H01 and H05.** Let the hit reaction's own cue do pain, not a written beat |
| Held smile | mouth still | swells 5 to 6% in a close-up (H01, from real people) | Optional extra in close-ups |
| Acted detail inside a beat | one pose for each beat | 22 beats with their own keys (H05) | **H05.** Each of its beats can become one name in the library |

This does not change the format. It is a reason for it: when a number improves, you change the library or the table at the top of `facetrack.py`, and every written track gets better without being rewritten. The scripts here still hold **my** numbers.

---

## 2. Rules table

| Rule | Numbers | Which moments | How to check it | Source | Mark |
|---|---|---|---|---|---|
| Write named beats, never shapes or weights | 1 to 4 beats a move, at most 1.5 a second | Every move | Script: `check_beats` | S1, my test | verified; the 1.5 is a guess |
| Use only names from the character's list | 11 names for Alice | Always | Script: unknown name is refused, near misspelling is repaired | S1, S4 | verified |
| Leave room between beats | 45 frames or more between beat starts | Always | Script | S9: brow and mouth holds, middle 85 frames, shortest tenth 37 | guess, based on measured holds |
| Leave time for the last beat | 30 frames or more before the end | Last beat | Script | travel time plus a short hold | guess |
| Never start a beat in the fast part, or just before it | Not inside it, and not in the 12 frames before it. Use 24 frames before | Swing, hit, fly-away | Script: `FAST_PART` | D02; delay plus travel of a `snap` is 10 | reported; the 12 and 24 are guesses |
| Set strength inside the range | 0.4 to 1.0; use 0.8 to 1.0 in the battle view | Always | Script | section 1.6 | guess |
| Keep every weight inside the range | 0 to 1.0; only `Mouth_Line01` may go down to -0.8 | Always | Script: `WEIGHT` | measured on Alice | verified for eyes and mouth; brows are a guess |
| Mouth shapes together | Sum at or below 1.0 | Always, and during changes | Script: `MOUTH` | 153 pairs measured | verified |
| Lids together, per eye | Closure at or below 1.45 | Blinks and shut faces | Script: `LIDS` | measured | verified |
| Fade other eye shapes as the lid shuts | Times (1 minus how far shut) | Blinks, winks | Script | S8, S3 | verified |
| Switch the painted shut eye exactly | On at lid 0.95 or more, off below | Blinks, shut faces | Script: `SHUT_SWITCH` | project shader | verified |
| Never park a lid half shut with a wink shape | Between 0.45 and 0.95 for at most 6 frames | Always | Script: `HALF_SHUT` | measured: 0.75 leaves 0.1 to 0.2 of the iris showing | verified; the 6 is a guess |
| Let one part lead | Eyes lead: lids +2, both brows +3, head +4, mouth +6. Half of that for `snap` | Every change | Script: `TOGETHER` | S9 | verified range, exact offsets are a guess |
| Travel, `snap` | gaze 3, lids 5, brow 7, mouth 7, head 14 | Surprise, wink, pain | Script | a little faster than the fastest tenth of S9 (brow 10, mouth 9, lids 6) | guess |
| Travel, `normal` | gaze 4, lids 9, brow 14, mouth 14, head 24 | Most faces | Script | S9: fastest quarter is brow 14, mouth 14, lids 6 | verified for brow and mouth; gaze and head are a guess |
| Travel, `slow` | gaze 4, lids 12, brow 20, mouth 19, head 32 | Smug, soft smile | Script | S9: middle is brow 20, mouth 19, lids 10 | verified for brow and mouth; gaze and head are a guess |
| Ease every move | `3u² - 2u³` | Always | Script: `STRAIGHT` warns when over 60% are straight | S9: 87% eased | verified |
| Limit a one-frame jump | At most 0.30 of weight a frame (lids 0.75) | Brow and mouth | Script: `POP` | S9 largest 0.16 | verified, with room added |
| Keep long holds alive | Something moves every 45 frames. Warn at 72, refuse at 110 | Wind-up, finishing pose | Script: `STILL` | S9: middle 51, longest tenth 78 or more, with the head counted | guess, set near the top of the measured range |
| Hold the mouth long enough | Warn under 30 frames, refuse under 12 | Outside speech | Script: `SHORT_HOLD` | S9 | guess, based on measured holds |
| Not too busy | Warn over 8 part changes a second, refuse over 12 | Always | Script: `BUSY` | S9: 8 of 34 clips pass 8, the highest is 11 | verified |
| Blink | 4 shut, 2 hold, 7 open, every 110 to 230 frames. Never more than 360 without one | Holds | Script: `NO_BLINK` | project uses 120 to 300 | guess |
| No blink in the hit freeze | 0 of 14 frames | Hit | Script: `BLINK_ON_HIT` | D02 | guess |
| Uneven faces must be uneven | Left and right differ by 0.25 or more | `smug`, `wink`, `hurt` | Script: `TOO_EVEN` | S5 does it by hand | guess |
| The face must arrive | Within 0.25 of the named face when the beat ends | Every beat | Script: `WRONG_FACE` | planted faults | verified that it works |
| Neighbouring beats must look different | 1.5% or more of a 256 pixel close-up changes | Every pair of beats | Script: `picdiff.py` | section 1.6 | measured; the 1.5 is a guess |
| Ask a vision model only for a warning | 1 face a picture, fixed list, 5 orders, most common answer | Finished faces | Script plus model | S11, S1 | verified on manga, untested on Alice |

---

## 3. Symptoms table

| What looks wrong | Likely cause | Fix |
|---|---|---|
| The face switches like a mask | All parts start and arrive on the same frames (`TOGETHER`) | Give the face a lead and use the delays; never fade the whole face at once |
| It moves, but like a machine | Straight-line moves (`STRAIGHT`) | Ease every move |
| It dies after the change | Nothing moves for 72 frames or more (`STILL`) | Blink, a 4 to 6 degree glance, or a 2 degree head drift. Leave the mouth alone |
| Lips balloon or fold | Two mouth shapes add up to more than 1.0 (`MOUTH`) | Fade the old one out at the same speed the new one fades in |
| The mouth goes flat between two faces | A smile and an angry shape cancel | Never mix them; go from one straight to the other |
| Lid goes through the cheek | A blink was added on top of a narrowed eye (`LIDS`) | Mix toward shut: fade the other eye shapes |
| A sliver of iris shows on a shut eye | Lid below 0.95, or the painted eye is off (`SHUT_SWITCH`, `HALF_SHUT`) | Shut faces always use weight 1 on the wink, whatever the strength |
| Lashes go through the fringe | `Eye_Ha` over 1, or `Eye_Tired` below 0 | Keep `Eye_Ha` at 1.0 or less |
| Smug looks like pain or annoyance | Teeth shape `Mouth_Doya02`, even brows | Try `Mouth_Doya01` 0.9; keep the brow difference |
| The new face cannot be seen | Too close to the one before, such as `half_smile` | Pick a stronger face or add a head tilt; check the 1.5% rule |
| The mouth beat is missing | A voice line is playing over it | Let eyes, brows and head carry it, or move the beat |
| The face changes but nobody notices | The beat is in the fast part | Move it to 24 frames before the fast part, or after it |
| The file is fine but the acting is wrong | The model chose the wrong face | Read the beats against the words; no script finds this |

---

## 4. Worked example: "smug, then oh, then an innocent smile" (Alice's heavy attack)

**The model writes** the JSON in section 5. **The script produces** these moves. Read each line as "from this frame to that frame, from this weight to that weight".

| Beat | Part | Channel | Frames | Weight |
|---|---|---|---|---|
| smug, -208 | gaze | sideways | -208 to -204 | 0 to -10 degrees (to the prop) |
| | lids | `Eye_Jito` | -206 to -194 | 0 to 0.44 |
| | brow left | `Brow_Up_L` | -205 to -185 | 0 to 0.64 |
| | brow right | `Brow_Down_R` | -205 to -185 | 0 to 0.40 |
| | mouth | `Mouth_Doya02` | -202 to -183 | 0 to 0.64 |
| | head | tilt | -204 to -172 | 0 to 4 degrees |
| *hold* | blink | `Eye_WinkB` both | -135 to -122 | 0 to 1 to 0, `Eye_Jito` fades out and back |
| *hold* | glance | gaze | -77 to -53 | about 5 degrees away and back |
| oh, -30 | gaze | sideways | -30 to -27 | -10 to 14 degrees (to the target) |
| | lids | `Eye_Ha` | -29 to -24 | 0 to 1.0 |
| | brows | `Brow_Up` both | -28 to -21 | to 1.0 |
| | mouth | `Mouth_Doya02` out, `Mouth_A01` in | -27 to -20 | 0.64 to 0, and 0 to 1.0 |
| | mouth | `Mouth_Line01` | -27 to -20 | 0 to -0.8 |
| *hold* | blink | `Eye_WinkB` both | 13 to 26 | 0 to 1 to 0 |
| *hold* | glance | gaze | 71 to 97 | about 4 degrees away and back |
| innocent smile, 110 | mouth | `Mouth_A01` out, `Mouth_Smile02` in | 110 to 124 | 1.0 to 0, and 0 to 1.0 |
| | gaze | sideways | 112 to 116 | 14 to 0 degrees (to the camera) |
| | lids | `Eye_WinkA` both | 114 to 120 | 0 to 1.0 |
| | brows | `Brow_Smily` both | 114 to 128 | 0 to 1.0 |
| | head | tilt | 113 to 137 | 0 to 8 degrees |

What to notice:

- **The eyes tell first.** On "oh" the gaze lands at -27, the eyes are wide at -24, and the mouth is open at -20. Ten frames in all, and no part waits for another.
- **The smile works the other way.** The mouth leads and the eyes shut into it.
- The mouth total never passes 1.0, because the old shape leaves exactly as the new one comes.
- The hit at 0 lands on a face that has already arrived.

I assumed that the fast part of this move is frames 0 to 60. If you want a beat in the hit freeze (10 frames here), start the fast part at 10. Even a `snap` face needs about 10 frames to arrive, so it would be ready only as the freeze ends. Starting it at -24 or earlier is safer.

---

## 5. The format (machine-readable)

**File the model writes:** the shape from the brief, kept as it is. My tests gave no reason to change its fields.

```json
{ "move": "heavy", "beats": [
    { "at": -208, "beat": "smug", "strength": 0.8, "look": "prop" },
    { "at": -30,  "beat": "oh",   "strength": 1.0, "look": "target" },
    { "at": 110,  "beat": "innocent_smile", "look": "camera", "head_tilt": 8 } ] }
```

| Field | Needed | Allowed |
|---|---|---|
| `at` | yes | whole frame number, 0 is the hit |
| `beat` | yes | a name from the character's list |
| `strength` | no, 1.0 | 0.4 to 1.0 |
| `look` | no, `keep` | `camera`, `target`, `prop`, `away`, `down`, `keep` |
| `head_tilt` | no, the face's own | -12 to 12 degrees |

**What I add beside it: two files the model never writes.** This is the one change to the plan, and it matters more than the fields.

1. **The marks**, taken by script from the move's own timing file, so the model cannot get them wrong:

```json
{ "start": -208, "end": 192, "fast": [[0, 60]], "no_blink": [[0, 14]] }
```

2. **The beat library**, one per character. It holds the weights, the lead, the speed and the unevenness. Full file: [`alice_beats.json`](H08-scripts/alice_beats.json). One entry:

```json
"smug": { "speed": "slow", "lead": "eyes", "one_sided": true,
  "mouth": { "Mouth_Doya02": 0.8 },
  "lids":  { "Eye_Jito": 0.55 },
  "brow":  { "Brow_Up_L": 0.8, "Brow_Down_R": 0.5 },
  "head":  { "tilt": 5, "nod": 2 } }
```

**Bone faces (Star Rail models).** The model's file stays the same. Only the library changes: each beat names a bone pose for the brows, lids and mouth instead of shape weights. The timing checks still fit, but the mouth and lid limits must be measured again for each model (**guess**, not tried).

**Getting it into Godot.** Godot's `Animation` has blend shape tracks and a method to insert keys at a time in seconds [S14] (verified in its documentation source). So the output can become an ordinary animation: seconds = (frame - start) / 60. The heavy attack needs 538 straight keys to stay within 0.004 of the curves. The importer is **not written and not tested**. It must replace the 5 frame whole-face fade while a track plays, and leave the speaking layer on top.

---

## 6. Instruction sheet for the small model

Paste this as it is. The script fills in the parts in `< >`.

```text
You write face tracks. Reply with one JSON file and nothing else.

The move runs from frame <START> to <END>. Frame 0 is the hit. 60 frames = 1 second.
Fast part: <FAST>. Nobody can read a face there.

1. Read the words. Pick one beat for each feeling, in the same order.
2. Use only these beats: <BEAT NAMES>.
   Closest one if the word is missing: smirk = smug, shock = oh, laugh = happy_shut.
3. Set "at", the frame where the face starts to change:
   - never in the fast part, and not in the 12 frames before it
   - 45 frames or more after the beat before it
   - 30 frames or more before the end
4. Set "strength" from 0.6 (light) to 1.0 (full).
5. Set "look": camera, target, prop, away, down or keep.
6. "head_tilt" is optional, -12 to 12.
7. Never write shape names, blinks, delays or lip movement. The script adds them.
8. If you get a message starting with FAIL, change only what it names and send the whole file again.
```

**Example 1.** Words: "She is smug over her gadget, then oh, then an innocent smile." Move -208 to 192, fast part 0 to 60.

```json
{ "move": "heavy", "beats": [
    { "at": -208, "beat": "smug", "strength": 0.8, "look": "prop" },
    { "at": -30,  "beat": "oh",   "strength": 1.0, "look": "target" },
    { "at": 110,  "beat": "innocent_smile", "look": "camera", "head_tilt": 8 } ] }
```

Why it works: "oh" starts 30 frames before the hit, so it is finished in time. The smile waits until the fast part is over.

**Example 2.** Words: "After winning she looks away with a half smile, grins at us, then winks." Move 0 to 240, no fast part.

```json
{ "move": "win_pose", "beats": [
    { "at": 0,   "beat": "half_smile", "strength": 0.8, "look": "away" },
    { "at": 70,  "beat": "grin", "strength": 0.9, "look": "camera" },
    { "at": 150, "beat": "wink", "look": "camera", "head_tilt": 6 } ] }
```

Why it works: each face gets more than a second, and the last one has 90 frames to be enjoyed. Both examples build with no message (verified).

**What a refusal looks like:**

```text
FAIL BEATS beat 1: no beat 'smirk'; use one of: neutral, half_smile, smug, grin, ...
FAIL BEATS beat 3: frame 10 is inside the fast part 0 to 60, where a face cannot be read; use -24 or 60
```

Each message says what to write instead. Allow two tries, then hand the file to a person (**guess**).

---

## 7. What is unknown or disputed

- **Never seen in the game.** I had no Godot here. The pictures come from my own small drawing script using Alice's real shapes, without the game's shading. It still shows a sliver of iris on shut eyes. Check that in the game.
- **No normal small model was tested.** Only a 135 million parameter one ran here. Test the model you will really use on the same ten moments with `small.py`.
- **Star Rail and Genshin timing was not measured.** The timing comes from Live2D's sample characters, which are flat drawn anime characters. Their gaze moves slowly (middle 26 frames); I chose fast eye jumps of 3 to 4 frames instead, as real eyes do, and that is a **guess** for H03 to settle. H01 did measure some Star Rail clips. Where it differs, see section 1.9.
- **The step from numbers to feeling.** Nobody has judged whether 72 still frames or 14 frames of delay feel right for Alice. A person should compare three versions.
- **Raw keys from a large model** are disputed: about three times worse in one test, but only 1.15 to 1.45 times on a smaller set in the same paper.
- **Vision models on 3D anime faces:** I found no test at all. The manga test is from 2024 and newer models may do better.
- **Searching was limited.** General web search was switched off for this account, so I used arXiv, the Japanese paper index CiNii, J-STAGE, GitHub and the makers' own pages. A Japanese search for language models with character expressions gave 0 results, and a wider one gave 6 papers.
- **Chinese search failed.** Baidu Scholar and Wanfang both asked for a human check, and I left it alone. So Chinese studio talks and papers are missing here.
- **Developer talks:** CD Projekt Red's free 2016 talk on The Witcher 3's dialogue system [S15] probably covers scripted acting close to this idea. I read only its page, not the 59 minute video, so I take no numbers from it. I found no Star Rail or Genshin talk on this topic in what I could search.

---

## 8. The short version: format, limits, check list

**Format:** `at`, `beat`, `strength`, `look`, `head_tilt`. Marks and library come from scripts.

**Limits**

| Limit | Value |
|---|---|
| Largest weight | 1.0 (`Mouth_Line01` down to -0.8) |
| All mouth shapes together | 1.0 |
| Lid closure per eye | 1.45 |
| Largest jump in one frame, brow or mouth | 0.30 |
| Shortest time between beats | 45 frames |
| Shortest mouth hold | warn 30, refuse 12 |
| Longest fully still face | warn 72, refuse 110 |
| Longest time without a blink | 360 frames |
| Part changes in one second | warn over 8, refuse over 12 |
| Changes with all parts on the same frame | refuse when over half, from 2 changes up |
| Beat strength | 0.4 to 1.0 |
| Smallest picture change between beats | 1.5% of a 256 pixel close-up |

**Check list, in this order**

1. `repair.py` mends spelling, strength and frames, and prints every change.
2. `check_beats` refuses unknown names, bad frames and repeated faces.
3. **A person or second model reads the beats against the words.** Right faces, right order?
4. `build` makes the curves.
5. `lint` checks weights, mouth, lids, shut-eye switch, jumps, same-frame changes, stillness, holds, busyness, straight lines, blinks, fast part, and that each face arrives.
6. `picdiff.py` checks that neighbouring faces look different.
7. Optional: a vision model names each close-up. A wrong name is a warning.
8. A person watches it once at full speed in the game's own camera.

---

## 9. The scripts

All in [`H08-scripts/`](H08-scripts/), plain Python, tested on Linux.

| File | What it does |
|---|---|
| `facetrack.py` | Repairs, checks and builds a track, then checks the curves. Needs only Python |
| `repair.py` | The repair step |
| `alice_beats.json`, `heavy.json`, `heavy_marks.json`, `win.json`, `win_marks.json` | Library and both examples |
| `faults.py`, `today.py`, `pros.py` | Planted faults, today's heavy attack, Live2D clips |
| `small.py`, `small_when.py` | The tiny-model test (needs `llama-cpp-python` and a model file) |
| `face.py`, `glb.py`, `rast.c`, `strip.py`, `picdiff.py` | Draws Alice's face and compares pictures (needs numpy, Pillow and a C compiler; `rast.c` must be built to `rast.so`) |
| `test-results/` | Raw results behind the tables above |

The test and drawing scripts still hold folder paths from my work machine. Change those at the top before running them.

---

## 10. Sources

All opened 2026-12-24.

- **S1** Zhao, Wang, Lu, Ji, "Layered Director Notes for Facial Motion Generation", 26 Nov 2026. https://arxiv.org/abs/2611.35478 (read: section 4.6, Tables 4 and S21, vision model test)
- **S2** Tam and others, "Let Me Speak Freely?", v3, 14 Oct 2024. https://arxiv.org/abs/2408.02442 (abstract only)
- **S3** pixiv, ChatVRM, commit `b542aa0`. https://github.com/pixiv/ChatVRM (code read)
- **S4** Open-LLM-VTuber, commit `992309c`. https://github.com/Open-LLM-VTuber/Open-LLM-VTuber (read: `prompts/utils/live2d_expression_prompt.txt`, `src/open_llm_vtuber/live2d_model.py`)
- **S5** TalkingHead, commit `7dfb8c0`. https://github.com/met4citizen/TalkingHead (read: `modules/talkinghead.mjs`, `animEmojis`)
- **S6** Cherakara and others, "FurChat", SIGDIAL 2023. https://arxiv.org/abs/2308.15214 (abstract only)
- **S7** Matsuura, Nakayama, Onuma, Sato, Minami, "GPT-4を活用した感情・対話行為分析を組み込んだシチュエーショントラック対話システム", JSAI SIG-SLUD 99, Dec 2023, pages 96 to 101. https://doi.org/10.11517/jsaislud.99.0_96 (abstract only)
- **S8** VRM Consortium, VRM 1.0 expressions, commit `94e82dd`. https://github.com/vrm-c/vrm-specification/blob/master/specification/VRMC_vrm-1.0/expressions.md
- **S9** Live2D Inc., Cubism Web Samples, commit `b7d5a30`. https://github.com/Live2D/CubismWebSamples (sample motions measured)
- **S10** "Emo3D", 2 Oct 2024. https://arxiv.org/abs/2410.02049 (read, results included)
- **S11** "MangaUB", 26 Jul 2024. https://arxiv.org/abs/2407.19034 (read, results included)
- **S12** "EmoNet-Face", v2, 27 May 2025. https://arxiv.org/abs/2505.20033 (abstract only)
- **S13** "EmoteGPT", 2 Jul 2026. https://arxiv.org/abs/2607.02674 (abstract only)
- **S14** Godot, documentation source of `Animation`, `master` branch. https://github.com/godotengine/godot/blob/master/doc/classes/Animation.xml (`TYPE_BLEND_SHAPE`, `blend_shape_track_insert_key`)
- **S15** Piotr Tomsinski, CD Projekt Red, "Behind the Scenes of Cinematic Dialogues in The Witcher 3: Wild Hunt", GDC 2016. https://gdcvault.com/play/1023285/Behind-the-Scenes-of-the (page only)
- **H01, H05**: the reports of the same names in this folder, read in part.
- **D02**: the project's earlier report on faces and eyes, used only as the brief sums it up.
- **Project code** at commit `8f004d8`: `game/battle/face_player.gd`, `pipeline/alice/face_shapes.json`, `content/audio/mouth/alice.tres`, `docs/pipeline/face-expressions.md`, and the heavy attack's timing file.
