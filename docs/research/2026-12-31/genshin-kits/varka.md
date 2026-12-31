# Varka (`varka`): kit plan

**Damage dealer.** The big, easygoing Grand Master of the Knights of Favonius, fighting with a heavy sword in each hand. He is playable in Genshin (since version 6.4).

## Words used here

- **Basic attack:** the free front-row move that earns a skill point.
- **Light / heavy:** the two stronger moves you pick instead of the basic; a light is quick with many hits, a heavy is usually one big hit.
- **Ultimate:** the hero's showpiece move (5 to 8 seconds on screen), usable once the energy bar is full.
- **SP (skill points):** a pool the whole squad shares; the basic adds 1, a light or heavy spends 1.
- **Energy:** each hero's own bar; moves fill it and the ultimate spends it.
- **Multiplier (x):** damage as a share of attack, so 1.5x with 150 attack is 225 before defense.
- **Status:** a timed effect on someone; it lasts a number of that unit's own turns.

## Role and row

Damage. Front row. Hits one enemy hard in a long string, and all of them with his ultimate.

## Real Genshin kit

Genshin calls the in-between move the **elemental skill** and the ultimate the **elemental burst**. A **passive** is an always-on extra. A **charged attack** is the held version of the normal attack. From guide pages, not checked in the game itself.

- **Normal attack, Favonius Bladework: Dancing Radiance:** up to five strikes with two claymores (huge two-handed swords).
- **Skill, Windbound Execution:** a leaping wind slash that starts **Sturm und Drang**, a fighting mode: stronger strikes, the left sword always wind, the right sword takes a teammate's element (fire first, then water, lightning, ice).
- **In that mode:** a second skill, **Four Winds' Ascension**, and a special charged attack, **Azure Devour**.
- **Burst, Northwind Avatar:** a slow close-up, then two big wind slashes over a wide area in front.
- **Passives:** Dawn Wind's March (damage grows with attack and with a matched team); Wind's Vanguard (mixing elements piles up a damage bonus).

## Our version

| Slot | Name | What it does | SP / energy | Damage |
|---|---|---|---|---|
| Basic | Favonius Bladework | Left sword, then right | +1 / +22 | 1.0x, 2 hits |
| Light | Four Winds' Ascension | Flurry with both swords, the right one in fire | -1 / +29 | 1.5x, 5 hits |
| Heavy | Windbound Execution | Leaping slash on one enemy, starts Sturm und Drang: own attack +0.2 for 3 turns (`varka_sturm`, stacks with no limit) | -1 / +29 | 1.75x, 1 hit |
| Ultimate | Northwind Avatar | Two great slashes over all enemies, fire then wind | costs 110, +5 back | 2.3x, 2 hits, first bigger |

No back-row or support move.

## What it looks like in Genshin

Only partly confirmed: the two swords, the leap, the slow close-up and the double slash come from guides. Colours and poses are not checked. Watch a video of him before animating. His outfit is a black and teal coat with gold trim, white fur and a black breastplate with the Knights' crest.

- **Basic and light:** wide, rolling swings, one sword after the other; teal-green wind on the left, the second element's colour (orange for fire) on the right.
- **Heavy:** he jumps forward and brings both swords down with a burst of wind.
- **Ultimate:** slow close-up of him, then two huge slashes, the first coloured by the second element.

## First numbers

Health 1000, attack 152, defense 65, speed 97, max energy 120. Elements wind and fire, class saber, combat type physical, weapon class sword. Set `pending_roster = true`.

## Animation clips

His own clips, once the Genshin converter works. Check both swords come with the model.

## What our rules can't do yet

| Missing | Simplest stand-in | Full version would need |
|---|---|---|
| Borrowing a teammate's element | Always fire, his first choice. | A move that picks its element from the squad. |
| A fighting mode that runs out | An attack-up status from the heavy. | A changed set of moves that lasts some turns. |
| Skill charges that refill as he strikes (queue row H56) | Leave out. | His own counter, filled by hits, that unlocks a stronger light. |
| Bonus for a matched team | Leave out. | Team bonuses read from the squad's elements. |
