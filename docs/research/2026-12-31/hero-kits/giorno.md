# Giorno Giovanna with Gold Experience (`giorno`): kit plan

The calm young gangster from JoJo's Bizarre Adventure: Golden Wind (Part 5). His Stand gives life: it turns objects into animals and plants, and patches wounds.

## Words used here

- **Basic attack:** the free front-row move that earns a skill point.
- **Light / heavy:** the two stronger moves you pick instead of the basic; a light is quick with many hits, a heavy is usually one big hit.
- **Ultimate:** the hero's showpiece move (5 to 8 seconds on screen), usable once the energy bar is full.
- **SP (skill points):** a pool the whole squad shares; the basic adds 1, a light or heavy spends 1.
- **Energy:** each hero's own bar; moves fill it and the ultimate spends it.
- **Multiplier (x):** damage as a share of attack, so 1.5x with 150 attack is 225 before defense.
- **Status:** a timed effect on someone; it lasts a number of that unit's own turns.
- **Stand:** a JoJo character's fighting spirit that appears beside them.
- **Stun:** the target loses its next turn.

## Role and row

Damage on one target, with a heal for the squad. Front row.

## Real kit from the series

- **"Muda muda muda!" rush:** Gold Experience's storm of punches. The longest one is the "seven-page muda" against Cioccolata (Golden Wind, the Rome episodes).
- **Life Giver:** he turns a brooch into a ladybug, a suitcase into a frog, bullets into a tree or a snake.
- **Healing:** he makes new body parts for hurt friends (Mista, Narancia, Fugo).
- **Gold Experience Requiem:** the final form against Diavolo. It sends any action "back to zero", so the enemy's attack never happens.

## Our version

| Slot | Name | What it does | SP / energy | Damage |
|---|---|---|---|---|
| Basic | Gold Experience | The Stand steps out and lands one punch | +1 / +22 | 1.0x, 1 hit |
| Light | Muda Muda Rush | A storm of Stand punches into one enemy | -1 / +29 | 1.3x, 8 hits |
| Heavy | Life Giver | He touches an ally and new flesh grows: heals 25% of that ally's max health and removes bad statuses | -1 / +29 | no damage |
| Ultimate | Gold Experience Requiem | The Stand changes form, a very long rush, and the enemy is sent "back to zero": stunned for 1 turn | costs 108, +5 back | 3.0x, 10 hits (the last much bigger) |

The heavy is a heal, not a hit, because healing is half of who Giorno is. No passive, follow-up, support-place or special back-row move.

## First numbers

Health 900, attack 148, defense 50, speed 106, max energy 120. Element not checked (suggest the game's nature or light element), class support striker (use the closest existing class), combat type physical, weapon class none (the Stand's fists), tag stand_user if Jotaro has one. Set `pending_roster = true` (not in the run yet).

## Animation clips

He has his own clips and Stand (roster: "Model, Stand, own clips"), but our converter has not read a JoJo file until the Josuke test passes.

| Use | What it should look like |
|---|---|
| Basic | Giorno points, the Stand lunges past him with one straight punch. |
| Light | The Stand floats in front of him, fists a blur, "muda muda muda". |
| Heavy | He kneels by the ally, gold light and small vines close the wound. |
| Ultimate | The arrow pierces the Stand, it sheds its shell, floats, then the long rush; the enemy flies off and the scene rewinds a little. |

## Needs a new rule

| Missing | Simplest stand-in that works today |
|---|---|
| Cancel the enemy's next action ("back to zero") | Stun for 1 turn. |
| Created animals that send damage back to the attacker | Left out. |

## Not checked

- Scenes are from memory, not looked up tonight; exact episode numbers not given for that reason.
- Which clips the JoJo pack holds for him, and whether a Requiem model is in it.
- Whether the existing "cleanse" works on a single ally.
