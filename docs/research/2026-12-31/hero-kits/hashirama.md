# Hashirama Senju (`hashirama`): kit plan

The First Hokage (village leader), who grows whole forests out of his own life force.

This carries over the kit an import helper already wrote (`pipeline/hashirama/kit.json` in `/home/mustafa/gameboy-work/helper-12`, and `docs/research/2026-12-31/storm-kit-specs.md`). The moves are not redesigned.

## Words used here

- **Basic attack:** the free front-row move that earns a skill point.
- **Light / heavy:** the two stronger moves you pick instead of the basic; a light is quick with many hits, a heavy is usually one big hit.
- **Ultimate:** the hero's showpiece move (5 to 8 seconds on screen), usable once the energy bar is full.
- **SP (skill points):** a pool the whole squad shares; the basic adds 1, a light or heavy spends 1.
- **Energy:** each hero's own bar; moves fill it and the ultimate spends it.
- **Multiplier (x):** damage as a share of attack, so 1.5x with 150 attack is 225 before defense.
- **Status:** a timed effect on someone, such as a slow; it lasts a number of that unit's own turns.
- **Taunt:** enemies' one-target attacks must aim at the hero who has it. **Shield:** soaks damage before health.
- **Front row / back row:** front-row heroes take turns now; back-row heroes wait behind and can swap in.
- **Support place:** a separate slot off the field that gives the squad a permanent bonus.
- **Clip:** one named animation.

## Role and row

The squad's wall and healer: keeps everyone alive while still attacking, and his roots slow enemies. Front row.

## Real kit from the series

- **Wood Release:** he alone can make living wood out of earth and water energy.
- **Wood Dragon:** a huge wooden dragon that wraps and holds its target.
- **Deep Forest Emergence:** a whole forest bursts out of the ground over the enemy.
- **Healing:** he heals his own wounds without the usual hand signs.

## Our version

| Slot | Name | What it does | SP / energy | Damage |
|---|---|---|---|---|
| Basic | Senju Strike | One strong palm strike | +1 / +22 | 0.95x, 1 hit |
| Light | Wood Style: Cutting Sprigs | Three quick strikes, and every ally heals 5% of their health (`hashirama_sprout`) | -1 / +29 | 1.35x, 3 hits (the last twice as big) |
| Heavy | Wood Style: Wood Dragon | One big blow; for 2 turns he has a shield (`hashirama_bark`) and enemies must aim at him (`hashirama_guard`) | -1 / +29 | 1.5x, 1 hit |
| Ultimate | Wood Style: Deep Forest Emergence | Strikes every enemy and slows them 30% for 2 turns (`hashirama_rooted`); every ally heals 12% (`hashirama_bloom`) | costs 115, +5 back | 1.6x on every enemy, 1 hit |

The slow should pile up with no limit (owner rule), so set `max_stacks = 99` in `hashirama_rooted`. The helper's file says 1.

**Back row:** a normal move from the table (the helper also wrote a small "Wood Fist" back-row move; leave it).
**Support place:** the helper wrote "Will of Fire", a permanent +10% squad attack. Keep it. (A health bonus would suit a wall better, if the owner prefers.)

## First numbers

Health 1000 (the helper's file; the older plan suggested 1050), attack 130, defense 70, speed 96, max energy 120. Elements earth and water, class berserker, combat type physical, weapon class sword (Scroll of Seals), tag ninja. Set `pending_roster = true` (not in the run yet).

## Animation clips

The game's own clips. **He has no special-technique or ultimate clips**, only hand-to-hand combos, so the dragon and the forest are acted with combo pieces and need effects to read as wood. Nobody watched them for this plan.

| Use | Clip | Spare |
|---|---|---|
| Basic | `1fircmb00` | `1fircma00` |
| Light | `1fircmb00`, `cmb01`, `cmb02` | `1fircma00` to `02` |
| Heavy | `1fircmb10` | `1fircmb05` |
| Ultimate | `1firawa0`, `1fircmr00` | `1fircmb12_n` or `cmb28` |

## Needs a new rule

| Missing | Simplest stand-in that works today |
|---|---|
| Summoning a wood golem or wood clones | The hit, shield and taunt on the heavy. |
| Holding an enemy in place | A slow (speed down). |

## Sources

- [Wood Dragon Technique, Naruto wiki](https://naruto.fandom.com/wiki/Wood_Release:_Wood_Dragon_Technique) and [Wood Release jutsu, Sportskeeda](https://www.sportskeeda.com/naruto/wood-release-jutsu-in-naruto), seen as web search summaries.
- Deep Forest Emergence, Cutting Sprigs and the self-healing were **not confirmed by a source**: the search did not turn them up and the wiki page refused the fetch. They come from the helper's kit and general knowledge of the series.
