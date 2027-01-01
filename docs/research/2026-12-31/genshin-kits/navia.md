# Navia (`navia`): kit plan, damage (one big gun blast)

A crime-family boss from Fontaine in Genshin Impact who carries a greatsword and an umbrella that is also a gun.

## Words used here

- **Basic attack:** the free move that earns a skill point. **Light / heavy:** the two paid moves; light is many quick hits, heavy the big blow.
- **Ultimate:** the showpiece move, usable when the energy bar is full.
- **Skill points (SP):** a pool the squad shares. **Energy:** each hero's own bar.
- **Multiplier (x):** damage as a share of attack. **Status:** a timed effect, such as attack up. A **stack** is one more copy of it.

## Real Genshin kit

Genshin calls its in-between move the **elemental skill** and its ultimate the **elemental burst**. A **passive** is an always-on extra.

- **Normal attack, Blunt Refusal:** up to 4 greatsword strikes; held, a spinning attack that ends in a heavy slash.
- **Skill, Ceremonial Crystalshot:** she spends Crystal Shrapnel (up to 6 points, gained from crystal shards) to fire 5 to 11 shards from the umbrella gun.
- **Burst, As the Sunlit Sky's Singing Salute:** a cannon barrage, then cannon support keeps firing for a while.
- **Passives:** Undisclosed Distribution Channels (her sword attacks deal 40% more for a few seconds after a shot); Mutual Assistance Network (attack up from teammates of certain elements).

## Looks in Genshin

From memory, not checked against film. Watch her character demo, "Unofficial Operation", before animating.

- **Blunt Refusal:** big, swinging greatsword cuts with a gold edge. Long blonde curls, black and gold dress, wide hat.
- **Ceremonial Crystalshot:** she levels the closed or opening black-and-gold umbrella like a shotgun; a fan of yellow crystal shards bursts out, with recoil.
- **As the Sunlit Sky's Singing Salute:** she poses at ease with the umbrella while a row of ornate golden cannons appears and fires; gold blasts cover the enemies.
- **Cannon support:** single shells drop on enemies afterwards.

## Our version

| Slot | Name | What it does | SP / energy | Damage |
|---|---|---|---|---|
| Basic | Blunt Refusal | Greatsword combo on one enemy | +1 / +22 | 1.0x, 4 hits |
| Light | Blunt Refusal: Spin | Spins and slashes one enemy, then gains Shrapnel (`navia_shrapnel`: attack +0.1 per stack, 3 turns, no limit) | -1 / +29 | 1.3x, 5 hits (1, 1, 1, 1, 2) |
| Heavy | Ceremonial Crystalshot | Umbrella blast into one enemy | -1 / +29 | 1.9x, 1 hit |
| Ultimate | As the Sunlit Sky's Singing Salute | Cannons hit every enemy, then she gains 2 Shrapnel | costs 108, +5 back | 1.9x each, 6 hits |

Loop: light a few times to pile up Shrapnel, then fire. No support buff. No follow-up (a free hit that fires by itself after an action).

In the data file, "no limit" is a very large `max_stacks`. Two stacks from the ultimate means the status listed twice.

## First numbers

Health 900, attack 155, defense 55, speed 99, max energy 120. Element earth, class archer, combat type physical, weapon class gun. Set `pending_roster = true` (not in the run yet).

## Animation clips

To be matched at import. No Navia model, umbrella or clip is exported yet (`docs/roster.md`).

## What our rules can't do yet

| Missing | Simplest stand-in | Full version needs |
|---|---|---|
| A counter the heavy spends | Shrapnel is a stacking attack boost that runs out on its own. | A hero's own points, filled by hits and emptied by the heavy for more shards and damage. |
| Elemental reactions (crystal shards come from them) | Her own light makes Shrapnel. | A reaction rule. |
| Cannons that keep firing | All cannon hits happen at once. | A timed effect on her that fires each turn. |
| "Deals more damage" status (queue rows C1a, C1b) | Attack up. | Damage-dealt status once built. |

## Open points

- Weapon class: gun is my pick for the umbrella. Sword would match her greatsword.
- Is stacking attack with no limit too strong? The owner likes it, so test before changing.
- Her looks above need checking against footage.
