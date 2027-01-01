# Effects audit: which move shows what, and what to build next

> **Read this first**
> 1. 23 of the 34 heroes have no effects of their own on any move. 27 of 136 moves stay bare even after tonight's work is joined.
> 2. Cheapest big win: switch the new shared effects on for 23 of those bare or nearly bare moves. It is one line in each move's file.
> 3. Nobody looked at pictures for this audit. It says what the files ask for, not how it looks on screen.

Made on 1 January 2027 from the main version plus seven pieces of work that are finished or nearly finished but not joined yet.

## Words used here

- **Effect** (also "VFX"): any light, spark, smoke or crack that is drawn on top of the heroes.
- **Particle**: one tiny picture, such as a spark. An effect throws out dozens of them.
- **Timeline**: the file that says what happens at which moment of a move. Some moves have their own, others share one.
- **Cue**: one line in a timeline, such as "shake the camera now".
- **Shared recipe**: a new ready-made set of effects for basic, light, heavy and ultimate moves. A move gets it when its timeline asks for it.
- **Ready-made effect**: one building block, such as "dust puff", that any move can use in any colour.
- **Hit-stop**: the picture freezes for a few frames when a blow lands, so the blow feels heavy.
- **Shader**: a small program that decides how a surface is drawn, for example glowing or wavy.
- **Decal**: a picture stuck onto the floor or a wall, such as a burn mark.
- **Swing trail**: the ribbon of light a weapon leaves behind it.

The five moments of a move:

| Moment | What the player should see |
|---|---|
| Load | Power gathers before the blow |
| Fire | The flash when the blow or shot leaves the hand |
| Fly | What crosses the gap to the enemy |
| Hit | The burst on the enemy |
| Settle | What stays after: dust, embers, cracks |

## How this was counted

**Counted by a script** (it read the hero, outfit, move, timeline and effect files):
- the table below, the totals and the list of heroes with nothing;
- effects that belong to the move. An effect that repeats on every hit counts once.

**Judged by reading**, so it can be wrong in places:
- Which moment an effect belongs to. The script goes by the effect's name and its start time. Hand-made "fire" effects are the easiest to miss.
- The missing-pieces list and the plan.

**Not counted in the table:**
- Every normal hit already gets a small default star, ring, flash and push, for every hero. So "nothing" means "nothing beyond that default".
- Most ultimates on the shared timeline also get a simple glow and a simple burst.
- Full-screen splash pictures, backdrops, and the spirit fighters ("Stands") of the JoJo heroes. A Stand is a model, not an effect.

All 34 heroes have a model, so the script found no hidden ones.
Shirou is listed with the light attack and ultimate he unlocks during the fight. His stronger second basic attack is not in the table.

## The totals

| State of a move, once tonight's work is joined | Moves |
|---|---|
| Has effects of its own | 39 |
| Only the shared recipe | 70 |
| Nothing | 27 |
| **All moves** | **136** |

- Before tonight's work, 98 of the 136 moves had nothing of their own. That fits what you saw when you played.
- Only 7 moves have something in all five moments.
- "Fly" is the emptiest moment: 104 of 136 moves show nothing there. The shared recipe has no "fly" part at all. A punch or a sword cut doesn't always need one, but a shot does.

## Every hero, move by move

How to read a cell:
- A number: that many effects of its own.
- `*`: some of them come from tonight's work that is not joined yet.
- `S`: only the shared recipe, also not joined yet.
- `-`: nothing.

"Stop, shake" says whether the move's timeline has hit-stop, camera shake or both. "Camera" says whether the camera moves come from the hero's own timeline or the shared one. "Sound" means a hit sound chosen for that move, not the general one.

| Hero | Move | Load | Fire | Fly | Hit | Settle | Stop, shake | Camera | Sound | Trail |
|---|---|---|---|---|---|---|---|---|---|---|
| Acheron | basic | - | S | - | S | - | both | shared | yes | yes |
|  | light | S | S | - | S | S | both | shared | yes | yes |
|  | heavy | S | S | - | S | S | both | shared | yes | yes |
|  | ultimate | - | - | - | - | - | stop | own | yes | - |
| Alice | basic | 2 * | - | 1 | 4 * | 1 | both | own | yes | - |
|  | light | 5 * | 1 * | 1 | 6 * | 3 | both | own | yes | - |
|  | heavy | 4 * | 1 * | - | 3 | 7 * | both | own | yes | - |
|  | ultimate | 6 | - | 12 | 9 * | 7 | shake | own | yes | - |
| Archer | basic | - | - | 3 | 3 | 3 | both | own | yes | yes |
|  | light | 4 | 2 | 2 | 3 | 1 | both | own | yes | yes |
|  | heavy | 3 | 1 | 2 | 2 | 1 | both | own | yes | yes |
|  | ultimate | 3 | 1 | 5 | 5 | 2 | both | own | yes | yes |
| DIO | basic | - | - | - | - | - | both | own | yes | - |
|  | light | - | - | - | - | - | both | own | yes | - |
|  | heavy | - | - | - | - | - | both | own | yes | - |
|  | ultimate | - | - | - | - | - | both | own | yes | - |
| Gilgamesh | basic | - | S | - | S | - | both | shared | yes | - |
|  | light | S | S | - | S | S | both | shared | yes | - |
|  | heavy | S | S | - | S | S | both | shared | yes | - |
|  | ultimate | - | - | - | - | - | stop | shared | - | - |
| Gintoki | basic | - | - | 2 | 2 | - | both | own | yes | yes |
|  | light | 1 | 1 | 2 | 4 | - | both | own | yes | yes |
|  | heavy | - | 1 | 4 | 4 | 1 | both | own | yes | yes |
|  | ultimate | 1 | 3 | 3 | 2 | 4 | shake | own | yes | yes |
| Giorno | basic | - | - | - | - | - | both | own | yes | - |
|  | light | - | - | - | - | - | both | own | yes | - |
|  | heavy | - | - | - | - | - | - | - | - | - |
|  | ultimate | - | - | - | - | - | both | own | yes | - |
| Hashirama Senju | basic | - | S | - | S | - | both | shared | yes | - |
|  | light | S | S | - | S | S | both | shared | yes | - |
|  | heavy | S | S | - | S | S | both | shared | yes | - |
|  | ultimate | - | - | - | - | - | stop | shared | yes | - |
| Himeko | basic | - | S | - | S | - | both | shared | yes | - |
|  | light | S | S | - | S | S | both | shared | yes | - |
|  | heavy | S | S | - | S | S | both | shared | yes | - |
|  | ultimate | S | S | - | S | S | stop | shared | yes | - |
| Jingliu | basic | - | S | - | S | - | both | shared | yes | yes |
|  | light | S | S | - | S | S | both | shared | yes | yes |
|  | heavy | S | S | - | S | S | both | shared | yes | yes |
|  | ultimate | S | S | - | S | S | stop | shared | yes | - |
| Jiraiya (Sage Mode) | basic | - | S | - | S | - | both | shared | yes | - |
|  | light | S | S | - | S | S | both | shared | yes | - |
|  | heavy | S | S | - | S | S | both | shared | yes | - |
|  | ultimate | - | - | - | - | - | stop | shared | yes | - |
| Jolyne Cujoh | basic | - | - | - | - | - | both | own | yes | - |
|  | light | - | - | - | - | - | both | own | yes | - |
|  | heavy | - | - | - | - | - | both | own | yes | - |
|  | ultimate | - | - | - | - | - | stop | shared | yes | - |
| Joseph Joestar | basic | - | S | - | S | - | both | shared | yes | - |
|  | light | S | S | - | S | S | both | shared | yes | - |
|  | heavy | S | S | - | S | S | both | shared | yes | - |
|  | ultimate | - | - | - | - | - | stop | shared | yes | - |
| Josuke Higashikata | basic | - | - | - | - | - | both | own | yes | - |
|  | light | - | - | - | - | - | both | own | yes | - |
|  | heavy | - | - | - | - | - | both | own | yes | - |
|  | ultimate | S | S | - | S | S | stop | shared | yes | - |
| Jotaro | basic | - | - | - | - | - | both | own | yes | - |
|  | light | - | - | 1 | 5 | - | both | own | yes | - |
|  | heavy | - | - | 1 | 1 | - | both | own | yes | - |
|  | ultimate | 1 | - | 9 | 12 | 3 | stop | own | yes | yes |
| Kafka | basic | - | S | - | S | - | both | shared | yes | yes |
|  | light | S | S | - | S | S | both | shared | yes | yes |
|  | heavy | S | S | - | S | S | both | shared | yes | yes |
|  | ultimate | - | - | - | - | - | stop | own | yes | - |
| Kenshiro | basic | - | S | - | S | - | both | shared | yes | - |
|  | light | S | S | - | S | S | both | shared | yes | - |
|  | heavy | S | S | - | S | S | both | shared | yes | - |
|  | ultimate | S | S | - | S | S | stop | shared | yes | - |
| Kiana | basic | - | S | - | S | - | both | shared | yes | - |
|  | light | S | S | - | S | S | both | shared | - | - |
|  | heavy | S | S | - | S | S | both | shared | - | - |
|  | ultimate | S | S | - | S | S | stop | shared | yes | - |
| Kurama | basic | - | - | - | - | - | - | - | yes | - |
|  | light | S | S | - | S | S | both | shared | yes | - |
|  | heavy | S | S | - | S | S | both | shared | yes | - |
|  | ultimate | S | S | - | S | S | stop | shared | yes | - |
| Lancer | basic | - | S | - | S | - | both | shared | yes | - |
|  | light | S | S | - | S | S | both | shared | yes | - |
|  | heavy | S | S | - | S | S | both | shared | yes | - |
|  | ultimate | S | S | - | S | S | stop | shared | yes | - |
| Madara | basic | - | 1 * | 3 | 1 | 1 | both | own | yes | - |
|  | light | 3 * | - | 1 | 3 * | 1 * | both | own | yes | - |
|  | heavy | 6 * | - | 4 | 11 * | 19 * | both | own | yes | yes |
|  | ultimate | 1 * | - | - | 2 * | - | both | own | yes | - |
| Mash | basic | 1 | - | 1 | 1 | 1 | both | own | yes | - |
|  | light | 2 | - | 2 | 2 | 2 | both | own | yes | yes |
|  | heavy | 2 | - | 1 | - | - | shake | own | - | - |
|  | ultimate | 1 | - | - | 1 | - | - | own | - | - |
| Minato Namikaze | basic | - | S | - | S | - | both | shared | yes | - |
|  | light | S | S | - | S | S | both | shared | yes | - |
|  | heavy | S | S | - | S | S | both | shared | yes | - |
|  | ultimate | - | - | - | - | - | stop | shared | yes | - |
| Mydei | basic | - | - | 3 | 1 | - | both | own | yes | yes |
|  | light | - | - | 2 | 4 | - | both | own | yes | yes |
|  | heavy | - | - | 2 | 6 | 1 | both | own | yes | yes |
|  | ultimate | 4 | - | 1 | 5 | 1 | both | shared | yes | - |
| Naruto (The Last) | basic | - | S | - | S | - | both | shared | yes | - |
|  | light | S | S | - | S | S | both | shared | yes | - |
|  | heavy | S | S | - | S | S | both | shared | yes | - |
|  | ultimate | S | S | - | S | S | stop | shared | yes | - |
| Phainon | basic | - | S | - | S | - | both | shared | yes | yes |
|  | light | S | S | - | S | S | both | shared | yes | yes |
|  | heavy | 1 | - | 3 | 3 | 2 | both | own | yes | - |
|  | ultimate | - | - | - | - | - | stop | shared | yes | - |
| Raiden Mei | basic | - | S | - | S | - | both | shared | yes | - |
|  | light | S | S | - | S | S | both | shared | yes | - |
|  | heavy | S | S | - | S | S | both | shared | yes | - |
|  | ultimate | S | S | - | S | S | stop | shared | yes | - |
| Saber | basic | - | S | - | 1 + S | - | both | shared | yes | - |
|  | light | - | - | - | 1 | - | both | shared | yes | - |
|  | heavy | - | - | - | 1 | - | both | shared | yes | - |
|  | ultimate | 2 | 1 | 2 | 4 | 1 | stop | shared | yes | - |
| Shirou | basic | - | - | 4 | 2 | 1 | both | own | yes | yes |
|  | light | 4 | - | 9 | 3 | 2 | both | own | yes | yes |
|  | heavy | - | - | - | - | - | both | shared | - | - |
|  | ultimate | - | - | 3 | 3 | 4 | shake | own | yes | yes |
| Shisui Uchiha | basic | - | S | - | S | - | both | shared | yes | - |
|  | light | S | S | - | S | S | both | shared | yes | - |
|  | heavy | S | S | - | S | S | both | shared | yes | - |
|  | ultimate | - | - | - | - | - | stop | shared | yes | - |
| Silver Wolf | basic | - | S | - | S | - | both | shared | yes | - |
|  | light | S | S | - | S | S | both | shared | yes | - |
|  | heavy | S | S | - | S | S | both | shared | yes | - |
|  | ultimate | S | S | - | S | S | stop | shared | - | - |
| Sonic | basic | - | S | - | S | - | both | shared | yes | - |
|  | light | S | S | - | S | S | both | shared | yes | - |
|  | heavy | S | S | - | S | S | both | shared | yes | - |
|  | ultimate | S | S | - | S | S | stop | shared | yes | - |
| Train Heartnet | basic | - | S | - | S | - | both | shared | yes | - |
|  | light | S | S | - | S | S | both | shared | - | - |
|  | heavy | S | S | - | S | S | both | shared | - | - |
|  | ultimate | S | S | - | S | S | stop | shared | - | - |
| Welt | basic | 3 | 1 | 2 | 1 | - | shake | own | yes | yes |
|  | light | 3 * | 4 * | 7 | 2 * | 2 * | both | own | yes | yes |
|  | heavy | 3 * | 1 * | - | 3 * | 4 * | both | own | yes | - |
|  | ultimate | 4 | - | 2 | - | 3 | both | own | yes | yes |

## The 15 barest moves

The order puts moves that are used most first: basic, then light, then heavy. The script found the moves, I chose the order.

| Place | Hero | Move | What it has |
|---|---|---|---|
| 1 | Kurama | basic | No timeline at all |
| 2 | DIO | basic | Nothing |
| 3 | Giorno | basic | Nothing |
| 4 | Jolyne | basic | Nothing |
| 5 | Josuke | basic | Nothing |
| 6 | Jotaro | basic | Made, but never played |
| 7 | DIO | light | Nothing |
| 8 | Giorno | light | Nothing |
| 9 | Jolyne | light | Nothing |
| 10 | Josuke | light | Nothing |
| 11 | Saber | light | One burst |
| 12 | DIO | heavy | Nothing |
| 13 | Jolyne | heavy | Nothing |
| 14 | Josuke | heavy | Nothing |
| 15 | Giorno | heavy (a heal) | Nothing |

Why these are bare:
- **Kurama's basic** counts as a shot, and there is no shared timeline for a basic shot. So it gets no shake or hit-stop from a timeline, and no recipe.
- **Jotaro's basic** has a finished ink-burst effect file, but his timeline never starts it. One added cue fixes it.
- **The other JoJo heroes and Saber** have their own timelines. The recipe is only switched on in the shared timelines and Sonic's.

Just outside the list:
- Saber's heavy, with one burst.
- Shirou's heavy, "Trace On". It powers him up and hits nobody, so the shared recipe skips it. His voice and his glowing blades are not counted here.
- Twelve ultimates with nothing beyond the simple glow and burst that most of them have: Acheron, DIO, Gilgamesh, Giorno, Hashirama, Jiraiya, Jolyne, Joseph, Kafka, Minato, Phainon and Shisui.
- Gilgamesh's and Phainon's ultimates have an effect file that holds only the splash picture. That file also blocks the shared recipe.

## Heroes with nothing of their own

These 23 heroes have no effect of their own on any move.

- **Honkai: Star Rail (5):** Acheron, Himeko, Jingliu, Kafka, Silver Wolf.
- **JoJo (5):** DIO, Giorno, Jolyne, Joseph, Josuke.
- **Naruto (6):** Hashirama, Jiraiya, Kurama, Minato, Naruto, Shisui.
- **Others (7):** Gilgamesh, Kenshiro, Kiana, Lancer, Raiden Mei, Sonic, Train.

With tonight's work, 19 of them get the shared recipe on at least a basic, light or heavy move. DIO, Giorno and Jolyne get nothing. Josuke gets it only on his ultimate.

## Other gaps the script found

- **Weapon without a swing trail:** Saber, Lancer and Silver Wolf on basic, light and heavy. Gilgamesh too, but he may not need one if he throws his weapons.
- **Attacks with only the general hit sound:** Kiana's light and heavy, Train's light, heavy and ultimate, Silver Wolf's ultimate, Gilgamesh's ultimate.
- **Saber's light attack is one hit.** Your rule says light attacks hit several times and quickly. Changing that is a move change, not only an effect.

## What the effect kit has

Counted by script. There are 53 ready-made effects on the main version, and a 54th (a shared impact burst) in tonight's work. They come in 10 colour sets.

There are also 272 effect scenes. A scene is a saved Godot object. Most were made for one hero or enemy:

| Made for | Scenes |
|---|---|
| Welt | 74 |
| Archer | 45 |
| Flame Reaver (enemy) | 37 |
| Madara | 32 |
| Two small enemies | 14 |
| Mash | 14 |
| Mydei | 18 |
| Saber | 14 |
| Jotaro | 6 |
| Everything else | 18 |

The 53 ready-made effects, one line each:

- `after_dots`: a few thin dots that drift up after a hit.
- `afterglow`: torn wisps left when the light has gone.
- `aftermath_smoke`: low, slow smoke after a big blast.
- `air_streaks`: lines of air rushing past something that falls.
- `appear_mark`: ink bursts open where a hero comes back.
- `aura`: rings and threads of light on a blessed friend.
- `blade_afterimage`: the glowing copy a sword leaves in the air.
- `blade_trail`: the ribbon behind a swinging weapon.
- `blast`: a mushroom of flame for a final blow.
- `body_trail`: smoke and sparks behind a thrown body.
- `bolt_small`: a paper spark that flies to the target.
- `charge_gather`: power drawn into the hand.
- `charge_snap`: a short charge for a quick attack.
- `dash_lines`: thin lines and dust behind a dash.
- `debris_rocks`: earth and stones thrown up by a blow.
- `drips`: heavy drops falling from something overhead.
- `drops`: thick wet drops that burst on the floor.
- `dust_puff`: dust along the floor from a step or hit.
- `ember_drift`: embers riding the hot air.
- `embers`: glowing flakes drifting up.
- `fire_wall`: a wall of fire over the whole enemy line.
- `glint`: a small star before a move.
- `glint_snap`: the same star at under half the size.
- `glitter`: magic dust that twinkles in the air.
- `ground_crack`: the floor breaks and plates tip up.
- `ground_press`: the floor pressed in by a great weight.
- `ground_slam`: cracks, a ring and dust from a heavy landing.
- `hit_blunt`: a fist, foot or hammer lands.
- `hit_blunt_unlit`: the same, without its small lamp.
- `hit_burst`: star, ring and sparks; the normal hit.
- `ink_burst`: a manga-style punch mark.
- `ink_burst_near`: the same, for a close camera.
- `launch_streak`: a torn ribbon behind a launched body.
- `lens_cinders`: blurred cinders in front of the camera.
- `lens_lumps`: burning lumps that fly past the camera.
- `load_glow`: a soft light growing on a body part.
- `lump_burst`: thick glowing lumps thrown out.
- `magic_circle`: a sign that opens under the enemy.
- `mega_blast`: a blast that swallows the arena.
- `mega_blast_powder`: the same, without the first star.
- `mote_gather`: fine dots drawn into the hand.
- `paper_dust`: dust and scraps when a card lands.
- `pillar`: a column of light from above.
- `release_burst`: the flash when a shot leaves the hand.
- `shock_floor`: a wave running out along the floor.
- `slash_arc`: one clean crescent cut.
- `soot_cloud`: blast smoke that reaches the attacker.
- `spark_shower`: hard sparks that hop on the floor.
- `spark_shower_snap`: a small spray for a finger snap.
- `splinters`: long sharp pieces that fly low.
- `stamp_rim`: splinters and dust round a huge stamp.
- `twin_fire_breath`: two short breaths of fire.
- `vanish_mark`: ink snaps shut where a hero disappears.

## What the kit lacks next to a Star Rail attack

The Star Rail numbers come from tonight's reading of the game's own effect files, `docs/research/2027-01-01/hsr-particle-numbers.md` (not joined yet).

| Missing piece | What it is, and where we stand |
|---|---|
| Trail on a flying shot | Light or smoke behind a projectile. We have one flying ready-made effect, a paper spark. |
| Sparks falling off a shot | Small bits dropped along the way. Planned, never made. |
| Shrinking ring on the floor | A ring that closes before a big blow. Planned, never made. |
| Bent air | The picture ripples like heat above a road ("distortion"). A few heroes have it; there is no shared one. |
| Shock dome | A see-through bubble that races outward. Star Rail's is 11 to 17 m wide. We have none to share. |
| Rich hit flash | Star Rail's heavy flash has three stars and 55 fast streaks. Ours has one star and 11 slow streaks. |
| Dark shape before the flash | A black shape for an instant, so the white looks brighter. Only tonight's impact burst starts on this. |
| Big floor smoke | Star Rail's puffs are 5 to 8 m and last 1 to 2 seconds. Ours are about half a metre and last half a second. |
| Long after-effects | In Star Rail's heavy, 41 of 72 layers last over a second. |
| Enough fine sparks | A Star Rail ultimate throws 600. Ours throws 44. |
| Real floor decals | Marks that follow bumps in the floor. The battle has none; our cracks are flat plates. |
| Whole-screen flash | One or two bright or dark frames over the full picture. No ready-made effect for it. |
| Element variants | Ice, fire and lightning should differ in shape. Ours differ mostly in colour. |

## The plan: three sessions

- **Size** is clock time for one AI helper, including waiting for a free turn to run Godot. It is a rough guess from tonight: the shared recipe took about four and a half hours.
- **Sonnet** is the cheaper AI model, for jobs that only change data files. **Opus** is the stronger one, for shared battle code and for matching a reference.
- Jobs are in order of what you would notice most per hour.

Rules for every job:
- Every number that can be tuned goes in `content/`, never in code.
- A move that exists in an anime or a game must match it. Look at the reference first.
- Light attacks are quick and hit several times. Every move must read at normal speed.
- Never cap how many effects can stack.
- Take before and after stills with `tools/look_set.sh <item> before` and `after`. You judge the feel by playing.

### Session 1: nothing is bare any more

1. **Join tonight's effect work.**
   - What: the shared recipe, hit physics, Star Rail numbers, and the new layers for Welt, Madara and Alice.
   - Files: the recipe and hit physics both touch battle code. Two outfit files, Joseph's and Shisui's, were changed by two helpers each.
   - Watch out: the recipe work lacks some newer hit sounds in the outfit files. Keep the newer sounds.
   - Who: the coordinating session. Check: `tools/verify.sh`. Size: 1 to 2 hours.
2. **Switch the recipe on for the moves it skips.**
   - What: add `weight_recipe = true` to 23 timelines: DIO (4), Jolyne (4), Giorno (3, not his heal), Josuke (3), Saber (light and heavy), and the ultimates of Acheron, Hashirama, Jiraiya, Joseph, Kafka, Minato and Shisui. Give the JoJo heroes, Lancer and Train a colour set.
   - Files: `content/presentation/timelines/`, `content/skins/`.
   - Watch out: the opening glow may sit on the hero's hand while the Stand does the punching. If so, pass that to job 7.
   - Who: Sonnet. Check: content check, `test_weight_recipes.gd`, one still of each hero's light. Size: 1 to 2 hours.
3. **Repair the moves a switch can't fix.**
   - What: make Jotaro's timeline start his finished ink burst. Add a shared timeline for a basic shot, with its recipe, for Kurama. Add real effects beside the splash picture for Gilgamesh's and Phainon's ultimates.
   - Also give the two moves that hit nobody, Giorno's heal and Shirou's "Trace On", a soft glow with the ready-made `aura` effect.
   - Files, all under `content/presentation/`: `timelines/jotaro_basic.tres`, `timelines/defaults.tres`, a new `timelines/basic_projectile.tres`, and files in `fx_schedules/`.
   - Who: Sonnet. Check: a strip of each move with `tools/move_strip.sh`. Size: 1 to 2 hours.
4. **Make the shared hit, dust and embers as rich as Star Rail's.**
   - What: more and faster sparks, three stars close together, a dark shape first, larger smoke that stays longer. Every hero on the recipe improves at once.
   - Files: `hit_burst`, `dust_puff`, `release_burst`, `ember_drift` and `shock_floor` in `content/presentation/fx_presets/`.
   - Who: Opus, because it must match a reference. Check: `tools/fx_bench.sh` beside the Star Rail film, `test_fx_presets.gd`. Size: 2 to 3 hours.
5. **Measure the cost.**
   - What: time the busiest moments, so richer effects don't make the game stutter. If it is slow, make the effects cheaper to draw, don't cap them.
   - Who: Sonnet. Check: a short table of milliseconds per frame. Size: 1 hour.

### Session 2: things that fly, swing and bend the air

6. **Build the missing shared pieces.**
   - What: a shot with a trail, sparks that fall off it, a shrinking floor ring, bent air, a shock dome and a whole-screen flash. Then add a "fly" part to the recipe for shots.
   - Files: `game/battle/` effect player, `game/content_types/`, new files in `fx_presets/`, `weight_recipes.tres`.
   - Who: Opus, shared battle code. Check: `tools/fx_bench.sh` for each piece, recipe and effect tests. Size: 4 to 5 hours.
7. **Punch rushes for DIO, Giorno, Jolyne and Josuke.**
   - What: blurred fists, an ink burst on each punch and a big last blow, placed on the Stand's fists. Build on Jotaro's.
   - Files: new files in `fx_schedules/`, those heroes' timelines.
   - Who: Opus, must match JoJo. Check: strips and a film beside the reference. Size: 4 hours, two heroes per helper.
8. **Saber's basic, light and heavy.**
   - What: a sword trail, gathering wind, a proper cut. Make the light attack several quick hits with the same total damage.
   - Files: `content/moves/saber_light.tres`, her timelines, new files in `fx_schedules/`.
   - Who: Opus, must match her source. Check: strip and film beside the reference, battle tests. Size: 2 to 3 hours.
9. **Swing trails for Lancer and Silver Wolf.**
   - What: a trail in each hero's colour. First check that the source shows one.
   - Files: `content/skins/`.
   - Who: Sonnet. Check: one still in mid-swing for each hero. Size: 1 hour.

### Session 3: every hero gets a signature

10. **The five bare Star Rail heroes.**
    - What: rebuild the real effects of Kafka, Acheron, Jingliu, Himeko and Silver Wolf from the game's own files, the way Archer's were done.
    - Who: Opus. Check: film beside the Star Rail film. Size: 2 to 3 hours per hero.
11. **The six Naruto heroes.**
    - What: the effect each one is known for, such as Naruto's spinning blue ball (the Rasengan) or Hashirama's wood. Start with basic and light.
    - Who: Opus. Check: film beside the anime or Storm game. Size: 2 to 3 hours per hero.
12. **Shapes for each element.**
    - What: hit variants where ice breaks into shards, fire licks and lightning forks.
    - Files: new files in `fx_presets/`, `element_fx.tres`.
    - Who: Opus. Check: one sheet with all elements side by side. Size: 3 hours.
13. **Real floor marks.**
    - What: burns and cracks that stay a few seconds after heavy moves and ultimates.
    - Files: the effect player, `ground_crack`.
    - Who: Opus. Check: a still two seconds after the blow. Size: 2 hours.
14. **A check that lists bare moves.**
    - What: turn this audit into a tool that lists any move with an empty moment, so a new hero can't slip through. Add the lesson to the hero-building skill.
    - Files: a new script in `tools/`.
    - Who: Sonnet. Check: it finds the same bare moves as this page. Size: 1 hour.
15. **Hit sounds for the moves that lack one.**
    - What: Kiana, Train, Silver Wolf's ultimate and Gilgamesh's ultimate.
    - Files: `content/skins/`.
    - Who: Sonnet. Check: the sound is heard on the blow in a film. Size: 1 hour.

Sessions 1 and 2 fit one evening each if helpers work side by side. Session 3 doesn't: start with two or three heroes and carry on from there.

## Bottom line

First switch on what is already built, then make the shared hit richer, then give each hero a signature effect.
