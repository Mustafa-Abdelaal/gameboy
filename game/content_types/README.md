# Data types (game/content_types)

Moved from `docs/architecture.md` on 2026-12-13 (split by folder). Index: `docs/architecture.md`.

### Data types (`game/content_types/`)
Custom Resources (a `.gd` class with `@export` fields; values saved as `.tres` in `content/`).
None of them hold a real default number: a missing value shows up as 0 and the validator complains.

| Type | What it is |
|---|---|
| `BalanceConfig` | Global tuning: skill-point start and cap, the turn-order constant, the defense constant, crit chance and multiplier, energy per hit taken, minimum damage |
| `MoveData` | One move: kind (BASIC, LIGHT, HEAVY, ULTIMATE), `pick` (NONE, OPPONENT, ALLY: at most one player pick), skill-point change, energy gain and cost, `counter_cost` and `empties_counter` (points of the user's own counter it spends), a list of effects (`hit_count()` is the most hits of any damage effect) |
| `EffectData` | Base class. Each effect has a `target` (PICKED, ALL_ENEMIES, ALL_ALLIES, CASTER) and a `timing` (PER_HIT, ONCE). Subclasses: `DamageEffect` (total multiplier, `hits`, optional `hit_weights`), `HealEffect`, `HealFromDamageEffect` (share of the hit's damage dealt), `EnergyEffect`. Damage, heals, shields and damage over time pick the stat they grow from with `scale_with` (`HealEffect.ScaleWith`: the caster's attack, max HP or defense; the target's max HP for heals and shields only) |
| `CharacterData` | A hero: stats, `basic`, `light`, `heavy`, `ultimate`, optional `crit_chance` / `crit_damage` (negative = use BalanceConfig), skins |
| `HeroCounter` | A hero's own pile of points (`CharacterData.counter`, optional, one per hero): name, `triggers` (`KitTrigger`: what happens, who does it, how many points) that fill it, and `points_start`. No maximum. Rules: `game/combat/README.md` |
| `SkinData` | Looks only: placeholder color, optional model scene, optional portrait. Never stats. With a `base` it takes the rest from that skin: read it through `worn()` |
| `ChangedLook` | How a hero looks after a move changed it for good (`SkinData.changed_look`): waiting clip, pictures of the lines of light by mesh name, their colours and strength, the glow on its own weapon. See "A look that stays" in `game/battle/README.md` |
| `CompanionLook`, `CompanionConfig` | A second model that fights at a hero's side: its look, place, clips, how it comes and goes (`SkinData.companion`, or a `CreatureProp`), and the numbers all companions share |
| `SkinRecolour`, `RecolourPart` | A skin's other colours on the same model: per toon material another picture, or dyes per light map area |
| `EnemyData` | An enemy: stats, `flat_damage_cut`, `moves` (list of `EnemyMoveEntry`: move, weight, target rule RANDOM_HERO or LOWEST_HP_HERO), one skin |
| `EncounterData` | The enemies of one fight |
| `SandboxConfig` | The test battle the scene loads: party, encounter, random seed |
| `CameraRig`, `CameraShot`, `CameraMove`, `CameraKey` | The battle camera: the rig holds named shots (`shots`) and named moves (`moves`) plus the shake, sway and field-of-view numbers. A move is an `fps` and a list of keys (frame, anchor, back/side/height, look, roll, fov, path LINE or ORBIT, ease) played by a `camera_move` timeline cue (`TimelineCue.KINDS`). Files in `content/presentation/camera/` |
| `WorkshopLook` | The workshop screen (`tools/workshop.sh`): which battle moments it lists and in which order, where each clip is read from, the colour of each mark, sizes and words. One file, `content/presentation/workshop_look.tres` |
| `HsrGuessLimits` | The numbers the one-command Star Rail import (`tools/pipeline.sh hsr`) guesses with: how far the hips may travel before a clip counts as a dash, the turn that means a camera cut, the cloth families and colliders, the standard table of which clip plays at which battle moment. One file, `content/clip_marks/hsr_guess_limits.tres` |
| `SharedMoveCatalog`, `SharedMove`, `SharedMoveSets`, `SharedMoveSet` | The shared move library: every move (moment, weapon, suited body types, source clip) once, and named sets that fill a character's moments. `content/shared_moves/catalog.tres` and `sets.tres`; how to use them: `docs/pipeline/shared-moves.md` |
| `BattlePresentationConfig` | Looks only: battle positions and spacing, camera, capsule size, tween and pause times, damage-number size and float time, colors. One file, `content/presentation/battle_presentation.tres` (id `battle`, `Content.registry.presentation()`) |

New kinds of effects are new `EffectData` subclasses that override `apply()` and `validate()`.
Moves just list them; no existing code changes.

**Statuses** (ticket 11, ADR 0002): `StatusEffect` (extends `EffectData`; id, name, good, duration,
max_stacks (0 = no limit), needs_damage) has four subclasses: `StatChangeEffect`, `DamageOverTimeEffect`,
`ShieldEffect`, `TauntEffect`. Status files live in `content/statuses/`; a move lists one like any
effect. On a unit they are `ActiveStatus` objects in `Combatant.statuses`. `EffectContext.apply_status`
puts them on; `BattleSim` ticks damage over time at the start of a unit's turn and counts durations
down at the end of it. Stats read through `Combatant.effective_attack()` / `effective_defense()`.
More statuses: `StunEffect` (the holder loses its turns, `TURN_SKIPPED` amount 1), speed up or down
(`StatChangeEffect` with `Stat.SPEED`; `Combatant.rescale_wait` reorders the turn queue at once), more or less damage dealt or
taken (`Stat.DAMAGE_DEALT`, `Stat.DAMAGE_TAKEN`; how they combine: `game/combat/README.md`),
`HealOverTimeEffect` (heals `share` of max HP at turn start) and `CleanseEffect` (an `EffectData`, not a
status: removes bad statuses, `count` 0 = all). Their `.tres` files in `content/statuses/` are named
`placeholder_*` (the name is about their numbers) and used by Kiana's and Welt's moves.
A `ShieldEffect` can carry a thin mark (`mark`, a `ShieldMarkLook` from `content/presentation/shield_marks/`); without one it shows the shared ball.

**Shield layers**: `EnemyData.shield_layers` (0 = none). Each hit removes one layer (`LAYER_LOST`) and
deals `BalanceConfig.layer_damage_multiplier` of its damage. Losing the last layer breaks the enemy
(`LAYERS_BROKEN`): for `break_turns` of its own turns it loses its turns (`TURN_SKIPPED` amount 2) and takes
`break_damage_multiplier` damage, then the layers refill (`LAYERS_REFILLED`). This is separate from the
boss telegraph break (ADR 0006). Shown as "Layers n/m" on the enemy bar.
Taunt is applied in `BattleSim.valid_targets_for`. A shield soaks inside `Combatant.soak()`.
