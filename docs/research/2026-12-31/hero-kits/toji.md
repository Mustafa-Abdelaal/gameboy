# Toji Fushiguro (`toji`): kit plan

The assassin from Jujutsu Kaisen with no magic at all, only a perfect body and a collection of cursed weapons.

## Words used here

- **Basic attack:** the free front-row move that earns a skill point.
- **Light / heavy:** the two stronger moves you pick instead of the basic; a light is quick with many hits, a heavy is usually one big hit.
- **Ultimate:** the hero's showpiece move (5 to 8 seconds on screen), usable once the energy bar is full.
- **SP (skill points):** a pool the whole squad shares; the basic adds 1, a light or heavy spends 1.
- **Energy:** each hero's own bar; moves fill it and the ultimate spends it.
- **Multiplier (x):** damage as a share of attack, so 1.5x with 150 attack is 225 before defense.
- **Status:** a timed effect on someone; it lasts a number of that unit's own turns.
- **Buff:** a helpful status, such as attack up.
- **Front row / back row:** front-row heroes take turns now; back-row heroes wait behind and can swap in.

## Role and row

Fast, fragile killer of one big target. Front row.

## Real kit from the series

- **Inverted Spear of Heaven:** a short blade that cancels any magic it touches.
- **Chain of a Thousand Miles:** a chain tied to the spear so he can swing and throw it.
- **Playful Cloud:** a three-section staff whose force is only the wielder's own strength.
- **Split Soul Katana:** a sword that cuts the soul, ignoring how tough the body is.

## Our version

| Slot | Name | What it does | SP / energy | Damage |
|---|---|---|---|---|
| Basic | Inverted Spear of Heaven | One quick stab | +1 / +22 | 0.95x, 1 hit |
| Light | Chain of a Thousand Miles | He whirls the spear on its chain through every enemy | -1 / +29 | 1.0x on every enemy, 4 hits |
| Heavy | Playful Cloud | One full-strength swing of the staff | -1 / +29 | 1.8x, 1 hit |
| Ultimate | Split Soul Katana | A blur of cuts that leaves the soul open: defense -25% for 2 turns (`toji_soul_cut`) | costs 108, +5 back | 2.8x, 3 hits (the last much bigger) |

`toji_soul_cut` piles up with no limit (set `max_stacks = 99`). The defense cut lands after the damage, so it helps the hits that follow. No passive, follow-up, support-place or special back-row move; in the back row he uses a normal move from the table.

## First numbers

Health 850, attack 155, defense 45, speed 118, max energy 120. Element wind (he has no magic; wind stands for speed), class assassin, combat type physical, weapon class sword, tag martial_artist. Set `pending_roster = true` (not in the run yet).

## Animation clips

**No usable clips.** The mod pack's few tag-team clips are in a squeezed format our tools cannot read. Borrow sword and spear swings from the game's shared moves.

| Use | What it should look like |
|---|---|
| Basic | A dash and one stab. |
| Light | The spear swung in wide circles on the chain. |
| Heavy | Both hands on the staff, one huge downward swing. |
| Ultimate | He vanishes, crosses the field in cuts, sheathes the sword. |

The model has **not been looked at** (the pack's "Shibuya" version, after the story arc). It is not known whether the pack includes his weapons; if not, three weapon models are needed. That is why he is listed last.

## Needs a new rule

| Missing | Simplest stand-in that works today |
|---|---|
| Stripping an enemy's buffs (what the spear does). Today's "cleanse" only removes bad statuses | Leave the stab plain. |
| A hit that ignores defense | Defense down on the ultimate. |

## Sources

- [Toji's weapons, Fiction Horizon](https://fictionhorizon.com/jujutsu-kaisen-all-weapons-toji-fusihiguro-used-ranked/) and [Inverted Spear of Heaven, Sportskeeda](https://sportskeeda.com/anime/jujutsu-kaisen-what-inverted-spear-heaven-the-weapon-killed-gojo-satoru-explained), seen as web search summaries.
- Model facts: `docs/pipeline/jjk-import.md`.
