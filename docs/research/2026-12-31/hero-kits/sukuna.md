# Ryomen Sukuna (`sukuna`): kit plan

The King of Curses in Jujutsu Kaisen: he cuts enemies apart without touching them, then burns them.

## Words used here

- **Basic attack:** the free front-row move that earns a skill point.
- **Light / heavy:** the two stronger moves you pick instead of the basic; a light is quick with many hits, a heavy is usually one big hit.
- **Ultimate:** the hero's showpiece move (5 to 8 seconds on screen), usable once the energy bar is full.
- **SP (skill points):** a pool the whole squad shares; the basic adds 1, a light or heavy spends 1.
- **Energy:** each hero's own bar; moves fill it and the ultimate spends it.
- **Multiplier (x):** damage as a share of attack, so 1.5x with 150 attack is 225 before defense.
- **Status:** a timed effect on someone; it lasts a number of that unit's own turns.
- **Burn / bleed:** damage that ticks on the enemy's own turns.
- **Domain:** in the series, a special space where the owner's attack cannot miss.
- **Front row / back row:** front-row heroes take turns now; back-row heroes wait behind and can swap in.

## Role and row

Damage dealer who piles up cuts and burns. Front row.

## Real kit from the series

- **Dismantle:** an invisible slash.
- **Cleave:** a slash that adjusts itself to cut through whatever it touches.
- **Fuga (Divine Flame, "Open"):** a huge arrow of fire. In the story it is only usable after Dismantle and Cleave.
- **Malevolent Shrine:** his domain. A shrine appears and slashes never stop falling on everything in range.

## Our version

| Slot | Name | What it does | SP / energy | Damage |
|---|---|---|---|---|
| Basic | Dismantle | One invisible slash | +1 / +22 | 0.95x, 1 hit |
| Light | Cleave | A web of cuts on one enemy: defense -10% for 2 turns (`sukuna_cleave`) | -1 / +29 | 1.5x, 5 hits |
| Heavy | Divine Flame: Fuga | A fire arrow: burn of 0.2x a turn for 3 turns (`sukuna_flame`) | -1 / +29 | 1.6x, 1 hit |
| Ultimate | Malevolent Shrine | Slashes rain on every enemy, and keep cutting them: bleed of 0.15x a turn for 2 turns (`sukuna_shrine`) | costs 115, +5 back | 2.1x on every enemy, 10 hits |

All three statuses pile up with no limit (set `max_stacks = 99` in each). No passive, follow-up, support-place or special back-row move; in the back row he uses a normal move from the table.

## First numbers

Health 920, attack 158, defense 55, speed 104, max energy 120. Elements dark and fire, class saber, combat type magical, weapon class catalyst, tags king and magician. Set `pending_roster = true` (not in the run yet).

## Animation clips

**No usable clips.** The mod pack's few tag-team clips are in a squeezed format our tools cannot read. Borrow casting and pointing moves from the game's shared moves; most of the show is in the slash and fire effects.

| Use | What it should look like |
|---|---|
| Basic | A lazy flick of two fingers; one slash line. |
| Light | A touch with an open hand, then a grid of cut lines. |
| Heavy | Draws a fire arrow like a bow and lets go. |
| Ultimate | Hand sign, the shrine rises behind him, the screen fills with slashes. |

The model has **not been looked at**. The pack calls it "Sukuna (Gojo Vessel)", so check that it looks like the Sukuna the owner means before building.

## Needs a new rule

| Missing | Simplest stand-in that works today |
|---|---|
| Cleave adjusting to how tough the target is | Defense down. |
| Fuga only after cutting first | It can be used any time. |

## Sources

- [Sukuna's cursed technique, Sportskeeda](https://sportskeeda.com/anime/jujutsu-kaisen-ryomen-sukuna-s-cursed-technique-explained), [Fuga explained, OtakuKart](https://otakukart.com/jujutsu-kaisen-sukunas-divine-flames-fuga-explained/) and [Malevolent Shrine, The Mary Sue](https://www.themarysue.com/jujutsu-kaisen-sukunas-domain-expansion-explained/), seen as web search summaries.
- Model facts: `docs/pipeline/jjk-import.md`.
