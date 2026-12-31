# Minato, Edo Tensei (`minato_edo`): kit plan

The Fourth Hokage (village leader), brought back from the dead and wrapped in golden Nine-Tails energy. The fastest ninja of his time.

This carries over the kit an import helper already wrote (`pipeline/minato_edo/kit.json` in `/home/mustafa/gameboy-work/helper-12`, and `docs/research/2026-12-31/storm-kit-specs.md`). The moves are not redesigned.

## Words used here

- **Basic attack:** the free front-row move that earns a skill point.
- **Light / heavy:** the two stronger moves you pick instead of the basic; a light is quick with many hits, a heavy is usually one big hit.
- **Ultimate:** the hero's showpiece move (5 to 8 seconds on screen), usable once the energy bar is full.
- **SP (skill points):** a pool the whole squad shares; the basic adds 1, a light or heavy spends 1.
- **Energy:** each hero's own bar; moves fill it and the ultimate spends it.
- **Multiplier (x):** damage as a share of attack, so 1.5x with 150 attack is 225 before defense.
- **Status:** a timed effect on someone, such as speed up; it lasts a number of that unit's own turns.
- **Front row / back row:** front-row heroes take turns now; back-row heroes wait behind and can swap in.
- **Support place:** a separate slot off the field that gives the squad a permanent bonus.
- **Clip:** one named animation.

## Role and row

The fastest hero: takes more turns than anyone and drags the squad's speed up with him. Front row.

## Real kit from the series

- **Flying Raijin:** he teleports to any spot he has marked, usually with a three-pronged throwing knife.
- **Rasengan:** a spinning ball of chakra (ninja energy) he invented.
- **Nine-Tails Chakra Mode:** the golden cloak of the fox spirit's power, which he shows after being brought back.

## Our version

| Slot | Name | What it does | SP / energy | Damage |
|---|---|---|---|---|
| Basic | Yellow Flash Strike | One instant strike | +1 / +22 | 0.95x, 1 hit |
| Light | Flying Raijin Combo | Three strikes from three sides; Minato speeds up 20% for 2 turns (`minato_flash`) | -1 / +29 | 1.56x, 3 hits (the last twice as big) |
| Heavy | Rasengan | One big blow | -1 / +29 | 1.7x, 1 hit |
| Ultimate | Nine-Tails Chakra Mode: Flying Raijin | Flashes through every enemy, then the whole squad speeds up 20% for 2 turns (`minato_relay`) | costs 115, +5 back | 1.9x on every enemy, 4 hits (the last twice as big) |

Both speed boosts should pile up with no limit (owner rule), so set `max_stacks = 99` in both status files. The helper's files say 1, which only restarts the timer. The helper's file also gives 20 energy for the basic and 28 for light and heavy; change them to 22 and 29 to match every other plan.

**Back row:** a normal move from the table (the helper also wrote a small "Marked Strike" back-row move; leave it).
**Support place:** the helper wrote "Yellow Flash", a permanent +10% squad attack. Keep it.

## First numbers

Health 800, attack 150, defense 45, speed 130, max energy 120. Elements lightning and wind, class assassin, combat type physical, weapon class sword (Flying Raijin Kunai), tag ninja. Set `pending_roster = true` (not in the run yet).

## Animation clips

The game's own clips, names as the helper chose them. Nobody watched them for this plan.

| Use | Clip | Spare |
|---|---|---|
| Basic | `4mnvcmb00` | `4mnvcma00` |
| Light | `4mnvcmb00`, `cmb01`, `cmb02_a` | `4mnvcma00` to `02` |
| Heavy | `4mnvskl1_atk1` | `4mnvcmb06_n` |
| Ultimate | `4mnvcmb03`, `cmb10`, `cmb11`, `cmb12_n` | none better (`spl1_atk` moves 20 m, too far for our fixed stage) |

## Needs a new rule

| Missing | Simplest stand-in that works today |
|---|---|
| A mark on an enemy that makes later hits stronger | Leave it out. |
| Pulling an ally's next turn forward | Squad speed up (already in the ultimate). |
| Dodging by teleporting | His high speed stands in for it. |

## Sources

- Technique descriptions: [Flying Thunder God, Naruto wiki](https://naruto.fandom.com/wiki/Flying_Thunder_God_Technique) and [Minato's techniques, Sportskeeda](https://wiki.sportskeeda.com/naruto/minato-namikaze-jutsus), both seen only as web search summaries.
- Move names were not checked against the Ultimate Ninja Storm games' own move lists.
