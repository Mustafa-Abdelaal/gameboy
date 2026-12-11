# Roadmap

Status values: **done**, **in progress**, **next**, **planned**.

| Milestone | What it delivers | Status |
|---|---|---|
| M0 Foundation | Godot project, main menu, empty battle scene, `tools/` scripts, verify, tests, screenshots, docs | done |
| M1 First battle sandbox | Combat rules as plain classes (speed turn order, basic attack / skill, skill points, energy), data in `content/`, capsule placeholders at fixed positions, win and lose | in progress (see below) |
| M2 Presentation | Placeholder models, animations, hit reactions, damage numbers, camera moves | planned |
| M3 Skills and effects | Skill targeting, effects, buffs and debuffs, energy and ultimates in full | planned |
| M4 Menus and roster | Menus, character roster, team select, skins | planned |
| M5 The roguelike run | Encounters, currency, shop, saving a run | planned |
| M6 Content pipeline polish | Better validation, an in-game character workshop for tuning | planned |
| M7 Original characters | The owner's own characters, models and art | planned |

## M1 progress
- **done**: data types for balance, skills, effects (damage, heal), characters, skins, enemies,
  encounters and the sandbox battle; placeholder content (2 heroes, 2 enemies, 1 encounter);
  the content registry with hot reload; the content validator; the battle simulation (turn
  order by speed, shared skill points, energy and ultimates, damage with defense and crits,
  healing, enemy AI, victory and defeat, same seed gives the same battle) and its events;
  the no-numbers-in-code check; tests for all of it.
- **next**: the 3D battle scene that plays the events back: capsules at fixed positions,
  action buttons, target picking, turn-order strip, damage numbers, win and lose screens,
  a hot-reload debug key.

## Open decisions for later
- Git LFS for large binary assets (models, audio). Not used yet; revisit when assets grow.
- Everything about the run structure (M5): the owner designs it.
