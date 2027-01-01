# Jing Yuan (`jingyuan`): kit plan

The relaxed, scheming general of the Xianzhou, with a glaive and a giant lightning spirit called the Lightning-Lord.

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

## Role and row

Damage against many enemies. Front row.

## Real Star Rail kit

Star Rail calls its one in-between move the **skill**. The **talent** is an always-on extra, and the **technique** is a trick used before a fight starts (our game has nothing like it, so it is left out).

- **Basic, Glistening Light:** one Lightning hit, 100%.
- **Skill, Rifting Zenith:** 100% to all enemies; the Lightning-Lord gets 2 more hits on its next turn.
- **Ultimate, Lightbringer:** 200% to all enemies; the Lightning-Lord gets 3 more hits.
- **Talent, Prana Extirpated:** the Lightning-Lord is a summon with its own turns (speed 60). It starts at 3 hits, up to 10, each 66% on a random enemy, with a smaller share on the neighbours, and gets faster with more hits. These count as follow-up attacks.
- **Technique, Spiritus Invocation:** the Lightning-Lord gets 3 more hits on its first turn.

## Our version

| Slot | Name | What it does | SP / energy | Damage |
|---|---|---|---|---|
| Basic | Glistening Light | One glaive strike | +1 / +22 | 1.0x, 1 hit |
| Light | Lightning-Lord | The spirit appears and throws quick bolts at one enemy | -1 / +29 | 1.3x, 5 hits |
| Heavy | Rifting Zenith | One sweeping slash over all enemies | -1 / +29 | 1.3x, 1 hit |
| Ultimate | Lightbringer | The spirit strikes the whole field; his speed +0.2 for 2 turns (`jingyuan_surge`) | costs 108, +5 back | 2.2x, 3 hits |

Now: the spirit is only the light move and part of the ultimate. Later, with counters and follow-ups: **Lightning-Lord** counter, heavy +2, ultimate +3, full at 5, then a free follow-up of 5 bolts on all enemies (0.2x each); it spends those points and keeps the rest. No back-row or support move.

## First numbers

Health 880, attack 155, defense 52, speed 99, max energy 120. Element lightning, class lancer, combat type physical, weapon class shield_spear. Set `pending_roster = true` (not in the run yet).

## Animation clips

To be matched at import. Check whether the Lightning-Lord's own model and clips come with the export (not checked).

## What our rules can't do yet

| Missing | Simplest stand-in |
|---|---|
| A summon with its own turns | The counter plus follow-up above; until then the light move. |
| Own counter and follow-ups (queue row H56) | Light move only. |
| Random targets and neighbour damage | All enemies, or the picked one. |
