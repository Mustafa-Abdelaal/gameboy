# Rin Tohsaka (`tohsakarin`): kit plan

The jewel magician from Fate/stay night, sharp-tongued and good with money she then spends as ammunition.

## Words used here

- **Basic attack:** the free front-row move that earns a skill point.
- **Light / heavy:** the two stronger moves you pick instead of the basic; a light is quick with many hits, a heavy is usually one big hit.
- **Ultimate:** the hero's showpiece move (5 to 8 seconds on screen), usable once the energy bar is full.
- **SP (skill points):** a pool the whole squad shares; the basic adds 1, a light or heavy spends 1.
- **Energy:** each hero's own bar; moves fill it and the ultimate spends it.
- **Multiplier (x):** damage as a share of attack, so 1.5x with 150 attack is 225 before defense.
- **Status:** a timed effect on someone, such as attack up; it lasts a number of that unit's own turns.
- **Front row / back row:** front-row heroes take turns now; back-row heroes wait behind and can swap in.
- **Counter:** a hero's own points, filled by things that happen in the fight, that power something when full.
- **Follow-up attack:** a free hit that fires by itself straight after the action that triggered it.
- **Critical hit:** a lucky hit that does extra damage.

## Role and row

Area damage (hits many enemies). Front row; pairs well with a squad that needs skill points back.

## Real Star Rail kit

Star Rail calls its one in-between move the **skill**. The **talent** is an always-on extra, and the **technique** is a trick used before a fight starts (our game has nothing like it, so it is left out).

- **Basic, Bajiquan:** one Quantum hit, 100%.
- **Skill, Jeweled Sword Zelretch:** 180% on one enemy. With enough gems it becomes Second Magic Experiment: 90% to all, then more random 90% hits until the gems run out.
- **Ultimate, An Gal Ta Ki Gal Se:** 600% on one enemy and 200% on the rest, gives back 1 skill point, all enemies take 20% more damage for 3 turns.
- **Talent, Gem Magecraft:** she gains Gem Energy for every skill point any ally spends or earns, and allies who do so hit harder on critical hits. A second talent is a joint free attack after Archer's skill.
- **Technique, Conversion Charge:** starts the next fight with 10 Gem Energy.

## Our version

| Slot | Name | What it does | SP / energy | Damage |
|---|---|---|---|---|
| Basic | Bajiquan | A martial-arts palm strike | +1 / +22 | 1.0x, 1 hit |
| Light | Second Magic Experiment | Gems burst one after another on the target, then a flash over everyone | -1 / +29 | 1.0x (3 hits) + 0.56x all (1 hit) |
| Heavy | Jeweled Sword Zelretch | One huge sweep of the jewel sword | -1 / +29 | 1.56x, 1 hit |
| Ultimate | An Gal Ta Ki Gal Se | Everything she saved at once; squad +1 SP; all enemies defense -0.2 for 3 turns (`rin_exposed`) | costs 115, +5 back | 2.1x + 0.9x all, 1 hit |

Now: no extra move. Later, once counters and follow-ups exist: **Gem Energy** counter, +1 for each skill point the squad spends or earns, full at 7, fires a follow-up of 3 gem hits on all enemies (0.3x each); it spends those points and keeps the rest. No back-row or support move.

## First numbers

Health 870, attack 158, defense 48, speed 103, max energy 120. Element arcane (Star Rail Quantum), class caster, combat type magical, weapon class catalyst, tag magician. Set `pending_roster = true` (not in the run yet).

## Animation clips

To be matched at import.

## What our rules can't do yet

| Missing | Simplest stand-in |
|---|---|
| "Takes more damage" status (queue row C1a) | Defense down. Once built, the ultimate uses +0.20 damage taken. |
| Own counter and follow-ups (queue row H56, battle rules for new kits) | Leave the extra out. |
| Spending a changing amount of SP; random hits | Fixed hits. |
| Joint attack with Archer (needs two heroes at once) | Leave out. |
