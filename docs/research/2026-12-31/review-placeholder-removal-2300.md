# Early review of the placeholder removal (branch `work/helper-11`), 23:00

> **Read this first:** an Opus reviewer read the branch that removes every placeholder hero and enemy and gives
> Kiana her real pistol. Verdict: **fix first, two findings**, one of which blocks the join. A helper started on
> both fixes at 23:03. Nothing was run by the reviewer: no tests, no Godot.

Reviewed: `work/helper-11` at commit `a896d59f`, against main at `36a76993`.

## Findings

1. **The join is blocked by one text file, `game/combat/README.md` (the section about bosses).** Both sides changed
   the same lines, which git calls a merge conflict. No game code conflicts. The fix: merge main into the branch
   and keep the branch's first paragraph (it names `content/run/run.tres` and the Flame Reaver; main's version
   still names the removed Hollow Tyrant) and main's next two bullets (about boss phases and the charged attack,
   which hold the new rule that damage over time starts boss phases and counts toward breaking the attack).
2. **Small: `tools/anim/motion_demo.gd` line 8 still names a removed file.** Its example command loads
   `assets/characters/mannequin/hero_model.tscn`. The game never runs that line. The fix: name
   `res://assets/characters/saber/saber_model.tscn` instead.

## Checked and fine

- **Leftover names:** in a trial merge with the newest main, nothing else in `game/`, `content/`, `tests/` or
  `tools/` names a removed hero or enemy. Every file path used by content files and scenes exists. The run's
  hero, enemy, boss and weapon lists use only existing ones.
- **Removed files:** every removed file, the mannequin model and icons included, sits in the branch's
  `trash/2026-12-31`. Main's `trash/2026-12-31` already has the same list (names compared, not contents).
- **Saved runs:** `RunState.from_dict()` (the code that rebuilds a saved run) refuses a save that names a missing
  hero or weapon. The game then deletes that save instead of crashing, so that run is lost. This is not new.
- **Gameplay numbers:** no new ones in scripts. Starting stats for five enemies moved into
  `tools/pipeline/enemy_table.json`; the import tool writes them into `content/`.
- **Kiana's pistol:** the model (1.5 MB, made from the 81 MB download), its pictures and import settings are
  committed, listed in `docs/assets/kiana.md`, and attached through `content/skins/kiana_default.tres`.

## A known problem this branch did not cause

The flash safety test (at most 3 bright flashes a second) now uses Mydei and Kurama. A note in
`tests/unit/battle/test_impact_frame.gd` says Kiana (5 to 6 a second) and Raiden Mei (4) break the limit. The
cause is in `effects_player.gd`: `_slash()`, which draws the sword crescent, never asks the flash limiter. The
fix is queued as "Sword crescent obeys flash limiter" (`F21`).

## Tests of the branch before the merge (a Haiku helper, 23:00)

Import exit 0. Content check: 1280 files, 0 problems. Tests: 111 passed, then 83 passed, then the run's tests
27 with 1 known failure (`test_kiana_is_clearly_stronger_than_a_one_star_hero`,
`tests/unit/run/test_run_economy.gd:342`), and the run-pick test 4 passed.

## Not checked

- The combination with main's new battle rules (stun, damage over time, boss phases): the tests above ran before
  main gained them. The fixing helper reruns the battle-rule tests and the boss check after the merge.
- How the pistol looks in Kiana's hand.
- Other helpers' unjoined branches, which may still use removed names.
