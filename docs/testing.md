# Testing

One command runs every automated check: `tools/verify.sh`. It must end with `RESULT: PASSED`.

## Four levels

1. **Static checks** (automatic, in verify.sh): headless import of the project, then
   `tools/check_scripts.gd` loads every `.gd` and `.tscn` under `game/`, `tests/`, `tools/` and
   `content/`. Catches parse errors and broken scene references. `tools/validate_content.gd`
   checks the data in `content/` (ids, required skills, stats, skins, encounters; the checks are in
   `game/content/content_validator.gd`). `tools/check_magic_numbers.sh` fails if combat code or
   data classes contain gameplay numbers (see the `content-authoring` skill).
2. **Logic tests** (automatic): GdUnit4 tests of plain classes, such as the combat rules.
   Fast, no rendering. This is where most tests should be.
3. **Scene and integration tests** (automatic): GdUnit4 tests that load a scene and check its
   nodes, or use GdUnit4's scene runner. Note: in headless mode Godot does not deliver input
   events, so tests that click UI may not work headless.
4. **Visual checks** (manual or by the `visual-qa` agent): `tools/screenshot.sh` saves a PNG of a
   scene, then a person or agent looks at it. Needs a real display.

**Passing tests don't prove it looks right.** A scene can load cleanly and still have a
character off screen or text overlapping. Visual changes need level 4.

## Writing tests
- Files go in `tests/`, named `test_*.gd`, and `extends GdUnitTestSuite`.
- Test methods are named `test_*`. Use `auto_free()` on nodes you create.
- Example: `tests/unit/test_smoke.gd`. Scene example: `tests/integration/test_battle_scene.gd`
  loads the battle, sets `autoplay_actions` and a large `autoplay_time_scale`, and waits for
  the `battle_finished` signal; it plays a whole battle in about a second, headless. Combat tests are in `tests/unit/combat/`; they build
  their own data with `tests/helpers/combat_fixtures.gd` so shipped balance changes don't break them.
- Run one file: `tools/test.sh res://tests/unit/test_smoke.gd`.
- Balance simulator (headless, not in verify.sh): `tools/balance_sim.sh --mode=endless|run --runs=N --seed=S [--difficulty=short] [--max-waves=30]` plays many bot battles and prints win/wave stats.

## Why GdUnit4 (and its version)
GdUnit4 6.2.3, the newest release, officially lists Godot up to 4.7.1. It was tried on
Godot 4.8-stable on 11 Dec 2026: tests ran headless, a failing test gave exit code 100 and
a test file with a parse error gave exit code 105. So it works; if a 4.8 problem shows up,
upgrade to the next GdUnit4 release that lists 4.8.

GdUnit4 exit codes: 0 pass, 100 test failures, 101 warnings (orphan nodes or flaky tests,
treated as failure), 105 script errors in tests.
