# Untitled Roguelike RPG

A turn-based roguelike RPG. Characters act in an order set by their speed, and the roguelike mode is a series of fights on a node map with a shop between them. This file is the glossary only: what each game word means.

## Language

### Characters and where they stand

**Roster**:
Every character a player owns. It can grow very large.
_Avoid_: collection, party (as a word for the whole pool)

**Squad**:
The characters a player brings into a fight, spread over the front row, back row and support zone.
_Avoid_: party, team, deck

**Front row**:
The characters who fight right now and take turns. 4 places in a run, and a fight needs at least one hero there.
_Avoid_: frontline, active

**Back row**:
Characters waiting behind the front row, who can be swapped in. The computer plays them: they take their own turns with light or heavy, and fire their ultimate when their energy is full. 10 places in a run.
_Avoid_: bench, reserve

**Support zone**:
The place for characters who are in neither row. From there a character uses their support skill: a permanent buff for the squad, or a skill that charges and then fires. A supporter takes no turns, has no ultimate, is never hit and does not keep the squad alive. The support zone is set when the squad is chosen and does not change during a fight. 1 place in a run.
_Avoid_: support row, buffer slot

**Slot limits**:
The numbers of front row, back row and support slots. In a run every place is open from the start, and the **team limit** says how many of them may be filled.

**Role**:
Which of the three places a character is standing in (front row, back row, support zone). The front and back row use the same normal moves; only the support zone has a special move.
_Avoid_: class, type

### Fighting

**Move**:
Anything a character can do: a basic attack, light attack, heavy attack, ultimate, support skill or follow-up attack.
_Avoid_: skill (as a general word), ability, action

**Basic attack**:
The front-row move that earns skill points. It does not have to deal damage.

**Light attack / heavy attack**:
Two front-row moves that normally cost the same skill points, give the same energy, and have about the same total damage. A light attack splits that damage over many small hits, a heavy attack over a few big ones. These are guidelines, not rules: a character can have a very weak light attack or a heavy attack that costs more, if that fits who they are. The player chooses between basic, light and heavy each turn. Either can also heal, shield or mix damage with healing.

**Back-row turn**:
A back-row character's turn. It plays itself: the character uses its light or heavy move in turn and picks its own target. It gives the move's energy, never costs or earns skill points, and is followed by a longer wait than a front-row turn.
_Avoid_: assist

**Follow-up attack**:
An extra attack a front-row character makes by itself when it has enough follow-up points. It fires straight after the action that triggered it, before the next turn, and costs nothing. There is no limit on how many fire, but one can't trigger itself, also not through another character's follow-up.
_Avoid_: counter-attack, extra turn

**Follow-up points**:
What a follow-up attack collects from its triggers. They start again each fight, are kept between waves, and leftovers carry over.
_Avoid_: charge (that is a supporter's bar)

**Counter**:
A pile of points only one character has, with its own name (Navia's shrapnel). Things that happen in the fight fill it, in the front row and the back row, and some of that character's moves spend it. It has no upper limit, starts again each fight, is kept between waves, and goes back to its start value when the character is defeated. Supporters collect none.
_Avoid_: counter-attack (a counter is a number, not an attack), stacks (those belong to a status)

**Extra turn**:
The free turn a character gets for breaking a boss's big attack on its own turn.
_Avoid_: follow-up

**Swap**:
A front-row character uses their turn to trade places with one back-row character of the player's choice. It costs no skill points and has no limit. The newcomer starts a fresh full countdown from their own speed. A swap never leaves a front-row slot empty.
_Avoid_: tag, rotate

**Step in**:
When a front-row character is defeated, the player may bring in a living back-row character for free, at once. It is not a swap and uses no turn. The defeated character takes the back-row slot.

**Support skill**:
A character's support-zone move. It is either a **support buff** or a charging skill, never both. A character with no support skill cannot be placed in the support zone.

**Support buff**:
A permanent boost a supporter gives the whole squad (front and back row) for as long as they stand in the support zone: attack, defense or max HP, as a percentage of the base stat. It is not a status: it has no timer, is never cleared and cannot be removed. It adds up with statuses on the same base stat.
_Avoid_: aura, passive

**Charge**:
The bar of a charging support. It fills from things that happen in the fight (hits landed, Light or Heavy moves used, damage dealt, enemies defeated), only from the squad's own moves and never from a support skill. When it is full the skill fires by itself, and leftover charge carries over with no limit, so one big move can fire it several times. It starts at 0 each fight and survives from wave to wave.
_Avoid_: cooldown, meter

**Enemy wave**:
A group of enemies. The first five stand on the field; the rest queue behind them and step in when one is defeated. A wave is **cleared** when all of its enemies are defeated, and the next wave starts after a short pause. Waves grow in size as the run goes on.
_Avoid_: round, stage

**Speed**:
A character's number that decides how soon they act again. Fast characters act more often than slow ones.

**Hit count**:
How many separate hits one move deals. Total damage is split across the hits, and each hit rolls its own critical hit.

**Hit weights**:
The share of a move's damage that each of its hits carries. Equal by default; a move can give its last hit a bigger share to be a finisher.

**Move total**:
The sum of the damage dealt by every hit of one move, shown on screen as it grows. A hit can deal 0 damage, because the minimum damage per hit is 0.

**Damage dealt**:
The damage number shown on screen for one hit, after defense, shields, damage reductions and critical hits. It is not reduced for overkill (hitting an enemy with more damage than it has HP left). Effects that depend on damage dealt, such as healing a share of it, use this number.

**Scaling**:
Which stat an effect's strength grows from. Damage, heals, shields and damage over time grow from the user's attack unless the move says otherwise: the user's own max HP or defense, or, for heals and shields only, the target's max HP. What raises that stat raises the effect, so a defense buff makes damage that scales with defense bigger.

**Flat damage cut**:
A number an enemy subtracts from every hit it takes, after percentage defense. Many small hits pay it many times, a few big hits pay it few times, so it favors heavy attacks.

**Status**:
A timed effect on one character in a battle. A good one is a buff, a bad one a debuff. It lasts a number of the affected character's own turns, can stack up to a limit, and is removed when the character is defeated or the wave ends. The statuses are attack, defense and speed up or down, damage dealt and damage taken up or down (the holder hits harder, or gets hurt more, by a share), damage over time, heal over time, shield, taunt and stun. A **cleanse** is not a status but an effect that removes bad statuses. A **stun** makes the holder lose its turns. A hit that deals 0 damage applies no status.

**Element**: one of ten (fire, water, earth, wind, lightning, ice, light, dark, cosmic, arcane). A hero has one or two; a move may name its own.

**Weakness**: an element an enemy is weak to. Only a hit of such an element takes toughness off it.

**Toughness**: the shield layers some enemies carry (code name: shield layers). A hit on a weakness removes one. When the last goes the enemy is **broken**: its next turn is pushed back and it takes extra damage until that turn starts, then the toughness refills. (Different from the boss's telegraph break.)

**Class**: the Fate/Grand Order class of a hero or enemy (Saber, Archer, ...); who hits whom harder is the class table. Not a role or a weapon class.

**Combat type**: physical or magical. Each does more damage to the other.

**Tag**: a label on a hero (servant, magician, ...) for later team bonuses in a run. The battle ignores it.
_Avoid_: effect (an effect is one part of a move, see ADR 0002), aura

**Changed state**:
A hero's second set of moves, switched on by a transform for the rest of the battle (Shirou's Trace On).
A **locked** slot is one that has no move until then.

**Shield**:
A status that holds a pool of absorb points. Damage that gets past defense and the flat damage cut eats the shield before it touches HP. Two moves' shields stand side by side, the oldest eaten first; some also cut damage taken while up.

**Taunt**:
A status that forces the other side's single-target moves onto the taunting character. Moves that hit everyone ignore it.

**Damage over time**:
A status that hurts the character at the start of each of their own turns. It ignores defense and the flat damage cut, can kill, and a shield absorbs it.

**Skill point**:
A shared pool the whole squad draws on. Some moves earn points and others spend them.

**Energy**:
A bar each character fills by acting and being hit. A full bar unlocks their ultimate.

**Ultimate**:
A character's strongest move. It can be used at any time, except while the character is stunned, and it does not use up their turn. In the front row the player fires it by clicking the character's icon; in the back row it fires by itself. If something is still happening on screen, it waits in the action queue and fires when everything ahead of it has finished.

**Action queue**:
The one line that every action in a fight waits in: a move on someone's turn, an ultimate the player clicked, a back-row turn or a swap. Actions resolve one at a time, in order. Follow-up attacks don't wait in it: they fire straight after the action that triggered them.
_Avoid_: stack, interrupt

**Camera move**:
A short camera path played during a move (a whip-pan onto the target, a swing round the hero), made of a few camera keys; the shake and zoom effects still work on top of it.

**Camera key**:
One stop on a camera move: when it happens, where the camera stands and what it looks at (measured from a hero, the target or a group), how it is tilted and zoomed, and whether it gets there in a straight line or by circling.

**Give up**:
The way to leave a fight early, from the pause menu. It ends the run at once, and the result so far counts.

**Best result**:
The one saved record of the best endless run on this computer. More waves cleared wins; on a tie, more enemies defeated wins.

**Wave reward**:
The choice offered after each cleared wave in endless mode: three cards, and the player picks exactly one. One card is always a heal for the whole squad. The others are random squad upgrades, or, when a character is defeated, a card that revives one character. An upgrade is a permanent boost for the rest of the run, and picking it again stacks it. Skill points go back to their starting value between waves, energy is kept, and HP only recovers through the heal card.
_Avoid_: loot, drop, buff (a buff is a good status, a timed effect in battle, a later feature)

### Modes

**Endless mode**:
The simple first mode: choose your characters and fight enemy waves that keep coming. It is the first playable demo's game mode. It has no winning end: it stops when the whole squad is defeated, and the result is the number of waves cleared and the number of enemies defeated. The best result is saved on the computer.

**Run**:
The roguelike mode: a path over a node map, with fights and a shop where the player buys and upgrades characters. The player picks the starting squad (or presses Random).

**Node map**:
The branching map of a run, where each node is a fight, a reward or the boss, and the player picks the route.

**Shop**:
Where a run's characters are bought and upgraded between fights.

**Player level**:
How far the player has grown in this run, from 1 to 10. Every run starts at level 1. Each level raises the team limit by one.
_Avoid_: account level, character level (characters have ranks)

**XP**:
Points that fill the bar to the next player level. Bought with gold in the shop, and a little comes from every won fight.

**Team limit**:
How many heroes may stand on the board in total (front row, back row and support zone together). Set by the player level, plus the bonus team slots.

**Bonus team slot**:
One extra hero above the level's team limit, for the rest of the run. Sold in the item shop, two at most.

**Weapon class**:
The group a character and a weapon belong to: sword, gun, catalyst or shield and spear. A hero gets a weapon's normal effect only from a weapon of their own class.

**Weapon**:
An item a hero holds in a run. It gives flat stat bonuses to any holder, a normal effect to holders of its class, and (as the signature weapon of exactly one character) a signature move to that character.

**Signature move**:
The extra move a character gets from their own weapon, next to basic, light, heavy and ultimate. Costs skill points.

**Normal effect**:
A status a weapon puts on its holder for the whole fight (only for holders of the weapon's class). Its strength grows with the weapon's rank.

**Weapon bag**:
Where weapons you own but nobody holds wait (20 slots). Won fights drop weapons into it; three copies of the same weapon and rank merge into the next rank.

**Item shop**:
The shop that sells weapons (5 offers) and bonus team slots. It opens after some reward nodes.

### Project stages

**Phase**:
One step of the game's plan that ends in a playable game with a substantial addition over the last phase.

**Feature**:
One piece of a phase that adds something to the game.

**Demo**:
The first phase's playable game: menu, settings, quit, team select, front-row fights with enemy waves in endless mode.

**Animation slot**:
A moment that needs an animation: idle, basic, light, heavy, ultimate, signature, support, follow-up, hit, death, victory, block.

**Animation rule**:
One line of a character's animation map: in this slot, when all its conditions hold, play this clip. The first matching rule of a slot wins.

**Animation condition**:
A test on the situation inside a rule: how the attack travelled (delivery), how hard the hit was (hit tier), how big the attacker is, or which move it was.

**Impact**:
How hard one hit of a move lands, a number on the move. Used only for animation.

**Poise**:
How much impact a character or enemy shrugs off. Impact minus poise decides the hit tier.

**Hit tier**:
A band of hit weight (flinch, light, medium, heavy, launch), cut by the limits in `content/animation_map/hit_tiers.tres`.

