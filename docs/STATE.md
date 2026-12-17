# State (one page: keep it under 60 lines)

> **Read this first.** Where the project stands and what to do next. One short line per finished item here; the details go at the bottom of `docs/state-log.md` (search it by item code, don't read it whole).

Last updated: 2026-12-17. Setup on a new PC: `docs/handoffs/START-HERE.md`.

## Next
The four milestones in `docs/research/BUILD-ORDER.md`, picture first. Start with `M1.1` (obsidian floor, sky and light), then `M1.2` (the first real Star Rail enemy).

## In progress (other sessions, 2026-12-17)
- Archer, Mydei and Saber: the toon look and everything else Welt got (`M4.1`).

## What works today
- **Rules:** turn order, skill points, energy, damage, statuses, layers and breaking, boss, back row, support zone, the node-map run. Frozen; the owner hasn't played the run, back row or support zone.
- **Battle tools:** rehearsal (`tools/godot.sh run -- --rehearse=welt`, keys 1 to 4, R replays), slow motion F6, pause F7, step F8, tuning panel F10, hot reload F9.
- **Feel:** one hit-stop, one clock per fighter (clip and cloth stop together), one capped shake, white hit flash, victim shake, squash and knockback, impact frame on crits and kills, one safety limit for large flashes.
- **Look:** Welt has the full toon look (ramps, face shadow, ink outline). AgX colours, lighting presets per stage, layered hit effects (`SceneFx`), weapon trails.
- **Camera:** named shots, keyed camera moves, whip-pan on the basic attack, a framing test against the HUD.
- **Pipeline:** a Star Rail hero goes from game files to a playable skin (`docs/workflows.md`). Enemies export too (`docs/research/results/16b-monster-export-test.md`), not yet in the game.
- **Saber:** playable hero with her own clips, sword and toon look (`tools/godot.sh run -- --rehearse=saber`; notes in `docs/pipeline/saber-journey.md`).

## What still looks unfinished
- The battle stands on the green marsh stage, against a robot made of boxes.
- The HUD has letters for portraits, rounded boxes and small text.
- Light hits are quieter than the music, and the boss-break sound clips.
- Welt's light and heavy moves use copies of the basic attack's timing.
- Enemy turns, the kill, battle start and victory have had no polish.

## Freeze
No new waves, bosses, systems, run or shop work until the golden stage is done.

## Waiting for the owner
- Tune Welt's moves in rehearsal (gate 2 in the build order).
- Run balance numbers (`content/run/run.tres`) are placeholders. The old 47% boss win rate came from a bot that never uses ultimates, so it means little.

## Done, newest first
- 2026-12-17: Mydei has the toon look and 60 fps clips (Saber still to do).
- 2026-12-17: `D02`: hero ultimates play from a timeline file on the cue player, with the same timing as before.
- 2026-12-17: Archer has the toon look and 60 fps clips; `tools/pipeline/toon_setup.py` sets up the next hero (Mydei and Saber still to do).
- 2026-12-17: all 30 research results read, plan rebuilt as four milestones; enemy export proven; D01, B18 to B25; Ashbrand's ember hit.
- 2026-12-16: B12 to B17 (hit reaction, timelines, toon shader, face shadow, outline).
- 2026-12-15: B07 to B11 (flash, warm-up, one clock, coat, shake).
- 2026-12-14: B01 to B06, phase B finished, Welt's kit and sounds.
