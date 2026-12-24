# H03: Eyes

> **Read this first:** one self-contained research task. Priority: **High**. Save the answer as `docs/research/faces/results/H03-eyes.md`.

## The question

What must the eyes and lids do so a character looks like it is seeing and thinking?

## Find out

- **Saccades** (the quick jumps of the eyes from one point to another): how often, how far in degrees, how many frames, for an anime face in close-up and at rest.
- Where the gaze goes in thinking, pride, surprise, shyness and aiming.
- Blinks: when to blink on purpose (before a new expression, on a head turn, on a gaze jump), half blinks, double blinks, slow blinks, and what each one means.
- **Lids following the gaze**: how far the upper and lower lid move per 10 degrees of eye turn.
- Pupil size and eye-light (the white highlight dot) size and shape changes: when anime uses them (surprise, menace, joy), by how much, over how many frames.
- How anime eyes move on a model: eye bones turned, pupil surface moved or scaled, texture shifted. Which is safest so the iris does not leave the eye.
- Eyes before head: the delay in frames, and how the eyes return to centre as the head arrives.
- End with limits: maximum eye turn in degrees, pupil scale range, saccade table, blink table.

## What we already know, don't repeat

Earlier research in this project found these (call them D02, faces and eyes, and D06, sound timing; you do not have those reports). Check them only if you find something that says otherwise.

- D02: eye turns are invisible in ordinary battle shots (under one pixel for 10 degrees); the head is the gaze there. Eyes matter in close-ups.
- D02: people's eye jump starts about 2 frames before the head; 90% of jumps are under 15 degrees; the VRM avatar format's example turns an anime eye only about 10 degrees.
- D02: people blink 11 to 19 times a minute; Star Rail's blink is 3 close, 1 shut, 4 open frames; big head turns bring a blink.
- D02: Godot 4.8 has `LookAtModifier3D`, which turns a bone toward a target. Naughty Dog adds small eye darts in face idles.
- Wanted now: the lid follow, pupil and highlight numbers, and a working recipe for a model with eye bones plus separate pupil and eye-light surfaces.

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
{ "gaze": [
    { "at": 0,  "look": "target", "frames": 2 },
    { "at": 40, "yaw": -8, "pitch": 5, "frames": 3 },
    { "at": 70, "look": "camera", "frames": 2, "blink": true } ],
  "pupil_scale": [[0,1.0],[40,0.85]],
  "highlight_scale": [[0,1.0],[70,1.2]] }
```

Mark every claim **verified** (you read the original source or measured it), **reported** (someone else said so) or **guess**. Say plainly when something could not be found. Do not invent numbers.
