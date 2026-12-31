# Kakashi, teen (`kakashi_teen`): kit plan

Kakashi as a young squad leader in the war story Kakashi Gaiden (Naruto Shippuden), the mission where he invents the Chidori and receives Obito's Sharingan eye.

## Words used here

- **Basic attack:** the free front-row move that earns a skill point.
- **Light / heavy:** the two stronger moves you pick instead of the basic; a light is quick with many hits, a heavy is usually one big hit.
- **Ultimate:** the hero's showpiece move (5 to 8 seconds on screen), usable once the energy bar is full.
- **SP (skill points):** a pool the whole squad shares; the basic adds 1, a light or heavy spends 1.
- **Energy:** each hero's own bar; moves fill it and the ultimate spends it.
- **Multiplier (x):** damage as a share of attack, so 1.5x with 150 attack is 225 before defense.
- **Status:** a timed effect on someone; it lasts a number of that unit's own turns.
- **Buff:** a helpful status, such as attack up.

## Role and row

Fast, fragile killer of one target. Front row.

## Real kit from the series

- **White Light Chakra Sabre:** his father's short sword, which leaves a white streak when swung. It breaks during the mission.
- **Chidori:** lightning gathered in one hand and a straight charge. At first he cannot see a counter-attack coming while charging, so it is unfinished.
- **Sharingan:** the red eye Obito gives him under the rocks at Kannabi Bridge. With it he can follow fast movement, and the Chidori becomes complete.

## Our version

| Slot | Name | What it does | SP / energy | Damage |
|---|---|---|---|---|
| Basic | Chakra Sabre | One quick cut that leaves a white streak | +1 / +22 | 0.95x, 1 hit |
| Light | Sabre Flurry | He blinks around one enemy and cuts from four sides | -1 / +29 | 1.25x, 4 hits |
| Heavy | Chidori | Lightning in the hand, one straight charge | -1 / +29 | 1.9x, 1 hit |
| Ultimate | Sharingan Chidori | He opens the red eye, then a Chidori that cannot miss; attack +20% for 2 turns (`kakashi_teen_sharingan`) | costs 108, +5 back | 2.9x, 2 hits (the last much bigger) |

`kakashi_teen_sharingan` piles up with no limit (set `max_stacks = 99`). The buff lands after the damage, so it helps the moves that follow. No passive, follow-up, support-place or special back-row move.

## First numbers

Health 840, attack 155, defense 45, speed 116, max energy 120. Element lightning, class assassin, combat type physical, weapon class sword. Set `pending_roster = true` (not in the run yet).

## Animation clips

**Nothing to use yet.** Roster: the pack "holds only settings and a small sound list; no body, no clips"; a free mod pack with a Kakashi was found online, and nobody checked whether it is the teen or the adult.

| Use | What it should look like |
|---|---|
| Basic | A short dash and one reverse-grip cut. |
| Light | Four white streaks cross on the enemy; he lands behind it. |
| Heavy | He grips his wrist, lightning chirps, a straight sprint and a thrust. |
| Ultimate | Close-up as the headband lifts off the scarred eye, the world slows, he runs through a counter-attack and drives the Chidori home. |

## Needs a new rule

| Missing | Simplest stand-in that works today |
|---|---|
| Raise critical hits (what the Sharingan should give) | Attack up for 2 turns. |
| Dodge the next hit (seeing it coming) | Left out. |

## Not checked

- Scenes are from memory, not looked up tonight.
- The online mod pack: not downloaded; teen or adult unknown. If it is the adult, this plan needs Lightning Blade and Kamui instead.
- Whether an adult Kakashi hero is also wanted; the roster lists only the teen.
