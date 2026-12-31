# Endou Mamoru (`endou`): kit plan

The goalkeeper and captain from Inazuma Eleven, a football anime and game series (Mark Evans in English). He stops shots with a giant hand made of energy.

## Words used here

- **Basic attack:** the free front-row move that earns a skill point.
- **Light / heavy:** the two stronger moves you pick instead of the basic; a light is quick with many hits, a heavy is usually one big thing.
- **Ultimate:** the hero's showpiece move (5 to 8 seconds on screen), usable once the energy bar is full.
- **SP (skill points):** a pool the whole squad shares; the basic adds 1, a light or heavy spends 1.
- **Energy:** each hero's own bar; moves fill it and the ultimate spends it.
- **Multiplier (x):** damage as a share of attack, so 1.5x with 150 attack is 225 before defense.
- **Status:** a timed effect on someone; it lasts a number of that unit's own turns.
- **Shield:** soaks damage before health. **Taunt:** enemies' one-target attacks must aim at the hero who has it.
- **Front row / back row:** front-row heroes take turns now; back-row heroes wait behind and can swap in.
- **Hissatsu:** the series' word for a named special move.
- **Clip:** one named animation.

## Role and row

The squad's goalkeeper: he draws the enemy's attacks to himself and shields everyone else. Front row.

## Real kit from the series

- **Nekketsu Punch** (hot-blooded punch): one fist catches fire and he punches the ball away. Orange-red.
- **Bakuretsu Punch** (bursting punch): a fast run of punches with both hands, wrapped in flame-like energy, ended by one big punch that knocks the ball into the air.
- **God Hand:** he gathers energy in his right hand and raises it. A huge glowing golden-yellow hand appears, joined to his own by bolts of energy, and he thrusts it forward to catch the shot.
- **Majin The Hand:** he puts his hand over his heart while yellow light gathers. A giant golden-yellow spirit (a "majin", a demon god) rises behind him, copies his movements and catches the ball with its hand.
- **Seigi no Tekken** (Fist of Justice): a giant golden fist that spins as he punches it out at the ball.
- **Megaton Head:** a giant golden fist that he drives with his head. He uses it when he may not use his hands, and it can score as well as save.

## Our version

| Slot | Name | What it does | SP / energy | Damage |
|---|---|---|---|---|
| Basic | Nekketsu Punch | One burning punch | +1 / +22 | 0.9x, 1 hit |
| Light | Bakuretsu Punch | A flurry of punches on one enemy; his own defense +10% for 2 turns (`endou_guts`) | -1 / +29 | 1.25x, 6 hits (the last three times as big) |
| Heavy | God Hand | For 2 turns enemies must aim at him (`endou_taunt`) and he has a shield of 25% of his max health that also cuts damage taken by 20% (`endou_god_hand`) | -1 / +29 | none |
| Ultimate | Majin The Hand | The whole squad gets a shield of 15% of each hero's max health (`endou_majin`) and attack +15% (`endou_captain`), both for 3 turns | costs 115, +5 back | none |

`endou_guts` and `endou_captain` pile up with no limit (set `max_stacks = 99`). Shields and taunt don't pile.

The heavy and ultimate deal no damage, as Mash's do. What sets him apart from her: the taunt on the heavy pulls attacks onto him, and his ultimate also makes the squad hit harder, because a great save fires up his team. The other choice was Fist of Justice as a damaging heavy. I picked God Hand because it is the move everyone knows him for.

No passive, follow-up, support-place or special back-row move; in the back row he uses a normal move from the table. For the run (the roguelike mode), Seigi no Tekken would make a good signature move (the extra move his own weapon gives).

## First numbers

Health 1200, attack 110, defense 90, speed 96, max energy 120. Elements earth and light, class shielder, combat type physical, weapon class shield and spear (his keeper's hands are the shield), tag "footballer" (new: one line in `content/balance/balance.tres`). Set `pending_roster = true` (not in the run yet).

## Clips to borrow

**He has no clips of his own.** The roster says `mark.fbx` is a body with 28 bones and no moves. I did not open it. With so few bones he may not be able to bend single fingers. It needs a bone map (a table matching its bone names to ours) before borrowed clips fit. Nobody watched any of these clips for this plan; they are picked by name and by what the roster says.

| Use | Borrow from | Still to make |
|---|---|---|
| Idle, hit, defeat | Mydei's shared clips, as Kenshiro and Jotaro do | A keeper's ready stance (knees bent, gloves open) would be nice |
| Basic | `Stock_Hook_Punch` or the straight punch `Shared_ual1_Punch_Cross` (both on Jotaro); Mydei's one-punch `Ani_Skill01` | Flame on the fist |
| Light | Naruto (The Last)'s own `Light` combo, or Mydei's `Shared_mydei_light` | A hand-made two-fisted flurry if the combo has kicks in it (a keeper should only punch here) |
| Heavy | `Stock_Standing_Block_Start` as a start | The raise and thrust of the right hand, and **the giant glowing hand** |
| Ultimate | `Stock_Sword_And_Shield_Casting` or `Stock_Magic_Spell_Casting` as a start | Hand on heart, twist, one-handed catch, and **the Majin** |

The roster says `ev60_01020out.fbx` in his folder is the Majin spirit, with no bones, so it can rise and move only as one solid figure. `Majin.blend` has not been opened; it may hold a better one. The giant hand has to be built as an effect unless it is found in those files. **The football** is not needed for any of the four moves above, since he only punches and guards.

## Needs a new rule

| Missing | Simplest stand-in that works today | What the full version would need |
|---|---|---|
| Catching a shot: stopping one attack completely | A shield with a damage cut | A status that cancels the next hit |
| Taking hits that were aimed at all allies | A taunt (one-target attacks only) plus the squad shield on the ultimate | A rule that moves an ally's damage onto him |

## Sources

- Opened: [MyAnimeList feature on Inazuma Eleven characters](https://myanimelist.net/featured/240/A_Look_at_the_Characters_of_Inazuma_Eleven) (God Hand, Nekketsu Punch, Majin The Hand) and [10 Endou techniques, Mogimogy](https://en.mogimogy.com/2022/10/10-most-interesting-endou-mamoru.html) (God Hand, Majin The Hand, Seigi no Tekken, Megaton Head).
- Seen only as web search summaries: the Inazuma Eleven wiki pages [God Hand](https://inazuma-eleven.fandom.com/wiki/God_Hand), [Bakuretsu Punch](https://inazuma-eleven.fandom.com/wiki/Bakuretsu_Punch) and [Megaton Head](https://inazuma-eleven.fandom.com/wiki/Megaton_Head).
- The site of those wiki pages refused the fetch. No anime or game footage was watched.
- The elements (the games call his type "Mountain") are from general knowledge of the series, not checked.

## Open points

- **Check the looks against the anime** before anyone animates: hand used, colours, the Majin's shape.
- **Heavy:** God Hand with no damage (my pick), or Fist of Justice as a damaging punch that also shields him?
- **Team-up with Gouenji (idea only):** *Inazuma 1gou*, where the keeper and the striker pool their power into one shot. It needs a rule for a two-hero move, which the game does not have. *Inazuma Break* is a three-player version with Kidou, who is not a hero here.
- Whether the game may show a football at all when he blocks an enemy attack (a nice touch, not needed).
