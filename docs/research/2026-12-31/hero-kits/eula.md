# Eula (`eula`): kit plan

The proud knight captain from Genshin Impact who fights like a dancer with a two-handed sword, and ends with a blade of light that explodes.

## Words used here

- **Basic attack:** the free front-row move that earns a skill point.
- **Light / heavy:** the two stronger moves you pick instead of the basic; a light is quick with many hits, a heavy is usually one big hit.
- **Ultimate:** the hero's showpiece move (5 to 8 seconds on screen), usable once the energy bar is full.
- **SP (skill points):** a pool the whole squad shares; the basic adds 1, a light or heavy spends 1.
- **Energy:** each hero's own bar; moves fill it and the ultimate spends it.
- **Multiplier (x):** damage as a share of attack, so 1.5x with 150 attack is 225 before defense.
- **Status:** a timed effect on someone; it lasts a number of that unit's own turns.
- **Counter:** a hero's own points, filled by things that happen in the fight.

## Role and row

Slow build-up, then one enormous hit on one target. Front row.

## Real Genshin kit

Genshin calls the in-between move the **elemental skill** and the ultimate the **elemental burst**.

- **Normal attack, Favonius Bladework - Edel:** five sweeping sword swings.
- **Skill, Icetide Vortex:** a quick ice slash gives her a **Grimheart** mark (up to 2). Holding the move spends the marks in a wide slash that makes enemies weaker to ice and physical damage.
- **Burst, Glacial Illumination:** a **Lightfall Sword** floats beside her for 7 seconds. Each of her hits charges it, and then it bursts for very large physical damage.

## Our version

| Slot | Name | What it does | SP / energy | Damage |
|---|---|---|---|---|
| Basic | Favonius Bladework | One sweeping swing | +1 / +22 | 1.0x, 1 hit |
| Light | Icetide Vortex | Three spinning ice cuts on one enemy; defense -15% for 2 turns (`eula_grimheart`) | -1 / +29 | 1.2x, 3 hits |
| Heavy | Icewhirl Brand | One wide slash that sends ice blades through the whole enemy line | -1 / +29 | 1.3x on every enemy, 1 hit |
| Ultimate | Glacial Illumination | The sword of light appears, she dances four cuts, then it bursts | costs 108, +5 back | 3.1x, 5 hits (the last much bigger) |

`eula_grimheart` piles up with no limit (set `max_stacks = 99`). Later, with the counter rule: the ultimate only places the Lightfall Sword; every hit she lands in the next 2 turns adds 1 charge with no maximum, and the burst is 1.5x plus 0.4x for each charge. No passive, follow-up, support-place or special back-row move.

## First numbers

Health 900, attack 160, defense 52, speed 98, max energy 120. Element ice, class warrior (use the closest existing class), combat type physical, weapon class greatsword (use the name the data already has for two-handed swords). Set `pending_roster = true` (not in the run yet).

## Animation clips

She has her own model and clips in the installed game, but waits for the Genshin name list and the converter (the tool named in the Raiden Shogun row of the roster).

| Use | What it should look like |
|---|---|
| Basic | A graceful half-turn and one swing. |
| Light | Three spins like a waltz, ice mist off the blade. |
| Heavy | She plants a foot and sweeps; ice blades shoot out along the floor. |
| Ultimate | A glowing sword hangs at her shoulder, growing brighter with each of four dance cuts; she bows, it bursts. |

## What our rules can't do yet

| Missing | Simplest stand-in |
|---|---|
| Hero's own counter (the sword's charges) | One fixed ultimate of 5 hits. |
| "Takes more damage" of one kind (ice, physical) | Defense down. |
| A delayed hit that lands turns later | The burst lands inside the ultimate. |

## Not checked

- Genshin numbers are from memory, not looked up tonight.
- Whether her name is in the installed game's list.
