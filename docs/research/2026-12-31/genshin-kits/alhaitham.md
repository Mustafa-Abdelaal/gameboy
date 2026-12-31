# Alhaitham (`alhaitham`): kit plan

Damage dealer: the dry, clever Scribe from Genshin Impact who collects floating light mirrors and gets stronger with each.

## Words used here

- **Basic attack**: the free move. **Light / heavy**: the two stronger moves that cost a shared point.
- **Ultimate**: the big cinematic move (5 to 8 seconds on screen), usable once the energy bar is full.
- **SP** (skill points): the pool the whole team shares. Basic adds 1, light or heavy spends 1.
- **Energy**: the bar that fills as a hero acts, up to the ultimate's cost.
- **Multiplier (x)**: damage as a share of attack. 1.5x with 145 attack is about 218 before defense.
- **Status**: a timed effect on a unit. It lasts a number of that unit's own turns.
- **Stack**: one more copy of the same status, adding up.

## Role and row

Damage (builds up, then pays off). Likes the front row, because mirrors only grow while he acts.

## Real Genshin kit

Source: the in-game talent text, as copied by the public GitHub project theBowja/genshin-db (read 31 December 2026).
"Dendro" is Genshin's plant element. The "elemental skill" is a hero's special move; the "elemental burst" is the ultimate.

- **Abductive Reasoning** (normal attack): up to 5 quick sword strikes, the third a double. Charged: 2 quick slashes.
  Looks: tight, economical sword cuts with a straight sword; plain trails until a mirror turns them green.
- **Universality: An Elaboration on Form** (skill): dashes forward, hits at the end, and forms a Chisel-Light Mirror
  (2 if he had none, 3 at most, fading over time). With mirrors, attacks turn Dendro and fire extra Projection Attacks,
  one per mirror. Looks: a green streak dash; glassy green-gold mirrors shaped like blades float behind him.
- **Particular Field: Fetters of Phenomena** (burst): a binding field hits an area many times, uses up all mirrors for
  more hits, then gives back new ones (fewer the more he used). Looks: a large green geometric cage of light closes
  over the enemies and rapid slashes of light cut through it.
- **Passives** (always-on talents): a charged or falling hit can make a mirror; Elemental Mastery (Genshin's stat for
  element damage combos) makes the mirror hits and burst stronger.

## Our version

"Chisel-Light Mirror" is a status on himself: attack +8% per stack, lasts 3 of his turns, stacks with no limit.

| Slot | Name | What it does | SP / energy | Damage |
|---|---|---|---|---|
| Basic | Abductive Reasoning | One sword strike | +1 / +22 | 1.0x, one enemy |
| Light | Abductive Reasoning: Twin Cuts | Charged attack with mirror cuts; gain 1 mirror | -1 / +29 | 1.5x over 4 hits, one enemy |
| Heavy | Universality: An Elaboration on Form | Dash and strike; gain 2 mirrors | -1 / +29 | 2.1x, one enemy |
| Ultimate | Particular Field: Fetters of Phenomena | The cage cuts all enemies many times, then gain 2 mirrors | costs 108, +5 back | 2.2x to all over 6 hits |

## First numbers

Health 900, attack 145, defense 55, speed 103, max energy 108. Element arcane (stand-in for Dendro), class saber,
combat type magical, weapon class sword. Set `pending_roster = true` (not in the run yet).

## Animation clips

To be matched at import.

## What our rules can't do yet

| Missing | Simplest stand-in |
|---|---|
| A mirror count of 0 to 3 that moves can read and spend (needs a hero counter) | Stacking attack-up status |
| Projection Attacks after a hit (needs follow-up attacks, an extra attack right after the action) | Extra hits drawn inside the light move |
| Ultimate hits more per mirror, then refunds (needs a counter the move can spend) | Fixed 6 hits and 2 mirrors back |
| Attacks changing element while mirrors are up (needs element change on a status) | Green effect on screen only |
| Elemental combos | Left out |

## Open points

- We have no plant element. I picked arcane; wind is the other choice.
- The looks above are from memory, not checked against a video or wiki. Check them before animating.
- The owner likes no limits, so mirrors stack past Genshin's 3. How many to draw on screen (3 at most?) is open.
- All numbers are first guesses.
