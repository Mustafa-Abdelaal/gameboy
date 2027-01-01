# Candace (`candace`): kit plan

Shielder: the desert village guardian from Genshin Impact who fights with a spear and a big shield, and blesses allies with water.

## Words used here

- **Basic attack**: the free move. **Light / heavy**: the two stronger moves that cost a shared point.
- **Ultimate**: the big cinematic move (5 to 8 seconds on screen), usable once the energy bar is full.
- **SP** (skill points): the pool the whole team shares. Basic adds 1, light or heavy spends 1.
- **Energy**: the bar that fills as a hero acts, up to the ultimate's cost.
- **Multiplier (x)**: damage as a share of attack. 1.5x with 110 attack is 165 before defense.
- **Shield**: a layer that soaks damage before health does.
- **Taunt**: a status that forces enemies to aim single-target moves at its holder.
- **Support buff**: a permanent team bonus from a hero standing in the support place.

## Role and row

Shielder (protects the team and draws attacks). Likes the front row.

## Real Genshin kit

Source: the in-game talent text, as copied by the public GitHub project theBowja/genshin-db (read 31 December 2026).
"Hydro" is Genshin's water element. The "elemental skill" is a hero's special move; the "elemental burst" is the ultimate.

- **Gleaming Spear - Guardian Stance** (normal attack): up to 4 spear strikes, the third a double. Charged: a lunge.
  Looks: guarded stance with the shield up front, short firm thrusts, plain trails.
- **Sacred Rite: Heron's Sanctum** (skill): a tap is a shield rush with water damage. Held, she raises a barrier that
  grows with her max health, then leaps and strikes; being hit charges it at once. Looks: the gold shield comes up
  inside a clear blue water barrier, then a jumping slam with a splash.
- **Sacred Rite: Wagtail's Tide** (burst): raises her weapon, hits an area with water and blesses the active hero:
  stronger element damage on normal attacks, water on swords and spears, and a water wave when heroes swap.
  Looks: spear lifted high, a wide ring of water bursts out, a crown-like water glow rests on the blessed ally.
- **Passives** (always-on talents): more element damage on normal attacks the more max health she has.

## Our version

| Slot | Name | What it does | SP / energy | Damage |
|---|---|---|---|---|
| Basic | Gleaming Spear - Guardian Stance | One spear strike | +1 / +22 | 0.9x, one enemy |
| Light | Guardian Stance: Charged Lunge | A lunge with several thrusts | -1 / +29 | 1.45x over 3 hits, one enemy |
| Heavy | Sacred Rite: Heron's Sanctum | Shield slam; all allies get a shield of 12% of their max health for 2 turns; Candace taunts for 1 turn | -1 / +29 | 1.5x, one enemy |
| Ultimate | Sacred Rite: Wagtail's Tide | Water burst on all enemies; all allies get attack +20% for 3 turns | costs 108, +5 back | 1.4x to all |

**Support only:** support buff, team max health +10% (first guess).

## First numbers

Health 1200, attack 110, defense 90, speed 96, max energy 108. Element water, class shielder, combat type physical,
weapon class shield_spear. Set `pending_roster = true` (not in the run yet).

## Animation clips

To be matched at import.

## What our rules can't do yet

| Missing | Simplest stand-in |
|---|---|
| A shield and attack that grow with her own max health (needs scaling from the caster's max health) | Shield by each ally's max health |
| Stronger shield against water (needs shields that care about element) | Plain shield |
| Water on allies' weapons and more element damage (needs element change and a damage-dealt status) | Team attack up |
| Water wave when heroes swap (needs a "on swap" follow-up attack) | Left out |
| Charging the barrier by being hit (needs an "when hit" trigger) | Left out |

## Open points

- In Genshin the barrier covers only her. I widened it to the team so she works as a shielder here. Owner's call.
- The looks above are from memory, not checked against a video or wiki. Check them before animating.
- All numbers are first guesses.
