# Madara: what is done and what is left (26 December 2026, afternoon)

> **Read this first.** The parts for Madara's new moves (Susanoo, fire, meteors) exist as first versions. **No move has been rebuilt yet:** in the game his light, heavy and ultimate are still the ones the owner rejected. Next step: finish the look of the three parts, then build the moves from `docs/plans/madara-moves.md`.

The owner's decisions are at the top of `session-1-madara.md`. They win over the spec and over older text.

## Where the work is

Everything is on the branch `work/helper-1`, folder `~/gameboy-work/helper-1`. It is **not joined into main**.

## Done

| What | Where |
|---|---|
| Anime and Storm game footage: 16 picture sheets with times, camera order and what gives each move its weight | `inbox/madara/footage/`, start with `NOTES.md` |
| The real recording of the line about the second meteor | `inbox/madara/footage/voice/1_second_meteor_voice_only.wav` |
| Shot-by-shot plan with frames for the light, heavy and ultimate | `docs/plans/madara-moves.md` |
| Shake before the main hit, music that goes out and comes back, a muffled sound | commit `0b88873f`; how to write the rows: `.claude/skills/animate-ultimate/references/card.md` |

STATUS-OF-PARTS

## Traps learned today

- **Memory.** Linux ran out of memory at 15:00 with two sessions running, and restarted. A voice-separating model may have run beside a battle film; that is not proven. Send every Godot, Blender, film, test and sound-model run through `tools/heavy.sh`, and don't run two sessions that film.
- **Commit early.** Work that wasn't committed survived this restart, but anything in `/tmp` was lost.
- One Sonnet helper stopped before comparing the fire with the anime, because it didn't want to copy a scene from someone else's show. Say in the brief that this is a private fan project and that all artwork is drawn by us.
