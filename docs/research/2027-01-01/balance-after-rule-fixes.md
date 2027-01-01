# Win numbers after tonight's rule fixes (1 January 2027)

> **Read this first** (updated after the tester fix; the newest numbers are in the last section)
> With front-row ultimates now fired, the simple computer player wins 18 of 20 short runs, 19 of 20 normal and 19 of 20 long.
> The back row still decides it: on normal, over 4 sets of 20 runs, 0 back-row heroes won 5 of 80, 3 won 72, and 10 won 80.
> The first tables below are from before the fix, when the computer player never fired a front-row ultimate.

## Words used

- **Run:** the map game mode, a chain of stops ending in a boss (a big, strong enemy). It comes in short, normal and long.
- **Stop (the tool calls it "layer"):** one step on the map: a fight, a hard fight, a reward or the boss.
- **Computer player ("bot"):** the simple automatic player in `tools/balance_sim.gd`.
- **Front row:** the 4 places whose heroes the player controls and enemies can hit.
- **Back row:** up to 10 extra heroes. The game plays them itself and they cannot be hit.
- **Ultimate:** a hero's big move, usable once the hero's energy bar is full.
- **Seed:** the number that fixes the dice, so the same command gives the same maps again. All numbers here use seed 1.

## What was fixed in the tester

It never told a fight to begin, so damage and healing that happen at the start of the first turn were skipped.
It now starts every fight the way the battle screen does (`BattleSim.start()`). All numbers below are after this fix.

## Normal play, 20 runs each

| Length | Runs won | Boss fights won | Lost runs ended at |
|---|---|---|---|
| Short | 17 of 20 | 17 of 19 | stop 4 hard fight (1), stop 5 boss (2) |
| Normal | 19 of 20 | 19 of 19 | stop 4 hard fight (1) |
| Long | 15 of 20 | 15 of 18 | stop 4 hard fight (1), stop 5 hard fight (1), boss at stop 12, 13 or 14 (3) |

## Normal length with a set number of back-row heroes, 20 runs each

Here the tester puts exactly this many heroes in the back row of every fight (`--back=N`, a measuring aid in the tester only).
It uses the computer player's own back-row heroes first, then free rank-1 heroes (rank 1 means never upgraded).
The team size limit is ignored, so 3 or 10 heroes are there from the first fight, which a real run cannot do.

| Back-row heroes | Runs won | Hard fights won | Boss fights won | Party health lost per boss fight | Lost runs ended at |
|---|---|---|---|---|---|
| 0 | 0 of 20 | 73% | 0 of 12 | 100% | hard fights at stops 2 to 8 (8), boss at stops 8 to 10 (12) |
| 3 | 14 of 20 | 100% | 14 of 20 | 68% | boss at stops 8 to 10 (6) |
| 10 | 20 of 20 | 100% | 20 of 20 | 11% | none |
| As a run really goes (table above) | 19 of 20 | 97% | 19 of 19 | 35% | stop 4 hard fight (1) |

"Party health lost" counts back-row heroes in the total. They cannot be hit, so more of them makes this share smaller by itself.

## Limits of these numbers

- The computer player is weak in a run: it uses the first move it can on the first enemy and never fires a front-row ultimate.
  Back-row heroes do use theirs, because the game's rules fire them. So the back row looks stronger here, compared with the
  front row, than it would with a real player. (The tester's top comment says its smart player fires ultimates. That is
  only true in `--mode=encounter`, its single fixed-fight mode.)
- Only 20 runs per line and one seed: a difference of 2 or 3 wins can be luck.
- Each boss was not measured on its own, so these cannot be compared one to one with the 02:19 numbers, which were per boss.
- The same numbers before the tester fix were not measured, so how much the fix alone moved them is unknown.

## Commands

`tools/balance_sim.sh --mode=run --runs=20 --seed=1 --difficulty=short|normal|long [--back=0|3|10]`

## After the tester fix: the computer player now fires front-row ultimates

**Cause.** The part of the tester that fires ultimates only ran in its single fixed-fight mode (`--mode=encounter`).
In run and endless mode it used the first usable move on the first enemy and never looked at ultimates.

**Fix** (only `tools/balance_sim.gd`): in run and endless mode a front-row hero now fires the ultimate as soon as the
rules allow it, also during an enemy's turn. It aims at the first enemy allowed, the same one the computer player
attacks, or at the ally with the least health. Its other moves are chosen as before.
The tester now prints "ultimates fired per run" (all heroes of a row added together). Before the fix the front row fired none.

"Before" is the old tester, "after" is the fixed one, on the same game rules and the same seeds.

### Seed 1, 20 runs per line

| Line | Runs won, before | Runs won, after | Boss fights won, before | Boss fights won, after | Ultimates per run after: front / back |
|---|---|---|---|---|---|
| Short | 17 | 18 | 17 of 19 | 18 of 19 | 11.7 / 3.4 |
| Normal | 19 | 19 | 19 of 19 | 19 of 19 | 12.1 / 4.8 |
| Long | 15 | 19 | 15 of 18 | 19 of 19 | 14.8 / 7.2 |
| Normal, 0 back-row heroes | 0 | 1 | 0 of 12 | 1 of 19 | 18.2 / 0.0 |
| Normal, 3 back-row heroes | 14 | 18 | 14 of 20 | 18 of 20 | 12.6 / 3.5 |
| Normal, 10 back-row heroes | 20 | 20 | 20 of 20 | 20 of 20 | 4.3 / 4.8 |

Lost runs after the fix: short at the stop 4 hard fight (1) and the stop 5 boss (1); normal and long at the stop 4 hard fight (1 each).

### Normal length, more seeds (runs won out of 20, before then after)

Careful: run number r uses the seed plus r, so the sets starting at seeds 1, 2 and 3 share almost all their maps
and are close to one test, not three. Only the set starting at seed 101 has all different maps.

| Back row | Seed 2 | Seed 3 | Seed 101 | All four sets (out of 80) |
|---|---|---|---|---|
| As a run really goes | 19, then 19 | 19, then 19 | 16, then 19 | 73, then 76 |
| 0 heroes | 0, then 1 | 0, then 1 | 0, then 2 | 0, then 5 |
| 3 heroes | 14, then 18 | 14, then 18 | 12, then 18 | 54, then 72 |
| 10 heroes | 20, then 20 | 20, then 20 | 20, then 20 | 80, then 80 |

### What it means

The fix helps most where the front row has to do the work: with 3 back-row heroes the wins went from 54 to 72 of 80.
**A full back row still looks too strong:** 10 heroes won all 80 runs, and a boss fight took only 9% to 14% of the
party's health (back-row heroes are counted in that total and cannot be hit, which makes the share look smaller).
**An empty back row is still close to hopeless:** 5 wins of 80. The trouble is the boss: hard fights are now won
91% to 97% of the time (69% to 73% before), but only 1 or 2 boss fights in each set of 20 runs are won.
Between those two, 3 back-row heroes already wins 9 runs in 10. The computer player is still weak (it always uses the
first move it can), so a real player should do somewhat better on every line; how much is not measured.

Not measured: short and long length with seeds other than 1. Endless mode, which the same fix changes, went from
1.00 to 1.20 waves cleared on average (seed 1, 20 runs).

