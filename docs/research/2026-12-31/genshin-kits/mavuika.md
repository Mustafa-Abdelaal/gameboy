# Mavuika (`mavuika`): kit plan, damage with a small team boost

The fire goddess (Archon) of Natlan in Genshin Impact, a greatsword fighter who rides a flaming motorbike.

## Words used here

- **Basic attack:** the free move that earns a skill point. **Light / heavy:** the two paid moves; light is many quick hits, heavy the big blow.
- **Ultimate:** the showpiece move, usable when the energy bar is full.
- **Skill points (SP):** a pool the squad shares. **Energy:** each hero's own bar.
- **Multiplier (x):** damage as a share of attack. **Status:** a timed effect, such as attack up.

## Real Genshin kit

Genshin calls its in-between move the **elemental skill** and its ultimate the **elemental burst**. A **passive** is an always-on extra.

- **Normal attack, Flames Weave Life:** up to 4 greatsword strikes.
- **Skill, The Named Moment:** tap for a Ring of Searing Radiance that follows and burns enemies; hold to ride the Flamestrider (her motorbike), with its own attacks.
- **Burst, Hour of Burning Skies:** uses Fighting Spirit, a bar her team fills, in place of energy. She rides into the air, strikes down with Sunfell Slice, and stays powered up (Crucible of Death and Life).
- **Passives:** Gift of Flaming Flowers (attack +30% after a teammate's Natlan power burst); Kiongozi (after her burst the active fighter deals up to 40% more).

## Looks in Genshin

From memory, not checked against film. Watch a burst video before animating.

- **Flames Weave Life:** wide, heavy swings of a greatsword with orange fire trails. Long red hair that glows like flame at the ends; black, white and red riding outfit.
- **Flamestrider:** she sits low on a black and red bike wreathed in fire, drifting past the enemy and slashing as she goes.
- **The Named Moment (ring):** a bright orange ring hovers behind her back and throws flame at enemies.
- **Hour of Burning Skies:** bike and rider shoot high against a blazing sky, then she falls with a huge fire blade; a white-orange blast on landing.

## Our version

| Slot | Name | What it does | SP / energy | Damage |
|---|---|---|---|---|
| Basic | Flames Weave Life | Greatsword combo on one enemy | +1 / +22 | 1.0x, 4 hits (1, 1, 1, 2) |
| Light | Flamestrider | Rides in and slashes past one enemy several times | -1 / +29 | 1.5x, 5 hits |
| Heavy | The Named Moment | Bike slam on one enemy, then the Ring keeps burning it (`mavuika_ring`, 0.3x per turn, 2 turns) | -1 / +29 | 1.6x, 1 hit |
| Ultimate | Hour of Burning Skies | Sunfell Slice on every enemy; then all allies attack +0.2 for 2 turns (`mavuika_kiongozi`), herself another +0.3 (`mavuika_crucible`) | costs 120, +5 back | 2.0x each, 1 hit |

No support buff. No follow-up (a free hit that fires by itself after an action).

## First numbers

Health 920, attack 160, defense 55, speed 101, max energy 130. Element fire, class rider, combat type physical, weapon class sword. Set `pending_roster = true` (not in the run yet).

## Animation clips

To be matched at import. No Mavuika model, bike or clip is exported yet (`docs/roster.md`).

## What our rules can't do yet

| Missing | Simplest stand-in | Full version needs |
|---|---|---|
| Fighting Spirit, a bar filled by the whole team | Normal energy bar, a bit larger than usual. | A hero's own counter that allies' hits fill. |
| Damage that grows with the Spirit spent | Fixed damage. | The same counter, read by the ultimate. |
| "Deals more damage" status (queue rows C1a, C1b) | Attack up. | Damage-dealt status once built. |
| A ring that follows her and hits others | Damage over time on the enemy she hit. | A timed effect on her that fires each turn. |
| Riding the bike as a lasting state | She rides only during the light, heavy and ultimate. | A second move set that ends after some turns. |

## Open points

- The bike is a second model to find and bring in. Without it, the light and heavy need a sword stand-in that will not match her.
- Class rider (for the bike) is my pick.
- Her looks above need checking against footage.
