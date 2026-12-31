# Senji Muramasa (`muramasa`): kit plan

From Fate/Grand Order: the legendary Japanese swordsmith, living in a young body that looks like Shirou. He forges swords as he fights.

**His model is still the blocker.** The one we have is loose flat pieces, and `docs/plans/hero-build-order.md` asks the owner whether to wait for a better one. This plan is ready for when there is one.

## Words used here

- **Basic attack:** the free front-row move that earns a skill point.
- **Light / heavy:** the two stronger moves you pick instead of the basic; a light is quick with many hits, a heavy is usually one big hit.
- **Ultimate:** the hero's showpiece move (5 to 8 seconds on screen), usable once the energy bar is full.
- **SP (skill points):** a pool the whole squad shares; the basic adds 1, a light or heavy spends 1.
- **Energy:** each hero's own bar; moves fill it and the ultimate spends it.
- **Multiplier (x):** damage as a share of attack, so 1.5x with 150 attack is 225 before defense.
- **Status:** a timed effect on someone; it lasts a number of that unit's own turns.
- **Buff:** a helpful status, such as attack up.
- **Noble Phantasm:** in Fate, a hero's legendary weapon or finishing move.
- **Front row / back row:** front-row heroes take turns now; back-row heroes wait behind and can swap in.

## Role and row

A sword attacker who grows stronger the longer he forges, and cuts through defense. Front row.

## Real kit from Fate/Grand Order

- **Tameshi-Mono (skill):** testing a blade; all his attack cards hit harder for a turn.
- **Karmic Eye (skill):** he sees what to cut: ignores invincibility and lands harder critical hits.
- **Flame (skill):** the forge fire; fills his ultimate gauge and keeps filling it as he attacks.
- **Tsumukari Muramasa (Noble Phantasm):** strips every enemy's attack buffs, then heavy damage to all that ignores defense buffs.

## Our version

| Slot | Name | What it does | SP / energy | Damage |
|---|---|---|---|---|
| Basic | Forged Edge | One clean cut with a plain blade | +1 / +22 | 1.0x, 1 hit |
| Light | Tameshi-Mono | Four cuts, each with a new blade that breaks; his attack +0.08 for 3 turns (`muramasa_tameshi`) | -1 / +29 | 1.3x, 4 hits |
| Heavy | Karmic Eye | One cut at the weak line: defense -0.2 for 2 turns (`muramasa_karmic`), and +10 extra energy to him for the forge fire | -1 / +29 | 1.8x, 1 hit |
| Ultimate | Tsumukari Muramasa | Cuts every enemy's defense by 0.2 for 2 turns first (same status), then one sweeping slash | costs 115, +5 back | 2.0x on every enemy, 1 hit |

`muramasa_tameshi` and `muramasa_karmic` pile up with no limit (set `max_stacks = 99` on both).

No passive, follow-up, support-place or special back-row move; in the back row he uses a normal move from the table.

## First numbers

Health 920, attack 158, defense 52, speed 101, max energy 120. Element fire, class saber, combat type physical, weapon class sword, tag servant. Set `pending_roster = true` (not in the run yet).

## Animation clips

**No usable clips.** The download has a model, one colour picture and three packed game files that no tool of ours is proven on. Borrow sword swings from Saber and Shirou.

| Use | What it should look like |
|---|---|
| Basic | A relaxed, craftsman's cut. |
| Light | A glowing blade pulled from the air, one swing, it shatters, the next one; four in a row. |
| Heavy | He stops, eyes narrow, one level cut and a thin bright line across the enemy. |
| Ultimate | Forge fire, swords standing all around him, one new blade drawn, a single slash, every other sword crumbles. |

Voice: Japanese only, so English subtitles must be correct translations. Two of his attack sounds are already used for Shirou, who has the same voice actor (`docs/assets/shirou.md`).

## Needs a new rule

| Missing | Simplest stand-in that works today |
|---|---|
| Stripping an enemy's buffs (today's "cleanse" only removes bad statuses) | Leave it out. |
| A hit that ignores defense | Defense down just before the ultimate's slash. |
| Critical-hit boosts | Attack up. |
| A status that gives energy each time he attacks | The heavy's extra energy. |

## Sources

- [Senji Muramasa, GamePress](https://grandorder.gamepress.gg/c/servants/senji-muramasa), read on 31 December, for skill and Noble Phantasm effects.
- The looks are from general knowledge of the character, not checked against video.
