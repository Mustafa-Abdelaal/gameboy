# Blade (`ren`): kit plan

A swordsman of the Stellaron Hunters who cannot die, and who pays for his strongest cuts with his own blood.

## Words used here

- **Basic attack:** the free front-row move that earns a skill point.
- **Light / heavy:** the two stronger moves you pick instead of the basic; a light is quick with many hits, a heavy is usually one big hit.
- **Ultimate:** the hero's showpiece move (5 to 8 seconds on screen), usable once the energy bar is full.
- **SP (skill points):** a pool the whole squad shares; the basic adds 1, a light or heavy spends 1.
- **Energy:** each hero's own bar; moves fill it and the ultimate spends it.
- **Multiplier (x):** damage as a share of attack, so 1.5x with 150 attack is 225 before defense.
- **Status:** a timed effect on someone, such as attack up; it lasts a number of that unit's own turns.
- **Splash:** a move that hits one chosen enemy hard and the other enemies more weakly.
- **Follow-up attack:** a free extra attack a hero makes by itself when something happens.
- **Front row / back row:** front-row heroes take turns now; back-row heroes wait behind and can swap in.
- **Clip:** one saved animation file, such as one sword swing.

## Role and row

Damage: a tough swordsman who hits one enemy hard and catches the rest with splash. Front row.

## Real Star Rail kit

Star Rail calls its one in-between move the **skill**. The **talent** is an always-on extra, and the **technique** is a trick used before a fight starts (our game has nothing like it, so it is left out).

- **Basic, Shard Sword:** one Wind hit, 100%.
- **Skill, Hellscape:** pays 30% of his max health to enter a stronger state for 3 turns (damage +40%, his basic becomes Forest of Swords). It does not end his turn.
  - **Forest of Swords:** pays 10% of max health. One enemy takes 40% of attack plus 100% of max health; the enemies beside it take 16% plus 40%. Earns no skill point.
- **Ultimate, Death Sentence:** sets his health to half. One enemy takes 40% of attack, plus 100% of max health, plus 100% of the health he has lost so far; the enemies beside it take less than half of that. The lost-health count stops at 90% of max health and starts again after the ultimate.
- **Talent, Shuhu's Gift:** he gains a charge when he is hit or pays health. At 5 charges he makes a follow-up attack on all enemies (44% of attack plus 110% of max health) and heals 25% of max health.
- **Technique, Karma Wind:** opens the fight by striking all enemies, at the cost of some health (left out).

## Our version

| Slot | Name | What it does | SP / energy | Damage |
|---|---|---|---|---|
| Basic | Shard Sword | One sword cut | +1 / +22 | 1.0x, 1 hit |
| Light | Karma Wind | A rush of quick cuts on one enemy | -1 / +29 | 1.4x, 4 hits |
| Heavy | Hellscape: Forest of Swords | He lets the curse loose: own attack +0.25 for 3 turns (`ren_hellscape`), and blades burst up under the enemies | -1 / +29 | 1.2x on one enemy plus 0.36x on the others, 1 hit |
| Ultimate | Death Sentence | A giant execution cut that splashes everyone, then he knits back together: heals 0.25 of his max health | costs 115, +5 back | 2.2x on one enemy plus 0.7x on the others, 1 hit |

`ren_hellscape` piles up with no limit (set `max_stacks = 99`). The light is named after his technique, because Star Rail gives him no light move.

**Follow-up (once the rule is built, not now):** Shuhu's Gift. Each time he is damaged he gains a charge; at 5 he fires a free cut on all enemies (first guess 0.9x), heals 0.2 of max health and starts counting again. It fires straight after the action that filled it, has no once-per-turn limit and can't trigger itself. No support buff (he is not a helper). In the back row he uses a normal move from the table.

## First numbers

Health 940, attack 140, defense 65, speed 98, max energy 120. Element wind, class berserker, combat type physical, weapon class sword, tag swordsman. Set `pending_roster = true` (not in the run yet).

## Animation clips

The clips are in `inbox/hsr_exports/ren/avatar_00/anim/`. Every name below starts with `Avatar_Ren_00_Ani_`. They were matched by name and length only; nobody has watched them yet.

| Move | Clip | Length |
|---|---|---|
| Basic | `Skill01_v1` | 2.7 s |
| Light | `MazeAttack01` | 3.7 s, likely to need trimming |
| Heavy | `Skill02` (the Hellscape power-up), then `Skill01_v2` (very likely Forest of Swords) | 2.7 s + 3.3 s, must be trimmed |
| Ultimate | `Skill03`, with `Skill03_Camera` (the camera movement made for it) | 8.0 s |
| Follow-up, later | `PassiveSkill`, with `PassiveSkill_Camera` | 3.9 s |

The usual Star Rail pattern holds, with one twist: there are two basics. `v1` is the normal one and `v2` should be the powered-up one.

The other battle clips in the folder:

- **Holding a move ready:** `Skill01_v1_Ready`, `Skill01_v1_Ready_Loop`, `Skill01_v2_Ready`, `Skill01_v2_Ready_Loop`, `Skill02_Ready`, `Skill03_Ready`.
- **Switching between ready poses:** `Skill01toSkill02`, `Skill02toSkill01`.
- **Standing, hit, stunned, defeated:** `StandBy`, `TeamStandBy`, `Hit_L`, `Hit_H`, `Hit_Stun`, `State_Stun`, `State_Stun_Loop`, `State_Stun_Recover`, `Die`, `Die_Loop`, `Revive`.
- **Not used:** `MazeSkill01` (the technique), `GridFight_CloudKnights` (for another game mode).

The folder also has many `Avatar_Ren_00_Adv_Ani_` clips (walking, running and idle poses outside battle), which we don't need. The body and weapon files are in `model/`: `Avatar_Ren_00_Model_Chara.fbx` and `Avatar_Ren_00_Model_Others.fbx`.

## What our rules can't do yet

| Missing | Simplest stand-in |
|---|---|
| Paying health for a move | No cost. Full version needs a "lose this share of health" effect on a move. |
| Damage from max health or from health lost | Damage from attack, with a bigger multiplier. Full version needs both as damage sources, plus a count of health lost. |
| Set his health to half | The ultimate only heals. Full version needs a "set health to this share" effect. |
| A stronger state for 3 turns that changes his basic (today a changed move lasts the rest of the battle) | Attack up on the heavy. Full version needs a timed changed state. |
| A move that doesn't end the turn | The heavy powers up and attacks at once. Full version needs that turn rule. |
| Blast (only the enemies beside the target) | Splash on all others. Full version needs neighbour targeting. |
| "Deals more damage" status (being built: queue rows C1a, C1b) | Attack up. Once built, Hellscape gives damage dealt +0.4 instead of attack +0.25. |
| Follow-up attacks and counting hits taken (queue row H56) | The ultimate's heal. Full version needs follow-ups plus a charge counter that rises when he is damaged. |

## Sources

- [StarRailRes](https://github.com/Mar-7th/StarRailRes), the game's own data copied to GitHub: `index_new/en/characters.json`, `character_skills.json` and `character_promotions.json`. Skill numbers are at level 10 (basic level 6). The file also holds a newer, buffed Blade whose damage comes from health only; this plan uses the older one, as the folder's rule says.

## Open points

- Which of `Skill01_v1` and `Skill01_v2` is the normal cut is my reading of the names. Watch both before wiring them.
- The heavy's two clips add up to 6 s, which is long for a heavy. Trim them, or play only `Skill01_v2` with a flash for the power-up.
- Another way to build Hellscape: his basic turns into Forest of Swords for the rest of the battle. It is closer to the look but lasts far longer than the real one. I picked the timed attack up.
