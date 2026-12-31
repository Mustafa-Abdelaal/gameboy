# Diluc (`diluc`): kit plan

The grim wine-house owner from Genshin Impact who patrols at night with a huge two-handed sword and a fire phoenix.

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

Plain, strong fire damage. Front row. Needs no new rule, so he is cheap once Genshin models can be imported.

## Real Genshin kit

Genshin calls the in-between move the **elemental skill** and the ultimate the **elemental burst**.

- **Normal attack, Tempered Sword:** four slow, heavy swings.
- **Skill, Searing Onslaught:** a forward fire slash that can be used three times in a row.
- **Burst, Dawn:** he knocks enemies back with flames, then sends a fire phoenix straight through them; his sword stays on fire for a while after.

## Our version

| Slot | Name | What it does | SP / energy | Damage |
|---|---|---|---|---|
| Basic | Tempered Sword | One heavy swing | +1 / +22 | 1.0x, 1 hit |
| Light | Searing Onslaught | Three fire slashes in a row, each stepping forward | -1 / +29 | 1.4x, 3 hits |
| Heavy | Blazing Cleave | One overhead cut with the burning sword | -1 / +29 | 1.9x, 1 hit |
| Ultimate | Dawn | A blast of flame, then the phoenix flies through the whole enemy line; burn, 0.3x a turn for 2 turns (`diluc_dawn_burn`) | costs 108, +5 back | 2.4x on every enemy, 2 hits |

"Blazing Cleave" is our name; Genshin has no single big hit for him, so it stands for the last swing of his normal attack with the sword on fire. `diluc_dawn_burn` piles up with no limit (set `max_stacks = 99`). No passive, follow-up, support-place or special back-row move.

## First numbers

Health 920, attack 158, defense 52, speed 100, max energy 120. Element fire, class warrior (use the closest existing class), combat type physical, weapon class greatsword (use the name the data already has for two-handed swords). Set `pending_roster = true` (not in the run yet).

## Animation clips

He has his own model and clips in the installed game, but waits for the Genshin name list and the converter (the tool named in the Raiden Shogun row of the roster).

| Use | What it should look like |
|---|---|
| Basic | A slow, wide swing; the sword's weight pulls him round. |
| Light | Three slashes, each with a bigger arc of flame. |
| Heavy | He lifts the sword over his head, flames run up it, one cut down. |
| Ultimate | He sweeps the sword back, a bird of fire forms on the blade and shoots through the enemies. |

## What our rules can't do yet

| Missing | Simplest stand-in |
|---|---|
| Elements that react | Plain fire damage. |
| His sword staying on fire after the ultimate | Left out; the burn on enemies stands for it. |

## Not checked

- Genshin numbers are from memory, not looked up tonight.
- Whether his name is in the installed game's list.
