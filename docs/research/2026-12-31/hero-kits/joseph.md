# Joseph Joestar, young (`joseph`): kit plan

The loud trickster from JoJo's Bizarre Adventure: Battle Tendency (Part 2). He has no Stand yet. He fights with Hamon (sunlight energy sent through the body by breathing), cheap tricks, and guessing what the enemy will say next.

## Words used here

- **Basic attack:** the free front-row move that earns a skill point.
- **Light / heavy:** the two stronger moves you pick instead of the basic; a light is quick with many hits, a heavy is usually one big hit.
- **Ultimate:** the hero's showpiece move (5 to 8 seconds on screen), usable once the energy bar is full.
- **SP (skill points):** a pool the whole squad shares; the basic adds 1, a light or heavy spends 1.
- **Energy:** each hero's own bar; moves fill it and the ultimate spends it.
- **Multiplier (x):** damage as a share of attack, so 1.5x with 150 attack is 225 before defense.
- **Status:** a timed effect on someone; it lasts a number of that unit's own turns.
- **Stun:** the target loses its next turn.

## Role and row

Trickster: solid damage on one target and a stun. Front row.

## Real kit from the series

- **Hamon Overdrive:** a punch charged with Hamon.
- **Clacker Volley:** two steel balls on a string (a toy), charged with Hamon and swung or thrown; first used against Caesar and the Pillar Men.
- **Tommy gun:** he pulls a machine gun on the vampire Straizo in his first fight.
- **"Your next line is...":** he says the enemy's next sentence before they do, and by then his trap is already set.
- **The secret Joestar technique:** he runs away, to set up the next trick.

## Our version

| Slot | Name | What it does | SP / energy | Damage |
|---|---|---|---|---|
| Basic | Hamon Punch | One crackling punch | +1 / +22 | 1.0x, 1 hit |
| Light | Clacker Volley | The clackers whip round and smack one enemy again and again | -1 / +29 | 1.3x, 4 hits |
| Heavy | Hamon Overdrive | One fully charged Hamon punch | -1 / +29 | 1.9x, 1 hit |
| Ultimate | "Your next line is..." | He points and says the enemy's line; the hidden trap goes off and the enemy is stunned for 1 turn | costs 108, +5 back | 2.7x, 3 hits (the last much bigger) |

No passive, follow-up, support-place or special back-row move for now. Later, when "dodge or cancel a hit" exists: after his ultimate he dodges the next attack aimed at him (he already knew it was coming).

## First numbers

Health 900, attack 150, defense 50, speed 108, max energy 120. Element not checked (suggest lightning or light for Hamon), class brawler (use the closest existing class), combat type physical, weapon class none, tag martial_artist. Set `pending_roster = true` (not in the run yet).

## Animation clips

He has his own clips (roster: "Model, own clips; he has no Stand"), but our converter has not read a JoJo file until the Josuke test passes.

| Use | What it should look like |
|---|---|
| Basic | A cocky wind-up and one punch with yellow sparks. |
| Light | He spins the clackers behind his back and under his leg, each pass hits. |
| Heavy | A deep breath, sparks climb his arm, one big straight punch. |
| Ultimate | Close-up: he points, grins and speaks; cut to the enemy's shock; ropes or the clackers snap in from off screen and a Hamon blast finishes. |

## Needs a new rule

| Missing | Simplest stand-in that works today |
|---|---|
| Dodge or cancel a hit | Stun on the ultimate only. |
| A clackers model, if the pack has none | Not checked; a simple two-ball prop would do. |

## Not checked

- Scenes are from memory, not looked up tonight.
- Which clips the JoJo pack holds for him (clackers, tommy gun, the pointing pose).
- His voice lines; the ultimate needs the "next line" quote to work.
