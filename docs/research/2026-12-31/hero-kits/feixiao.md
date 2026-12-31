# Feixiao (`feixiao`): kit plan

The fox-eared general from Honkai: Star Rail who hunts one target with a battle axe and never stops attacking.

## Words used here

- **Basic attack:** the free front-row move that earns a skill point.
- **Light / heavy:** the two stronger moves you pick instead of the basic; a light is quick with many hits, a heavy is usually one big hit.
- **Ultimate:** the hero's showpiece move (5 to 8 seconds on screen), usable once the energy bar is full.
- **SP (skill points):** a pool the whole squad shares; the basic adds 1, a light or heavy spends 1.
- **Energy:** each hero's own bar; moves fill it and the ultimate spends it.
- **Multiplier (x):** damage as a share of attack, so 1.5x with 150 attack is 225 before defense.
- **Status:** a timed effect on someone; it lasts a number of that unit's own turns.
- **Follow-up attack:** a free hit that fires by itself straight after the action that triggered it.
- **Counter:** a hero's own points, filled by things that happen in the fight.

## Role and row

Killer of one target who attacks again whenever allies attack. Front row.

## Real Star Rail kit

Star Rail calls its one in-between move the **skill**. The **talent** is an always-on extra.

- **Basic, Boltsunder:** one Wind hit, 100%.
- **Skill, Waraxe:** 200% to one enemy, then her follow-up fires at once.
- **Talent, Thunderhunt:** after an ally attacks, she adds a free 110% hit (once per turn) and deals 60% more damage for 2 turns.
- **Ultimate, Terrasplit:** she has no energy bar. Every 2 attacks by her team give 1 **Flying Aureus** (up to 12); the ultimate costs 6. Six quick hits and a finisher, 700% in total on one enemy.

## Our version

| Slot | Name | What it does | SP / energy | Damage |
|---|---|---|---|---|
| Basic | Boltsunder | One fast axe cut | +1 / +22 | 1.0x, 1 hit |
| Light | Thunderhunt | She darts in and out three times; attack +15% for 2 turns (`feixiao_thunderhunt`) | -1 / +29 | 1.3x, 3 hits |
| Heavy | Waraxe | One overhead chop with the full axe | -1 / +29 | 2.0x, 1 hit |
| Ultimate | Terrasplit | Six flying cuts through one enemy, then the axe splits the ground | costs 108, +5 back | 3.2x, 7 hits (the last much bigger) |

Now: she uses the normal energy bar. `feixiao_thunderhunt` piles up with no limit (set `max_stacks = 99`). Later, with counters and follow-ups: a **Flying Aureus** counter, +1 for every 2 attacks by allies, no maximum, the ultimate costs 6 of it in place of energy; and Thunderhunt becomes a free 1.1x hit after an ally's attack. No back-row or support move.

## First numbers

Health 830, attack 160, defense 46, speed 112, max energy 120. Element wind, class assassin, combat type physical, weapon class not checked (an axe; use the closest heavy-weapon class). Set `pending_roster = true` (not in the run yet).

## Animation clips

To be matched at import; she comes with her own clips (roster: "In the installed game: model, own clips").

| Use | What it should look like |
|---|---|
| Basic | A short dash and one cut. |
| Light | Three blurred passes through the enemy, landing back in place. |
| Heavy | A jump and one heavy downward chop. |
| Ultimate | She leaps, cuts the enemy from six sides in mid-air, then drops with the axe and cracks the floor. |

## What our rules can't do yet

| Missing | Simplest stand-in |
|---|---|
| Follow-up attack (plan: `docs/plans/follow-ups-and-back-row.md`) | The light move stands for it. |
| Hero's own counter that pays for the ultimate | Normal energy bar. |
| "Deals more damage" | Attack up on the light. |

## Not checked

- Star Rail numbers are from memory, not looked up tonight.
- Whether her ultimate export holds one long clip or several.
- Her model and clips have not been exported or looked at.
