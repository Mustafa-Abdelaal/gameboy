# Kit specs for the seven Naruto Storm heroes (31 December 2026)

> **Read this first.** Every number here is a first guess for the owner to tune, and nobody has played any of it.
> Each kit uses only rules the game has today. **Kushina cannot be imported yet: the mod pack has her moves but no body model.**

## Words used here

- **Kit:** a hero's set of moves and numbers. **Clip:** one named animation.
- **Attack 1.68x:** the move deals 1.68 times the hero's attack number in total, shared over all its hits.
- **Weights [1,1,2]:** how that total is split between hits. Here the third hit is twice as big as the others.
- **Skill points:** the squad's shared pool. A basic attack adds 1, a light or heavy attack spends 1.
- **Energy:** each hero's own bar. Moves fill it ("gain") and the ultimate spends it ("cost").
- **Status:** something that stays on a fighter for some turns. **Shield** soaks damage before health.
  **Stun** makes a fighter lose its turn. **Taunt** forces enemies' one-target attacks onto its holder.

## How to write the data from this file

- Each hero has `pipeline/<id>/kit.json` in the import helpers' work folders (Kushina has none yet). Change
  the basic, light, heavy and ultimate there to match the tables, then `tools/storm/make_kit.py <id>` writes the files.
- **Careful with a hero already added to the run** (Shisui was, when this was written): running `make_kit.py` again hides
  the hero and rewrites the character file. For him, edit `content/moves/shisui_*.tres` directly and `kit.json` to match.
- **Changed stats** must also go into that hero's own row in `content/run/run.tres` if the row already exists.
- A table's "Status" column names small files in `content/statuses/`. Make each new one by copying the file named
  under the table, and list it in that move's `"statuses"` in `kit.json`. No code is needed.
- In those files `target` 0 = the enemy picked, 1 = every enemy, 2 = every ally, 3 = the hero; `timing = 1` = once per move.
  A status that hurts an enemy has `needs_damage = true` (it only lands if the move did damage) and `good = false`.
- **Clips** are the ones the helpers have already chosen. "Spare" clips are other choices, judged only by name, length
  and how far the hips travel. Nobody watched them for this file.
- The number of hits must match the moments the clip strikes. If `tools/storm/marks.py` gets one wrong, set `"marks"` by hand.
- The assist, support, signature weapon and weapon move stay as the helper wrote them.
- Move names come from the series and the helpers' kits. They were not checked against the Storm games' own move lists.

## Rules the game has today

Paths are from the repo's root.

- Turns go by speed; a faster fighter gets more of them. `game/combat/battle_sim.gd`
- Ultimates can be fired at any moment without using a turn. `game/combat/battle_sim.gd`
- A move has a kind, a target choice, skill points, energy and a list of effects. `game/content_types/move_data.gd`
- Effects can aim at: the picked one, every enemy, every ally, the hero. There is no "random", "neighbour" or
  "weakest" aim for effects. `game/content_types/effect_data.gd`
- Damage, with number of hits and weights. `game/content_types/damage_effect.gd`
- Raise or lower attack, defense or speed for some turns. `game/content_types/stat_change_effect.gd`
- Damage over time (burn, shock). `game/content_types/damage_over_time_effect.gd`
- Stun. `game/content_types/stun_effect.gd`
- Taunt. `game/content_types/taunt_effect.gd`
- Shield, optionally lowering damage taken too. `game/content_types/shield_effect.gd`
- Heal at once; heal over time; heal from the damage just dealt. `game/content_types/heal_effect.gd`,
  `heal_over_time_effect.gd`, `heal_from_damage_effect.gd`
- Remove bad statuses; give energy; give skill points. `cleanse_effect.gd`, `energy_effect.gd`, `skill_points_effect.gd`
- Transform: the hero's moves swap to a second set for the rest of the battle. `game/content_types/transform_effect.gd`
- Support moves can be a permanent stat bonus or charge up and fire on their own. `game/content_types/move_data.gd`
- A hero whose move breaks an enemy's toughness gets an extra turn. `content/balance/balance.tres`
- Only bosses can summon. `game/content_types/boss_phase.gd`
- A companion figure beside a hero is looks only, with no rules. `game/content_types/skin_data.gd`

## Shisui (`shisui`)

**Role:** the illusionist who shuts down one dangerous enemy: weakens its attack, then makes it lose a turn.

Keep: fire and dark, assassin, physical. Suggested stats: health 880, attack 145, defense 55, speed 112, energy 120.

| Move | Name: what it does | Hits, target | Cost, energy | Attack | Status | Clips |
|---|---|---|---|---|---|---|
| Basic | Uchiha Strike: one quick strike | 1, one | +1 point, gain 24 | 0.95x | none | `2ssicmb00` |
| Light | Body Flicker Technique: four flickering cuts that leave the enemy dazed, hitting 15% weaker | 4 [1,1,1,2], one | -1 point, gain 29 | 1.68x | `shisui_dazed` | `2ssicmb00`, `cmb01`, `cmb01_a`, `cmb02` |
| Heavy | Flicker Lunge: one big fire blow | 1, one | -1 point, gain 29 | 1.68x | none | `2ssiskl1_s1` |
| Ultimate | Kotoamatsukami: the enemy loses its next turn | 4 [1,1,1,2], one | cost 110, gain 5 | 2.11x | `shisui_kotoamatsukami` (already written) | `2ssiawatk00` to `03` |

New status: `shisui_dazed`, copy `acheron_knot.tres`: stat 0 (attack), share -0.15, duration 2, max_stacks 1, target 0.

Spare clips: basic `2ssicma00`; light `2ssicma00` to `02`; heavy `2ssiskl2_s`; ultimate `2ssispl1_s` (his real ultimate
clip `spl1_atk` is 13 seconds and moves 5.6 m, too long for this game).

Missing for a truer Shisui: confusion (an enemy hits its own side); dodging an attack.

## Minato, Edo Tensei (`minato_edo`)

**Role:** the fastest hero: takes more turns than anyone and drags the squad's speed up with him.

Keep: lightning and wind, assassin, physical; health 800, attack 150, defense 45, speed 130, energy 120.

| Move | Name: what it does | Hits, target | Cost, energy | Attack | Status | Clips |
|---|---|---|---|---|---|---|
| Basic | Yellow Flash Strike: one instant strike | 1, one | +1 point, gain 20 | 0.95x | none | `4mnvcmb00` |
| Light | Flying Raijin Combo: three strikes from three sides, and Minato speeds up 20% | 3 [1,1,2], one | -1 point, gain 28 | 1.56x | `minato_flash` | `4mnvcmb00`, `cmb01`, `cmb02_a` |
| Heavy | Rasengan: one big blow | 1, one | -1 point, gain 28 | 1.7x | none | `4mnvskl1_atk1` |
| Ultimate | Flying Raijin, Nine-Tails Chakra Mode: flashes through every enemy, then the whole squad speeds up 20% | 4, every enemy | cost 115, gain 5 | 1.9x | `minato_relay` | `4mnvcmb03`, `cmb10`, `cmb11`, `cmb12_n` |

New statuses, copy `placeholder_speed_up.tres` for both, stat 2 (speed), share 0.2, duration 2:
`minato_flash` target 3; `minato_relay` target 2.

Spare clips: basic `4mnvcma00`; light `4mnvcma00` to `02`; heavy `4mnvcmb06_n`; ultimate none better (`spl1_atk`
moves 20 m, which a fixed stage cannot show).

Missing: pulling an ally's turn forward; a mark on an enemy that makes later hits stronger; dodging.

## Hashirama (`hashirama`)

**Role:** the squad's wall and healer: keeps everyone alive while still attacking, and roots slow the enemy.

Keep: earth and water, berserker, physical. Suggested stats: health 1050, attack 130, defense 70, speed 96, energy 120.

| Move | Name: what it does | Hits, target | Cost, energy | Attack | Status | Clips |
|---|---|---|---|---|---|---|
| Basic | Senju Strike: one heavy palm | 1, one | +1 point, gain 22 | 0.95x | none | `1fircmb00` |
| Light | Wood Style, Cutting Sprigs: three quick strikes, and every ally heals 5% of their health | 3 [1,1,2], one | -1 point, gain 29 | 1.35x | `hashirama_sprout` | `1fircmb00`, `cmb01`, `cmb02` |
| Heavy | Wood Style, Wood Dragon: one big blow; Hashirama draws enemy attacks and gains a shield | 1, one | -1 point, gain 29 | 1.5x | `hashirama_guard`, `hashirama_bark` | `1fircmb10` |
| Ultimate | Wood Style, Deep Forest Emergence: strikes and slows every enemy, and every ally heals 12% of their health | 1, every enemy | cost 115, gain 5 | 1.6x | `hashirama_rooted` (already written), `hashirama_bloom` | `1firawa0`, `1fircmr00` |

New files:
- `hashirama_sprout`: a heal. Copy the heal block in `content/moves/liora_heavy.tres` into a file of its own:
  multiplier 0.05, scale_with 1 (the ally's health), target 2, timing 1.
- `hashirama_bloom`: the same with multiplier 0.12.
- `hashirama_guard`: copy `placeholder_taunt.tres`, target 3, duration 2.
- `hashirama_bark`: copy `placeholder_shield.tres`, scale_with 1, multiplier 0.12, target 3, duration 2.

Spare clips: basic `1fircma00`; light `1fircma00` to `02`; heavy `1fircmb05`; ultimate `1fircmb12_n` or `cmb28`.
**He has no jutsu or ultimate clips** (only hand-to-hand combos), so the dragon and the forest are played by combo pieces.

Missing: summons (a wood golem, wood clones); holding an enemy in place in a way that is more than slowing.

## Kushina (`kushina`)

**Role:** the sealer: chains that leave every enemy weaker and slower.

**Blocked:** the pack holds only her combo clips (`3ksnbod1l.xfbin`) and settings, with no body model. This kit waits
until a model is found.

Kit file to create: arcane and fire, caster, magical, tag ninja. Health 930, attack 140, defense 60, speed 102, energy 120.
Weapon: class catalyst, "Uzumaki Sealing Scroll". Signature: "Four Red Yang Formation". Assist: "Chain Flick".
Support: "Red-Hot Habanero", squad attack +0.1. Other numbers: copy Jiraiya's kit file.

| Move | Name: what it does | Hits, target | Cost, energy | Attack | Status | Clips |
|---|---|---|---|---|---|---|
| Basic | Habanero Slap: one sharp blow | 1, one | +1 point, gain 22 | 0.95x | none | `3ksncmb00` |
| Light | Chakra Chain Lashes: three chain whips that slow the enemy by 20% | 3 [1,1,2], one | -1 point, gain 29 | 1.45x | `kushina_tangle` | `3ksncmb01`, `cmb02`, `cmb03` |
| Heavy | Adamantine Chain Slam: one big blow that seals strength, so the enemy hits 25% weaker | 1, one | -1 point, gain 29 | 1.6x | `kushina_seal` | `3ksncmb05` |
| Ultimate | Adamantine Sealing Chains: chains take every enemy, leaving all of them weaker and slower | 3, every enemy | cost 115, gain 5 | 1.5x | `kushina_bind_weak`, `kushina_bind_slow` | `3ksncmb11`, `cmb11_n` |

New statuses, copy `acheron_knot.tres`, duration 2, max_stacks 1:
`kushina_tangle` stat 2, share -0.2, target 0; `kushina_seal` stat 0, share -0.25, target 0;
`kushina_bind_weak` stat 0, share -0.2, target 1; `kushina_bind_slow` stat 2, share -0.3, target 1.

Spare clips: basic `3ksncma00`; light `3ksncma00` to `02`; heavy `3ksncmb10`; ultimate `3ksncmb20`, `cmb21`.
Their lengths were never read. **She also has no standing, hit, stagger, victory, jutsu or ultimate clips**;
the first four would be borrowed from another Storm hero.

Missing: sealing a move (the enemy cannot use its skill); stripping an enemy's shield or bonus.

## Iruka (`iruka`)

**Role:** the teacher who makes the others better: attack up, shields and skill points; weak on his own.

Keep: fire and wind, assassin, physical. Suggested stats: health 920, attack 130, defense 60, speed 104, energy 120.

| Move | Name: what it does | Hits, target | Cost, energy | Attack | Status | Clips |
|---|---|---|---|---|---|---|
| Basic | Straight Punch: one clean punch | 1, one | +1 point, gain 24 | 0.9x | none | `3irkcmb00` |
| Light | Academy Drill: three textbook strikes, and the squad's attack rises 15% | 3 [1,1,2], one | -1 point, gain 30 | 1.2x | `iruka_drill` | `3irkcmb00`, `cmb01`, `cmb02` |
| Heavy | Leaf Rising Kick: one big kick, and he shields every ally | 1, one | -1 point, gain 30 | 1.4x | `iruka_cover` | `3irkcmb20` |
| Ultimate | Teacher's Lecture: a scolding for every enemy; the squad gets 2 skill points and 20% more attack | 3 [1,1,2], every enemy | cost 110, gain 5 | 1.4x | `iruka_lesson`, `iruka_homework` | `3irkcmb03`, `cmb10`, `cmb11` |

New files:
- `iruka_drill`: copy `placeholder_attack_up.tres`, share 0.15, target 2, duration 2.
- `iruka_cover`: copy `placeholder_shield.tres`, scale_with 1, multiplier 0.08, target 2, duration 2.
- `iruka_lesson`: copy `placeholder_attack_up.tres`, share 0.2, target 2, duration 2.
- `iruka_homework`: a skill point gift. Copy the block in `content/moves/tamsin_support.tres` into a file of its own:
  amount 2, target 3, timing 1.

Spare clips: basic `3irkcma00`; light `3irkcma00` to `02`; heavy `3irkcmb06_n`; ultimate `3irkcmb11_n` (shorter than
`cmb11`); a kunai toss could use `3irkitma0`.
**He has no standing, hit, stagger, victory, jutsu or ultimate clips of his own.** The first four are borrowed from
Shisui and Hashirama; heavy and ultimate are combo pieces.

Missing: pulling an ally's turn forward; stepping in to take a hit for one ally.

## Jiraiya, Sage Mode (`jiraiya_sage`)

**Role:** sets the whole enemy side on fire and lets the burn do the work.

Keep: fire and earth, caster, magical; health 900, attack 150, defense 55, speed 98, energy 120.

| Move | Name: what it does | Hits, target | Cost, energy | Attack | Status | Clips |
|---|---|---|---|---|---|---|
| Basic | Frog Strike: one lunging punch | 1, one | +1 point, gain 22 | 0.95x | none | `jrv2cmb01` |
| Light | Frog Kata: three turning blows that splash toad oil, lowering defense 12% | 3 [1,1,2], one | -1 point, gain 29 | 1.6x | `jiraiya_oil` | `jrv2cmb11` |
| Heavy | Ultra-Big Ball Rasengan: one giant blow, his hardest hit | 1, one | -1 point, gain 29 | 1.8x | none | `jrv2cmb06` |
| Ultimate | Sage Art, Goemon: burning oil rolls over every enemy and keeps burning | 1, every enemy | cost 110, gain 5 | 1.7x | `jiraiya_burn` | `b08_2jrv_skl_s` |

New statuses:
- `jiraiya_oil`: copy `acheron_knot.tres`, stat 1 (defense), share -0.12, max_stacks 2, target 0.
- `jiraiya_burn`: copy `kafka_shock.tres`: name Burn, multiplier 0.15, duration 3, max_stacks 3, target 1, timing 1.

Spare clips: basic `jrv2cma00`; light `jrv2cmb13` (1.5 seconds, if `cmb11` at 2.3 drags; light attacks should end
quickly); heavy `jrv2skl2_s`; ultimate `jrv2spl1_s` then `spl1_atk_e`.

Missing: extra damage against a burning enemy; summoning a toad.

## Mecha-Naruto (`mecha_naruto`)

**Role:** the armoured bruiser: plates itself while attacking, and overdrives after the ultimate.

Keep: lightning and fire, alter ego, physical. Suggested stats: health 1050, attack 140, defense 75, speed 95, energy 120.

| Move | Name: what it does | Hits, target | Cost, energy | Attack | Status | Clips |
|---|---|---|---|---|---|---|
| Basic | Iron Fist: one steel punch | 1, one | +1 point, gain 22 | 0.95x | none | `mnr4cmb00` |
| Light | Rocket Punch Rush: three rocket strikes, and steel plates give him a shield | 3 [1,1,2], one | -1 point, gain 29 | 1.56x | `mecha_plating` | `mnr4cmb01` |
| Heavy | Rocket Rasengan: the rockets drive one big thrust | 1, one | -1 point, gain 29 | 1.75x | none | `mnr4skl1_s`, `skl1_n` |
| Ultimate | Ultimate Blaster: a cannon shot through every enemy, then his attack rises 30% | 1, every enemy | cost 101, gain 5 | 2.1x | `mecha_overdrive` | `mnr4cmb11` |

New statuses:
- `mecha_plating`: copy `placeholder_shield.tres`, scale_with 1, multiplier 0.1, target 3, duration 2.
- `mecha_overdrive`: copy `placeholder_attack_up.tres`, share 0.3, target 3, duration 3.

Spare clips: basic `mnr4cma00`; light `mnr4cma00` to `02`; heavy `mnr4cmb06_n`; ultimate `mnr4spl1_s` then `spl1_e`
(these are from his real ultimate and may look more like a cannon than `cmb11` does).

A later step could turn the ultimate into a full Mecha Nine-Tails transformation with today's transform rule. That needs a
second set of move files and clips and hand edits to the character file (`make_kit.py` cannot write them).

Missing: an awakening that ends after some turns.

## Missing rules, by how many heroes need them

None of these is needed to build the kits above. Each would make those heroes closer to the originals.

| Missing rule | Heroes | How many |
|---|---|---|
| Move a turn: pull an ally's turn forward, or push an enemy's back | Minato, Iruka, Kushina | 3 |
| Extra damage against a marked, burning or bound enemy | Minato, Jiraiya, Kushina | 3 |
| Hero summons (clones, toads, a wood golem) | Hashirama, Jiraiya | 2 |
| Dodge an attack | Shisui, Minato | 2 |
| An awakening that lasts only some turns (today a transform lasts the whole battle) | Minato, Mecha-Naruto | 2 |
| Seal a move, or strip an enemy's shield or bonus | Kushina | 1 |
| Confusion: an enemy attacks its own side | Shisui | 1 |
| Take a hit meant for one ally | Iruka | 1 |

Naruto (Hokage) is only a new look for Naruto, so he needs no kit.
