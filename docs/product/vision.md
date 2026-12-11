# Vision

## What it is
An original turn-based roguelike RPG made by the owner to learn game development.
Working title: "Untitled Roguelike RPG" (change `application/config/name` in `project.godot`).

## The combat (inspired by Honkai: Star Rail's style, not a copy)
- **Turn order by speed.** Each character has a speed number. Faster characters act more often.
- **Three actions per character.** A basic attack, a skill, and an ultimate.
- **Shared skill points.** The team shares one pool. Basic attacks add a point, skills spend one.
  The pool has a cap.
- **Energy.** Acting and getting hit fill a character's energy. A full bar unlocks the ultimate.
- All the numbers (speeds, costs, caps, energy amounts, damage formula) live in `content/` data
  files so the owner can tune them without touching code.

## The run (planned, the owner designs the details later)
A roguelike run: a series of encounters, a currency earned from fights, and a shop between
fights. Encounter types, rewards, shop contents and saving are not decided yet.

## How it looks
- 3D characters on a fixed camera, at set battle positions (allies on one side, enemies facing them).
- Placeholders first: capsules, then free assets (Kenney, Mixamo). The owner's original
  characters come later.
- Later a skins system: one gameplay definition per character, many looks.

## What it is not
Not a clone. No Star Rail character names, art, models, music, ripped assets or mode names.
