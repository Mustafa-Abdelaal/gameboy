# Architecture

Status: **planned**, apart from the parts marked as existing. The combat work (M1) builds it.

## Exists now
- `game/main/main_menu.tscn`: Start opens the battle scene, Quit exits.
- `game/battle/battle_placeholder.tscn`: an empty 3D stage (floor, light, fixed camera) and a back button.
- `game/boot/screenshot_tool.gd`: an autoload (a script Godot starts with every scene) that
  saves a screenshot when the game is started with `-- --screenshot=...`. It does nothing otherwise.

## Planned layers

1. **Data (`content/`)**: Custom Resources saved as `.tres`. The resource classes (for example
   a character definition with stats and skill list, a skill definition, a tuning resource with
   the skill-point cap and formula constants) live in `game/`, the values in `content/`.
2. **Simulation (`game/combat/`, plain classes)**: the battle rules as `RefCounted` GDScript
   classes with no nodes or scenes. Given a battle state and an action, they update the state and
   emit events ("turn started", "damage dealt", "skill points changed", "unit defeated").
   Deterministic: randomness goes through one seeded random number generator, so tests can repeat a fight.
3. **Presentation (`game/battle/`, scenes)**: listens to simulation events and plays them back:
   moves models, plays animations, shows damage numbers, updates the UI. It never changes the
   rules or the numbers.
4. **Run layer (M5)**: encounters, currency, shop, saving. Undecided.

## Why split simulation and presentation
- Rules can be tested headless in milliseconds, without rendering.
- Visuals can be swapped (capsules now, real characters later, skins) without touching rules.
- A skin changes only the presentation side; gameplay comes from one definition per character.
