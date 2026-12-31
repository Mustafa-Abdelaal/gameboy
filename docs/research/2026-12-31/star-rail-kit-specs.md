# Kit specs for the Star Rail heroes that are about to arrive

> **Read this first.** 17 heroes, written so the data can be typed in without design work. Every number is a
> first guess for the owner to tune by playing. Lancer has no Star Rail kit, so his is invented from the Fate story.

A **kit** is a hero's set of moves and numbers. Acheron and Kafka are left out (they already have kits).
The owner's own designs are not touched.

## Words used here

- **SP (skill points):** the pool the whole squad shares. A basic earns 1, a light or heavy spends 1.
- **Energy:** each hero's own meter. Moves fill it; the ultimate spends it.
- **Multiplier:** damage as a share of the hero's attack. 1.56 means 1.56 times attack.
  It is the total for one enemy over the whole move, split across its **hits**.
- **Status:** a lasting effect on someone, such as attack up. Its **stacks** are how many copies can pile up.
  Its **turns** count the turns of whoever carries it.
- **Burn, shock and the like:** damage that happens at the start of the carrier's turn, "each turn" below.
- **Weakness and shield layers:** an enemy has weak elements and a row of shield layers. Each *hit* of a weak
  element removes one layer, so many-hit moves break shields faster.
- **Splash:** the move has two damage lines, one on the picked enemy and one on all enemies.
  "1.06 + 0.5 all" means the picked enemy takes 1.56 and every other enemy takes 0.5.
  The picked enemy loses two layers per hit this way.
- **Blast** (Star Rail word): hits one enemy and its two neighbours. This game has no neighbours, so splash stands in.
- A name with `*` is made up here. Names without it come from Star Rail.

## Rules the game has today

Paths are inside the repository.

- Four moves (basic, light, heavy, ultimate), plus optional assist, support and signature. `game/content_types/move_data.gd`
- A move is a list of effects. A move picks at most one side: one enemy, one ally, or nobody. `game/content_types/effect_data.gd`
- An effect can aim at: the picked unit, all enemies, all allies, or the hero. Same file.
- Damage scales from the hero's attack only. One move may hold two damage effects. `game/content_types/damage_effect.gd`
- Heal, by the hero's attack or the target's max HP. `game/content_types/heal_effect.gd`
- Heal from damage dealt. `game/content_types/heal_from_damage_effect.gd`
- Give energy to anyone, or give the squad skill points. `energy_effect.gd`, `skill_points_effect.gd`
- Remove bad statuses (cleanse). `game/content_types/cleanse_effect.gd`
- Change moves for the **rest of the battle** (no timer). `game/content_types/transform_effect.gd`; Shirou's `shirou_trace_on` uses it.
- Statuses: attack, defense or speed up or down; damage each turn; heal each turn; shield (can also cut damage
  taken while it lasts); stun; taunt. `game/content_types/status_effect.gd` and its `*_effect.gd` neighbours.
- A bad status always lands (there is no chance to resist). Same file.
- One status file has one fixed aim, so "one enemy" and "all enemies" need two files with two ids.
  Their stacks count separately. `content/statuses/`
- Speed changes reorder the turn queue at once. There is no "move someone forward or back". `game/combat/battle_sim.gd`
- Shield layers, weakness and break (pushed back, takes more damage). `game/combat/effect_context.gd`
- Ultimates can be used at any moment once energy is full enough. `docs/adr/0005-actions-resolve-through-a-queue.md`
- The only bonus attack is an extra turn for breaking a boss's charge. `docs/adr/0006-follow-up-turn-on-break.md`
- Elements: fire, water, earth, wind, lightning, ice, light, dark, cosmic, arcane. `game/content_types/attributes.gd`

Elements Star Rail has that this game lacks were mapped like this: Imaginary is **cosmic** (as for Welt),
Quantum is **arcane** (as for Archer), Physical is **earth**.

## Numbers every hero shares (unless a table says otherwise)

| Move | SP | Energy |
|---|---|---|
| Basic | +1 | +22 |
| Light | -1 | +29 |
| Heavy | -1 | +29 |
| Ultimate | 0 | costs the number shown, gives back +5 |

- **Status files:** name them as written. A bad status on a damaging move has `needs_damage = true`
  (it only lands if the hit hurt); a good one has `false`. Set `good` to match.
- **Assist:** one hit, 0.42, one enemy, +15 energy, no SP.
- **Support:** +0.10 of the stat named, permanent, for the squad.
- **Signature move:** 3 hits on one enemy, SP -2, +35 energy. Multiplier 3.0 for damage heroes, 2.6 for the others.
- **Signature weapon** (`content/weapons/<id>_weapon.tres`): rarity 2, +30 HP, attack +16 (damage heroes) or +12
  (others), defense +2, speed +2, effect `weapon_attack_up`, the weapon class in the hero's data line.
- **Run row** (`content/run/run.tres`): rarity 1, price 1 like Kafka's, with the hero's stats.
- **Data line** order in each section: id, element, class, combat type, weapon class, then HP / attack / defense / speed / max energy.

---

## 1. Himeko

**Role:** fire damage to the whole enemy side, with a burn.
**Data:** `himeko`; fire; caster; magical; sword; tag trailblazer; 880 / 155 / 50 / 101 / 120.

| Move | Name | What it does | Targets | Cost | Numbers | Status |
|---|---|---|---|---|---|---|
| Basic | Sawblade Tuning | One saw cut | one enemy | shared | 1.0, 1 hit | none |
| Light | Victory Rush | A fast run of cuts that sets the enemy alight | one enemy | shared | 1.3, 4 hits | `himeko_burn`: 0.15 each turn, 2 turns, 1 stack, on picked |
| Heavy | Molten Detonation | One big blast that spills over | one + all | shared | 1.0 + 0.3 all, 1 hit | none |
| Ultimate | Heavenly Flare | Fire from the sky | all enemies | 108 | 2.2, 2 hits | none |

**Also:** weapon "Night on the Milky Way"; signature move "Orbital Barrage"*; assist "Covering Shot"*; support "Astral Navigator"* (attack).
**Differs from Star Rail:** the skill is a blast, here splash. Victory Rush is a free follow-up attack after enemies
break, here it is the light move. The burn comes from one of her passives, not from a named move.
**Missing rules:** follow-up attacks; her own charge counter; blast; a chance for a status to fail (her burn); "takes more damage" status (technique).

## 2. Jingliu

**Role:** single-target ice swordswoman who builds up her own attack.
**Data:** `jingliu`; ice; saber; physical; sword; tag swordsman; 880 / 158 / 50 / 99 / 120.

| Move | Name | What it does | Targets | Cost | Numbers | Status |
|---|---|---|---|---|---|---|
| Basic | Lucent Moonglow | One cold slash | one enemy | shared | 1.0, 1 hit | none |
| Light | Transcendent Flash | Three quick cuts that sharpen her | one enemy | shared | 1.56, 3 hits | `jingliu_syzygy`: her attack +0.12, 2 turns, 2 stacks |
| Heavy | Moon On Glacial River | One huge crescent | one + all | shared | 1.06 + 0.5 all, 1 hit | none |
| Ultimate | Florephemeral Dreamflux | A frozen moon falls | one + all | 115 | 2.2 + 0.7 all, 1 hit | `jingliu_syzygy` (same file) |

**Also:** weapon "I Shall Be My Own Sword"; signature move "Moonlit Severance"*; assist "Frost Cut"*; support "Sword Champion"* (attack).
**Differs from Star Rail:** at two "Syzygy" points she enters a stronger state with a new skill, takes HP from
allies and acts again at once. Here two stacks of attack up stand in. Star Rail also has a newer version of her
that scales from max HP; the older attack version is used.
**Missing rules:** a timed stronger state; her own counter; act again at once; spending allies' HP; critical-hit
buffs; blast; a free freeze when the battle starts (stun exists, but nothing triggers it at the start).

## 3. Blade (`ren`)

**Role:** tough fighter who powers himself up and hits wide.
**Data:** `ren`; wind; berserker; physical; sword; tag swordsman; 940 / 140 / 65 / 98 / 120.

| Move | Name | What it does | Targets | Cost | Numbers | Status |
|---|---|---|---|---|---|---|
| Basic | Shard Sword | One broken-blade cut | one enemy | shared | 1.0, 1 hit | none |
| Light | Hellscape | A flurry that wakes his curse | one enemy | shared | 1.56, 3 hits | `ren_hellscape`: his attack +0.25, 3 turns, 1 stack |
| Heavy | Forest of Swords | Blades burst from the ground | one + all | shared | 1.2 + 0.36 all, 1 hit | none |
| Ultimate | Death Sentence | A ruinous cut that closes his wounds | one + all | 115 | 2.2 + 0.7 all, 1 hit | heal himself 0.25 of max HP |

**Also:** weapon "The Unreachable Side"; signature move "Karma Wind"*; assist "Cursed Edge"*; support "Undying"* (max HP).
**Differs from Star Rail:** he pays his own HP, his damage grows with HP lost, Hellscape changes his basic for
three turns and costs no turn, and after five hurts he strikes everyone for free. The heal stands in for that talent.
**Missing rules:** paying HP; damage from max HP or lost HP; follow-up attacks; counter; timed stronger state;
a move that does not end the turn; blast; "deals more damage" status.

## 4. Silver Wolf (`silwolf`)

**Role:** hacker who weakens one enemy so everyone else hits harder.
**Data:** `silwolf`; arcane; caster; magical; catalyst; 870 / 140 / 50 / 106 / 120.

| Move | Name | What it does | Targets | Cost | Numbers | Status |
|---|---|---|---|---|---|---|
| Basic | System Warning | One shot of code | one enemy | shared | 1.0, 1 hit | none |
| Light | Awaiting System Response | A spray of bugs that dulls the enemy's hits | one enemy | shared | 1.3, 4 hits | `silwolf_bug_attack`: attack -0.10, 3 turns, 1 stack, on picked |
| Heavy | Allow Changes? | One rewrite that cracks its armour | one enemy | shared | 1.3, 1 hit | `silwolf_hack`: defense -0.2, 2 turns, 1 stack, on picked |
| Ultimate | User Banned | The enemy gets banned | one enemy | 108 | 2.6, 1 hit | `silwolf_banned`: defense -0.3, 3 turns, 1 stack, on picked |

**Also:** weapon "Incessant Rain"; signature move "Force Quit Program"; assist "Ping"*; support "Aether Editing"* (attack).
**Differs from Star Rail:** her skill gives the enemy a new weakness. Her bugs are random (attack, defense or speed)
and have a chance to fail. A newer version of her ultimate hits everyone; the original single one is used.
**Missing rules:** adding a weakness; a random pick between statuses; a chance for a status to fail.

## 5. Anaxa

**Role:** scholar who strips defense and hits many times.
**Data:** `anaxa`; wind; caster; magical; gun; 870 / 155 / 48 / 101 / 120.

| Move | Name | What it does | Targets | Cost | Numbers | Status |
|---|---|---|---|---|---|---|
| Basic | Pain, Brews Truth | One shot | one enemy | shared | 1.0, 1 hit | none |
| Light | Fractal, Exiles Fallacy | Five ricocheting shots | one enemy | shared | 1.56, 5 hits | none |
| Heavy | Qualitative Disclosure | One blast that exposes every enemy | all enemies | shared | 1.56, 1 hit | none |
| Ultimate | Sprouting Life Sculpts Earth | The whole enemy side is laid bare | all enemies | 115 | 1.7, 2 hits | `anaxa_sublimation`: defense -0.2, 2 turns, 1 stack, on all |

**Also:** weapon "Life Should Be Cast to Flames"; signature move "Prism of the Pupil"; assist "Stray Theorem"*; support "Great Performer"* (attack).
**Differs from Star Rail:** his skill bounces to random enemies, every hit adds a new weakness, enemies with five
weaknesses take 30% more and get the skill a second time for free. The ultimate also gives all weaknesses at once.
**Missing rules:** random bouncing hits; adding weaknesses; follow-up attacks; "deals more damage" to marked enemies.

## 6. Black Swan

**Role:** piles damage-each-turn marks on enemies.
**Data:** `blackswan`; wind; assassin; magical; catalyst; 870 / 145 / 50 / 102 / 120.

| Move | Name | What it does | Targets | Cost | Numbers | Status |
|---|---|---|---|---|---|---|
| Basic | Percipience, Silent Dawn | One card, one mark | one enemy | shared | 0.9, 1 hit | `blackswan_arcana`: 0.10 each turn per stack, 3 turns, 5 stacks, on picked |
| Light | Loom of Fate's Caprice | A fan of cards | one enemy | shared | 1.3, 3 hits | `blackswan_arcana` (same file) |
| Heavy | Decadence, False Twilight | One sweep that marks and opens all enemies | all enemies | shared | 1.3, 1 hit | `blackswan_arcana_all`: as above, on all; `blackswan_twilight`: defense -0.2, 3 turns, 1 stack, on all |
| Ultimate | Bliss of Otherworld's Embrace | Everyone is pulled into her reading | all enemies | 108 | 1.7, 2 hits | `blackswan_epiphany`: defense -0.2, 2 turns, 1 stack, on all |

**Also:** weapon "Reforged Remembrance"; signature move "From Facade to Verite"*; assist "Tarot Flick"*; support "Memokeeper"* (attack).
**Differs from Star Rail:** the mark (Arcana) stacks to 50, resets after ticking, spreads to neighbours, and counts
as wind, bleed, burn and shock at once. Her ultimate makes enemies take 25% more damage, here defense down.
**Missing rules:** "takes more damage" status; blast and spreading; a chance for a status to fail; extra marks
when an enemy already burns or bleeds.

## 7. Boothill

**Role:** duelist who drags one enemy into a shoot-out.
**Data:** `boothill`; earth; archer; physical; gun; 860 / 158 / 48 / 104 / 120.

Only one enemy in the game is weak to earth today, so he rarely breaks shields. The owner may want to add a second element.

| Move | Name | What it does | Targets | Cost | Numbers | Status |
|---|---|---|---|---|---|---|
| Basic | Skullcrush Spurs | A spinning spur kick | one enemy | shared | 1.0, 1 hit | none |
| Light | Fanning the Hammer | Five shots as fast as the gun goes | one enemy | shared | 1.56, 5 hits | none |
| Heavy | Sizzlin' Tango | One shot that calls the duel | one enemy | shared | 1.56, 1 hit | `boothill_standoff`: defense -0.25, 2 turns, on picked; `boothill_taunt`: taunt, 2 turns, on himself |
| Ultimate | Dust Devil's Sunset Rodeo | One enormous bullet that staggers | one enemy | 108 | 3.0, 1 hit | `boothill_dazed`: speed -0.3, 2 turns, on picked |

**Also:** weapon "Sailing Towards a Second Life"; signature move "Five Peas in a Pod"; assist "Quick Draw"*; support "Galaxy Ranger"* (attack).
**Differs from Star Rail:** the duel changes his basic for two turns and costs no turn; winning duels adds
"Pocket Trickshot" points that hit shields much harder. The ultimate adds an earth weakness and pushes the
enemy back 40% in the turn order.
**Missing rules:** pushing a turn back; adding a weakness; extra shield damage and break damage; timed stronger
state; his own counter; "takes more damage" status; a move that does not end the turn.

## 8. Bronya

**Role:** pure helper. Powers up one ally, or the whole squad.
**Data:** `bronya`; wind; ruler; physical; gun; 900 / 130 / 55 / 99 / 120.

| Move | Name | What it does | Targets | Cost | Numbers | Status |
|---|---|---|---|---|---|---|
| Basic | Windrider Bullet | One rifle shot, then she steps up | one enemy | shared | 1.0, 1 hit | `bronya_leading`: her speed +0.3, 1 turn, on herself |
| Light | Combat Redeployment | Clears one ally's bad status and sends them in | one ally | shared | cleanse 1 | `bronya_order`: attack +0.3, 1 turn; `bronya_haste`: speed +0.25, 1 turn; both on picked |
| Heavy | Banner of Command | A rallying call for the whole squad | all allies | shared | no damage | `bronya_banner`: attack +0.15, 2 turns, on all allies |
| Ultimate | The Belobog March | The army marches | all allies | 108 | no damage | `bronya_march`: attack +0.35, 2 turns, on all allies |

**Also:** weapon "But the Battle Isn't Over"; signature move "Supreme Guardian"*; assist "Silver Mane Shot"*; support "Command"* (attack).
**Differs from Star Rail:** her skill makes the ally act **immediately** and deal 66% more damage. The ultimate
also raises critical damage. After a basic her own turn comes 30% sooner.
**Missing rules:** act at once / move forward in the turn order; "deals more damage" status; critical-hit buffs.

## 9. Cyrene

**Role:** helper who buffs the squad and fills their ultimates.
**Data:** `cyrene`; ice; caster; magical; catalyst; 900 / 135 / 55 / 102 / 120.

| Move | Name | What it does | Targets | Cost | Numbers | Status |
|---|---|---|---|---|---|---|
| Basic | Lo, Hope Takes Flight! | One bright spark | one enemy | shared | 1.0, 1 hit | none |
| Light | Minuet of Blooms and Plumes | A shower of petals | one enemy | shared | 1.3, 4 hits | none |
| Heavy | Bloom, Elysium of Beyond | A blessed field over the squad | all allies | shared | no damage | `cyrene_elysium`: attack +0.2, 2 turns, on all allies |
| Ultimate | Verse, Vow | Her companion appears and everyone surges | all enemies + all allies | 120 | 1.7, 1 hit on enemies; +25 energy to all allies; +2 SP | none |

The content check will warn that light and heavy differ in damage. That is expected for a helper (Mash does it too).
**Also:** weapon "This Love, Forever"; signature move "To Love and Tomorrow"; assist "Little Note"*; support "Remembrance"* (attack).
**Differs from Star Rail:** she scales from max HP, fills her own "Recollection" meter from allies' actions, and
her ultimate (once per battle) summons Demiurge, triggers every teammate's ultimate and changes her basic. Her
field adds extra "true damage" (damage defense can't reduce). Much of her kit is special gifts for named characters; left out.
**Missing rules:** summons; her own counter; timed stronger state; "deals more damage" status; using an ally's
ultimate for them; once-per-battle limit; damage from max HP.

## 10. Feixiao

**Role:** single-enemy hunter with a many-hit ultimate.
**Data:** `feixiao`; wind; rider; physical; sword; 860 / 158 / 48 / 108 / 120.

| Move | Name | What it does | Targets | Cost | Numbers | Status |
|---|---|---|---|---|---|---|
| Basic | Boltsunder | One lunge | one enemy | shared | 1.0, 1 hit | none |
| Light | Thunderhunt | Quick pursuit slashes that fire her up | one enemy | shared | 1.56, 3 hits | `feixiao_hunt`: her attack +0.2, 2 turns, on herself |
| Heavy | Waraxe | One overhead chop | one enemy | shared | 1.56, 1 hit | none |
| Ultimate | Terrasplit | Six rushes and a finisher | one enemy | 108 | 3.0, weights 1,1,1,1,1,1,3 | none |

**Also:** weapon "I Venture Forth to Hunt"; signature move "Stormborn"; assist "Hunting Dash"*; support "Merlin's Claw"* (attack).
**Differs from Star Rail:** she attacks for free after teammates, her ultimate charges from team attacks (not
energy), ignores weakness when hitting shields, and picks its strikes by whether the enemy is broken.
**Missing rules:** follow-up attacks; a counter filled by allies' attacks; ignoring weakness; "deals more damage"
status; bonus against broken enemies.

## 11. Fu Xuan

**Role:** protector who shields the squad and draws the hits.
**Data:** `fuxuan`; arcane; shielder; magical; catalyst; 1200 / 110 / 95 / 100 / 120.

| Move | Name | What it does | Targets | Cost | Numbers | Status |
|---|---|---|---|---|---|---|
| Basic | Novaburst | One star | one enemy | shared | 0.9, 1 hit | none |
| Light | Known by Stars, Shown by Hearts | Guards the squad and takes the aim on herself | all allies | shared | no damage | `fuxuan_matrix`: defense +0.15, 3 turns, on all allies; `fuxuan_taunt`: taunt, 2 turns, on herself |
| Heavy | Of Fortune Comes Fate | A barrier over everyone | all allies | shared | no damage | `fuxuan_barrier`: shield 0.1 of each target's max HP, damage taken -0.18, 3 turns, all allies |
| Ultimate | Woes of Many Morphed to One | A falling star that also restores her | all enemies | 115 | 1.7, 1 hit; heal herself 0.25 of max HP | none |

**Also:** weapon "She Already Shut Her Eyes"; signature move "Omniscia"*; assist "Divination"*; support "Matrix of Prescience"* (defense).
**Differs from Star Rail:** she takes over 65% of teammates' damage, raises their max HP and critical chance,
cuts all damage 18% just by being there, heals herself when low, and hits from her max HP.
**Missing rules:** moving damage from one hero to another; always-on passives; critical-hit buffs; max HP buffs
during battle; a trigger at low HP; damage from max HP.

## 12. Jing Yuan

**Role:** general who hits every enemy and calls down lightning.
**Data:** `jingyuan`; lightning; lancer; physical; shield_spear; 880 / 155 / 52 / 99 / 120.

| Move | Name | What it does | Targets | Cost | Numbers | Status |
|---|---|---|---|---|---|---|
| Basic | Glistening Light | One glaive strike | one enemy | shared | 1.0, 1 hit | none |
| Light | Lightning-Lord | Five bolts from his spirit | one enemy | shared | 1.3, 5 hits | none |
| Heavy | Rifting Zenith | One sweeping slash | all enemies | shared | 1.3, 1 hit | none |
| Ultimate | Lightbringer | The spirit strikes the field and speeds him up | all enemies | 108 | 2.2, 3 hits | `jingyuan_surge`: his speed +0.2, 2 turns, on himself |

**Also:** weapon "Before Dawn"; signature move "Prana Extirpated"; assist "Arc Bolt"*; support "Divine Foresight"* (attack).
**Differs from Star Rail:** Lightning-Lord is a separate summon with its own place in the turn order; his skill and
ultimate give it more hits and speed, and it hits random enemies plus their neighbours.
**Missing rules:** summons; random hits; blast; his own counter.

## 13. Himeko, Nova form (`himekonova`)

**Role:** wide fire damage that also lifts the squad.
**Data:** `himekonova`; fire; rider; physical; sword; tag trailblazer; 880 / 158 / 50 / 101 / 120.

| Move | Name | What it does | Targets | Cost | Numbers | Status |
|---|---|---|---|---|---|---|
| Basic | Enkindle the First Lodestar | One strike | one enemy | shared | 1.0, 1 hit | none |
| Light | Hyperluminal Particle Beam | Three sweeps of her craft's beam | all enemies | shared | 1.2, 3 hits | none |
| Heavy | Orbital Annihilation Pulse | One shot from orbit | one + all | shared | 0.7 + 0.5 all, 1 hit | none |
| Ultimate | We, Too, Stride the Stars | Starblazer unloads; the squad takes heart | all enemies | 115 | 2.4, weights 1,1,1,1,1,3 | `himekonova_semaphore`: attack +0.2, 3 turns, on all allies |

**Also:** weapon "A Star That Lights the Night" (matched by its effect, not confirmed); signature move "Final Hit"; assist "Trailblaze, By Your Side"; support "Starcharter"* (attack).
**Differs from Star Rail:** her ally-buff is the skill "Upraise the Vanward Cresset" (+20% damage). Every ally gets
an extra "Assist Skill" button that calls her craft, and she banks "Source Energy". Her hits ignore weakness.
**Missing rules:** an extra button for allies; follow-up attacks; her own counter; "deals more damage" status;
critical-hit buffs; ignoring weakness; random hits; summons.

## 14. Rin Tohsaka (`tohsakarin`)

**Role:** jewel magician: strong area damage that hands SP back.
**Data:** `tohsakarin`; arcane; caster; magical; catalyst; tag magician; 870 / 158 / 48 / 103 / 120.

| Move | Name | What it does | Targets | Cost | Numbers | Status |
|---|---|---|---|---|---|---|
| Basic | Bajiquan | A martial-arts palm strike | one enemy | shared | 1.0, 1 hit | none |
| Light | Second Magic Experiment | Gems burst one after another | one + all | shared | 1.0 (3 hits) + 0.56 all (1 hit) | none |
| Heavy | Jeweled Sword Zelretch | One sweep of the jewel sword | one enemy | shared | 1.56, 1 hit | none |
| Ultimate | An Gal Ta Ki Gal Se | Everything she saved, at once | one + all | 115 | 2.1 + 0.9 all, 1 hit; +1 SP | `rin_exposed`: defense -0.2, 3 turns, on all |

**Also:** weapon "Flickering Stars" (matched by its effect, not confirmed); signature move "Conversion Charge"; assist "Gandr"*; support "Gem Magecraft"* (attack).
**Differs from Star Rail:** she collects "Gem Energy" whenever anyone spends or earns SP, and with enough of it her
skill burns through SP and jewels for many random hits. She has a joint free attack with Archer.
**Missing rules:** her own counter; spending a variable amount of SP; random hits; joint follow-up attacks;
"takes more damage" status; critical-hit buffs.

## 15. Lancer

**Role:** very fast spearman who finishes one enemy.
**Not a Star Rail hero.** He is a story-only character there with no moves, so this kit comes from Fate/stay night.
**Data:** `lancer`; wind; lancer; physical; shield_spear; tag servant; 870 / 155 / 48 / 108 / 120.

| Move | Name | What it does | Targets | Cost | Numbers | Status |
|---|---|---|---|---|---|---|
| Basic | Spear Thrust* | One straight thrust | one enemy | shared | 1.0, 1 hit | none |
| Light | Hundred Thrusts* | A blur of stabs | one enemy | shared | 1.56, 5 hits | none |
| Heavy | Rune of Ansuz | A rune of fire erupts | all enemies | shared | 1.56, 1 hit, move element fire | none |
| Ultimate | Gae Bolg | The cursed spear that always finds the heart | one enemy | 108 | 3.0, 1 hit | `lancer_cursed_wound`: defense -0.25, 3 turns, on picked |

**Also:** weapon "Gae Bolg"; signature move "Soaring Spear of Death"*; assist "Red Flash"*; support "Battle Continuation"* (max HP).
**Differs from the story:** the spear cannot miss and leaves a wound that will not heal; he also survives blows
that should kill him.
**Missing rules:** blocking healing; surviving a killing blow.

## 16. Blade, second version (`mortenaxblade`)

**Role:** tough front-liner who pulls aim and weakens every enemy.
**Data:** `mortenaxblade`; fire; avenger; physical; sword; tag swordsman; 960 / 140 / 60 / 100 / 120.

| Move | Name | What it does | Targets | Cost | Numbers | Status |
|---|---|---|---|---|---|---|
| Basic | A Broken Blade Still Slays | One cut that dares them to hit back | one enemy | shared | 1.0, 1 hit | `mortenax_taunt`: taunt, 1 turn, on himself |
| Light | A Rain of Blades Seals Fate | Blades rain on all of them | all enemies | shared | 1.2, 4 hits | none |
| Heavy | A Tempered Blade Severs Souls | One heavy cleave | one enemy | shared | 1.2, 1 hit | `mortenax_taunt` (same file) |
| Ultimate | Fornax Ex Corpore | Chains of fire bind the field and feed him | all enemies | 115 | 1.7, 2 hits | `mortenax_balefire`: defense -0.3, 2 turns, on all; `mortenax_fury`: his attack +0.3, 2 turns, on himself |

**Also:** weapon "Reforged in Hellfire" (matched by its effect, not confirmed); signature move "Tenax Per Ignem"; assist "Ember Edge"*; support "Blade's Reach"* (max HP).
**Differs from Star Rail:** he pays HP and scales from max HP. After the ultimate a timed state unlocks his skill,
a new basic and a second ultimate, he survives one killing blow, and allies' attacks charge extra free skills.
**Missing rules:** paying HP; damage from max HP; timed stronger state; surviving a killing blow; follow-up
attacks; his own counter; "takes more damage" status; critical-hit buffs.

## 17. Silver Wolf, second version (`silverwolf999`)

**Role:** gamer mode. Many hits on everyone, hands back SP.
**Data:** `silverwolf999`; cosmic; foreigner; magical; catalyst; 860 / 155 / 48 / 104 / 120.

| Move | Name | What it does | Targets | Cost | Numbers | Status |
|---|---|---|---|---|---|---|
| Basic | One Punch! | One punch | one enemy | shared | 1.0, 1 hit | none |
| Light | Trigger Happy | Sprays the whole field | all enemies | shared | 1.2, 4 hits | none |
| Heavy | Big Flipping Sword | One giant pixel sword, hardest on the target | one + all | shared | 0.7 + 0.5 all, 1 hit | none |
| Ultimate | God Mode: ON! | A speed-run combo across everyone | all enemies | 108 | 2.4, 6 hits; +2 SP | `silverwolf999_godmode`: her speed +0.3, 2 turns, on herself |

**Also:** weapon "Welcome to the Cosmic City" (matched by its effect, not confirmed); signature move "Bonus Stage"*; assist "Loot Drop"*; support "Faces of Elation"* (attack).
**Differs from Star Rail:** she fills a "Hidden MMR" meter that raises critical chance. God Mode moves her turn up,
swaps in a 100-hit basic for three uses, and random "loot box" effects fire when allies spend SP.
**Missing rules:** her own counter; timed stronger state; act again at once; random effects and random hits;
critical-hit buffs.

---

## Missing rules, by how many heroes need them

| Missing rule, in plain words | Heroes | Which ones |
|---|---|---|
| A "deals more damage" or "takes more damage" status (defense down stands in) | 11 | Himeko, Blade, Anaxa, Black Swan, Boothill, Bronya, Cyrene, Feixiao, Himeko Nova, Rin, Blade 2 |
| A hero's own counter, filled by events, that unlocks or powers something | 11 | Himeko, Jingliu, Blade, Boothill, Cyrene, Feixiao, Jing Yuan, Himeko Nova, Rin, Blade 2, Silver Wolf 2 |
| Follow-up attacks: a free hit when something happens | 7 | Himeko, Blade, Anaxa, Feixiao, Himeko Nova, Rin, Blade 2 |
| Critical-hit chance or damage buffs | 7 | Jingliu, Bronya, Fu Xuan, Himeko Nova, Rin, Blade 2, Silver Wolf 2 |
| Stronger moves for a few turns (today a change lasts the whole battle) | 6 | Jingliu, Blade, Boothill, Cyrene, Blade 2, Silver Wolf 2 |
| Random targets or bouncing hits | 5 | Anaxa, Jing Yuan, Himeko Nova, Rin, Silver Wolf 2 |
| Blast: hit the target and its neighbours (splash stands in) | 5 | Himeko, Jingliu, Blade, Black Swan, Jing Yuan |
| Paying HP, or damage that grows with HP | 5 | Jingliu, Blade, Cyrene, Fu Xuan, Blade 2 |
| Adding a weakness, or ignoring weakness | 5 | Silver Wolf, Anaxa, Boothill, Feixiao, Himeko Nova |
| Moving a turn forward or back | 4 | Jingliu, Bronya, Boothill, Silver Wolf 2 |
| Summons that act on their own | 3 | Cyrene, Jing Yuan, Himeko Nova |
| A chance for a status to fail | 3 | Himeko, Silver Wolf, Black Swan |
| Surviving a killing blow | 2 | Lancer, Blade 2 |

Not counted: every Star Rail hero also has a "technique", an opening trick used before the battle starts.
The game has nothing for that, and these specs leave them out.

**Suggested first to build:** the "deals more / takes more damage" status. It is one new kind of status, it helps
11 of the 17, and nothing else has to change. Follow-up attacks come second: fewer heroes, but it is what makes
several of them feel like themselves.

## Where the real kits came from

Names and level-10 effects (level 6 for basic attacks) come from the public data set
<https://github.com/Mar-7th/StarRailRes> (`index_new/en/character_skills.json` and `light_cones.json`), which mirrors
the game's own text. Some heroes have an older and a newer version of their kit there; the older one was used.
Lancer being a story-only character comes from the public wiki page <https://honkai-star-rail.fandom.com/wiki/Lancer>,
seen through a web search.
