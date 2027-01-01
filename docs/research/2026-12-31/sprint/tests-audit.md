# The game's tests: what is there, what is weak, and a fast tier

> **Read this first.** This is a count and a read of the test suite (211 test files, 1,535 tests), made with Python over the text; no test and no Godot was run.
> Verdict: the tests are honest (nothing fake, nothing switched off), but 20 files take 83% of the time and every Godot start loads the whole game data whether the test needs it or not.
> Next step: add a "fast" list (the 153 files that each take under 5 seconds, about 81 seconds of testing in total) and a Python pre-check that needs no Godot, as written in section 5.

Words used here:
- **Test file**: one `tests/**/test_*.gd` file. **Test**: one `func test_...` inside it.
- **Content registry**: the class `ContentRegistry` in `game/content/content_registry.gd`. Its `load_all()` reads every file under `content/` (heroes, moves, sounds, looks) into memory.
- **Autoload**: a script Godot starts by itself every time the game starts, before anything else.
- **Battle scene**: `game/battle/battle.tscn`, the whole fight screen with models, effects and sound.
- **Full check**: `tools/verify.sh`, which runs import, script check, data checks and all tests.

Where the numbers come from: my counting script (`/tmp/claude-1000/s/814705318188/scratchpad/sprint/tests-audit/count.py`, scratch, may be cleaned) and the times of the last full run saved in `reports/parallel/timings.json`.

---

## 1. Map of the suite

**Totals: 211 test files, 1,535 tests, about 29,000 lines.** Two helper files are not tests: `tests/helpers/combat_fixtures.gd` (builds made-up heroes for rule tests) and `tests/integration/cue_battle_suite.gd` (shared base for battle tests).

| Folder | Files | Tests | Files naming the content registry | Files naming the battle scene | Files that wait (`await`) |
|---|---|---|---|---|---|
| `tests/integration` | 39 | 281 | 2 | 25 | 34 |
| `tests/unit/battle` | 81 | 654 | 10 | 10 | 27 |
| `tests/unit` (top level) | 29 | 180 | 4 | 1 | 6 |
| `tests/unit/run` | 13 | 127 | 7 | 0 | 7 |
| `tests/unit/combat` | 19 | 107 | 0 | 0 | 0 |
| `tests/unit/tools` | 10 | 76 | 0 | 0 | 0 |
| `tests/unit/animation` | 11 | 66 | 3 | 0 | 2 |
| `tests/unit/audio` | 2 | 16 | 1 | 0 | 2 |
| `tests/unit/animation_ui` | 1 | 12 | 0 | 0 | 0 |
| `tests/unit/ui` | 4 | 12 | 0 | 0 | 2 |
| `tests/unit/gallery` | 1 | 3 | 0 | 0 | 0 |
| `tests/` (top) | 1 | 1 | 0 | 0 | 0 |

What the counts say:

- **27 files build their own registry** (`ContentRegistry.new()` + `load_all()`, 26 call `load_all(` directly). **37 files use the shared one** (`Content.registry`).
- **36 files name the battle scene; 91 files name some `.tscn` scene.**
- **79 files (503 tests) are pure**: no registry, no scene, no waiting. These are the cheap ones. All of `tests/unit/combat` (the battle rules) is in this group, which is how it should be.

### The finding that matters most for memory

`project.godot` line 21 makes the registry an autoload: `Content="*res://game/content/content.gd"`, and `game/content/content.gd:16-17` reads:

```
func _ready() -> void:
	registry.load_all()
```

So **every Godot start that runs tests loads all of `content/` before the first test**, including for the 79 pure files that never look at it. That is why "one test file" costs about 2,400 MB no matter which file. The 27 files that call `load_all()` again get the same files back from Godot's cache (`CACHE_MODE_REUSE`, `content_registry.gd:40`), so the second load is cheap in memory but not free in time. Not checked: how much of the 2,400 MB is content and how much is GdUnit4 plus the engine (the helper working on "tests need less memory" should measure a start with the autoload's `load_all()` skipped).

### Slow by design: 20 files are 83% of the time

The last full run timed 185 files at **1,145 seconds in total**. The slowest 20 files take **953 seconds**. The other end: **153 files take under 5 seconds each, 81 seconds together** (127 of them under 1 second each, 23 seconds together).

| Seconds | File | Why it is slow |
|---|---|---|
| 123 | `tests/unit/battle/test_ultimate_timeline.gd` | plays ultimates in the battle scene (4 battle mentions, 12 frame waits) |
| 98 | `tests/integration/test_hero_theme_battle.gd` | 2 tests, whole battles for the music |
| 90 | `tests/unit/animation/test_clip_switch_fade.gd` | plays real clips |
| 71 | `tests/integration/test_walk_home.gd` | 12 tests, each a battle (4 heroes x 3 cases) |
| 70 | `tests/integration/test_locked_moves.gd` | whole battles |
| 66 | `tests/integration/test_ultimate_aftermath.gd` | 3 tests looping over heroes, timeout 960 s each |
| 60 | `tests/integration/test_battle_end_screens.gd` | 10 tests, 6 battle loads |
| 57 | `tests/integration/test_body_cues_battle.gd` | 24 tests, 54 waits |
| 46 | `tests/integration/test_battle_scene.gd` | whole battles |
| 37 | `tests/integration/test_screen_layout.gd` | loads 6 scenes |
| 36 | `tests/integration/test_world_stop_battle.gd` | 57 waits |
| 30 | `tests/integration/test_content_registry.gd` | reloads content; also rewrites a committed file |

Most waiting in the text (count of `await`): `test_focus_walk.gd` 77, `test_world_stop_battle.gd` 57, `test_body_cues_battle.gd` 54, `tests/unit/run/test_hub_screen.gd` 50, `tests/unit/run/test_shop_windows.gd` 41.

**26 test files have no saved time at all**, which means they were added after the last full run and have never been part of one. Among them are exactly today's areas: `tests/integration/test_hidden_heroes.gd`, `test_run_pick.gd`, `test_last_run_length.gd`, `test_options_save.gd`, `test_battle_left.gd`; `tests/unit/run/test_hub_screen.gd`, `test_shop_windows.gd`, `test_reward_shop_trap.gd`, `test_run_end.gd`, `test_player_level.gd`; `tests/unit/combat/test_boss_ticks.gd`, `test_refused_requests.gd`, `test_stun_costs_one_turn.gd`, `test_delayed_turn_ticks.gd`, `test_wave_start_and_assist_wait.gd`. Each was presumably run alone by the helper who wrote it (not checked), but never together with the rest.

---

## 2. Weak or fake tests

**Short answer: I found none that are fake.** The script looked for five things in all 211 files:

| Looked for | Found |
|---|---|
| A test that compares a value with itself (`assert_x(a).is_equal(a)`) | 0 |
| `assert_bool(true)` style always-true checks | 0 |
| Empty tests (`pass` or a bare `return`) | 0 |
| Tests switched off (commented-out `func test_`, GdUnit4 `do_skip`) | 0. The five hits on the word "skip" are test names about the game skipping something, e.g. `tests/unit/battle/test_camera_move.gd:227` |
| Tests with no assert in their own body | 31, all of which hand over to a helper function that asserts. Listed below because they hide how thin they are |

Real weaknesses, ranked:

1. **Twelve battles, one check.** `tests/integration/test_walk_home.gd:98-142` has 12 tests and the whole file has one assert, at line 60 (`assert_bool(_is_home(view))`). It costs 71 seconds to answer one question (is the hero back on his spot) for 4 heroes. Why it matters: speed, not correctness. Fix: one test per hero that plays the three cases in one battle load. Size: small. Needs Godot to check: yes.
2. **Tests that cannot say which hero failed, and loop over heroes inside one test.** `tests/integration/test_ultimate_aftermath.gd:18,23,28` (3 tests, each `for hero in HEROES`, timeout 960,000 ms). One slow hero makes the whole file time out with no name. Fix: keep the loop but put the hero id in the failure message (not checked whether `_kill_and_break` already does). Size: small. Needs Godot: yes.
3. **Menu walks with no check in sight.** `tests/integration/test_focus_walk.gd:262-289, 418, 423`: 8 tests whose bodies are one `await _walk_...()` call; the file has 77 waits. The asserts are inside the walkers (not read line by line). Worth a ten-minute read by whoever touches menus next: a walker that returns early passes silently.
4. **Rule tests never use the real heroes.** `tests/unit/combat/` (19 files, 107 tests) builds made-up heroes with `tests/helpers/combat_fixtures.gd`. That is on purpose (`docs/testing.md:32-33`: balance edits must not break tests), and right. But it means no logic test plays a shipped hero's real kit through the rules. See gap 2 in section 3.
5. **Duplicates:** not checked properly. By name, `test_battle_hud.gd`, `test_battle_hud_text.gd` and `tests/unit/battle/test_battle_hud_colors.gd` (1 test, 1 assert) cover the same screen, and the three cue files (`test_body_cues_battle.gd`, `test_prop_cues_battle.gd`, `test_stage_cues_battle.gd`, `test_set_cues_battle.gd`) each load the battle for their own cue type. Merging them is about speed only.

Test files that write to disk (so they can leave a mess when stopped half-way): `tests/integration/test_content_registry.gd`, `tests/integration/test_tuning_panel.gd` (both already in the run-alone list, `tools/test_parallel.py:31-34`), and four that are **not** in that list: `tests/unit/test_skin_base.gd`, `tests/unit/animation/test_kill_callbacks.gd`, `tests/unit/audio/test_hero_theme.gd`, `tests/unit/battle/test_fx_schedule_player.gd`. Not checked whether those four write into the repo or into Godot's private data folder; if into the repo, they belong in the list.

---

## 3. Areas with no tests that most need them

Judged against what the brief says broke today: run faults, battle rules, hidden heroes, content lists clashing in merges. I did not read today's fault reports, so the match with the real faults is by area, not by bug.

| Rank | Gap | What exists now | What to add | Size | Needs Godot |
|---|---|---|---|---|---|
| 1 | **A merge breaks a content list and nobody notices until Godot loads it.** Two helpers add a line to the same `.tres`; git joins them and leaves a conflict marker, a repeated id, or a wrong `load_steps` count. | `content_validator.gd:868` checks duplicate ids, but only inside Godot, 2,800 MB, minutes in line. Note `content_registry.gd:58` (`_by_type[type][id] = res`): when two files share an id the second silently replaces the first, so the game itself never complains. | The Python pre-check in section 4 (conflict markers, same id twice, same key twice in one list, a file path that does not exist). Runs in seconds with no Godot, so every helper and the coordinator's join can run it every time. | small | no |
| 2 | **A whole run, start to finish, without a screen.** The run is the core mode and its faults were today's biggest group. | `tests/unit/run/` has 13 files and 127 tests of the parts (economy, state, shop windows, hub). `tests/integration` has only `test_run_pick.gd` (4 tests) and `test_last_run_length.gd` (1 test, 1 assert). `tools/check_run.gd` (145 lines) checks run data. No test plays node after node to the boss. | One logic test that drives the run's state class from a fixed seed through every node type (fight, reward, shop, boss) for each difficulty, with the fights decided by the bot from `tools/balance_sim.sh`, and asserts: never stuck, gold never negative, save and reload mid-run gives the same state. Pure classes, no scene. | medium | yes |
| 3 | **Every shipped hero's real kit goes through the rules once.** New heroes arrive daily with kits written by helpers. | Rule tests use made-up heroes. `tools/check_roster.gd` is 51 lines (not read; it may cover part of this). | One data-driven logic test: for every hero the game offers, build a battle against a real enemy in `BattleSim`, use each move once, assert an event comes back, no script error, energy and skill points stay in range. No scene, so seconds. | medium | yes |
| 4 | **Hidden heroes.** | `tests/integration/test_hidden_heroes.gd` exists (4 tests: shared rule, team select and collection, main menu, every hero list in content) and looks right, but it is one of the 26 files that have never been in a full run. | Nothing new; put it in the fast list. The "every list of heroes in content has only finished heroes" check at line 74 could also be done in Python (gap 1). | small | no |
| 5 | **Refused actions and odd turn cases in battle.** | Five new files in `tests/unit/combat/` from today (`test_refused_requests.gd`, `test_stun_costs_one_turn.gd`, `test_boss_ticks.gd`, `test_delayed_turn_ticks.gd`, `test_wave_start_and_assist_wait.gd`). Good, pure, cheap. | Nothing new; they must be in the fast list so they run on every change to `game/combat/`. | none | no |

---

## 4. Design of a fast tier

The idea is three steps, cheapest first. A helper stops at the first that fails.

### Step A: Python over text, no Godot (seconds, almost no memory)

One new script, `tools/check_text.py`, reading only `content/**/*.tres`, `game/**/*.gd`, `tests/**/*.gd` and `project.godot`. It never opens `assets/`. Checks, in order of value:

1. **Conflict markers**: any line starting `<<<<<<<`, `=======` or `>>>>>>>` in a `.tres`, `.tscn`, `.gd` or `.md` under `content/`, `game/`, `tests/`, `tools/`.
2. **The same id twice**: collect `id = &"..."` with the file's `script_class="..."` from the `[gd_resource ...]` header; fail on two files with the same class and id. (This is the fault the registry hides, see gap 1.)
3. **The same entry twice in one list**: the same `ExtResource("...")` or the same `&"key":` repeated inside one `[...]` or `{...}` value. That is what a merged list looks like.
4. **Paths that point nowhere**: every `path="res://..."` in an `[ext_resource]` line, and every `preload("res://...")` / `load("res://...")` with a literal path in `.gd`, must exist on disk.
5. **Header counts**: `load_steps=N` against the number of `[ext_resource]` + `[sub_resource]` lines + 1. Godot tolerates a wrong count, so this is a warning; it is a cheap sign of a hand-merged file.
6. **Every test file is known**: each `tests/**/test_*.gd` is either in the fast list or in the slow list (below), so a new test cannot fall between them.
7. Already Python or shell today, just called from here: `tools/check_magic_numbers.sh`, `tools/anim/_test/test_lint_recipe.py`, `tools/check_sound_onsets.py`.

What Python cannot do: parse GDScript for real (a wrong type or a missing function still needs Godot's script check), or know a `.tres` field no longer exists on its class.

### Step B: one Godot start for all the read-only checks

Today `tools/verify.sh:66-73` starts **five** Godot processes for five scripts (`check_scripts.gd`, `validate_content.gd`, `check_run.gd`, `check_boss.gd`, `check_roster.gd`), three at a time. Four of them build their own registry and load all content (`check_run.gd:7-8`, `check_boss.gd:6,11`, `check_roster.gd:9,14`, `validate_content.gd:17,25`). That is the same data loaded up to three times side by side.

Proposal: one new script `tools/check_all.gd` that loads the registry once and calls the five checks one after another, printing a `PASS name` or `FAIL name` line each. One start, one load, about one check's memory (2,800 MB asked today) instead of three. Catch: `validate_content.gd:25` loads with `CACHE_MODE_IGNORE` (fresh from disk, on purpose). Run it first and hand its registry to the others. Not checked: whether the five scripts can share one registry without changes; they are 51 to 450 lines each. Size: medium. Needs Godot to check: yes.

### Step C: the fast tests, one Godot start

The list: **every test file that took under 5 seconds in the last full run and is not in the run-alone list**. Today that is 153 files and 81 seconds of testing, plus the 26 untimed files once they have a time (the pure ones among them, such as the five new `tests/unit/combat/` files, go in at once). That covers all battle rules, all run parts, the content validator's own tests, the tool tests, and the small scene tests. With one game load on top, this should finish in **about 3 to 4 minutes** on the Linux Godot.

- Kept in a text file, `tools/test_fast.txt`, one `res://` path a line, written by `tools/test_parallel.py` from `timings.json` after each full run (so it updates itself), and committed.
- The slow 30 or so files (whole battles) stay for the full check, which the coordinator runs.
- Memory: **not measured.** A single process running all tests ends near 7,000 MB (`tools/test_parallel.py:40-41`: "One process holds about 7 GB of loaded assets by the end") because the battle files load every hero's models. The fast list has few battle loads, so it should stay near the 3,100 MB that "several test files in one call" asks today. Measure it on the first run and set the number in `tools/heavy.sh`.

### What this catches

| Fault type | Step that catches it |
|---|---|
| Merge left a marker, a repeated id, a repeated list entry, a dead path | A (seconds) |
| Script does not parse, scene refers to a missing node, data fails a rule | B |
| A battle rule, run rule, shop or hub rule changed by accident; hidden hero shown | C |
| A move looks wrong, a walk ends off its spot, an ultimate hangs | only the full check and the films |

---

## 5. Exact proposals for the two scripts

Nothing below was applied. All of it needs one run with Godot to confirm.

### `tools/test.sh`

Before (line 17):

```bash
[[ $# -eq 0 ]] && exec python3 "$ROOT/tools/test_parallel.py"
```

After:

```bash
[[ $# -eq 0 ]] && exec python3 "$ROOT/tools/test_parallel.py"
# --fast: the files that each took under 5 s in the last full run (tools/test_fast.txt, written by
# tools/test_parallel.py), in ONE Godot start. A few minutes; safe in a helper's work folder.
if [[ "$1" == "--fast" ]]; then
  shift
  mapfile -t FAST < <(grep -v '^\s*#' "$ROOT/tools/test_fast.txt" | grep -v '^\s*$')
  # A file named in the list but deleted since would stop the run with exit 2: drop it and say so.
  KEEP=()
  for f in "${FAST[@]}"; do
    if [[ -e "$ROOT/${f#res://}" ]]; then KEEP+=("$f"); else echo "tools/test.sh --fast: gone, skipped: $f" >&2; fi
  done
  set -- "${KEEP[@]}" "$@"     # extra files given after --fast run too
  [[ $# -eq 0 ]] && { echo "tools/test.sh --fast: tools/test_fast.txt is empty" >&2; exit 2; }
fi
```

Also add to the usage header: `tools/test.sh --fast [res://more.gd]   the quick list in one process, plus any files you name`.

Two things go with it:
- `tools/test_parallel.py`, after it saves `timings.json`: write `tools/test_fast.txt` with every file whose time is under 5.0 and that is not in `SOLO`, sorted. About 8 lines of Python.
- `tools/heavy.sh`: treat `tools/test.sh --fast` as "several test files in one call" (3,100 MB asked) and do **not** refuse it in a work folder. Not checked how `heavy.sh` recognises commands; the refusal for "no path" must not trigger on `--fast`.

### `tools/verify.sh`

Before (line 58):

```bash
run_step import  "$ROOT/tools/godot.sh" import
```

After:

```bash
# Text-only checks first: no Godot, seconds. A merge that broke a content list stops here,
# before anything stands in line for memory.
run_step text    python3 -I "$ROOT/tools/check_text.py"
if [[ $FAILED -ne 0 ]]; then
  echo "==== verify summary ===="; printf '%s\n' "${SUMMARY[@]}"; echo "RESULT: FAILED"; exit 1
fi
run_step import  "$ROOT/tools/godot.sh" import
```

Before (lines 66-73, five Godot starts):

```bash
SIDE=(scripts content run boss roster numbers)
declare -A SIDE_CMD=(
  [scripts]=check_scripts.gd [content]=validate_content.gd [run]=check_run.gd [boss]=check_boss.gd [roster]=check_roster.gd)
for name in "${SIDE[@]}"; do
  while (( $(jobs -rp | wc -l) >= 3 )); do wait -n; done
  if [[ $name == numbers ]]; then side_step numbers "$ROOT/tools/check_magic_numbers.sh" &
  else side_step "$name" "$ROOT/tools/godot.sh" headless --script "res://tools/${SIDE_CMD[$name]}" & fi
done
```

After (two Godot starts; do this only once `tools/check_all.gd` from step B exists):

```bash
# scripts: its own start (it loads every script and scene). data: content, run, boss and roster
# checks in ONE start that loads content/ once (tools/check_all.gd).
SIDE=(scripts data numbers)
declare -A SIDE_CMD=([scripts]=check_scripts.gd [data]=check_all.gd)
for name in "${SIDE[@]}"; do
  if [[ $name == numbers ]]; then side_step numbers "$ROOT/tools/check_magic_numbers.sh" &
  else side_step "$name" "$ROOT/tools/godot.sh" headless --script "res://tools/${SIDE_CMD[$name]}" & fi
done
```

Before (line 85):

```bash
run_step tests   "$ROOT/tools/test.sh"
```

After:

```bash
# VERIFY_TIER=fast: the quick list only (a few minutes, fits beside other work). The default is everything.
if [[ "${VERIFY_TIER:-full}" == fast ]]; then run_step tests "$ROOT/tools/test.sh" --fast
else run_step tests "$ROOT/tools/test.sh"; fi
```

and the last line becomes `echo "RESULT: PASSED${VERIFY_TIER:+ (tier: $VERIFY_TIER)}"`, so a fast pass is never mistaken for a full one. The header comment gets the new `text` step as number 0. `docs/testing.md` and the refusal rule in `docs/helper-brief.md` ("the full check does not run in a helper folder") then need one line each: `VERIFY_TIER=fast tools/verify.sh` is allowed in a work folder once its memory is measured.

### Order to build it

1. `tools/check_text.py` and its line in `verify.sh` (small, no Godot, catches today's merge clashes). Do this first.
2. `tools/test_fast.txt` + `--fast` in `tools/test.sh` (small; one Godot run to measure time and memory).
3. `tools/check_all.gd` (medium).
4. One full check in the main folder, so the 26 never-run-together files get a time and a first joint result.

---

## Not checked

- No test, no Godot and no git command was run. Every time and memory figure is from `reports/parallel/timings.json`, `docs/testing.md` or comments in `tools/test_parallel.py`; I did not see when that timing file was last written.
- How much of the 2,400 MB per start is the content autoload and how much is the engine and GdUnit4.
- Memory and real duration of the proposed fast list; "3 to 4 minutes" and "near 3,100 MB" are estimates.
- Whether `--script` checks (`validate_content.gd` and the others) also start the `Content` autoload, which would mean a second load in each.
- The bodies of the helper functions behind the 31 no-assert tests (`test_focus_walk.gd` walkers, `_kill_and_break`, `_problems_contain`), and real duplicate tests across files (judged by file name only).
- Whether the four disk-writing test files outside the run-alone list write into the repo.
- `tools/check_roster.gd`, `tools/check_run.gd`, `tools/check_boss.gd` were counted, not read; they may already cover part of gaps 2 and 3.
- `tools/heavy.sh`: how it recognises a full test run, so the `--fast` exemption is described, not written.
- Today's actual fault reports. The gap ranking follows the four areas named in the job, not individual bugs.
- The counting is by text patterns: "names the battle scene" means the words appear in the file, and a file that loads the battle through `cue_battle_suite.gd` without naming it is undercounted.
