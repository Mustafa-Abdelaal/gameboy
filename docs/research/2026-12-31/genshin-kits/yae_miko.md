# Yae Miko (`yae_miko`): kit plan

**Damage dealer (summoner).** The sly fox-spirit head of the Grand Narukami Shrine, who leaves little shrines behind to do the zapping for her.

## Words used here

- **Basic attack:** the free front-row move that earns a skill point.
- **Light / heavy:** the two stronger moves you pick instead of the basic; a light is quick with many hits, a heavy is usually one big hit.
- **Ultimate:** the hero's showpiece move (5 to 8 seconds on screen), usable once the energy bar is full.
- **SP (skill points):** a pool the whole squad shares; the basic adds 1, a light or heavy spends 1.
- **Energy:** each hero's own bar; moves fill it and the ultimate spends it.
- **Multiplier (x):** damage as a share of attack, so 1.5x with 150 attack is 225 before defense.
- **Status:** a timed effect on someone; it lasts a number of that unit's own turns.
- **Damage over time:** a status that hurts its holder at the start of each of their turns.
- **Summon:** a separate creature or object that fights beside the hero.

## Role and row

Damage that builds up over turns, on all enemies. Front row.

## Real Genshin kit

Genshin calls the in-between move the **elemental skill** and the ultimate the **elemental burst**. A **passive** is an always-on extra. A **charged attack** is the held version of the normal attack.

- **Normal attack, Spiritfox Sin-Eater:** fox spirits fire up to three lightning bolts; the charged attack is a line of lightning.
- **Skill, Yakan Evocation: Sesshou Sakura:** she steps aside and leaves a sakura (a small fox shrine) that zaps a nearby enemy every few seconds. Up to three; more together hit harder.
- **Burst, Great Secret Art: Tenko Kenshin:** a lightning strike, then every sakura is used up and each calls one more thunderbolt.
- **Passives:** The Shrine's Sacred Shade (used-up sakura give skill uses back); Enlightened Blessing (stronger sakura with more elemental power).

## Our version

| Slot | Name | What it does | SP / energy | Damage |
|---|---|---|---|---|
| Basic | Spiritfox Sin-Eater | Three little fox bolts at one enemy | +1 / +22 | 1.0x, 3 hits |
| Light | Sin-Eater: Fox Volley | Fast volley at one enemy; leaves one sakura on it (`yaemiko_sakura`: 0.2x damage each of its turns, 3 turns) | -1 / +29 | 1.3x, 5 hits |
| Heavy | Sesshou Sakura | Plants the shrines: a jolt and one sakura on every enemy | -1 / +29 | 0.9x, 1 hit on all |
| Ultimate | Tenko Kenshin | One great strike on all enemies, then three thunderbolts | costs 110, +5 back | 2.2x, 4 hits, first biggest |

Sakura pile up with no limit. No back-row or support move.

## What it looks like in Genshin

Looks are from general knowledge of the game, not checked against footage. Watch a video of her before animating.

- **Basic and light:** a lazy flick of the hand, no weapon; small violet-pink fox spirits dart out and spit lightning.
- **Heavy:** a graceful dash that leaves violet sakura posts with a fox on top; thin lightning jumps from them.
- **Ultimate:** she poses, the sky turns violet, one big bolt falls, then several thunderbolts in quick succession, with pink petals.

## First numbers

Health 850, attack 150, defense 48, speed 101, max energy 110. Element lightning, class caster, combat type magical, weapon class catalyst. Set `pending_roster = true`.

## Animation clips

Her own clips, once the Genshin converter works. The sakura post is a separate object; check it can be taken out, or make a stand-in.

## What our rules can't do yet

| Missing | Simplest stand-in | Full version would need |
|---|---|---|
| A summon that stays on the field and acts | A damage-over-time status on the enemy. | A summon with its own turns. |
| The ultimate using up her sakura for extra bolts (queue row H56) | Always three bolts. | Her own counter of sakura that the ultimate spends, one bolt each, with no limit. |
