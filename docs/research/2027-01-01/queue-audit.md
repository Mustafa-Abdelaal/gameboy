# Queue audit: rows of `docs/queue.md` that no longer tell the truth

> **Read this first.** A check of the queue against `main` up to commit `e1371910` (1 January 16:43); nothing was run or played.
> 247 open rows read (8 of them skipped as being worked on now). 32 rows look stale; the tables say how sure each finding is.

Words used here: a **commit** is one saved change in git (the project's history tool), named by a short id. A **row** is one line of
the queue. "By code" means I read the file; "by commit message only" means I did not open what it changed.

## Already built (all or part)

| Row | Queue says | What is true | Proof | Suggested state |
|---|---|---|---|---|
| HR4 Kenshiro's voice | READY, not in game | 7 voice files are wired. Nobody has listened | `10a42132` 1 Jan 14:20, joined as `ccc4d86d` 14:52; `content/audio/sounds/kenshiro.tres` | DONE (owner listens) |
| SV4 Kafka sounds | READY | Her move sounds are wired | `3e2c1ca2` 1 Jan 02:06; `content/audio/sounds/kafka.tres` names the move files | DONE |
| SV5 Acheron sounds | READY | Her move sounds are wired | `3e2c1ca2` 1 Jan 02:06; `content/audio/sounds/acheron.tres` | DONE |
| SV2 Sonic voices and sounds | READY | Wired as job 1 of row SP10 (46 sounds for Sonic and Kurama; 1 Sonic sound unused) | `ac571a25` 1 Jan 11:27 "Sonic's and Kurama's sounds wired" (count from row SP10) | DONE |
| NV13 "Stop", not "Node" | READY | Run screens already say "stops"; I found no on-screen text with "Node" | `game/run_ui/run_difficulty.gd:129`, `run_screen.gd:144`; `db57bb28` 31 Dec 17:57, `7fc9f0ba` 31 Dec 19:36. Text search only | DONE |
| SP8 Run holes | READY | All three listed fixes are in. Only the owner question (a lost fight can be redone with Give up, then Continue) is left | Restart hidden: `game/main/pause_menu.gd:82`. Ask before leaving: row NV2, `afe0632a`. Free refresh: `4b6aa58e` 1 Jan 13:17, `12962b1f` 14:29 | FOR OWNER |
| H53 DIO, Giorno, Joseph | "DIO DONE ..." (does not start with DONE) | All three and DIO's left-overs are done | The row's own commits `54faa449`, `7ccd23ca`, `7e82a245`, `8961e452` | DONE, move to `queue-done.md` |
| F27 Trial of wait_for.sh | READY, next two helpers | The helper brief already makes `tools/wait_for.sh` the one way to wait, and helpers have used it | `docs/helper-brief.md:40` and `:57`; first added `6bc0cfec` 1 Jan 00:15 | DONE |
| SP10 Sonic and Kurama sounds | IN PROGRESS, "Left: old sound scripts and music files" | All jobs are back and that "Left" list was cleared. Still missing: Naruto's voice and Kenshiro's hit sounds (no files on this PC) | `9a1eca6d` 1 Jan 14:18 removed the scripts; `assets/audio/music/` has no `battle_loop.wav` or `menu_loop.wav` | DONE, with the two gaps noted |
| SP15 Menu gaps | READY, "the rest is open"; also says a run-over test fails | Done: key hints on the five screens, "stops" wording, run-over screen fits, Himeko and Jingliu head pictures. Open: hard cut at fight end, status icons with no words, move text only on mouse hover, gamepad names coming back (not re-checked) | `44fc885a` 01:35 and `e15c6750`; `1d5e4d33` 05:01; `466a0551` 09:46; `KeyHints` is in `item_shop_screen.gd`, `run_over.gd`, `run_reward.gd`, `shop_modal.gd`, `weapon_modal.gd` | PARTLY DONE; cut the finished items |
| SV3 Japanese voice pack tool | READY | The pull tool already reads the Japanese pack. The voice skill (the written how-to) mentions the pack but not this tool | `tools/hsr_audio/pull_sounds.py:7-9`, `60beb134` 31 Dec 23:34; `.claude/skills/voice-lines/SKILL.md:32` | PARTLY DONE (only the steps left) |
| SV7 Gilgamesh, Phainon sounds | READY | Gilgamesh basic, light, heavy and Phainon basic, light are wired. Phainon's heavy still uses the shared sounds and I found no move sound for his ultimate | `f469dda8` 1 Jan 12:57; `content/skins/phainon_default.tres:54-63` | PARTLY DONE |
| HR3 Own move sounds (Gintoki, Raiden Mei, Kiana) | READY | Raiden Mei has them (Acheron's Star Rail files). Gintoki still uses shared sounds; I saw none for Kiana | Row SP10 job 3; `content/skins/gintoki_default.tres:44-53` | PARTLY DONE (Gintoki, Kiana) |
| SP14 Fewer Godot starts | "`import_clips_batch.gd` exists and nothing calls it" | The Storm route (heroes from the Naruto Storm games) calls it. The general route in `pipeline.py` still starts Godot once per clip; `board.json` is still rewritten whole | `tools/storm/into_game.py:67`; by code, no run timed | READY, narrow the text |
| H21d Jiraiya | "To finish: head picture, ..." | The head picture is in. He is still hidden and not in the test's finished list | `466a0551` 1 Jan 09:46; `assets/icons/jiraiya_sage.png` | Same state, drop "head picture" |
| H2 H1 kits | "Silver Wolf: no portrait" | She has one | `466a0551`; `assets/icons/silwolf.png` | Same state, drop that weakness |

## The wait is over

| Row | Queue says | What is true | Proof | Suggested state |
|---|---|---|---|---|
| H65 Train's long black coat | after H50 | H50 (Train as a hero) is done, hidden | Last part `d0a76778` 16:26, row H50 | READY |
| R18a Enemies grow with the run | after R17 | R17 is done. Not built: enemies already grow a little per stop, but the row's per-depth table is not there | `6068a4f5` 1 Jan 07:20; `content/run/run.tres:457-458` | READY |
| E6 Sam as a boss | after E4 | E4 is done; no Sam enemy file yet | `c665cc84` 1 Jan 16:01 | READY |
| MEM2 Tests load fewer files | after MEM1 | MEM1 is done | `7210a584` 1 Jan 03:52 | READY |
| C2a Critical buff rule | after C1a | C1a is done. C2b now waits only on C2a | `f374b83a` 1 Jan 09:59 | READY |
| BH7b Other heroes' hit effects | after BH7a | BH7a is joined | `3ee2e718` 1 Jan 00:53 | READY |
| MC9 Madara effect sounds | after MC2 | MC2 is done (sounds unpacked, for listening only) | `374acd6d` 1 Jan 14:41 | READY |
| H69c A hero's own counter | after H69b | H69b is done. Catch: its "first hero" is Cyrene, who is not in the game yet (no `content/characters/cyrene.tres`) | `9320cd23` 1 Jan 11:00 | READY for the number on the card; Cyrene part waits for her |
| H21g Sasuke | after a Storm helper is free | No Storm helper is in the list of running rows I was given | Your list, not checked by me | READY |

## The wait can never end (the work no longer exists)

| Row | Queue says | What is true | Proof | Suggested state |
|---|---|---|---|---|
| MC6 Madara assist | READY, after MC1 | Separate assist moves were removed from the game; the back row uses the hero's own attacks, so there is no assist to put the fan clips on | `48189595` 1 Jan 02:10 (removes `assist` from `game/content_types/character_data.gd`) | DROPPED |
| GW9a Madara's assist moves | READY | Same for the assist half. Madara still has a support move | Same commit; `content/characters/madara.tres:31` (`support_skill`) | Reword to support only, or drop (owner) |

## Duplicates

| Rows | Same work | Suggestion |
|---|---|---|
| SV2 and SP10 | Wiring Sonic's sounds (row SV2's line says so itself) | Close SV2 with SP10 |
| SP1 and F14 | The memory guard waiting when the disk is stuck (`/proc/pressure/io`, Linux's "how long programs wait for the disk" figure) | Keep one; neither is built |
| F21 and BH4 | BH4 says "same fix as F21" for the sword crescent (the curved slash picture) | One helper, both rows, or cut the crescent from BH4 |
| RD6 and SP8 | Redoing a lost fight by Give up then Continue, an owner question in both | Keep RD6 |
| GW8a and MC9 | Madara's own effect sounds | One job. His voice and some effect sounds exist; some sounds are still borrowed (`mydei_layer_quake_blast`, `enemy_stomp`) |
| GW9a and MC6 | Madara's assist clips | See the table above |
| NV13 and SP15 | "Node" wording | Already done in both |
| H3a with FV3 and FV8 | Silver Wolf's voice and sounds (H3a is running now) | Take Silver Wolf out of FV3 and FV8, leaving Blade and faces |
| PW5 and TX5 | Saber's light hitting several times (both ON HOLD) | Keep one row; the hold stays |

`H1` and `G3` appear in both the queue and `queue-done.md`, but as different pieces of work, so they are not stale copies.

## Names and line numbers that no longer point where the row says

| Row | What is wrong | Proof |
|---|---|---|
| BH8 | `battle.gd` lines 1713 and 2068 are now unrelated lines (the file has moved on) | Line 1713 is a bare `return`, line 2068 a boss-break case |
| BH4 | `_anime_hit` is at line 657 of `effects_player.gd`, not 668 (`_ribbon` 457 and `_flash` 362 are right) | `game/battle/effects_player.gd:657` |
| SP15 | `team_hub.gd:201` is now a keyboard hint, not the "nodes" text | `game/run_ui/team_hub.gd:201` |
| SP10 | Names `pipeline/jotaro/make_sounds.py` and two `make_*_sounds.py` tools that are gone | `9a1eca6d` |

## State words that say someone is on it, when nobody is

Based on your list of rows being worked on; I did not check the helper folders.

| Row | Queue says | Suggestion |
|---|---|---|
| LF23 Hit weight effects | RUNNING | PARTLY DONE: steps 1 to 3 joined (`39fb3f3b`), step 4 READY, step 5 waits for LF11 |
| F5 Films on the graphics card | IN PROGRESS | READY to prove (written, never filmed) |
| F7 In-between movement | IN PROGRESS | PARTLY DONE: joined, before and after films still owed |

Also: the block near the top headed "New on 31 December, 13:15: the demo day shift. Start here" describes a shift that is over.

## Could not judge

- UX1 to UX10, GW10a, GW12, SW3, LF1, H55, HR5, HR6, SV6, SV8: "done" means pictures, films or a long export that I did not run or open.
- MC1, MC3 to MC5, MC7, MC8, MC11 to MC14: Madara's clips need looking at. MC8's "after the fire check is read" does not say which check.
- SV11: it waits for "the export step run for Acheron"; her body and clips were exported (`3f453f04`, by commit message only), but not clearly her ultimate's effects.
- F9, F12, F16, F20, F25, WF1, WF2, WF7, MEM4, EN7, E-rows, H10 and H11: not checked deeply enough to say.
- Looked and found no sign they are built: SP1, SP2, F21, F22, BH1, BH4, RD3, MEM3, MF4, NV14, NV16, P13.
- Rows marked FOR OWNER, ON HOLD, LOCKED or LATER: only checked for a wait that has plainly ended; none found.
