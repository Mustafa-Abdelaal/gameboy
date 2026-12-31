# Fu Xuan (`fuxuan`): kit plan

The small, proud master diviner of the Xianzhou, who sees what is coming and takes the blow herself.

## Words used here

- **Basic attack:** the free front-row move that earns a skill point.
- **Light / heavy:** the two stronger moves you pick instead of the basic; a light is quick with many hits, a heavy is usually one big hit.
- **Ultimate:** the hero's showpiece move (5 to 8 seconds on screen), usable once the energy bar is full.
- **SP (skill points):** a pool the whole squad shares; the basic adds 1, a light or heavy spends 1.
- **Energy:** each hero's own bar; moves fill it and the ultimate spends it.
- **Multiplier (x):** damage as a share of attack, so 1.5x with 150 attack is 225 before defense.
- **Status:** a timed effect on someone, such as attack up; it lasts a number of that unit's own turns.
- **Front row / back row:** front-row heroes take turns now; back-row heroes wait behind and can swap in.
- **Taunt:** forces the enemy's single-target attacks onto this hero.
- **Shield:** extra points that soak damage before health does.
- **Support buff:** a small permanent boost a hero gives the squad from the separate support place, where they never take turns.

## Role and row

Shielder and protector. Front row, where the taunt and shields matter.

## Real Star Rail kit

Star Rail calls its one in-between move the **skill**. The **talent** is an always-on extra, and the **technique** is a trick used before a fight starts (our game has nothing like it, so it is left out).

- **Basic, Novaburst:** one Quantum hit for 50% of her maximum health.
- **Skill, Known by Stars, Shown by Hearts:** for 3 turns teammates pass 65% of the damage they take to her, and gain health (6% of hers) and critical chance (+12%).
- **Ultimate, Woes of Many Morphed to One:** 100% of her maximum health to all enemies, and one more use of her self-heal.
- **Talent, Bleak Breeds Bliss:** while she is up the whole team takes 18% less damage; at half health or lower she heals herself.
- **Technique, Of Fortune Comes Fate:** a barrier for 20 seconds while walking around; a fight started under it begins with her skill already on.

## Our version

| Slot | Name | What it does | SP / energy | Damage |
|---|---|---|---|---|
| Basic | Novaburst | One star at one enemy | +1 / +22 | 0.9x, 1 hit |
| Light | Known by Stars, Shown by Hearts | Guards all allies: defense +0.15 for 3 turns (`fuxuan_matrix`); she taunts for 2 turns (`fuxuan_taunt`) | -1 / +29 | none |
| Heavy | Of Fortune Comes Fate | Barrier on all allies: shield worth 0.1 of each one's max health, damage taken -0.18, 3 turns (`fuxuan_barrier`) | -1 / +29 | none |
| Ultimate | Woes of Many Morphed to One | A falling star on all enemies; she heals 0.25 of her own max health | costs 115, +5 back | 1.7x, 1 hit |

**Support only:** support buff "Matrix of Prescience", squad defense +0.10, permanent. No follow-up.

## First numbers

Health 1200, attack 110, defense 95, speed 100, max energy 120. Element arcane (Star Rail Quantum), class shielder, combat type magical, weapon class catalyst. Set `pending_roster = true` (not in the run yet).

## Animation clips

To be matched at import.

## What our rules can't do yet

| Missing | Simplest stand-in |
|---|---|
| Moving an ally's damage onto her | Taunt plus the defense buff, so she takes more of the hits. |
| Always-on extra (a passive) | The 18% cut lives in the heavy's barrier. |
| Heal by herself at low health; damage from max health | Self-heal on the ultimate; damage uses attack. |
