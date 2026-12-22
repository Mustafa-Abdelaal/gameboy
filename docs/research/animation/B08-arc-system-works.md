# B08: Character animation in Guilty Gear Xrd and Strive, Dragon Ball FighterZ (Arc System Works)

> **Read this first:** one self-contained research task. Priority: **High**. Save the answer as `docs/research/animation/results/B08-arc-system-works.md`.

## The question

What exactly makes the character animation in Guilty Gear Xrd and Strive, Dragon Ball FighterZ (Arc System Works) feel the way it does, and how is it made?

## Find out

- Developer talks, interviews and making-of material first (search the makers' own language too).
- Frame-by-frame breakdown of an idle, a basic attack, a skill, a hit reaction and a return: frames per phase, held frames, smears.
- Methods: hand keyed or motion capture, frame rate, bone scaling, swapped meshes, extra bones, camera cheats, faces and hands.
- What a one-person project can copy, ranked by gain for the effort.

## The project (the same in every topic)

- A private turn-based roguelike RPG made in **Godot 4.8** by one person. Combat is inspired by Honkai: Star Rail.
- 3D anime-style characters, mostly seen from a fixed battle camera. Many are models exported from Honkai: Star Rail; others are free or bought humanoid models.
- The goal: take **one model** and turn it into a full character with a full set of moves (idle, three attacks, hit reactions, stagger, defeat, victory, entrance), cheaply. A **small, cheap AI model** will do the work by following a written guide.
- Clips come from three places today: clips exported from the game, free clips from Mixamo and similar, and **recipes**.
- A recipe is a small JSON file of a few key poses. Per body part it lists `time, x, y, z` rotation in degrees. It can rotate hips, spine, chest, neck, head, shoulders, arms, hands, feet and toes, move the hips, place the feet, and curl the fingers. It cannot yet stretch bones, set easing per key, or add effects.
- Ultimate attacks and other cinematics are handled separately from ordinary moves.

## What to send back

Your answer will be merged with many others into one guide that a small AI model follows without searching or guessing. Write for that reader.

1. **Read this first:** three lines: the answer, how sure you are, the one thing to try first.
2. **Findings**, in plain words. Explain every technical term once.
3. **Rules table**, the most important part: `rule (an instruction) | numbers (frames at 60 per second, degrees, metres) | which moves | how to check it (script or eye) | source | mark`.
4. **Symptoms table:** `what looks wrong | likely cause | fix`.
5. **At least one worked example:** a move broken into key poses with their frame numbers.
6. **What is unknown or disputed.**
7. **Sources** with links.

Mark every claim **verified** (you read the original source), **reported** (someone else said so) or **guess**. Prefer developers' own talks, interviews and documentation over fan summaries, and search the makers' own language too. Say plainly when something could not be found. Do not invent numbers.
