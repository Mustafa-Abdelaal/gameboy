# Yuji Itadori (`yuji`): kit plan

The hero of Jujutsu Kaisen: a brawler with freakish strength who hits with cursed energy (the series' name for its magic).

## Words used here

- **Basic attack:** the free front-row move that earns a skill point.
- **Light / heavy:** the two stronger moves you pick instead of the basic; a light is quick with many hits, a heavy is usually one big hit.
- **Ultimate:** the hero's showpiece move (5 to 8 seconds on screen), usable once the energy bar is full.
- **SP (skill points):** a pool the whole squad shares; the basic adds 1, a light or heavy spends 1.
- **Energy:** each hero's own bar; moves fill it and the ultimate spends it.
- **Multiplier (x):** damage as a share of attack, so 1.5x with 150 attack is 225 before defense.
- **Status:** a timed effect on someone, such as attack up; it lasts a number of that unit's own turns.
- **Front row / back row:** front-row heroes take turns now; back-row heroes wait behind and can swap in.

## Role and row

Sturdy close fighter who gets stronger each time he lands his ultimate. Front row.

## Real kit from the series

- **Divergent Fist:** the punch lands, and the cursed energy hits a moment later.
- **Black Flash:** a punch whose energy lands in the very same instant, with black sparks and far more power. He is known for landing several in a row.
- **Manji Kick:** a low spinning counter-kick.
- **Piercing Blood:** later in the story he fires a needle-thin beam of his own blood.

## Our version

| Slot | Name | What it does | SP / energy | Damage |
|---|---|---|---|---|
| Basic | Divergent Fist | A punch, then the delayed second blow | +1 / +22 | 0.95x, 2 hits (the first twice as big) |
| Light | Manji Kick Combo | A quick run of punches ending in the kick | -1 / +29 | 1.68x, 4 hits (the last biggest) |
| Heavy | Piercing Blood | A beam of blood through one enemy | -1 / +29 | 1.7x, 1 hit |
| Ultimate | Black Flash | A chain of black sparks, the last one huge; he enters "the zone": attack +15% for 3 turns (`yuji_zone`) | costs 108, +5 back | 2.6x, 5 hits (the last biggest) |

`yuji_zone` piles up with no limit (set `max_stacks = 99`), so a fast energy team can stack it high. No passive, follow-up, support-place or special back-row move; in the back row he uses a normal move from the table.

## First numbers

Health 1000, attack 145, defense 65, speed 103, max energy 120. Element dark, class berserker, combat type physical, weapon class sword (bare hands, as Jotaro), tag martial_artist. Set `pending_roster = true` (not in the run yet).

## Animation clips

**No usable clips.** The mod pack has a few tag-team clips in a squeezed format our tools cannot read. Punches and kicks can be borrowed from the game's shared moves; the beam needs a two-handed pose made by hand.

| Use | What it should look like |
|---|---|
| Basic | A heavy straight punch, with a second flash a beat later. |
| Light | Jab, jab, hook, spinning low kick. |
| Heavy | Palms pressed together, then a thin red beam. |
| Ultimate | Rush in; punch after punch with black lightning; the last one fills the screen. |

The model has **not been looked at**. The pack's version is from *Jujutsu Kaisen Modulo* (a later follow-up story), so he may not look like the school-uniform Yuji most people know. If the owner wants that one, another model is needed.

## Needs a new rule

| Missing | Simplest stand-in that works today |
|---|---|
| Black Flash happening by chance on any punch | It is the ultimate, so it always happens then. |
| A second blow that arrives after other actions | Two hits in one move. |

## Sources

- [Yuji Itadori's powers, Sportskeeda](https://sportskeeda.com/anime/all-7-yuji-itadori-s-current-powers-jujutsu-kaisen-explained) and [Blood Manipulation, Dexerto](https://www.dexerto.com/anime/jujutsu-kaisen-how-can-yuji-use-blood-manipulation-2543938/), seen as web search summaries.
- Manji Kick and the run of Black Flashes are from general knowledge of the series, not checked online.
- Model facts: `docs/pipeline/jjk-import.md`.
