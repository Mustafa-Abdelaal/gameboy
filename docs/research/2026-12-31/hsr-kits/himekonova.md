# Himeko, Nova form (`himekonova`): kit plan

Himeko the Astral Express navigator in her new battle form, commanding a craft called Starblazer.

## Words used here

- **Basic attack:** the free front-row move that earns a skill point.
- **Light / heavy:** the two stronger moves you pick instead of the basic; a light is quick with many hits, a heavy is usually one big hit.
- **Ultimate:** the hero's showpiece move (5 to 8 seconds on screen), usable once the energy bar is full.
- **SP (skill points):** a pool the whole squad shares; the basic adds 1, a light or heavy spends 1.
- **Energy:** each hero's own bar; moves fill it and the ultimate spends it.
- **Multiplier (x):** damage as a share of attack, so 1.5x with 150 attack is 225 before defense.
- **Status:** a timed effect on someone, such as attack up; it lasts a number of that unit's own turns.
- **Front row / back row:** front-row heroes take turns now; back-row heroes wait behind and can swap in.
- **Summon:** a separate creature or machine that fights beside the hero.
- **Counter:** a hero's own points, filled by things that happen in the fight, that power something when full.
- **Follow-up attack:** a free hit that fires by itself straight after the action that triggered it.
- **Weakness and break:** hits of an enemy's weak element strip its shield layers, and at zero it is pushed back and takes more damage.

## Role and row

Fire damage to all enemies that also lifts the squad. Front row.

## Real Star Rail kit

Star Rail calls its one in-between move the **skill**. The **talent** is an always-on extra, and the **technique** is a trick used before a fight starts (our game has nothing like it, so it is left out).

- **Basic, Enkindle the First Lodestar:** one Fire hit, 100%.
- **Skill, Upraise the Vanward Cresset:** refills every ally's Assist Skill (below); all allies do 20% more damage for 3 turns.
- **Ultimate, We, Too, Stride the Stars:** she takes control of Starblazer: 6 beams of 32% on all enemies, or a much bigger orbital shot if she has saved Source Energy.
- **Talent, Of Fire and Far Faring:** Starblazer stays on the field and every ally gets a button to call it to attack.
- **Technique, Starcharter Cruise:** more technique uses and an attack that starts the fight.

## Our version

| Slot | Name | What it does | SP / energy | Damage |
|---|---|---|---|---|
| Basic | Enkindle the First Lodestar | One strike | +1 / +22 | 1.0x, 1 hit |
| Light | Hyperluminal Particle Beam | Three quick beam sweeps over all enemies | -1 / +29 | 1.2x, 3 hits |
| Heavy | Orbital Annihilation Pulse | One shot from orbit: target, plus everyone | -1 / +29 | 0.7x + 0.5x all, 1 hit |
| Ultimate | We, Too, Stride the Stars | Starblazer unloads; all allies attack +0.2 for 3 turns (`himekonova_semaphore`) | costs 115, +5 back | 2.4x, 6 hits, last one triple |

Now: no extra move. Later, with counters and follow-ups: **Source Energy** counter, +1 for each ally attack, full at 4, then Starblazer fires a free follow-up of 0.6x on all enemies; it spends those points and keeps the rest. No back-row or support move.

## First numbers

Health 880, attack 158, defense 50, speed 101, max energy 120. Element fire, class rider, combat type physical, weapon class sword, tag trailblazer. Set `pending_roster = true` (not in the run yet).

## Animation clips

To be matched at import. Check whether Starblazer's model comes with the export (not checked). Keep the id separate from the existing `himeko`.

## What our rules can't do yet

| Missing | Simplest stand-in |
|---|---|
| An extra button for allies; summon | Starblazer appears only in her own moves. |
| Own counter and follow-ups (queue row H56) | Leave the extra out. |
| "Deals more damage" status (queue row C1a) | Attack up. Once built, the ultimate gives damage dealt +0.2. |
| Ignoring weakness; random hits | Normal hits. |
