# Architecture

Summary: the combat core (data types, content registry, battle simulation, events) exists and
is tested headless. The 3D battle scene that plays the events back is next.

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
battle scene            plays the events back as animations and numbers (next step, M1)
(game/battle/)
```

## Exists now

### Data types (`game/content_types/`)
Custom Resources (a `.gd` class with `@export` fields; values saved as `.tres` in `content/`).
None of them hold a real default number: a missing value shows up as 0 and the validator complains.

| Type | What it is |
|---|---|
| `BalanceConfig` | Global tuning: skill-point start and cap, the turn-order constant, the defense constant, crit chance and multiplier, energy per hit taken, minimum damage |
| `SkillData` | One action: kind (basic, skill, ultimate), skill-point change, energy gain and cost, target rule, a list of effects |
| `EffectData` | Base class for "one thing a skill does to one target". `DamageEffect` (multiplier of the caster's attack) and `HealEffect` (multiplier of the caster's attack or the target's max HP) exist |
| `CharacterData` | A hero: stats, basic, skill, ultimate, default skin, skins list |
| `SkinData` | Looks only: placeholder color, optional model scene, optional portrait. Never stats |
| `EnemyData` | An enemy: stats, the skills its AI picks from, one skin |
| `EncounterData` | The enemies of one fight |
| `SandboxConfig` | The test battle the scene loads: party, encounter, random seed |

New kinds of effects (buffs, shields, damage over time) are new `EffectData` subclasses that
override `apply()` and `validate()`. Skills just list them; no existing code changes.

### Content registry (`game/content/`)
- `ContentRegistry` (plain class): walks `res://content` with `ResourceLoader.list_directory`
  (works in exported builds, unlike `DirAccess`), loads every `.tres`/`.res`, and indexes it by
  type (the script's `class_name`) and `id`. Helpers: `character(id)`, `skill(id)`, `skin(id)`,
  `enemy(id)`, `encounter(id)`, `balance()`, `sandbox()`, `find(type, id)`, `all_of(type)`.
- `reload()` reloads with `CACHE_MODE_IGNORE_DEEP`, so a file and everything it points at are
  read fresh from disk. The resources are new objects afterwards: fetch them again.
- Autoload `Content` (`game/content/content.gd`): one shared registry, loaded at startup.
  `Content.reload()` reloads and emits `reloaded` (meant for a debug hot-reload key).
- `ContentValidator`: the data checks (duplicate ids per type, empty ids, missing skills,
  skills with no effects, stats at or below 0, skin mistakes, empty encounters or party,
  impossible balance values). `tools/validate_content.gd` runs it in `tools/verify.sh`.

### Battle simulation (`game/combat/`)
- `Combatant`: one unit in a battle with its own copy of the stats (the data is never changed).
  `key` is unique per battle (e.g. `party_0_ashbrand`) so the scene can map units to models.
- `BattleSim`: the rules. Built from party, enemies, a `BalanceConfig` and a seed, or with
  `BattleSim.from_sandbox(sandbox, balance)`.
  - Turn order: each unit's action value starts at `action_value_base / speed`; the lowest acts,
    time moves forward by that amount, and the actor resets. Ties go to the party, then slot order.
  - Skill points are shared by the party (start and cap from `BalanceConfig`). A skill's
    `skill_point_change` is added on use; a skill that would go below 0 can't be used.
  - Energy: gained from each skill's `energy_gain` and from each hit taken; an ultimate needs
    `energy >= energy_cost` and spends it.
  - Damage: `attack x multiplier`, crit roll, then `x (1 - def / (def + defense_constant))`,
    rounded, at least `minimum_damage`.
  - Enemy AI: a random usable skill and a random valid target, through the seeded generator.
- `EffectContext`: what an effect gets while a skill resolves (caster, balance, random
  generator) plus `deal_damage()`, `heal()` and `change_energy()`, which apply the rules and
  record events. Every effect goes through these so the rules stay in one place.
- `BattleEvent`: one thing that happened. Types: `TURN_STARTED`, `ACTION_USED`, `DAMAGE_DEALT`
  (amount, crit flag, HP after), `HEALED`, `UNIT_DEFEATED`, `SKILL_POINTS_CHANGED`,
  `ENERGY_CHANGED`, `BATTLE_ENDED` (outcome). `describe()` gives a one-line text form.

### The API the battle scene uses
```gdscript
var sim := BattleSim.from_sandbox(Content.registry.sandbox(), Content.registry.balance())
play(sim.start())                               # the first TURN_STARTED
# each turn:
sim.current_actor()                              # Combatant whose turn it is (null when over)
sim.is_player_turn()
sim.available_actions()                          # all the actor's skills, for buttons
sim.usable_actions() / sim.can_use(skill)        # which buttons are enabled
sim.valid_targets(skill)                         # for target selection
play(sim.perform(skill, target))                 # target ignored for ALL_* and SELF skills
play(sim.run_enemy_turn())                       # on enemy turns
sim.preview_turns(8)                             # the turn-order strip
sim.party, sim.enemies, sim.skill_points         # for HP bars and the skill-point display
sim.outcome                                      # ONGOING, VICTORY, DEFEAT
```
`perform()` returns an empty list and changes nothing when the action isn't allowed.
Every list of events ends with the next `TURN_STARTED` or with `BATTLE_ENDED`.

### Also exists
- `game/main/main_menu.tscn`: Start opens the battle scene, Quit exits.
- `game/battle/battle_placeholder.tscn`: an empty 3D stage (floor, light, fixed camera) and a back button.
- `game/boot/screenshot_tool.gd`: an autoload that saves a screenshot when the game is started
  with `-- --screenshot=...`. It does nothing otherwise.
- `tools/check_magic_numbers.sh` (a `verify.sh` step): fails if `game/combat/` or
  `game/content_types/` contain number literals other than 0 and 1, unless the line ends with `# tune-ok`.

## Planned
- **Battle scene (rest of M1)**: capsules at fixed positions colored by each unit's skin,
  buttons for basic / skill / ultimate, target picking, the turn-order strip, damage numbers,
  win and lose screens, a debug key that calls `Content.reload()`.
- **Out-of-turn ultimates (M3)**: in the style the game is inspired by, an ultimate can be
  fired between turns. For now an ultimate is used on the hero's own turn and takes that turn.
- **More effects (M3)**: buffs and debuffs, shields, damage over time, action-value pushes, as
  new `EffectData` subclasses. Per-unit crit stats if wanted (crit is global in `BalanceConfig` now).
- **Run layer (M5)**: encounters in a row, currency, shop, saving. Undecided.

## Why split simulation and presentation
- Rules can be tested headless in milliseconds, without rendering.
- Visuals can be swapped (capsules now, real characters later, skins) without touching rules.
- A skin changes only the presentation side; gameplay comes from one definition per character.
