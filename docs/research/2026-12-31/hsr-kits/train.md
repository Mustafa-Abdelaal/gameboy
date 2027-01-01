# Train Heartnet (`train`): kit plan

The gunman of the manga Black Cat, playing with the whole kit and all the animations of Star Rail's Boothill. He picks one enemy, calls a duel, and shoots until it breaks. Boothill himself is a skin (another look) of Train. Train's gun is Hades.

Move names are Boothill's, because the owner asked for his whole kit.

## Words used here

- **Basic attack:** the free front-row move that earns a skill point.
- **Light / heavy:** the two stronger moves you pick instead of the basic; a light is quick with many hits, a heavy is usually one big hit.
- **Ultimate:** the hero's showpiece move (5 to 8 seconds on screen), usable once the energy bar is full.
- **SP (skill points):** a pool the whole squad shares; the basic adds 1, a light or heavy spends 1.
- **Energy:** each hero's own bar; moves fill it and the ultimate spends it.
- **Multiplier (x):** damage as a share of attack, so 1.5x with 150 attack is 225 before defense.
- **Status:** a timed effect on someone, such as attack up; it lasts a number of that unit's own turns.
- **Stack:** one copy of a status that piles on top of the copies already there.
- **Taunt:** a status that makes enemies aim their one-target moves at the hero who has it.
- **Weakness:** an element (earth, wind and so on) that an enemy is soft against.
- **Shield layers:** an enemy's guard. Each hit of a weakness element removes one layer. Star Rail calls this **toughness**.
- **Broken:** an enemy with no layers left. Its next turn comes later and it takes more damage until that turn starts.
- **Front row / back row:** front-row heroes take turns now; back-row heroes wait behind and can swap in.
- **Clip:** one saved animation file, such as one gun shot.

## Role and row

Damage against one enemy, strongest when that enemy is broken. Front row.

## Real Star Rail kit

Star Rail calls its one in-between move the **skill**. The **talent** is an always-on extra, a **trace** is a small extra unlocked by levelling, and the **technique** is a trick used before a fight starts. Numbers are at level 10 (basic attacks at level 6).

- **Basic, Skullcrush Spurs:** one Physical hit on one enemy, 100% of attack.
- **Skill, Sizzlin' Tango:** does no damage. Boothill and one enemy enter the **Standoff** (a duel) for 2 of his turns. The enemy is forced to aim at him. The two hurt each other more: the enemy takes 30% more from him, and he takes 15% more from the enemy. His basic turns into a stronger one, and he cannot use the skill again meanwhile. It does not end his turn and gives no energy.
  - **Fanning the Hammer** (the stronger basic): one hit on the duel enemy, 220% of attack. Earns no skill point.
- **Winning the duel:** if the duel enemy dies or is broken, Boothill gets 1 **Pocket Trickshot** (a stack that counts duels won) and the duel ends.
- **Ultimate, Dust Devil's Sunset Rodeo:** gives one enemy a Physical weakness for 2 turns, deals 400% of attack to it and pushes its next turn back by 40%. It costs 115 energy.
- **Talent, Five Peas in a Pod:** each Pocket Trickshot makes Fanning the Hammer wear down toughness 50% faster. If the enemy is broken, the shot also deals **Break damage** (a separate kind of damage that only comes from breaking) at 70%, 120% or 170% for 1, 2 or 3 stacks. **He can hold 3 stacks at most**, and he keeps them into the next fight.
- **Traces:** while in the duel he takes 30% less damage from everyone else. Winning a duel gives 10 energy. His Break Effect (a stat that makes breaking hit harder) also raises his chance and strength of critical hits (lucky hits that do extra damage).
- **Technique:** his first skill in the next fight also gives the enemy a Physical weakness (left out; our game has no techniques).

So Boothill is built around breaking. Most of his damage comes from shooting an enemy that is already broken.

## Our version

| Slot | Name | What it does | SP / energy | Damage |
|---|---|---|---|---|
| Basic | Skullcrush Spurs | A spinning spur kick | +1 / +22 | 1.0x, 1 hit |
| Light | Fanning the Hammer | Five shots as fast as the gun goes, on one enemy | -1 / +29 | 1.56x, 5 hits |
| Heavy | Sizzlin' Tango | One shot that calls the duel: the enemy's defense -0.25 for 2 turns (`train_standoff`), Train taunts for 2 turns (`train_taunt`), and his own attack +0.15 for the rest of the fight (`train_trickshot`) | -1 / +29 | 1.56x, 1 hit |
| Ultimate | Dust Devil's Sunset Rodeo | One huge bullet that knocks the enemy back: its speed -0.3 for 2 turns (`train_dazed`) | costs 108, +5 back | 3.0x, 1 hit |

Why each move sits where it does:

- **Basic:** his free spur kick earns the skill point that pays for the duel.
- **Light:** five quick shots wear down five shield layers on a weak enemy, so this is the move that breaks it and then punishes it.
- **Heavy:** it is one deliberate shot that starts the duel, so it goes first and sets up the light.
- **Ultimate:** it is the big finisher, best saved for a broken enemy, and it delays that enemy's next go.

The play loop is: heavy to call the duel, light to fan the hammer, and ultimate while the enemy is broken.

**No stack limits** (owner's taste). `train_trickshot`, `train_standoff` and `train_dazed` all pile up (set `max_stacks = 99`). **This is a choice to check:** Boothill's own Pocket Trickshot stops at 3. To copy him, set `max_stacks = 3` on `train_trickshot`. The taunt does not pile up; using it again restarts its timer. Set `train_trickshot` to last 99 turns, so it covers the whole fight.

**Elements: earth and wind.** Earth stands for Star Rail's Physical. Only 1 of the 10 enemy files with shield layers is weak to earth, so an earth-only Train would almost never break anything. A hero may have two elements. Adding wind lets him wear down 7 of the 10. This needs no new rule.

Worked example with 158 attack, before defense, on an enemy with 2 shield layers that is weak to him. An enemy with layers takes 0.7x and a broken one takes 1.4x. Each light shot is about 49. The first two do about 35 each and break it. The other three do about 69 each. The light totals about 276. A later ultimate on the broken enemy does about 664.

**Back row:** he uses a normal move from the table. No support buff (he is not a helper).

## First numbers

All numbers in this plan are placeholders, to be changed after playing.

Health 860, attack 158, defense 48, speed 104, max energy 120. Elements earth and wind, class archer, combat type physical, weapon class gun. Set `pending_roster = true` (not in the run yet). These follow the older spec (`../star-rail-kit-specs.md`, section 7), apart from the second element.

## Animation clips

The clips are in `inbox/hsr_exports/boothill/avatar_00/anim/`. Every name below starts with `Avatar_Boothill_00_Ani_`. What they show is a guess from names and lengths; nobody had watched them when `../train-gun-clips.md` was written.

| Move | Clip | Length | What it should look like |
|---|---|---|---|
| Basic | `Skill01` | 2.0 s | A spinning spur kick |
| Light | `Skill11` | 2.0 s | Five fast shots, fanning the hammer |
| Heavy | `Skill02`, with `Skill02_Camera` (the camera movement made for it) | 2.6 s | One deliberate shot that calls the duel |
| Ultimate | `Skill03`, with `Skill03_Camera` | 7.7 s | One enormous bullet |

Swap light and heavy if the pictures show the fast volley looking heavier; the owner asked for the heavier-looking one to be the heavy.

The other battle clips in the folder:

- **Holding a move ready:** `Skill01_Ready`, `Skill01_Ready_Loop`, `Skill11_Ready`, `Skill11_Ready_Loop`, `Skill02_Ready_Loop`, `Skill03_Ready`.
- **Switching between ready poses:** `Skill01toSkill02`, `Skill02toSkill01`.
- **Standing, hit, stunned, defeated:** `StandBy`, `TeamStandBy`, `Hit_L`, `Hit_H`, `Hit_Stun`, `State_Stun`, `State_Stun_Loop`, `State_Stun_Recover`, `Die`, `Die_Loop`, `Revive`.
- **Spare:** `Skill11_Bonus` (probably an extra finishing shot, with `Skill11_Bonus_Start_Camera`), `MazeAttack01`, `MazeAttack01_RT01`, `MazeSkill01` (the technique).

Train's gun is in `inbox/train heartnet/weapon/`. The Boothill skin keeps Boothill's own body and revolver.

## Rules this kit needs

### Works with rules the game already has

- The five-hit light and the one-hit heavy and ultimate.
- Shield layers, breaking, and more damage on a broken enemy.
- Two elements on one hero.
- Defense down, attack up and speed down, each with a timer and piling up.
- Taunt on himself.

### Needs a rule we don't have

| Missing | Stand-in, playable today |
|---|---|
| A real duel: only the two can force and hurt each other | Train taunts, so every enemy's one-target moves come at him, and the target's defense is down for the whole squad. |
| "Takes more damage" status (planned: queue rows C1a, C1b) | Defense down on the duel enemy. |
| A hero's own counter, gained by winning a duel (rules plan: "Hero's own counter") | Every heavy adds an attack-up stack, won or not. |
| Something that happens when an enemy dies or breaks (part of the follow-up plan, queue row H56) | No 10 energy for winning, and the duel just runs out after 2 turns. |
| Extra shield wear and Break damage per stack | The five hits of the light wear layers; broken enemies take the normal 1.4x. |
| A changed basic for 2 turns (today a changed move lasts the rest of the battle) | Fanning the Hammer is simply the light. |
| A move that doesn't end the turn | The heavy shoots and ends the turn. |
| Adding a weakness to an enemy | His second element, wind. |
| Pushing an enemy's turn back by a set amount | Speed down on the ultimate. |
| Keeping stacks into the next fight | They start from zero each fight. |
| Less damage from enemies outside the duel | Nothing. |
| Critical hits raised by Break Effect (we have no such stat) | Nothing. |

The two that matter most for his feel are the counter and "something happens when an enemy breaks". Together they make Pocket Trickshot work as it should: win the duel, get a stack.

## Sources

- [StarRailRes](https://github.com/Mar-7th/StarRailRes), the game's own data copied to GitHub: `index_new/en/characters.json`, `character_skills.json`, `character_skill_trees.json` and `character_ranks.json`. Read on 31 December. All Star Rail numbers above come from here.
- [Beebom's Boothill build guide](https://beebom.com/honkai-star-rail-boothill-build-guide/amp/), a second check of the four moves and the 3-stack limit. It differs in two places: it says the ultimate delays by 45% (the game data says 40%), and that the duel enemy takes more from the rest of the party (the game data says only from Boothill). The game data is used.

## Open points

- Nobody has watched the clips in this plan. Check `Skill11` against `Skill02` in pictures before wiring them.
- The owner may want Boothill's limit of 3 Pocket Trickshots instead of no limit.
- Wind as the second element is my pick. Earth only is closer to "one element for Physical" but rarely breaks anything.
- Stacked slows: speed never goes below 1, so about four `train_dazed` stacks would leave an enemy almost never getting a turn. It takes four ultimates in a short time. Left uncapped.
- Not tried in the game: none of these numbers has been played.
