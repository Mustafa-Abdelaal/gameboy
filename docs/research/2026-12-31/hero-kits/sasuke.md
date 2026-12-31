# Sasuke Uchiha (`sasuke`): kit plan

Naruto's rival: a cold, gifted ninja who fights with a sword, lightning and black fire.

## Words used here

- **Basic attack:** the free front-row move that earns a skill point.
- **Light / heavy:** the two stronger moves you pick instead of the basic; a light is quick with many hits, a heavy is usually one big hit.
- **Ultimate:** the hero's showpiece move (5 to 8 seconds on screen), usable once the energy bar is full.
- **SP (skill points):** a pool the whole squad shares; the basic adds 1, a light or heavy spends 1.
- **Energy:** each hero's own bar; moves fill it and the ultimate spends it.
- **Multiplier (x):** damage as a share of attack, so 1.5x with 150 attack is 225 before defense.
- **Status:** a timed effect on someone; it lasts a number of that unit's own turns.
- **Burn:** damage at the start of the burning unit's turn.
- **Shield:** soaks damage before health.
- **Susanoo:** a giant spirit warrior made of energy that surrounds its user.
- **Front row / back row:** front-row heroes take turns now; back-row heroes wait behind and can swap in.

## Role and row

Damage against one enemy, with burns that keep piling up. Front row.

## Real kit from the series

- **Chidori:** a hand full of crackling lightning driven into the target.
- **Kusanagi:** his straight sword, which he can run Chidori through.
- **Amaterasu:** black flames that keep burning.
- **Kagutsuchi:** shaping those black flames into weapons.
- **Susanoo:** his purple spirit warrior, armed with a bow.
- **Indra's Arrow:** Susanoo's lightning arrow, his last and biggest attack against Naruto.

## Our version

| Slot | Name | What it does | SP / energy | Damage |
|---|---|---|---|---|
| Basic | Kusanagi Cut | One quick sword cut | +1 / +22 | 1.0x, 1 hit |
| Light | Kagutsuchi Blade | Sword flurry wrapped in black flame: burns for 0.2x a turn for 3 turns (`sasuke_amaterasu`) | -1 / +29 | 1.3x, 4 hits |
| Heavy | Chidori | He rushes in and drives the lightning through one enemy | -1 / +29 | 1.9x, 1 hit |
| Ultimate | Indra's Arrow | Susanoo rises, draws the bow and fires one arrow; he gets a shield of 15% of his health for 2 turns (`sasuke_susanoo`) | costs 115, +5 back | 2.8x on one enemy, 1 hit |

`sasuke_amaterasu` piles up with no limit (set `max_stacks = 99`), so repeated lights stack the fire. The other choice for the ultimate was an arrow that hits every enemy for less; I picked one target because in the series it is aimed at one opponent.

No passive, follow-up, support-place or special back-row move; in the back row he uses a normal move from the table.

## First numbers

Health 830, attack 162, defense 45, speed 115, max energy 120. Elements lightning and fire, class avenger, combat type physical, weapon class sword, tag ninja. Set `pending_roster = true` (not in the run yet).

## Animation clips

**Not ready.** The downloaded Storm pack has no body model for him. Its two Sasuke folders are "The Last" and "Boruto" (grown-up looks), and the roster notes only punch-chain clips and settings in them. A free mod pack with a body was found online and is not downloaded; which look it is has not been checked.

| Use | What it should look like |
|---|---|
| Basic | A dash and one straight sword cut. |
| Light | Four fast cuts, black fire trailing from the blade and staying on the enemy. |
| Heavy | Crouch, lightning in the left hand, a sprint, one stab through. |
| Ultimate | Purple Susanoo builds around him, the bow is drawn, a white-hot arrow, one huge burst. |

Heavy and ultimate have no clips in the pack, so they are borrowed from other heroes or taken from the body mod if it brings them. Susanoo needs its own model; Madara's work on Susanoo is the place to start.

## Needs a new rule

| Missing | Simplest stand-in that works today |
|---|---|
| Sharingan: seeing attacks coming and dodging them | His high speed stands in for it. |
| Extra damage against a burning enemy | Leave it out; the heavy is simply strong. |
| Swapping places with an ally or an object (Amenotejikara) | Leave it out. |

## Sources

- [Chidori ranked, CBR](https://www.cbr.com/naruto-sasuke-chidori-ranked/), [why Sasuke carries a sword, Sportskeeda](https://www.sportskeeda.com/anime/naruto-why-sasuke-carry-sword-explained) and [Sasuke's powers, Looper](https://looper.com/1009943/every-power-sasuke-has-on-naruto-explained), seen as web search summaries.
- Indra's Arrow and the move descriptions are from general knowledge of the series, not checked against video. The Storm games' own move list for him was not found.
- Pack facts: `docs/roster.md` and `inbox/Side Combo Pack #02 by littledamien/`.
