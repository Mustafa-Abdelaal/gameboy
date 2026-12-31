# Furina (`furina`): kit plan

Support (with summoned helpers): the theatrical star from Genshin Impact who calls sea creatures to fight and cheers her team on.

## Words used here

- **Basic attack**: the free move. **Light / heavy**: the two stronger moves that cost a shared point.
- **Ultimate**: the big cinematic move (5 to 8 seconds on screen), usable once the energy bar is full.
- **SP** (skill points): the pool the whole team shares. Basic adds 1, light or heavy spends 1.
- **Energy**: the bar that fills as a hero acts, up to the ultimate's cost.
- **Multiplier (x)**: damage as a share of attack. 1.5x with 120 attack is 180 before defense.
- **Status**: a timed effect on a unit. It lasts a number of that unit's own turns.
- **Damage over time / heal over time**: a status that hurts or heals its holder at each of their turns.
- **Summon**: a helper creature that fights beside its caller.
- **Support buff**: a permanent team bonus from a hero standing in the support place.

## Role and row

Support (team attack boost plus steady damage). Likes the back row or the support place after her skill is down.

## Real Genshin kit

Source: the in-game talent text, as copied by the public GitHub project theBowja/genshin-db (read 31 December 2026).
"Hydro" is Genshin's water element. The "elemental skill" is a hero's special move; the "elemental burst" is the ultimate.

- **Soloist's Solicitation** (normal attack): up to 4 sword strikes. Charged: a solo dance that flips her between two
  sides, **Ousia** (damage) and **Pneuma** (healing). Looks: light fencer thrusts and spins, top hat, long coat tails.
- **Salon Solitaire** (skill): Ousia bursts foam bubbles and calls **Gentilhomme Usher** (a ball octopus),
  **Surintendante Chevalmarin** (a bubbly seahorse) and **Mademoiselle Crabaletta** (an armoured crab), who attack in
  turns and spend allies' health to hit harder. Pneuma calls the **Singer of Many Waters**, who heals.
  Looks: a graceful turn, blue bubbles pop, the three water creatures bob around the field.
- **Let the People Rejoice** (burst): a stage of foam, water damage, then **Fanfare**: the more the party's health
  goes up and down, the more damage and healing everyone gets. Looks: water rises like a stage, spotlight, a bow.
- **Passives** (always-on talents): overhealing by others makes her heal the party a little; max health boosts her helpers.

## Our version

| Slot | Name | What it does | SP / energy | Damage |
|---|---|---|---|---|
| Basic | Soloist's Solicitation | One sword thrust | +1 / +22 | 0.95x, one enemy |
| Light | Solicitation: Solo Dance | A dancing flurry | -1 / +29 | 1.45x over 4 hits, one enemy |
| Heavy | Salon Solitaire | Bubbles hit all enemies, the three creatures appear and leave "Salon Members" (damage over time, 3 turns, stacks with no limit) | -1 / +29 | 0.9x to all, then 0.35x per turn |
| Ultimate | Let the People Rejoice | Foam stage hits all enemies; all allies get attack +25% for 3 turns and heal 5% of max health a turn for 3 turns | costs 108, +5 back | 1.4x to all |

**Support only:** support buff, team attack +11% (first guess).

## First numbers

Health 1000, attack 120, defense 60, speed 98, max energy 108. Element water, class caster, combat type magical,
weapon class sword. Set `pending_roster = true` (not in the run yet).

## Animation clips

To be matched at import. The three creatures need their own models and clips.

## What our rules can't do yet

| Missing | Simplest stand-in |
|---|---|
| Creatures with their own turns (needs summons) | Damage over time, creatures shown attacking |
| Paying health to hit harder (needs a move that costs health) | Left out |
| Fanfare growing as health changes (needs a hero counter and a damage-dealt status) | Flat team attack boost |
| Switching between damage and healing sides (needs a stance the player can flip) | Damage side only; healing sits in the ultimate |
| Healing that reacts to overhealing (needs a "when healed" trigger) | Left out |

## Open points

- The looks above are from memory, not checked against a video or wiki. Check them before animating.
- Do the creatures stay drawn on the field for the 3 turns? It reads much better, but it is extra screen work.
- Once summons exist she should be rebuilt around them.
- All numbers are first guesses.
