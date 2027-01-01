# Bronya (`bronya`): kit plan

The commander of Belobog's guards, a rifle user who gives the orders.

## Words used here

- **Basic attack:** the free front-row move that earns a skill point.
- **Light / heavy:** the two stronger moves you pick instead of the basic; a light is quick with many hits, a heavy is usually one big hit.
- **Ultimate:** the hero's showpiece move (5 to 8 seconds on screen), usable once the energy bar is full.
- **SP (skill points):** a pool the whole squad shares; the basic adds 1, a light or heavy spends 1.
- **Energy:** each hero's own bar; moves fill it and the ultimate spends it.
- **Multiplier (x):** damage as a share of attack, so 1.5x with 150 attack is 225 before defense.
- **Status:** a timed effect on someone, such as attack up; it lasts a number of that unit's own turns.
- **Front row / back row:** front-row heroes take turns now; back-row heroes wait behind and can swap in.
- **Support buff:** a small permanent boost a hero gives the squad from the separate support place, where they never take turns.
- **Critical hit:** a lucky hit that does extra damage.

## Role and row

Support (makes allies stronger). Likes the back row or the support place; in the front row she is a buffer with a weak rifle.

## Real Star Rail kit

Star Rail calls its one in-between move the **skill**. The **talent** is an always-on extra, and the **technique** is a trick used before a fight starts (our game has nothing like it, so it is left out).

- **Basic, Windrider Bullet:** one Wind hit, 100%.
- **Skill, Combat Redeployment:** removes one bad status from an ally, lets them act immediately, and their damage goes up 66% for 1 turn.
- **Ultimate, The Belobog March:** all allies: attack +55% and stronger critical hits (16% of her critical damage plus 20%) for 2 turns. No damage.
- **Talent, Leading the Way:** after her basic, her next turn comes 30% sooner.
- **Technique, Banner of Command:** next fight starts with all allies' attack +15% for 2 turns.

## Our version

| Slot | Name | What it does | SP / energy | Damage |
|---|---|---|---|---|
| Basic | Windrider Bullet | One rifle shot, then she steps up: own speed +0.3 for 1 turn (`bronya_leading`) | +1 / +22 | 1.0x, 1 hit |
| Light | Combat Redeployment | Quick order to one ally: remove 1 bad status, attack +0.3 (`bronya_order`) and speed +0.25 (`bronya_haste`) for 1 turn | -1 / +29 | none |
| Heavy | Banner of Command | Rallying call: all allies attack +0.15 for 2 turns (`bronya_banner`) | -1 / +29 | none |
| Ultimate | The Belobog March | The army marches: all allies attack +0.35 for 2 turns (`bronya_march`) | costs 108, +5 back | none |

**Support only:** support buff "Command" (name made up), squad attack +0.10, permanent. No follow-up.

## First numbers

Health 900, attack 130, defense 55, speed 99, max energy 120. Element wind, class ruler, combat type physical, weapon class gun. Set `pending_roster = true` (not in the run yet).

## Animation clips

To be matched at import.

## What our rules can't do yet

| Missing | Simplest stand-in |
|---|---|
| Act immediately / move a turn forward | Speed up on the ally, and on herself after a basic. |
| "Deals more damage" status (being built: queue rows C1a, C1b) | Attack up. Once built, the light gives damage dealt +0.66 instead of attack +0.3. |
| Critical-hit buffs (queue row C2a) | Leave out. Once built, the ultimate also raises critical damage. |
