# Early review: a fair boss, a weapon shop in every run, and levels you can really reach

> **Read this first.** Verdict so far: **join after small fixes**, and only once the boss results are in and inside the target.
> One test should now fail, and the claim "the boss is fair again" has no result behind it yet.
> The author was still working when I looked (31 December, about 18:45), so parts of this page may already be out of date.

All of this comes from reading the code and the author's own result files. I ran nothing in the game.

## The words used here

- A **run** is one trip through the map of stops, ending at the boss. **Short** is about 5 stops, **Normal** about 8.
- **XP** is the counter that fills up until you gain a level. A higher level lets you field more heroes.
- The **bot** is a script that plays runs by itself, without pictures, and counts wins (`tools/balance_sim.gd`).
- A **test** is a small script that checks one rule and goes red when the rule breaks.
- A **branch** is a separate copy of the project where one helper works. **Joining** puts that work into the main copy.

## What the work contains so far

- **Saved in the branch (`work/helper-10`, version `0808d83e`):** the leftovers from the earlier level review. New tests, corrected docs
  and two comments. No game rule changes. This part looks safe to join.
- **Not saved yet:** four numbers in `content/run/run.tres`, and the same numbers in one doc.

| What | Before | Now |
|---|---|---|
| XP for one press of Buy XP (still 4 gold) | 4 | 8 |
| XP for a won fight | 2 | 4 |
| A reward stop is certain in every ... row of the map | 5th | 3rd |
| Chance that a reward stop has a weapon shop | half | always |

The boss itself has not changed. The idea is that players reach the boss with more heroes.

## Findings, worst first

### 1. "The boss is fair again" is not proven yet

The target is 8 to 12 bot wins in 20 runs, on Short and on Normal. These are the results I found:

| Bot wins in 20 runs | Short | Normal |
|---|---|---|
| Earlier the same day, seemingly before levels existed | 10 | 9 |
| With levels, before the four new numbers | 4 | 10 |
| With the four new numbers | still running | still waiting |

- **Normal was already on target** with 10 wins. The new numbers help Normal as well, so it may now be too easy.
- **On Short, every win came from one hero.** The bot won all 4 runs that had Kiana on the team and none of the 16 without her.
  I did not look into why. More levels may not cure that.
- **Where:** `content/run/run.tres` (about lines 331 to 359). The results are in
  `/tmp/claude-1000/s/814705318188/scratchpad/bal/` (`s1.log` and `n1.log` before, `s2.log` and `n2.log` after, both still empty).
- **Smallest fix:** wait for both results. If Normal lands above 12, tune Short and Normal apart instead of giving both the same help.

### 2. The bot is a poor stand-in for a person

- In a run it always uses the first move it can, on the first target. It never uses an ultimate (the big charged move).
  Its printout still says "smart", which is misleading.
- It does follow most level rules: it buys XP when the team is full, respects the team limit and hands out weapons. It never buys the
  two extra team places.
- So a boss that this bot beats half the time will probably be clearly easier for you.
- Twenty runs is also a small sample. A bot that truly wins only 3 in 10 would still score 8 or more about once in four tries.
- To the author's credit, the bot was not touched, so nobody made it stronger to get a nicer number.
- **Where:** `tools/balance_sim.gd`, in `_play()`. The work list already has a job for this ("The balance bot plays the level rules").
- **Smallest fix:** do that job, then play 100 runs per length. Until then, call the result a rough guess.

### 3. One existing test should now fail

- The test wins one fight and expects the XP counter to show exactly the XP for a win. A win now gives 4 XP, and level 2 costs exactly 4.
  So the player goes up a level and the counter returns to 0.
- The author's last test run passed (136 tests), but it finished just before the four numbers were changed.
- For the player this means the first won fight always gives level 2. That seems a nice start, not a fault.
- **Where:** `tests/unit/run/test_player_level.gd`, about line 103, `test_a_won_fight_gives_xp`.
- **Smallest fix:** let the test check the level and the XP that is left over. Then run all checks again.

### 4. A run you saved before the join comes back with a different map

- A saved run does not store its map. It stores a start number and rebuilds the map with today's settings. One of the changed settings
  shapes the map, so from the third row on the stops and paths can differ, while you stand at the same stop number.
- Heroes, gold and level are kept. I found no normal way to get stuck. The one risky moment, being inside an unopened reward stop, does
  not seem to be saved in normal play.
- **Where:** `game/run/run_state.gd`, line 151 (`SAVE_VERSION`) and `from_dict()`; `game/run/run_map.gd`, line 73.
- **Smallest fix:** raise the save version from 5 to 6, which drops old saved runs. Or change nothing, and finish or abandon your saved
  run before the join.

### 5. No test guards the two new promises

- Nothing checks that every map has a weapon shop, or that a useful level can be reached. An existing test only shows that "always" puts a
  shop on every reward stop (`tests/unit/run/test_weapons.gd`, line 307). A later change of numbers could break both promises unnoticed.
- **Smallest fix:** one test that makes a few hundred maps for each length and checks that each has a weapon shop.

### 6. The weapon shop is on every map, but not on every path

- The third row always has a reward stop, and every map has at least four rows before the boss. So there is always a shop you can plan for.
  You can still walk past it by picking another path.
- The certain reward stop takes the place of one random stop in that row, often a fight. Nothing else is pushed out: the boss and the hero
  shop stay.
- Side effect: each reward stop also makes rare heroes show up more often. More reward stops means more rare heroes.
- **Where:** `game/run/run_map.gd`, lines 73 to 75.
- **Smallest fix:** none, if "on every map" is what you meant. For "on every path", the whole row would have to be reward stops.

### 7. Small text leftovers

- Two docs still say that only some reward stops have a shop: `docs/specs/04-hub-and-shops.md`, line 51, and `docs/plans/run-gaps.md`, line 57.
- The first doc also says "Settled: 12 at level 10". Your own words were 13, and the work list still has this as an open question to you.
  **Smallest fix:** change "Settled" to "Built as".
- A comment in `tests/unit/run/test_shop_windows.gd`, line 142, says the first purchase is exactly the XP of level 1. It is now double.

## Can you reach the higher levels?

Yes, much better than before. These are my own sums, with half of the gold spent on XP. An average stop pays about 14 gold.

| | Short | Normal |
|---|---|---|
| Stops before the boss | 4 or 5 | 7 to 9 |
| Gold earned | about 58 to 72 | about 101 to 130 |
| Presses of Buy XP with half of it | 7 to 9 | 12 to 16 |
| XP from buying | 56 to 72 | 96 to 128 |
| XP from won fights | about 12 to 16 | about 22 to 28 |
| Total XP | about 68 to 88 | about 118 to 156 |
| **Level at the boss** | **6 or 7 (8 or 9 heroes)** | **8 or 9 (10 or 11 heroes)** |
| Same sum with the old numbers | 4 or 5 | about 6 |

- Level 10 needs 180 XP. On Normal that takes about 70% of your gold. On an average Short run it is out of reach.
- The 50 gold for beating the boss still cannot be spent, because the run ends there.

## Checked and fine

- Every changed game number is in `content/`. None is in a script.
- No hero, enemy or boss number changed. The moves of Shirou, Mash, Jotaro, Madara and Alice are untouched.
- No rule in `game/run/` changed; only comments did.
- Saves from before levels existed still load: missing level, XP and extra places get sensible values.
- By reading, the new tests from the earlier review check real behaviour.
- The saved part joins with the main copy without conflicts (checked against `45e94097`). The unsaved numbers also fitted, on trial copies.
- **Three other helpers' work:**
  - The run screens (`work/helper-16`) change one shared file, `game/content/content_validator.gd`. They fit together.
  - Himeko (`work/helper-4`) changes the same numbers file. It fits, but that branch also changes two other heroes: Kafka's health 870 to 900
    and attack 145 to 150; Acheron's health 880 to 900 and attack 162 to 150. Join it first or measure again, as this can shift the bot's results.
  - `work/helper-11` changes none of the same files.

## What I could not check

- The boss results with the new numbers. They were not finished.
- Whether the tests pass now. I expected one to fail from reading and did not run it. The full check had not run on the new numbers either.
- How the boss feels to a person.
- The bot's results with Kafka and Acheron among the heroes. The main copy has them; this branch started before they were added.
- Anything the author changed after about 18:45.
