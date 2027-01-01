# Lancer (`lancer`): kit plan

Cu Chulainn, the blue spearman of Fate/stay night: very fast, loyal, unlucky. This kit follows him in Fate/Grand Order (FGO), the Fate mobile game. It replaces the earlier invented kit.

## Where these facts come from

- **Opened page:** his FGO deck, skills, Noble Phantasm, Japanese voice actor and the two other versions, from [Atlas Academy](https://api.atlasacademy.io/nice/NA/servant/300100?lore=true) (a public database of FGO's game data). [GamePress](https://grandorder.gamepress.gg/c/servants/cu-chulainn) agrees on the skills (its card deck differs; the Atlas game data is used here).
- **Opened in our project:** what battle rules exist today and what is planned.
- **From memory:** everything about Alter (Atlas returned an error for him twice), and how the FGO moves look on screen.
- **Our own choice:** every number, and how FGO's moves map onto our slots. Names marked * are made up.

## Words used here

- **Basic attack:** the free front-row move that earns a skill point.
- **Light / heavy:** the two stronger moves you pick instead of the basic; a light is quick with many hits, a heavy is usually one big hit.
- **Ultimate:** the hero's showpiece move (5 to 8 seconds on screen), usable once the energy bar is full.
- **SP (skill points):** a pool the whole squad shares; the basic adds 1, a light or heavy spends 1.
- **Energy:** each hero's own bar; moves fill it and the ultimate spends it.
- **Multiplier (x):** damage as a share of attack, so 1.5x with 150 attack is 225 before defense.
- **Status:** a timed effect on someone, such as attack up; it lasts a number of that unit's own turns.
- **Shield:** extra points that soak damage before health does.
- **Front row / back row:** front-row heroes take turns now; back-row heroes wait behind and can swap in.
- **Follow-up attack:** a free hit that fires by itself straight after the action that triggered it.
- **Noble Phantasm:** FGO's name for a hero's big special move.
- **Guts:** FGO's word for surviving a blow that should have killed you.
- **Evade:** FGO's word for dodging a hit completely.

## Role and row

Damage against one enemy, very fast, and hard to get rid of. Front row.

## Real Fate/Grand Order kit

- **Class and stars:** Lancer, 3 stars.
- **Card deck:** 2 Quick, 1 Arts, 2 Buster. (Each turn FGO deals attack cards in three colours: Quick is the fast kind, Arts charges the special move, Buster hits hardest.) His Quick and Arts cards hit twice, Buster once.
- **Skill 1, Battle Continuation:** Guts once, for 5 turns. A later upgrade ("Ath nGabla") also raises his attack, more the less health he has.
- **Skill 2, Protection from Arrows:** dodges 3 hits and raises defense for 3 turns.
- **Skill 3, Disengage:** removes his own bad effects and heals him.
- **Passives (always on):** Magic Resistance (resists bad effects), Divinity (a little extra damage).
- **Noble Phantasm, Gae Bolg:** heavy damage to one enemy, its defense down for 3 turns, and a fair chance to kill it outright. The upgraded version also cannot be dodged.

## Our version

| Slot | Name | What it does | SP / energy | Damage |
|---|---|---|---|---|
| Basic | Spear Thrust* | One quick straight thrust (his Quick card) | +1 / +22 | 1.0x, 1 hit |
| Light | Protection from Arrows | A spinning flurry of stabs, then a hop back. His own defense +0.4 for 3 turns (`lancer_arrow_ward`). **Also does FGO's Disengage:** removes all his bad effects and heals 0.1 of his max health | -1 / +29 | 1.3x, 5 hits |
| Heavy | Battle Continuation | One great lunge, then he digs in: a shield of 1.2x his attack (`lancer_battle_continuation`) and attack +0.2 (`lancer_ath_ngabla`), both 3 turns | -1 / +29 | 1.56x, 1 hit |
| Ultimate | Gae Bolg | The cursed red spear goes for the heart: defense -0.25 for 3 turns (`lancer_cursed_wound`) | costs 108, +5 back | 3.0x, 1 hit |

No passive (our hero data has no slot for one), no follow-up, no back-row or support move. All three FGO skills sit on the light and heavy moves, because we have no separate skill buttons.

Attack up, defense up and defense down **pile up each time with no limit** (set the stack limit very high). The shield does not pile up: using it again keeps the bigger one and restarts its timer.

Worked example with 155 attack, before defense: each light stab is about 40 (about 202 in all), the heavy is about 242 and adds a 186-point shield, Gae Bolg is 465.

Optional later, **our idea and not from FGO**, once follow-ups exist (queue row H56, battle rules for new kits): **Counterthrust***. After enemies have hit him twice, he strikes back at once with one 0.8x thrust. No once-per-turn limit.

## First numbers

Health 870, attack 155, defense 48, speed 108, max energy 120. Element wind, class lancer, combat type physical, weapon class shield_spear, tag servant. Set `pending_roster = true` (not in the run yet).

## Animation clips

A clip is one saved animation. **His Honkai: Star Rail model has no attack clips:** the game's file list shows 29 walking, talking and posing clips only, and no hit or defeat clips. All attacks need another source; see `../lancer-sources.md`.

| Move | What the animation should show |
|---|---|
| Basic | One spear thrust |
| Light | Several fast stabs, a spear spin, a hop back |
| Heavy | A running or leaping lunge |
| Ultimate | A low crouch, the dash, the heart-piercing thrust, the spear glowing red |
| Hit, defeat, idle | Standard set |

Voice: Japanese only, as for every Fate hero. Links are in `../lancer-sources.md`.

## Variants for later skins or heroes

- **Caster:** the same man with a staff and rune magic instead of the spear; mostly Arts cards, keeps Protection from Arrows and Disengage, and his big move is a burning wicker giant (Wicker Man) that hits all enemies.
- **Prototype Lancer:** an earlier design of him, in different armour; same deck and Gae Bolg, but his skills are a rune that strengthens critical hits (lucky extra-damage hits) and a bonus against wild beasts.
- **Alter (Berserker, from memory):** a dark, savage 5-star version with a spiked tail and armour; his big move hits all enemies.

## What our rules can't do yet

| Missing | Simplest stand-in |
|---|---|
| Surviving a killing blow (Guts) | A shield on the heavy. |
| Dodging a hit (Evade) | Defense up. |
| Instant death | Leave out; the ultimate is simply a very big hit. |
| Attack that rises as health falls | A flat attack up. |
| A hit that cannot be dodged | Nothing needed: our heroes never miss. |
