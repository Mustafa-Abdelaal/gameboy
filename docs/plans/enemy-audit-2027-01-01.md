# Enemy audit: what every enemy shows, and what to build next

> **Read this first**
> 1. 10 of the 13 enemies in a run have no effects of their own, and tonight's new shared effects do not reach any enemy. Three files would need one extra line each.
> 2. Two of the three bosses (Cocolia and the Overlord) walk in with no arrival movement, never warn before a big attack, and gain no new move halfway.
> 3. Nobody looked at pictures or listened to sounds for this audit. It says what the files ask for, not how it looks.

Made on 1 January 2027 from the main version (commit `59f6b00e`, which already has tonight's new hit reaction).

## Words used here

- **Clip**: one recorded body movement, such as an attack, being hit or falling.
- **Effect**: any light, spark, smoke or crack drawn on top of the fighters.
- **Timeline**: the file that says what happens at which moment of a move. Some moves have their own, others share one.
- **Shared recipe**: tonight's new ready-made effects for basic, light and heavy moves. A move gets them only when its timeline asks.
- **Warned attack** (also "telegraph"): the enemy shows a big attack one turn early, so the player can answer it.
- **Entrance**: the movement an enemy makes when it arrives.
- **Stagger**: the dazed state after an enemy's shield layers are broken.
- **Phase**: a stage of a boss fight. Ours have two; the second starts at half health.
- **Stop**: one point on the run's map. A Normal run passes about nine, and about five or six of them are ordinary fights.

## How this was counted

**Counted by script**, from the files in `content/`: moves, clips, effects, sounds, entrances and defeat clips. Every attack clip named here was also found by name in that enemy's own clip file.

**Simulated**: how often each enemy is met. A small script copied the map rules from `game/run/run_map.gd` and walked 20,000 Normal runs with random choices. A real player picks a path on purpose, so the numbers are a guide.

**Judged from names and numbers only**: which body is heavy, has four legs or floats, and whether an attack looks like a shot or a swing.

**Not checked**: pictures, films, how any sound sounds, and whether the blow lands at the right moment of a clip.

## 1. Every enemy, most met first

All 13 use their own Star Rail model and their own Star Rail clips. No two moves of one enemy share an attack clip.

"Per run" is how many of them stand in front of you in one Normal run, on average. "Seen in" is the share of runs where you meet at least one.

### How often, and what they show

| Enemy | Per run | Seen in | Moves | Own effects | Attack sounds |
|---|---|---|---|---|---|
| Silvermane Lieutenant | 2.0 | 88% | 3 | none | own, 1 swing sound for 3 moves |
| Voidranger: Reaver | 2.0 | 88% | 3 | all 3 | made by us, plus voice |
| Voidranger: Distorter | 2.0 | 88% | 3 | all 3 | made by us, plus voice |
| Borisin Hunter | 2.0 | 88% | 2 | none | own swing, borrowed hit |
| Silvermane Soldier | 0.9 | 60% | 3 | none | own |
| Dreamland Figure | 0.9 | 60% | 3 | none | own |
| Claymore Guard | 0.9 | 60% | 3 | none | own |
| Automaton Grizzly | 0.9 | 60% | 3 | none | own |
| Voidranger: Trampler | 0.9 | 60% | 3 | none | own |
| Borisin Chieftain | 0.9 | 60% | 3 | none | own swing, borrowed hit |
| Flame Reaver (boss) | 0.33 | 33% | 5 | all 5 | own, plus voice |
| Cocolia (boss) | 0.33 | 33% | 3 | none | own |
| Overlord (boss) | 0.33 | 33% | 3 | none | own |

The first four appear from the first stop. The next six only join from the third. Within each group the chance is equal; small differences in the simulation are luck.

The endless mode draws from all 13. Three hand-written fights also use some of them: the golden battle (Reaver, Distorter, Flame Reaver), the bog ambush (Claymore Guard, Silvermane Soldier) and a five-enemy fight (Reaver, Distorter, Claymore Guard, Silvermane Soldier).

**Two more exist outside the run.** Time Eater has three phases but no clips and no sounds; code moves its body, and no fight uses it. The training dummy only stands in the practice room.

### Moves and the clip each one plays

Clip names are the ones from Star Rail. All start with `Ani_`.

| Enemy | Move and clip |
|---|---|
| Lieutenant | Shot `Skill01`, Heavy Shell `Skill02`, Volley `Skill03` |
| Reaver | Horned Strike `Skill01`, Shattering Blow `Skill02`, Sweeping Rend `Skill03` |
| Distorter | Silver Strike `Skill01`, Shattering Blow `Skill03`, Sweeping Rend `Skill04` |
| Borisin Hunter | Rake `Skill01`, Pounce `Skill02` |
| Silvermane Soldier | Halberd Cut `Skill01`, Guard Breaker `Skill02`, Rallying Charge `Skill03` |
| Dreamland Figure | Flick `Skill01`, Burst `Skill02`, Trick `Skill03` |
| Claymore Guard | Cleave `Skill01`, Great Cleave `Skill02`, Whirl `Skill03` |
| Automaton Grizzly | Claw Swing `Skill01`, Crushing Blow `Skill02`, Missile Burst `Skill03` |
| Trampler | Lance `Skill01`, Trample `Skill02`, Void Charge `Skill03` |
| Chieftain | Maul `Skill01`, Rending Leap `Skill02`, Blood Howl `Skill03` |
| Flame Reaver | Cinder Reap `Skill01`, Ashen Sweep `Skill02`, Dirge of Embers `Skill03`, Falling Pyre `Skill06C`, Sunken Star `Skill05_Attack` |
| Cocolia | Ice Lance `Skill01`, Frost Judgement `Skill02`, Eternal Winter `Skill04` |
| Overlord | Cleave `Skill01`, Ruin `Skill04`, Cataclysm `Skill07` |

### Arriving, being hit and falling

Everyone has an idle clip, a hit clip and a defeat clip. The gaps are smaller things.

| Enemy | Entrance | Hit clips | Second defeat clip | Own defeat effect |
|---|---|---|---|---|
| Reaver | yes | from 4 sides | yes | yes |
| Distorter | yes | from 4 sides | yes | yes |
| Lieutenant | yes | light, heavy | yes | no |
| Borisin Hunter | yes | light, heavy | yes | no |
| Silvermane Soldier | yes | light, heavy | yes | no |
| Dreamland Figure | yes | light, heavy | no | no |
| Claymore Guard | yes | light, heavy | no | no |
| Automaton Grizzly | yes | light, heavy | no | no |
| Trampler | yes | light, heavy | no | no |
| Chieftain | yes | light, heavy | no | no |
| Flame Reaver | yes | from 4 sides | no | yes |
| Cocolia | **no** | light, heavy | no | no |
| Overlord | **no** | one for both | no | no |

- The second defeat clip is the one where a strong last blow throws the body away.
- All ten enemies without a defeat effect still dissolve when they die. They all do it the same way.
- The Overlord also has no clip for getting up after a stagger.
- All eight ordinary enemies with only "light, heavy" have left and right hit clips in our raw Star Rail export. So does Cocolia. They were not brought into the game.

### Why tonight's shared effects miss the enemies

An enemy move without its own timeline uses one of three shared enemy timelines: close attack, ranged attack or area attack. None of the three asks for the shared recipe. The switch (`weight_recipe = true`) is only in the heroes' timelines.

So these ten enemies show the plain default hit: a small star, a ring, a white flash and a push. There is nothing around the attacker.

Turning it on looks like one line in each of these files in `content/presentation/timelines/`:

- `enemy_melee.tres`
- `enemy_ranged.tres`
- `enemy_area.tres`

Today only the first one matters, because all ten enemies without their own timelines use close attacks only. The ranged one starts to matter after job 3 in the plan.

One catch: no enemy or enemy move names an element that the recipe can read, so all of them would glow in the same pale default colour. Each look file in `content/skins/` can name its own colour with the existing `recipe_palette` setting.

## 2. What the player sees most, and its weakest part

Weakest part is judged from the files. Nobody has looked.

| Rank | Enemy | Weakest part |
|---|---|---|
| 1 | Silvermane Lieutenant | Runs up close to "shoot" |
| 2 | Borisin Hunter | Only two moves, no effects |
| 3 | Distorter | Nothing big missing |
| 4 | Reaver | Nothing big missing |
| 5 | Dreamland Figure | A caster that runs up close |
| 6 | Borisin Chieftain | Borrowed hit and hurt sounds |
| 7 | Automaton Grizzly | Its missile attack is a close attack |
| 8 | Trampler | No effects on a charge |
| 9 | Claymore Guard | No effects on big swings |
| 10 | Silvermane Soldier | No effects; "Rallying" rallies nobody |

Ranks 1 to 4 are met equally often, and so are 5 to 10. Inside a group the weakest comes first.

**The gunner who does not shoot.** All three Lieutenant moves (Shot, Heavy Shell, Volley) are marked as close attacks. The game therefore plays the close-attack timeline, which moves the body to the hero first. The same is true of every Dreamland Figure move, all three of Cocolia's ice spells and the Grizzly's Missile Burst. A ready timeline for ranged enemies exists; of the run's 13 enemies, none uses it.

**The borrowed sounds cannot simply be fetched.** Hunter, Chieftain, Dreamland Figure and the Overlord play some of the small Reaver's sounds. `docs/assets/shared-enemies.md` says an earlier search found no such sounds for them in the game files. They need a made or better-matched sound.

## 3. The bosses

Every boss already gets the same frame: a warning card, boss music, a camera move and a health bar that slides in. No boss calls helpers. The rules can already do it, but no boss's file asks for it.

| | Flame Reaver | Cocolia | Overlord |
|---|---|---|---|
| Health | 2800 | 4000 | 4200 |
| Moves, phase 1 and 2 | new set | same three | same three |
| Phase change clip | yes | no | no |
| Warned attack | yes | no | no |
| Own effects | yes | no | no |
| Entrance clip | yes | no | no |
| Defeat sound | own | own | small Reaver's |
| Defeat effect | own | no | no |

- **Flame Reaver** is the finished one. His big attack, Falling Pyre, is announced a turn early, and enough damage in between cancels it. He is the model for the other two.
- **Cocolia** gets 20% stronger and 15% faster at half health. Nothing else changes, so the player sees a name and no new danger.
- **Overlord** is the barest. A light tap and a heavy blow play the same big hit clip, and he dies with a small enemy's sound. In the files he is called a boss, but he shows less than an ordinary Reaver.

### Their missing clips are already on this PC

The raw Star Rail export in `inbox/hsr_enemies_run/` holds clips the game does not use yet:

- **Cocolia**: `Skill06`, `Skill08` to `Skill12`, including two with their own recorded camera (`Skill09_Camera`, `Skill11_Camera`).
- **Overlord**: `Skill10` to `Skill14`, and smaller hit clips for his left, middle and right parts (`Hit_PartL`, `Hit_PartM`, `Hit_PartR`). That answers the open queue item about an ordinary hit clip for him: candidates exist.
- **Chieftain**: a phase change, a rage clip and two more attacks. He could become a boss or a stronger "elite" version.

Neither Cocolia nor the Overlord has a clip named "Appear". One of the unused clips may fit as an entrance; someone must look.

### What a Star Rail boss has that ours lack

From general knowledge of the game, not from a film watched for this audit.

- **A phase you can see**: the boss stops, changes pose, light or weapon, and the arena reacts. Only Flame Reaver does this.
- **New moves in the new phase**: the second half plays differently. Only Flame Reaver does this.
- **A warned big attack**: the boss holds a charging pose, and the player shields, heals or breaks it. Only Flame Reaver does this.
- **Helpers**: small enemies the boss calls in, which change who you should hit first. None of ours do this.
- **Attacks on the whole team**: these make healing and shields matter. All of Cocolia's and the Overlord's attacks hit one hero.
- **An arrival and a death worth watching**: a short scene for each. Ours share one camera move and one slow-motion ending.

## 4. Big bodies and the new hit reaction

Tonight's reaction shoves and tilts the victim. These are the largest values, in `content/presentation/feedback.tres`:

| Blow | Push | Tilt |
|---|---|---|
| Light | 0.35 m | 9 degrees |
| Heavy | 0.8 m | 20 degrees |
| Critical | 1.0 m | 24 degrees |
| Ultimate | 1.25 m | 26 degrees |
| Killing blow | 1.7 m | 28 degrees |

Basic attacks use 55% of this, and early blows of a multi-hit move use 40%.

**The problem.** The push is in real metres and is the same for every body. The tilt turns the body about its feet, so a taller body's head travels further. A 4 metre boss tilted 26 degrees moves its head about 1.8 m; a 1.7 m human moves it about 0.75 m.

### Who should not take the full amount

Judged from names, model files and numbers. The height is the resting model's, weapon and wings included, so it can be too high.

| Enemy | Model height | Why | Suggested share |
|---|---|---|---|
| Overlord | about 4.0 m | giant, marked huge | push 0.15, tilt 0.1 |
| Cocolia | about 4.1 m | giant, marked huge | push 0.2, tilt 0.2 |
| Flame Reaver | not worked out | marked huge | push 0.4, tilt 0.4 |
| Automaton Grizzly | about 3.1 m | heavy machine | push 0.3, tilt 0.25 |
| Trampler | about 2.9 m | four legs | push 0.5, tilt 0.25 |
| Chieftain | up to 5.4 m | very large beast | push 0.4, tilt 0.4 |
| Claymore Guard | up to 3.5 m | heavy armour | push 0.6, tilt 0.6 |
| Distorter | about 2.0 m | may float | look first |

The shares are starting guesses. The heights assume the normal model scale for everyone without a scale of their own.

### Can data alone fix it?

**No.** `feedback.tres` has one set of numbers for everybody. Two existing settings look right but do something else:

- `poise` only chooses which hit clip plays. It does not change the push.
- `size_class` (normal or huge) only keeps a huge body from being thrown into the air. Of the run's enemies, only the three bosses are marked huge.

The smallest fix is two new numbers on each enemy, a push share and a tilt share, both 1.0 when not set. The function that does the shove (`react()` in `game/battle/combatant_view.gd`) already takes a strength, but that one value would scale push and tilt together. Two shares are better, because a four-legged body may slide but should not tip over.

Marking the Grizzly or Chieftain "huge" instead is not a free switch: it also changes how moves that launch the target treat them.

## 5. Plan for the next three sessions

Ordered by what the player notices most per hour. **Data only** means content files and no code. Hours are rough guesses for one helper including checks, not measurements.

### Session one: every fight looks better

1. **Turn the shared effects on for enemies.**
   - What: add the switch to the three shared enemy timelines. Give the ten enemies without own effects a fitting colour.
   - Files: `enemy_melee.tres`, `enemy_ranged.tres`, `enemy_area.tres` in `content/presentation/timelines/`, and ten `content/skins/*_default.tres`.
   - Also: one test lists exactly which timelines may ask for the recipe (`SHEETS` in `tests/unit/battle/test_weight_recipes.gd`). Add the three names there, or it fails.
   - Who: Sonnet, data plus that one test list. From reading the code, the recipe should work for an enemy attacker too, but nobody has run it. If the effects do not show, stop and pass it to Opus.
   - Check: content check, `test_battle_scene.gd`, `test_weight_recipes.gd`, and a still strip (a row of pictures from one move) of one basic and one heavy move for the Lieutenant, Hunter and Grizzly.
   - Hours: 1.5.
2. **Make big bodies heavy.**
   - What: add the push and tilt shares, then fill them in from the table above.
   - Files: `game/content_types/enemy_data.gd`, `react()` in `combatant_view.gd`, its call in `battle.gd`, the content check, eight enemy files.
   - Who: Opus, shared battle code.
   - Check: a test that an enemy with share 0 stays put and that a hero moves as before. Stills of an ultimate hitting the Overlord, Grizzly, Trampler and Reaver.
   - Hours: 2.
3. **Let the shooters and casters stay back.**
   - What: mark the moves of the Lieutenant, Dreamland Figure and Cocolia, and the Grizzly's Missile Burst, as ranged.
   - Files: ten files in `content/moves/`.
   - Who: Sonnet, data only. First look at each clip: a move that really swings a weapon stays close.
   - Check: content check, the run-enemy test, and a still strip per move. Look for a visible shot; if nothing flies, add one from the shared effects.
   - Hours: 2.

### Session two: Cocolia and the Overlord become bosses

4. **Look at the unused boss clips.**
   - What: make one picture sheet per unused clip of both bosses. Choose an entrance, a charging pose, a phase change and new attacks.
   - Who: Sonnet for the sheets, Opus for the choice.
   - Check: the sheets, with a one-line verdict per clip.
   - Hours: 1.5.
5. **Give the Overlord proper hits and an arrival.**
   - What: bring in one small hit clip and the chosen entrance. Replace the small Reaver's death and hurt sounds.
   - Files: `assets/characters/aml_boss/`, `content/skins/aml_boss_default.tres`.
   - Who: Sonnet.
   - Check: stills of a light hit, a heavy hit, the arrival and the death. The owner listens to the new sounds.
   - Hours: 2.
6. **Give both bosses a warned attack and a real second phase.**
   - What: each gets one announced big attack, one attack on the whole team and one move that only the second phase has.
   - Files: `content/enemies/cocolia.tres`, `content/enemies/aml_boss.tres`, new files in `content/moves/`. Copy the shape of Flame Reaver's file.
   - Who: Opus, because it changes the balance and needs clips that match.
   - Check: content check, run-enemy tests, a balance run, and stills of the warning and of the phase change.
   - Hours: 4.

### Session three: the finish

7. **Cocolia's own ice effects.** Three moves plus the big attack, matched to Star Rail film. Opus. Check: still strips next to the reference. Hours: 4.
8. **The Overlord's own effects.** The same, in dark violet. Opus. Hours: 4.
9. **Lieutenant and Hunter: one own effect per move.** A muzzle flash and a shell burst; claw marks. They are met in 88% of runs. Sonnet, built from existing effects. Check: one still strip per move. Hours: 2.
10. **A third move for the Hunter.** His raw export has only two attack clips plus a set of throw clips, so look at those first. Sonnet. Check: content check and a still strip. Hours: 1.5.
11. **Side hit clips.** Bring in the left and right hit clips for the eight ordinary enemies that lack them, and for Cocolia. Sonnet. Check: a still of a hit from each side. Hours: 2.

### Leave for later

- **More enemies.** The queue already has "Present Inebriated in Revelry" ready to add. A new enemy helps variety, but jobs 1 to 3 improve nearly every fight.
- **Helpers called by a boss.** The battle rules can already do it (a phase can name the helpers and how many), so it may need data only. It makes those fights harder, so try it after job 6. Nobody has tested how it looks.
- **Time Eater.** He has no clips, and no fight uses him.

## In one sentence

Turn the shared effects on for enemies first, stop the giants from tipping over second, and then make Cocolia and the Overlord feel as finished as Flame Reaver.
