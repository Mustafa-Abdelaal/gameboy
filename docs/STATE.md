# State (one page: keep it under 60 lines)

> **Read this first.** Where the project stands and what to do next. One short line per finished item here; the details go at the bottom of `docs/state-log.md` (search it by item code, don't read it whole).

Last updated: 2026-12-20. Setup on a new PC: `docs/handoffs/START-HERE.md`.

## Next
- 2026-12-25: faces move for Saber, Welt, Phainon, Mydei, Archer, Gilgamesh, Gintoki and Mash, and the Star Rail ones open their mouths. Left: `docs/handoffs/2026-12-26-mega/faces-and-style.md`.
- 2026-12-25: Welt, Saber, Archer, Mydei, Alice, Gintoki, Phainon and Gilgamesh have an ultimate splash screen (not yet Madara or Mash), Welt's black hole draws at full size, Mydei's light and heavy are redone. Owner to play.
- 2026-12-25: the battle's screens are in (`G60`, `G64`, `G65`, `G66`, `G68`): opening and wave plates, new on-screen display, win and defeat screens, moving arenas, the boss's swooping big move. Left: second-phase music (`G67`). Owner to play.
- 2026-12-25: living faces: each part of a face moves at its own pace, eyes look at things, close-ups get a face light and brows through the fringe (`docs/plans/living-faces.md`, slices 1 to 3). Left: mouths for Saber, Welt, Phainon and Mydei (slice 4), then the other heroes (`docs/research/faces/hero-face-inventory.md`).
- 2026-12-24: style fit: `tools/pipeline.sh style <id>` makes an outside model match the Star Rail look; Gintoki, Kenshiro and Madara are restyled (`docs/plans/style-fit.md`).
- 2026-12-20: Archer's heavy move has a bow, flying arrows and impact bursts (`G47c2`, original effect).
- 2026-12-20: removed the unused exported Star Rail effect files (about 150 MB) and the old ultimate effects (`G47-8`).
- 2026-12-20: the golden battle has our own effects for all four ultimates, the boss, both small enemies and hits, plus subtitles. Next in `docs/plans/golden-stage.md`: HUD (`G64`), transitions (`G65`), results screen (`G66`). Gintoki and Alice not started.
The owner's full plan (2026-12-19), in `docs/plans/golden-stage.md`, worked one slice at a time by `/route golden` and `/route pipeline`:
- Finish the Star Rail ultimate effects (`G47`), then Milestone 6: the golden battle at Star Rail's polish in everything, with voice and subtitles (`G48` to `G71`).
- Milestone 7: Gintoki in Saber's place, on her clips, looking good (`G72` to `G78`). Milestone 8: Alice, our own model, kit and animations (`G80` to `G89`).

## In progress (other sessions, 2026-12-17)
- Archer, Mydei and Saber: the toon look is done for all three; the rest of what Welt got is in the pipeline plan, part B.

## What works today
- **Rules:** turn order, skill points, energy, damage, statuses, layers and breaking, boss, back row, support zone, the node-map run. Nothing is frozen (owner, 31 December); the owner hasn't played the run, back row or support zone.
- **Battle tools:** rehearsal (`tools/godot.sh run -- --rehearse=welt`, keys 1 to 4, R replays), slow motion F6, pause F7, step F8, tuning panel F10, hot reload F9.
- **Feel:** one hit-stop, one clock per fighter (clip and cloth stop together), one capped shake, white hit flash, victim shake, squash and knockback, impact frame on crits and kills, one safety limit for large flashes.
- **Look:** Welt has the full toon look (ramps, face shadow, ink outline). AgX colours, lighting presets per stage, layered hit effects (`SceneFx`), weapon trails.
- **Camera:** named shots, keyed camera moves, whip-pan on the basic attack, a framing test against the HUD.
- **Pipeline:** a Star Rail hero goes from game files to a playable skin (`docs/workflows.md`). Enemies export too (`docs/research/results/16b-monster-export-test.md`), not yet in the game.
- **Saber:** playable hero with her own clips, sword and toon look (`tools/godot.sh run -- --rehearse=saber`; notes in `docs/pipeline/saber-journey.md`).

## What still looks unfinished
- Welt's light and heavy moves use copies of the basic attack's timing.

## Freeze
Owner, 2026-12-31: nothing is frozen any more. Four lines of work run side by side (see `CLAUDE.md`), and the run's design docs are back in `docs/specs/` (02 to 05). The golden battle itself has two waves and one Star Rail boss.

## Waiting for the owner
- Owner, 2026-12-18: the camera moves, Welt's light and heavy moves and Mydei's signature strike look good.
- Phainon's weapon grip: looks good (owner, 2026-12-18). Nothing to do.
- Run balance numbers (`content/run/run.tres`) are placeholders. The old 47% boss win rate came from a bot that never uses ultimates, so it means little.

## Done, newest first

- 2026-12-20: Welt's heavy has its own effects and camera (`welt-polish.md` slice 3, G54 done). Not seen against the golden enemy group.
- 2026-12-20: Welt's ultimate re-staged around a bigger purple black hole (`welt-polish.md` slice 2). Only seen against one dummy.
- 2026-12-20: Welt's basic and light are ranged casts with our own effects (`docs/plans/welt-polish.md` slice 1).
- 2026-12-20: Welt's effect pictures and shapes (111 PNG, 46 OBJ) are imported into `assets/effects/welt/`, ready for our own effects; nothing uses the new ones yet.
- 2026-12-19 Battle freezes gone on the graphics card (G43): worst frame 43 ms, was 195 ms.
- 2026-12-19: shader warm-up at battle load (G43, stalls not re-measured) and the timed effect player `fx_schedule` (G47-7).
- 2026-12-19: boss holds his sword; floating deaths, F6 slow motion and sound levels fixed; Welt and Saber ultimate effect files exported (G47-1); speed measured (median 140 fps, only first-time stalls left, G43). Next: `/route golden` (G47-2, -4, -7, then the G43 stalls). Owner plays only when effects are done.
- 2026-12-19: live face close-up (G28) and fixes: turn list on enemy turns, break text, close-up aim, Archer camera, victory panel. Left: gates 2-4 (owner), G43 (needs the owner), G40 (skipped).
- 2026-12-19: Mydei's and Saber's effects and ultimates (G36, G37, no voice). Owner to play.
- 2026-12-19: ultimate slow motion and skip (G30), boss turns (G34), Archer's effects and ultimate (G35, no voice). Owner to play.
- 2026-12-19: Welt's ultimate effect (G29), boss entrance (G33), battle opening (G38). Owner to play.
- 2026-12-18: ultimate camera moves (G27) and the victory moment (G39). Owner to play.
