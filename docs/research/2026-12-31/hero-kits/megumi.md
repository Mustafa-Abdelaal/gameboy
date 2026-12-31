# Megumi Fushiguro (`megumi`): kit plan

The quiet student from Jujutsu Kaisen who makes hand shadows and calls beasts out of them (the Ten Shadows Technique).

## Words used here

- **Basic attack:** the free front-row move that earns a skill point.
- **Light / heavy:** the two stronger moves you pick instead of the basic; a light is quick with many hits, a heavy is usually one big hit.
- **Ultimate:** the hero's showpiece move (5 to 8 seconds on screen), usable once the energy bar is full.
- **SP (skill points):** a pool the whole squad shares; the basic adds 1, a light or heavy spends 1.
- **Energy:** each hero's own bar; moves fill it and the ultimate spends it.
- **Multiplier (x):** damage as a share of attack, so 1.5x with 150 attack is 225 before defense.
- **Status:** a timed effect on someone; it lasts a number of that unit's own turns.
- **Summon:** a separate creature that fights beside the hero.

## Role and row

Summoner who hits the whole enemy line and slows it. Front row. He fits the owner's wish for heroes who call something to fight for them.

## Real kit from the series

- **Divine Dogs:** two wolves, later one bigger one (Divine Dog: Totality).
- **Nue:** a masked bird that dives and shocks with lightning.
- **Toad, Rabbit Escape, Max Elephant:** a tongue grab, a flood of rabbits to hide in, an elephant that drops and sprays water.
- **Domain Expansion, Chimera Shadow Garden:** the floor turns to liquid shadow and beasts rise from everywhere; first used against the finger-bearer curse under the bridge at the end of season 1.

## Our version

| Slot | Name | What it does | SP / energy | Damage |
|---|---|---|---|---|
| Basic | Divine Dog | The wolf leaps out of his shadow and bites | +1 / +22 | 0.95x, 1 hit |
| Light | Nue | The bird dives three times at one enemy; speed -0.1 for 2 turns (`megumi_shock`) | -1 / +29 | 1.2x, 3 hits |
| Heavy | Max Elephant | The elephant drops from above and floods the enemy line | -1 / +29 | 1.3x on every enemy, 1 hit |
| Ultimate | Chimera Shadow Garden | Shadow covers the floor and every beast attacks at once; defense -20% for 2 turns (`megumi_shadow_garden`) | costs 108, +5 back | 2.2x on every enemy, 4 hits |

`megumi_shock` and `megumi_shadow_garden` pile up with no limit (set `max_stacks = 99`). Later, when summons exist: the Divine Dog stays on the field with its own turns, and the basic sends it in. No passive, follow-up, support-place or special back-row move.

## First numbers

Health 870, attack 148, defense 50, speed 104, max energy 120. Element not checked (suggest the game's dark element; lightning for Nue's move), class summoner (use the closest existing class), combat type magic, weapon class none. Set `pending_roster = true` (not in the run yet).

## Animation clips

**No usable clips** (roster: "Model; a few tag-move clips we can't read yet"). Borrow casting poses from the shared moves; the beasts need their own models.

| Use | What it should look like |
|---|---|
| Basic | Two hands make the dog shadow, the wolf bursts from the floor. |
| Light | He crosses his hands like wings, the bird drops in three crackling dives. |
| Heavy | He looks up; the elephant lands on the enemies and water bursts out. |
| Ultimate | He puts his hands together, the floor goes black and wet, toads, dogs and the bird rise out of it and tear through the line. |

The model has **not been looked at**. It is not known whether the pack has any of the beasts; without them he cannot be built, so he sits after Toji.

## Needs a new rule

| Missing | Simplest stand-in that works today |
|---|---|
| Summon with its own turns | Each beast is only the picture of one move. |
| Lasting field (the shadow floor acting each turn) | Defense down for 2 turns. |

## Not checked

- Scenes are from memory, not looked up tonight.
- The model, and whether beast models exist anywhere in our downloads.
- Whether speed down is written as a share (0.1) in our data, as in Jing Yuan's plan.
