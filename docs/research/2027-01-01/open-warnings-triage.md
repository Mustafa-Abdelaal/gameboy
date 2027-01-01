# Open warnings from the 31 December day shift, and what closes each one

> **Read this first.** About a dozen small automatic tests and a few quick runs close the warnings a computer can check.
> Most of the rest need a picture, or you playing and listening.
> Several warnings on the results page are already fixed (table E).

Written on 1 January from `docs/morning/2026-12-31-day-shift.md` ("the results page") as it stood at 16:28, and from
`docs/queue.md` ("the queue"). Nothing was run: no Godot, no tests, no pictures.

## Words used here

- **Test:** a small program that checks one rule and says pass or fail.
- **Still:** one frozen picture. **Strip:** several stills of one move in a row. **Film:** a short video of a move.
- **Run:** the node-map mode with its shop. **Hub:** the team screen between fights.
- **Ultimate:** a hero's biggest move. **Back row:** heroes behind the front line, played by the computer.
- **Follow-up:** an extra attack that fires by itself. **Stand:** the spirit fighter beside a JoJo hero.
- **Skin:** a second look for a hero. **Clip:** one saved animation.
- **Import:** Godot reading new files. **Content check:** a script that checks the game's data files.
- **Row:** one line of the queue, with a short code such as `BH3`.

## The five groups

- **A:** a cheap automatic test (or just running an existing one) can close it.
- **B:** one still or strip can close it.
- **C:** only you can close it, by playing, listening or deciding.
- **D:** it needs real building work.
- **E:** stale: later work already fixed or checked it.

"Line 17" means line 17 of the results page. "New" in the source column means the "New from" lists (lines 12 to 500).

## Every open warning (groups A to D)

### Battle screen and rules

| What is unproven or missing | From | Group |
|---|---|---|
| A lost run fight being saved at once | New, line 55 | A |
| A follow-up attack playing on the battle screen | New, line 156 | A, then B |
| Turn list redraw after a speed change | New, line 61 | A, then B |
| Archer's one-hit heavy: every-hero heavy test not run | New, line 17 | A (run) |
| Train's default-look switch: battle tests not run | New, line 14 | A (run) |
| Follow-up and back-row ultimate never seen | New, line 156 | B |
| "Who steps in?" when two heroes fall at once | New, line 16 | B |
| The six statuses enemies now leave, on screen | New, line 18 | B |
| Statuses that raise damage dealt or taken | New, line 76 | D (no hero uses one) |
| Enemy statuses always land; numbers are guesses | New, line 18 | C |
| Some enemies now play their entrance on a new wave | New, line 29 | B, then C |
| Acheron and Kafka: hero nearly out of view once | Section 3 | B |
| Attack clips can loop (Sonic Rush) | Queue row `BH3` (clips that never stop) | D |
| Alice's harmless `material is null` lines | Section 3, row `F25` (that error) | D |

### The run, its screens and saves

| What is unproven or missing | From | Group |
|---|---|---|
| "…" cut on a very long hero name in the hub | New, line 90 | A |
| Full check and the fast test mode never run | New, lines 74, 87, 88 | A (run) |
| Click-through walk of a run not run since the shop fixes | New, line 21; row `R14` (that script) | A (run) |
| Win numbers only for some map sets | New, line 138 | A (run) |
| Numbers changed after the last balance run | New, lines 17, 18, 34 | A (run) |
| Saved-run lines and "could not be loaded" message | New, line 15 | B |
| "Restart?" question in the pause box | New, line 20 | B |
| Pause box words after a fight is decided | New, line 43 | B |
| "Sold out" line in both shops | New, lines 21, 44 | B |
| Run screen fixes never looked at | New, lines 207, 301 | B |
| `run_faults2` pictures older than the last fixes | New, line 277 | B |
| Main menu, boss and real button clicks unseen | Section 3, line 795 | B, then C |
| Save-on-win never tried by hand | Section 3, line 748 | C |
| Save is written straight over the old one | Code, see note 1 | D (no row) |
| Impossible values in a save are accepted | Code, see note 2 | D (no row) |
| "Merged!" missing for some hero and all weapon merges | New, line 301 | D (no row) |
| Restarting a losing run fight is free | Question 1; row `RD6` (retry a lost fight) | C |
| A full back row is a free second squad | Question 2 | C |

### Heroes, looks and effects

| What is unproven or missing | From | Group |
|---|---|---|
| A portrait for every playable hero stays unchecked | Found while checking line 155 | A |
| Developer notes could come back in hero and move text | New, line 336 | A |
| New hit colours of Acheron and Kafka | New, line 315 | B |
| Train: new default look, pistol, body in a fight | New, lines 14, 96, 140 | B |
| Kiana's pistol in a fight | New, line 308 | B |
| Four battle-screen fixes (Stand on self-heal and others) | New, line 61 | B |
| Small silver enemy's weapon shading | New, line 33 | B |
| Archer's heavy and light never seen moving | New, lines 17, 206, 326 | B, then C |
| Josuke, Minato, Hashirama, Shisui never watched | New, lines 114, 146, 227 | B, then C |
| Jingliu, Silver Wolf, Joseph, DIO never watched | New, lines 72, 89, 189, 285 | B, then C |
| Giorno, Jolyne, Jotaro never watched | New, lines 82, 84, 86 | B, then C |
| DIO's and Giorno's ultimates since they take the screen | New, line 54 | C (film) |
| Jingliu's ultimate never seen | New, line 152 | C (film) |
| New moves of Acheron, Kafka, Welt, Alice not watched | Section 3; row `SW3` (watch new moves) | C (films) |
| Madara's fire not matched to his new light | Section 3; row `MC8` (that light) | D |
| Train: no shop row, Hades has no colours, face still | New, lines 140, 172 | D (no row) |
| Silver Wolf: big gun points sideways in heavy | New, line 189; row `H3a` (her effects) | D |
| Joseph: no clacker balls, stiff scarf, ultimate jump | New, line 72 | D (no row) |
| Jolyne: patch in her fringe, orange portrait | New, line 84 | D (no row) |
| Jiraiya not "ready" (bent joints) | New, line 231; row `H21d` (Jiraiya) | D |
| Acheron and Kafka: ready check says not ready | Section 3 | D (no row) |
| Himeko's short moves and full ultimate | Queue row `HM1` (that job) | D |
| Naruto's Shippuden outfit | Question 6; row `H59` (that look) | C |
| Archer light button shows the wrong picture | Asked 14:55; row `G8` (his buttons) | C |

### Sound

| What is unproven or missing | From | Group |
|---|---|---|
| Acheron, Kafka, Himeko, Jingliu voices and sounds | New, lines 48, 51, 245, 344 | C |
| Naruto, Kenshiro, Sonic, Kurama sounds | New, lines 25, 60 | C |
| Enemies' own sounds | New, line 29; row `EN6` (enemy sounds) | C |
| Run screen sounds | New, line 39 | C |
| Shirou, Raiden Mei, Kiana, Jotaro voice lines | New, lines 23, 31, 49 | C |
| Phainon, Gilgamesh sounds; Sonic's trimmed crack | New, lines 47, 53 | C |
| Thud under light hits may ring too long | New, line 56 | C |
| 9 trimmed late sounds; 23 late swings left | New, line 475 | C |
| Translated subtitles not checked | New, line 51 | C |
| Madara's 241 unpacked sounds, to pick from | New, line 30 | C |
| Josuke, Jolyne, Joseph and others have no sounds | New, lines 72, 84 | D |
| Silver Wolf is silent | Running now; row `H3a` | D (built, not joined) |

### Shift set-up

| What is unproven or missing | From | Group |
|---|---|---|
| "Refuses to open a window" commands have no test | Queue row `SP1` area, see note 3 | A |
| Films built on the graphics card: no real film yet | Section 3, line 800; row `F5` (those commands) | D |
| Slow disk makes Godot jobs wait | Section 3; rows `SP1`, `SP16` (memory guard, faster disk) | D, and C |
| Six disk commands and 82 GB of old film copies | Question 4 | C |
| JoJo-style download program for Jujutsu Kaisen | Question 5 | C |

Note 1: `game/run/save_store.gd:212-214` opens the save file and writes into it. A crash half way through loses the
run. The fix is to write a second file and then rename it.

Note 2: `game/run/run_state.gd:262` checks that saved values are the right kind, and lines after it do the same for heroes.
A map position such as -5 passes (`:247` only rejects positions past the end). A test today would fail, so it is a small
fix with its test, not a test alone.

Note 3: the refusals are in `tools/screenshot.sh:45-47`, `tools/godot.sh:59-61` and `tools/smoke_run.sh:11`.
`tools/_test/` holds only `test_catchup.py` and `test_heavy.py`.

## Already fixed or checked (group E)

| Old warning | Proof |
|---|---|
| Pause "Restart" throws a win away (line 22) | `tests/integration/test_battle_end_screens.gd:389` |
| F9 not tested after a decided fight (line 55) | same file, `:419` |
| F9 restarts an endless run (section 3) | developer only: `tests/integration/test_battle_scene.gd:226` |
| Glowing back-row ultimate button does nothing (line 156) | same file, `:207` and `:216` |
| Turn list ignores the back row's longer wait | `tests/unit/combat/test_wave_start_and_assist_wait.gd:45` |
| Free shop refills without end (lines 44, section 3) | `tests/unit/run/test_shop_refresh.gd:43`, `:109` |
| No message when a shop is emptied (line 44) | same file, `:138`, `:154` |
| `--boss` or the walk-through deletes your save (line 50) | `tests/unit/run/test_run_end.gd:142`; commit `b35c0643` |
| Merged hero shows old health and attack (section 3) | `tests/unit/run/test_run_messages.gd:44` |
| Old save never offers a newer hero (line 494) | same file, `:57` |
| Team-screen messages cover name tags | `tests/unit/run/test_hub_screen.gd:511` |
| Squad pick "Space" hint outside the window (section 3) | `tests/unit/run/test_run_hints.gd:21` |
| Jingliu and Himeko show a letter square (line 155) | `content/skins/jingliu_default.tres:14`, `himeko_default.tres:12` |
| Train's portrait is a letter "T" (line 172) | `content/skins/train_base.tres:12` |
| Acheron and Kafka: no hit style (section 3) | commit `f638af90`, joined in `3ee2e718` |
| Acheron and Kafka: no face, voice or sounds | joined 00:53 and 02:29 (lines 245, 315); portrait `kafka_default.tres:18` |
| Giorno's Stand and support text unproven (line 61) | `test_companion_battle.gd:223`, `tests/unit/test_support_text.gd:25` |
| "At everyone" boss warning (line 61) | `tests/unit/battle/test_telegraph_words.gd:5` |
| Developer notes on screen (section 3) | commits `0374b3cc` (21:43) and `57d38dc3` |
| Long run not measured (section 3, line 262) | `docs/research/2027-01-01/balance-after-rule-fixes.md` |
| Stack limits in data; Himeko's shield text (line 156) | lines 151 and 154 (`8bf2b19e`) |
| No film finished since 17:32 (section 3) | row `SW3` says films finish again |
| Data check did not finish (line 340) | later runs: 1499 files, 0 problems (line 29) |
| Last merge and 23:00 join not retested (lines 308, 439) | later test runs (lines 62, 87, 1116) |
| Jotaro and Kiana got no voice lines (line 49) | lines 23 and 31 |

### Where the results page and the queue disagree

| Says one thing | But |
|---|---|
| Row `BH5` (F9 for developers only): READY | Built: line 154, commit `8bf2b19e`, test above |
| Row `BH7a` (Acheron, Kafka hit effects): waits for a join | Joined: `3ee2e718`. Only its pictures are left |
| "Running now": weapon trails still being built | Commit `67f6b81f` waits on `work/helper-16` |
| "Running now": Silver Wolf sounds still being built | Commits up to `292edb74` wait on `work/helper-17` |
| "Back from helpers, not joined yet: Nothing" | Both of the above |
| Question 3 (may follow-ups chain?): open | Built as your pick, see below |
| "Nothing is open here. All eleven were answered." | It sits under open questions 6 and 07:55 |

Question 3 asks whether follow-up attacks may chain between heroes, with each hero firing once per action. The build does
exactly that (`tests/unit/combat/test_follow_up_attack.gd:111` and `:120`). It can be marked closed.

The two "waits on a branch" lines were true when I looked. The coordinator may have joined them since.

## Group A as a ready job list

Cheapest first. "No test yet" means I searched `tests/` and `tools/_test/` by name and key words and found none.

### Job 0: only run things (coordinator or one helper, no new code)

- `tests/integration/test_walk_home.gd` (every hero's heavy, closes the Archer warning).
- The battle screen tests in `tests/integration/` (closes the Train default-look warning).
- `tools/smoke_run.sh` (the click-through walk, with its own save folder).
- `tools/balance_sim.sh --mode=run` for short and normal on other seeds (a seed is the number that fixes a map).
- In the main folder only: `tools/verify.sh` (the full check).
- **Done when:** each has a pass or fail line, and any failure is written down.

### Job 1: no battle screen needed (one Sonnet helper, about 9 tests)

| # | Test file | It asserts |
|---|---|---|
| 1 | `tests/unit/test_hero_info.gd` | no name or description in `content/` says "placeholder" |
| 2 | `tests/unit/ui/test_pictures.gd` | every playable hero's default skin has a portrait |
| 3 | `tools/_test/test_refusals.py` (new) | `screenshot.sh --windowed` refuses with no terminal |
| 4 | same | `godot.sh editor` refuses with no terminal |
| 5 | same | `godot.sh run` refuses with no terminal |
| 6 | same | `smoke_run.sh` refuses a Windows `Godot.exe` |
| 7 | `tests/unit/combat/test_balance_sim_ultimates.gd` (new) | the tester fires a charged front-row ultimate |
| 8 | same | it counts a back-row ultimate as back-row |
| 9 | `tests/unit/run/test_hub_screen.gd` | a very long name tag shrinks, ends in "…", stays in its tile |

- Read: `tools/balance_sim.gd` (lines 80 to 110), `game/run_ui/hub_board_view.gd` (lines 340 to 365),
  `tests/unit/ui/test_pictures.gd`, the three refusal spots in note 3.
- For tests 3 to 6, point `GODOT_BIN` at a harmless stand-in program, so a broken refusal can't open a real window.
- Test 2 may fail on a hidden hero. That is a finding to report, not a reason to weaken the test.
- **Done when:** the four files pass, and each test fails if the thing it guards is undone by hand once.

### Job 2: battle screen tests (one Sonnet helper, 3 tests, slower)

| # | Test file | It asserts |
|---|---|---|
| 10 | `tests/integration/test_battle_end_screens.gd` | a lost run fight is saved before the ending plays |
| 11 | `tests/integration/test_battle_scene.gd` | a follow-up plays and the screen asks for the next move |
| 12 | `tests/integration/test_battle_hud.gd` | after a speed change the turn list matches the rules' order |

- Read: `test_battle_end_screens.gd:193-250` (test 10 copies the won-fight test), `game/battle/battle.gd` around
  lines 2015 to 2035 (follow-up) and 2813 to 2870 (turn list), `tests/unit/combat/test_follow_up_attack.gd`.
- Existing nearby tests check only the won fight (`:193`), the pacing of a follow-up
  (`tests/unit/battle/test_ultimate_pace.gd:41`) and the list drawn once (`test_ult_focus.gd:190`).
- **Done when:** the three tests pass on their own, run one file at a time.

## Group B as a picture list

Tools are described in `docs/testing.md` (lines 130 to 185). Use the graphics card (`CAPTURE_GPU=1`), one heavy job at a
time. `move_strip.sh` takes one move per start. For several heroes in one start, write a small film script and run it
with `tools/capture_clip_script.sh`.

| Hero or screen | Pictures wanted | Tool |
|---|---|---|
| Himeko | her follow-up in a fight | `capture_clip.sh --rehearse=himeko` |
| Any back-row hero | back-row turn and ultimate | film script |
| Train | standing, basic, heavy, ultimate | `move_strip.sh` per move |
| Kiana | a pistol move | `move_strip.sh` |
| Archer | light and heavy, with effects | `move_strip.sh` |
| Acheron, Kafka | one hit each; the step back | `move_strip.sh` |
| Josuke, Minato, Hashirama, Shisui | every move once | film script |
| Jingliu, Silver Wolf, Joseph, DIO | every move once | film script |
| Giorno, Jolyne, Jotaro | every move once | film script |
| Enemies | new statuses under a hero; entrance on wave 2 | `capture_clip.sh`, `--enemy=<id>` |
| Small silver enemy | its weapon up close | `screenshot.sh` or `capture_clip.sh` |
| Menus and hub | hints, reasons on greyed buttons, long lists | `menu_film.gd`, many shots in one start |
| Shops | "Sold out" in hero and item shop | film script (needs a bought-out shop) |
| Pause box | Restart question; "already won" words | film script (needs a fight in that state) |
| Saved run | the refund line and the load-failure box | film script (needs a prepared save) |

The full-body picture tool `tools/anim/sheet.sh` draws the body only, without effects. It is no use for Archer's or
Acheron's effect warnings.

A strip shows broken things (missing pieces, wrong pose). Whether a move feels good stays yours.

## Group C: your list, in the order you would meet it in one run

1. **Main menu and length choice:** click around; try "New run", then back out.
2. **Squad pick and shop:** listen to the buy sound. Empty the shop and read the "Sold out" line.
3. **Map:** listen to the step, level-up and reward sounds.
4. **Fight start:** listen to the heroes' opening lines and the enemies' entrance.
5. **Moves:** listen to each hero's basic, light and heavy. Is the thud on light hits too long? Is any sound late?
6. **Feel:** Archer's one-hit heavy and new light; the Josuke, Minato, Hashirama and Shisui moves; the JoJo heroes.
7. **Numbers:** Acheron and Kafka kits, the enemy statuses and Himeko's follow-up are first guesses. Too strong or weak?
8. **Ultimates:** DIO, Giorno and Jingliu. Any jump, or a Stand leaving too early?
9. **Losing:** leave a fight you are losing and press Continue. It restarts free. Keep that? (Question 1.)
10. **Back row:** fill it and see if it is too strong. Should attacks on everyone hit it too? (Question 2.)
11. **End screen:** win, press "Main menu", press Continue. The win should still be there.
12. **Difficulty:** are the bosses too easy or too hard?

Outside the game:

- Pick Madara's sounds: `F:\Projects\gameboy\reports\morning\2026-12-31-day\madara_pack_sounds\LIST.md`.
- Late swing sounds: `docs/research/2026-12-31/late-sounds.md`.
- Archer's light button picture (yes or no to the follow-up picture).
- Naruto's Shippuden mod into `F:\Projects\gameboy\inbox\`.
- The six disk commands in `docs/plans/disk-speed.md`, the old film copies, and FModel (question 5).

## What I could not sort, and why

- **Eight unused names in four skins (line 40).** Later tidying may have removed them. Running
  `python3 -I tools/check_content_fast.py` would show it; I did not run it.
- **The two map labels, Gintoki's cut face and Madara's dark shop face (section 3, seven faults).** The page says the
  faults were fixed, but its pictures are older than the last fixes. I put them under the `run_faults2` picture line.
- **Gilgamesh's stand-in move names.** Reported fixed by the 21:43 text change; I did not open his data to confirm.
- **Rows I did not look into.** This covers warnings on the results page, not every open queue row.
- **Group D "no row" items.** I matched rows by name. One may exist under a wording I did not search for.
- **Line numbers** refer to the results page at commit `3ed16e5f`. They move when the page is edited.
