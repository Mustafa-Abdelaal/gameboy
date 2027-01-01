# Hu Tao (`hutao`): kit plan

The cheerful young funeral director from Genshin Impact, who fights with a spear, ghost butterflies and her own life force.

## Words used here

- **Basic attack:** the free front-row move that earns a skill point.
- **Light / heavy:** the two stronger moves you pick instead of the basic; a light is quick with many hits, a heavy is usually one big hit.
- **Ultimate:** the hero's showpiece move (5 to 8 seconds on screen), usable once the energy bar is full.
- **SP (skill points):** a pool the whole squad shares; the basic adds 1, a light or heavy spends 1.
- **Energy:** each hero's own bar; moves fill it and the ultimate spends it.
- **Multiplier (x):** damage as a share of attack, so 1.5x with 150 attack is 225 before defense.
- **Status:** a timed effect on someone; it lasts a number of that unit's own turns.
- **Damage over time:** a status that hurts its owner at the start of each of their turns.

## Role and row

Fire damage on one target; stronger the closer she is to dying. Front row.

## Real Genshin kit

Genshin calls the in-between move the **elemental skill** and the ultimate the **elemental burst**.

- **Normal attack, Secret Spear of Wangsheng:** up to six spear hits; the charged attack is a dash through the enemy.
- **Skill, Guide to Afterlife:** she pays 30% of her current health and enters a state where her attack rises with her max health, her hits become Fire, and charged attacks leave **Blood Blossom** (fire damage over time).
- **Burst, Spirit Soother:** a spinning ghost of fire hits everything around her and heals her for each enemy hit; both are bigger when she is under half health.

## Our version

| Slot | Name | What it does | SP / energy | Damage |
|---|---|---|---|---|
| Basic | Secret Spear of Wangsheng | One spear thrust | +1 / +22 | 1.0x, 1 hit |
| Light | Guide to Afterlife | Butterflies swirl, five fast fire thrusts; leaves Blood Blossom, 0.3x a turn for 2 turns (`hutao_blood_blossom`) | -1 / +29 | 1.3x, 5 hits |
| Heavy | Paramita Papilio | She dashes straight through the enemy in a trail of butterflies | -1 / +29 | 1.9x, 1 hit |
| Ultimate | Spirit Soother | She swings a laughing fire ghost across the enemy line and heals herself for 30% of the damage dealt | costs 108, +5 back | 2.3x on every enemy, 1 hit |

`hutao_blood_blossom` piles up with no limit (set `max_stacks = 99`). Later, with the missing rules: the light costs 30% of her current health and raises her attack from her max health for 2 turns, and the ultimate is 1.3 times bigger under half health. No passive, follow-up, support-place or special back-row move.

## First numbers

Health 950, attack 150, defense 44, speed 108, max energy 120. Element fire, class lancer, combat type physical, weapon class spear (use the name the data already has for spears). Set `pending_roster = true` (not in the run yet).

## Animation clips

She has her own model and clips in the installed game, but waits for the Genshin name list and the converter (the tool named in the Raiden Shogun row of the roster).

| Use | What it should look like |
|---|---|
| Basic | A playful hop and one thrust. |
| Light | Her eyes glow, red butterflies and plum flowers; five thrusts too fast to count. |
| Heavy | She vanishes into butterflies and reappears behind the enemy. |
| Ultimate | She twirls the staff, a big grinning ghost of flame sweeps round the field. |

## What our rules can't do yet

| Missing | Simplest stand-in |
|---|---|
| Pay health | The light is free of any health cost. |
| Scales from health | Plain attack numbers. |
| "Only if" under half health | Left out. |
| Elements that react | Plain fire damage. |

## Not checked

- Genshin numbers are from memory, not looked up tonight.
- Whether her name is in the installed game's list.
- Whether "healing from damage dealt" works on a hit against all enemies.
