# R13: two faults from the review (31 December, 22:20)

From `docs/research/2026-12-31/review-run-and-battle-2200.md`. Both handed at 22:20 to the helper fixing the run faults (`helper-16`).

1. The hero side panel on the team screen shows the wrong Health and Attack. It reads the hero's own file
   (`game/run_ui/hub_hero_panel.gd:63`); the fight uses the run's table plus merge rank and weapon. Kiana shows 800 and 1100,
   the fight uses 2000 and 300.
2. A run saved before a hero was added never offers that hero: `game/run/character_pool.gd:86` reads a missing hero as 0 copies left.

Optional, also handed over: "Nodes cleared: x / y" counts stops on paths not taken, so the total can't be reached.
