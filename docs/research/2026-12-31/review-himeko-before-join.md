# Review of Himeko before she joins the main game

> **Read this first**
> Verdict: **join after small fixes**. Two are needed: remove a developer note the player can read, and give the third hit of her signature move its own moment.
> Her moves also differ from the plan page in several ways. That is a choice to make, and it does not stop the join.

Checked on 31 December 2026 by reading only. The work sits in the branch `work/helper-4`. (A branch is a separate copy
of the project where one piece of work is made before it is added to the main game.) The last saved version I read is `58ad098d`.

All file paths below are inside that branch, unless the text says otherwise.

## What I found, worst first

### 1. The player can read "Placeholder numbers."

Her signature move is the extra move she gets while holding her own weapon. Its text ends with a note meant for us:
"Signature: three heavy saw hits on one enemy. Placeholder numbers." The game shows move texts on the battle
buttons and on the hero pages.

- Where: `content/moves/himeko_signature.tres:18`
- Smallest fix: delete the words "Placeholder numbers."
- Good to know: 15 older heroes have the same ending. Acheron and Kafka do not.
- The script that first wrote her files, `pipeline/himeko/write_kit.py`, has the same words. Remove them there too, or they
  come back if someone runs it again with `--force`.

### 2. The third hit of the signature move has no moment of its own

The rules are right: the move does 3 hits. The "2 where it should be 3" is in the hit marks. (A hit mark is the second in an
animation when a blow lands, so the damage number pops up at the right time.) Her animation has only two marks, at 0.05
and 0.383 seconds. The game then places the third hit by itself, halfway between the second mark and the end of the
animation. The player still sees three numbers and the full damage, but the third is not tied to a blow.

- The line with two marks: `content/clip_marks/himeko.tres:10`

  `"imported/Ani_MazeAttack01": PackedFloat32Array(0.05, 0.383),`

- The line that is already right: `content/moves/himeko_signature.tres:10` (`hits = 3`)
- Smallest fix: look at the animation once and add a third time to that list.
- If the animation shows only two blows, use her light attack's animation instead (`Ani_Skill02`), which already has three marks.
  Acheron and Kafka do it that way. The line to change is `himeko_signature` in `content/skins/himeko_default.tres`.

### 3. Her moves do not follow the plan page

The plan page is `docs/research/2026-12-31/star-rail-kit-specs.md` in the main folder, lines 53 to 90. It reached the main game
after this branch started, so the helper copied Welt's numbers instead, and says so in `docs/assets/himeko.md`.

Three words for the tables below:

- **Strength** is how much of her attack a move does as damage to one enemy, over all its hits. 1.0 means all of it, once.
- **Skill points** are the shared pool the team pays from.
- **Energy** fills up to pay for the ultimate, her biggest move.

The differences that change how she plays:

| What | Plan page | Branch | Where |
|---|---|---|---|
| Heavy, who it hits | the picked enemy (1.0), plus 0.3 on all | all enemies, nobody picked | `content/moves/himeko_heavy.tres:11,23` |
| Heavy, strength | 1.0 + 0.3 | 2.0 on every enemy | `content/moves/himeko_heavy.tres:9` |
| Light | 1.3 in 4 hits | 1.56 in 3 hits, the last one biggest | `content/moves/himeko_light.tres:10-12` |
| Ultimate | 2.2 in 2 hits | 2.34 in 1 hit | `content/moves/himeko_ultimate.tres:9,10` |
| Weapon class (which weapons suit her) | sword | catalyst (the magic-focus class) | `content/characters/himeko.tres:20`, `content/weapons/himeko_weapon.tres:12,13` |

The small number differences:

| What | Plan page | Branch | Where |
|---|---|---|---|
| Health / attack / defense / speed | 880 / 155 / 50 / 101 | 900 / 150 / 55 / 100 | `content/characters/himeko.tres:23-26` and her row in `content/run/run.tres` |
| Energy from the light | 29 | 28 | `content/moves/himeko_light.tres:24` |
| Energy from the heavy | 29 | 30 | `content/moves/himeko_heavy.tres:21` |
| Support bonus to attack | 0.10 | 0.11 | `content/moves/himeko_support.tres:10` |
| Weapon: health / attack / defense / speed | 30 / 16 / 2 / 2 | 40 / 12 / 4 / 0 | `content/weapons/himeko_weapon.tres:15-18` |

The names:

| Move | Plan page | Branch | Where |
|---|---|---|---|
| Light | Victory Rush | Molten Detonation | `content/moves/himeko_light.tres:19` |
| Heavy | Molten Detonation | Victory Rush | `content/moves/himeko_heavy.tres:17` |
| Assist | Covering Shot | Incomplete Combustion | `content/moves/himeko_assist.tres:17` |
| Support | Astral Navigator | Benchmark | `content/moves/himeko_support.tres:17` |
| Signature | Orbital Barrage | Trailblaze! | `content/moves/himeko_signature.tres:17` |

What this means in play: the heavy costs the same 1 skill point as the light, but hits harder and hits everyone. Even against
one enemy it does 2.0, and the light does 1.56 plus a burn of 0.15 on each of 2 turns, about 1.86. So the light is
rarely worth picking.

- Smallest fix: join her as she is and let the owner judge by playing. If the heavy feels too strong, lower
  `content/moves/himeko_heavy.tres:9`.
- Do not swap only the two names. In the branch each name goes with its own animation: the light plays the animation of her
  Star Rail skill, the heavy plays the shot from orbit.
- Do not copy the plan's attack of 155 into her run row. It would break the Kiana test described in the next point.
- A light with 4 hits or an ultimate with 2 hits would also need new hit marks.

### 4. The Kiana fix works, but two heroes now have two sets of numbers

A test is a small script that checks a rule by itself. This one checks that Kiana, a rare hero, has about twice the health and
attack of every common (one-star) hero. It failed because Acheron's attack was 162. The fix did not touch Kiana. It
set Acheron and Kafka to 900 health and 150 attack in the run list. (The run is the main game mode, and that list holds each
hero's numbers for it.)

By my own sums it holds for all 18 one-star heroes after the join:

| | Highest among one-star heroes | Kiana needs at least | Kiana has |
|---|---|---|---|
| Health | 1000 | 1999 | 2000 |
| Attack | 150 | 299 | 300 |

The side effect: the heroes' own files still hold the old numbers. The hero panel between fights reads those files
(`game/run_ui/hub_hero_panel.gd:63`), so it shows numbers the fight does not use. The Endless mode uses the old numbers too.

- Where: `content/run/run.tres:271,272` (Kafka) and `:282,283` (Acheron), against
  `content/characters/acheron.tres:23,24` (880 / 162) and `content/characters/kafka.tres:22,23` (870 / 145)
- Smallest fix: put 900 and 150 in those two hero files as well. It can wait until after the join, but it does change Endless a little.
- Kafka's old numbers already passed the test, so her change was not needed.

### 5. Jingliu will break the same test when she joins

Jingliu is the next hero, in the branch `work/helper-5`. Her run row has attack 155. Kiana would then need 309 and has 300.

- Where: `content/run/run.tres:268` in `work/helper-5`
- Smallest fix: set it to 150 before she joins.

### 6. She is missing from two lists

- **The progress board** (`pipeline/board.json`, a table of how far each hero is). Acheron and Kafka have a row, she has none.
  Helpers may not edit this file, so this is for the person who joins the branch: run `tools/pipeline.sh board` afterwards, and
  keep only her new row. The queue notes that a full rebuild also changes 17 other rows.
- **The list of finished heroes in a test** (`tests/integration/test_hidden_heroes.gd:8-9`). Acheron and Kafka are in it. Fix: add
  `&"himeko"`.

### 7. She is plainer than Acheron and Kafka for now

None of this stops the join.

- She has no face icon, so screens show the letter "H". She has no voice or sounds yet. Both are already in the queue.
- Her two Star Rail cameras are in the branch but not switched on. Acheron and Kafka have a planned camera and
  effects timeline for their ultimate, and she does not.
- Her heavy and ultimate texts speak of a cannon in orbit. The cannon model is saved in `assets/weapons/himeko_weapon/`, but
  the game does not show it.
- The day report says her ready check (a script that measures every animation) says "not ready": five places where a joint moves or
  bends too fast or too far. It says all five come from the original Star Rail animations.

### 8. Two pages will be out of date after the join

- `docs/morning/2026-12-31-play-guide.md:152` in the main folder says Himeko is not in the game yet.
- `docs/queue.md:44` and `:231` in the main folder still list her as being built.

## Checked and fine

- **The rest of her moves match the plan page:** the basic, the costs in skill points, the ultimate's cost of 108 energy,
  the assist's and signature's numbers, and the burn.
- **Her move texts match her data** on who is hit, how many hits, and how long the burn lasts. The support text names no
  percentage, the same as Welt, Acheron and Kafka.
- **Every gameplay number is in `content/`.** The branch changes no game code at all.
- **She is listed** in `content/run/run.tres` (hero list, run row and weapon), `content/meta/meta.tres`,
  `tools/anim/clip_sources.json` and `docs/assets.md`.
- **Her asset list is complete:** `docs/assets/himeko.md` has three rows, by folder or file group. Kafka's list is made the same way.
- **The Kiana fix breaks no Kiana text.** No Kiana move file changed, and I found no test that names the numbers that changed.
- **No leftovers.** `project.godot` is not changed. Nothing under `game/battle/` or `game/run/` is touched. I saw no stray
  pictures, logs or test scenes in the file list. One untracked file in the helper's folder,
  `pipeline/archer/heavy/joints.gd.uid`, is not part of the branch.
- **One tool changed:** `tools/pipeline/toon_setup.py` now also accepts texture names spelled `Lightmap`. It only accepts more names than before.
- **The join itself is clean.** Git, the program that keeps every version of the project, can combine this branch with the
  main game with no clashes.

**For the next join:** Jingliu's branch changes three of the same files: `content/run/run.tres`, `content/meta/meta.tres` and
`docs/assets.md`. It already clashes with the main game in those three and in `tests/integration/test_hidden_heroes.gd`. Join Himeko
first, then bring the main game into Jingliu's branch and keep both heroes in each list.

## What I could not check

- **No test was run and the game was not started.** The Kiana result is my own sum from the combined file. Run
  `tests/unit/run/test_run_economy.gd` and `tests/integration/test_hidden_heroes.gd` before the join.
- **Some tests go through every hero,** such as `tests/unit/test_hero_info.gd`, which checks that each hero's texts fit the panel. I
  cannot tell by reading whether she fits.
- **How she looks.** I watched no animation, so I cannot say if the signature shows two blows or three, or if the other hit marks
  land on time.
- **Her camera files.** I read only the start of them.
- **The five "not ready" points.** I took them from the day report and did not measure them again.
