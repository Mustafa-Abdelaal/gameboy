# Roadmap

> **Read this first.** Since 2026-12-13 the work is the golden battle (next section): one battle polished to finished quality before any new systems. Below it, the older plan is a list of phases. Each phase is a playable game that adds something big to the last one, and each is split into features. Phase 0 is done. The plan is being charted in `docs/wayfinder/map.md`; phase 1 gets a full spec once its tickets are closed.

## Current priority: the golden battle (set 2026-12-13)

The game's systems are far ahead of its look: mannequins and shape-built enemies on a green field. So new gameplay systems are frozen (run, shop, back row, support stay as they are) until one battle looks and feels like a finished game. **The freeze holds: no new waves, bosses or systems.** How the work is run: `.claude/skills/production-director/SKILL.md`. Current state and next item: `docs/STATE.md`. Polish list: `docs/polish-checklist.md`.

| Phase | What it delivers | Status |
|---|---|---|
| A Direction (owner, no AI) | `docs/art/target.md` filled in, 5 to 10 reference stills in `docs/art/reference/`, the beat sheet for one attack | done (2026-12-13) |
| B Make the battle tunable | One Opus planning session writes `docs/specs/07-golden-stage.md`: split `battle.gd` into a cue player, a camera director, a HUD scene and a boss presentation; one AnimationPlayer sequence per move archetype with call-method cue tracks (contact, hitstop(tier), shake(tier), vfx, sfx, cam(shot)). Tuning tools come FIRST: slow motion keys (0.25x and 0.1x), replay last action, pause and single-step, debug sliders for hit-stop, shake and blend. One hit-stop system, not two. Overlapping beats. Plan: `docs/specs/07-golden-stage.md` (six jobs) | **in progress** |
| C One perfect attack | One hero, one enemy, one basic attack. The owner tunes it by playing; the AI fills gaps, one item per session | planned |
| D The golden battle | Copy the sequence to the other archetypes, then ultimate, enemy turn, defeat, victory, next wave | planned |
| E Prove the swap | A second backdrop and a second ready character with zero code change. Only then unfreeze the run and shop | planned |

**Research feeds the phases (2026-12-14).** Fifteen research results are in `docs/research/results/`. They are advice to check, not decisions. The route from result to build is in `docs/research/README.md` ("After a result lands"); the ordered build list will be `docs/research/BUILD-ORDER.md`. Roughly: bug fixes and data tweaks (briefs 04, 07, 08, 09, 13, 14) before phase C; the look and effects (02, 05, 06) and the feel pieces (10, 11) during phase C; ultimates (12), enemy readability (15) and sound (03) in phase D.

The golden-stage kit (what phase B builds):
| Piece | What it is |
|---|---|
| Stage scene | A scene with a lighting preset (`.tres`) and a swappable backdrop |
| Camera rig | Named shots (overview, actor, target, ultimate) with eased blends. Phantom Camera is an option (MIT, Godot 4.4+) |
| Move sequences | One AnimationPlayer sequence per move archetype with cue tracks |
| Character contract | What a ready character must provide (`tools/anim/ready_check.sh`, skin file, hit marks) |
| Feedback library | Hit-stop, shake and VFX by tier (light, heavy, crit, ultimate) |
| HUD | Built as `.tscn` scenes, not in code |

Status values: **done**, **in progress**, **next**, **planned**.

| Phase | What it delivers | Status |
|---|---|---|
| 0 Foundation (was M0 and M1) | Godot project, `tools/`, verify, tests, the data-driven battle core (speed order, skill points, energy, damage, win and lose) and a 3D battle scene with capsules | done |
| 1 Demo | Main menu (Start, Options/Settings, Exit), team select (6 offered, pick 4), endless mode with 4 front-row characters, Basic, Light, Heavy and ultimate, hit counts, damage numbers on every hit, free humanoid models with animations | next (being planned) |
| 2 Back row | Assist moves, ultimates from the back row, swapping rows, buffs and debuffs | built but unplayed (everything is in, the owner has not played it yet; not 'done') |
| 3 Support zone | Permanent-buff and charging supports, supports that reward Light or Heavy moves, slot limits reach 5 front, 8 back, 3 support | built but unplayed (rules and screens are in with placeholder skills; the owner has not played it yet; not 'done') |
| 4 The run | Node map, shop to buy and upgrade characters, random starters, account progression that unlocks slots, saving a run | built, unplayed (see below) |
| 5 Roster and content pipeline | The tools to design a character and add it to the game, stock moves with random multipliers, tuning tools | planned |
| 6 Original characters and polish | The owner's own models, art and sound | planned |
| 7 Friend trial by code | A limited multiplayer: a friend joins with a code to try the game | planned |

The feature lists inside each phase come from the tickets in `docs/archive/wayfinder/tickets/`. Turn order stays speed-based; the reason is `docs/adr/0001-speed-order-turns.md`.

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

## Phase 4: what the owner still must check
Phase 4 (the node-map run: rules in `game/run/`, screens in `game/run_ui/`) is built but nobody has played it. Account progression is not built (skipped on purpose). Saving a run is built: autosave at every node, Continue on the main menu. Check:
- Main menu: "Start (endless)" still works as before; "Run" opens the length pick (Short / Normal / Long), then the map.
- Map: layers read left to right, lines link the right nodes, the pickable nodes are clearly highlighted, cleared ones dimmed, long maps scroll sideways (seen at 1280x720 only, mid-run view of a Long map).
- A fight node opens the normal battle (the top-right label shows the node kind), then a Victory panel with the gold won and Continue; a defeat goes to the run-over screen.
- Shop: buying a new hero or a duplicate (star goes up), the heal item, greyed-out cards when you are short on gold or at max star. Rest: the 3 cards.
- Escape in a run fight, then Give up: should go straight to the main menu.
- Not seen on screen: the battle screen in run mode, the victory panel, the run-over screen (only the headless smoke test `tools/smoke_run.sh` walked them). Shop and rest cards have a very faint outline.
- Account progression was cut back on 2026-12-12 (no Shards, Collection shop, slots or buffs; see `docs/archive/specs/03-meta.md`). Left: locked difficulties (a win unlocks the next one), the squad pick before a run from a fixed roster in `content/meta/meta.tres`. Check by hand: finish a Short run and see Normal unlock. Delete `user://profile.json` to reset.
- Balance (gold, prices, enemy growth, boss) is all placeholder in `content/run/run.tres`.

## Anime VFX pass (built, not yet judged by the owner)
Star bursts, rings, speed lines, crit flash, hit shake by damage share, a hero ultimate cinematic, and status effects with looping auras, all tuned in `content/presentation/vfx.tres`. Details in `docs/architecture.md`. Check it in play: the ultimate cinematic length and dimming, whether hits feel punchy but not noisy, and bleed/arrow effects (small and hard to see against the green stage). Boss moments are now on screen (see the Hollow Tyrant line below).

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
- Every number and move listed under "Placeholders to design" in `docs/archive/handoffs/2026-12-12-demo-build.md` is a stand-in, not design.

Character pipeline (a new 3D model to a playable skin, one command per step): `docs/pipeline/README.md`.
Making a character from stock move templates (numbers rolled once, then baked into files): `tools/make_character.sh`, `docs/pipeline/make-a-character.md`; four proof characters (vexa, garrow, zephyra, orrin) exist but are not in the run roster.

Battle stages: six placeholder environments (marsh, ruins, cave, forest, ember wastes, boss arena) in `content/stages/`, picked per wave or per run node. See `docs/architecture.md`, "Stages".

Hollow Tyrant on screen (built, not yet played by hand): wide boss bar, telegraph aura and marker, break meter, BROKEN!, phase cinematic, bigger boss with a tint per phase, pop-in summons. Check by hand: play to the boss node (or use `--boss`) and see whether the red warning and marked hero read at a glance, the break meter is clear, the phase cinematic is not too long, the boss size (`body_scale` in its skin) and tints suit you, and the notices do not cover important things.
