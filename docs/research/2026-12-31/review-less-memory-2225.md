# Review of the change that makes Godot tests need less memory (31 December, about 22:25)

> **Read this first.** A read-only review by the strongest review helper of the unjoined work in `~/gameboy-work/helper-15`.
> Verdict: safe to join. Nothing lets a failed test look passed, and nothing changes for a player.
> Before joining: commit the work (13 edited files, no commit yet) and run `tests/integration/test_content_registry.gd` once.

The reviewer ran no tests. The helper's "after" memory measurements were not finished when the review was written.

## What the change does

The **registry** is the game's list of all its data files (heroes, moves, sounds). Until now every Godot start loaded all of
them, about 1.8 GB. Now a **headless** run (Godot without a window, which is how tests and checks run) first notes only each
file's type and name, and loads a file when something asks for it. With a window, so for a player, everything still loads at
the start.

The list of measured memory peaks, `~/.cache/gameboy-heavy-peaks.tsv`, shows the smallest test, `test_heal.gd`, going from
2707 MB to 225 MB.

## Finding 1 (low, does not block joining): loading time now counts against a test's 5-minute limit

- **What goes wrong:** a test can fail with "timed out" when the PC's disk is overloaded, although the game is fine. It fails
  loudly; it never passes by mistake.
- **Where:** `game/content/content_registry.gd:99` in the helper's folder (`_load_noted`, which loads one file when it is first
  asked for). The limit is 300 seconds per test, set in `addons/gdUnit4/src/core/GdUnitSettings.gd:108`.
- **Why:** loading used to happen at startup, before any test's clock ran. Now it happens inside the first test that needs
  the files.
- **Seen in the helper's own runs:** the first test in `test_endless_pattern.gd` took 90 seconds (the whole file took 0.6
  seconds before). "The ultimate of every hero in the game plays to its end", in `test_ultimate_timeline.gd`, took 266 of its
  300 seconds; there is no "before" time for that one.
- **Smallest fix:** give that one test a longer limit by adding the argument `timeout := 900000` (15 minutes, in
  milliseconds).
- **How sure:** certain that the loading moved inside the tests. Less sure it will ever cause a failure, because the disk was
  overloaded during those runs.

## Two things to know that are not faults in this change

- **More tests will not fit side by side yet.** `tools/heavy.sh` (the guard that keeps Godot jobs from filling the memory) is
  unchanged and still reserves 2400 MB for any single test file, even one that now uses 225 MB. Don't lower that number for
  all tests at once: after the change, the `tests/unit/run` folder plus one more file still reached 2775 MB, and three battle
  test files together reached 3094 MB. A lower number is only safe for named small tests that have been measured.
- **One test fails in the helper's folder, but not because of this change.** "Kiana is clearly stronger than a one-star
  hero", in `test_run_economy.gd`, failed the same way before the edit. Main has a later commit that says it fixes this
  (`1d290a20`, Acheron's and Kafka's health and attack), and the helper's branch doesn't have it yet. Run that test again
  after joining.

## Read, nothing found

- **False passes:** `tools/test.sh`, `tools/test_parallel.py`, `tools/verify.sh` and `tools/heavy.sh` are untouched, so exit
  codes, file selection and pass rules are as before.
- **Test coverage:** no test was deleted, disabled or split. Ten test files now use the game's shared registry instead of
  building their own, with the same checks. The tests that change a shared setting put it back or work on a copy.
- **Broken data files:** still caught. `tools/validate_content.gd` loads every file itself and reports any that won't load.
- **Reading type and name from the file text:** all 1412 data files in the helper's folder were compared with a small script.
  None has a missing or mismatched type. Every file without a written name belongs to a type that has no name field.
- **Files freed too early:** the registry keeps what it has loaded, and a full load is kept until the program ends.
- **Reloading edited data (the F9 key):** it loads everything first and then reads it all again, so no old copy stays behind.
- **Background loading:** the menus build hero models beside the game, and that code doesn't use the registry, so the two
  can't collide.
- **What a player gets:** the same. The new path only switches on without a window.
- **Gameplay numbers in scripts:** none added.
