# Win numbers after tonight's rule fixes (1 January 2027)

> **Read this first**
> The simple computer player now wins 17 of 20 short runs, 19 of 20 normal and 15 of 20 long.
> The back row decides it: on normal, 0 back-row heroes won 0 of 20, 3 won 14, and 10 won 20.
> The computer player never uses front-row ultimates, so a real player should do better than this.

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
