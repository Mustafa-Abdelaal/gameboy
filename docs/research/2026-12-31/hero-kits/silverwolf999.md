# Silver Wolf, second version (`silverwolf999`): kit plan

Silver Wolf LV.999 from Honkai: Star Rail: the teenage hacker again, now playing the fight as a maxed-out gamer. A separate hero from the first Silver Wolf.

This carries over section 17 of `docs/research/2026-12-31/star-rail-kit-specs.md` in the plan shape. The four moves are unchanged; the piling-up boosts are new.

## Words used here

- **Basic attack:** the free front-row move that earns a skill point.
- **Light / heavy:** the two stronger moves you pick instead of the basic; a light is quick with many hits, a heavy is usually one big hit.
- **Ultimate:** the hero's showpiece move (5 to 8 seconds on screen), usable once the energy bar is full.
- **SP (skill points):** a pool the whole squad shares; the basic adds 1, a light or heavy spends 1.
- **Energy:** each hero's own bar; moves fill it and the ultimate spends it.
- **Multiplier (x):** damage as a share of attack, so 1.5x with 150 attack is 225 before defense.
- **Status:** a timed effect on someone; it lasts a number of that unit's own turns.
- **Follow-up:** a free hit that fires by itself right after something else happens.
- **Front row / back row:** front-row heroes take turns now; back-row heroes wait behind and can swap in.

## Role and row

Gamer mode: many hits on every enemy, and hands skill points back to the squad. Front row.

## Real Star Rail kit

Star Rail calls its one in-between move the **skill** and its always-on extra the **talent**.

- **Basic, One Punch!:** one Imaginary hit, 100% of attack.
- **Skill, Trigger Happy:** 160% to all enemies, and gains points of a team resource called Punchline.
- **Ultimate, God Mode: ON!:** no damage by itself. Her turn comes at once, and she enters "Godmode Player" with a stronger basic and a zone.
- **Stronger basic, Bonus Stage: αWolf Instant:** 240% split over 100 hits bouncing between random enemies, then a final hit on all. After 3 uses the mode ends.
- **Zone:** when an ally spends a skill point, there is a chance of a "Top Loot Box": damage to all enemies plus one random extra (a giant sword, skill points back, or more Punchline).
- **Talent, I Carry, We Win:** a meter called "Hidden MMR" fills as she gains Punchline, raises her critical-hit chance and opens the ultimate.

## Our version

| Slot | Name | What it does | SP / energy | Damage |
|---|---|---|---|---|
| Basic | One Punch! | One punch | +1 / +22 | 1.0x, 1 hit |
| Light | Trigger Happy | Sprays the whole field | -1 / +29 | 1.2x on every enemy, 4 hits |
| Heavy | Big Flipping Sword | One giant pixel sword, hardest on the picked enemy | -1 / +29 | 0.7x on the picked enemy plus 0.5x on all, 1 hit |
| Ultimate | God Mode: ON! | A speed-run combo across everyone; the squad gets 2 SP; her speed +0.3 for 2 turns (`silverwolf999_godmode`) | costs 108, +5 back | 2.4x on every enemy, 6 hits |

`silverwolf999_godmode` piles up with no limit (set `max_stacks = 99`).

No passive, support-place or special back-row move; in the back row she uses a normal move from the table. Weapon and signature move: see the older spec file.

## First numbers

Health 860, attack 155, defense 48, speed 104, max energy 120. Element cosmic (Star Rail Imaginary), class foreigner, combat type magical, weapon class catalyst. Set `pending_roster = true` (not in the run yet).

## Animation clips

**Not exported yet.** The installed game has her model and clips; the export folder name is probably `silverwolf999` (check it is not the first Silver Wolf). The names below follow the usual Star Rail pattern and are a guess.

| Use | Likely clip | What it should look like |
|---|---|---|
| Basic | `Skill01` | A cartoonish single punch. |
| Light | `MazeAttack01` | Rapid fire in a sweep across all enemies. |
| Heavy | `Skill02` | A huge blocky sword flips down on the field. |
| Ultimate | `Skill03` | Game-screen overlay, then a combo too fast to follow. |

## Needs a new rule

| Missing | Simplest stand-in that works today |
|---|---|
| Hidden MMR: her own meter with no limit, raising critical-hit chance | Light also gives her attack +0.06 for 3 turns, piling with no limit (`silverwolf999_mmr`, `max_stacks = 99`). |
| Follow-up "Top Loot Box". Trigger: while God Mode is on, an ally's move spends a skill point; the box fires straight after that move | Leave it out. |
| A stronger basic for three uses (today a move change lasts the whole battle) | The ultimate is itself the combo. |
| Random hits and random effects | Fixed hits on every enemy; the ultimate always gives 2 SP. |
| Acting again at once | Speed +0.3. |

## Sources

- Move names and descriptions: the public data set <https://github.com/Mar-7th/StarRailRes> (`index_new/en/`, character 1506), read on 31 December.
- Our numbers: `docs/research/2026-12-31/star-rail-kit-specs.md`, section 17. Looks are from the move names only; no video was watched.
