# Tsunade (`tsunade`): kit plan

The Fifth Hokage from Naruto: the world's best healer, who also punches hard enough to split the ground.

## Words used here

- **Basic attack:** the free front-row move that earns a skill point.
- **Light / heavy:** the two stronger moves you pick instead of the basic; a light is quick with many hits, a heavy is usually one big hit.
- **Ultimate:** the hero's showpiece move (5 to 8 seconds on screen), usable once the energy bar is full.
- **SP (skill points):** a pool the whole squad shares; the basic adds 1, a light or heavy spends 1.
- **Energy:** each hero's own bar; moves fill it and the ultimate spends it.
- **Multiplier (x):** damage as a share of attack, so 1.5x with 150 attack is 225 before defense.
- **Status:** a timed effect on someone; it lasts a number of that unit's own turns.
- **Healing over time:** a status that heals its owner at the start of each of their turns.

## Role and row

Healer for the whole squad who still hits hard. Front row.

## Real kit from the series

- **Monster strength:** one finger flick sends Naruto flying when they first meet; one punch craters the ground.
- **Heavenly Kick of Pain:** a falling heel kick that breaks the earth (against Kabuto and Orochimaru).
- **Katsuyu:** her giant slug splits into small slugs that sit on people and heal a whole village at once (Pain's attack on the Leaf Village).
- **Strength of a Hundred:** she opens the seal on her forehead, marks spread over her face, and her wounds close as fast as they open (against Madara, with the five Kage).

## Our version

| Slot | Name | What it does | SP / energy | Damage |
|---|---|---|---|---|
| Basic | Finger Flick | One flick that hits like a hammer | +1 / +22 | 1.0x, 1 hit |
| Light | Katsuyu's Care | Small slugs land on every ally: each heals 12% of their own max health | -1 / +29 | no damage |
| Heavy | Heavenly Kick of Pain | She drops from above with one heel kick | -1 / +29 | 1.9x, 1 hit |
| Ultimate | Strength of a Hundred | The seal opens; one ground-splitting punch, every ally heals 25% of max health and gets healing over time, 8% a turn for 3 turns (`tsunade_hundred_healings`) | costs 108, +5 back | 2.2x, 1 hit |

The light is a heal, not a multi-hit attack, because healing is her main job. `tsunade_hundred_healings` piles up with no limit (set `max_stacks = 99`). No passive, follow-up, support-place or special back-row move.

## First numbers

Health 1000, attack 140, defense 58, speed 96, max energy 120. Element not checked (suggest earth, for the ground-breaking), class healer (use the closest existing class, as Hashirama does), combat type physical, weapon class none, tag martial_artist. Set `pending_roster = true` (not in the run yet).

## Animation clips

**Nothing to use yet.** Roster: the pack "holds only settings and a small sound list; no body, no clips", and a free mod pack with her was found online but not downloaded. Naruto Storm characters normally bring their own clips, so once that pack is here she should be the "ready-made" kind.

| Use | What it should look like |
|---|---|
| Basic | She walks up, bored, and flicks. The enemy shoots back. |
| Light | She bites her thumb, slaps the floor, small blue-white slugs hop onto each ally and glow green. |
| Heavy | A high jump, the leg comes down, the floor caves in. |
| Ultimate | Close-up on the forehead diamond, black marks spread over her face, one punch, cracks race across the arena, green light on the squad. |

## Needs a new rule

| Missing | Simplest stand-in that works today |
|---|---|
| Summon (Katsuyu staying on the field) | The slugs are only the picture of the light move. |
| Heals that grow with her own max health | Use each ally's own max health, which exists today. |

## Not checked

- Scenes are from memory, not looked up tonight.
- The online mod pack: not downloaded, so body and clips are unknown.
- Whether one move can both hit an enemy and heal all allies in our data (Hashirama's kit may show how).
