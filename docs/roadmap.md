# Roadmap

> **Read this first.** The plan is a list of phases. Each phase is a playable game that adds something big to the last one, and each is split into features. Phase 0 is done. The plan is being charted in `docs/wayfinder/map.md`; phase 1 gets a full spec once its tickets are closed.

Status values: **done**, **in progress**, **next**, **planned**.

| Phase | What it delivers | Status |
|---|---|---|
| 0 Foundation (was M0 and M1) | Godot project, `tools/`, verify, tests, the data-driven battle core (speed order, skill points, energy, damage, win and lose) and a 3D battle scene with capsules | done |
| 1 Demo | Main menu (Start, Options/Settings, Exit), team select (6 offered, pick 4), endless mode with 4 front-row characters, Basic, Light, Heavy and ultimate, hit counts, damage numbers on every hit, free humanoid models with animations | next (being planned) |
| 2 Back row | Assist moves, ultimates from the back row, swapping rows, buffs and debuffs | built but unplayed (everything is in, the owner has not played it yet; not 'done') |
| 3 Support zone | Permanent-buff and charging supports, supports that reward Light or Heavy moves, slot limits reach 5 front, 8 back, 3 support | built but unplayed (rules and screens are in with placeholder skills; the owner has not played it yet; not 'done') |
| 4 The run | Node map, shop to buy and upgrade characters, random starters, account progression that unlocks slots, saving a run | planned |
| 5 Roster and content pipeline | The tools to design a character and add it to the game, stock moves with random multipliers, tuning tools | planned |
| 6 Original characters and polish | The owner's own models, art and sound | planned |
| 7 Friend trial by code | A limited multiplayer: a friend joins with a code to try the game | planned |

The feature lists inside each phase come from the tickets in `docs/wayfinder/tickets/`. Turn order stays speed-based; the reason is `docs/adr/0001-speed-order-turns.md`.

## Phase 0 progress (the old M1)
- **done**: data types for balance, skills, effects (damage, heal), characters, skins, enemies,
  encounters and the sandbox battle; placeholder content (2 heroes, 2 enemies, 1 encounter);
  the content registry with hot reload; the content validator; the battle simulation (turn
  order by speed, shared skill points, energy and ultimates, damage with defense and crits,
  healing, enemy AI, victory and defeat, same seed gives the same battle) and its events;
  the no-numbers-in-code check; tests for all of it.
- **done**: the 3D battle scene that plays the events back: capsules at fixed positions
  facing each other, HP and energy bars, skill points, action buttons with costs, target
  picking with rings and a default target (Enter), the turn-order strip, lunges, hit flashes,
  damage, crit and heal numbers, defeated units sinking, enemy turns on their own, victory and
  defeat screens with Restart and Main Menu, F9 hot reload, `--autoplay=<n>` for screenshots
  and tests. Its look and timings are data (`content/presentation/battle_presentation.tres`).

## Open decisions for later
- Git LFS for large binary assets (models, audio). Not used yet; revisit when assets grow.
- The run's design (phase 4) and the new unique turn mechanic: see "Not yet specified" in the map.

## Phase 3: what the owner still must check
Phase 3 is built (support zone rules, team select group, support cards on the battle screen) but nobody has played it. Check:
- Team select: the Support group with its own toggle (clicking picks for support); heroes without a support skill grey out in support mode; each card's "Support:" line reads right.
- Battle: the support card at the right edge is readable and does not cover enemies or buttons (only seen at 1280x720); the charge bar fills as hits land, flashes on a fire, and the heal or skill point arrives.
- A permanent supporter shows "permanent buff" and a "Support: +10% attack" line above the front cards.
- Charge carries into the next wave and the reward screen still works (only covered by the autoplay test, not played by hand).
- The three support skills are placeholders, not design. Not seen: several fires in a row, a skipped fire ("no target"), two supporters (size is 1).

## Phase 2: what the owner still must check
Phase 2 is built (back row, swapping, assists, five statuses, all on screen) but nobody has played it. Before calling it done, play a few endless waves and check:
- Back row: pick a back row in team select, swap a hero in and out, let a front hero fall and pick the replacement.
- Do assist turns feel right (they play by themselves)? Is the back-row card strip readable?
- Statuses: bleed, defense down, shield, attack up and taunt show as chips with stack count and turns; numbers float for bleed ticks and shield hits; taunt limits the target rings.
- Not seen in screenshots by the builder: the shield chip and number, a defense-down chip, the Marsh Brute, the replacement prompt.
- The front-row name tags still overlap each other a little, and chips add to that.
- Every number and move listed under "Placeholders to design" in `docs/handoffs/2026-12-12-demo-build.md` is a stand-in, not design.

Character pipeline (a new 3D model to a playable skin, one command per step): `docs/pipeline/README.md`.
