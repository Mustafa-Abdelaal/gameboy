# Kaedehara Kazuha (`kazuha`): kit plan

The wandering samurai poet from Genshin Impact, who rides the wind, lifts enemies off the ground and makes his whole team hit harder.

## Words used here

- **Basic attack:** the free front-row move that earns a skill point.
- **Light / heavy:** the two stronger moves you pick instead of the basic; a light is quick with many hits, a heavy is usually one big hit.
- **Ultimate:** the hero's showpiece move (5 to 8 seconds on screen), usable once the energy bar is full.
- **SP (skill points):** a pool the whole squad shares; the basic adds 1, a light or heavy spends 1.
- **Energy:** each hero's own bar; moves fill it and the ultimate spends it.
- **Multiplier (x):** damage as a share of attack, so 1.5x with 150 attack is 225 before defense.
- **Status:** a timed effect on someone; it lasts a number of that unit's own turns.
- **Buff:** a helpful status, such as attack up.
- **Damage over time:** a status that hurts its owner at the start of each of their turns.

## Role and row

Fast support who hits the whole line and boosts the squad. Front row.

## Real Genshin kit

Genshin calls the in-between move the **elemental skill** and the ultimate the **elemental burst**.

- **Normal attack, Garyuu Bladework:** up to five sword cuts.
- **Skill, Chihayaburu:** a gust pulls enemies in and throws him into the air; from there he dives with **Midare Ranzan**, a falling slash.
- **Burst, Kazuha Slash:** one huge wind cut that leaves **Autumn Whirlwind**, a field of wind and red maple leaves that keeps hurting enemies and takes on the colour of another element it touches.
- **Passive, Poetics of Fuubutsu:** after he spreads an element, the team deals more damage of that element.

## Our version

| Slot | Name | What it does | SP / energy | Damage |
|---|---|---|---|---|
| Basic | Garyuu Bladework | One drawn cut | +1 / +22 | 0.95x, 1 hit |
| Light | Chihayaburu | A whirlwind lifts every enemy and cuts them three times | -1 / +29 | 1.0x on every enemy, 3 hits |
| Heavy | Midare Ranzan | He drops from the sky with one falling slash | -1 / +29 | 1.8x, 1 hit |
| Ultimate | Kazuha Slash | One great cut across the field; leaves Autumn Whirlwind, 0.3x a turn for 2 turns (`kazuha_autumn_whirlwind`), and the squad gets attack +15% for 2 turns (`kazuha_poetics`) | costs 108, +5 back | 2.0x on every enemy, 1 hit |

Both statuses pile up with no limit (set `max_stacks = 99`). No passive, follow-up, support-place or special back-row move.

## First numbers

Health 860, attack 140, defense 48, speed 114, max energy 120. Element wind, class support (use the closest existing class), combat type physical, weapon class sword. Set `pending_roster = true` (not in the run yet).

## Animation clips

He has his own model and clips in the installed game, but waits for the Genshin name list and the converter (the tool named in the Raiden Shogun row of the roster).

| Use | What it should look like |
|---|---|
| Basic | A quick draw and one cut, a single maple leaf drifts past. |
| Light | Wind spirals up under the enemies and lifts them; three thin cuts. |
| Heavy | He hangs in the air for a beat, then dives blade first. |
| Ultimate | He sheathes, pauses, one draw; a ring of wind and red leaves stays on the floor. |

## What our rules can't do yet

| Missing | Simplest stand-in |
|---|---|
| Lasting field (the whirlwind) | Damage over time on each enemy. |
| Elements that react, and "deals more damage" by element | Attack up for the squad. |

## Not checked

- Genshin numbers are from memory, not looked up tonight.
- Whether his name is in the installed game's list.
- Whether one move can hurt all enemies and buff all allies in our data.
