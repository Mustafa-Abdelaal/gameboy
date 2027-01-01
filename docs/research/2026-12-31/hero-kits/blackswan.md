# Black Swan (`blackswan`): kit plan

The fortune-teller from Honkai: Star Rail who reads memories with tarot cards and lets small wounds pile up until they kill.

## Words used here

- **Basic attack:** the free front-row move that earns a skill point.
- **Light / heavy:** the two stronger moves you pick instead of the basic; a light is quick with many hits, a heavy is usually one big hit.
- **Ultimate:** the hero's showpiece move (5 to 8 seconds on screen), usable once the energy bar is full.
- **SP (skill points):** a pool the whole squad shares; the basic adds 1, a light or heavy spends 1.
- **Energy:** each hero's own bar; moves fill it and the ultimate spends it.
- **Multiplier (x):** damage as a share of attack, so 1.5x with 150 attack is 225 before defense.
- **Status:** a timed effect on someone; it lasts a number of that unit's own turns.
- **Damage over time:** a status that hurts its owner at the start of each of their turns.

## Role and row

Damage over time on every enemy, plus weakening them. Front row.

## Real Star Rail kit

Star Rail calls its one in-between move the **skill**. The **talent** is an always-on extra.

- **Basic, Percipience, Silent Dawn:** one Wind hit, 60%, with a chance to add 1 **Arcana** (her own damage-over-time mark).
- **Skill, Decadence, False Twilight:** 90% to one enemy and its neighbours, adds Arcana, defense -20.8% for 3 turns.
- **Ultimate, Bliss of Otherworld's Embrace:** 120% to all enemies; for 2 turns they take 25% more damage on their own turn and their Arcana does not reset.
- **Talent, Loom of Fate's Caprice:** Arcana hurts at the start of the enemy's turn, 240% plus 12% per mark, up to 50 marks, then drops back to 1.

## Our version

| Slot | Name | What it does | SP / energy | Damage |
|---|---|---|---|---|
| Basic | Percipience, Silent Dawn | One thrown card; adds 1 Arcana | +1 / +22 | 0.8x, 1 hit |
| Light | Loom of Fate | Three cards fan out at one enemy; each hit adds 1 Arcana | -1 / +29 | 1.0x, 3 hits |
| Heavy | Decadence, False Twilight | One burst of dark water over all enemies; defense -20% for 3 turns (`blackswan_decadence`), 1 Arcana each | -1 / +29 | 1.0x on every enemy, 1 hit |
| Ultimate | Bliss of Otherworld's Embrace | The whole field sinks into her memory pool; 3 Arcana on every enemy | costs 108, +5 back | 1.6x on every enemy, 1 hit |

**Arcana** (`blackswan_arcana`): damage over time, 0.15x of her attack per mark at the start of the enemy's turn, lasts 3 turns, each new mark refreshes the time. Marks pile up with no limit (set `max_stacks = 99`); we do not copy Star Rail's cap of 50 or its reset to 1. `blackswan_decadence` also piles up. No passive, follow-up or special back-row move.

## First numbers

Health 860, attack 140, defense 50, speed 102, max energy 120. Element wind, class caster, combat type magic, weapon class not checked (use what Kafka uses). Set `pending_roster = true` (not in the run yet).

## Animation clips

To be matched at import; she comes with her own clips (roster: "In the installed game: model, own clips").

| Use | What it should look like |
|---|---|
| Basic | A flick of the wrist, one glowing card. |
| Light | She fans three cards and throws them one after another. |
| Heavy | She lifts her veil, a purple wave rolls over the enemy line. |
| Ultimate | She dances on a mirror-like pool, the enemies sink into it, the pool shatters. |

## What our rules can't do yet

| Missing | Simplest stand-in |
|---|---|
| "Takes more damage" (first rule in `docs/plans/rules-new-kits-need.md`) | Defense down on the heavy; swap in on the ultimate when built. |
| Hit neighbours only | All enemies. |
| Her mark counting as four kinds of damage over time at once | Left out. |

## Not checked

- Star Rail numbers are from memory, not looked up tonight.
- Whether many marks of one damage-over-time status add their damage together in our rules (the plan assumes yes).
- Her model and clips have not been exported or looked at.
