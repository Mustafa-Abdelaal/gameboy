# Face research

> **Read this first**
> 1. Faces look stiff because every change moves the whole face at once in 5 frames and then nothing moves for 1 to 2 seconds.
> 2. Each file below is one complete task for an outside research agent, which sees only that file.
> 3. The answers are in [`results/`](results/) (since 2026-12-24). What we build from them: [living faces](../../plans/living-faces.md). H07 (mouth sync) came back as a script only, without a report.

## The topics

| File | What it answers | Priority | Done |
|---|---|---|---|
| [H01-living-face-timing.md](H01-living-face-timing.md) | Speed, order and curves of face changes, and what a held face does | High | [x] |
| [H02-how-anime-games-do-faces.md](H02-how-anime-games-do-faces.md) | What Star Rail, Genshin and others really do, against real micro-expressions | High | [x] |
| [H03-eyes.md](H03-eyes.md) | Gaze jumps, blinks, lids, pupils and eye light | High | [x] |
| [H04-face-at-rest.md](H04-face-at-rest.md) | Idle, watching, being hit and low health | Medium | [x] |
| [H05-acted-beats.md](H05-acted-beats.md) | Frame-by-frame recipes for smug, "oh", innocent smile and more | High | [x] |
| [H06-adding-missing-shapes.md](H06-adding-missing-shapes.md) | Making missing shapes by script, texture swaps, copying between models | Medium | [x] |
| [H07-mouth-sync.md](H07-mouth-sync.md) | Lip movement from a voice file in English, Japanese, Chinese | High | [ ] |
| [H08-ai-written-face-tracks.md](H08-ai-written-face-tracks.md) | A file format a small AI can write, with automatic checks | Medium | [x] |
| [H09-close-ups-that-read.md](H09-close-ups-that-read.md) | Camera, light and shading that let a face read | Medium | [x] |

## Which to run first

1. **H01, how a living face moves**: gives the timing rules every other answer uses.
2. **H05, acted beats**: the faces the heavy attack and the ultimate need, ready to build.
3. **H02, how anime games do it**: stops us copying real-human subtlety where anime wants clear poses.

Then H03 (eyes) and H07 (mouth sync, needed once voices are added), then H04, H09, H06 and H08. H08 works best after H01 and H05 are back.

## What is stiff today

A **blend shape** is a stored change of the face, such as "mouth open", mixed in from 0 to 1.

- One move cue names one whole-face expression; all eyes, brows and mouth shapes crossfade together, in a straight line, over 5 frames at 60 a second (`game/battle/face_player.gd`, `content/presentation/face_expressions.tres`).
- Then it is frozen until the next cue. In Alice's heavy attack that is 1.2 to 1.8 seconds at a time.
- Only the blink has timing of its own. The eyes never move, although Alice's model has eye bones, a pupil and an eye light. No mouth follows sound.
- Alice has 11 expressions, and one vowel mouth shape (A).

## Where to save answers

[`results/`](results/), same file name as the topic. When an answer is in, tick its box above.

Earlier answers that cover faces: [D02, faces and eyes](../animation/results/D02-faces-and-eyes.md), [D06, sound and voice timing](../animation/results/D06-sound-and-voice-sync.md).
