# Arlecchino (`arlecchino`): kit plan

Damage dealer: the cold "Knave" from Genshin Impact who fights with a scythe-like polearm and blood-red fire.

## Words used here

- **Basic attack**: the free move. **Light / heavy**: the two stronger moves that cost a shared point.
- **Ultimate**: the big cinematic move (5 to 8 seconds on screen), usable once the energy bar is full.
- **SP** (skill points): the pool the whole team shares. Basic adds 1, light or heavy spends 1.
- **Energy**: the bar that fills as a hero acts, up to the ultimate's cost.
- **Multiplier (x)**: damage as a share of attack. 1.5x with 150 attack is 225 before defense.
- **Status**: a timed effect on a unit. It lasts a number of that unit's own turns.
- **Damage over time**: a status that hurts its holder at each of their turns.

## Role and row

Damage (marks enemies, keeps hurting them, hits hard). Likes the front row.

## Real Genshin kit

Source: the in-game talent text, as copied by the public GitHub project theBowja/genshin-db (read 31 December 2026).
"Pyro" is Genshin's fire element. The "elemental skill" is a hero's special move; the "elemental burst" is the ultimate.
"Bond of Life" is a Genshin debt that swallows the holder's healing until it is paid off.

- **Invitation to a Beheading** (normal attack): up to 6 polearm strikes. Charged: a dash and a cleave. With a large
  Bond of Life she enters **Masque of the Red Death**: attacks turn Pyro, hit harder and pay the debt down.
  Looks: sharp, dance-like sweeps; in the Masque the blade and trails burn red and black, like a scythe.
- **All Is Ash** (skill): fire on several nearby enemies and a dash cleave on one. Those hit get a **Blood-Debt
  Directive** that burns them every few seconds. She can absorb the marks to gain Bond of Life.
  Looks: a fast crossing slash in red-black "Balemoon" flame; a red mark hangs over each enemy.
- **Balemoon Rising** (burst): a great wing of fire beats down on an area, absorbs the marks and heals her.
  Looks: a huge red-and-black wing sweeps across the screen, dark light, falling embers.
- **Passives** (always-on talents): beating a marked enemy pays her more; in combat her Pyro damage is up 40%; only
  her own burst can heal her.

## Our version

| Slot | Name | What it does | SP / energy | Damage |
|---|---|---|---|---|
| Basic | Invitation to a Beheading | One polearm strike | +1 / +22 | 1.0x, one enemy |
| Light | Masque of the Red Death | Dash and several red cleaves | -1 / +29 | 1.55x over 4 hits, one enemy |
| Heavy | All Is Ash | Big cleave on one; "Blood-Debt" (damage over time, 3 turns, stacks with no limit) on all enemies | -1 / +29 | 1.7x to one, then 0.3x per turn |
| Ultimate | Balemoon Rising | Fire wing over all enemies; she heals 25% of her max health | costs 110, +5 back | 2.2x to all, one hit |

## First numbers

Health 880, attack 150, defense 55, speed 102, max energy 110. Element fire, class lancer, combat type magical,
weapon class shield_spear (the game's class for spears). Set `pending_roster = true` (not in the run yet).

## Animation clips

To be matched at import.

## What our rules can't do yet

| Missing | Simplest stand-in |
|---|---|
| Bond of Life (needs a new "healing debt" bar) | Left out; the ultimate just heals |
| Absorbing marks to power up (needs a move that spends statuses and a hero counter) | Marks stay and keep burning |
| Masque switching on and off by debt size (needs a changed state tied to a counter) | The light move is the Masque |
| Reward for beating a marked enemy (needs a "when an enemy falls" trigger) | Left out |
| Only her burst can heal her (needs a heal block) | Left out, others can heal her |
| "Deals 40% more Pyro damage" (needs a damage-dealt status) | Built into her high attack |

## Open points

- The looks above are from memory, not checked against a video or wiki. Check them before animating.
- Leaving Bond of Life out loses her main trade-off. Is that fine for a first version?
- Weapon class: the list has no scythe or polearm of its own. shield_spear is the nearest.
- All numbers are first guesses.
