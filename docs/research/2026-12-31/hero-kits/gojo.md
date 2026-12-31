# Satoru Gojo (`gojo`): kit plan

The blindfolded teacher from Jujutsu Kaisen, the strongest sorcerer of his day. His power, Limitless, bends space.

## Words used here

- **Basic attack:** the free front-row move that earns a skill point.
- **Light / heavy:** the two stronger moves you pick instead of the basic; a light is quick with many hits, a heavy is usually one big hit.
- **Ultimate:** the hero's showpiece move (5 to 8 seconds on screen), usable once the energy bar is full.
- **SP (skill points):** a pool the whole squad shares; the basic adds 1, a light or heavy spends 1.
- **Energy:** each hero's own bar; moves fill it and the ultimate spends it.
- **Multiplier (x):** damage as a share of attack, so 1.5x with 150 attack is 225 before defense.
- **Status:** a timed effect on someone; it lasts a number of that unit's own turns.
- **Shield:** soaks damage before health. **Stun:** the enemy loses its turn.
- **Domain:** in the series, a sealed space where the owner's attack cannot miss.
- **Front row / back row:** front-row heroes take turns now; back-row heroes wait behind and can swap in.

## Role and row

Damage against groups, with one big freeze. Front row.

## Real kit from the series

- **Infinity:** attacks slow down and never reach him.
- **Cursed Technique Lapse: Blue:** pulls things together.
- **Cursed Technique Reversal: Red:** blasts things away.
- **Hollow Technique: Purple:** Blue and Red combined; erases whatever it touches.
- **Domain Expansion: Unlimited Void:** floods the victim's mind so they cannot move.

## Our version

| Slot | Name | What it does | SP / energy | Damage |
|---|---|---|---|---|
| Basic | Blue Fist | A punch speeded up by Blue | +1 / +22 | 0.95x, 1 hit |
| Light | Lapse: Blue | Drags every enemy together and crushes them: speed -10% for 2 turns (`gojo_pull`); Gojo gets an Infinity shield of 15% of his health for 2 turns (`gojo_infinity`) | -1 / +29 | 1.0x on every enemy, 4 hits |
| Heavy | Reversal: Red | One huge repelling blast on one enemy | -1 / +29 | 1.7x, 1 hit |
| Ultimate | Unlimited Void, then Hollow Purple | Every enemy is frozen (stunned 1 turn, `gojo_void`) and then erased by Purple | costs 115, +5 back | 1.8x on every enemy, 1 hit |

`gojo_pull` piles up with no limit (set `max_stacks = 99`). The ultimate joins his two most famous moves in one scene. The other option was Purple alone as a much bigger single hit, without the stun; I picked the joined one because it shows the domain too.

No passive, follow-up, support-place or special back-row move; in the back row he uses a normal move from the table.

## First numbers

Health 900, attack 155, defense 55, speed 105, max energy 120. Elements arcane and cosmic, class caster, combat type magical, weapon class catalyst, tag magician. Set `pending_roster = true` (not in the run yet).

## Animation clips

**He has no clips of his own.** The mod brings the body only (the game's own 11 clips in the other pack are squeezed in a way our tools cannot read, and none is his). His moves have to be borrowed from the game's shared moves or made by hand:

| Use | What it should look like |
|---|---|
| Basic | A quick straight punch. |
| Light | One hand out, fingers bent; enemies are yanked to a point. |
| Heavy | A fingertip flick forward, then a red blast. |
| Ultimate | Crossed-finger hand sign, black void, then a two-handed purple release. |

The model converts and stands in our viewer (`docs/pipeline/jjk-import.md`). Hair, face and eye textures are missing from the mod, and it needs a bone map (a table matching its bone names to ours) before borrowed animations fit.

## Needs a new rule

| Missing | Simplest stand-in that works today |
|---|---|
| Infinity: attacks simply never reach him | A shield on the light. |
| Moving enemies (Blue pulls, Red pushes) | A slow on the light; the push is animation only. |

## Sources

- [Limitless, Jujutsu Kaisen wiki](https://jujutsu-kaisen.fandom.com/wiki/Limitless) and [Hollow Purple explained, Dexerto](https://www.dexerto.com/anime/jujutsu-kaisen-gojos-hollow-technique-purple-explained-2214100), seen as web search summaries. "Blue Fist" is our own name for his Blue-boosted punching.
