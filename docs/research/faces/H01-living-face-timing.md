# H01: How a living face moves

> **Read this first:** one self-contained research task. Priority: **High**. Save the answer as `docs/research/faces/results/H01-living-face-timing.md`.

## The question

How does a face move when it looks alive: how fast each change starts, peaks and fades, and in what order the parts move?

## Find out

- How many frames (at 60 a second) from start to peak (**onset**), at the peak (**apex**) and from peak back (**fade**, also offset) for: a smile, surprise, anger, pain, smugness, effort, relief. Give separate numbers for real people and for hand-made animation.
- In what order eyes, lids, brows, mouth and head move for each change, and by how many frames each follows the one before.
- How uneven left and right should be (**asymmetry**): weight difference and frame difference, and when a face should be perfectly even.
- The easing curve for each (straight line, slow-in, slow-out, overshoot). Overshoot means going a little past the target and coming back; how much, and how many frames to settle.
- What a face does **during a hold** of 1 to 2 seconds so it does not look frozen: drift amounts and timings.
- When a change should pass through neutral or through a blink, and when it should go straight.
- The least length a face must stay to be read.
- End with one table: moment, onset, apex hold, fade, start delay per part, asymmetry, curve.

## What we already know, don't repeat

Earlier research in this project found these (call them D02, faces and eyes, and D06, sound timing; you do not have those reports). Check them only if you find something that says otherwise.

- D02: change the face before or after a big body movement, not during it (Lasseter, 1987). Eyes lead the head by about 2 frames. A new expression should stay at least 30 frames to register.
- D02: people and Star Rail close a blink faster than they open it (close 3, shut 1, open 4 frames in Star Rail's blink).
- D02: Star Rail's hurt face is at its strongest on its first frame and its lids relax over about 32 frames.
- D02: a startle blink starts 1 to 2 frames after a sudden blow.
- So do not re-research blink speed or the hurt face's start. Do research everything about order, curves and holds for the other expressions.

## What we have today

Read from the project's code on 2026-12-24. Nothing was watched on screen for this list. You cannot see the project, so this is all you need.

**Words.** A **blend shape** (also morph target or shape key) is a stored change of the face's surface, such as "mouth open", that can be mixed in from 0 to 1. A **face bone** is a small joint inside the head that pulls the lids, brows or lips. An **expression** is one named look of the whole face. A **crossfade** is a gradual mix from one look to the next. A **cue** is a line in a move's timing file that says "on this frame, do this".

**The two kinds of face we drive.**

- **Shape faces** (Genshin-style models; the main test character, Alice, a grown woman, playful and relaxed, with a big hat). Three separate face surfaces (face skin with mouth, eyes with lids, brows), about 49 differently named shapes. Her eyeballs have four eye bones, a separate pupil surface and a separate star-shaped eye-light surface, and **nothing drives any of these**.
- **Bone faces** (Star Rail models). 63 to 64 face bones, no blend shapes, a handful of face clips exported from the game.

**Alice's whole vocabulary: 11 expressions.** `neutral`, `blink`, `half_smile`, `big_grin`, `delighted`, `smug`, `surprised`, `eyes_shut_happy`, `innocent_smile`, `angry`, `hurt`. Each is one fixed mix of shapes. For example `surprised` is mouth `A01` at 1, eyes `Eye_Ha` at 1.5, both brows up at 1.4.

**Her shape names.**

- Mouth: `A01` (open), `Open01` (barely parts, 1.6 mm), `Smile01`, `Smile02` (open smile), `Doya01`, `Doya02` (smug), `Fury01`, `Angry01` to `04`, `Line01`, `Line02`, `Neko01` (cat mouth), `Wave`, `Pero01`, `Pero02`, `BigTongue01`. **There is only one vowel shape (A); no I, U, E or O.**
- Eyes: `WinkA/B/C` (each left and right), `Hostility`, `Jito` (flat stare), `Tired`, `Ha`, `WUp`, `WDown`, `Wail`, `Lowereyelid`.
- Brows (each left and right): `Up`, `Down`, `Angry`, `Smily`, `Trouble`, `Squeeze`, `Shy`.

**How a change is played.**

- A move's cue names one expression, or `blink`. It cannot say how strong, how fast, or which part first.
- The player then crossfades **every shape of the whole face at once**, in a straight line, over 0.08 s (5 frames at 60 a second). Eyes, lids, brows and mouth start on the same frame and arrive on the same frame.
- After that the face **holds perfectly still** until the next cue. No easing, no overshoot, no settling, no slow drift.
- Asking again for the expression already showing does nothing.
- The only thing that moves by itself is a **blink**: every 2 to 5 s at random, 0.2 s long. The blink also sets every other eye shape to 0, so a half-raised lower lid drops away while it plays (seen in the code, not on screen).
- The head turns toward the target or attacker (at most 35 degrees sideways, 12 up or down, over 0.25 s). The eyes never move on their own.
- No mouth movement follows any sound.

**What that looks like in one heavy attack** (frame counts at 60 a second): `half_smile` held 104 frames (1.7 s), `wide_smile` 74 frames (1.2 s), `surprised` 106 frames (1.8 s), then neutral, two blinks, and `innocent` 82 frames. During each of those holds nothing on the face changes except a possible blink.

**Limits.** No artist. Free tools only. Face data is built by script from a small JSON file, for example:

```json
"half_smile": { "shapes": {
  "Face":     { "Mouth_Doya01": 0.9 },
  "Face_Eye": { "Eye_Lowereyelid": 0.5 },
  "Brow":     { "Brow_Up_L": 0.35, "Brow_Smily_R": 0.6 } } }
```

The blink is the one entry with timing: `"times": [[0, 0], [0.06, 1], [0.1, 1], [0.2, 0]]` (seconds, amount). Godot can key blend shapes over time in an animation, so richer tracks are possible.

## The project (the same in every topic)

- A private turn-based roguelike RPG made in **Godot 4.8** (a free game engine) by one person. Combat is inspired by Honkai: Star Rail: fighters take turns and use a basic, light or heavy attack or an ultimate (the big finishing move with its own cinematic).
- 3D anime-style characters, mostly seen from a fixed battle camera, with close-ups during some moves. Many are models exported from Honkai: Star Rail or Genshin Impact; others are free or bought humanoid models.
- The goal: take **one model** and turn it into a full character with a full set of moves, cheaply. A **small, cheap AI model** will do the work by following a written guide.
- The quality bar is Honkai: Star Rail. Body movement is now judged good. **Faces are judged stiff**, and the small subtle things are what is missing.

## Rules for this research

- Use famous source material (the games and anime themselves) and **talks, interviews and documentation by the original developers**. Do not use AI-made clones or AI-generated imitations as references.
- **Free tools only.** Spend no money. If something only exists as paid, say so and give the free way.
- Plain words. Explain each game-development term once, in one sentence, the first time you use it.
- Search in the makers' own language too (Japanese, Chinese).

## What to send back

Your answer will be merged with others into one guide that a small AI model follows without searching or guessing. Write for that reader.

1. **Read this first:** three lines: the answer, how sure you are, the one thing to try first.
2. **Findings**, in plain words.
3. **Rules table**, the most important part: `rule (an instruction) | numbers (frames at 60 per second, shape weights 0 to 1, degrees, millimetres) | which moments | how to check it (script or eye) | source | mark`.
4. **Symptoms table:** `what looks wrong | likely cause | fix`.
5. **At least one worked example:** a face moment broken into keys with their frame numbers.
6. **What is unknown or disputed.**
7. **Sources** with links.

Also give **a machine-readable JSON example** a script could load. Start from this shape and change it if you have a better one (say why):

```json
{ "beat": "oh", "length": 60,
  "parts": [
    { "part": "lids",  "shape": "Eye_Ha",      "keys": [[0,0],[4,1.0],[50,0.9]], "ease": "out" },
    { "part": "brows", "shape": "Brow_Up_L",   "keys": [[2,0],[8,1.0]],          "ease": "out" },
    { "part": "mouth", "shape": "Mouth_A01",   "keys": [[5,0],[12,0.5]],         "ease": "in_out" } ] }
```

Mark every claim **verified** (you read the original source or measured it), **reported** (someone else said so) or **guess**. Say plainly when something could not be found. Do not invent numbers.
