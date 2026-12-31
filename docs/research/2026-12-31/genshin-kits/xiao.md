# Xiao (`xiao`): kit plan

**Damage dealer.** An ancient demon-hunting guardian with a long spear, who puts on a mask and pays for its power.

## Words used here

- **Basic attack:** the free front-row move that earns a skill point.
- **Light / heavy:** the two stronger moves you pick instead of the basic; a light is quick with many hits, a heavy is usually one big hit.
- **Ultimate:** the hero's showpiece move (5 to 8 seconds on screen), usable once the energy bar is full.
- **SP (skill points):** a pool the whole squad shares; the basic adds 1, a light or heavy spends 1.
- **Energy:** each hero's own bar; moves fill it and the ultimate spends it.
- **Multiplier (x):** damage as a share of attack, so 1.5x with 150 attack is 225 before defense.
- **Status:** a timed effect on someone; it lasts a number of that unit's own turns.
- **Stack:** one more copy of the same status, adding its effect again.

## Role and row

Damage, against one enemy with his skill and against all with his ultimate. Front row. Strong but fragile while masked.

## Real Genshin kit

Genshin calls the in-between move the **elemental skill** and the ultimate the **elemental burst**. A **passive** is an always-on extra. A **charged attack** is the held version of the normal attack. A **plunge** is a dive from the air onto the enemy.

- **Normal attack, Whirlwind Thrust:** up to six fast spear strikes; the charged attack is an upward spinning strike.
- **Skill, Lemniscatic Wind Cycling:** a quick dash straight through the enemies, trailing wind; two uses stored.
- **Burst, Bane of All Evil:** he dons the Yaksha mask (a demon-hunter's mask). His attacks turn to wind, hit a wider area, he jumps very high and plunges hard. His health drains while it is on.
- **Passives:** Tamer of Demons (damage grows the longer the mask stays on); Heaven Fall (each dash makes the next dash stronger).

## Our version

| Slot | Name | What it does | SP / energy | Damage |
|---|---|---|---|---|
| Basic | Whirlwind Thrust | One quick spear thrust | +1 / +22 | 1.0x, 1 hit |
| Light | Whirlwind Thrust: Rising Gale | Flurry of thrusts ending in the upward spin | -1 / +29 | 1.4x, 5 hits |
| Heavy | Lemniscatic Wind Cycling | Dashes through one enemy; own attack +0.1 for 3 turns (`xiao_heaven_fall`, stacks with no limit) | -1 / +29 | 1.75x, 1 hit |
| Ultimate | Bane of All Evil | Mask on, a leap, then three plunges onto all enemies; own attack +0.3 for 3 turns (`xiao_yaksha`), own defense -0.25 for 3 turns (`xiao_burden`, the price of the mask) | costs 110, +5 back | 2.3x, 3 hits, last biggest |

No back-row or support move.

## What it looks like in Genshin

Looks are from general knowledge of the game, not checked against footage. Watch a video of him before animating.

- **Basic:** a low, sharp thrust with a teal-green edge of wind.
- **Light:** the spear whirls around him, ending in a rising spin that lifts green wind.
- **Heavy:** he vanishes forward in a straight teal-green streak and appears behind the enemy.
- **Ultimate:** close on his face as the dark jade demon mask comes over it, black and green energy; he springs high and slams down with a ring of wind.

## First numbers

Health 920, attack 158, defense 50, speed 103, max energy 120. Element wind (Genshin Anemo), class lancer, combat type magical, weapon class shield_spear. Set `pending_roster = true`.

## Animation clips

His own clips, once the Genshin converter works. His mask is a separate piece; check it comes with the model.

## What our rules can't do yet

| Missing | Simplest stand-in | Full version would need |
|---|---|---|
| A masked state that changes his moves for a few turns | Attack up after the ultimate; the three moves stay the same. | A changed set of moves (plunges) that runs out after some turns. |
| Paying health each turn | Defense down while masked. | A move that costs a share of its user's health. |
| "Deals more damage" status (queue row C1a) | Attack up. | Use the new status once built, for the mask and the dash stacks. |
