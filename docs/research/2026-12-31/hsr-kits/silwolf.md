# Silver Wolf (`silwolf`): kit plan

A teenage hacker from the Stellaron Hunters who treats fights like a video game.

## Words used here

- **Basic attack:** the free front-row move that earns a skill point.
- **Light / heavy:** the two stronger moves you pick instead of the basic; a light is quick with many hits, a heavy is usually one big hit.
- **Ultimate:** the hero's showpiece move (5 to 8 seconds on screen), usable once the energy bar is full.
- **SP (skill points):** a pool the whole squad shares; the basic adds 1, a light or heavy spends 1.
- **Energy:** each hero's own bar; moves fill it and the ultimate spends it.
- **Multiplier (x):** damage as a share of attack, so 1.5x with 150 attack is 225 before defense.
- **Status:** a timed effect on someone, such as attack up; it lasts a number of that unit's own turns.
- **Front row / back row:** front-row heroes take turns now; back-row heroes wait behind and can swap in.
- **Weakness and break:** hits of an enemy's weak element strip its shield layers, and at zero it is pushed back and takes more damage.

## Role and row

Debuffer (weakens enemies so the others hit harder). Damage-light, strong against one big enemy. Front row; fine to wait in the back row.

## Real Star Rail kit

Star Rail calls its one in-between move the **skill**. The **talent** is an always-on extra, and the **technique** is a trick used before a fight starts (our game has nothing like it, so it is left out).

- **Basic, System Warning:** one Quantum hit, 100% of attack.
- **Skill, Allow Changes?:** likely (85% base chance) gives one enemy a new weakness from the team's elements, lowers its resistance by 20% for 2 turns, and does 196%.
- **Ultimate, User Banned:** 380% on one enemy and lowers its defense by 45% for 3 turns. A later rework hits all enemies; we use the original.
- **Talent, Awaiting System Response:** her attacks have a 72% chance to plant a random "bug" for 3 turns: attack -10%, defense -8% or speed -6%.
- **Technique, Force Quit Program:** 80% to all enemies at the start of the fight, breaking shields whatever the weakness.

## Our version

| Slot | Name | What it does | SP / energy | Damage |
|---|---|---|---|---|
| Basic | System Warning | One shot of code at one enemy | +1 / +22 | 1.0x, 1 hit |
| Light | Awaiting System Response | A spray of bugs: the enemy's attack -0.10 for 3 turns (status `silwolf_bug_attack`) | -1 / +29 | 1.3x, 4 hits |
| Heavy | Allow Changes? | One rewrite that cracks its armour: defense -0.2 for 2 turns (`silwolf_hack`) | -1 / +29 | 1.3x, 1 hit |
| Ultimate | User Banned | The enemy gets banned: defense -0.3 for 3 turns (`silwolf_banned`) | costs 108, +5 back | 2.6x, 1 hit |

No passive, follow-up, back-row or support move: in the back row she acts with a normal move from the table. Each of the three statuses refreshes its own timer; the defense cuts from heavy and ultimate add together.

## First numbers

Health 870, attack 140, defense 50, speed 106, max energy 120. Element arcane (Star Rail Quantum), class caster, combat type magical, weapon class catalyst. Set `pending_roster = true` (not in the run yet).

## Animation clips

Files in `inbox/hsr_exports/silwolf/avatar_00/anim/`, all starting `Avatar_Silwolf_00_Ani_` (short names below). The slot choice follows Kafka's skin; the names are real, the fit was not watched.

| Use | Clip |
|---|---|
| Basic | `Skill01` |
| Light | `MazeAttack01` |
| Heavy | `Skill02`, then `Skill02_Success` |
| Ultimate | `Skill03_Ready`, `Skill03` (camera path: `Skill03_Camera`) |
| Entrance / ready | `Skill01_Ready`, `Skill01_Ready_Loop` |
| Idle | `StandBy` |
| Hit taken | `Hit_L`, `Hit_H` |
| Stunned | `State_Stun`, `State_Stun_Loop`, `State_Stun_Recover` |
| Defeat / revive / victory | `Die`, `Revive`, `TeamStandBy` |

Also there: `MazeSkill01`, `Skill01toSkill02`, `Skill02toSkill01`, `Skill02_Failed`, `Skill02_Ready_Loop`, `Hit_Stun`, `Die_Loop`, and many `Avatar_Silwolf_00_Adv_Ani_*` walking-around clips (phone, shrug, thumbs down) that could serve as extras. Models: `avatar_00/model/Avatar_Silwolf_00_Model_Chara.fbx` and `..._Model_Others.fbx`.

## What our rules can't do yet

| Missing | Simplest stand-in |
|---|---|
| Adding a new weakness | Defense down instead (heavy and ultimate). |
| A random pick between three bugs | Light always lowers attack. |
| A chance for a status to fail | It always lands. |
