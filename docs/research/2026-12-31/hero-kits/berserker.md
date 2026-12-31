# Berserker, Heracles (`berserker`): kit plan

The giant from Fate, the Greek hero Heracles summoned as a mad warrior. He swings a huge stone axe-sword and has to be killed many times over.

## Words used here

- **Basic attack:** the free front-row move that earns a skill point.
- **Light / heavy:** the two stronger moves you pick instead of the basic; a light is quick with many hits, a heavy is usually one big hit.
- **Ultimate:** the hero's showpiece move (5 to 8 seconds on screen), usable once the energy bar is full.
- **SP (skill points):** a pool the whole squad shares; the basic adds 1, a light or heavy spends 1.
- **Energy:** each hero's own bar; moves fill it and the ultimate spends it.
- **Multiplier (x):** damage as a share of attack, so 1.5x with 150 attack is 225 before defense.
- **Status:** a timed effect on someone; it lasts a number of that unit's own turns.
- **Shield:** soaks damage before health.
- **Noble Phantasm:** the Fate word for a hero's signature power; here it is the ultimate.
- **God Hand:** his power of extra lives.
- **Front row / back row:** front-row heroes take turns now; back-row heroes wait behind and can swap in.
- **Clip:** one saved animation, such as one swing.

## Role and row

A bruiser: very tough, hits one enemy very hard. Front row.

## Real kit from the series

Fate/Grand Order comes first, as the owner asked.

- **Valor:** attack up and better resistance to mind-affecting bad effects, 3 turns.
- **Mind's Eye (Fake):** dodges attacks for 1 turn and hits harder on lucky hits for 3 turns.
- **Battle Continuation:** once, he survives a blow that would kill him. The upgraded version also raises his damage when that happens.
- **Always on:** Madness Enhancement (stronger heavy strikes) and Divinity (a bit of extra damage).
- **Noble Phantasm, Nine Lives:** a 15-hit assault on one enemy that also lowers its defense for 3 turns.
- **God Hand (from the story, not shown in Fate/Grand Order):** he comes back to life 11 times, so he must be killed 12 times. Weak attacks can't hurt him, and an attack that has killed him once stops working.
- **In the story**, as Berserker he is too mad to use Nine Lives. Shirou's copy of it is nine strikes.

## Our version

| Slot | Name | What it does | SP / energy | Damage |
|---|---|---|---|---|
| Basic | Axe-Sword Swing | One huge swing | +1 / +22 | 1.0x, 1 hit |
| Light | God Hand Rampage | A wild string of blows while God Hand hardens his body: shield of 20% of his max health for 3 turns (`berserker_god_hand`) | -1 / +29 | 1.4x, 4 hits |
| Heavy | Valor | He roars, own attack +0.25 for 3 turns (`berserker_valor`), and brings the axe-sword down | -1 / +29 | 1.7x, 1 hit |
| Ultimate | Nine Lives | A storm of strikes on one enemy that breaks its guard: defense -25% for 3 turns (`berserker_nine_lives`) | costs 115, +5 back | 3.0x, 15 hits |

`berserker_valor` and `berserker_nine_lives` pile up with no limit (set `max_stacks = 99`). The shield does not pile: using the light again refills it.

The extra lives are the heart of the hero, and the game can't bring a unit back yet, so for now the shield on the light stands in for them. The other choice was a heal on the ultimate; I picked the shield because it works from the first turn.

No follow-up, support-place or special back-row move; in the back row he uses a normal move from the table. The move names apart from Valor and Nine Lives are our own.

## First numbers

Health 1100, attack 150, defense 60, speed 92, max energy 120. Elements earth and dark, class berserker, combat type physical, weapon class sword, tag servant. Voice: Japanese only, mostly roars. Set `pending_roster = true` (not in the run yet).

## Animation clips

**He has no clips of his own.** His model has bones (234, with fingers and eyes) but no moves (`docs/roster.md`).

| Use | What it should look like |
|---|---|
| Basic | One wide, heavy swing. |
| Light | Three swings and a shoulder charge, with no pause between them. |
| Heavy | A roar, then the axe-sword raised in both hands and slammed down. |
| Ultimate | A leap in, a blur of blows from all sides, and one last strike through the chest. |

## Clips to borrow

None of these has been tried on his body. It first needs a bone map (a table matching its bone names to ours).

| Use | Borrow from | Why |
|---|---|---|
| Basic | Phainon's basic | A single cut with a great sword. |
| Light | Phainon's light | A two-cut combo; played quickly, with our 4 hits spread over it. |
| Heavy | Phainon's heavy (Skyfall) | A great-sword slam from overhead, the closest match to an axe-sword. |
| Ultimate | Phainon's ultimate, or a new one made for him | His own sweeping finisher is a start, but it is not a flurry on one enemy. |
| Ready stance, roar, hit, defeat | Mydei | Same class, a heavy brawler, with a roar-like ready pose. |

Mydei fights bare-handed, so his strikes would leave the weapon dangling. That makes him the donor for body language and Phainon the donor for weapon swings. Saber also has her own sword clips and is a second choice, but her light, neat style suits him less.

## Needs a new rule

| Missing | Simplest stand-in that works today |
|---|---|
| God Hand: coming back to life | The shield on the light. Full version needs a "when this unit would die, it comes back with this share of health" rule, with a count of lives. |
| Battle Continuation: surviving a killing blow | Same shield. Full version needs the same rule, leaving 1 health. |
| God Hand shrugging off weak attacks and ones it has seen | Nothing (higher health covers it). Full version needs damage that gets cut after the same move has hit before. |
| Dodging (Mind's Eye) | Nothing. Full version needs a "the next attacks miss" status. |
| Stronger lucky hits (being built: queue rows C2a, C2b) | Nothing. Once built, add it to Valor. |
| Always-on extras (Madness Enhancement, Divinity) | Counted into his attack number. Full version needs a passive slot on heroes. |

## Sources

- [Heracles, GamePress Fate/Grand Order](https://grandorder.gamepress.gg/c/servants/heracles), opened: skills, Noble Phantasm and its 15 hits. Exact percentages were not checked (the Atlas Academy data site was failing).
- [Heracles (Fate), Moegirlpedia](https://zh.moegirl.org.cn/en/%E8%B5%AB%E6%8B%89%E5%85%8B%E5%8B%92%E6%96%AF(Fate)), opened: God Hand, the axe-sword and Nine Lives in the story.

## Open points

- 15 hits follows Fate/Grand Order; the name suggests 9. It is one number to change.
- When the come-back rule is built, how many lives? The story says 11, which may make him nearly unbeatable. My first guess is 1, at half health.
- The model was not opened, so it is not known whether it includes the axe-sword. Without it, the weapon has to be found or made.
