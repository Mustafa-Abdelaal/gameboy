# Cyno (`cyno`): kit plan

Damage dealer: the stern General Mahamatra from Genshin Impact, whose ultimate calls a jackal spirit into him and changes his moves.

## Words used here

- **Basic attack**: the free move. **Light / heavy**: the two stronger moves that cost a shared point.
- **Ultimate**: the big cinematic move (5 to 8 seconds on screen), usable once the energy bar is full.
- **SP** (skill points): the pool the whole team shares. Basic adds 1, light or heavy spends 1.
- **Energy**: the bar that fills as a hero acts, up to the ultimate's cost.
- **Multiplier (x)**: damage as a share of attack. 1.5x with 145 attack is about 218 before defense.
- **Transform**: the hero swaps to a second set of moves for the rest of the battle.

## Role and row

Damage (weak start, strong after transforming). Likes the front row.

## Real Genshin kit

Source: the in-game talent text, as copied by the public GitHub project theBowja/genshin-db (read 31 December 2026).
"Electro" is Genshin's lightning element. The "elemental skill" is a hero's special move; the "elemental burst" is the ultimate.

- **Invoker's Spear** (normal attack): up to 4 polearm strikes, the third a double. Charged: a lunge.
  Looks: fast spear work, low stance, jackal-eared headdress; plain trails.
- **Secret Rite: Chasmic Soulfarer** (skill): a quick thrust with lightning along the path. During the burst it
  becomes **Mortuary Rite**, a wide thunder strike that also lengthens the burst. Looks: a purple lightning streak;
  Mortuary Rite is a ring of violet thunder around him.
- **Sacred Rite: Wolf's Swiftness** (burst): a divine spirit enters him and he becomes the **Pactsworn Pathclearer**:
  lightning attacks in a 5-strike string, harder to interrupt, up to 18 seconds. Looks: purple lightning falls on
  him, a jackal spirit glow covers head and arms, and his strikes leave violet claw-like arcs.
- **Passives** (always-on talents): a well-timed skill during the burst hits 35% harder and fires 3 **Duststalker
  Bolts** (each his full attack as damage). Elemental Mastery (the stat for element combos) adds damage.

## Our version

Before the ultimate:

| Slot | Name | What it does | SP / energy | Damage |
|---|---|---|---|---|
| Basic | Invoker's Spear | One spear strike | +1 / +22 | 1.0x, one enemy |
| Light | Invoker's Spear: Lunge | Lunge with several thrusts | -1 / +29 | 1.5x over 3 hits, one enemy |
| Heavy | Secret Rite: Chasmic Soulfarer | Lightning thrust | -1 / +29 | 2.0x, one enemy |
| Ultimate | Sacred Rite: Wolf's Swiftness | The spirit arrives, a thunder strike, then transform | costs 110, +5 back | 1.2x to all |

After transforming (Pactsworn Pathclearer, rest of the battle):

| Slot | Name | What it does | SP / energy | Damage |
|---|---|---|---|---|
| Basic | Pathclearer's Strike | Lightning double strike | +1 / +22 | 1.25x over 2 hits |
| Light | Pathclearer's String | The 5-strike string | -1 / +29 | 1.9x over 5 hits |
| Heavy | Mortuary Rite | Thunder ring | -1 / +29 | 1.7x to all |
| Ultimate | Judication | A heavy thrust, then 3 Duststalker Bolts | costs 110, +5 back | 3.0x to one over 4 hits |

## First numbers

Health 900, attack 145, defense 55, speed 100, max energy 110. Element lightning, class lancer, combat type magical,
weapon class shield_spear (the game's class for spears). Set `pending_roster = true` (not in the run yet).

## Animation clips

To be matched at import. The transformed set needs its own clips.

## What our rules can't do yet

| Missing | Simplest stand-in |
|---|---|
| A changed state that runs out and can be lengthened (needs a timed transform) | Lasts the rest of the battle |
| Timing window for Judication (needs a counter or charge the move reads) | Judication is the second ultimate |
| Bolts fired by themselves after the skill (needs follow-up attacks) | Bolts are hits inside one move |
| Harder to interrupt, elemental combos | Left out |

## Open points

- "Pathclearer's Strike" and "Pathclearer's String" are names I made up. The looks are from memory, not checked.
- A transform that never ends may be too strong; lower the transformed numbers or wait for a timed one.
- In Genshin the burst itself does no damage. I added a thunder strike so the ultimate lands something.
- All numbers are first guesses.
