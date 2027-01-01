# DIO with The World (`dio`): kit plan

The vampire villain of JoJo part 3. His Stand (a fighting spirit that appears beside its owner) is The World, which can stop time.

## Words used here

- **Basic attack:** the free front-row move that earns a skill point.
- **Light / heavy:** the two stronger moves you pick instead of the basic; a light is quick with many hits, a heavy is usually one big hit.
- **Ultimate:** the hero's showpiece move (5 to 8 seconds on screen), usable once the energy bar is full.
- **SP (skill points):** a pool the whole squad shares; the basic adds 1, a light or heavy spends 1.
- **Energy:** each hero's own bar; moves fill it and the ultimate spends it.
- **Multiplier (x):** damage as a share of attack, so 1.5x with 150 attack is 225 before defense.
- **Status:** a timed effect on someone; it lasts a number of that unit's own turns.
- **Bleed:** damage that ticks on the enemy's own turns. **Stun:** the enemy loses its turn.
- **Front row / back row:** front-row heroes take turns now; back-row heroes wait behind and can swap in.
- **Clip:** one named animation.

## Role and row

Damage dealer who can freeze the whole enemy side once per full energy bar. Front row.

## Real kit from the series and the fighting game

- **The World's rush ("Muda muda"):** a storm of punches, shouting "useless".
- **"Stop, time!":** time stops and only DIO moves.
- **"Scared, are you?"** (his smaller super move in *All-Star Battle R*): a kick, time stops, and knives are waiting when it starts again.
- **"It's a steamroller!"** (his biggest move there): after a punch, time stops and he drops a road roller on the enemy.
- **Blood drinking:** as a vampire he heals by draining blood through his fingers.

## Our version

| Slot | Name | What it does | SP / energy | Damage |
|---|---|---|---|---|
| Basic | Blood Drain | He drives his fingers in and drinks: heals himself for 30% of the damage done | +1 / +22 | 0.95x, 1 hit |
| Light | Muda Muda | The World's punch rush on one enemy | -1 / +29 | 1.68x, 5 hits (the last biggest) |
| Heavy | Scared, Are You? | A wall of knives: bleed of 0.15x a turn for 3 turns (`dio_knives`) | -1 / +29 | 1.4x, 1 hit |
| Ultimate | It's a Steamroller! | Time stops (every enemy stunned 1 turn, `dio_time_stop`) and a road roller flattens one enemy | costs 115, +5 back | 2.6x, 1 hit |

`dio_knives` piles up with no limit (set `max_stacks = 99`): every volley adds another bleed. The healing uses the game's existing "heal from the damage just dealt" effect. Stunning every enemy is very strong; if it plays too strong, the owner can raise the ultimate's cost or stun only the enemy under the road roller.

No passive, follow-up, support-place or special back-row move; in the back row he uses a normal move from the table.

## First numbers

Health 950, attack 150, defense 55, speed 102, max energy 120. Elements dark and cosmic, class avenger, combat type physical, weapon class sword, tag stand_user. Set `pending_roster = true` (not in the run yet).

## Animation clips

His own clips are in `inbox/jojo_all_animations/data_win32/spc/`: `3dio01mot1.xfbin` (DIO) and `3wld01mot1.xfbin` (The World), prefix `3dio01_` or `3wld01_`. The names exist; **nobody has watched them**, so the fit is a guess from the name. The World is a companion figure (looks only), set up like `content/presentation/companions/star_platinum.tres`.

**Use the body files in `inbox/jojo_dio`.** In the big animation pack, DIO's default body is swapped for a horse-girl model and The World's first costume is swapped too.

| Use | DIO | The World |
|---|---|---|
| Idle | `bas_nut` | `bas_s_nut` |
| Basic | `atk_5m` | `atk_s_5m` |
| Light | `atk_rush_st`, `atk_rush_lp`, `atk_rush_ed` | `atk_rush_st`, `atk_rush_lp`, `atk_rush_ed` |
| Heavy | `atk_5h` (the knife throw may be one of the `spa_` clips) | `atk_s_5h` |
| Ultimate | `hha_01_str`, `hha_01_hit`, `hha_02` | `hha_01_hit`, `hha_02` |
| Hit taken | `dmg_nut_gh`, stunned `dmg_stan_lp` | |
| Victory | `dem_win_01_st`, `dem_win_01_lp` | |

The `hha` clips are one of his two super moves; check whether they show the road roller or the knives, and swap the heavy and ultimate names if needed. The road roller itself is a prop that still has to be found or made.

## Needs a new rule

| Missing | Simplest stand-in that works today |
|---|---|
| A real time stop (DIO takes several actions while nobody else moves) | Every enemy is stunned for 1 turn. |
| Switching the Stand on and off to change moves | Not needed: the Stand is always out. |

## Sources

- [All-Star Battle R: DIO, JoJo wiki](https://jojowiki.com/All-Star_Battle_R/DIO), read on 31 December, for the two super moves and "Stop, time!".
- "Muda muda" and blood drinking are from general knowledge of the anime, not checked online.
- Downloads and swapped bodies: `docs/research/2026-12-31/jojo-downloads-inventory.md`.
