# Ways a run can get stuck, lose progress or be cheated

> **Read this first.** No way to get stuck for good was found. One fault will bite tonight: after winning a fight, press **Continue**,
> never **Main menu**, or the win is lost. Finish or abandon a saved run before new heroes or run numbers are joined in.
> All of this comes from reading the code (version `59879aeb`); nothing was played or run.

A **run** is the roguelike mode: a map of stops with fights, rewards and a boss. The **team screen** is where you place heroes and
pick the next stop. The **saved run** is one small file that **Continue** in the main menu reads.

"Proved by tracing" means I followed the code from the button to the result. "A guess" means one step is not confirmed.
The one "stops the run" item stands low in the list, because I found no way for a player to reach it today.

## Findings, worst first

### 1. A won fight is lost if you press "Main menu" on the victory screen

**Loses progress. Proved by tracing.**

- **What you would do:** win a fight, press **Main menu**, later press **Continue**.
- **What goes wrong:** you are back before the fight. The gold, XP, dropped weapon and finished stop are gone. Closing the window on the
  victory screen does the same. Winning against the boss is safe: that win is recorded at once.
- **Why:** the game saves on the team screen, which you only reach through **Continue**. The victory screen offers both buttons
  (`game/battle/result_panel.gd:227`), pays the win only in memory (`game/battle/battle.gd:3399`), and the menu then forgets the run
  (`game/battle/battle.gd:3555`, `game/main/main_menu.gd:75`).
- **Smallest fix:** call `RunSession.save()` right after `finish_battle` in `_show_run_end`. It must come after, never before: a save made
  before the fight is settled would count the fight as passed, with no pay. `save()` already skips runs that are over.
- **Careful:** one test wins a run fight without using a save file of its own (`tests/integration/test_battle_end_screens.gd:140`). With this
  fix it would write its test run over yours, so give that test its own file in the same change.

### 2. Free new shop offers, without end

**Unfair. Proved by tracing.**

- **What you would do:** buy a hero for 1 gold, sell it for 1 gold, and repeat for all five offers.
- **What goes wrong:** the shop fills with five new offers for free, though a refresh should cost 1 gold. One gold is enough (three when
  Kiana is offered). Sold heroes never return to the shop's stock, so the 1-gold heroes slowly run out and Kiana, the strongest, shows up more.
  It makes no gold, only free choice.
- **Why:** buying the last offer refreshes for free (`game/run/run_state.gd:388`), selling pays the full price back (`sell_share = 1.0`,
  `content/run/run.tres:380`), and the sold copy is not put back (`game/run/run_state.gd:478`).
- **Smallest fix:** your choice. My pick: put sold copies back in the stock, and give the free refresh once per stop. The other way is to
  pay back less than the full price, but that also punishes honest changes of mind.

### 3. A new version of the game can put a saved run on a different map

**Loses progress. Proved by tracing.**

- **What you would do:** save a run, get a version with changed map numbers, press **Continue**.
- **What goes wrong:** you stand at the same stop number on a different map. Stops you finished may look different, and the boss can change
  if the boss list changed. It does not crash.
- **Why:** the file holds only the **seed** (the number all the chance is worked out from). The map is rebuilt from it with today's numbers
  (`game/run/run_state.gd:117-121` and `:183`).
- **This happens today:** the unsaved work in `work/helper-10` changes how often reward stops come and how often they have a weapon shop.
- **Smallest fix:** save the map and the boss in the file. Until then, start a new run after joining that work.

### 4. Taking any hero out of the run's list throws away every saved run

**Loses progress. Proved by tracing.**

- **What you would do:** save a run, get a version without some hero, press **Continue**.
- **What goes wrong:** the menu blinks and the saved run is deleted, even if you never owned that hero. No message says why. Taking out a
  weapon you own, or one on offer in the weapon shop, does the same.
- **Why:** the file lists the shop's stock of every hero, and one unknown name makes the whole file count as damaged
  (`game/run/character_pool.gd:80-84`, `game/run/run_state.gd:194-196`). The file is then deleted (`game/run_ui/run_session.gd:79-82`).
- **Not today:** the ten placeholder heroes being removed in `work/helper-11` are not in the run's list, so that change is safe.
- **Smallest fix:** skip unknown names in the stock, and show a message when a saved run can't be loaded. `docs/specs/02-run.md` says
  throwing the file away is intended, so change that line too.

### 5. A losing fight can be tried again without end

**Unfair. Proved by tracing. Partly intended.**

- **What you would do:** when about to lose, pause and choose **Leave**, close the window, or press **F9**. Then fight again.
- **What goes wrong:** a run is meant to end when you lose, but you never have to. After Leave or closing you meet the same enemies.
  F9 (the builder's key that reloads the game data) draws new ones.
- **Why:** the loss counts only once the defeat screen opens (`game/battle/battle.gd:3399`). Leaving before that brings back the last save
  (`game/battle/battle.gd:3368`, `:594`). `docs/specs/02-run.md` says that undoing the fight is on purpose.
- **Smallest fix:** none for the demo. Later, either allow one retry per fight or count leaving as a loss, and allow F9 in developer mode only.

### 6. "Abandon and choose" deletes the old run too early

**Loses progress. Proved by tracing. Mild.**

- **What you would do:** press **Run**, then **Abandon and choose**, then change your mind and go back.
- **What goes wrong:** the old run is already gone and no new one has started. The button does say "Abandon".
- **Why:** the file is deleted before the length screen opens (`game/main/main_menu.gd:391-396`).
- **Smallest fix:** don't delete there. The new run's first save writes over the old file anyway (`game/run_ui/team_hub.gd:48`).

### 7. The "who steps in?" question could close without an answer

**Stops the run. A guess: I found no way to reach it.**

- **What you would do:** pick a back-row hero to replace a fallen front hero while 20 actions are already waiting.
- **What goes wrong:** the question closes, the choice is refused, and the fight waits forever. Pause and Leave still gets you out.
- **Why:** the window is hidden before the answer is accepted (`game/battle/battle.gd:3278-3282`), and a full waiting list refuses it
  (`game/combat/battle_sim.gd:388`). Each hero can have only one ultimate waiting (`game/battle/battle.gd:3092`), so with today's team sizes the
  list should not reach 20.
- **Smallest fix:** let this answer in even when the list is full.

### 8. A film of the run's boss can delete your saved run

**Loses progress. Proved by tracing. Only through a builder's option, never by playing.**

- **What would happen:** someone starts a battle with the picture option `--boss` on Windows and lets it play to the end. Your saved run is
  deleted, and a win unlocks the Long run.
- **Why:** that option starts a real run (`game/battle/battle.gd:297-302`), but it is missing from the list of options that may not touch your
  files (`game/run_ui/run_session.gd:40-44`).
- **Smallest fix:** add `--boss` to that list.

### 9. Some rules are checked only by the screens

**Unfair. Proved by tracing, but no button reaches it today.**

- **What goes wrong:** the **rules class** (the code that decides what is allowed, `game/run/run_state.gd`) trusts the screens in these places:
  - buying, selling and buying XP work even when the run is over or a fight is open (`:379`, `:450`, `:481`);
  - starting a fight doesn't check that the stop is still open or that someone stands in front (`:681`). Choosing the stop does check it (`:281`);
  - the starting squad isn't checked for size or for allowed heroes (`:134`).
- **Smallest fix:** one line at the top of each that refuses, plus a test for each.

### 10. Small things that only look wrong

**Cosmetic.**

- **A new hero never appears in an older saved run.** Its stock is loaded as 0 (`game/run/character_pool.gd:85-86`). To meet Himeko,
  Jingliu or Shisui after they are joined, start a new run. Fix: use a full stock for a hero the file doesn't name. Proved by tracing.
- **F9 on the victory screen starts the finished fight again.** It pays nothing, and losing it costs nothing
  (`game/run/run_state.gd:742`). Proved by tracing.
- **F9 in a run keeps the run's old numbers**, such as prices and rewards, until you leave and press Continue. The run holds on to the data
  it started with (`game/run/run_state.gd:111`). A guess: not tried.
- **XP can read "10 of 8"** after loading, if the cost of a level was lowered in between (`game/run/run_state.gd:209`). It corrects itself at
  the next XP. Proved by tracing.

## Heroes and enemies named directly

- **The placeholder removal looks complete.** On main, the picture option `--fullsquad` (`game/battle/battle.gd:1070-1072`),
  `tools/check_boss.gd` and `tools/measure_ultimate.gd` name removed heroes. `work/helper-11` already changes all three to living heroes.
- **One weak spot stays:** `_heroes_by_id` (`game/battle/battle.gd:1075`) adds an empty entry for a name it doesn't know. Only the picture
  option uses it, never a player.
- **Living heroes named in code:** Welt in the practice room, with a safe fallback (`game/main/main_menu.gd:415`), and Madara in
  `shader_warmup.gd`. Several tests in `tests/unit/run/` use Mydei, Kiana, Saber, Welt, Archer, Alice and Madara.
- **Watch the join of the new heroes.** `work/helper-4`, `work/helper-5` and `work/helper-12` all edit the same long lists in
  `content/run/run.tres` and `content/meta/meta.tres`. The content check (`game/content/content_validator.gd:351`) catches a hero in the run's
  list without prices and stats. It does **not** catch a hero missing from the run's list or from the starting list in `meta.tres`.
  Compare those lists by eye after each join.

## The play guide against the code

On main today, the guide's numbers that I compared (`docs/morning/2026-12-31-play-guide.md`) match. These need a change:

- **Add now:** "After a win, press Continue, not Main menu" (finding 1), and "Start a new run after an update" (findings 3 and 10).
- **F9 "reloads all game data"** is probably not true for a run's own numbers (finding 10).
- **When `work/helper-10` is joined:** 4 gold buys 8 XP, not 4; a win gives 4 XP, not 2; every reward stop has a weapon shop, not half of
  them. The known fault "the weapon shop often never appears" goes.
- **When `work/helper-16` is joined:** the known faults about merged heroes' old numbers, "Nodes cleared" and "Team full" at level 10 go. The
  run lengths then read as "about N stops" on the button, not 12, 20 and 30.

## What the other helpers already cover

- `work/helper-16` (seven screen faults) and `work/helper-10` (boss numbers and weapon shops) fix none of the findings above.
- `work/helper-10` sets off finding 3 when it is joined.
- `work/helper-11` handles the placeholder names, as described above.
- Already on other pages, so not counted here: a power cut while saving can damage the file, front-row-only heroes, a full bench blocking the
  third copy, and a weapon lost to a full bag (`docs/research/2026-12-31/run-gap-audit.md`). The damaged file is already in the work
  list, under "Tests for run money and map refusals".

## Checked and fine

- **The map:** every stop has a way on, up to the boss.
- **No money:** you can always close or leave the shops with 0 gold.
- **Your team:** the last hero can't be sold. Any hero can stand in front, so a front row can always be made. One hero alone may fight the boss.
- **Reward stops:** the gold is paid once, also after loading. A weapon shop you load into has the same offers.
- **What is saved:** level, XP, extra team places, bench, board, ranks, held weapons, bag, both shops, position and chance numbers.
- **Older saves without a level** load at the lowest level that fits the team.
- **Limits:** XP stops at level 10. The team limit holds when moving, merging and loading. Extra team places stop at 2.
- **Gold:** merging and selling never pay more than was spent. Weapons also sell for full price, but the weapon shop has no sell button, so
  the trick in finding 2 doesn't work there.
- **The end of a run:** the saved run goes the moment you lose or beat the boss, so a lost run is never offered again.
- **Double clicks** on a stop do nothing the second time.
- **Battles:** each one ends when all enemies, or all front and back heroes, are down. I found no endless fight.
- **Tests don't touch your saved run.** Those that save or delete one use a file of their own (`game/run/save_store.gd:204`). Finding 1
  names the one test to change when that fix is made.
- **Your PC right now:** the game's Windows save folder holds no saved run, so joining today's work can't spoil one unless you start one first.

## Ready rows for the work list

| Item | State | Who | Notes |
|---|---|---|---|
| RD1 Save right after a won fight | READY | Sonnet | Before the demo. One line after `finish_battle` in `_show_run_end` (`game/battle/battle.gd:3399`), never before it. First give `tests/integration/test_battle_end_screens.gd` its own save file (`SaveStore.path_override`), or it writes over the owner's saved run. Done when a test wins a fight, saves, loads, and finds the gold and the next stops |
| RD2 Stop the free shop refresh | READY | Sonnet | `game/run/run_state.gd:379-390`, `:481`. Sold copies go back in the stock, and one free refresh per stop. Any number goes in `content/run/run.tres`. The test idea "selling does not put the copy back" in `test-gaps.md` then turns round. Owner may choose a lower sell price instead |
| RD3 Save the map and boss with the run | READY | Opus | `game/run/run_state.gd:155-220`, `game/run/run_map.gd`. Older saves still load by rebuilding the map. Done when a test changes the map numbers between save and load and the map stays the same |
| RD4 Keep a saved run when a hero is removed or added | READY | Sonnet | `game/run/character_pool.gd:80-87`: skip unknown names, full stock for new heroes. Show a message when a save can't be loaded. Update `docs/specs/02-run.md` |
| RD5 Delete the old run only when the new one starts | READY | Sonnet | `game/main/main_menu.gd:391`. Done when a test goes back from the length screen and Continue is still there |
| RD6 Decide on retrying a losing fight | READY | Sonnet | After the demo; owner decides first: keep, one retry, or leaving counts as a loss. F9 only in developer mode, which also ends the replay from the victory screen |
| RD7 The "who steps in?" answer always counts | READY | Sonnet | `game/combat/battle_sim.gd:388`. Low priority. Done when a test answers with a full waiting list |
| RD8 Refuse wrong actions in the run's rules | READY | Sonnet | `game/run/run_state.gd:134`, `:379`, `:450`, `:481`, `:681`. Low priority. One refusal and one test each |
| RD9 Check that every run hero is in all the lists | READY | Sonnet | `game/content/content_validator.gd:351` and `:380`. Compare the run's prices list, the run's hero list and `starting_roster`. Useful before joining three heroes |
| RD10 The boss picture option leaves the saved run alone | READY | Sonnet | Add `--boss` to `is_demo()` in `game/run_ui/run_session.gd:40` |
| RD11 Correct the play guide | READY | Sonnet | The section "The play guide against the code" above. Add the two warnings now, the rest as each helper's work is joined |

## What I could not check

- Nothing was run or played. A short try of finding 1 would take one fight: win, **Main menu**, **Continue**, and look at the gold.
- Whether F9 really keeps a run's old numbers (finding 10).
- Whether hero or enemy powers can freeze a single fight. I read how fights start, end and replace heroes, not every power.
- What happens if Windows closes the game in the middle of writing the save.
- The other helpers' work was still changing while I read it, so compare again when it is joined.
