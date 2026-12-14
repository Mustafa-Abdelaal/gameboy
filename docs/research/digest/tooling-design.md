# Digest: tooling and enemy design

> **Read this first**
> This page boils down result 08 (Godot MCP servers and tooling) and result 15 (enemy design) into build items, checked against the repo as it is on 2026-12-14.
> Main conclusion: the best tooling win is a one-hour fix to our own check scripts (print only failures), not an MCP server. For enemies, only one-sided weaknesses and readable looks are allowed now; new enemies, elites and enemy telegraphs wait for the freeze to lift.
> One next step: make `tools/verify.sh` and `tools/test.sh` print only failing lines (item 1), and fix the test that is red today (item 2).

Terms used. **MCP server**: a helper program that Claude Code can call for extra tools. **godot-mcp-runtime**: one such server that keeps a running copy of the game open so an agent can take quick screenshots and press keys. **Freeze**: the rule in `docs/roadmap.md` that no new waves, bosses or systems are built until phase E (proving a second backdrop and character swap). **Shield layers**: an enemy count where every hit removes one layer; at zero the enemy is "broken" (loses a turn, takes more damage). **Flat damage cut**: a fixed number taken off every hit, so many small hits lose more than a few big ones. **Telegraph**: showing the player a big enemy hit before it lands (today only the boss has it).

## 1. Build items

| # | Name | What it does and why it matters | Files or tools | Depends on | Size | Kind | Allowed during the freeze? |
|---|---|---|---|---|---|---|---|
| 1 | Short failure output for the check scripts | When a step fails, `tools/verify.sh` dumps that step's whole log (about 140 KB, roughly 35,000 tokens in the agent's context). Print only the failing lines and keep the full log on disk, with its path. | `tools/verify.sh`, `tools/test.sh` | none | 1 | QUICK WIN | Yes: tooling only, no gameplay |
| 2 | Fix the test that is red today | `test_tweak_hero_attack_in_data_raises_damage` fails (checks the damage formula against the shipped Ashbrand and Mire Gnawer data). A red `verify.sh` hides real new failures. | `tests/unit/combat/test_damage.gd` line 85, `content/characters/ashbrand.tres`, `content/enemies/mire_gnawer.tres` | none | 0.5 to 1 | QUICK WIN | Yes: test fix; do not retune shipped balance to make it pass |
| 3 | One-sided Hollow Sentinel | Today it has both 3 shield layers and a flat cut of 25, so half the heroes do better with Light and half with Heavy and the player learns nothing. Set `shield_layers = 0` and `flat_damage_cut = 30` (25 if harsh) so "plated, use Heavy" reads. | `content/enemies/hollow_sentinel.tres`; play via `content/sandbox.tres` | none | 1 to 2 | QUICK WIN | Yes: data-only change to an existing enemy, in a number that already lives in `.tres` |
| 4 | Gnawer and Sentinel as two readable looks | The Gnawer and the Brute share almost the same brown (placeholder colours differ by a hair). Give each role one silhouette and one accent colour (grunt dull bronze, guard steel blue) and the four clips (idle, attack, hit, death). | `content/skins/mire_gnawer_default.tres`, `content/skins/hollow_sentinel_default.tres`, enemy models and clips | none | 6 to 12 | BUILD | Yes: this is golden-battle art, the stated work |
| 5 | Role badge on enemy nameplates | A small icon or colour on each enemy's nameplate, read from data, so "guard" or "healer" shows before the first turn. | `game/battle/` HUD scenes, one new field on `game/content_types/enemy_data.gd` | item 4 (needs the roles settled) | 4 | BUILD | Partly: readability is allowed, but a new data field is a small system. Do it only inside golden-battle UI polish, and only for the two enemies in use |
| 6 | Trial of godot-mcp-runtime | A live game the agent can screenshot in about 1 s (instead of 47 s per `tools/screenshot.sh`), inspect and press keys in. Trial for a day; adopt or remove. | `claude mcp add` in local scope (not a committed `.mcp.json`), `tools/lib_capture.sh` display settings, `.gitignore` | item 1 | 5 to 6 | BUILD (needs the owner to approve the install on their PC) | Yes: tooling, but it must never open a window on the owner's desktop |
| 7 | Check that data follows the telegraph rules | A content check that warns when an enemy with a telegraphed move also has shield layers (layers break the charge almost every time) or a break line outside 0.25 to 0.30. Keeps future elites honest. | `tools/validate_content.gd`, `game/content/content_validator.gd` | none | 1 | BUILD | Yes for the check itself; it only matters once item 9 exists |
| 8 | Telegraph for any enemy, not just the boss | `battle.gd` only builds the charge aura and marker when a boss exists, so a telegraphed elite is invisible on screen. Show it for any charging enemy. | `game/battle/battle.gd` (`_setup_boss`, `_present_telegraph`) | none (but wait for the boss presentation split) | 8 | BUILD | No: boss presentation is frozen until phase D, and nothing needs it until item 9 |
| 9 | Four new enemies as data (Reed Stalker, Bog Mender, Hollow Herald, Mire Warden) and easy and hard pools | Gives the middle of a run some danger (today easy fights cost 7% HP, hard 12%, only the boss hurts). | `content/enemies/`, `content/statuses/`, `content/encounters/`, `content/run/run.tres` | items 7, 8, 10 | 8 | BUILD | No: new enemies and waves are frozen until phase E |
| 10 | "Use this move only if an ally is hurt" | The healer AI heals even when nobody is hurt, because enemy moves are picked by weight only. | `game/combat/battle_sim.gd` (`_resolve_enemy_turn`), `game/content_types/enemy_move_entry.gd` | none | 4 plus tests | BUILD | No: new sim rule |

Skipped on purpose: the editor-driving servers (godot-ai, Godot MCP Pro at $15, GDAI at $19) because they need the Windows editor open on the desktop; Slay-the-Spire-style intent for every enemy (a core sim change); `gdformat` over the whole repo (it would rewrite 161 files while two sessions share the repo); a CI setup (belongs to the workflow brief, still open).

## 2. How sure are we

**1. Short failure output.** Verified: result 08 ran a failing `verify.sh` and measured 140,593 bytes, 64,410 once colour codes are stripped, about 31,900 in non-PASSED lines. The token figure (about 35,000) is a guess at 4 characters per token. Does-it-hold check: after the change, run `tools/verify.sh` while item 2 is still red and count printed bytes (target under 5 KB), and confirm the full log path is printed. Measured on Linux, but this is shell text handling, so WSL2 plus the Windows `Godot.exe` changes nothing here.

**2. Red test.** Verified: failing at line 85 in result 08's run; I re-ran `tools/test.sh res://tests/unit/combat/test_damage.gd` today and it still fails (1 of 6). The cause is a guess (result 08 blames a content change in two commits; I did not find it). The first check: print `after` and `_expected(...)` in the test, then compare with the Ashbrand and Gnawer values. A far larger real number than expected (625 against 192) hints that the test's formula misses a hit count or a weapon, not that balance is wrong.

**3. One-sided Sentinel.** Verified by bot runs in result 15: with cut only ("Plated") all 6 heroes favour Heavy; with layers only ("Shelled") 5 of 6 favour Light; today's mix splits 3 and 3. A cut of 40 was run (Light did 0 to 27 damage, too harsh); 30 is a guess and was not run. The "does it read" part is a guess: bots do not show whether a player sees it. First check: set the two lines, play `content/sandbox.tres` three times, ask whether "use Heavy on the Sentinel" is obvious within two turns. If not, try 25.

**4. Two readable looks.** Read, not run: the colours (`mire_gnawer_default.tres` 0.45, 0.35, 0.2 and `marsh_brute_default.tres` 0.3, 0.25, 0.2 are both in the files). The silhouette and colour rules come from Valve's Team Fortress 2 paper and talk (verified by reading them) but were never tried on screen. First check: one `tools/screenshot.sh` still of the sandbox battle with the new colours; `visual-qa` for broken things, the owner for taste. The four-clip set depends on the open model brief (16), which result 15 itself defers to.

**5. Role badge.** A design guess. Result 15 only costs it at half a day and rates it low risk; no code was read for the nameplate. First check: open the enemy nameplate scene and see if a data-driven icon slot can be added without touching `battle.gd` logic.

**6. godot-mcp-runtime trial.** Verified in a scratch run: 4.3 s to start, then 0.6 to 3.1 s per screenshot, scene tree in 0.28 s, key input works, `project.godot` is restored after stop. Not verified: anything on the owner's setup. Everything ran on Linux Godot under `xvfb` with software Vulkan (lavapipe). That is the same route `tools/screenshot.sh` already uses, so it should carry over; what it does not prove is real-time speed on the owner's graphics card, and the battle ran at about 2 frames per second there, so motion and feel are not judged this way. The Windows `Godot.exe` plus WSL2 networking was never tried; result 08 avoids it on purpose. Also verified: the server cannot pass our own command-line arguments, which matters (section 3). First check (15 minutes): install in local scope, start the battle scene, take one screenshot, and confirm no window appears on the Windows desktop. Kill the trial if one does.

**7. Telegraph data check.** Verified: in result 15's test, an elite with 4 to 10 layers almost never fired its charge; with 0 layers and break line 0.25 it fired in about 29% of fights (73 of 255) and in 171 of 260 at 0.35. The 0.25 to 0.30 range is a guess from that. First check: write the check, run `tools/validate_content.gd`, and see that the current boss files (break lines 0.12 and 0.10) trigger a warning or are exempted; decide that before adding it.

**8. Telegraph for any enemy.** Verified by reading: `_present_telegraph` returns early without a boss HUD, and a test elite with no phases charged and broke correctly in the sim. Cost (about a day) is a guess; result 15 notes `_boss` is assumed single in several places. First check: grep `_boss` in `game/battle/battle.gd` and count how many places assume one boss.

**9. New enemies.** Verified: the four test enemies passed `tools/validate_content.gd` (290 files, 0 problems). Numbers are starting points from bot play, not tuned; the "aware" bot did worse than the simple one, so it says little about skilled players. Run on Linux headless; nothing about WSL matters for the sim. First check after the freeze: re-run `tools/balance_sim.sh --mode=run --runs=20 --seed=1`.

**10. Move condition.** Verified by reading that no such rule exists. The Mender's heal strength (15 percent, maybe 25) is a guess, the rest of the cost is an estimate. First check: write one test where the healer faces a full-HP squad and assert it does not heal.

## 3. Where the results disagree or overlap

- **Result 08 (Godot MCP and tooling) against results 10, 11 and 12 (game feel, camera, ultimates).** Those three rely on `--rehearse=welt` (a small fixed battle) started with a command-line argument, and result 12 adds `--rehearse-move=ultimate`. Result 08 found godot-mcp-runtime cannot pass our own arguments, so the live-game route cannot start rehearsal mode directly; it would have to press keys or run a script instead. And the rehearsal tool is built for the owner to tune feel in a real window, while result 08 says its route runs at about 2 frames per second and cannot judge feel. So the server helps broken-thing checks only, not tuning.
- **Result 08 against result 09 (rendering and lighting).** Both measured on a software renderer. Result 09 says so itself and asks the owner to read frame time on their PC. The same caveat applies to every speed figure in result 08.
- **Result 08 against results 11, 13 and 05 (camera, animation checks, effects library).** Each of those proposes new automatic checks (for example the camera framing test, new animation limits). If they all go into `tools/verify.sh`, its output and run time grow; that makes item 1 more valuable, and the whole suite already takes about 98 s.
- **Result 15 (enemy design) against results 10 and 12 on the freeze.** All three want boss and cinematic presentation work in phase D. Result 15's telegraph for any enemy (item 8) fights for the same code in `battle.gd` (the spec in `docs/specs/07-golden-stage.md` splits it into a cue player, camera director, HUD and boss presentation). Do item 8 only after that split.
- **Inside result 15.** Its roster table says the Mender needs "a small" code change, while its plan table puts it at half a day plus tests; and the encounter test said killing the healer first was worse than hitting the strongest attacker, yet the roster still counts "kill priority" as the healer's lesson. Treat the healer as unproven.
- **Result 15 against `docs/testing.md`.** Same boss number: testing.md reports a 47% win rate for Short runs; result 15's own 20-run check gives 50%. These agree.
- **Result 15 against the model brief (16, still open).** Result 15 says enemy looks are "part of" brief 16's work. Until that lands, item 4 has no owner.

## 4. Already stale?

- **"verify.sh prints the whole log of a failing step"** (result 08): confirmed at `tools/verify.sh` lines 38 to 41 (`cat "$log"`). The script now has 8 steps (new: `run`, `boss`, `roster` checks), so the log of each is separate; the "140 KB" figure was not re-measured. The header comment at line 9 says a passing run prints only the summary, which is true.
- **"verify.sh is red on main, one test, line 85"** (result 08): partly stale. Still confirmed at `tests/unit/combat/test_damage.gd:85`, but `docs/STATE.md` line 37 lists three known failures from 2026-12-13 (the attack tweak, an endless autoplay run, a three-copies merge), so "one failing test" understates it. Not re-run in full.
- **"`.mcp/` is already in `.gitignore`"** (result 08): wrong. `grep mcp .gitignore` finds nothing. The trial in item 6 must add `.mcp/` to `.gitignore` first (the server writes screenshots there). Fix result 08's claim, not the file.
- **"47 s screenshot"** (result 08): `docs/testing.md` says about 50 s; consistent, not re-run.
- **No `.github/` folder** (result 08): confirmed, there is none.
- **`battle.gd` lines 888 to 900 (`_setup_boss`), 902 (`_is_boss`), 1368 to 1371 (`_present_telegraph`)** (result 15): confirmed at `game/battle/battle.gd` lines 888, 902 and 1368 and the early return on `_boss_hud == null` at line 1371.
- **`battle_sim.gd` lines 708 (`_resolve_enemy_turn`), 754, 779** (result 15): confirmed. Summons: moved; `_summon` is now at line 886 (result said 874 to 885).
- **Sentinel has 3 layers and a cut of 25** (result 15): confirmed at `content/enemies/hollow_sentinel.tres:26` and `:30`. Marsh Brute has 2 layers: confirmed at `marsh_brute.tres:26`.
- **`bog_ambush` is Gnawer plus Sentinel and drives the sandbox** (result 15): confirmed in `content/encounters/bog_ambush.tres` and `content/sandbox.tres:15`. It is also read by `tests/integration/test_content_registry.gd`, so adding a Gnawer needs that test checked.
- **Gnawer and Brute colours** (result 15): confirmed in the two skin files, `placeholder_color` lines 12 and 13.
- **The uncommitted work in the tree** touches `tools/validate_content.gd` (10 lines added by the effects session). Item 7 edits the same file, so it must wait for that session's commit.

## 5. Questions for the owner

1. **Install godot-mcp-runtime on your PC for a one-day trial?** It runs a small program from npm with your user rights, and it can run GDScript in the game (it asks you first). It costs nothing and should not show a window.
   - A: Yes, trial it after item 1 (my pick: it is the only option that adds a live, inspectable game without putting an addon in the repo; remove with `claude mcp remove` if it opens any window).
   - B: Not now; keep the screenshot scripts only.
2. **Sentinel read: plated (Heavy wins) or shelled (Light wins)?** Changes the feel and the enemy's identity.
   - A: Plated, `flat_damage_cut = 30`, no layers (my pick: the golden battle then has a clear "use Heavy" enemy, and Gnawers stay neutral).
   - B: Shelled, more layers, no cut.
3. **Enemy colour direction.** Result 15 suggests bronze for grunts and steel blue for guards on a dark base, keeping gold and white for the heroes and boss. This changes art direction.
   - A: Accept it as the starting palette (my pick, easy to change in the skin files).
   - B: You pick the colours.
