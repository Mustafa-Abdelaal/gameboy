# Elements, classes, combat types and tags

> **Read this first.** The owner's design (26 December 2026) turned into rules for our game. Source: `docs/handoffs/2026-12-26-owner-review/attributes-output.md` plus the owner's own words, which win. Every number and every hero's row below is a placeholder the owner will change later in the data files. Next step: slice 1.

## What the owner asked for

- **Elements** work like in Honkai: Star Rail: an enemy is weak to several elements, so there are several ways to break its toughness. A hero can have two elements. There are ten. Breaking an enemy delays it a bit. Effects per element may come later.
- **Classes:** all of Fate/Grand Order's classes, with that game's multipliers for advantage and disadvantage.
- **Combat type:** only Physical and Magical. Each deals more damage to the other.
- **Specialization:** tags such as "Servant" or "Magician". They do nothing in a normal battle. The run will use them later for team bonuses.

## The rules

### Elements and toughness

Ten elements: Fire, Water, Earth, Wind, Lightning, Ice, Light, Dark, Cosmic, Arcane.

- A hero has one or two (`elements`, the first is the main one). An empty list is allowed for a hero without powers; the content check warns, because that hero can't break anything.
- An enemy has a list of `weaknesses`. An enemy with toughness must have at least one.
- Toughness is today's shield layers. **New:** a hit takes a layer only when one of the attacker's elements is on the enemy's weakness list. Until now every hit did.
- A move can name its own elements (`MoveData.elements`). Empty, the normal case, means the hero's.
- **Break, new:** the enemy no longer loses a whole turn. Its next turn is pushed back by `break_delay` (0.25 = a quarter of its normal wait). It takes extra damage (`break_damage_multiplier`) until that turn starts. Then its toughness refills and it acts normally.
- A break during a boss's telegraph follows the same rule. The separate telegraph break stays as it is.
- Elements don't change damage by themselves. The reduction while toughness is up stays.

### Classes

Fifteen: Saber, Archer, Lancer, Rider, Caster, Assassin, Berserker, Shielder, Ruler, Avenger, Alter Ego, Moon Cancer, Foreigner, Pretender, Beast (enemies only). Heroes and enemies both have one. The table counts in both directions, so an enemy with the advantage hits harder too. No class means 1.0.

Row attacks column. Source: Atlas Academy's export of the Japanese game's data, read on 26 December 2026. The other sites couldn't be opened, so this is one source.

| | Sab | Arc | Lan | Rid | Cas | Ass | Ber | Shi | Rul | AlE | Ave | MoC | For | Pre | Bea |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| Saber | 1 | 0.5 | 2 | 1 | 1 | 1 | 2 | 1 | 0.5 | 1 | 1 | 1 | 1 | 1 | 0.5 |
| Archer | 2 | 1 | 0.5 | 1 | 1 | 1 | 2 | 1 | 0.5 | 1 | 1 | 1 | 1 | 1 | 0.5 |
| Lancer | 0.5 | 2 | 1 | 1 | 1 | 1 | 2 | 1 | 0.5 | 1 | 1 | 1 | 1 | 1 | 0.5 |
| Rider | 1 | 1 | 1 | 1 | 2 | 0.5 | 2 | 1 | 0.5 | 1 | 1 | 1 | 1 | 1 | 0.5 |
| Caster | 1 | 1 | 1 | 0.5 | 1 | 2 | 2 | 1 | 0.5 | 1 | 1 | 1 | 1 | 1 | 0.5 |
| Assassin | 1 | 1 | 1 | 2 | 0.5 | 1 | 2 | 1 | 0.5 | 1 | 1 | 1 | 1 | 1 | 0.5 |
| Berserker | 1.5 | 1.5 | 1.5 | 1.5 | 1.5 | 1.5 | 1.5 | 1 | 1.5 | 1.5 | 1.5 | 1.5 | 0.5 | 1.5 | 0.5 |
| Shielder | 1 | 1 | 1 | 1 | 1 | 1 | 1 | 1 | 1 | 1 | 1 | 1 | 1 | 1 | 1 |
| Ruler | 1 | 1 | 1 | 1 | 1 | 1 | 2 | 1 | 1 | 1 | 0.5 | 2 | 1 | 1 | 2 |
| Alter Ego | 0.5 | 0.5 | 0.5 | 1.5 | 1.5 | 1.5 | 2 | 1 | 1 | 1 | 1 | 1 | 2 | 0.5 | 2 |
| Avenger | 1 | 1 | 1 | 1 | 1 | 1 | 2 | 1 | 2 | 1 | 1 | 0.5 | 1 | 1 | 2 |
| Moon Cancer | 1 | 1 | 1 | 1 | 1 | 1 | 2 | 1 | 0.5 | 1 | 2 | 1 | 1 | 1 | 2 |
| Foreigner | 1 | 1 | 1 | 1 | 1 | 1 | 2 | 1 | 1 | 0.5 | 1 | 1 | 2 | 2 | 2 |
| Pretender | 1.5 | 1.5 | 1.5 | 0.5 | 0.5 | 0.5 | 2 | 1 | 1 | 2 | 1 | 1 | 0.5 | 1 | 2 |
| Beast | 1.5 | 1.5 | 1.5 | 1.5 | 1.5 | 1.5 | 2 | 1 | 0.5 | 0.5 | 0.5 | 0.5 | 0.5 | 0.5 | 1 |

Fate also gives each class its own attack multiplier (Berserker 1.1, Caster 0.9). The owner asked only for advantages and disadvantages, so that is left out.

### Combat type

`physical` or `magical`, on heroes and enemies. Different types: damage times `combat_type_bonus` (1.2). Same type or none: 1.0.

### Tags

`tags` on a hero, from one list in the data (`servant`, `magician`, `swordsman`, ...), each with a display name. The battle never reads them.

### Order in the damage sum

Attack x move, critical hit, defense, flat damage cut, toughness or broken multiplier, **class**, **combat type**, rounding. Damage over time ignores class and type, as it ignores defense.

## Placeholder rows

Marked "design" = from the owner's document. All others are my guesses.

| Hero | Class | Elements | Type | Tags |
|---|---|---|---|---|
| Welt (design) | Caster | Cosmic | Magical | trailblazer |
| Gilgamesh (design) | Archer | Arcane | Magical | servant, king |
| Archer | Archer | Arcane | Physical | servant, magician |
| Saber | Saber | Light, Wind | Physical | servant, swordsman, king |
| Shirou | Saber | Arcane | Physical | magician, swordsman |
| Mash | Shielder | Light | Physical | servant |
| Madara | Avenger | Fire, Earth | Magical | ninja |
| Jotaro | Alter Ego | Cosmic | Physical | stand_user |
| Kenshiro | Assassin | Cosmic | Physical | martial_artist |
| Gintoki | Saber | Wind | Physical | swordsman |
| Mydei | Berserker | Fire, Earth | Physical | king |
| Phainon | Saber | Fire, Light | Physical | swordsman |
| Alice | Caster | Fire | Magical | magician |
| Everyone else | from their description | one | from their description | none |

Enemies: a class, a type and two to four weaknesses each. The golden battle's enemies together must cover its normal party (Alice, Archer, Welt, Madara), and the boss must be weak to at least two of those four heroes' elements. No enemy in the golden battle is a Beast except the boss, if it fits.

## Slices

1. **Rules and data** (`game/combat/`, `game/content_types/`, `content/`): everything above, tests, content check, glossary, balance before and after.
2. **On screen** (after the battle display redesign): element and class icons, weakness icons over the toughness bar, a highlight when the selected move matches, an advantage mark on the target. Built from `docs/plans/ui-battle-hud.md`.
3. **Later, when the owner asks:** effects per element, tag bonuses in the run.
