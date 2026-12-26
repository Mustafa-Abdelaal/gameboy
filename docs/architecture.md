# Architecture (index)

The detail used to live in this one file; since 2026-12-13 it is split into short notes next to
the code. Read only the folder you are working in.

## How the pieces fit

```
content/*.tres          the numbers and names (edit these to rebalance)
      |
      v
ContentRegistry         loads every file under res://content, indexed by type and id
(autoload `Content`)    reload() re-reads edited files while the game runs
      |
      v
BattleSim               the rules: turn order, skill points, energy, damage, healing, AI
(game/combat/)          plain classes, no nodes, one seeded random number generator
      |
      v
Array[BattleEvent]      "turn started", "used skill X", "dealt 120 damage (crit)", ...
      |
      v
battle scene            plays the events back as animations and numbers, one at a time
(game/battle/)          looks and timings from content/presentation/*.tres
```

## Why split simulation and presentation
- Rules can be tested headless in milliseconds, without rendering.
- Visuals can be swapped (capsules now, real characters later, skins) without touching rules.
- A skin changes only the presentation side; gameplay comes from one definition per character.
- A skin can name a base skin and takes everything it does not set itself from it. Read a skin taken from
  content through `SkinData.worn()`; `unit.skin` already is (`docs/decisions/004-skins-with-a-base.md`).


## Where each part is explained
| Folder | What the note covers |
|---|---|
| `game/content_types/README.md` | Every Resource class (characters, skills, effects, enemies, stages, balance) |
| `game/content/README.md` | The content registry (`Content` autoload), hot reload |
| `game/combat/README.md` | BattleSim, events, the API the scene uses, combat rules and action queue, back row, bosses, support zone (rules) |
| `game/battle/README.md` | The battle scene: presentation, hit marks, models and clips, support and back row and status chips on screen, stages, animation map |
| `game/run/README.md` | Node-map run, weapons, endless mode, run save, planned items |
| `game/run_ui/README.md` | Hub screen, screens and the squad handover |
| `game/ui/README.md` | Character icons, preview stage, info panel, gallery |
| `game/audio/README.md` | Audio hub |
| `game/boot/README.md` | Main menu, screenshot tool, the no-magic-numbers check |

Other docs: commands and checks `docs/testing.md`, plan `docs/roadmap.md`, current state
`docs/STATE.md`, glossary `CONTEXT.md`, decisions `docs/decisions/` and `docs/adr/`.
