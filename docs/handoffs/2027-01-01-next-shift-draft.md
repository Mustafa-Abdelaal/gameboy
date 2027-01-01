# Handoff draft: the next shift (written 31 December 2026, about 23:50)

> **Read this first.** This is a draft start page for the next coordinating session (the session that hands jobs to helpers and joins
> their work). Verdict: a lot is built but stuck in helper folders, and nothing has joined the game since 22:55 because the hard disk is
> overloaded. First step: join and check what is already built, a few Godot jobs at a time, before starting anything new.

It was written from the docs only: today's handoff (`docs/handoffs/2026-12-31-day-shift.md`), today's results page
(`docs/morning/2026-12-31-day-shift.md`, brought up to date at 23:40), the work list (`docs/queue.md`) and three plans. No git command
and no Godot was run for it. So every folder state below is "as the page said at 23:40": **check first** means look in the folder
(its commits, its unsaved files, its `reports/HANDBACK.txt`) before you trust the line.

Words used here: a **helper** is an agent started for one job in its own copy of the game (`~/gameboy-work/helper-N`). To **join** is
to merge a helper's finished work into the main folder. The **full check** is `tools/verify.sh`, the one command that runs every test.
A **film** is a short recording of the game made with no window. A **kit** is a hero's set of moves and numbers.

## 1. Where things stand, in ten lines

1. Sixteen pieces of work joined the game today. The last join was the five battle-rule fixes at 22:55 (`36a76993`, pushed).
2. **No test has run on the main folder since that join, and no full check ran this whole shift.** The helper's own folder passed 143 of 143.
3. **No battle film has finished since 17:32.** The cause is the overloaded hard disk, not memory.
4. About fifteen helpers stood in line for Godot at 23:40, each waiting an hour or more (list in section 4).
5. The boss balance for the new player levels is **not** joined, so the run (the node-map mode with its shop) is not yet fair to play.
6. The owner answered every open question (eleven at 22:50, six more at 23:28). Nothing waits for an answer.
7. To play, the owner follows `docs/morning/2026-12-31-play-guide.md`: start a **new** run, pick **Short**, and after a won fight press **Continue**, never **Main menu** (that loses the win; not fixed yet).
8. The top look job changed at 22:50: effects that give hits weight come first, and the run's six arenas are parked.
9. Many plans and kit plans are written and nothing in them is built (section 3 names them).
10. A 25-minute research sprint ran from about 23:35 to midnight and wrote pages too. **Check first:** look for new files dated 31 December in `docs/research/2026-12-31/`, `docs/plans/` and `docs/handoffs/` that this page does not name.

## 2. The owner's standing decisions from today

Quotes are the owner's own words as the results page records them. They stay in force until the owner changes them.

- **Run levels and team size.** Player levels 1 to 10 set the team size: "level 10 we have [1]2 correct, special store gives 2 so you can have 14". So 3 heroes at level 1, one more per level, 12 at level 10, plus 2 bonus slots from the special reward shop. All board places are open from the start, at least one hero stands in front, a team of one is fine. Gold buys experience points, heroes or a shop refresh. The bench holds 15. A "bond" bonus giving one more hero is an idea for later: don't build it.
- **Back-row heroes** (heroes waiting behind the front line): "only support can have special additional moves, backrow characters use moves from their normal kit, either basic/light/heavy/ultimate." And: "the computer plays them. they use either light or heavy attack (without consuming SP) and have their own energy and use ultimate when it's fully charged". SP is skill points, the team's shared pool that moves cost. The coordinator's defaults, which the owner may change: they alternate light then heavy, and after a back-row turn that hero waits 1.5 times longer than normal.
- **Follow-up attacks** (an extra attack from a kit that fires by itself when its trigger happens): they fire straight after the action that triggered them. "makes sense! to give more control over the turn order". No cap. A follow-up can't trigger itself, also not through another hero.
- **No caps on stacking effects:** "I don't like capping things as I really love wacky combos". Shock (3), Crimson Knot (2) and Scorch (2) still have a top number of copies; the owner said "sure" to removing them, right after the boss balance joins, with the boss numbers measured again.
- **Which model a hero gets:** "use the best most valid/complete one we have (like don't go looking for a specific look if you have a good working one, unless I request it), if you have multiple valid ones then go with the most iconic, like for Jolyne that'd be her anime look and for Jotaro that'd be his part 3 anime look. others can be skins with same moves". Model questions no longer wait for the owner.
- **Ready animations first:** a ready animation from a game or mod pack beats our hand-stitched one, unless the owner asked for a specific animation for that hero.
- **Numbers that are easy to change:** "I don't want to stop for such specific numbers/things that can easily be tweaked later like damage numbers, stats and stuff as the actual balancing comes later, just put whatever values make sense for now and go with it and change it however you want later, as long as I didn't set a value myself then it's yours to tweak".
- **If it looks good, leave it:** "if it looks good I'd say leave it, I want to cover much more ground and making the animation polished on the way so if it looks good I'll care about balance later".
- **Picture naming:** "make sure the file names as identical and have "before" or "after" at the end, basically I browse the images with an image viewer so I want to switch back and forth". In practice: same name ending `_before` and `_after`, one folder, same camera and size (`tools/look_set.sh` does this).
- **Hit weight before arenas:** the arenas are "low priority for now. What's a bigger priority is particles and effects that give weight to hits." The owner compared Archer's light attack with Honkai: Star Rail, whose effects give "the feeling of energy being loaded and fired". Obsidian arena floor: "do what you think looks best". A Low and High graphics setting: not yet.
- **Cheapest model that gets it right** (owner, 13:47): Sonnet (the mid-priced model) for hero imports, kits, data, docs and searches; Haiku (the cheapest) to run checks; Opus (the strong one) only for run rules, shared battle code and a move that must match a reference. This replaced "strongest model first" in today's handoff.
- **Usage:** "remove the 95% limit, work until there's no more usage". No usage stop. At 17:35 the owner added: use every 5-hour window to the full, with research, planning and reviews of how we work when the PC holds back the heavy jobs. **Check first** where the week and the 5-hour window stand (`~/.local/state/claude-usage/usage.jsonl`); the last note was 47% of the window at 21:30, resetting about 23:40.
- **Smaller ones that still bind:** every heavy attack as one hit is "a best practice not a rule". A stunned hero may not fire its ultimate, "same rule for enemies". Selling a hero pays its full price ("keep selling same price as cost for now"). Madara's and Welt's ultimates are "good enough for now". Sonic's ultimate gets no third try. Kushina: "skip her". Alice's polish waits behind Welt, Madara and Archer. Train Heartnet is the base hero with Boothill's kit and animations, short blue jacket, his own gun Hades; Boothill is a skin. Lancer follows Fate/Grand Order first. Helpers may run to 100 turns (was 70).

## 3. The work, in the owner's order

1. **Join and check what is built** (section 4). The work-list audit said it plainly: finish and join what is built before starting anything big.
2. **Make the run fair and safe to play.** Boss balance for the new levels (`helper-10`, with the weapon shop in every run, reachable levels, tough enemies two stops earlier, the Cannoneer rename, Kiana's price 3 to 9 gold, reward stops 25 gold). The seven run faults plus two review faults (`helper-16`: wrong Health and Attack on the hero panel, old saves never offering a new hero). Then the lost win on "Main menu" and saving right after a won fight (the "battle end safety" plan, `docs/plans/battle-end-safety.md`), which waits for the run-fault join.
3. **Battle rules.** First follow-up attacks and the back-row rule (`helper-2`, Opus, since 23:02). After it joins: the four rule answers from 23:28 (a boss's speed-up also shortens the wait already running; energy per hit taken; a supporter keeps a full bar with nobody to hit; a broken and stunned boss loses one turn). Then remove the stacking caps. Then the three new rules in `docs/plans/next-battle-rules.md`, in its order: "deals or takes more damage" (unlocks 16 wanted heroes), "numbers that grow from health or defense" (7), "a hero's own counter" (15). The first and third edit `game/combat/`, so one helper at a time there.
4. **Hit weight** (`docs/plans/hit-weight-effects.md`, nine steps; the owner said "sure" to its three picks). Steps 1 to 3 on Archer's light attack: energy gathers at his hands, a burst when the swords leave, the hit lights the enemy and leaves drifting dots. Pairs go to `F:\Projects\gameboy\reports\look\archer_light_weight\`. Then Archer's heavy becomes one big hit (approved, waits for his light to join).
5. **More heroes**, in the order of `docs/plans/hero-build-order.md` (from the owner's marks in `docs/roster.md`: 46 wanted, 24 "yeah sure", 8 not wanted). In hand: Shisui, Jingliu, Josuke, Jiraiya, Mecha-Naruto, Train Heartnet, Silver Wolf, Himeko. Next: Minato, Hashirama, Sasuke; then the wanted Star Rail ones (Bronya, Jing Yuan, Fu Xuan, Anaxa, Cyrene, Himeko's Nova form, Rin Tohsaka, Lancer, Silver Wolf's second version). Blade is "sure" and waits. The 19 Genshin heroes stay blocked until the tool that converts Genshin animations works. Naruto's default look becomes the one from the start of his final fight with Sasuke; "The Last" stays as a skin.
6. **Sounds and voices** for Acheron, Kafka, Himeko and Jingliu: pulled and planned (`docs/research/2026-12-31/voice-picks-four-heroes.md`), nobody has listened, nothing is wired in. Subtitles are translated from the Japanese.
7. **Speed of our own work** (do early when the Godot line is short): one shared copy of Godot's cache on the fast C: drive (`docs/research/2026-12-31/godot-cache-on-ssd.md`; needs a 10-minute safety test first), tests that load less (`helper-15`), the film recorder at normal Windows priority, the films' working copy on C: (`helper-6`).
8. **Look and feel after hit weight:** the "First five" in `docs/plans/look-and-feel.md`, minus the parked arena items. One change per helper job, judged from one picture pair.
9. **Game polish and tests:** face icons for Acheron and Kafka, the 44 ready text fixes (`docs/research/2026-12-31/move-text-fixes-ready-to-apply.md`), the missing tests for battle rules, enemy strength and saves, new enemies.

## 4. Half done: look in these folders first

All **check first**. States are from the work list at 22:40 and the results page at 23:40.

| Folder | What is in it | State at 23:40 |
|---|---|---|
| `helper-2` | Follow-up attacks, the back-row rule, the turn list honouring the back-row wait, the stunned hero's ultimate button | Being built since 23:02; needs an Opus review before the join (shared battle rules) |
| `helper-4` | Himeko's fixes | Waiting to make her pictures; review said join after small fixes |
| `helper-5` | Jingliu (kit, sword, 8 pictures, 34 tests passed) | Merged with main, rechecking; clashed in five list files |
| `helper-6` | Moving the films' working copy to the C: drive | Waiting for Godot |
| `helper-8` | Josuke and his Stand, Crazy Diamond | Being built since 20:02 |
| `helper-10` | Boss balance and the run number changes in point 2 above | Waiting to measure the Short run; review said join after small fixes |
| `helper-11` | Removing placeholder heroes and enemies, Kiana's real pistol | Review: fix first (one text conflict, one script naming a removed file); fixes rerunning |
| `helper-12` | Shisui | Waiting for Godot |
| `helper-13` | Jiraiya, Mecha-Naruto, Naruto's Hokage skin | Waiting for Godot |
| `helper-15` | Tests that need less memory | Reviewed safe to join; one small fix (a slow test's time limit) |
| `helper-16` | Run faults, honest counters, two review faults | Early review: fix first, 2 findings; waiting for Godot |
| `helper-17` | Silver Wolf | Waiting for Godot |
| `helper-18` | Hit colours and face pictures for Acheron and Kafka, Sonic's two skins | Waiting for Godot |
| `helper-19` | Train Heartnet on Boothill's moves | Last run stopped by the memory guard, queued again |
| unknown folder | Archer's light attack hit-weight steps 1 to 3 (started 23:08) | Taking "before" pictures; **check first** which folder |
| `check` | The scripted run's folder | Keep it as it is |

**Don't reuse (on hold, work inside):** `helper-1` (Shirou's heavy), `helper-3` (Raiden Shogun's body), `helper-7` (Kiana's moves, 16 animations fitted, none chosen), `helper-9` (Raiden Mei, four moves nobody has seen), `helper-14` (Kenshiro; Sonic's skins wait on it).

Without Godot at 23:40: a helper opening Lancer's file (`inbox/lancer_fgo/300100`, findings to `docs/research/2026-12-31/lancer-fgo-file.md`), and the re-export of Star Rail heroes (Bronya and Fu Xuan out, seven to go). **Check first** whether both finished.

## 5. What the PC taught us today

- **The hard disk is the hold-up, not memory and not usage.** All of Linux sits on the slow spinning drive. Reading the same 301 MB took 75 to 183 seconds there and 6 to 8 seconds from the C: drive. One Godot start took 7 to 9 minutes. By the evening Godot jobs waited 1 to 2 hours.
- **So: few Godot jobs at once, and batch the checks.** About three Godot jobs fit in Linux's 10 GB (one takes about 2.4 GB). More helpers that need Godot only lengthen the line. Each helper runs its tests once, at the end, all files in one call. Everything that needs no Godot (plans, kits, data, searches, reviews) can go wide.
- **Join one thing at a time and import main once for several joins** where you can: the main folder once waited 55 minutes for one import (Godot reading new files into its cache). Finished work sat 4 to 128 minutes before joining; shorten that.
- **The full check runs only in the main folder** (it is refused in a helper folder) and needs most of the PC's memory, so run it when the line is short.
- **Films:** one at a time on the whole PC (the graphics card has 6 GB; two at once was tried and is not possible). Review rounds use stills, or one small film (`FILM_SIZE=small`); full size only for the owner's final film. No short time limit on films (`HEAVY_MAX=360` cut off films that were only slow). Films drawn by the processor are refused. Films wait while the owner plays a big game. **Check first** that a film finishes at all before handing out film work.
- **Every heavy program goes through `tools/heavy.sh`.** The memory table (what each heavy command needs, and the two pools) lives in the owner's global rules, `~/.claude/CLAUDE.md`, not in this repo.
- In numbers for the shift: 84 hours waiting in line against 52 running; 27 jobs killed for memory; about 20 of the 52 running hours ended in an error.

## 6. Safety rules to keep word for word

Copied from today's handoff, the work list and the project's rule file. Where I found no exact sentence today, it says so.

- Madara's packs (`inbox/zerneas_madara/`, `inbox/shedurr_madara/`): "Never run the `.dll` files in them." (handoff). The results page confirms: "The packs' program files (`.dll`) were never run."
- Downloads are the owner's clicks: "7 free downloads for the rest are your clicks" (results page). Helpers download nothing by themselves. Never run anything from `inbox/`.
- "Never open a Godot window on the owner's desktop; use the invisible capture route in `docs/testing.md`." (`CLAUDE.md`)
- `project.godot`: "If it shows up as changed again, find which Godot start writes it, and don't commit it." (handoff)
- The saved run: before a scripted run, "First check it does not touch the owner's saved run (`user://run_save.json`); keep `~/gameboy-work/check` as it is." (work list). Also give `tests/integration/test_battle_end_screens.gd` its own save file before working on battle-end saving, or it writes over the owner's saved run (work list; **check first** the exact wording in the row about saving right after a won fight).
- Nothing deleted from `assets/`: **check first**, I found no exact sentence in today's two pages. What the rule file says: ask before anything that "deletes the owner's assets"; junk goes to `trash/`, and "only the owner empties it".
- "Nothing that belongs to the game is ever git-ignored." Commit only your own files, by explicit path.
- Shirou's pack (`inbox/shirou`) also holds an undressed body: "never open, convert or use it." (`docs/helper-brief.md`)
- Real personal or outside-service rules: don't put the owner's name or project details into any outside service.

## 7. Open warnings for the owner

- Start a **new** run and pick **Short**. A run saved before a hero was added never offers that hero.
- After a won fight press **Continue**. **Main menu** throws the win and its gold away. Not fixed yet.
- The run is not balanced yet: the boss balance is not joined.
- The team screen's hero panel shows wrong Health and Attack (Kiana: 800 and 1100 shown, 2000 and 300 used). Fix is waiting in `helper-16`.
- A layout test fails on the squad-pick screen (`tests/integration/test_screen_layout.gd`). **Check first** whether it still does.
- The battle-rule fixes on main are untested there. The late-sound check has never run inside a full check.
- Nobody has listened to the 8 trimmed hit sounds or the pulled Japanese voices. 23 late swing sounds are left for the owner's ears (`docs/research/2026-12-31/late-sounds.md`).
- Acheron and Kafka still have no voice, no own sounds, stock effects, no splash picture and no face icon.
- Jingliu's heavy and ultimate use plain single swings for now (her real ultimate happens off screen, high in the air).
- The main folder has not read in 10 new enemy face pictures (as of the evening film sweep). **Check first.**
- The 21:30 export of eight Star Rail heroes failed for all eight; a re-export was running at 23:40.

## 8. The first five things to do

1. **Look before you start anything.** Usage figures, memory (`free -m`), the disk's state, which helpers and heavy jobs are still alive. Then open each folder in section 4 and note: finished and committed, half done, or stuck. Read each `reports/HANDBACK.txt`.
2. **Prove main is healthy.** With the Godot line empty, import the main folder once and run the full check (`tools/verify.sh`) there. It has not run since the battle-rule join. Fix or queue what it finds.
3. **Join the finished work one at a time, smallest risk first:** tests that need less memory (`helper-15`), Jingliu (`helper-5`), Himeko (`helper-4`), the run faults (`helper-16`), placeholder removal (`helper-11`), then the boss balance (`helper-10`). Get an Opus review before joining follow-ups and the back row (`helper-2`). One import of main for several joins where they don't clash.
4. **Speed up Godot before handing out more Godot work:** the shared cache on the C: drive (after its 10-minute safety test), and the films' working copy on C: (`helper-6`). Then prove one film finishes.
5. **Start the owner's top job with few Godot helpers:** hit-weight steps 1 to 3 on Archer's light attack, with before and after pairs. Fill the remaining places with work that needs no Godot: the four rule answers and the cap removal as soon as `game/combat/` is free, kit data for the next heroes, wiring plans for the voices. Keep at most about three helpers needing Godot at any time.

## Not checked

- No folder under `~/gameboy-work/` was opened and no git state was read: every line in section 4 comes from the two pages.
- Section 2 "Joined the game" and section 3 "Not good enough yet" of the results page were only skimmed by their first lines.
- `docs/roster.md` was not read (its counts come from the results page); `docs/plans/next-battle-rules.md`, `hit-weight-effects.md` and `look-and-feel.md` were read only at the top.
- What the midnight sprint's other helpers wrote.
- Whether anything joined, or any Godot job finished, between 23:40 and midnight.
- The current usage figures.
- The night manual (`.claude/skills/night/SKILL.md`) and whether its helper counts (ten helpers at most, per the work list) match this page.
