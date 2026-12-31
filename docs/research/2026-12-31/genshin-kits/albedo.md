# Albedo (`albedo`): kit plan

Support who adds damage: the calm alchemist from Genshin Impact who plants a golden flower that keeps hurting enemies.

## Words used here

- **Basic attack**: the free move. **Light / heavy**: the two stronger moves that cost a shared point.
- **Ultimate**: the big cinematic move (5 to 8 seconds on screen), usable once the energy bar is full.
- **SP** (skill points): the pool the whole team shares. Basic adds 1, light or heavy spends 1.
- **Energy**: the bar that fills as a hero acts, up to the ultimate's cost.
- **Multiplier (x)**: damage as a share of attack. 1.5x with 140 attack is 210 before defense.
- **Status**: a timed effect on a unit. It lasts a number of that unit's own turns.
- **Damage over time**: a status that hurts its holder at each of their turns.
- **Support buff**: a permanent team bonus from a hero standing in the support place.

## Role and row

Support (steady extra damage and a team boost). Likes the front row early, so the flower goes down first.

## Real Genshin kit

Source: the in-game talent text, as copied by the public GitHub project theBowja/genshin-db (read 31 December 2026).
"Geo" is Genshin's earth element. The "elemental skill" is a hero's special move; the "elemental burst" is the ultimate.

- **Favonius Bladework - Weiss** (normal attack): up to 5 quick sword strikes. The charged attack is 2 quick slashes.
  Looks: neat, upright fencing with a short sword; thin white trails; his white coat with gold trim swings.
- **Abiogenesis: Solar Isotoma** (skill): creates a flower by alchemy that hurts enemies around it. Enemies hit inside
  its field set off Transient Blossoms (small bursts). An ally standing on it is lifted on a crystal platform.
  Looks: a hand gesture, then a golden-yellow flower of crystal inside a glowing circle; small golden blooms pop.
- **Rite of Progeniture: Tectonic Tide** (burst): crystals surge forward and hit an area. With the flower out,
  7 extra Fatal Blossoms bloom. Looks: amber crystal spikes rip out of the ground in a wave, golden light and shards.
- **Passives** (always-on talents): blossoms hit 25% harder against enemies below half health; the burst raises the
  party's Elemental Mastery (Genshin's stat for element damage combos).

## Our version

| Slot | Name | What it does | SP / energy | Damage |
|---|---|---|---|---|
| Basic | Favonius Bladework - Weiss | One sword strike | +1 / +22 | 1.0x, one enemy |
| Light | Weiss: Twin Slashes | The charged attack, stretched to several hits | -1 / +29 | 1.5x over 3 hits, one enemy |
| Heavy | Abiogenesis: Solar Isotoma | Flower rises. Hits all enemies and leaves each with "Transient Blossoms", damage over time for 3 turns, stacks with no limit | -1 / +29 | 1.0x to all, then 0.3x per turn |
| Ultimate | Rite of Progeniture: Tectonic Tide | Crystal wave over all enemies; whole team attack +20% for 2 turns | costs 100, +5 back | 2.0x to all over 3 hits |

**Support only:** support buff, team defense +11% (first guess).

## First numbers

Health 900, attack 135, defense 70, speed 97, max energy 100. Element earth, class caster, combat type magical,
weapon class sword. Set `pending_roster = true` (not in the run yet).

## Animation clips

To be matched at import.

## What our rules can't do yet

| Missing | Simplest stand-in |
|---|---|
| A flower that stays on the field and fires when an enemy is hit (needs a field or summon that reacts to hits) | Damage over time on every enemy |
| Extra blossoms only if the flower is out (needs a move that checks for a status) | The ultimate always hits 3 times |
| Damage that grows with defense (needs damage scaling from defense) | Scales with attack |
| Harder hits below half health (needs a health condition) | Left out |
| Elemental Mastery (needs elemental combos) | Team attack up |

## Open points

- The looks above are from memory, not checked against a video or wiki. Check them before animating.
- The crystal platform that lifts an ally is left out. It has no use in a turn-based fight as far as I can see.
- Should the flower be one mark on all enemies (as here) or a picture that stays on screen for 3 turns?
- All numbers are first guesses.
