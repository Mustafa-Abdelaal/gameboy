---
name: content-authoring
description: How to add or change characters, moves, skins, enemies, encounters, the test battle and balance numbers using only .tres data files under content/, how to run the content validator, and the no-numbers-in-code rule with its `# tune-ok` escape. Use before touching anything in content/ or game/content_types/.
---

# Adding game content with data files only

Every gameplay number lives in a `.tres` file under `content/`. You never edit a `.gd` file to
add a character or change balance. Open a file in the Godot Inspector (double-click it in the
FileSystem dock) or edit the text directly; both are fine.

## Where things live

| Folder | Holds | Type |
|---|---|---|
| `content/balance/balance.tres` | Global tuning (skill points, turn order, defense, crits, energy per hit) | `BalanceConfig` |
| `content/characters/` | Heroes | `CharacterData` |
| `content/moves/` | Moves: everything a hero or enemy can do in battle | `MoveData` |
| `content/skins/` | Looks | `SkinData` |
| `content/enemies/` | Enemy types | `EnemyData` |
| `content/encounters/` | Fights (a list of enemies) | `EncounterData` |
| `content/sandbox.tres` | The test battle the battle scene opens | `SandboxConfig` |
| `content/presentation/battle_presentation.tres` | How the battle looks: positions, camera, animation times, colors, number sizes | `BattlePresentationConfig` |

Each file has an `id`. Ids must be unique within a type (a skin and a character may share one).
Files point at each other by path, so one move file can be used by several characters.

## Add a move
1. In Godot: FileSystem, right-click `content/moves/`, New Resource, pick `MoveData`, save as
   `<owner>_<name>.tres` (for example `acheron_basic.tres`). Or copy an existing move file and change it.
2. Fill in `id`, `display_name`, `description`, `kind` (BASIC, LIGHT, HEAVY, ULTIMATE, SUPPORT
   or SIGNATURE, the extra move a weapon gives; ASSIST is retired) and `pick` (what the player chooses: NONE, OPPONENT or ALLY).
3. Costs: `skill_point_change` (positive gives the party's shared points, negative spends them),
   `energy_gain` (energy the user gets after using it), `energy_cost` (ultimates only),
   `counter_cost` and `empties_counter` (see "Give a hero its own counter" below).
4. Add at least one effect to `effects`. Effects can be stored inside the move file. `DamageEffect`
   (`multiplier` of the caster's attack, split over `hits` or `hit_weights`) and `HealEffect` are the common ones
   (both can grow from another stat, see "Choose what a number grows from" below); the others are
   the `*_effect.gd` files in `game/content_types/` (shield, stun, stat change and so on). Each effect has a
   `target` (PICKED, ALL_ENEMIES, ALL_ALLIES or CASTER). If one aims at PICKED, `pick` must not be NONE.

## Choose what a number grows from
`DamageEffect`, `DamageOverTimeEffect` (hurts at the start of each turn), `HealEffect` and `ShieldEffect` have `scale_with`: the stat
that `multiplier` counts. The file saves the number; leave it out for attack.

| `scale_with` | Grows from | Use in |
|---|---|---|
| 0 CASTER_ATTACK | the user's attack | everything (the normal choice) |
| 1 TARGET_MAX_HP | the max HP of the one who gets it | heals and shields only; on damage the content check reports a problem |
| 2 CASTER_MAX_HP | the user's own max HP | everything |
| 3 CASTER_DEFENSE | the user's own defense | everything |

- Health is about ten times attack, so its multipliers are small. A hero with 1200 health and 110 attack: 0.9 of attack = 99, and
  0.083 of health = 99.6. To convert: old multiplier x attack / the new stat. The content check warns at 1 or more of max HP.
- For enemies, keep attack (`scale_with = 0`): a percentage of an enemy's own huge health, or of a hero's health, would hit far
  too hard.
- What raises the stat raises the number: a defense buff makes damage that grows from defense bigger, an attack buff does not.
- Health means the maximum, not what is left.

## Give a hero its own counter
A counter is a pile of points only that hero has: things that happen fill it, and some of the hero's moves spend it. In the hero's
file, set `counter` to a new `HeroCounter`: `id`, `display_name`, `description`, `points_start` and `triggers`. Each trigger is a
`KitTrigger`: `event` (what happens, the list is in `game/content_types/kit_trigger.gd`), `by` (SELF, TEAMMATE or ANY_HERO) and `points`.

| On a move | What it does |
|---|---|
| `counter_cost` = 0 | needs no points (the normal choice) |
| `counter_cost` = 3 | can't be used below 3 points, and takes 3 |
| `empties_counter` = true | takes every point held. With `counter_cost` 0 it also works at 0 points; with 3 it needs at least 3 |

- There is no upper limit, and no field for one. Points start again each fight, stay between waves, and go back to `points_start` on defeat.
- The cost is paid before the move's effects, and what the move itself earns comes after it: a move that empties the counter keeps its own new point.
- An ultimate may run on points alone: `energy_cost` = 0 and `counter_cost` above 0. It must not earn that many back itself, or it
  can be used again and again in one turn (the content check warns).
- A back-row hero collects too. When it lacks the points for light or heavy it plays the other one, else its basic.
- The content check refuses a cost on a basic, a support skill, a follow-up attack, an enemy's move, and any move of a hero without a counter.
- Not there yet: damage that grows with the points held, and the number on the battle screen.

## Add a status that changes a stat
A status is a timed effect on one fighter. New `StatChangeEffect` in `content/statuses/` (`id`, `display_name`, `pop_text`,
`duration` in the holder's own turns), then list the file in a move's `effects`.
- `stat`: ATTACK (0), DEFENSE (1), SPEED (2), DAMAGE_DEALT (3, the holder hits harder) or DAMAGE_TAKEN (4, the holder gets hurt
  more). The file saves the number.
- `share`: how much, as a part of 1. 0.2 = 20% more, -0.2 = 20% less. A speed or damage share must stay above -1.
- `good`: true when it helps the one who has it. Careful with DAMAGE_TAKEN: 0.2 (hurt more) is bad, -0.2 (hurt less) is good. The
  content check warns when this is the wrong way round.
- `max_stacks`: 1 = applying again only restarts the timer, 0 = it piles up without a limit (the normal choice for a stacking one).
- Shares on the same stat add up, from every status, stack and hero. "Dealt" then multiplies with "taken":
  246 damage, 66% more dealt, 20% more taken = 246 x 1.66 x 1.2 = 491.
- Attack up and damage dealt up are not the same: attack also makes heals and shields that grow from attack bigger, and it
  adds up with other attack bonuses. Damage dealt up raises only damage (damage each turn included).

## Add a skin
New `SkinData` in `content/skins/`: `id`, `display_name`, `placeholder_color` (the capsule
color used when there is no model). `model_scene` and `portrait` are optional. Skins are looks only; they
cannot change stats. A colour or outfit variant can name its `base` skin and set only what differs.

## Add a character
1. Make their moves and at least one skin first.
2. New `CharacterData` in `content/characters/`: `id`, `display_name`, `description`,
   stats (`max_hp`, `attack`, `defense`, `speed`, `max_energy`), drag the moves into
   `basic`, `light`, `heavy`, `ultimate` (each move's `kind` must match its slot). `support_skill`
   (used from the support zone) is optional. In the back row the computer plays the same light, heavy and ultimate.
3. Add every skin to `skins`, and set `default_skin` to one of them.
4. A hero not yet in the run and the rosters (no run row or signature weapon) has `pending_roster = true`.
5. To try them in a battle, add the character to `party` in `content/sandbox.tres`.

## Add an enemy
New `EnemyData` in `content/enemies/`: stats, a `skin`, and one or more entries in `moves`. Each entry is an
`EnemyMoveEntry` with the `move`, its `weight` (how often the AI picks it) and a `target_rule` (RANDOM_HERO or
LOWEST_HP_HERO). A move's `pick` is from the user's side, so an enemy's OPPONENT is a hero. Enemies have no
energy (their moves must cost none) and ignore skill points.

## Add an encounter, and pick the test battle
New `EncounterData` in `content/encounters/` with the enemies in battle-position order (the
same enemy can appear twice). Then point `encounter` in `content/sandbox.tres` at it. Change
`rng_seed` there to get a different (but repeatable) battle.

A fight can have several waves in one arena: fill `waves` (each an `EncounterWave` with its `enemies` and an
`is_boss` flag) and leave `enemies` empty. `start_energy_share` (0 to 1, default 0) is the share of max energy every
hero starts the first wave with. Heroes keep HP, energy and statuses between waves. The golden battle is
`content/encounters/golden.tres`; `tools/godot.sh run -- --golden` plays it (wave 1, wave 2, Victory screen).

## Add a camera move
A camera move is a short camera path a move timeline can play (a whip-pan, an orbit, a face close-up).
1. New `CameraMove` in `content/presentation/camera/moves/<name>.tres`: `fps` (key frames per second,
   30 like a timeline; above 0) and `keys`, which are `CameraKey` sub-resources. Each key: `frame`
   (counted at the move's `fps` from the cue; keep them in order; two keys on one frame are a cut), `anchor` (what the camera stands behind or beside: ACTOR, TARGET,
   TARGETS_CENTRE, ENEMIES_CENTRE, PARTY_CENTRE), `look_at`, `back`/`side`/`height` in metres
   (negative `back` = in front of the anchor), `look_height`, `look_share` (0 = look at the anchor,
   1 = at the look_at point), `roll_degrees`, `fov` (10 to 90), `path` (LINE, or ORBIT to circle the
   anchor without cutting through it) and `ease`. Optional `return_shot`: a shot name from the rig to blend back to.
2. Add it to `moves` in `content/presentation/camera/camera_rig.tres` under its name.
3. Put a cue of kind `camera_move` with that `name` in a timeline. The validator rejects names the rig does not have.
4. Judge it in rehearsal (F9 reload, R replay); the F10 panel shows each key's numbers.
Named shots work the same way: add the file and an entry in the rig's `shots`.

## Change the balance
Edit `content/balance/balance.tres`. The fields:
- `skill_point_max`, `skill_point_start`: the party's shared skill points.
- `action_value_base`: turn order. A unit's wait is `action_value_base / speed`; only the ratio
  between speeds really matters.
- `defense_constant`: damage after defense is `raw x (1 - def / (def + defense_constant))`.
  Bigger means defense matters less.
- `base_crit_chance` (0 to 1), `base_crit_multiplier`, `minimum_damage`.
- `energy_on_hit_taken`: energy a unit gets each time it is hit.

## Check your data
```bash
tools/heavy.sh tools/godot.sh headless --script res://tools/validate_content.gd
```
It prints one line per problem (duplicate or empty ids, missing moves, moves with no effects,
HP, attack or speed at 0, a default skin that isn't in the skins list, an encounter with no
enemies, an empty party, impossible balance values) and exits 1 if there are any.
`tools/verify.sh` runs it too, along with everything else.

While the game runs, press **F9** in the battle: `Content.reload()` re-reads every file
(including the presentation file) and the battle restarts with the new numbers.

## The no-numbers-in-code rule
`tools/check_magic_numbers.sh` (part of `tools/verify.sh`) fails if any `.gd` file in
`game/combat/`, `game/content_types/`, `game/battle/`, `game/run/` or `game/meta/` contains a number other than 0, 1,
0.0 or 1.0. In the battle scene, layout numbers go in the `.tscn` files and tweakable ones
(timings, positions, colors) in `content/presentation/battle_presentation.tres`. Numbers
inside strings and comments are ignored. If a number is truly not gameplay (an array index, a
count for a debug tool), end the line with the comment `# tune-ok` (or `# tune-ok: why`) and it is skipped. If you
are unsure whether it is gameplay, it is: add a field to the right data type and put the
value in a `.tres` file.

## When you add a new field or type
- New field on an existing type: give it no real default (0, empty), set it in every `.tres`
  that needs it, and add a check to `game/content/content_validator.gd` if a wrong value
  would break a battle.
- New resource type: a class in `game/content_types/` with `class_name`, an `id` field, and
  its checks in `ContentValidator`. The registry picks it up by its `class_name` automatically.
- New kind of effect: a subclass of `EffectData` that overrides `apply()` (use the helpers on
  `EffectContext` so damage and healing follow the shared rules) and `validate()`.
