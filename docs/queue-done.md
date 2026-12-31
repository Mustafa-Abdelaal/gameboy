# The queue: finished rows

> **Read this first.** Rows of the work list (`docs/queue.md`) that are DONE, under the same headings, newest first.
> Rows with no time written come after the timed ones. Details paragraphs stayed in `docs/queue.md`.

## Moved on 1 January about 00:45: the queue clean-up (row SP13)

Rows marked DONE are finished. Rows marked CLOSED or SPLIT moved because another row now carries their work.

From "Fixes and setup (these go first)":

| Item | State | Model | Needs |
|---|---|---|---|
| F23 Film copies on the SSD | DONE, joined 00:13 as `08bebf30` (a real film of Welt's basic attack finished at 23:37; C: has room for about 3 more folders' copies, then new ones fall back to F:) | Sonnet | Put the film copies on the fast C: drive (`CAPTURE_GPU_DIR`). |
| F24 Films wait for a stuck disk | DONE, joined 00:13 as `08bebf30` (a film waits up to 3 minutes while the disk is stuck; NOT confirmed: a still loading in about a minute, and the wait in a real run. Trap: a film can report success with an empty screen, search its log for `SCRIPT ERROR`) | Sonnet | Films wait on a stuck disk; a test loads in about a minute. Notes: `docs/queue-notes/F24.md` |
| SW2 Films not finishing | DONE 00:13 (F23 and F24 joined; a film finished at 23:37). Still open: films record slower than the docs say | Opus | Disk overload stopped films (F23, F24 fix it). Done: a film finishes. Notes: `docs/queue-notes/SW2.md` |
| BR1 Damage over time breaks boss charge | DONE (in the game since 22:55, join `36a76993`; an Opus review said safe to join) | Opus | It counts toward breaking a boss's charge and next phase. Test each. |
| BR2 Status ticks once per turn | DONE (in the game since 22:55, join `36a76993`; an Opus review said safe to join) | Opus | A status ticks once per turn, even when an ultimate delays it. |
| BR3 One-turn stun | DONE (in the game since 22:55, join `36a76993`; an Opus review said safe to join) | Opus | Costs one turn; no swapping while stunned; a stunned hero can no longer fire its ultimate or swap with the back row. Owner: "no, same rule for enemies". Notes: `docs/queue-notes/BR3.md` |
| BR4 Rules refuse wrong requests | DONE (in the game since 22:55, join `36a76993`; an Opus review said safe to join) | Opus | The rules refuse wrong requests themselves (four small checks). |
| BR5 New wave's first fighter | DONE (in the game since 22:55, join `36a76993`; an Opus review said safe to join) | Opus | New wave's first fighter gets healing and damage over time; assist delay shown. All five (BR1 to BR5) are fixed, each with a test, 143 of 143 tests passed in the helper's folder; joined 22:55. |
| BH7 Hit effects per hero | SPLIT into BH7a and BH7b, not finished. Was: READY | Opus | Effect styles instead of the amber gun; Acheron, Kafka first; pictures. |

From "Look and feel":

| Item | State | Model | Needs |
|---|---|---|---|
| LF22 Late-sound check in the full check | DONE 22:41 (not yet run inside a full check) | Sonnet | `tools/verify.sh` step "sounds" runs `python3 -I tools/check_sound_onsets.py --strict-hits`: fails only on a late hit sound, skips without the decoder. |
| LF20 Three look questions | CLOSED (answered 22:50) | none | Arenas: low priority for now. Black floor: "do what you think looks best", so keep it black with a faint pool of light (LF7). Low/High graphics: not yet. Notes: `docs/queue-notes/LF20.md` |

From "The run":

| Item | State | Model | Needs |
|---|---|---|---|
| R25 Back-row questions | CLOSED (answered 22:50, built by R15) | none | Who picks a back-row move? The computer: light or heavy, ultimate when full. Shared skill points? Not touched. Also my picks: no self-trigger through another hero; wait after a back-row turn 1.5x. |
| R20 Honest counters | DONE 00:37 on 1 January (joined with R13, `b6767874`; marked at the queue clean-up: `helper-16` holds nothing that is not in main, and the two screens say "stops") | Sonnet | Honest stop counter and messages (with R13). |
| E3 Enemies of any body shape | SPLIT into E3a and E3b, not finished. Was: READY | Opus | Import any body shape; five enemies, four clips each. Notes: `docs/queue-notes/E3.md` |
| E8 More bosses and enemies | SPLIT into E8a to E8c, not finished. Was: READY, later | Sonnet | Yanqing as a fifth boss, Guardian Shadow, "Past Confined and Caged". |
| R18 Enemies grow with the run | SPLIT into R18a and R18b, not finished. Was: READY, after R17 and `helper-10` | Opus | Enemies grow with the run; before and after numbers on the morning page. |

From "31 December, 13:15: the demo day shift":

| Item | State | Model | Needs |
|---|---|---|---|
| R13 Seven run faults | DONE 00:37 on 1 January (joined as `b6767874`; content check 1430 files 0 problems, run tests 136 cases 0 failures; `tests/integration/test_run_pick.gd` last ran before the two review fixes). Jingliu joined at 00:40 as `46c11ab3` (content check 1448 files 0 problems, tests 135 of 135). Left for later rows: Kafka has no portrait; the team-full message overlaps name labels on the board; several assist and support moves share generic names; the end-of-run test printout still says "nodes"; no real old save file was loaded; pictures in `reports/morning/2026-12-31-day/run_faults2/` predate the last fixes | Fix seven faults the scripted run found (numbers, icons, names, faces, labels), with TX1 and R20, plus 2 review faults (hero panel numbers, old saves). Early review 22:45: "fix first, 2 findings" (`docs/research/2026-12-31/review-run-faults-2245.md`), both sent to the helper at 22:46. Done: stills, run tests pass. Notes: `docs/queue-notes/R13.md`, `R13-review.md` |

From "Heroes in bulk":

| Item | State | Model | Needs |
|---|---|---|---|
| SV1 Acheron and Kafka icons | CLOSED (covered by MF1, the same job) | Haiku | Download from StarRailRes (public Star Rail pictures); check the hero is right. |
| H22 JoJo route | CLOSED (a heading, not a job: the work is rows H51 to H54; Kenshiro's moves are under H40) | Sonnet | JoJo route: Josuke, Jotaro's real model and costumes, Star Platinum, Jolyne, Kenshiro. Owner: the downloads are "done (both jotaro part 3 & 4 are together)". Notes: `docs/queue-notes/H22.md` |
| H69 Next battle rules after follow-ups (was numbered H60 here) | SPLIT into C1a, C1b, C3 (its rule 1) and H69a to H69c, not finished. Was: READY, after H56 joins | Opus | Order from the count of which missing rules block the most wanted heroes (`docs/plans/rules-new-kits-need.md`): first "deals or takes more damage" (16 heroes), then damage, shields and heals that grow with health or defense (7), then a hero's own counter (15). One helper at a time on `game/combat/`, Opus review before joining. Build plan written 23:27: `docs/plans/next-battle-rules.md`. Order: (1) deals or takes more damage, about 110 helper turns; (2) damage, heals and shields that grow from health or defense, about 60 turns, does not touch `game/combat/` so it may run beside another rules job; (3) a hero's own counter, about 150 turns, after follow-ups join because it builds on their trigger code. Coordinator's picks on the plan's open choices: a status with no stack limit is written as no limit at all, not as 99 (the owner wants no caps); back-row heroes fill their counter; a defeated hero's counter goes back to its start; Yae's bolt per stored charge is added damage per point; damage over time may grow from defense. |
| H11 Genshin heroes | SPLIT into H11a to H11t, not finished. Was: READY | Sonnet for the first, then Haiku | Genshin heroes (30 names), after H10. All 19 wanted have kit plans: `docs/research/2026-12-31/genshin-kits/`. Anastasya (the Tsaritsa): support role confirmed by the owner, 22:50, as her plan has it. |
| H21 Storm heroes in bulk | SPLIT into H21a to H21g (Kushina is skipped, row H57; Iruka and Rin are dropped, do not build them), not finished. Was: RUNNING (`helper-12`, `helper-13`) | Sonnet | Minato (Edo Tensei), Hashirama, Sasuke wanted; Iruka and Rin are dropped, so do not build them. Notes: `docs/queue-notes/H21.md` |
| H3 H1 effects, sounds, voices | SPLIT into H3a to H3j (Acheron, Kafka, Himeko and Jingliu are covered by SV4, SV5, SV9 and SV12), not finished. Was: READY | Sonnet | Effects, real sounds, Japanese voices, after each hero joins. |

From "Golden four polish":

| Item | State | Model | Needs |
|---|---|---|---|
| GW6 Archer heavy finish | CLOSED (merged into G1, not finished: your verdict is still needed there) FOR OWNER | Opus | Archer's heavy beam and face need your film verdict; one hit (G7). Notes: `docs/queue-notes/GW6.md` |
| GW8 Alice, Madara sounds | SPLIT into GW8a and GW8b, not finished. Was: READY (Madara); Alice's part LATER | Sonnet | Own sounds for Alice and Madara. Alice waits: no polish place (owner, 22:50). |
| GW9 Assist moves | SPLIT into GW9a and GW9b, not finished. Was: READY (Madara); Alice's part LATER | Sonnet | Own assist and support movements for Madara and Alice. Alice waits: no polish place (owner, 22:50). |
| GW10 Body faults | SPLIT into GW10a and GW10b, not finished. Was: READY (Welt, Madara); Alice's part LATER | Sonnet | Body faults: Welt's coat and hand, Madara's fan and hair, Alice behind the result panel. Alice waits: no polish place (owner, 22:50). |
| GW11 Voice lines | SPLIT into GW11a and GW11b, not finished. Was: READY (Madara); Alice's part LATER | Sonnet | Missing voice lines for Madara and Alice, subtitled. Alice waits: no polish place (owner, 22:50). |

From "Animation lane":

| Item | State | Model | Needs |
|---|---|---|---|
| A19 Archer heavy | CLOSED (merged into G1, not finished: your verdict is still needed there) FOR OWNER | Opus | Folder: helper-4. Owner, 29 December: he strains too much; it must look like routine, as in Star Rail. Run 2 kept for your comments. Notes: `docs/queue-notes/A19.md` |
| A20 Madara light | CLOSED (merged into G3, not finished: your verdict is still needed there) FOR OWNER (joined, two runs done) | Opus | Folder: helper-2. after A18 (same hero) |

From "Motion system":

| Item | State | Model | Needs |
|---|---|---|---|
| MO6 Madara light films | CLOSED (merged into G3, not finished: your verdict is still needed there) FOR OWNER | Haiku | Madara's light in four films, in `reports/morning/2026-12-31-demo/`. Notes: `docs/queue-notes/MO6.md` |

From "Game polish":

| Item | State | Model | Needs |
|---|---|---|---|
| UX7 Weapon cards | SPLIT into UX7a and UX7b, not finished. Was: READY | Sonnet | Weapon cards show the real weapon (heavy job). |

From "Light lane": two pointer lines to rows K3 to K6, which are finished or gone:

| Item | State | Model | Needs |
|---|---|---|---|
| Kenshiro's kit and moves, Gintoki's kit | see K4, K5 at the top (30 December: helpers write the kits) |  | Folder: .  |
| Sonic, Kurama | see K3, K6 at the top |  | Folder: .  |

## Moved on 31 December about 22:40: DONE and CLOSED rows

From "Fixes and setup (these go first)":

| Item | State | Model | Needs |
|---|---|---|---|
| L46 Stale docs from rule sweep | CLOSED (merged into L27) | Sonnet | Stale docs and skill: done with L27. |
| T6 Two rule questions | CLOSED (both answered by the owner) | Sonnet | Owner: stunned ultimate "no, same rule for enemies"; full bench merge buy "sure". Notes: `docs/queue-notes/T6.md` |
| BR6 Stacking same-name effects | CLOSED (owner: no caps) | Opus | Owner: "I don't like capping things as I really love wacky combos". Slows, Shocks, Knots keep adding up. Notes: `docs/queue-notes/BR6.md` |

From "The run":

| Item | State | Model | Needs |
|---|---|---|---|
| EC4 Sell price | CLOSED | Sonnet | Owner: "keep selling same price as cost for now". No change. Notes: `docs/queue-notes/EC4.md` |
| EC8 Heroes at level 10 | CLOSED | Haiku | Owner: the game stays at 12 plus 2; 14 at most. |

From "Heroes in bulk":

| Item | State | Model | Needs |
|---|---|---|---|
| H30 Mod-site scout | DONE for Madara | Haiku (a helper with web search) | Madara packs downloaded; other links are the owner's clicks. Notes: `docs/queue-notes/H30.md` |
| H57 Kushina | CLOSED (owner skipped) | none | Kushina has no body model. Owner: "skip her, she's not a big/fan-favorite anyways". |
| PW1 Welt's heavy | CLOSED (owner: leave it) | Sonnet | Owner: "if it looks good I'd say leave it" (balance later). Notes: `docs/queue-notes/PW1.md` |

From "Golden four polish":

| Item | State | Model | Needs |
|---|---|---|---|
| MC10 Madara signature fire | CLOSED (same move as MC14) | Sonnet | A fire breath does not show Limbo. Notes: `docs/queue-notes/MC10.md` |
| GW1 Madara ultimate round 3 | CLOSED (owner: good enough for now) | Opus | Madara's ultimate, third round. Owner: "I say they're good enough for now". Notes: `docs/queue-notes/GW1.md` |
| GW2 Welt ultimate round 3 | CLOSED (owner: good enough for now) | Opus | Welt's ultimate, third round. Owner: "I say they're good enough for now". |
| GW3 Archer light swords | CLOSED (same work as G5) | Opus | Archer's light: close with G5. Notes: `docs/queue-notes/GW3.md` |
| GW4 Madara basic, entrance | CLOSED (covered by MC1, MC4 and MC7) | Opus for the basic, Sonnet for the entrance | Madara's real clips: covered by MC1, MC4, MC7. |
| GW5 Madara light, Alice arms | CLOSED (in G3) | Sonnet | Madara's light and Alice's arms: now in G3. |
| GW7 Madara heavy finish | CLOSED (in MC3) | Opus | Now MC3. |
| TX1 Real health and attack | CLOSED (in R13) | Sonnet | Team screen shows real health and attack: built in R13. Notes: `docs/queue-notes/TX1.md` |
| TX3 Hero move texts | CLOSED (TX7 did Phainon and Gilgamesh; Kiana is TX10) | Sonnet | Texts for Kiana, Phainon, Gilgamesh. Notes: `docs/queue-notes/TX3.md` |
| TX6 One-hit heavies | CLOSED (owner: not a rule) | Sonnet | Owner: "not really... it's a best practice not a rule (like Madara heavy for example)". Only Archer's heavy changes (G7). Notes: `docs/queue-notes/TX6.md` |

From "Game polish":

| Item | State | Model | Needs |
|---|---|---|---|
| P12 No "PLACEHOLDER" text | CLOSED (same work as TX3) | Haiku | Placeholder texts: same as TX3. |

From "Look and feel":

| Item | State | Model | Needs |
|---|---|---|---|
| LF21 Late hit sounds land on time | DONE 22:25 (shows after the next main import) | Sonnet | All 9 fixed: 8 trimmed copies, Saber 0.05 s wait removed. 23 late swings left for your ears. |

## New on 31 December, 13:15: the demo day shift. Start here

| Row | Folder | Helper and model |
|---|---|---|
| Find the warning `Parameter "material" is null`: DONE, found about 21:00 on 31 December: harmless in play. The fix is row F25 | none | Sonnet |
| H1 Himeko: DONE, joined 20:18 (`80140ad9`, pushed) | `helper-4` | `model-onboarder`, Opus |
| F11, the memory guard's line that stands still: DONE, joined 18:47 (`0542fe4d`) | `check` | Opus |
| G3, first step: open Madara's two packs: DONE 13:53. The page with every command is `reports/morning/2026-12-31-day/madara_packs/index.html`; the full list is `inbox/madara_packs_open/contents.md`. Nobody has looked at an animation yet. Second step, for a Sonnet helper (`animator`) after the 16:00 reset: put `FireSeal.anim` and `FireHold.anim` on the pack's model (command 8 on the page), make the stills (command 9), compare with `inbox/madara/footage/b1_fire_signs_and_blow.jpg`, and only then port them onto our Madara for his light attack. The `.dll` files are never run | none; writes `inbox/madara_packs_open/` | `implementer-hard`, Fable |

| Item | State | Needs |
|---|---|---|
| F11 The memory guard's line stands still behind one big job, and its asks are wrong | DONE (joined 31 December 18:47, `0542fe4d`). A work folder gets the fix when it takes newest main | Opus. One helper on `tools/heavy.sh`. Refuse a full check in a helper folder; an old job blocks younger ones 5 minutes at most; new asks from `docs/research/2026-12-31/workflow-audit.md`; list `tools/anim/sheet.sh`; write the command into the peaks list. Done when the guard's tests pass, with one new test for the stuck line. From `docs/research/2026-12-31/workflow-audit.md` Built 18:05 on `work/check` in four commits with 9 tests on fake jobs; review started 18:15. It only fully works once every helper folder has merged main after the join, because each folder has its own copy of the script |
| F9b The memory guard counts Linux Blender as a Windows program | DONE (31 December 15:21, joined `3c0fb64a`): a job whose Blender is the Linux one (`BLENDER_BIN` set to it, or the command names `blender-linux/blender`) is counted against Linux memory only; `tools/pipeline.sh` too when both `GODOT_BIN` and `BLENDER_BIN` are the Linux ones; `HEAVY_POOL=wsl` is no longer needed. A work folder gets the fix when it takes newest main. The guard's 3 tests pass | Sonnet; `tools/heavy.sh` (one helper at a time). Any command line with `blender` in it waits for 3000 MB free on Windows, even the Linux Blender (`~/.local/opt/blender-linux/blender`) that uses none. On 31 December four Blender jobs stood about 30 minutes for that reason while a film ran. Done when a Linux Blender job is counted against Linux memory only, with a test in the guard's own test file |

## New on 31 December (planning session): the demo night

### Fixes and setup (these go first)

| Item | State | Model | Needs |
|---|---|---|---|
| RV1 Review today's run and battle changes | DONE, 31 December 22:00 | Opus | Nothing that crashes, traps the player, loses a save or makes free gold. Two real faults, added to R13. `docs/research/2026-12-31/review-run-and-battle-2200.md` |
| WF12 Before and after pictures sit side by side | DONE, 31 December | none | Owner: "make sure the file names as identical and have "before" or "after" at the end, basically I browse the images with an image viewer so I want to switch back and forth". Same name ending `_before` and `_after`; rule in `docs/helper-brief.md`. |
| F26 Setup upgrades search | DONE, committed, 31 December | none | `docs/research/2026-12-31/setup-upgrades.md`; the trial it suggests is row F27. Notes: `docs/queue-notes/F26.md` |
| F17 Short queue | DONE, 31 December about 21:45: DONE rows moved to `docs/queue-done.md`. The 40 KB target is not met: open rows and the detail paragraphs stayed. Later that evening long row text moved to `docs/queue-notes/`, now under 60,000 bytes (`a3fbd3e2`) | Haiku | Move DONE rows and past sections to `docs/queue-done.md`, keep every open row. Done when `docs/queue.md` is under 40 KB. From `docs/research/2026-12-31/workflow-audit.md` |
| WF9 Helpers also save their report as a file in their work folder | DONE, committed `344402cd`, 21:40 | Sonnet | Small. Done when the brief says so, the manual reads it, and the file is never committed. From `docs/research/2026-12-31/shift-workflow-audit.md` |
| WF6 Before joining, a change to hero data also runs the run's tests (`tests/unit/run`) | DONE, committed `344402cd`, 21:40 | Sonnet | Small. Written in the manual, or done by `tools/join.sh` (row F13). From `docs/research/2026-12-31/shift-workflow-audit.md` |
| WF5 One limit on helpers that need Godot, in both shift manuals; drop the outdated sentence about films | DONE, committed `344402cd`, 21:40 | Sonnet | Small. Done when the number stands in one place. From `docs/research/2026-12-31/shift-workflow-audit.md` |
| F15 Helper brief and manual agree | DONE, committed `344402cd`, 21:40 | Sonnet | The "disagree or repeat" table in the audit. Done when each subject is said once. From `docs/research/2026-12-31/workflow-audit.md` One limit of 6 helpers that need Godot at once, as a first guess. |
| F18 A faster disk for Linux | DONE (the owner freed space, 31 December about 21:15: C: has 32 GB free, it had 8) | none | Everything runs from one spinning disk; C: (the fast one) has 7 GB free. From `docs/research/2026-12-31/workflow-audit.md` **Owner, 31 December 19:50:** you will delete the files yourself. The list is written: `reports/morning/2026-12-31-day/c-drive-cleanup.md`, kept on this PC only (not saved in git). Nobody else deletes. 23.3 GB can be freed now by deleting nine old Linux swap files (leftover scratch files Windows keeps for the Linux system); the one in use stays. Only about 27 of the 104 GB used on C: comes from these; the rest is Windows and your programs. |
| SW1 The main folder has not imported 10 enemy face pictures (import: Godot reading new files), so some enemies and two fights (`five_enemies`, `bog_ambush`) failed to load | DONE (the import finished at about 20:54, after 18 minutes; Himeko and the 10 enemy faces now load) | Sonnet | Run `tools/heavy.sh tools/godot.sh import` in the main folder, then start the game once and look for errors. From `docs/research/2026-12-31/battle-film-sweep.md` |
| SK8 Small stale lines, model table, model-onboarder | DONE (joined 64876b31) | Sonnet | Findings 8, 11 and 12. From `docs/research/2026-12-31/skills-and-docs-audit-for-helpers.md` |
| SK7 Shorten and fix the Star Rail import skill | DONE (joined 64876b31) | Sonnet | Finding 10. No rule may be lost in the move to `references/`. From `docs/research/2026-12-31/skills-and-docs-audit-for-helpers.md` |
| SK6 Put the memory guard in skill commands | DONE (joined 64876b31) | Sonnet | Finding 9; also voice-lines. From `docs/research/2026-12-31/skills-and-docs-audit-for-helpers.md` |
| SK5 Fix the warnings, Kiana ban and commit lines | DONE (joined 64876b31) | Sonnet | Findings 5, 6 and 7. From `docs/research/2026-12-31/skills-and-docs-audit-for-helpers.md` |
| SK4 One film rule: stills first, no short time limit | DONE (joined 64876b31) | Sonnet | Findings 3 and 4. From `docs/research/2026-12-31/skills-and-docs-audit-for-helpers.md` |
| SK3 Remove the old freeze from production-director and the roadmap | DONE (joined 64876b31) | Sonnet | Finding 2. From `docs/research/2026-12-31/skills-and-docs-audit-for-helpers.md` |
| SK2 Rewrite the content-authoring skill for moves | DONE (joined 64876b31) | Sonnet | Finding 1. Check every folder and field against `game/content_types/`. From `docs/research/2026-12-31/skills-and-docs-audit-for-helpers.md` |
| SK1 Skills and docs stop telling helpers to run the full check | DONE (joined 64876b31) | Sonnet | Part 1 of the page, table rows as written. From `docs/research/2026-12-31/skills-and-docs-audit-for-helpers.md` |
| F8 One searchable index of every clip of every hero and pack, with pictures | DONE (joined 31 December: page `F:\Projects\gameboy\reports\clip_index\index.html`, search `tools/anim/find_clip.sh "hook punch"`) | Sonnet | after F1; H40 waits for it. Details below |
| F6 Measure our move against the game's own clip, elbows included | DONE (31 December) | Sonnet | after F1. Details below |
| F4 A check for arms and hands inside the body | DONE | Sonnet | after F3 (same tool). Details below |
| F3 Joint limits checked on the finished clip, whatever made it | DONE (joined 31 Dec; list in docs/research/results/35-joint-limits-today.md) | Sonnet | can start at once. Details below |
| F2 The rule "real animation files first", and three lessons that live only in one hero's plan, written into the skills | DONE, joined. Found on the way: the add-skin step only warns about another skeleton and registers the skin anyway (`tools/pipeline/pipeline.py:1144`); making it refuse is still to do | Sonnet | no films; can start at once. Details below |
| F1 The Star Rail import keeps every clip and the camera files | DONE, joined (the full one-command import has not been run since the change; H1's first hero proves it) | Sonnet | first of all; H1 and G1 wait for it. Details below |

### The run

| Item | State | Model | Needs |
|---|---|---|---|
| R21 Docs match the level system | DONE, committed `344402cd`, 21:40 | Haiku | Small; the list in section 4 of the page. From `docs/research/2026-12-31/run-gap-audit.md` |
| R10 A whole run played by a script and filmed | DONE for the rules (31 December 14:25: a scripted run went from the start through 6 fights, beat the boss and reached the end screen with no script errors; it cheats with 500 gold and top-rank heroes, and met no reward stop or item shop). No new pictures: its picture job ran out of time on the slow disk. Real button clicks: row R14. Faults: row R13 | Haiku | after R1 and R2, and again after every run row that is joined. Details below |
| R9 Reward, run over, and the way back to the main menu | DONE: joined 31 December (tests 22 of 22 before the join; run again on the joined game as a background job). Pictures: `reports/morning/2026-12-31-demo/run_end/`. Not tried: a real gamepad | Sonnet | after R5 |
| R8 The character shop, the item shop and the weapons screen | DONE (31 December, f4f5c14d; selling by dropping on the shop not built) | Sonnet | after R5 and R4 |
| R7 Team hub: the map on top, the board in the middle, the bench of 10 below, with drag and drop | DONE (31 December, f4f5c14d; dragging with a real mouse not tried) | Sonnet | after R5 and R3 |
| R6 Picking the squad and the difficulty for a run | DONE | Sonnet | after R5 |
| R4 Weapons for real heroes: a class, a signature weapon with its real model, a signature move | DONE (joined 31 December: 16 real heroes in the run with their own weapons) | Sonnet | after R1 and F1. Details below |
| R3 The run against the owner's design, line by line: list what is built, what differs, what is missing, then build the missing parts | DONE (joined 31 December) | Sonnet | can start at once with the list; building after R1. Details below |
| R5 Run screens: film them all, compare, write the plan | DONE (joined 31 December: docs/plans/ui-run.md, 7 jobs in order of gain, 38 pictures) | Sonnet | can start at once; writes `docs/plans/ui-run.md` and the jobs for R6 to R9. Details below |
| R2 Real enemies for the run, from Star Rail | DONE (joined 31 December): ten enemies and three bosses (Flame Reaver, Cocolia, Voidranger: Overlord) in the run and in endless. Left: enemies show a letter instead of a face in the turn order; a full re-import of the Overlord loses his lift off the floor (it sits in `aml_boss_model.tscn`) | Sonnet | takes a models place; can start at once. Details below |
| R1 Real heroes in the run | DONE (joined 31 December; 5 real heroes, the rest come with R4) | Sonnet | first run row. Details below |

### Heroes in bulk

| Item | State | Model | Needs |
|---|---|---|---|
| H64 Lancer from Fate | DONE, 31 December 22:10 | Sonnet | `hsr-kits/lancer.md` rewritten from Fate/Grand Order; sources in `lancer-sources.md`, both in `docs/research/2026-12-31/`. Owner's two points: row H67. Notes: `docs/queue-notes/H64.md` |
| H66 Kit plans for eight non-Star-Rail heroes | DONE, committed, 31 December | none | Minato, Hashirama, Jolyne, DIO, Gojo, Yuji, Sukuna, Toji, easiest first: `docs/research/2026-12-31/hero-kits/`. Kurama, Raiden Shogun and La Signora already had plans in `docs/plans/`. |
| H60 Kit plans (each hero's moves and numbers) for nine wanted Star Rail heroes | DONE, committed `10d09e40` | none | `docs/research/2026-12-31/hsr-kits/` |
| H61 The hero list's readiness column (how much work each hero is) filled in for the wanted and "yeah sure" heroes | DONE, committed `d75be412` | none | `docs/roster.md` |
| H23 The Jujutsu Kaisen route, a trial on Gojo | DONE (route works for bodies, docs/pipeline/jjk-import.md; faces and moves are not in the mod files) | Sonnet | can start at once; a new format. Details below |

### Golden four polish

| Item | State | Model | Needs |
|---|---|---|---|
| TX4 Fix sentences | DONE (in TX7, joined 31 December 21:43) | Sonnet | Text fixes for five heroes. Notes: `docs/queue-notes/TX4.md` |
| TX7 Text fixes | DONE, joined 31 December 21:43 (`0374b3cc`, pushed) | Sonnet | 32 on-screen wording fixes. Kiana's 11 and a filler description are rows TX9 and TX10. Notes: `docs/queue-notes/TX7.md` |
| G5 Archer's light: throw the two swords with Star Rail's own follow-up clip and camera | DONE (joined 31 December about 21:00, `f2180437`, pushed) | Opus | after the reset; after G1. Details below. Reviewed 31 Dec about 18:45: too early to say, do not join yet (`docs/research/2026-12-31/review-madara-light-and-archer-light.md`); fixes sent to its helper. Joined: a two-sword throw, his face close up, two spinning blue swords on a night sky, hits at 1.37 s and 1.55 s, back on the arena at about 2.0 s. 6 test files, 38 tests, 0 failures; content check 1,412 files, 0 problems. No film made, so speed and feel are unjudged; the main folder needs one import first. Faults and traps under "G5, after the join" below. Pictures: `reports/morning/2026-12-31-day/archer/light_v1.png`. |
| G4 Alice: her arms against her wide dress, and the braids left over from MO7 | DONE (joined b4834f26; not yet watched in a real battle) | Sonnet | after F4. Details below |
| G2 Welt and Archer: which moves use a look-alike where the game's own clip or camera exists | DONE (31 December: two finds became G5 and G6, one went into G1) | Sonnet | after F1; a list, no building. Details below |

### Game polish

| Item | State | Model | Needs |
|---|---|---|---|
| P14 Look-and-feel plan | DONE, 31 December | Opus | Audit of the twelve techniques from the owner's video notes plus a ranked plan of 18 work items. `docs/plans/look-and-feel.md`; notes: `docs/queue-notes/P14.md` |
| NV9 Replace developer words on screen, and give Kiana's moves plain names | DONE, joined `7bb6edbf`, 21:25 | Sonnet | Small. Done when these screens show no "(placeholder)", "pool" (the hidden stock of hero copies) or "node" (a stop on the map). From `docs/research/2026-12-31/menus-and-navigation-audit.md` |
| NV8 Remember the last run length (Short, Normal or Long) | DONE, joined `7bb6edbf`, 21:25 | Sonnet | Small. Today "Start now" says Short again after a restart. Done when after a reload "Start now" names the last length. From `docs/research/2026-12-31/menus-and-navigation-audit.md` |
| NV7 Save volume, full screen and window size as they change | DONE, joined `7bb6edbf`, 21:25 | Sonnet | Small. Today they are saved only when Options is closed, so closing the game window loses them. Done when a test changes the volume, never closes Options, and it is saved. From `docs/research/2026-12-31/menus-and-navigation-audit.md` |
| NV4 An Options button on the hub (the run's team screen) | DONE, joined `7bb6edbf`, 21:25 | Sonnet | Small. Opens the same settings window as the main menu. Done when volume can be changed mid-run and keys reach the button. From `docs/research/2026-12-31/menus-and-navigation-audit.md` |
| NV3 Ask before selling a weapon | DONE, joined `7bb6edbf`, 21:25 | Sonnet | Small. Today one press sells it with no way back. Done when one press never sells. From `docs/research/2026-12-31/menus-and-navigation-audit.md` |
| NV1 Reward stop (the screen after a won fight): focus starts on the weapon shop, and Continue asks before losing an unvisited shop | DONE, joined `7bb6edbf`, 21:25 | Sonnet | Small. Focus is which button the keyboard or gamepad is on; today it starts on Continue, so one extra confirm press throws the shop away. Done when a test shows two confirm presses do not lose the shop. From `docs/research/2026-12-31/menus-and-navigation-audit.md` |
| P3 Easier navigation: the run in two presses from the main menu, one press back from any screen, the battle display out of the way | DONE (joined 31 December: two presses into a run, Back on every screen) | Sonnet | after U4 and U6 are joined. Done when `test_focus_walk` walks main menu, run, battle and back without losing focus, and stills show it |
| P2 A hero without a body is hidden from the menus instead of shown as a mannequin | DONE | Sonnet | R11 waits for it. `content/ui/team_select.tres:5,10`; Kurama until M15 is joined. Done when a test shows such a hero is not offered anywhere |

### Look and feel

| Item | State | Model | Needs |
|---|---|---|---|
| LF10 Check for late sounds (3.3) | DONE, 31 December | Sonnet | `tools/check_sound_onsets.py`; 32 of 128 files late (9 hits, 23 swings). Reports only, not in `tools/verify.sh`. `docs/research/2026-12-31/late-sounds.md` |

## New on 30 December (planning session)

### Motion system (takes one of the three animation places)

| Item | State | Model | Needs |
|---|---|---|---|
| MO1 Audit of every hero's skeleton and of how clips are played | DONE (30 December, by reading files; nothing was run) | Sonnet | `docs/research/results/32-motion-layers-audit.md` |

### Models and Blender

| Item | State | Model | Needs |
|---|---|---|---|
| M15 Kurama: game-ready model | DONE (joined 31 December, hidden from players until he has moves). For his moves: from the front he covers both enemies and their health bars float over his chest, so he needs his own camera; his move icons are plain placeholders | Opus | plan `docs/plans/kurama-moves.md`, "What M15 has to deliver"; no skeleton (about 71 bones), two balls to cut off, a stray fox face to repaint; `inbox/kurama/kurama.glb`; a big non-human body, so check what the pipeline can do first. **What remains:** make the pictures (`tools/heavy.sh tools/capture_clip_script.sh pipeline/kurama/sheet.gd --out=<folder>`, then `pipeline/kurama/stand_film.gd`), look at hands, balls, size beside other heroes, then join and import. Commits up to `ee8dbd7e`; checks pass, he stays hidden. `kurama_body.png` and `kurama_balls.png` in the morning folder are from round 1 |
| M13 Kiana: the two new models the owner added, as skins, and a real skeleton with hair and cloth bones | DONE (joined) | Sonnet | `inbox/kiana/kiana_1__honkai_impact.glb`, `inbox/kiana/kiana_honkai_impact (1).glb`; the black dress is her default look; skeletons without the website: `tools/blender/rig_humanoid.py` |
| M12 Faces for Mash's three other outfits | DONE (30 December; not yet seen talking in a battle) | Sonnet | `docs/plans/mash-moves.md`, "Skins" |

### Kits written by helpers (owner, 30 December; these use light-work places)

| Item | State | Model | Needs |
|---|---|---|---|
| K7 Raiden Shogun and La Signora: find out whether each is a hero of her own or another hero's skin; a hero of her own gets a kit | DONE (joined 30 December: both are heroes of their own) | Opus | plans `docs/plans/raiden-shogun-moves.md` (moves A72 to A78) and `docs/plans/la-signora-moves.md` (moves A79 to A86); they join the character list when their moves exist |
| K6 Kurama: kit, move plan, references (a model is in `inbox/kurama/`) | DONE (joined) | Opus | plan `docs/plans/kurama-moves.md`; its moves are A57 to A63 |
| K5 Kenshiro: kit, move plan, references | DONE (30 December, `docs/plans/kenshiro-moves.md`; he joins the character list when his moves exist) | Opus | |
| K4 Gintoki: keep the owner's short words for his moves, write the rest of the kit and his ultimate | DONE (30 December) | Opus | |
| K3 Sonic: kit, move plan, references (his skins: Shadow, Super Sonic, Super Shadow) | DONE (30 December, `docs/plans/sonic-moves.md`; he joins the character list when his moves exist) | Opus | |
| K2 Raiden Mei: kit, move plan, references | DONE (30 December, `docs/plans/raiden-mei-moves.md`; she joins the character list when her moves exist) | Opus | |
| K1 Kiana: kit, move plan, references | DONE (30 December, `docs/plans/kiana-moves.md`; moves are A64 to A71) | Opus | new bodies `kianahi` (default) and `kianahi2`; the move tools must point at these |

### Light work (5 helpers, shared with kit writing)

| Item | State | Model | Needs |
|---|---|---|---|
| L26 An ultimate pressed on an enemy's turn: film it and look | DONE (joined; no fault found) | Sonnet | pictures `docs/art/captures/ult-on-enemy-turn-*.png` |
| L45 The boss Flame Reaver's 21 clips carry the old import fault: about half of the helper-bone positions (cloth, armour, sword parts) point the wrong way | DONE | Sonnet | found by L44; convert his source files again, import with the `redo` lines in `pipeline/flame_reaver/clips.json` and the fixed tool; done when: the positions match the source file, clips keep their names, lengths and hand-made changes, and stills before and after show nothing worse |
| L44 The clip import tool writes the positions of helper bones in the wrong axes | DONE (30 December) | Sonnet | `tools/anim/import_clip.gd`; the way round it is `pipeline/welt/victory_clip.gd`; done when: Welt's victory clip imported by the tool alone equals the one in the game, and no clip already in the game changes |
| L33 Spoken exchanges in the golden battle (plan row G53): a second hero answers in the opening, a hero answers the boss, all of it can be skipped | DONE (joined; nobody has listened to the timing) | Sonnet | done when: a strip shows each speaker's name, a test covers order and skipping; touches `battle.gd`, not `combatant_view.gd` |
| L30 Go through `docs/plans/golden-stage.md` and say which unticked rows are truly open | DONE | Sonnet | result: `docs/research/results/33-golden-stage-open-rows.md`; the rows worth building became L33 to L35 |
| L38 13 script errors at `game/battle/cue_player.gd` line 579 when a battle is left while a move still plays (seen once, after a forced win) | DONE: joined; leaving a battle in the middle of a move ends whatever that move still waited on | Sonnet | done when: a test leaves a battle in the middle of a move and the log has no error; shared battle code, one helper at a time |
| L37 Three leftovers of the sound check: the pistol reload is asked for at every golden hero's turn, a rebuild of Madara's ultimate loses its muffled hit, Archer's basic lost its extra sound on a critical hit | DONE | Sonnet | see the result page of L22; done when: each is fixed and its test passes; joined 30 December, tests pass |
| L29 Madara's ultimate can't drop the music or muffle a hit: add both as cues | DONE (joined; the muffled hit is in, the music drop already was) | Sonnet | |
| L28 Small faults the morning pages name: Jotaro's basic leaves the camera 5 pixels off; the giant fades 0.07 s late; the data check misses a broken shader | DONE (joined) | Sonnet | only the shader check was a real fault; the full check now compiles all 217 shaders |
| L24 Mouths that move for Mydei, Gintoki and Jotaro | DONE (joined 30 Dec: Mydei, Gintoki, Jotaro) | Sonnet | |
| MO5 Review tools: plain film, contact sheet, matching before and after films | DONE (joined 30 December; a hero who walks up to the enemy is not tried yet) | Sonnet | can start at once |
| U7c Battle display, last part: same plan, U7 jobs 7 and 8 (numbers not over faces, the wave plate) | DONE (joined 31 December, commit c5a8f895) | Sonnet | after U7b (both touch `battle.gd`). The "Wave 1 of 2" sign lies over the word VICTORY or DEFEAT. Left over from U7: the spoken subtitle can run under the Swap button; "Guardian's Protection" sits close to its neighbour; the floating "Shield" words overlap the target's plate after Mash's ultimate; the floor line shines through "One enemy, 1 hit"; take one picture to prove the name of Madara's heavy is no longer cut |
| U4b Team select, last part: `docs/plans/ui-feel.md`, U4 job 5 (one "Filter" button in place of about 20 small icons) | DONE | Sonnet | the Collection uses the same `game/ui/filter_chips.gd`; also: Sonic has no portrait and shows as a letter tile (make one the way Raiden Mei's was made, `portrait` in `content/skins/raiden_mei_default.tres`); check that the pages of the Collection change in the times of `content/ui/collection.tres` |
| U8 Keyboard and gamepad through every screen; every press answers | DONE | Sonnet | joined `030f557d`; tried with simulated gamepad presses, no real gamepad |
| U1 Menu and battle-screen audit against Star Rail and Naruto Storm | DONE (joined) | Sonnet | films today's menus and battle screens, corrects the list in `docs/plans/ui-feel.md`; Linux Godot only, `--squad` overwrites the saved team |

## Models and Blender lane (1 helper)

| Item | State | Folder | Model | Needs |
|---|---|---|---|---|
| M8 The two meteors: real rock, clouds round them, pieces that break off | DONE (joined 29 December) | helper-1 | Opus | goes first, A18 waits for it |

## Light lane (2 helpers, more when another lane is empty)

| Item | State | Folder | Model | Needs |
|---|---|---|---|---|
| L18 Jotaro's time stop (the code) | DONE | helper-3 | Opus | after L15, S2 and S3 are joined |
| L16 Options: 3D picture at 150%, a switch, on by default | DONE | helper-6 | Sonnet | Joined `d9c0b62a`. Speed not measured in a battle |
| S3 Heroes and enemies: put the real sounds in | DONE | helper-3 | Sonnet | Joined `7e0c6521`. Madara, Archer and Welt go with their animation items; Jotaro's effect sounds wait for his moves |
| S2 Menus and battle screen: put the real sounds in | DONE | helper-5 | Sonnet | Joined `110906c9`. Loudness measured in the game for 7 of 19 |
| T1 Films with real enemies, and of the boss | DONE | joined | Sonnet | |
| S1 Collect real game sounds for all 150 fake ones | DONE | joined | Sonnet | goes first |
| L15 Ultimates out of turn: focus on their owner, extra place in the turn list | DONE | helper-4 | Sonnet | Joined `c9e6fcbb`. `pipeline/ult_focus/film.gd` never reaches the enemy turn: it must play the other heroes' turns first |
