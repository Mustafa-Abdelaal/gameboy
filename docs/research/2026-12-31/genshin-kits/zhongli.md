# Zhongli (`zhongli`): kit plan

**Shielder.** A calm, very old gentleman who is really the god of stone: he wraps the team in jade and drops a meteor.

## Words used here

- **Basic attack:** the free front-row move that earns a skill point.
- **Light / heavy:** the two stronger moves you pick instead of the basic; a light is quick with many hits, a heavy is usually one big hit.
- **Ultimate:** the hero's showpiece move (5 to 8 seconds on screen), usable once the energy bar is full.
- **SP (skill points):** a pool the whole squad shares; the basic adds 1, a light or heavy spends 1.
- **Energy:** each hero's own bar; moves fill it and the ultimate spends it.
- **Multiplier (x):** damage as a share of attack, so 1.5x with 150 attack is 225 before defense.
- **Status:** a timed effect on someone; it lasts a number of that unit's own turns.
- **Shield:** extra points that soak damage before health does.
- **Stun:** a status that makes its holder lose turns; a stunned hero can't fire an ultimate either.
- **Support buff:** a small permanent boost a hero gives the squad from the separate support place, where they never take turns.

## Role and row

Shielder. Front row, or the support place for the permanent defense.

## Real Genshin kit

Genshin calls the in-between move the **elemental skill** and the ultimate the **elemental burst**. A **passive** is an always-on extra.

- **Normal attack, Rain of Stone:** up to six spear strikes.
- **Skill, Dominus Lapidis:** pressed, raises a stone pillar (the Stone Stele) that pulses damage; held, a stone blast plus the **Jade Shield**, which also weakens nearby enemies' resistance.
- **Burst, Planet Befall:** a giant meteor falls; enemies hit are turned to stone for a few seconds.
- **Passives:** Resonant Waves (the shield grows sturdier as it is hit); Dominance of Earth (his damage grows with his health).

## Our version

| Slot | Name | What it does | SP / energy | Damage |
|---|---|---|---|---|
| Basic | Rain of Stone | One spear strike | +1 / +22 | 0.9x, 1 hit |
| Light | Stone Stele | A pillar rises by one enemy and pulses; he taunts for 2 turns (`zhongli_stele`: forces single-target attacks onto him) | -1 / +29 | 1.2x, 4 hits |
| Heavy | Jade Shield | Stone blast on all enemies, their defense -0.15 for 2 turns (`zhongli_erosion`); all allies get a shield worth 0.12 of each one's max health for 3 turns (`zhongli_jade`) | -1 / +29 | 0.8x, 1 hit on all |
| Ultimate | Planet Befall | Meteor on all enemies; stuns them for 1 turn (`zhongli_petrify`) | costs 120, +5 back | 1.8x, 1 hit |

**Support only:** support buff "Geo Guard" (name made up), squad defense +0.10, permanent. No follow-up.

A stun on every enemy is very strong. Watch it first when testing; the higher energy cost is the first brake.

## What it looks like in Genshin

Looks are from general knowledge of the game, not checked against footage. Watch a video of him before animating.

- **Basic:** an upright, unhurried spear stroke with a few amber sparks.
- **Light:** a square stone pillar with glowing gold lines bursts from the ground and sends out rings.
- **Heavy:** he sends out a gold wave; a see-through amber barrier forms around each hero.
- **Ultimate:** he stands still and raises a hand; a huge dark rock with gold cracks falls from the sky; struck enemies go grey-gold like statues.

## First numbers

Health 1300, attack 110, defense 95, speed 96, max energy 130. Element earth (Genshin Geo), class shielder, combat type magical, weapon class shield_spear. Set `pending_roster = true`.

## Animation clips

His own clips, once the Genshin converter works. The pillar and meteor are separate objects; check they can be taken out, or make stand-ins.

## What our rules can't do yet

| Missing | Simplest stand-in | Full version would need |
|---|---|---|
| A pillar that stays and pulses | Four hits at once. | A summon or field that acts over several turns. |
| Damage and shield size from his own health | Damage uses attack; the shield uses each ally's health. | Scaling by the user's max health. |
| Lowering resistance | Enemy defense down. | "Takes more damage" status (queue row C1a). |
