# Anastasya (`anastasya`): kit plan

**Support** (makes allies stronger, and can fight with a spear). She is the Tsaritsa, ruler of Snezhnaya and goddess of ice, playable in Genshin under her own name since version 7.3 (16 December 2026). Your spelling is the game's.

## Words used here

- **Basic attack:** the free front-row move that earns a skill point.
- **Light / heavy:** the two stronger moves you pick instead of the basic; a light is quick with many hits, a heavy is usually one big hit.
- **Ultimate:** the hero's showpiece move (5 to 8 seconds on screen), usable once the energy bar is full.
- **SP (skill points):** a pool the whole squad shares; the basic adds 1, a light or heavy spends 1.
- **Energy:** each hero's own bar; moves fill it and the ultimate spends it.
- **Multiplier (x):** damage as a share of attack, so 1.5x with 150 attack is 225 before defense.
- **Status:** a timed effect on someone; it lasts a number of that unit's own turns.
- **Damage over time:** a status that hurts its holder at the start of each of their turns.
- **Support buff:** a small permanent boost a hero gives the squad from the separate support place, where they never take turns.

## Role and row

Support. Front row, back row or the support place. **Question for you:** the real game lets her be either a helper or a lone fighter. I picked helper; say so if you want the fighter.

## Real Genshin kit

The **elemental skill** is the in-between move, the **elemental burst** the ultimate, a **passive** an always-on extra. From guide pages for the released version; not checked in the game.

- **Normal attack, The Dawn Beyond the Everwinter:** up to five bow shots; a held aimed shot is ice.
- **Skill, Polestar's Divine Judgment:** tapped, **Blessing of Love**: she throws the Palestar Crown, which follows the team and strikes with ice. Held, **Blessing of Honor**: she fights with the Blessed Spear.
- **Burst, To the New World** (under Love): ice over an area; the team's special ice reactions hit harder.
- **Burst, The Evernight Yields to Dawn** (under Honor): ice over an area; she **Seals** (locks away) her teammates and fights alone, stronger.
- **Passives:** The Radiant Reign of Night (team lucky hits hurt more); Stellar Jubilee: Immaculate Return (changes two elemental reactions into stronger ones).

## Our version

| Slot | Name | What it does | SP / energy | Damage |
|---|---|---|---|---|
| Basic | The Dawn Beyond the Everwinter | One ice arrow | +1 / +22 | 0.9x, 1 hit |
| Light | Palestar Crown | The crown strikes one enemy several times and stays (`anastasya_crown`: 0.2x damage each of its turns, 3 turns) | -1 / +29 | 1.2x, 4 hits |
| Heavy | Blessed Spear | Spear strikes; all allies attack +0.15 for 2 turns (`anastasya_honor`, stacks with no limit) | -1 / +29 | 1.3x, 3 hits, last biggest |
| Ultimate | To the New World | Ice over all enemies; all allies attack +0.35 for 2 turns (`anastasya_newworld`) | costs 110, +5 back | 1.2x, 1 hit |

**Support only:** support buff "Royal Court" (name made up), squad attack +0.10, permanent. No follow-up.

## What it looks like in Genshin

Guide pages say only that under Honor her crown grows much bigger and her skirt flows in the wind. Sellers' costume descriptions give a white, ice-blue and deep blue layered gown with fur trim and long ribbons. The rest is guessed from her being ice: **watch a video of her before animating.**

- **Basic:** a calm, upright bow shot, a pale blue trail.
- **Light:** she sends a crown of ice floating out; it drops shards on the enemy.
- **Heavy:** crown enlarged, skirt billowing, a spear in her hand; the last strike flies like an arrow.
- **Ultimate:** a wide burst of white-blue ice and light.

## First numbers

Health 920, attack 135, defense 58, speed 100, max energy 120. Element ice, class archer, combat type magical, weapon class gun (our nearest to a bow). Set `pending_roster = true`.

## Animation clips

Her own clips (bow and spear), once the Genshin converter works. Check the installed game is new enough to hold her.

## What our rules can't do yet

| Missing | Simplest stand-in | Full version would need |
|---|---|---|
| Two stances, each with its own ultimate | Light is Love, heavy is Honor, one ultimate. | A second set of moves you can switch back and forth. |
| Sealing allies to fight alone | Left out. | A status that stops an ally from acting and gives her a bonus. |
| A crown that follows and strikes (queue row H56) | Damage over time on one enemy. | A summon, or a follow-up after allies' attacks that can't set itself off. |
| Elemental reactions, lucky-hit buffs (queue row C2a) | Attack up. | Reaction rules; a critical-damage status. |
