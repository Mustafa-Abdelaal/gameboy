# Jolyne Cujoh with Stone Free (`jolyne`): kit plan

Jotaro's daughter. Her Stand (a fighting spirit that appears beside its owner) is Stone Free, and it lets her unravel her body into string.

## Words used here

- **Basic attack:** the free front-row move that earns a skill point.
- **Light / heavy:** the two stronger moves you pick instead of the basic; a light is quick with many hits, a heavy is usually one big hit.
- **Ultimate:** the hero's showpiece move (5 to 8 seconds on screen), usable once the energy bar is full.
- **SP (skill points):** a pool the whole squad shares; the basic adds 1, a light or heavy spends 1.
- **Energy:** each hero's own bar; moves fill it and the ultimate spends it.
- **Multiplier (x):** damage as a share of attack, so 1.5x with 150 attack is 225 before defense.
- **Status:** a timed effect on someone, such as a slow; it lasts a number of that unit's own turns.
- **Stun:** the enemy loses its turn.
- **Front row / back row:** front-row heroes take turns now; back-row heroes wait behind and can swap in.
- **Clip:** one named animation.

## Role and row

Controller: she ties enemies up so they act less. Front row; fine to wait in the back row.

## Real kit from the series and the fighting game

Names below are from the JoJo wiki's page for the game *All-Star Battle R*.

- **"So you're the enemy, huh?":** Stone Free throws a rapid run of punches.
- **"I gotcha now!":** she wraps the enemy in string and Stone Free punches them away.
- **"String Barrier":** a wall of string that hurts whoever touches it.
- **"I don't need strength to block with string!":** a counter that hits back when she is struck.
- **"1,000 throws!"** (her smaller super move): Stone Free hits the enemy with a baseball again and again.
- **"Time to retire you!"** (her biggest move): a net of string catches the enemy, then she and Stone Free beat them and launch them.

## Our version

| Slot | Name | What it does | SP / energy | Damage |
|---|---|---|---|---|
| Basic | Stone Free | One punch from her Stand | +1 / +22 | 0.95x, 1 hit |
| Light | So You're the Enemy, Huh? | A punch rush on one enemy | -1 / +29 | 1.68x, 5 hits (the last biggest) |
| Heavy | I Gotcha Now! | String wraps one enemy and Stone Free punches: speed -15% for 2 turns (`jolyne_string`) | -1 / +29 | 1.5x, 1 hit |
| Ultimate | Time to Retire You! | A string net, then a flurry and a launching punch: the enemy is stunned for 1 turn (`jolyne_net`) | costs 108, +5 back | 2.2x, 9 hits (the last biggest) |

`jolyne_string` piles up with no limit (set `max_stacks = 99`), so repeated heavies can nearly freeze an enemy. No passive, follow-up, support-place or special back-row move; in the back row she uses a normal move from the table.

## First numbers

Health 900, attack 145, defense 55, speed 104, max energy 120. Element cosmic (as Jotaro), class alter_ego, combat type physical, weapon class sword (as Jotaro), tag stand_user. Set `pending_roster = true` (not in the run yet).

## Animation clips

Her own clips are in `inbox/jojo_all_animations/data_win32/spc/`: `6jln01mot1.xfbin` (Jolyne) and `6stf01mot1.xfbin` (Stone Free). Both start with that prefix and `_` (`6jln01_atk_5m`). The names exist; **nobody has watched them**, so the fit is a guess from the name. Her Stand is a companion figure (looks only), set up like `content/presentation/companions/star_platinum.tres`.

| Use | Jolyne | Stone Free |
|---|---|---|
| Idle | `bas_nut` | `bas_s_nut` |
| Basic | `atk_5m` | `atk_s_5m` |
| Light | `atk_rush_st`, `atk_rush_lp`, `atk_rush_ed` | `atk_rush_st`, `atk_rush_lp`, `atk_rush_ed` |
| Heavy | `atk_5h` | `atk_5h` |
| Ultimate | `hha_01_str`, `hha_01_hit` | `hha_01_str`, `hha_01_hit` |
| Hit taken | `dmg_nut_gh`, stunned `dmg_stan_lp` | |
| Victory | `dem_win_01_st`, `dem_win_01_lp` | |

The `hha` clips are one of her two super moves, but which one is not known. If they show the baseball, name the ultimate "1,000 Throws!" instead. The `spa_` clips (her special moves) may fit the string heavy better.

## Needs a new rule

| Missing | Simplest stand-in that works today |
|---|---|
| Hitting back when struck (her string counter) | Leave it out. |
| A trap wall that hurts whoever touches it | The slow on the heavy. |

## Sources

- [All-Star Battle R: Jolyne Cujoh, JoJo wiki](https://jojowiki.com/All-Star_Battle_R/Jolyne_Cujoh), read on 31 December.
- Clip names: read from the two animation files. Downloads listed in `docs/research/2026-12-31/jojo-downloads-inventory.md`.
