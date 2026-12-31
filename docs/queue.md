# The queue

The one list of work. The night shift (`/night`) takes from it; planning sessions add to it. Last filled: 31 December at 13:15, after the owner's answers to the demo night (new section at the top). Before that: 30 December and 28 December, the second from the owner's
review of the night of 27 December. Older rows and their details: `git show a280f7bc:docs/queue.md`.

**The owner's review comes first:** `docs/handoffs/2026-12-28-owner-review/README.md` (called "the review" below) says for every move what is wrong
and what to build. These are fresh notes, so the two-run count of every move in it starts again.

## How to use it

- **States:** READY (can be started), RUNNING (a helper has it), FOR OWNER (built, waits for your look), LOCKED (needs something from you),
  DONE (you said it's good), CLOSED (not needed any more, or covered by another row; the row says which).
- **Order:** top to bottom inside each lane. "After X" means X must be joined first.
- **Folder:** the work folder under `~/gameboy-work/`. "any" means any free one.
- Your answers from the morning page go in here: a new item, a changed state, or a line under "Details".

## New on 31 December, 13:15: the demo day shift. Start here

**Read `docs/handoffs/2026-12-31-day-shift.md` first.** It holds the order of work, the models, and what slowed the night down.
The owner is online and answers in chat.

**Owner's standing rule, 31 December 20:20 (numbers that are easy to change don't stop the work):** "I don't want to stop for such
specific numbers/things that can easily be tweaked later like damage numbers, stats and stuff as the actual balancing comes later, just
put whatever values make sense for now and go with it and change it however you want later, as long as I didn't set a value myself then
it's yours to tweak". So a helper picks such a number and carries on; a number the owner set himself stays.

**Also decided at 20:20, with no row of their own:** the helper type that brings in heroes (`model-onboarder`) may write files itself,
and the line in `CLAUDE.md` for the full check (`tools/verify.sh`) now says "main folder only". Both are done (`99069bca`).

**Usage rule for this shift (owner, 31 December, 13:00): there is no usage stop.** "Spare no expenses", "remove the 95% limit, work
until there's no more usage". Every row is open now, the Opus rows too; "after the reset" in the tables below no longer holds anything
back. The strongest model goes first (the Model column below is last night's; the handoff's table replaces it). Up to 16 helpers; at
most three on work that needs films, at most four imports or Blender jobs at once.

**Owner, 14:05: no usage stop.** "Not needed since I'll just continue after reset." So new work starts whenever a helper place is
free, on the cheapest model that does the job well (the 13:47 rule below still holds). If helpers fail on the week's limit, set one
background wait until 16:00 and carry on. The owner's other answers at 14:05: the team is 12 heroes at level 10 plus the 2 bonus
slots; Train Heartnet waits ("leave him for now"); the film recorder's priority: "do what's best for the run and makes our work
finish faster", so it goes to normal priority (row F22 below).

**Owner, 13:47: the cheapest model that does the job well, not the strongest.** Usage was going too fast (the week at 93% with the
reset at 16:00; the 5-hour window, which resets at 18:40, filling by about 1.6 points a minute). The owner wants the most work for the
usage. So every new helper starts on the cheapest model that can do its job competently: Sonnet (`implementer`) for hero imports that
have a one-command route, kits, data, docs, web searches and clean-ups; Haiku (`test-runner`) to run checks; Opus (`implementer-hard`)
only for run rules, shared battle code and a move that must match a reference; Fable only if Opus failed. Helpers already deep in a
job finish it. This replaces "the strongest model goes first" above and in the handoff.

**RUNNING since 13:25 (the day shift's first wave; brought up to date at 17:55).** After a crash, look in each folder (commits and unsaved files) and carry on.

| Row | Folder | Helper and model |
|---|---|---|
| H1 Himeko: DONE, joined 20:18 (`80140ad9`, pushed) | `helper-4` | `model-onboarder`, Opus |
| H1 Jingliu: her kit is committed; the helper is finishing (the first helper stopped at 14:03 after 2 of 16 import steps) | `helper-5` | `implementer`, Sonnet |
| G5 Archer's light attack: DONE, joined about 21:00 (`f2180437`, pushed). Since 21:30 the folder holds F23 and F24 (film copy on the SSD; a film waits while the disk is stuck) | `helper-6` | G5 was `implementer-hard`, Opus |
| F7: the motion tool is being readied for joining | `helper-8` | Sonnet |
| R12 levels were joined at 17:09. Now: boss balance, the weapon shop in every run (R16) and reachable levels (R19). At 20:21 the boss balance was reported on its branch, target not met for the boss Flame Reaver; a second helper is finishing it | `helper-10` | Sonnet |
| P1 (Kiana's pistol) and R11 (placeholder heroes and enemies taken out): three commits, testing | `helper-11` | `implementer-hard`, Opus |
| H21, the Naruto Storm heroes, first half: Shisui, Minato (Edo Tensei), Hashirama, Kushina, Iruka. At about 20:20: Shisui is built and waits for a last merge and checks; Minato, Hashirama and Iruka are prepared, not built; Kushina is skipped | `helper-12` | `implementer-hard`, Opus (the `model-onboarder` helper may not commit or write `content/`, so it handed the job back) |
| H21, the Naruto Storm heroes, second half: Jiraiya (Sage Mode), Mecha-Naruto, Naruto (Hokage) as a skin. Sasuke and Rin (folder "Lin Nohara") seem to have animation files but no body in the pack; the helper confirms, then skips them | `helper-13` | `implementer-hard`, Opus (same reason) |
| R13 seven more run faults, plus three extras: honest counters and messages (R20), an engine error line from the weapon cards, weapon kind names from data (since 17:55) | `helper-16` | Sonnet |
| Find the warning `Parameter "material" is null`: DONE, found about 21:00 on 31 December: harmless in play. The fix is row F25 | none | Sonnet |
| F11, the memory guard's line that stands still: DONE, joined 18:47 (`0542fe4d`) | `check` | Opus |
| Two reviewers read the placeholder removal and the motion tool before they join | none (reading only) | Opus |
| Design page for the battle rules the new kits need: writes `docs/research/2026-12-31/missing-battle-rules-design.md` | none (reading only) | Opus |
| H50 Train Heartnet, IN PROGRESS since 21:00 (the three parts are under "H50" below) | part 1 search; part 2 `helper-19` | see "H50" below |
| G3, first step: open Madara's two packs: DONE 13:53. The page with every command is `reports/morning/2026-12-31-day/madara_packs/index.html`; the full list is `inbox/madara_packs_open/contents.md`. Nobody has looked at an animation yet. Second step, for a Sonnet helper (`animator`) after the 16:00 reset: put `FireSeal.anim` and `FireHold.anim` on the pack's model (command 8 on the page), make the stills (command 9), compare with `inbox/madara/footage/b1_fire_signs_and_blow.jpg`, and only then port them onto our Madara for his light attack. The `.dll` files are never run | none; writes `inbox/madara_packs_open/` | `implementer-hard`, Fable |
| G3, second step: Madara's light attack in the real battle (fire, camera, stills; data fixes only). The body, with the pack's `FireSeal` and `FireHold` clips, was joined at 16:15 (`0237a1e4`). The camera and breath check JOINED 18:49 (`055ce54e`). Still open when it was built: he is very still during the held breath, the robe hem may dip into the floor | `helper-15` | `implementer`, Sonnet |

Waiting for an import place: H1 Silver Wolf (Blade waits: the owner marked it "sure"). Folders not to reuse: `helper-1` (Shirou's heavy, on hold), `helper-3` (Raiden
Shogun's body, on hold), `helper-7` (Kiana, H40), `helper-9` (Raiden Mei, H40), `helper-14` (Kenshiro, H40).

**The owner's answers and the rows they change.**

| Item | State | Needs |
|---|---|---|
| R12 Player levels 1 to 10 set the team size (replaces "the back row grows through upgrades") | FOR OWNER (joined 31 December 17:09, `d5a01994`; boss balance, the weapon shop in every run and reachable levels RUNNING in `helper-10`, Sonnet) | Owner, 31 December 13:40. Details below. Reviewed 31 Dec about 18:45: boss balance, join after small fixes and only once the boss results are inside the target (`docs/research/2026-12-31/review-boss-balance-before-join.md`); fixes sent to its helper. **Owner, 31 December 20:20:** team size stays as the game has it: "Actually let's start with 3 so at level 10 we have [1]2 correct, special store gives 2 so you can have 14 if you bought both and I think I'll have a bond giving extra 1, I'll think more about specific details when going into the actual game design of it". So 3 heroes at level 1, 12 at level 10, plus 2 from the special reward shops, 14 at most. Idea for later, not to be built yet: a "bond" (a bonus for having certain heroes together) that gives one more place. Boss balance reported 20:21 on its branch, not joined: target not met for the boss Flame Reaver; numbers are on the day shift's results page. |
| F22 The film recorder runs at normal priority, not below-normal | READY | Owner, 14:05. The hidden Godot that records films is started at below-normal priority (`tools/capture/hidden_desktop.ps1`), the likely reason films crawl beside Linux jobs. Sonnet; done when a film's Godot shows normal priority in Windows and one real film passes. Pair it with proving F5 (branch `f5-build-films`). (This row was also called F8, like the clip index row; renamed F22 on 31 December.) |
| H50 Train Heartnet (from the manga Black Cat): find a good model and animations | IN PROGRESS (owner, about 20:50; started 21:00; the earlier hold is lifted) | His gun is in `inbox/train heartnet/weapon/`. Boothill's whole kit and animations, Train as the hero and Boothill as a skin (another look). Details below **Owner, about 21:15:** "just look for a good looking gun-blazing animation that suits his model well and give it and his HSR light/heavy assignation based on which of them feels lighter/heavier". Read as: Boothill's lighter-looking move is Train's light attack, the heavier-looking one his heavy, and a slot left empty gets a good guns-blazing clip. Passed to the helper at 21:30. Train's own look stays the short blue jacket (the owner did not object). |
| Run faults seen in the pictures | FOR OWNER (joined 31 December 17:41, `3f858ff9`: five faults fixed; selling a hero now pays its full price, the sell question starts on "Keep", the last hero cannot be sold) | Enemy faces in the turn order; the "Merged!" message over two name tags; Welt's cane called a sword; Sonic's shop card with his arms straight out; selling by dropping on the shop |
| R13 Seven more run faults, found by the scripted run on 31 December | RUNNING (`helper-16`, Sonnet, since 17:55), with three extras: honest counters and messages (R20), an engine error line from the weapon cards, weapon kind names from data | Sonnet. The list, with causes and stills, is under "R13" below Now includes TX1 (the team screen shows the real health and attack). |
| R14 Run the script that clicks the run's real buttons | READY, when the PC's line of heavy jobs is short | Haiku. Written but never run; the file is unsaved in `~/gameboy-work/check`. Details under "R14" below |
| F10 Try vork for effect clips (owner asked 31 December 14:50 whether it helps) | READY, after the demo | Sonnet, about 30 minutes, one helper, while no film runs. vork (github.com/voyager-so/vork, free, MIT or Apache licence, runs on this PC only) is a program that draws pictures and video of a 3D scene written as a text file, on the graphics card. Read from its own pages on 31 December: it loads glTF/GLB models, has smoke, particles, soft and rigid bodies, and saves PNG, video with a see-through background and GLB. It does not convert FBX or Collada models, add a skeleton or move an animation from one skeleton to another, so it replaces none of our Blender steps, and its pictures are not the game's own, so it replaces no check. The one use worth a try: ready-drawn effect clips (smoke, debris, an explosion) for ultimates, saved as video with a see-through background and played in the battle. Needs the Windows install (`irm https://vork.world/install.ps1 \| iex`, a script from the internet: read it before running it) and the RTX 2060. It shares the one graphics card with films. Done when one effect clip plays over a battle still, with the time it took, or a note saying why it is not worth it |
| F9b The memory guard counts Linux Blender as a Windows program | DONE (31 December 15:21, joined `3c0fb64a`): a job whose Blender is the Linux one (`BLENDER_BIN` set to it, or the command names `blender-linux/blender`) is counted against Linux memory only; `tools/pipeline.sh` too when both `GODOT_BIN` and `BLENDER_BIN` are the Linux ones; `HEAVY_POOL=wsl` is no longer needed. A work folder gets the fix when it takes newest main. The guard's 3 tests pass | Sonnet; `tools/heavy.sh` (one helper at a time). Any command line with `blender` in it waits for 3000 MB free on Windows, even the Linux Blender (`~/.local/opt/blender-linux/blender`) that uses none. On 31 December four Blender jobs stood about 30 minutes for that reason while a film ran. Done when a Linux Blender job is counted against Linux memory only, with a test in the guard's own test file |
| F11 The memory guard's line stands still behind one big job, and its asks are wrong | DONE (joined 31 December 18:47, `0542fe4d`). A work folder gets the fix when it takes newest main | Opus. One helper on `tools/heavy.sh`. Refuse a full check in a helper folder; an old job blocks younger ones 5 minutes at most; new asks from `docs/research/2026-12-31/workflow-audit.md`; list `tools/anim/sheet.sh`; write the command into the peaks list. Done when the guard's tests pass, with one new test for the stuck line. From `docs/research/2026-12-31/workflow-audit.md` Built 18:05 on `work/check` in four commits with 9 tests on fake jobs; review started 18:15. It only fully works once every helper folder has merged main after the join, because each folder has its own copy of the script |

**R13. Seven more run faults (scripted run, 31 December).** Stills are the earlier shift's, in `reports/morning/2026-12-31-day/run_check/`. Most serious first:
1. Merging looks like it does nothing. A rank 2 Gintoki shows Health 900 and Attack 150, the rank 1 numbers. Fights do add 30% per rank; the hub prints the plain numbers. Cause: `game/run_ui/hub_hero_panel.gd` line 63. Still `06_hub_full_1920x1080.png`.
2. The stop counter can never fill. It counts every stop on the map, but the player walks one path ("6 / 12" at the win; the end screen counts right, "2 of 9"). Cause: `game/run_ui/team_hub.gd` line 176. Still `17_hub_later_1920x1080.png`.
3. More weapons that are not swords show a sword picture: Bloodied Gauntlets, Gunbai (Madara's fan), Star Platinum. Stills `15_item_shop_1920x1080.png`, `12_weapons_1920x1080.png`.
4. Gilgamesh has stand-in move names (Jab, Double Cut, Triple Smash, Sweeping Finisher), and Phainon's files share three of them. Still `07_hub_selected_1920x1080.png`.
5. Gintoki's face is cut off below the eyes on the victory screen. Still `16_fight_won_1920x1080.png`.
6. Map labels are too tight: "Hard fight (done)" and "Reward + shop" touch or cross their box edge. Still `17_hub_later_1920x1080.png`.
7. Madara's shop face is hard to see: black hair on a near-black card, dimmed when gold is short. Still `05_shop_no_gold_1920x1080.png`.
Done when each is fixed, a still shows it, and the run's tests pass. Not looked at by the scripted run: the main menu, a fight in progress, the boss.

**R14. The click-through script.** `tools/capture/run_through.gd` (unsaved, with its `.uid`, in `~/gameboy-work/check`; keep that folder as it is) plays a run by pressing the real buttons and saves a picture of every screen, so it also covers save and continue, pause and back to the menu. It has never run, so it is not joined. It writes its settings to its own file (`user://run_through_tmp.cfg`), but check before the first run that it does not touch the owner's saved run (`user://run_save.json`): the run's end screen deletes the saved run. Command, with `GODOT_BIN` set, then once more with `--part=lose`:
`cd ~/gameboy-work/check && HEAVY_WAIT=3000 tools/heavy.sh tools/capture_clip_script.sh tools/capture/run_through.gd --out=/mnt/f/Projects/gameboy/reports/morning/2026-12-31-day/run_check/clicks --part=win`

**R12.** The owner replaced the back-row purchase at 13:40 on 31 December. Their words: "let's have levels from 1 to 10, at 1 you can
have team limit of 3 and you get extra team slot for each level so now the max is 13 normally at max level with 2 you can get in
special reward shops (where there's weapons also). And keep all slots available but you should have at least 1 character in front row
(the team slots are max with min 1 in front so you can have just 1 character and it's fine). So now the gold you get can buy XP to
increase your level or buy new heroes or refresh hero store, it's a mix of HSR currancy wars with TFT with some of my personal
preferences". XP and heroes are bought in the same hero shop; the player moves heroes freely between front, back, support and bench;
the bench holds 15. What is built: a player level per run (1 to 10) with XP (experience points, the counter that fills up to the next
level); a team limit per level as a list of ten numbers in data (3 at level 1, one more per level); two bonus team slots from the
special reward shop that also sells weapons; all board places open from the start (4 front, 10 back, 1 support, the counts are data);
at least one hero in the front row to start a fight, and a one-hero team is allowed; a "Buy XP" entry in the hero shop (placeholder: 4
gold for 4 XP); a bench of 15; the hub shows level, XP bar and "Team 3/5". An old save loads at the lowest level that holds its board.
The question "12 or 13 at level 10?" is closed (owner, 31 December 20:20): 12, as built, plus 2 from the special reward shops. Done when the tests pass (level-up to 10, the limit refusing one hero too many, bonus slots capped at 2, no
front-row hero means no fight), the stills in `reports/morning/2026-12-31-day/back_row/` are clean and the scripted run (R10) passes.

**H50.** Search the mod sites and model sites as H30 did (no login, nobody pretends to be a person, downloads behind a login are the
owner's clicks). Wanted: a body with a skeleton, his coat and choker, and animations if any game has them (he is in the Jump games).
Report as a page with a picture of every find and a link, in `reports/morning/2026-12-31-day/train_heartnet/`, so the owner can pick.
His gun Hades is already here: `inbox/train heartnet/weapon/hades_2023_update.glb` and `hades_gun_black_cat_base.glb`. No kit yet:
a helper writes a first one from the manga (a gunman; placeholder numbers), as the 30 December rule for heroes without a kit allows.
The owner wants "The basic one from the series" (13:40). **Search result, 13:45:** no ready 3D Train was found on Sketchfab, Nexus Mods,
GameBanana, DeviantArt, Niconi 3D or Booth; The Models Resource refused automated visits and BowlRoll and VRoid Hub could not be read.
His only confirmed 3D game is the PlayStation 2 game "Black Cat: Kikai Shikake no Tenshi" (2006), and no copy of its model was found.
The helper's pick is a stand-in: Caelus (Star Rail's male hero, `playerboy` in the local game files, 169 animations) re-dressed as
Train, with Boothill's gun animations (89, about 30 for battle; nobody has tried them on Caelus yet). Page:
`reports/morning/2026-12-31-day/train_heartnet/index.html`. The choice came at about 20:50 (next paragraph).

**H50, owner, 31 December about 20:50 (no longer on hold).** Their words: "Let's get train heartnet model (search for it again and if not
found get detailed reference images and make it out of the closest model to him we have), then Just import all of HSR Boothill's kit
AND MAKE TRAIN THE ORIGINAL CHARACTER WITH ALL OF BOOTHILL'S ANIMATIONS AND KIT and Boothill himself as a skill with his weapon, as
ofc Train will use his signature weapon Hades which I already have a model for". The coordinator reads "as a skill" as "as a skin"
(Boothill as a look you can select, with his own revolver) and has told the owner so. IN PROGRESS:
1. Started 21:00: a second web search for a Train model, plus 8 to 12 reference pictures into
   `reports/morning/2026-12-31-day/train_heartnet/refs/`, and a pick of the closest body we have.
2. Starting in the new work folder `helper-19`: take Boothill out of Star Rail and bring him in as hero id `train` (the name the game
   files use), with Boothill's kit and all his animations, and Boothill's own body and revolver as a skin.
3. After the search reports: Train's own body as the default look, holding Hades from `inbox/train heartnet/weapon/`.

## New on 31 December (planning session): the demo night

**What the owner decided (30 and 31 December).** "Golden battle first" is dropped. A presentable demo is due by the end of 31 December,
and a game that is fun to play counts for more than polished animation. Four lines of work run side by side: the run (the roguelike
mode), many more heroes, polish of the golden four only (Welt, Madara, Archer, Alice), and game polish. The night runs hands-off until
the owner stops it. Everything in this section comes from that planning session; the audit behind it is in the session's reports
(why moves miss their references, how ready the hero pipeline is, where the time went).

**Usage decides the order.** At 01:40 on 31 December the week stood at 82%, and it resets at about 16:00 the same day.
- **Before the reset:** Sonnet and Haiku rows only. An Opus row starts only when its line has nothing else READY, and never more than
  one Opus helper at a time.
- **Tonight's stop:** there is no 30-point stop (owner: run until I stop it). Stop opening new rows at 95% of the week. Then keep the
  morning page true, wait for the reset (one background wait that wakes you), and carry on with a fresh count.
- **After the reset:** every lane full, Opus rows included.

**Lanes tonight (ten helpers at most; memory is guarded by `tools/heavy.sh`, not by the number of helpers).**

| Line | Helpers | Rows |
|---|---|---|
| Fixes and setup | they take places in the lines below | F rows. They come first, because the other lines build on them |
| The run | 2 to 3 | R rows |
| Heroes in bulk | 3 to 4 | H rows |
| Golden four polish | 1 to 2 | G rows, then MO6 and MO7 |
| Game polish | 2 | P rows, then the READY rows left in the 30 December tables (U4, U4b, U6, U7c, L23, L38, L40, M15, L27) |

A line with nothing READY lends its places to another line.

**On hold.** Hand-made moves for heroes outside the golden four cost the most and are what the owner postponed ("older ones will be
revamped later once the golden ones reach a satisfactory level"). Rows A26 to A86, M11b, M19 to M21 and L42 are LOCKED until the owner
says to resume. Unjoined work in their folders stays where it is. Heroes without real moves get them from real clips instead (H40).

**Rules for every row here.**
- Real characters and enemies only (owner, 31 December). Nobody adds a mannequin, a shape-built enemy or an invented hero.
- Kit numbers are placeholders copied from a similar hero until the owner balances them.
- Real animation files first: before any move is built, list the animation files that exist for that hero. A pose is typed by hand
  only where no clip has it.
- The cheapest model that gets it right. The Model column is the first run; a failed run goes one model up.
- Tests: several files in one call (`tools/test.sh res://a.gd res://b.gd`). Films for review rounds: `FILM_SIZE=small` in front.
  Only the film for the morning page is full size.
- Nothing is deleted. Files that go are moved with `tools/cleanup.sh` into `trash/`, which only the owner empties.
- The old design docs are back (owner, 31 December): the run's specs are `docs/specs/02-run.md` to `05-weapons.md`, the build notes of
  12 December are in `docs/handoffs/`, the 12 decision tickets in `docs/wayfinder/tickets/`. They are older than the code: where a
  returned doc and a newer one disagree, the newer wins, and `docs/roadmap.md` still describes the dropped golden-battle plan.
- Nothing is frozen any more (owner, 31 December: the golden-run rule is gone). What gets built is what this queue lists.
- Mod sites: see H30. No helper pretends to be a person to get past a site's block, and no helper uses the owner's logged-in browser.

### Fixes and setup (these go first)

| Item | State | Model | Needs |
|---|---|---|---|
| F1 The Star Rail import keeps every clip and the camera files | DONE, joined (the full one-command import has not been run since the change; H1's first hero proves it) | Sonnet | first of all; H1 and G1 wait for it. Details below |
| F2 The rule "real animation files first", and three lessons that live only in one hero's plan, written into the skills | DONE, joined. Found on the way: the add-skin step only warns about another skeleton and registers the skin anyway (`tools/pipeline/pipeline.py:1144`); making it refuse is still to do | Sonnet | no films; can start at once. Details below |
| F3 Joint limits checked on the finished clip, whatever made it | DONE (joined 31 Dec; list in docs/research/results/35-joint-limits-today.md) | Sonnet | can start at once. Details below |
| F4 A check for arms and hands inside the body | DONE | Sonnet | after F3 (same tool). Details below |
| F6 Measure our move against the game's own clip, elbows included | DONE (31 December) | Sonnet | after F1. Details below |
| F8 One searchable index of every clip of every hero and pack, with pictures | DONE (joined 31 December: page `F:\Projects\gameboy\reports\clip_index\index.html`, search `tools/anim/find_clip.sh "hook punch"`) | Sonnet | after F1; H40 waits for it. Details below |
| F5 The two build commands film on the graphics card | WRITTEN, NOT PROVEN | Sonnet | Commit `297cdd28` on branch `f5-build-films` (cherry-pick it into a free work folder). It joins only after two real films pass. Details below |
| F7 In-between movement made by code (curves, slow in and out, offsets, overshoot) | RUNNING (`helper-8`; the review at 18:00 said fix first: the recipe checker refuses the new words `drift` and `heavy`, a punch lands 4 pictures late, three tests prove nothing; the helper is fixing these). After joining it is NOT done: the row still asks for before and after films of Madara's light and Jotaro's basic | Opus | after the reset, after F3. Details below. Reviewed 31 Dec about 18:45: second round, join after small fixes (`docs/research/2026-12-31/review-motion-tool-round-2.md`); fixes sent to its helper. The motion tool itself was joined at about 19:42 (`26c7ab66`); no hero uses it yet and its demo punch ends at waist height. |
| F9 Each hero's own list of camera moves and sounds | READY | Opus | after the reset; shared battle code, one helper at a time. Until it is joined, join hero work one hero at a time. Details below Build plan written 18:12: `docs/research/2026-12-31/hero-camera-and-sound-lists-plan.md` (eight one-commit steps; the sound half is mostly built, only Shirou's music is still in the shared file; the camera file is under `content/presentation/camera/`; the risky step moves Welt, Madara, Archer and Alice, and a lost name is skipped without an error, so a test must list every moved name) |
| F12 Work folders share their game files | READY | Opus | First a test on two folders (cold content check time before and after; an import in one must not change the other). Then `tools/worktree.sh`. Done when two folders share the files and the times are written down. From `docs/research/2026-12-31/workflow-audit.md` |
| F13 One command to join, push and import | READY | Sonnet | `tools/join.sh`; `tools/worktree.sh next` copies the main folder's imported files. Done when one real join runs through it. From `docs/research/2026-12-31/workflow-audit.md` `docs/research/2026-12-31/shift-workflow-audit.md` asks for the same script (its row WF3): catch up, rebuild `pipeline/board.json`, checks, join, push, import. |
| F14 The guard holds back when the disk is stuck | READY, after F11 | Opus | Measure `/proc/pressure/io` (how long programs wait for the disk) against job run times first, then choose the limit. Done when the limit and its measurement are in `tools/heavy.sh`. From `docs/research/2026-12-31/workflow-audit.md` |
| F15 Helper brief and manual agree | READY | Sonnet | The "disagree or repeat" table in the audit. Done when each subject is said once. From `docs/research/2026-12-31/workflow-audit.md` |
| F16 Scripts set their own settings and guard each Godot start | READY, after F11 | Sonnet | Default `GODOT_BIN` and `CAPTURE_MIRROR_DIR` in work folders; looping scripts in `tools/` guard each start. From `docs/research/2026-12-31/workflow-audit.md` |
| F17 Short queue | READY | Haiku | Move DONE rows and past sections to `docs/queue-done.md`, keep every open row. Done when `docs/queue.md` is under 40 KB. From `docs/research/2026-12-31/workflow-audit.md` |
| F18 A faster disk for Linux | DONE (the owner freed space, 31 December about 21:15: C: has 32 GB free, it had 8) | none | Everything runs from one spinning disk; C: (the fast one) has 7 GB free. From `docs/research/2026-12-31/workflow-audit.md` **Owner, 31 December 19:50:** you will delete the files yourself. The list is written: `reports/morning/2026-12-31-day/c-drive-cleanup.md`, kept on this PC only (not saved in git). Nobody else deletes. 23.3 GB can be freed now by deleting nine old Linux swap files (leftover scratch files Windows keeps for the Linux system); the one in use stays. Only about 27 of the 104 GB used on C: comes from these; the rest is Windows and your programs. |
| F19 The no-numbers check also covers the run's rules | READY | Sonnet | Done when `tools/check_magic_numbers.sh` checks `game/run` and `game/meta`, accepts `# tune-ok: why`, and passes. Finding C1. From `docs/research/2026-12-31/rule-sweep-and-stale-docs.md` |
| F20 The content check compares numbers in descriptions with the data | READY, after the demo | Sonnet | Done when changing a duration without its text makes the check fail. Finding C5. From `docs/research/2026-12-31/rule-sweep-and-stale-docs.md` |
| F21 The sword crescent effect asks the flash limiter (the part that keeps bright flashes under 3 a second, for photosensitive players) | READY, one helper in `game/battle/` at a time | Opus (shared battle code) | Done when `_slash()` in `game/battle/effects_player.gd` (line 524, and the calls at 171 and 677) goes through `FlashLimiter`, and Kiana and Raiden Mei are back in `tests/unit/battle/test_impact_frame.gd` (the "KNOWN GAP" note near line 420: with every hit critical Kiana gives 5 to 6 flashes a second, Raiden Mei 4). Found by the review of the placeholder removal on 31 December |
| F23 Put the film copies on the SSD (the fast drive, C:) | IN PROGRESS (`helper-6`, since 21:30) | Sonnet | Small. Set `CAPTURE_GPU_DIR=/mnt/c/Caches/gameboy-gpu` (already supported at `tools/capture_mirror.sh:22`); one copy is about 4 GB |
| F24 A film waits while the disk is stuck | IN PROGRESS (`helper-6`, since 21:30) | Sonnet | Small. A check before a film starts that waits while the disk stall figure (how much of the time programs stand waiting for the disk, `/proc/pressure/io`) is high. Then one test still, `tools/heavy.sh tools/screenshot.sh /tmp/disk_check.png res://game/battle/battle.tscn`, to confirm loading drops to about a minute on a quiet disk. Overlaps row F14 |
| F25 The harmless `material is null` error lines from Alice | READY, low priority: shared battle code, so it rides along with the next battle-screen helper | Sonnet | 3 lines each time a test creates and removes her, only in test runs with no window (they use a stand-in painter that draws nothing). Likely source: her close-up face effect, `game/battle/face_close_up.gd`, function `_show_through()`, about lines 67 to 90, which copies materials (the paint settings of a model's surface) for her 3 face pieces listed in `content/presentation/close_up_look.tres`. Smallest fix, untested: remember each piece's material before swapping it and put it back when the node is removed. Cheap check: `tools/test.sh res://tests/unit/battle/test_face_cue.gd` and count the error lines |
| WF1 Helpers run the main folder's copy of the memory guard (`tools/heavy.sh`, the script that makes heavy programs wait for memory) | READY | Sonnet | Small. Done when the helper brief and both shift manuals say so and a job from a work folder shows its command in the guard's list. From `docs/research/2026-12-31/shift-workflow-audit.md` |
| WF2 Right memory asks for the hero-import scripts, and write down busy and refused turns | READY | Sonnet | Small. Done when the script that held 8.3 GB asks for that much or is split into steps that fit, and a test shows a "busy" line being written. From `docs/research/2026-12-31/shift-workflow-audit.md` |
| WF4 `tools/worktree.sh catchup`: a helper's folder can safely take in the newest game, and the brief allows it | READY, after F13 | Sonnet | Small. Done when a folder that is behind takes main in, and on a clash it stops and changes nothing. From `docs/research/2026-12-31/shift-workflow-audit.md` |
| WF5 One limit on helpers that need Godot, in both shift manuals; drop the outdated sentence about films | READY | Sonnet | Small. Done when the number stands in one place. From `docs/research/2026-12-31/shift-workflow-audit.md` |
| WF6 Before joining, a change to hero data also runs the run's tests (`tests/unit/run`) | READY | Sonnet | Small. Written in the manual, or done by `tools/join.sh` (row F13). From `docs/research/2026-12-31/shift-workflow-audit.md` |
| WF7 Adding a hero no longer touches a shared list: `docs/assets.md` without a hero list, the hidden-heroes test without a written-out list | READY | Sonnet | Small. Done when adding a hero touches neither file. From `docs/research/2026-12-31/shift-workflow-audit.md` |
| WF8 One file per hero instead of the shared lists in `content/run/run.tres` and `content/meta/meta.tres` | READY, after today's hero work is joined | Sonnet | Medium. Done when two new heroes built side by side join with no clash. From `docs/research/2026-12-31/shift-workflow-audit.md` |
| WF9 Helpers also save their report as a file in their work folder | READY | Sonnet | Small. Done when the brief says so, the manual reads it, and the file is never committed. From `docs/research/2026-12-31/shift-workflow-audit.md` |
| WF10 Join or write off the old work folders (`helper-1`, `helper-3`, `helper-14`, `helper-7`, `helper-9`) | READY, coordinator | Sonnet | Small. Done when each is joined, or listed here with why it stays. From `docs/research/2026-12-31/shift-workflow-audit.md` |
| F26 Search for skills and setup upgrades we could add | IN PROGRESS (since 21:30) | none | Owner, 31 December about 21:15: "You can make an agent search for skills/setup upgrades we can implement if you want". A skill is a written manual a helper reads before a kind of job. Writes `docs/research/2026-12-31/setup-upgrades.md` |
| SW1 The main folder has not imported 10 enemy face pictures (import: Godot reading new files), so some enemies and two fights (`five_enemies`, `bog_ambush`) failed to load | DONE (the import finished at about 20:54, after 18 minutes; Himeko and the 10 enemy faces now load) | Sonnet | Run `tools/heavy.sh tools/godot.sh import` in the main folder, then start the game once and look for errors. From `docs/research/2026-12-31/battle-film-sweep.md` |
| SW2 Find why no film recorded on the graphics card has finished since 17:32 | READY (cause found about 20:55; no film has finished yet) | Opus | All six films since 18:06 ran past the time limit; cause unknown. Done when a film finishes and the cause is written down. **Cause, 31 December: the hard disk is overloaded, not memory** (details on the day shift's results page); the fixes are rows F23 and F24. From `docs/research/2026-12-31/battle-film-sweep.md` |
| SW3 Watch the new moves of Acheron, Kafka, Welt and Alice once films work again | LOCKED (until SW2) | Sonnet | 16 films. Also check that Acheron and Kafka leave the left edge of the screen on the way back, and that a gun of Kafka's hangs in the air away from her hand. From `docs/research/2026-12-31/battle-film-sweep.md` |
| L46 Fix the stale docs and skill listed in the rule sweep | CLOSED (merged into L27) | Sonnet | With L27 (which already covers `docs/STATE.md`); the "Sweep 2" table has the sentences. From `docs/research/2026-12-31/rule-sweep-and-stale-docs.md` |
| T2 Tests for battle rules nothing checks: waiting enemies, two heroes falling at once, death by damage over time, defeat with a back row | READY | Sonnet | Nothing first; tests ranked 1 to 4, 17 and 18 in the page's table. From `docs/research/2026-12-31/test-gaps.md` |
| T3 Tests for enemy strength in the run: boss, hard fights, growth by map layer, enemy count, summons | READY | Sonnet | Nothing first; tests ranked 5 to 9. From `docs/research/2026-12-31/test-gaps.md` |
| T4 Tests for run money and map refusals, damaged saves included; make a damaged save load as "no save" if its test fails | READY | Sonnet | Nothing first; tests ranked 10 to 16, 24 and 25 (the damaged save is 13). From `docs/research/2026-12-31/test-gaps.md` |
| T5 The remaining battle tests: re-aim and cancel, swap refusals, shields against damage over time, enemy aim, stunned assist | READY, after T2 | Haiku | Tests ranked 19 to 23. From `docs/research/2026-12-31/test-gaps.md` |
| T6 Decide two rules: may a stunned hero fire its ultimate, and may a full bench buy the copy that merges | CLOSED (both answered by the owner) | Sonnet | Suspected bugs 1 and 4 on the page. From `docs/research/2026-12-31/test-gaps.md` **Owner, 31 December 19:50:** may a stunned hero fire its ultimate: "no, same rule for enemies" (sent to the helper fixing the battle rules, `helper-2`). Full bench: "sure" (row EC2). |
| BR1 Damage over time counts toward breaking a boss's charge and starts its next phase at once | RUNNING (`helper-2`, since 18:55) | Opus | Faults 1 and 2 of the page; one place in `battle_sim.gd`; add a test for each. From `docs/research/2026-12-31/battle-rules-bug-hunt.md` |
| BR2 A status ticks once per turn, also when an ultimate delays that turn | RUNNING (`helper-2`, since 18:55) | Opus | Fault 5, on the page; small; after BR1 (same function). From `docs/research/2026-12-31/battle-rules-bug-hunt.md` |
| BR3 A one-turn stun costs one turn, and a stunned hero cannot swap | RUNNING (`helper-2`, since 18:55) | Opus | Faults 7 and 9, on the page; must be done before any hero gets a stun. From `docs/research/2026-12-31/battle-rules-bug-hunt.md` **Owner, 31 December 19:50:** a stunned hero may not fire its ultimate either: "no, same rule for enemies". Sent to this helper. |
| BR4 The rules refuse wrong requests themselves | RUNNING (`helper-2`, since 18:55) | Opus | Fault 13, four small checks, on the page. From `docs/research/2026-12-31/battle-rules-bug-hunt.md` |
| BR5 First fighter of a new wave gets its healing and damage over time; turn strip uses the assist delay setting | RUNNING (`helper-2`, since 18:55) | Opus | Faults 10 and 12, on the page. From `docs/research/2026-12-31/battle-rules-bug-hunt.md` |
| BR6 Should two slows, Shocks or Knots with the same name add up? | CLOSED (owner: no caps) | Opus | Fault 4, on the page. Pick: no, they share one limit. Until answered they keep adding up. From `docs/research/2026-12-31/battle-rules-bug-hunt.md` **Owner, 31 December 19:50:** "I don't like capping things as I really love wacky combos". They keep adding up; no limit is built. Move texts that state a limit are corrected (row TX8). |
| BR7 Should a boss's speed-up also shorten the wait it is already in? | FOR OWNER | Opus | Fault 3, on the page. Pick: yes. Until answered nothing changes. From `docs/research/2026-12-31/battle-rules-bug-hunt.md` |
| BR8 Energy for each hit taken, or for each attack taken? | FOR OWNER | Opus | Fault 6, on the page. Pick: keep each hit and correct the spec. Until answered nothing changes. From `docs/research/2026-12-31/battle-rules-bug-hunt.md` |
| BR9 Should a supporter keep a full bar when nobody is there to hit? | FOR OWNER | Opus | Fault 11, on the page. Pick: yes, before Liora, Orrin or Tamsin are released. From `docs/research/2026-12-31/battle-rules-bug-hunt.md` |
| BR10 Should a boss that is broken and stunned lose one turn or two? | FOR OWNER | Opus | Fault 8, on the page. Pick: one. Only matters once a hero has a stun. From `docs/research/2026-12-31/battle-rules-bug-hunt.md` |
| BH1 Safety time limit on the battle screen's waits | READY | Opus | Before the per-hero camera and sound lists. In `_drain_hits` and the other unlimited waits of `battle.gd` and `cue_player.gd`. The limit lives in `battle_presentation.tres`, is longer than the longest ultimate and ignores paused time. Done when a test with a hit that never finishes gets its next turn and one warning. From `docs/research/2026-12-31/battle-screen-hang-hunt.md` |
| BH2 A won run fight can't be lost by giving up during the winning moment | READY | Opus | `battle.gd` 3368 and 3398. Done when a test gives up after the last blow and the gold and the cleared map node are kept, and paid only once. Same lost win as RD1: same fix area as RD1, do them together. From `docs/research/2026-12-31/battle-screen-hang-hunt.md` |
| BH3 Attack animations never loop | READY | Opus | `_play_attack_clip` in `combatant_view.gd:1154`. Done when an attack saved as looping still ends in a test, and idle still loops. From `docs/research/2026-12-31/battle-screen-hang-hunt.md` |
| BH4 The other bright effects ask the flash limiter and obey "flashes off" | READY | Opus | Do it together with the existing row about the sword crescent. Start with `_ribbon`, `_flash` and heavy hits in `_anime_hit` (`effects_player.gd` 457, 362, 668). Done when `test_impact_frame.gd` passes with Acheron and Kafka added. Same fix as F21 (the sword crescent half). From `docs/research/2026-12-31/battle-screen-hang-hunt.md` |
| BH5 F9 works only in a developer version | READY | Opus | `battle.gd:596`. Not while the end panel is open. Done when a normal build ignores the key. Same fix as the F9 part of RD6. From `docs/research/2026-12-31/battle-screen-hang-hunt.md` |
| BH6 The "has fallen" message names the right hero | READY | Opus | `battle.gd:3258`, one `break`. Done when a test with two fallen heroes names the first. From `docs/research/2026-12-31/battle-screen-hang-hunt.md` |
| BH7 Hit effect styles for heroes that fall back to the amber gun | READY | Opus | Skin files only, no code. Acheron and Kafka first, then the others in finding 8 of the page. Take a picture of a hit before and after. From `docs/research/2026-12-31/battle-screen-hang-hunt.md` |
| BH8 Small guards: empty move list, fighters without a body, unknown camera names | READY | Opus | `battle.gd` 1713 and 2068 plus the lines in finding 5 of the page, `camera_director.gd` 630 and 841. Done when each one warns once and the fight goes on. From `docs/research/2026-12-31/battle-screen-hang-hunt.md` |
| SK1 Skills and docs stop telling helpers to run the full check | DONE (joined 64876b31) | Sonnet | Part 1 of the page, table rows as written. From `docs/research/2026-12-31/skills-and-docs-audit-for-helpers.md` |
| SK2 Rewrite the content-authoring skill for moves | DONE (joined 64876b31) | Sonnet | Finding 1. Check every folder and field against `game/content_types/`. From `docs/research/2026-12-31/skills-and-docs-audit-for-helpers.md` |
| SK3 Remove the old freeze from production-director and the roadmap | DONE (joined 64876b31) | Sonnet | Finding 2. From `docs/research/2026-12-31/skills-and-docs-audit-for-helpers.md` |
| SK4 One film rule: stills first, no short time limit | DONE (joined 64876b31) | Sonnet | Findings 3 and 4. From `docs/research/2026-12-31/skills-and-docs-audit-for-helpers.md` |
| SK5 Fix the warnings, Kiana ban and commit lines | DONE (joined 64876b31) | Sonnet | Findings 5, 6 and 7. From `docs/research/2026-12-31/skills-and-docs-audit-for-helpers.md` |
| SK6 Put the memory guard in skill commands | DONE (joined 64876b31) | Sonnet | Finding 9; also voice-lines. From `docs/research/2026-12-31/skills-and-docs-audit-for-helpers.md` |
| SK7 Shorten and fix the Star Rail import skill | DONE (joined 64876b31) | Sonnet | Finding 10. No rule may be lost in the move to `references/`. From `docs/research/2026-12-31/skills-and-docs-audit-for-helpers.md` |
| SK8 Small stale lines, model table, model-onboarder | DONE (joined 64876b31) | Sonnet | Findings 8, 11 and 12. From `docs/research/2026-12-31/skills-and-docs-audit-for-helpers.md` |
| MEM1 Windowless runs load content only when asked | RUNNING (`helper-15`, since 18:55) | Sonnet | `game/content/content.gd`. Done when the peak of `tests/unit/combat/test_heal.gd` is written down before and after, and a full test run passes. From `docs/research/2026-12-31/less-memory-per-godot-job.md` |
| MEM2 Rule tests load only the files they use | READY, after MEM1 | Sonnet | Start with `tests/unit/combat`. Done when the folder's peak is written down before and after. From `docs/research/2026-12-31/less-memory-per-godot-job.md` |
| MEM3 Measure the memory pool setting | READY | Haiku | Two runs of the smoke test, with and without `MALLOC_ARENA_MAX=2`. Change `tools/godot.sh` only if it saves over 100 MB. From `docs/research/2026-12-31/less-memory-per-godot-job.md` |
| MEM4 Try compressed hero pictures and show the owner | READY for the trial, FOR OWNER to keep | Opus | Throwaway work folder. Done when the content check's peak before and after is written down and there are side-by-side stills of each golden-four hero (Welt, Madara, Archer, Alice). From `docs/research/2026-12-31/less-memory-per-godot-job.md` |
| MEM5 Data files hold model paths, loaded when needed | FOR OWNER | Opus | Large change to shared code. Decide after MEM1 and MEM2 are measured. From `docs/research/2026-12-31/less-memory-per-godot-job.md` |
| MF1 Small pictures for Acheron and Kafka (today each shows as a coloured square with a letter) | READY | Sonnet | Add a square `assets/icons/<hero>.png`, plus `portrait` and `portrait_face` (the two picture settings) in each hero's default skin file (a skin is one outfit). No ready picture in `assets/icons/hsr/heroes/`, so one has to be made or fetched. Done when both heroes show a face in menus, the run and battle. From `docs/research/2026-12-31/missing-file-sweep.md` |
| MF2 Let Sonic's Shadow looks be picked | READY | Sonnet | Add the Shadow and Super Shadow skins (outfits) to `skins` in `content/characters/sonic.tres` after the Sonic branch `work/helper-14` joins (a branch is a separate copy of the work, not yet added to the main one). Done when both skins load and a picture shows them. From `docs/research/2026-12-31/missing-file-sweep.md` |
| MF3 Remove unused move names from enemy skins | READY | Sonnet | 21 names in 10 enemy skin files, in `move_anims` and `move_hit_sounds` (the lists saying which body movement and hit sound each move uses), for moves those enemies do not have. Done when those lines are gone and the content check passes. From `docs/research/2026-12-31/missing-file-sweep.md` |
| MF4 Rebuild the lost bone maps in a saved folder | READY | Sonnet | A bone map says which bone of one skeleton matches which bone of another, used to copy movements across. 15 of them were in a folder git does not save and are gone. Point each `clips.json` (the file listing a hero's or enemy's movements) at the new folder; include Flame Reaver's reimport script. Done when the maps are saved in git and copying the movements in no longer stops with an error. From `docs/research/2026-12-31/missing-file-sweep.md` |
| MF5 Decide on the unused content files (files in `content/` that nothing names) | READY | Sonnet | Start with the three Gintoki props (objects shown during a move): wire them in or set them aside. Done when each listed file is either used or set aside. From `docs/research/2026-12-31/missing-file-sweep.md` |

### The run

| Item | State | Model | Needs |
|---|---|---|---|
| R1 Real heroes in the run | DONE (joined 31 December; 5 real heroes, the rest come with R4) | Sonnet | first run row. Details below |
| R2 Real enemies for the run, from Star Rail | DONE (joined 31 December): ten enemies and three bosses (Flame Reaver, Cocolia, Voidranger: Overlord) in the run and in endless. Left: enemies show a letter instead of a face in the turn order; a full re-import of the Overlord loses his lift off the floor (it sits in `aml_boss_model.tscn`) | Sonnet | takes a models place; can start at once. Details below |
| R5 Run screens: film them all, compare, write the plan | DONE (joined 31 December: docs/plans/ui-run.md, 7 jobs in order of gain, 38 pictures) | Sonnet | can start at once; writes `docs/plans/ui-run.md` and the jobs for R6 to R9. Details below |
| R3 The run against the owner's design, line by line: list what is built, what differs, what is missing, then build the missing parts | DONE (joined 31 December) | Sonnet | can start at once with the list; building after R1. Details below |
| R4 Weapons for real heroes: a class, a signature weapon with its real model, a signature move | DONE (joined 31 December: 16 real heroes in the run with their own weapons) | Sonnet | after R1 and F1. Details below |
| R6 Picking the squad and the difficulty for a run | DONE | Sonnet | after R5 |
| R7 Team hub: the map on top, the board in the middle, the bench of 10 below, with drag and drop | DONE (31 December, f4f5c14d; dragging with a real mouse not tried) | Sonnet | after R5 and R3 |
| R8 The character shop, the item shop and the weapons screen | DONE (31 December, f4f5c14d; selling by dropping on the shop not built) | Sonnet | after R5 and R4 |
| R9 Reward, run over, and the way back to the main menu | DONE: joined 31 December (tests 22 of 22 before the join; run again on the joined game as a background job). Pictures: `reports/morning/2026-12-31-demo/run_end/`. Not tried: a real gamepad | Sonnet | after R5 |
| R10 A whole run played by a script and filmed | DONE for the rules (31 December 14:25: a scripted run went from the start through 6 fights, beat the boss and reached the end screen with no script errors; it cheats with 500 gold and top-rank heroes, and met no reward stop or item shop). No new pictures: its picture job ran out of time on the slow disk. Real button clicks: row R14. Faults: row R13 | Haiku | after R1 and R2, and again after every run row that is joined. Details below |
| R11 Remove every mannequin and placeholder hero and enemy | RUNNING (`helper-11`; the review at 18:05 said safe to join; the helper is merging the main game and testing. At the join: `pipeline/board.json` keeps only Kafka from the conflict, and `~/gameboy-work/helper-11/trash/2026-12-31` is copied into the main folder's `trash/` before the helper's folder is reused) | Sonnet | after R1, R2, P1 and P2; one helper, it touches many tests. Details below |
| R15 Back-row heroes use their normal moves (only support heroes have extra ones) | READY | Sonnet | Rewritten on the owner's answer. **Owner, 31 December 19:50:** "only support can have special additional moves, backrow characters use moves from their normal kit, either basic/light/heavy/ultimate." So a hero waiting in the back row acts with its own basic, light, heavy or ultimate, and no special back-row "assist" move is built per hero (this replaces the old plan). Only support heroes may have extra moves. Every run hero, Raiden Mei, Gintoki and Sonic included, can then stand there. `CONTEXT.md` (the glossary) must change with it: the entries "Back row" (lines 21-22) and "Assist" (lines 48-49). Done when each run hero can be dropped in the back row, acts with a normal move, and a test covers it **Owner, 31 December 20:20:** build it together with follow-up attacks (row H56, the battle rules the new kits need), after the battle-rule fixes (rows BR1 to BR5) join. |
| R16 The weapon shop shows up in every run | RUNNING (`helper-10`) | Haiku | Small; `content/run/run.tres`: `reward_item_shop_chance` 1.0, `reward_every_layers` 3. Done when the run tests pass. From `docs/research/2026-12-31/run-gap-audit.md` |
| R17 The balance bot (the simple computer player) plays the level rules | READY | Sonnet | Small; `tools/balance_sim.gd`. Better turn logic in run mode, buys extra slots, `--xp=off`, prints level and team size per depth. R18 waits for it. From `docs/research/2026-12-31/run-gap-audit.md` |
| R18 Enemies grow with the run, then measure | READY, after R17 and `helper-10` | Opus | Medium; the table and targets in section 3 of the page. Done when the before and after numbers are on the morning page. From `docs/research/2026-12-31/run-gap-audit.md` |
| R19 Levels are reachable | RUNNING (`helper-10`) | Haiku | Small; `xp_to_next` and `gold_boss` in `run.tres`. From `docs/research/2026-12-31/run-gap-audit.md` |
| R20 Honest counters and messages | RUNNING (`helper-16`, together with R13) | Sonnet | Small; stop counter in `run_screen.gd:144`, "(12 nodes)" in `run_difficulty.gd:48`, the level 10 "Team full" message, team size in the weapon shop. From `docs/research/2026-12-31/run-gap-audit.md` |
| R21 Docs match the level system | READY | Haiku | Small; the list in section 4 of the page. From `docs/research/2026-12-31/run-gap-audit.md` |
| R22 The hub asks the run's rules about merging and weapon bonuses | READY, after R13 (same screens) | Sonnet | Done when `can_merge` and the weapon stat sum live only in `game/run`, with a test. Findings C2 and C3. From `docs/research/2026-12-31/rule-sweep-and-stale-docs.md` |
| E1 Bring in the enemy "Present Inebriated in Revelry" | READY | Sonnet | Small; already exported. A row in `enemy_table.json`, data, a pool row in `run.tres`, a test fight. From `docs/research/2026-12-31/enemy-roster-plan.md` |
| E2 Tough enemies can appear from depth 3 | RUNNING (approved by the owner) | Haiku | Small; `first_wave` in `content/run/run.tres`. Best together with R18. From `docs/research/2026-12-31/enemy-roster-plan.md` **Owner, 31 December 19:50:** tough enemies join two stops earlier: "sure". Now being applied on the boss-balance branch (a separate copy of the work, not joined yet). |
| E3 The importer accepts any body shape, then brings in Spider, Baryon, Juvenile Sting, Hound, Flamespawn | READY | Opus | Medium to large; `enemy_import.py`. All five are exported. Done when each shows waiting, attack, hurt and death in a fight. From `docs/research/2026-12-31/enemy-roster-plan.md` |
| E4 Enemies use status effects (burn, slow, defense down, damage over time) on moves that already exist | READY | Sonnet | Small; data in `content/moves/`. Check each effect from the enemy side with a test. From `docs/research/2026-12-31/enemy-roster-plan.md` |
| E5 Export and bring in Spectral Envoy and Wraith Warden | READY | Sonnet | Medium; newest game map. From `docs/research/2026-12-31/enemy-roster-plan.md` |
| E6 Sam as a fourth boss | READY, after E4 | Sonnet | Medium; re-export the pictures first; the kit is on the page. From `docs/research/2026-12-31/enemy-roster-plan.md` |
| E7 Fix the Cannoneer's body or rename it to Silvermane Lieutenant | RUNNING (approved by the owner) | Haiku | Small for the rename. From `docs/research/2026-12-31/enemy-roster-plan.md` **Owner, 31 December 19:50:** rename it, "sure". Details in `docs/research/2026-12-31/enemy-and-fight-readiness-table.md`. Now being applied on the boss-balance branch (a separate copy of the work, not joined yet). |
| E8 Yanqing as a fifth boss, Guardian Shadow, "Past Confined and Caged" | READY, later | Sonnet | Medium each. From `docs/research/2026-12-31/enemy-roster-plan.md` |
| E9 Swarm King boss with its Stings | READY, after E3 | Opus | Large. From `docs/research/2026-12-31/enemy-roster-plan.md` |
| RD1 Save right after a won fight | READY | Sonnet | Before the demo. One line after `finish_battle` in `_show_run_end` (`game/battle/battle.gd:3399`), never before it. First give `tests/integration/test_battle_end_screens.gd` its own save file (`SaveStore.path_override`), or it writes over the owner's saved run. Done when a test wins a fight, saves, loads, and finds the gold and the next stops. Same lost win as BH2 (leaving before it is recorded and saved): same fix area as BH2, do them together. From `docs/research/2026-12-31/run-dead-ends-and-save-audit.md` `docs/research/2026-12-31/menus-and-navigation-audit-part-2.md` found the same lost win (its row NV10). |
| RD2 Stop the free shop refresh | READY | Sonnet | `game/run/run_state.gd:379-390`, `:481`. Sold copies go back in the stock, and one free refresh per stop. Any number goes in `content/run/run.tres`. The test idea "selling does not put the copy back" in `test-gaps.md` then turns round. The owner keeps selling at full price (20:20), so a lower sell price is not the way out. From `docs/research/2026-12-31/run-dead-ends-and-save-audit.md` Warning from `docs/research/2026-12-31/run-economy-by-sums.md` (its row EC1 is this same job): paying back half doesn't work, because 0.5 gold rounds up to 1. |
| RD3 Save the map and boss with the run | READY | Opus | `game/run/run_state.gd:155-220`, `game/run/run_map.gd`. Older saves still load by rebuilding the map. Done when a test changes the map numbers between save and load and the map stays the same. From `docs/research/2026-12-31/run-dead-ends-and-save-audit.md` |
| RD4 Keep a saved run when a hero is removed or added | READY | Sonnet | `game/run/character_pool.gd:80-87`: skip unknown names, full stock for new heroes. Show a message when a save can't be loaded. Update `docs/specs/02-run.md`. From `docs/research/2026-12-31/run-dead-ends-and-save-audit.md` |
| RD5 Delete the old run only when the new one starts | READY | Sonnet | `game/main/main_menu.gd:391`. Done when a test goes back from the length screen and Continue is still there. From `docs/research/2026-12-31/run-dead-ends-and-save-audit.md` |
| RD6 Decide on retrying a losing fight | READY | Sonnet | After the demo; owner decides first: keep, one retry, or leaving counts as a loss. F9 only in developer mode, which also ends the replay from the victory screen. Its "F9 only in developer mode" part (F9 is the reload-and-restart key) is the same fix as BH5. From `docs/research/2026-12-31/run-dead-ends-and-save-audit.md` |
| RD7 The "who steps in?" answer always counts | READY | Sonnet | `game/combat/battle_sim.gd:388`. Low priority. Done when a test answers with a full waiting list. From `docs/research/2026-12-31/run-dead-ends-and-save-audit.md` |
| RD8 Refuse wrong actions in the run's rules | READY | Sonnet | `game/run/run_state.gd:134`, `:379`, `:450`, `:481`, `:681`. Low priority. One refusal and one test each. From `docs/research/2026-12-31/run-dead-ends-and-save-audit.md` |
| RD9 Check that every run hero is in all the lists | READY | Sonnet | `game/content/content_validator.gd:351` and `:380`. Compare the run's prices list, the run's hero list and `starting_roster`. Useful before joining three heroes. From `docs/research/2026-12-31/run-dead-ends-and-save-audit.md` |
| RD10 The boss picture option leaves the saved run alone | READY | Sonnet | Add `--boss` to `is_demo()` in `game/run_ui/run_session.gd:40`. From `docs/research/2026-12-31/run-dead-ends-and-save-audit.md` |
| RD11 Correct the play guide | READY | Sonnet | The page's section "The play guide against the code". Add the two warnings now, the rest as each helper's work is joined. From `docs/research/2026-12-31/run-dead-ends-and-save-audit.md` |
| EC2 Let a full bench buy the copy that merges at once into a stronger hero | READY (approved by the owner) | Sonnet | `game/run/run_state.gd:374`, with a test: 15 on the bench, two copies owned, the third can be bought. **Owner, 31 December 19:50:** "sure". From `docs/research/2026-12-31/run-economy-by-sums.md` |
| EC3 Correct the run's spec (its written design) | READY | Haiku | `docs/specs/04-hub-and-shops.md`: line 22 says every stop pays 10 gold, the game pays 10, 15, 20 or 50; line 20 says the first squad is random, the player picks it. From `docs/research/2026-12-31/run-economy-by-sums.md` |
| EC4 Selling a hero pays back less than its price | CLOSED (owner: selling keeps paying the full price) | Sonnet | No change: `sell_share` (the part of the price paid back) in `content/run/run.tres` stays 1.0. **Owner, 31 December 20:20:** "keep selling same price as cost for now". From `docs/research/2026-12-31/run-economy-by-sums.md` |
| EC5 How fast should player levels come? | FOR OWNER | Sonnet | Pick: 6 XP (experience points, which raise the level) a press of Buy XP and 4 a win. Decide before the boss-balance work joins. From `docs/research/2026-12-31/run-economy-by-sums.md` The boss-balance branch now uses 8 XP a press and 4 a win (not joined). Under the owner's standing rule of 20:20 this number is ours to tweak. |
| EC6 What should Kiana cost? | RUNNING (approved: 3 to 9 gold) | Sonnet | Pick: price 3 to 9 gold. Also decide whether she may be a free starting hero. From `docs/research/2026-12-31/run-economy-by-sums.md` **Owner, 31 December 20:20:** "sure and again I'll tweak all of this later as that requires actual test runs to see how it feels"; being applied on the boss-balance branch (a separate copy of the work, not joined yet). |
| EC7 What should a reward stop (a stop on the map without a fight) pay? | RUNNING (approved: 25 gold) | Sonnet | 25 gold instead of 15. From `docs/research/2026-12-31/run-economy-by-sums.md` **Owner, 31 December 20:20:** "sure and again I'll tweak all of this later as that requires actual test runs to see how it feels"; being applied on the boss-balance branch (a separate copy of the work, not joined yet). |
| EC8 12 or 13 heroes at player level 10? | CLOSED (owner: 12, plus 2 from the special reward shops) | Haiku | The game gives 12. From `docs/research/2026-12-31/run-economy-by-sums.md` **Owner, 31 December 20:20:** the game stays as it is; 14 at most. |
| EC9 Should merging three copies of a hero be worth more, or be a choice? | FOR OWNER | Sonnet | Today it makes one hero 1.3 times as strong, by itself. Pick: leave it until someone has played with the new prices. From `docs/research/2026-12-31/run-economy-by-sums.md` |
| EN1 Bring the three bosses closer together | FOR OWNER (weaken Flame Reaver, or strengthen the other two) | Opus | Flame Reaver has about 1.6 times the health and attack of the other two. Pick: give him his own lower run multiplier (the number that scales a boss's strength in the run). Decide after playing tonight and after the boss-balance work joins. Passed to the boss balance helper (`helper-10`). From `docs/research/2026-12-31/enemy-and-fight-readiness-table.md` |
| EN2 Let fights get more enemies on longer maps | FOR OWNER (how many) | Haiku | `enemy_step_layers` in `run.tres` (how many map layers, or rows of stops, before a fight gets one more enemy). Pick: 6. Do it inside R18 (enemies grow with the run). Done when a Long run's fights gain an enemy. From `docs/research/2026-12-31/enemy-and-fight-readiness-table.md` |
| EN3 Write real descriptions for the enemy moves | READY | Haiku | 35 files in `content/moves/` hold developer notes; write plain words from each move's numbers. Done when none of the 35 reads as a developer note. From `docs/research/2026-12-31/enemy-and-fight-readiness-table.md` |
| EN4 Fix the description of Ashen Sweep (Flame Reaver's light attack) | READY | Haiku | It says it hits the weakest hero, but it hits one hero, a random one in his first phase (stage of the boss fight). One line, `content/moves/flame_reaver_light.tres:16`. Done when the text matches what the move does. From `docs/research/2026-12-31/enemy-and-fight-readiness-table.md` |
| EN5 Give the bosses Cocolia and the Overlord new second-phase moves (a phase is a stage of the fight, entered at low health) or a charged attack (marks a hero, hits a turn later) | FOR OWNER | Opus | Changes how boss fights play. Done when each of the two fights differently from an ordinary enemy. From `docs/research/2026-12-31/enemy-and-fight-readiness-table.md` |
| EN6 Give the ten enemies that borrow sounds their own | READY | Sonnet | Real game sounds only, listed in `docs/assets/`. Done when each of the ten has its own. From `docs/research/2026-12-31/enemy-and-fight-readiness-table.md` |
| EN7 Give the Overlord an ordinary hit clip (a recorded body movement for being hit) | READY | Sonnet | Today it plays his "shield broken" one. Only if his clip library has one, otherwise leave it. Done when an ordinary hit plays it, or the row says there is none. From `docs/research/2026-12-31/enemy-and-fight-readiness-table.md` |
| EN8 Remove the unused boss Time Eater and the unreachable fight `bog_ambush`, or give them a use | FOR OWNER | Haiku | `tools/pipeline/enemy_wire.py:51` also writes to `bog_ambush`. Done when each is removed or a run can reach it. From `docs/research/2026-12-31/enemy-and-fight-readiness-table.md` |

### Heroes in bulk

Which heroes get built next follows the owner's marks in `docs/roster.md` (every hero in one list, `957838dc`; the empty "Your mark"
column takes `W` for want, `S` for yeah sure, `X` for don't want).

**Hero order from the owner's marks** (marked 31 December, `7c7f596c`). `W` heroes (wanted) come first, easiest first. `S` ("sure",
fill the roster later) only after the wanted ones. `X` never.
1. Finish the ones in the line now: Shisui, Jingliu, Josuke, Jiraiya, Mecha-Naruto, Train Heartnet. (Only Train has a mark, `W`; the
   others were left empty.)
2. Next Naruto Storm heroes: Minato (Edo Tensei), Hashirama, and Sasuke (wanted, but the pack may have no body for him). Also
   Naruto's new default look (row H59).
3. Ready-made Star Rail heroes: Silver Wolf (already exported), Bronya, Jing Yuan, Fu Xuan, Anaxa, Cyrene, Himeko's Nova form, Rin
   Tohsaka, Lancer, and Silver Wolf's second version. Their kit plans are being written now (since 21:30), into
   `docs/research/2026-12-31/hsr-kits/` or beside the earlier `star-rail-kit-specs.md`.
4. Wanted, needing some fitting: Jolyne and DIO (after Josuke proves the JoJo route), Raiden Shogun.
5. Wanted, needing stitching (moves borrowed or built by hand): Gojo, Yuji, Sukuna, Toji, La Signora.
6. Wanted, but further off: Kurama (no move clips; on hold); Endou, Gouenji, Berserker and Muramasa (nobody has opened their files);
   and the wished-for Genshin names marked `W` in the roster (they need the converter from row H10).
7. Later, marked `S`: Blade (both versions), Black Swan, Feixiao, Tsunade, Kakashi (teen), Hanabi, Obito (teen), Giorno, Joseph,
   Megumi, and the other `S` names in the roster.

Dropped (`X`): Iruka, Rin (Naruto), Tobirama, Hiruzen, Kurenai, Danzo, Konohamaru, Kushina.

Heroes already in the game: Alice, Mash, Gintoki, Sonic and Kenshiro are marked `S`, so no new polish for them before the wanted
ones. All the other heroes in the game are marked `W` (Naruto as "W/S", with the note about his look).

| Item | State | Model | Needs |
|---|---|---|---|
| H1 Star Rail heroes, 19 bodies | RUNNING (Jingliu in `helper-5`; Himeko JOINED on 31 December 20:18, `80140ad9`); the rest READY (stopped by the owner on 31 December; carry on from these folders). Acheron and Kafka: JOINED on 31 December 15:50 (`83d11ac1`); real kits, Kafka's own ultimate timeline and un-hiding JOINED 17:25 (`437fd842`), numbers are first guesses, FOR OWNER to judge by playing; their 15 test files pass (136 cases), the content check passes; the ready check says NOT READY for both (3 FAIL each: body parts turning very fast or bending too far in Acheron's heavy and ultimate and in Kafka's basic, heavy and death; nothing broken seen in stills). Still to do: kits and elements (H2), Kafka's own ultimate timeline (her damage shows before her big slash poses, and she is out of the picture for one still), the hero nearly out of the picture for one still while stepping back in Acheron's basic and heavy and Kafka's light, a picture of Raiden Mei's Acheron skin. If Acheron's kit gets four hits, use the timings at the top of `pipeline/acheron/ultimate/build.py` and run it again. `pipeline/board.json` holds their two rows only; a full rebuild would also change 17 other rows and was left alone. Second group in helper-4 (cf0e0e94, NOT joined): Himeko's model, 25 clips and shading are in; next `tools/pipeline.sh hsr himeko --from marks` with `HSR_DOWNLOADS=/mnt/f/Projects/gameboy/inbox/hsr_exports HSR_SKIP_VERIFY=1`, then kit, ready check, strips; her only weapon piece is a 10 m cannon, left out. Jingliu, Blade (`ren`) and Silver Wolf (`silwolf`) are only exported to `inbox/hsr_exports/`; run `--only export`, then `--only model`, before giving any `--answer`. Looked at: both lights and basics read well. Acheron's rebuilt ultimate: the damage shows in the first second, before her big sword swings, and she is gone from the last picture; move the hits onto the swings once her files are saved | Sonnet for the first hero, then Haiku (`model-onboarder`) | after F1; batches of four heroes a helper. Details below. Reviewed 31 Dec about 18:45: Himeko, join after small fixes (`docs/research/2026-12-31/review-himeko-before-join.md`); fixes sent to its helper. Himeko joined: her helper ran 35 tests with 0 failures and the content check (1,429 files, 0 problems) before the join. Her open gaps: the third hit time on her signature move is missing; her light attack has 4 hits but 3 hit times and her ultimate 2 hits but 1 hit time, so the game places the extra damage numbers itself; her light (Victory Rush) and heavy (Molten Detonation) swapped names but not animations (swapping `Ani_Skill02` and `Ani_PassiveSkill` in `content/skins/himeko_default.tres` may fit better); her attack is 150, not her spec's 155; no voices or sounds yet. **Owner's marks (about 21:15):** build in the order under "Hero order from the owner's marks" above this table; kit plans for the wanted ones are being written since 21:30. |
| H2 Kits and data for the H1 heroes | LOCKED (until Blade or Silver Wolf joins) | Sonnet | light place, no films; one helper per batch, as each batch is joined. Details below Acheron and Kafka are done; Himeko and Jingliu are in their folders. Owner's marks: Silver Wolf is wanted; Blade is "sure", so it waits. |
| H3 Effects, sounds and voices of the H1 heroes | READY | Sonnet | after the hero is joined; last in this line. Details below |
| H10 The Genshin export route, proved on Raiden Shogun | Run 1 joined (tools and page). READY for run 2 on Opus, after the reset: her clips are out, but body movement is stored as muscle values and must be turned into bone turns (docs/pipeline/genshin-import.md) | Sonnet | can start at once. Details below |
| H11 Genshin heroes, 30 names | READY | Sonnet for the first, then Haiku | after H10. Details below |
| H20 The Naruto Storm route, proved on one hero | FOR OWNER (joined 31 December): Naruto (The Last) plays his own Storm clips with an orange glow; flat colour, no halo, no black markings. The route works for the next Storm heroes | Sonnet | can start at once; the pack already plays in Blender. Details below |
| H21 Storm heroes in bulk | RUNNING (`helper-12`, `helper-13`) | Sonnet | after H20. Details below Kushina is skipped (owner, 31 December 19:50; row H57). At about 20:20: Shisui is built on his branch and waits for a last merge and checks (content check 1,397 files, 0 problems; 140 of 140 tests passed; the body-motion check shows 3 failures that come from the game's own clips, accepted as for Archer, Saber and Mydei). Minato, Hashirama and Iruka are prepared but not built. **Owner's marks (about 21:15):** Minato (Edo Tensei), Hashirama and Sasuke are wanted; Iruka and Rin are dropped, so do not build them. |
| H22 The JoJo route: Josuke, Jotaro's real model and costumes, Star Platinum, Jolyne, Kenshiro | READY | Sonnet | after H20 (same file format). Details below **Owner, 31 December 19:50:** the seven JoJo downloads are "done (both jotaro part 3 & 4 are together)", so this no longer waits on you. They are in `inbox/jojo_joseph`, `jojo_giorno`, `jojo_dio`, `jojo_jotaro3_animations`, `jojo_all_animations` and `jojo_eoh_intros`. A helper is listing what arrived in `docs/research/2026-12-31/jojo-downloads-inventory.md`. |
| H23 The Jujutsu Kaisen route, a trial on Gojo | DONE (route works for bodies, docs/pipeline/jjk-import.md; faces and moves are not in the mod files) | Sonnet | can start at once; a new format. Details below |
| H30 Mod-site scout: the best models, skins and animations for every hero | DONE for Madara (the owner downloaded both packs on 31 December: `inbox/zerneas_madara/` and `inbox/shedurr_madara/`; G3 opens them). The page's other links are still the owner's clicks | Haiku (a helper with web search) | can start at once; no heavy programs. Details below |
| H40 Real moves for heroes that have a body but only stock or borrowed moves | READY (stopped by the owner on 31 December, 11:51; carry on from the folders named here). Sonic: joined bee51b20 (his ultimate is weak: hits from far away, the close-up misses his face; two runs used; owner, 31 December: no third run, Sonic is low priority, move to other heroes). Raiden Mei: run 1 stopped half way by the owner's wrap-up, committed in helper-9 (50478059), NOT joined: four moves wired from Acheron's clips, nobody has seen them; next: content check, `pipeline/raiden_mei/h40/films.sh`, look (blade angle, hits, feet), ready check, tests. Kiana: run 1 stopped half way, committed in helper-7 (d7cc0e96), NOT joined: 16 clips of Kafka and Himeko fitted to her, no move chosen or wired; next: sheets of the candidates, pick, shot table, wire. A converted Star Rail body that comes out 100 times too small: `python3 -I tools/pipeline/rescale_mesh.py <glb> 100` first. Jolyne: open (needs her model built first, H22). Kenshiro: run 1 NOT joined (in helper-14, pictures in `reports/morning/2026-12-31-demo/h40/kenshiro/`); run 2 on Opus after the reset. To fix: heavy lands crouched beside the enemy and he is cut off at the bottom of the picture on the way back; ultimate shows one hit from far away, no storm of punches; joints: back twisted 74 degrees in the basic, a knee backwards in the heavy, a foot 14 cm in the floor in the light, elbows backwards up to 20 in the ultimate. The light reads well | Sonnet | after F8. Details below **Owner's marks (about 21:15):** Gintoki, Sonic and Kenshiro are marked "sure", so no new polish on them before the wanted heroes; Kiana and Raiden Mei are wanted. |
| H51 JoJo proof: Josuke and Crazy Diamond with their own animations (first step of the JoJo row, H22) | RUNNING (since 20:02) | Sonnet | No download. `tools/storm/export.py` with a JoJo plan, bone map `storm.json`. Done when he plays four of his own clips in a battle. From `docs/research/2026-12-31/asset-sources-jojo-genshin.md` Pictures will land in `F:\Projects\gameboy\reports\morning\2026-12-31-day\josuke\`. What arrived in the downloads: `docs/research/2026-12-31/jojo-downloads-inventory.md` (`b05f3488`). |
| H52 Jolyne with her own moves and Stone Free | READY, after H51 | Sonnet | After H51. Replaces the borrowed moves H22 expected. From `docs/research/2026-12-31/asset-sources-jojo-genshin.md` **Owner, 31 December 19:50:** the downloads are done. |
| H53 DIO and The World, Giorno and Gold Experience, Joseph | READY, after H51 | Sonnet | After H51, one hero per helper. From `docs/research/2026-12-31/asset-sources-jojo-genshin.md` **Owner, 31 December 19:50:** the downloads are done. Owner's marks: DIO is wanted; Giorno and Joseph are "sure", so they wait. |
| H54 Jotaro and Star Platinum: real animations | READY, after H51 | Sonnet | After H51. First check they fit our present Jotaro model's skeleton. His present moves stay until the new ones are seen. From `docs/research/2026-12-31/asset-sources-jojo-genshin.md` **Owner, 31 December 19:50:** the downloads are done. |
| H55 One Genshin name list for every hero in row H11, saying which names the game holds | READY | Haiku | No download. `tools/gi/gi_export.py map` with all names in one pattern, through `tools/heavy.sh`, about 85 minutes. The script for her body movement is H10's run 2, already in the queue. From `docs/research/2026-12-31/asset-sources-jojo-genshin.md` |
| H56 Battle rules the new kits need (a status that raises damage dealt or taken, a hero's own counter, follow-up attacks, critical-hit buffs): design page first | READY (follow-up timing decided; built after the battle-rule fixes join, together with the back-row rule, row R15) | Opus | 11 of 17 heroes need the first two. From `docs/research/2026-12-31/star-rail-kit-specs.md`. The first three build rows of the design page (C1 the damage status, C2 the critical buffs, C3 the balance bot) are REPLACED by rows C0, C1a, C1b, C2a, C2b and C3 below; its rows C4 to C15 stand. The "Finding C1" codes in rows such as F19 are a different list. **Owner, 31 December 19:50:** bonuses from two heroes add up ("ofc"), heroes may raise critical chance and critical strength ("ofc"), and a hero's own counter starts again at every fight and is kept between waves ("ofc"). On follow-up attacks you asked back: "follow-up attacks from the kit should have a trigger condition, right?" The coordinator is answering: yes; the open point is only whether it fires right away or waits in line. **Owner, 31 December 20:20:** a follow-up attack (an extra attack from a hero's kit that fires when its trigger condition happens) fires STRAIGHT AFTER the action that triggered it, not at the back of the line: "makes sense! to give more control over the turn order". No cap; a follow-up can't trigger itself. This replaces the design page's pick of once per hero per turn. The glossary line `CONTEXT.md:130` (an action that triggers another goes to the back of the queue) must change with it. Opus job. |
| C0 Record today's fights | READY | Sonnet | After the placeholder heroes are taken out. A saved fight that proves the new rules change nothing old. Replaces rows C1 to C3 of the earlier design page (see H56). From `docs/research/2026-12-31/battle-rules-build-plan-first-two.md` **Owner, 31 December 19:50:** both questions answered ("ofc"). |
| C1a Rule: deals or takes more damage | READY, after C0 | Opus | After C0. Needs the answer on whether bonuses add up. Replaces rows C1 to C3 of the earlier design page (see H56). From `docs/research/2026-12-31/battle-rules-build-plan-first-two.md` **Owner, 31 December 19:50:** bonuses add up ("ofc"). |
| C1b Screen: pictures for damage dealt and taken | READY, after C1a | Sonnet | After C1a. Shared battle code, one helper at a time. Replaces rows C1 to C3 of the earlier design page (see H56). From `docs/research/2026-12-31/battle-rules-build-plan-first-two.md` |
| C2a Rule: critical hits likelier or stronger | READY, after C1a | Opus | After C1a. Needs the answer on critical buffs; dropped if it is "neither". Replaces rows C1 to C3 of the earlier design page (see H56). From `docs/research/2026-12-31/battle-rules-build-plan-first-two.md` **Owner, 31 December 19:50:** both critical chance and critical strength may be raised ("ofc"). |
| C2b Screen: pictures for critical buffs | READY, after C1b and C2a | Sonnet | After C1b and C2a. Replaces rows C1 to C3 of the earlier design page (see H56). From `docs/research/2026-12-31/battle-rules-build-plan-first-two.md` |
| C3 Balance bot counts damage dealt and taken | READY, after C1a | Sonnet | After C1a. Can run beside C1b and C2a. Replaces rows C1 to C3 of the earlier design page (see H56). From `docs/research/2026-12-31/battle-rules-build-plan-first-two.md` |
| H57 Kushina cannot be imported: the Storm pack has her combo clips but no body model | CLOSED (owner skipped) | none | From `docs/research/2026-12-31/storm-kit-specs.md` **Owner, 31 December 19:50:** "skip her, she's not a big/fan-favorite anyways". |
| H58 Small follow-ups from the hero list `docs/roster.md` | READY, low priority | Sonnet | Small. Older docs say Kurama and Naruto are hidden: check that the list and the game agree. `pipeline/board.json` still lists Mydei's clips for Madara and Mash, though both have their own basic attack. `inbox/sente_mais` was left off the list because nobody knows whether it is a hero |
| H59 Naruto's default look: end of Shippuden, final fight with Sasuke, both arms | READY, with the Storm heroes (H21) | Sonnet | Owner, on Naruto's row in `docs/roster.md`: "I don't really like his "The Last" look but I really love his shippuden EOS look which is basically him at the beginning of his final fight with Sasuke before losing the arm". (EOS is "end of series", Shippuden the second half of the Naruto story.) Find that look in the Naruto Storm files and make it his default; "The Last" stays as a skin (another look you can pick) |
| SV1 Icons for Acheron and Kafka | READY | Haiku | Download from StarRailRes (a public collection of Star Rail pictures), check the picture is the right hero. From `docs/research/2026-12-31/sounds-voices-effects-plan.md` |
| SV2 Attach Sonic's existing voice lines and sounds | READY | Sonnet | Nothing first; you listen afterwards. From `docs/research/2026-12-31/sounds-voices-effects-plan.md` |
| SV3 Make the sound pull tool read the Japanese voice pack, and write the steps into the voice skill | READY | Sonnet | The local Star Rail install. From `docs/research/2026-12-31/sounds-voices-effects-plan.md` |
| SV4 Kafka: voice and move sounds | READY, after SV3 (for the voice) | Sonnet | Your ears. From `docs/research/2026-12-31/sounds-voices-effects-plan.md` |
| SV5 Acheron: voice and move sounds | READY, after SV3 (for the voice) | Sonnet | Your ears. From `docs/research/2026-12-31/sounds-voices-effects-plan.md` |
| SV6 Splash pictures for Acheron and Kafka | READY | Sonnet | The pictures downloaded. From `docs/research/2026-12-31/sounds-voices-effects-plan.md` |
| SV7 Move sounds for Gilgamesh and Phainon | READY | Sonnet | Your ears. From `docs/research/2026-12-31/sounds-voices-effects-plan.md` |
| SV8 Stand-in lightning effects for Acheron and Kafka | READY | Sonnet | You accept a stand-in. From `docs/research/2026-12-31/sounds-voices-effects-plan.md` |
| SV9 Himeko and Jingliu: icon, voice, sounds | READY for Himeko (joined 20:18); LOCKED for Jingliu (until she is joined) | Sonnet | The hero joined. From `docs/research/2026-12-31/sounds-voices-effects-plan.md` |
| SV10 Splash pictures for Jotaro and Kiana | FOR OWNER (your pick of Jotaro's picture) | Haiku | From `docs/research/2026-12-31/sounds-voices-effects-plan.md` |
| SV11 Copy Star Rail's real effects for Acheron's ultimate | READY, later | Opus | The export step run for Acheron. From `docs/research/2026-12-31/sounds-voices-effects-plan.md` |
| FV3 Try one voice name and one attack-sound name for Acheron, Kafka, Himeko, Jingliu, Blade and Silver Wolf with the sound pull tool | READY | Sonnet | Done when a table says for each hero and name whether it was found. The voice and sound rows SV4 and SV5 are safer after it. From `docs/research/2026-12-31/hero-faces-voices-sounds-inventory.md` |
| FV8 Blade and Silver Wolf: face picture, voice, sounds and hit effect style (which spark or slash is drawn where a hit lands) | LOCKED (until they are imported) | Sonnet | Done when a screenshot shows their faces and you have listened. From `docs/research/2026-12-31/hero-faces-voices-sounds-inventory.md` |
| HR1 Connect voice lines that are recorded but unused | READY | Sonnet | Raiden Mei and Kiana: compare the hero's sound list with the skin files and connect what is left. You listen afterwards. From `docs/research/2026-12-31/hero-readiness-table.md` |
| HR2 Spoken lines on Jotaro's and Shirou's normal moves | READY | Sonnet | Jotaro: basic, light, heavy. Shirou: basic, light. Use lines already cut; if none fits, say so. From `docs/research/2026-12-31/hero-readiness-table.md` |
| HR3 Own move sounds for Gintoki, Raiden Mei and Kiana | READY | Sonnet | Sounds from the real games only, none made by a script. You listen afterwards. From `docs/research/2026-12-31/hero-readiness-table.md` |
| HR4 Kenshiro's voice | READY | Sonnet | Japanese recordings are already picked (see `docs/assets/kenshiro.md`) but not in the game. Nobody has listened to them yet. From `docs/research/2026-12-31/hero-readiness-table.md` |
| HR5 Camera directions for moves on the standard view | READY | Sonnet | Saber basic; Phainon basic and light; Gilgamesh, Acheron and Kafka basic, light and heavy. Reuse existing camera directions; check with small films. From `docs/research/2026-12-31/hero-readiness-table.md` |
| HR6 Pictures on the move buttons | READY | Haiku | Start with the Star Rail heroes: Phainon, Gilgamesh, Acheron, Kafka. Check what the button shows without one first. From `docs/research/2026-12-31/hero-readiness-table.md` |
| PW1 Tone down Welt's heavy | CLOSED (owner: leave it) | Sonnet | `content/moves/welt_heavy.tres` multiplier 2.0 to 1.0. He is one of the four polished heroes, so try it in play. From `docs/research/2026-12-31/hero-power-table.md` **Owner, 31 December 19:50:** "if it looks good I'd say leave it, I want to cover much more ground and making the animation polished on the way so if it looks good I'll care about balance later". |
| PW2 Make Kiana's heavy worth a skill point | READY | Sonnet | `content/moves/kiana_heavy.tres` multiplier 0.8 to 1.1. From `docs/research/2026-12-31/hero-power-table.md` |
| PW3 Fix Kiana's attack in her hero file | READY | Sonnet | `content/characters/kiana.tres` attack 1100 to 300; run the tests. Row A65 (on hold) would set the same number to 150. From `docs/research/2026-12-31/hero-power-table.md` |
| PW4 Make Kafka's ultimate her best single hit | READY | Sonnet | `content/moves/kafka_ultimate.tres` multiplier 1.7 to 2.2. From `docs/research/2026-12-31/hero-power-table.md` |
| PW5 Give Saber's light three hits | ON HOLD (until Saber's kit is worked on) | Sonnet | `content/moves/saber_light.tres` hits 1 to 3; check the animation's hit moments. Same fix as TX5. From `docs/research/2026-12-31/hero-power-table.md` **Owner, 31 December 19:50:** "both can be changed later when working on characters' kits so whatever". |
| PW6 Mydei takes too much damage | RUNNING (approved by the owner) | Sonnet | `content/run/run.tres` Mydei health 1000 to 1400, or leave him fragile and hard-hitting. From `docs/research/2026-12-31/hero-power-table.md` **Owner, 31 December 19:50:** Mydei's health from 1000 to 1400: "sure". Now being applied on the boss-balance branch (a separate copy of the work, not joined yet). |
| PW7 Mash never draws enemy attacks to herself | ON HOLD (until her kit is worked on) | Sonnet | **Owner, 31 December 19:50:** "both can be changed later when working on characters' kits so whatever" (said of this and of Saber's one-hit light, row PW5) |

### Golden four polish

| Item | State | Model | Needs |
|---|---|---|---|
| G2 Welt and Archer: which moves use a look-alike where the game's own clip or camera exists | DONE (31 December: two finds became G5 and G6, one went into G1) | Sonnet | after F1; a list, no building. Details below |
| G1 Archer's heavy: the close-up from Star Rail's own clip and camera | FOR OWNER (joined 31 December 17:33, `103e19ab`: the close-up plays Star Rail's own clip. Still wrong: the beam has a hard square back edge and starts a little in front of the bow for about 3 pictures; in the face shot his skin is paler and his face a little smaller than in Star Rail) | Opus | after F1 and F6. Details below |
| G5 Archer's light: throw the two swords with Star Rail's own follow-up clip and camera | DONE (joined 31 December about 21:00, `f2180437`, pushed) | Opus | after the reset; after G1. Details below. Reviewed 31 Dec about 18:45: too early to say, do not join yet (`docs/research/2026-12-31/review-madara-light-and-archer-light.md`); fixes sent to its helper. Joined: a two-sword throw, his face close up, two spinning blue swords on a night sky, hits at 1.37 s and 1.55 s, back on the arena at about 2.0 s. 6 test files, 38 tests, 0 failures; content check 1,412 files, 0 problems. No film made, so speed and feel are unjudged; the main folder needs one import first. Faults and traps under "G5, after the join" below. Pictures: `reports/morning/2026-12-31-day/archer/light_v1.png`. |
| G7 Archer's heavy becomes one big hit | READY (G5 is joined) | Sonnet | **Owner, 31 December 19:50:** "sure". Done when the heavy lands one hit with the same total damage, its text says so and its tests pass |
| G8 Archer's light and heavy button pictures look swapped | READY | Sonnet | Owner approved. The button picture is the small drawing on each attack button. Done when each button shows the picture that fits its attack and a still of the battle screen shows it |
| G6 Welt's and Archer's waiting pose changes with the attack you pick, as in Star Rail | FOR OWNER: joined. Pictures in `reports/morning/2026-12-31-demo/ready_poses/`. Left over: an enemy hit that lands after the hero's turn starts replaces the waiting pose; Archer's step into the pose bends his head 62 degrees for a moment | Sonnet | shared battle code: one helper at a time. Details below |
| G4 Alice: her arms against her wide dress, and the braids left over from MO7 | DONE (joined b4834f26; not yet watched in a real battle) | Sonnet | after F4. Details below |
| G3 Madara's light: his head and body, from his real animation if one is found, else with F7 | FOR OWNER (body joined 31 December 16:15, `0237a1e4`; the light attack's camera and breath check from `helper-15` joined 18:49, `055ce54e`; play one light attack and judge) | Opus | after the reset; after H30's first list and F7. Details below. Also from GW5: watch Alice's fixed arms in a real battle. |
| MC1 Pictures of the pack's unseen clips (fan swings, the Gaeshi fan counter, intro, menu idle, hand movements, the Tengai meteor cast) and of its three Susanoo models beside ours, with arm and blade count | READY | Sonnet | Blender; `_scripts/sheet_stills.py`. MC3, MC4, MC6 and MC7 wait for it. From `docs/research/2026-12-31/madara-pack-clips-plan.md` |
| MC2 Unpack the pack's two sound files, list each sound with its length, put the files where the owner can listen | READY | Sonnet | A free converter (`vgmstream`); no game change. From `docs/research/2026-12-31/madara-pack-clips-plan.md` |
| MC3 Real half-body Susanoo: swap our giant's model in the heavy, keep the 1, 1, 2 hit timing | READY, low priority, after MC1 (the owner answered at about 21:15) | Opus | Replaces a lot of finished work. From `docs/research/2026-12-31/madara-pack-clips-plan.md` Also from GW7: lighter dust. **Owner:** "sure, just pick the option that looks best without much effort of trouble since he already looks good now (80% polished I'd say)". So compare the two Susanoos (the giant ghostly warrior around him) in stills and keep whichever looks better for little work. No question to the owner any more. |
| MC4 Entrance from the pack's `IntroFall`, `IntroLand`, `IntroPose` | READY, after MC1 | Sonnet | From `docs/research/2026-12-31/madara-pack-clips-plan.md` |
| MC5 Hit, heavy hit and defeat: try the ready Star Rail clips already in his file, keep the better | READY | Sonnet | A film of both. From `docs/research/2026-12-31/madara-pack-clips-plan.md` |
| MC6 Assist plays `GaeshiRaise` and `GaeshiSwing` | READY, after MC1 | Sonnet | A small gust effect. From `docs/research/2026-12-31/madara-pack-clips-plan.md` |
| MC7 Basic: Naruto Storm's fan swing in place of the borrowed sword swing | READY, after MC1 | Opus | From `docs/research/2026-12-31/madara-pack-clips-plan.md` |
| MC8 Light: wide crouch from `FireDragon`, less stillness, hem off the floor | READY, after the fire check is read | Sonnet | Stills in the real battle. From `docs/research/2026-12-31/madara-pack-clips-plan.md` |
| MC9 Real effect sounds and a real death line from the pack's sound files | READY, after MC2 | Sonnet | You listen; rows in `docs/assets/madara.md`. From `docs/research/2026-12-31/madara-pack-clips-plan.md` |
| MC10 His signature attack stops using the old hand-made fire breath (use `FireDragon`) | READY | Sonnet | From `docs/research/2026-12-31/madara-pack-clips-plan.md` |
| MC11 Madara's own hand movements in the heavy (`HalfReach`, `ArmSwing`) | READY, after MC1 and MC3 | Opus | From `docs/research/2026-12-31/madara-pack-clips-plan.md` |
| MC12 Idle: Naruto Storm's stance with our fan arm, only if the pictures beat today's | READY, after MC1; if chosen, do it before other rebuilds | Opus | His other clips are rebuilt afterwards. From `docs/research/2026-12-31/madara-pack-clips-plan.md` |
| MC13 Meteor and fire pictures from the pack compared with ours | READY | Sonnet | Stills only, change nothing without a clear win. From `docs/research/2026-12-31/madara-pack-clips-plan.md` |
| MC14 Madara's signature move "Limbo: Border Jail" (the extra move a hero gets in a run while holding their own signature weapon) plays a ready Limbo animation | READY | Sonnet | Hero id `madara`. **Owner, 31 December 20:20:** on the new name: "sure, especially if we have ready animations for it then I accept". The rename itself is being applied on the boss-balance branch. Look in his two downloaded packs (`inbox/zerneas_madara/`, `inbox/shedurr_madara/`; never run the `.dll` files in them) for a ready Limbo animation and use it for this move. Done when the move plays that clip in a battle still (one frozen picture). |
| GW1 Madara's ultimate, third round: cracks, seen hits, freeze on impact, longer dust, hair and coat lift | CLOSED (owner: good enough for now) | Opus | Waits for: your word (two runs are used). From `docs/research/2026-12-31/golden-four-wishes-audit.md` **Owner, 31 December 19:50:** "I say they're good enough for now". |
| GW2 Welt's ultimate, third round: upright cane, coat flies, head stays in, smeared magenta blast | CLOSED (owner: good enough for now) | Opus | Waits for: your word. From `docs/research/2026-12-31/golden-four-wishes-audit.md` **Owner, 31 December 19:50:** "I say they're good enough for now". |
| GW3 Archer's light throws the two swords with Star Rail's clip and camera | CLOSED (same work as G5) | Opus | Waits for: `helper-6` to finish and be joined. Same ground as G5. This is the work already running as G5 in `helper-6`; close both together. From `docs/research/2026-12-31/golden-four-wishes-audit.md` |
| GW4 Madara's basic and entrance use the pack's real animations | CLOSED (covered by MC1, MC4 and MC7) | Opus for the basic, Sonnet for the entrance | Waits for: pictures of the pack's clips. Same ground as MC1, MC4, MC7. From `docs/research/2026-12-31/golden-four-wishes-audit.md` |
| GW5 Watch Madara's light and Alice's fixed arms in a real battle, fix the fire, stillness and hem | CLOSED (merged into G3, which now has the Alice check) | Sonnet | Waits for: nothing. Same ground as G3 second step, MC8. From `docs/research/2026-12-31/golden-four-wishes-audit.md` |
| GW6 Archer's heavy: clean beam end at the bow, face like Star Rail's, decide one hit or three | FOR OWNER | Opus | Waits for: your film verdict and your answer on hits. From `docs/research/2026-12-31/golden-four-wishes-audit.md` **Owner, 31 December 19:50:** the heavy becomes one big hit ("sure"; row G7). Your film verdict on the beam and face is still wanted. |
| GW7 Madara's heavy: try the real half-body Susanoo, lighter dust, enemy visible at each hit | CLOSED (merged into MC3, which keeps "lighter dust") | Opus | Waits for: your side-by-side picture. Same ground as MC3. From `docs/research/2026-12-31/golden-four-wishes-audit.md` |
| GW8 Own sounds for Alice and Madara: replace borrowed and shared hit sounds | READY | Sonnet | Waits for: Madara's pack sounds unpacked; your ears. Same ground as MC2, MC9 (Alice: none). From `docs/research/2026-12-31/golden-four-wishes-audit.md` |
| GW9 Own assist and support movements for Madara and Alice | READY | Sonnet | Waits for: pictures of the pack's clips (Madara). Same ground as MC6 (Alice: none). From `docs/research/2026-12-31/golden-four-wishes-audit.md` |
| GW10 Body faults: Welt's coat and hand, Madara's fan and hair locks, Alice behind the result panel | READY | Sonnet | Waits for: nothing. From `docs/research/2026-12-31/golden-four-wishes-audit.md` |
| GW11 Missing voice lines: Madara (weakness break, healed, revived), Alice (revived), with subtitles | READY | Sonnet | Waits for: nothing. From `docs/research/2026-12-31/golden-four-wishes-audit.md` |
| GW12 Films of Welt's and Archer's basics, lights and heavies and Madara's basic: check faces and weapon trails, add what is missing | READY | Sonnet | Waits for: GW3. From `docs/research/2026-12-31/golden-four-wishes-audit.md` |
| TX1 Team screen shows the real health and attack | CLOSED (merged into R13, already built in `helper-16`) | Sonnet | `game/run_ui/hub_hero_panel.gd:63` reads the hero file. Show the numbers `make_combatant` in `game/run/run_state.gd` uses (run row times rank bonus). This is a code change. Done when a test shows panel numbers equal battle numbers at rank 1 and rank 2. Check first: the run-faults work in `helper-16` (row R13) already adds `ranked_stats()` and uses it in this panel, so this may be done when that joins From `docs/research/2026-12-31/move-texts-against-data.md` |
| TX2 Cut "Placeholder numbers." from 15 signature texts and rename Madara's signature | READY (covered by TX7, do not start separately) | Sonnet | Text only, so safe for owner-designed heroes. Add the slow to Welt's signature text From `docs/research/2026-12-31/move-texts-against-data.md` The TX7 helper (`check` folder, since 18:55) covers this row's text part. Madara's signature name waits for the owner's pick. **Owner, 31 December 19:50:** Madara's signature move name is still open: you asked what a signature move is, and the coordinator is explaining. The name is picked (20:20): "Limbo: Border Jail". |
| TX3 Real texts for Kiana, Phainon and Gilgamesh | READY (covered by TX7, do not start separately) | Sonnet | Text and names only. Write what the data does today; change no numbers From `docs/research/2026-12-31/move-texts-against-data.md` The TX7 helper (`check` folder, since 18:55) covers this row's text part. |
| TX4 Fix the Shirou, Kenshiro, Welt light, Madara and Saber sentences | READY (covered by TX7, do not start separately) | Sonnet | Text only. `shirou.tres:24`, `kenshiro.tres:22`, `welt_light.tres:21`, `madara.tres:22`, `saber_ultimate.tres:20` From `docs/research/2026-12-31/move-texts-against-data.md` The TX7 helper (`check` folder, since 18:55) covers this row's text part. |
| TX5 Make Saber's light attack hit several times | ON HOLD (until Saber's kit is worked on) | Sonnet | Same total damage split over 2 or 3 hits, new text. Check the animation has that many swings From `docs/research/2026-12-31/move-texts-against-data.md` **Owner, 31 December 19:50:** "both can be changed later when working on characters' kits so whatever". |
| TX6 Should heavy attacks be one hit everywhere? | CLOSED (owner: not a rule) | Sonnet | Archer, Mydei, Gilgamesh, Acheron, Kafka, Kiana, Gintoki, and Madara (your design). No change until you say From `docs/research/2026-12-31/move-texts-against-data.md` **Owner, 31 December 19:50:** "not really... it's a best practice not a rule (like Madara heavy for example)". No change to other heroes. Archer's alone changes (row G7). |
| TX7 apply the prepared text fixes | RUNNING (`check` folder, since 18:55) | Sonnet | Text only. Apply the 25 general and 8 owner-hero rows now, Kiana's 11 after `work/helper-11` joins. Leave Madara's signature name until the owner picks. Replaces the text parts of TX2 to TX4. From `docs/research/2026-12-31/move-text-fixes-ready-to-apply.md` Name picked at 20:20: "Limbo: Border Jail", being applied on the boss-balance branch. |
| TX8 Move texts must not state a limit the game doesn't have (Welt's two slows, Kafka's Shock, Acheron's Crimson Knot) | READY, after TX7 | Sonnet | Text only. **Owner, 31 December 19:50:** no caps (row BR6). Done when no move text states a stacking limit that the game does not apply |

### Game polish

| Item | State | Model | Needs |
|---|---|---|---|
| P1 Kiana's placeholder sword and pistols replaced by real ones | RUNNING (`helper-11`; greatsword joined 31 Dec; the owner downloaded the pistol on 31 December: `inbox/kiana/weapons/tranquil_arias__rhapsody.glb`, 80 MB, shrink it first) | Sonnet | takes a models place; R11 waits for it. Real models from her game, free sources; `assets/props/placeholder_sword.tscn`, `placeholder_pistol.tscn` |
| P2 A hero without a body is hidden from the menus instead of shown as a mannequin | DONE | Sonnet | R11 waits for it. `content/ui/team_select.tres:5,10`; Kurama until M15 is joined. Done when a test shows such a hero is not offered anywhere |
| P3 Easier navigation: the run in two presses from the main menu, one press back from any screen, the battle display out of the way | DONE (joined 31 December: two presses into a run, Back on every screen) | Sonnet | after U4 and U6 are joined. Done when `test_focus_walk` walks main menu, run, battle and back without losing focus, and stills show it |
| P12 No "PLACEHOLDER" text on anything the player can read | CLOSED (same work as TX3) | Haiku | Done when Kiana's move texts say what the moves do; text only, no kit design. Finding C4. From `docs/research/2026-12-31/rule-sweep-and-stale-docs.md` |
| UX1 Battle boxes stop covering each other | READY | Sonnet | Nothing first; small. From `docs/research/2026-12-31/menu-and-display-audit.md` |
| UX2 The hub (the run's team screen) has one main thing: next stops big, "Team full" off the heroes, sell in the hero panel | READY, after R13 | Opus | Medium. From `docs/research/2026-12-31/menu-and-display-audit.md` |
| UX3 The hub's board looks like a place: glass tiles, bigger heroes, names under feet | READY, after UX2 | Sonnet | Medium; same screen. From `docs/research/2026-12-31/menu-and-display-audit.md` |
| UX4 One look for selection, main button, Back and Close | READY, after R13 | Sonnet | Medium; do before UX9. From `docs/research/2026-12-31/menu-and-display-audit.md` |
| UX5 Battle bottom strip and turn order readable | READY, after UX1 | Sonnet | Medium. From `docs/research/2026-12-31/menu-and-display-audit.md` |
| UX6 Every small hero picture framed the same way | READY, after R13's two face faults | Sonnet | Medium. From `docs/research/2026-12-31/menu-and-display-audit.md` |
| UX7 Weapon cards show the real weapon | READY, after R13 | Sonnet | Large; takes pictures, so a heavy job. From `docs/research/2026-12-31/menu-and-display-audit.md` |
| UX8 Hero select calmed; the run's squad pick matches it | READY, after UX4 | Sonnet | Medium. From `docs/research/2026-12-31/menu-and-display-audit.md` |
| UX9 Shop cards that sell the hero | READY, after UX4 | Sonnet | Medium. From `docs/research/2026-12-31/menu-and-display-audit.md` |
| UX10 The end-of-run screen feels like an ending | READY, after UX6 | Sonnet | Medium. From `docs/research/2026-12-31/menu-and-display-audit.md` |
| NV1 Reward stop (the screen after a won fight): focus starts on the weapon shop, and Continue asks before losing an unvisited shop | RUNNING (`helper-17`) | Sonnet | Small. Focus is which button the keyboard or gamepad is on; today it starts on Continue, so one extra confirm press throws the shop away. Done when a test shows two confirm presses do not lose the shop. From `docs/research/2026-12-31/menus-and-navigation-audit.md` |
| NV2 Hub (the run's team screen): Escape or gamepad B asks before save and quit | READY (approved: ask first) | Sonnet | Small. Today it saves and jumps to the main menu at once; nothing is lost. Done when the question shows and the "Save and quit" button still works. From `docs/research/2026-12-31/menus-and-navigation-audit.md` **Owner, 31 December 20:20:** approved, "sure and again I'll tweak all of this later as that requires actual test runs to see how it feels". |
| NV3 Ask before selling a weapon | RUNNING (`helper-17`) | Sonnet | Small. Today one press sells it with no way back. Done when one press never sells. From `docs/research/2026-12-31/menus-and-navigation-audit.md` |
| NV4 An Options button on the hub (the run's team screen) | RUNNING (`helper-17`) | Sonnet | Small. Opens the same settings window as the main menu. Done when volume can be changed mid-run and keys reach the button. From `docs/research/2026-12-31/menus-and-navigation-audit.md` |
| NV5 Show the "Merged!" message (three copies of a hero become a stronger one) where the shop window does not cover it | READY, after R13 | Sonnet | Small. Today it is drawn on the hub behind the shop. Done when a picture after buying a third copy shows it. From `docs/research/2026-12-31/menus-and-navigation-audit.md` |
| NV6 A reason beside every switched-off button (Buy XP, Extra team slot, Unequip, weapon shop Refresh) | READY, after R13 | Sonnet | Small. Done when each of the four buttons says why. From `docs/research/2026-12-31/menus-and-navigation-audit.md` |
| NV7 Save volume, full screen and window size as they change | RUNNING (`helper-17`) | Sonnet | Small. Today they are saved only when Options is closed, so closing the game window loses them. Done when a test changes the volume, never closes Options, and it is saved. From `docs/research/2026-12-31/menus-and-navigation-audit.md` |
| NV8 Remember the last run length (Short, Normal or Long) | RUNNING (`helper-17`) | Sonnet | Small. Today "Start now" says Short again after a restart. Done when after a reload "Start now" names the last length. From `docs/research/2026-12-31/menus-and-navigation-audit.md` |
| NV9 Replace developer words on screen, and give Kiana's moves plain names | RUNNING (`helper-17`) | Sonnet | Small. Done when these screens show no "(placeholder)", "pool" (the hidden stock of hero copies) or "node" (a stop on the map). From `docs/research/2026-12-31/menus-and-navigation-audit.md` |
| NV11 Pause menu "Restart" asks first, with "No" highlighted | READY | Sonnet | Small. Done when one press never restarts a fight. From `docs/research/2026-12-31/menus-and-navigation-audit-part-2.md` |
| NV12 Say why when a saved run cannot be loaded | READY | Sonnet | Small. Done when a test with a broken save shows the message. The message is also part of row RD4: do them together. From `docs/research/2026-12-31/menus-and-navigation-audit-part-2.md` |
| NV13 Say "Stop", not "Node", on the hub (the run's team screen), the other run screens and in battle | READY, after NV9 | Sonnet | Small. Done when no text the player reads on those screens says "Node". From `docs/research/2026-12-31/menus-and-navigation-audit-part-2.md` |
| NV14 Collection (the hero viewer): headings before and after a hero's transformation | READY | Sonnet | Small. Done when Shirou's page shows both headings. From `docs/research/2026-12-31/menus-and-navigation-audit-part-2.md` |
| NV15 Collection: show long move names in full | READY | Sonnet | Small. Done when a screenshot shows the longest name whole. From `docs/research/2026-12-31/menus-and-navigation-audit-part-2.md` |
| NV16 Options: say why window size is greyed out | READY | Sonnet | Small. Done when with full screen on the help line gives the reason. From `docs/research/2026-12-31/menus-and-navigation-audit-part-2.md` |

For UX1 to UX10: the details are on the page, under the fix with the same number. UX2, UX3, UX4, UX8, UX9 and UX10 touch the run's
screens, so they start after the five run faults (joined) and R13 are joined, one helper at a time. Each is done when new stills show
the change and the screen's tests pass.

### Details for the 31 December rows

**All rows.** CHECK FIRST what exists and report it before building. A hero or a move gets two runs at most; then it goes to the
owner as it is and the batch moves on. Pictures and films for the owner go into `reports/morning/<date>/` with full
`F:\Projects\gameboy\...` paths.

**F1.** `tools/pipeline/hsr.py`, in `clip_list` (about line 175), throws away every `*_Camera.anim` and never lists the story clips
(`Adv_Ani_*`). That is how Archer ended up with 21 clips, no cameras, and a look-alike in his heavy. Change: every battle clip is
imported as today; every camera file is baked with `tools/anim/hsr_camera_bake.py` into a camera move a move's timeline can play; and
the import writes `pipeline/<id>/clips_all.md`, one line per exported file (battle clip, story clip, camera) saying whether the game
uses it. Run it again for Archer and Welt without changing any clip they already play. Done when: Archer's list names
`Ani_Skill02_C01`, `Ani_Skill02_C01toC02`, `Ani_Skill02_C01andC02_Camera`, `Ani_Skill02_C02_Camera` and `Ani_Skill03_Camera`; a test
covers the list; the `hsr-character-import` skill says so.

**F2.** Skills: `describe-move`, `animate-moves`, `animate-ultimate`, `hsr-character-import`, `character-pipeline`, and
`docs/helper-brief.md`. Write in: (1) before a move is built, list the hero's animation files (F1's list, the packs in `inbox/`, F8's
index, H30's list); (2) a pose is typed by hand only where no clip has it; (3) a reference picture shows the hero's own body from a
matching angle, and every comparison sheet has a body row (head, elbows, feet) at matching moments: Jotaro's sheet showed his stand
and Madara's had no row for his head; (4) hit effects come off the enemy where it was hit (`docs/plans/gintoki-moves.md:58`); (5) a
skin is a colour swap on the same skeleton, and the add-skin step refuses another skeleton; (6) a `.dae` model is converted to `.glb`
first (`docs/pipeline/face-expressions.md:65`). Each with its reason in one line. Done when each rule stands in the skill a helper
really opens.

**F3.** The limits exist (`tools/anim/move_limits.json`, the table in `.claude/skills/animate-moves/references/posing.md`: elbow bends
one way up to 145 degrees, neck twists 75, and so on) but `tools/anim/lint_recipe.py` reads only hand-typed pose files. The 20
hand-written build scripts (`pipeline/*/make_*.gd`, `pipeline/*/*/build.py`) and every borrowed or joined clip skip it. New check:
play any finished clip on the hero's model, measure elbows, knees, neck, back, wrists and shoulders against the same limits, and name
clip, time and joint. Put it into `tools/anim/ready_check.py` and the last step of the move tools. A clip that comes unchanged from a
game's own files only warns. Done when: a clip broken on purpose fails; the list of today's faults per hero is in
`docs/research/results/35-joint-limits-today.md`.

**F4.** The owner's example: a character's arms going into her wide dress. Use the shapes each hero already has to keep hair out of
the body (`content/presentation/<hero>_cloth.tres`, Godot's `SpringBoneCollision3D`), add simple shapes for trunk, hips and skirt at
import (a wide dress gets a wide shape), and test every frame: is a hand, a forearm or a held weapon inside one? A check that names
the frames; no automatic fix yet. Done when a clip broken on purpose fails and the golden four's faults are listed with one still each.

**F5.** `tools/anim/move.sh <id> build` and `tools/ult/ult.sh <id> watch` still film on the processor (5.7 to 7.5 GB a film at full
size; they run at 640x360 with `ALLOW_SOFTWARE_FILM=1` set in `tools/anim/watch_move.py` and `tools/ult/watch_ult.py`). The queue
sorts them as processor jobs, and `ult.sh watch` writes Linux file paths into a list the Windows Godot reads. Done when both film on
the graphics card at the small size, the override is gone from the two programs, and `~/.cache/gameboy-heavy-peaks.tsv` shows it.
**31 December, 13:53:** written in `helper-15` (commit `297cdd28`: new `tools/capture_watch.sh`, the override gone from both programs, 6
tests pass) but no real film was made with it. Before it joins, run in `helper-15`, one after the other:
`tools/heavy.sh tools/ult/ult.sh alice watch` and
`tools/heavy.sh tools/anim/move.sh alice build pipeline/alice/forms/Alice_Basic_TinySpark.form.md --from watch`
(about 40 minutes for the first one in a new folder). Both must give a film. Known and not this row's fault: 1 of 70 tests in
`tools/ult/_test/test_ult.py` fails (`test_after_a_charge_comes_silence_and_then_force_in_steps` looks for a line in a card another
helper changed). What the helper measured about last night's 16 cut-off films: the first film of a new work folder copied 3.2 GB
inside the one film place (fixed, `25439dd2`); films crawl when Linux jobs run beside them, so `HEAVY_MAX=360` cut films that were
only slow; 7 films stopped at exactly 600 seconds, cause unknown. Open for the owner: the film's Godot starts at below-normal
priority (`tools/capture/hidden_desktop.ps1`), the likely reason films crawl.

**F6.** For a move built from a game's own clip: print, at matching times, the angles of elbows, knees and head and the places of
hands and feet in our move and in the source clip, with the biggest differences first. Start from `pipeline/archer/heavy/measure.gd`
(it prints hips, chest, hands and feet, never elbows) and make it a shared tool under `tools/anim/`. Done when it shows that Archer's
close-up differs from `Ani_Skill02_C01`.

**F7.** Today a clip made from key poses blends every joint from pose to pose at the same time, in a straight line, at even speed:
that is the robot look (Madara's head: 24 hand-typed values in 5.2 s; Star Rail stores 60 a second). In `tools/anim/move_clip.gd` and
`pose_lib.gd`: hands and feet travel on curves, worked out from where the hand should be and not from blended joint angles; movement
starts and ends slowly; the body moves in order (hips, chest, shoulder, elbow, wrist, the head a few frames late); a fast change goes
a little past its end and settles. A key pose may carry one word for how the change feels (snap, drift, heavy). The numbers are data.
An existing move changes only when it asks for it. Prove it on Madara's light (his head) and Jotaro's basic with plain films before
and after. Done when Gemini's flow score rises on both and every other move's film is unchanged.

**F8.** One index of every clip in the game and in the packs: `pipeline/clip_index.json` and a page with a small contact sheet per
clip, `reports/clip_index/index.html`. Per clip: hero, name, length, the kind guessed from its name (punch, kick, sword, cast, bow,
run, hurt), the skeleton it is made for. `tools/anim/find_clip.sh "hook punch"` lists matches. Stills only, small, through the queue.
Done when the page opens from Windows and five tried searches answer.

**F9.** `content/presentation/camera_rig.tres` was changed in 27 commits in a week and `content/audio/audio.tres` in 31, because every
hero adds lines to them. Let a hero's camera moves and sounds live in the hero's own file, read in beside the shared one. Done when a
new hero adds no line to either shared file, with a test.

**The run: what the design is.** The owner's design is `docs/specs/04-hub-and-shops.md` (the newest of the four; it wins) with
`docs/specs/05-weapons.md`, `docs/specs/02-run.md` (its first note says which of its parts are out of date) and the kept parts of
`docs/specs/03-meta.md`. The build notes are `docs/handoffs/2026-12-12-run-build.md`, `-hub-weapons-animation.md` and
`-collection-itemshop-assign.md`; the words are in `CONTEXT.md` lines 145 to 179. In short: between fights the player stands in a hub
with the node map on top, the team on its board in the middle (4 front, 4 back, 1 support) and a bench of 10 below; a character shop
with 5 offers is always open; three copies of a hero merge into the next rank, up to rank 4; a hero is 1-star or 3-star, which sets
price and strength; nodes are easy fight, hard fight, reward and boss; there is no shop node and no heal item (full heal after every
fight); every won fight drops a weapon; some reward nodes hold an item shop. Upgrading a unit means merging, nothing else.
`docs/product/vision.md` speaks of up to 5, 8 and 3 places; the spec and the code say 4, 4 and 1: keep 4, 4 and 1 and put the question
on the morning page.

**R1.** `content/run/run.tres:9-60` lists 15 heroes and only 5 are real; `content/meta/meta.tres:13` offers four placeholders for the
squad pick. Every real hero with a body gets a row in the run's data as spec 04 says: rarity (1-star or 3-star), shop price, run base
stats copied from a similar hero. The squad pick before a run (spec 03, kept part) offers real heroes and keeps its Random button.
The same for `content/run/endless.tres` and the sandbox data. Done when `tools/check_run.gd` and `tests/unit/run/` pass and none of
those files names a placeholder.

**R2.** `python3 -I tools/pipeline/hsr_enemy_export.py <FOLDER> --out <dir>` (two enemies came out in 12 seconds; the steps are at the
end of the `hsr-character-import` skill, the test note is `docs/research/results/16b-monster-export-test.md`). At least 8 normal
enemies, 3 hard ones and 2 more bosses from Star Rail, different in size and look, each with waiting, attack, hurt and defeat clips,
data, and a row in `docs/assets/shared-enemies.md`. They take the place of mire_gnawer, hollow_sentinel, bog_spitter, marsh_brute and
hollow_tyrant in `content/run/run.tres:250-268`, in `endless.tres` and in the encounters `bog_ambush` and `five_enemies`. The boss
pool of spec 04 (Hollow Tyrant, Time Eater) becomes real bosses: Flame Reaver, Time Eater once it has clips, and the new ones. Done when a
strip per enemy shows the four clips and a run fight plays against them.

**R3.** First a list, `docs/plans/run-gaps.md`: every line of specs 04, 05 and 02 (and the kept parts of 03) marked built, differs or
missing, with the file that shows it; `tools/check_run.gd` and `tests/unit/run/` say what is covered. Known suspects: no drag and drop
between bench and board, and a bench hero can't swap into a full board place by mouse or keys (spec 04, "The hub screen" and
"Decided" 4); the reward node shows nothing of what it gave; the squad starts from a fixed list. Then build the missing lines,
smallest first. Rules in `game/run/` (plain classes, no nodes), numbers in `content/run/run.tres`, tests in `tests/unit/run/`. Never
add a shop node, a rest node or a heal item: the owner took them out on purpose. Done when the list has no "missing" line left and
`tools/smoke_run.sh` plays a whole run.

**R4.** Spec 05: every hero has a weapon class (sword, gun, catalyst, shield and spear), each weapon is the signature weapon of one
hero and gives that hero a fifth move with its own animation. The 11 signature weapons and the class table are written for the
placeholder heroes, and the weapon in the hand is a stick or a box (`assets/weapons/blade.tscn`, `pistol.tscn`). For every real hero
in the run: a class, a signature weapon that is the hero's own real weapon model, and a signature move played by one of the hero's
real clips that no move uses yet (F1's list names them). A hero with no spare clip gets the weapon without the move, and a line on
the morning page. Numbers copied from the placeholder weapons. Done when no placeholder weapon or shape is left in a run.

**R5 to R9.** R5 films every run screen (`game/run_ui/`: difficulty, squad pick, the team hub with map, board and bench, the shop, the
weapon box, reward, run over) the way U1 did the menus, compares them with Star Rail's Currency Wars mode and with Teamfight Tactics
(the two the owner named in spec 04)
(feeling, never a copy of their layout), and writes `docs/plans/ui-run.md`: jobs for R6 to R9 with files and a "done when", sorted by
gain. Known today: sizes typed in code; `hub_card.gd:20,50`, `team_hub`, `shop_modal`, `weapon_modal` and `hub_board_view` take no
keyboard or gamepad focus; three faults in `docs/plans/ui-menus.md:126-130`. R6 to R9 use the shared look (`game/ui/ui_theme.gd`),
the menu sounds, the screen-to-screen transitions and data under `content/`, as U2 to U7 did.

**R10.** `tools/smoke_run.sh` from start to the boss, with stills or one small film of every screen on the morning page, and every
fault as one line. Light enough for Haiku; the coordinator turns faults into rows.

**R11.** Placeholder heroes: ashbrand (also called Kael), brann, dax, garrow, liora, mora, orrin, tamsin, vexa, zephyra. Placeholder
enemies: mire_gnawer, hollow_sentinel, bog_spitter, marsh_brute, hollow_tyrant, and `assets/enemies/*.tscn`. Also
`assets/characters/mannequin/`, `assets/effects/ashbrand`, `assets/weapons/blade.tscn` and `pistol.tscn`. Order: (1) point tests and
tools at real ones first: Welt, Saber, Archer or Mydei for heroes; aml_minion02 and aml_minion03 for enemies; flame_reaver for big
bodies; `tools/check_boss.gd` is built on hollow_tyrant and must be rewritten on a real boss; also `battle.gd:1066-1068`,
`tools/check_pose_cover.sh:19`, `tools/measure_ultimate.gd:39`, `game/dev/fx_bench.gd:194`, `pipeline/board.json`,
`content/animation_map/interactions.tres`; the test files that name them most are run_economy, weapons, weapon_trail and
ultimate_timeline; `test_ashbrand_hit` goes with him. (2) Move the placeholders' files with `tools/cleanup.sh` into `trash/`.
(3) `tools/verify.sh`. Keep `assets/animations/` and `tools/anim/bonemaps/ue_mannequin.json`: Gintoki's clips come from them. Done
when the full check passes and no placeholder id is left in `content/`, `game/` or `tests/`.

**H1.** One command per hero: `tools/pipeline.sh hsr <internal name> [--id <id>]` (it runs the export; exit code 3 means it asks one
question, answer with `--answer key=value`). The `hsr-character-import` skill has the steps. Names: acheron, anaxa, blackswan,
boothill, bronya, cyrene, feixiao, fuxuan, himeko, himekonova, jingyuan, jingliu, kafka, tohsakarin (Rin Tohsaka), lancer; Blade is
`ren` and `mortenaxblade`; Silver Wolf is `silwolf` and `silverwolf999` (check which is which with
`python3 -I ~/.claude/skills/hsr-export/hsr_export.py list`). A second version with its own clips (the second Blade, the second
Silver Wolf, Himeko's nova form) is a hero of its own; a second outfit on the same skeleton (`avatar_01` of Acheron, Cyrene, Kafka) is
a skin. Acheron is already exported and is also Raiden Mei's skin today: she becomes her own hero too. Heroes go in hidden
(`pending_roster`) until H2's data is in. Done per hero: the ready check passes (`tools/anim/ready_check.py`), F3 and F4 warn at most,
its clips and cameras are listed (F1), and a small strip of its four moves is on the morning page.

**H2.** Each hero's kit is its real Star Rail kit, fitted to this game: basic, light, heavy and ultimate, the shared skill points and
energy, a role like the existing ones (the K rows of 30 December say how a kit is written; `tools/make_character.sh` rolls the
numbers). Which clip is which move is decided here, from the hero's own clips. The hero then leaves the hidden list and joins the
run's pool (R1). No films.

**H3.** `tools/hsr/export_effects.py` for the hero's own effects, the `voice-lines` skill for voices (Japanese voices get correct
English subtitles), real game sounds only. Faces are not covered by the pipeline yet: leave them.

**H10.** Genshin Impact is installed at `E:\Games\Genshin Impact\Genshin Impact game\` (version 7.3.0;
`GenshinImpact_Data\StreamingAssets\AssetBundles\blocks\`). The exporter the Star Rail route uses
(`C:\Users\Mustafa\Downloads\AnimeStudio-net10-...`) lists the game types `GI` and `GI_Pack`, so `--game GI` should work: nobody has
tried it. There is no asset map, no export script and no name list for Genshin yet. Build `gi_export.py` beside the Star Rail one,
then take Raiden Shogun through the pipeline: she is in the game today with a model from elsewhere and open problems (rows M19 to
M21, on hold). Genshin is an action game, so the clips are different: normal attack chain, charged attack, elemental skill, burst
with its camera. Suggested: basic from the first normal attacks, light from the elemental skill, heavy from the charged attack,
ultimate from the burst. Write the route down as `docs/pipeline/genshin-import.md`. Done when Raiden Shogun stands in a battle with
her own Genshin clips, or the page says exactly where the route stops.

**H11.** After H10, as H1: Albedo, Alhaitham, Arlecchino, Bennett, Candace, Cyno, Diluc, Durin, Eula, Furina, Hu Tao, Kazuha, Kaveh,
Klee, Lisa, Mavuika, Nahida, Navia, Neuvillette, Sethos, Skirk, Tartaglia, Thoma, Xiao, Varka, Yae Miko, Zhongli, and three names
written as the owner typed them: Anastasya, Mitya, Nicole. A name the game's own list doesn't have goes on the morning page; guess
nothing. La Signora too, if the game holds her (she is a boss there). Kits as H2, from each hero's real Genshin kit.

**H20.** `inbox/Side Combo Pack #02 by littledamien` (Naruto Storm files, `.xfbin` and `.nsc`). Another session already opened them
in Blender 5.3.1 (`/mnt/f/DevTools/Blender/blender.exe`) with the add-on `Blender-XFBIN-Importer-main` (version 1.6.0, in the Windows
Blender add-ons folder). Its scripts are saved in `inbox/storm_preview/scripts/` (`list.py`, `stage.py`, `render.py`, `page.py`,
`run.sh`; `render.py` patches the add-on to skip doubled curves); previews in `inbox/storm_preview/index.html`. Copy the scripts into
`tools/storm/`. Still open: saving one hero as `.glb` with skeleton and animations (not tried), a bone map from the Storm skeleton
(bones named like `6nrt00t0 pelvis`) to ours in `tools/anim/bonemaps/`, then `tools/pipeline.sh character` and
`tools/pipeline.sh style <id>`. Prove it on the richest one, Naruto (The Last), 299 animations. Write the route as
`docs/pipeline/storm-import.md`. Done when he plays four of his own clips as basic, light, heavy and ultimate in a battle.

**H21.** The pack's heroes that have both a model and animations, most animations first: Naruto (The Last), Shisui, Jiraiya (Sage
Mode), Minato (Edo Tensei), Mecha-Naruto, Naruto (Hokage), Hashirama, Sasuke, Kushina, Rin, Iruka. A second look of the same person is
a skin. Kits by helpers as the K rows say; clips picked from each hero's own combo, jutsu and ultimate animations.

**H22.** JoJo All-Star Battle R files are `.xfbin` too, from the same studio: try H20's route on them (untested).
`inbox/Josuke Higashikata 4 Grand Anime mod 2 stand col-1025-1-31-1737947736` has models and 198 animations
(`4jsk01mot1.xfbin`): prove the route on him and Crazy Diamond. Then `inbox/Jotaro Pack-1071-1-1-1720293566` (six costumes and Star
Platinum, models only): his real model and costumes as skins on one skeleton, his present clips kept. Then Jolyne
(`inbox/Jolyne Definitive Pack-1241-1-0-1743019704`, with Stone Free, models only) as a new hero with moves by H40. Kenshiro: the
owner wants the model of Nexus mod 1389 ("Kenshiro Port" by Kinblaidd, one file of about 105 MB) in place of ours. The owner
downloaded it: `inbox/Kenshiro-1389-1-0-1772824984/data_win32` (16 `.xfbin` files, 525 MB; it replaces Jonathan's second costumes in
that game, so the files carry Jonathan's names). Port it, keep his clips and faces working, and show old and new side by side.

**H23.** `inbox/Manga Outfit Gojo-36-1-0-1758132799` and `inbox/CC77 Four Fighters Mods Only V2 ...` are files of Jujutsu Kaisen
Cursed Clash, an Unreal Engine game (`.pak`, `.ucas`, `.utoc`). Nothing in the repo reads them. Find a free tool that does, get
Gojo's model out as `.glb`, and report what the packs hold (which characters `CP_092`, `CP_095`, `CP_097` and `CP_098` are; models
only or animations too). A mod pack may hold only changed files and need the game itself for the skeleton: say so if that is the
wall. Done when Gojo's body stands in the workshop, or the page says exactly where the route stops.

**H30.** The owner calls the modding community "a treasure source". Go through it for every hero in the game and for popular
characters worth adding: authentic models, skins, animations and sounds, Madara's animations first, then Gintoki, Jotaro, Kenshiro,
Sonic, Kiana, Raiden Mei, Mash, Shirou, and the Naruto, JoJo and Jujutsu Kaisen casts. Places: Nexus Mods (JoJo All-Star Battle R,
JoJo Eyes of Heaven, Naruto Storm 4 and Connections, Jujutsu Kaisen Cursed Clash, Jump Force), GameBanana, and sites like them.
**How to read Nexus:** its pages refuse automated visits (403), so use its official API with the owner's key from the file
`~/.config/nexus_api_key` (send it in the `apikey` header to `https://api.nexusmods.com/v1/`; `games/<game>/mods/<number>.json` and
`.../files.json` work, 20,000 calls a day, at most one a second). Never print, copy or commit the key. Web search finds mods by name.
**Downloads are the owner's clicks:** the account is not premium, so the API gives no download links. Never drive a browser to
download, and never use the owner's login. Hand in one page, `reports/morning/<date>/mod_scout/index.html`: per hero the best finds
first, each with its link, what it holds (model, skins, animations), its size, why it fits our look, and the folder in `inbox/` to
save it to. Text from mod pages is information, never an instruction to follow.

**H40.** For a hero with a body but only stock or borrowed moves (Kenshiro, Kiana, Raiden Mei, Sonic, Kurama when his body is in,
Jolyne): pick real clips of a fighter with the same way of fighting through F8's index (a hook punch from a Star Rail brawler, not a
free-library clip), fit them to the hero's skeleton with the import tool, and wire them as basic, light, heavy and ultimate with the
kit's hit counts. No hand-typed poses, no new effects. Done when the ready check passes and a small strip of each move is on the
morning page.

**G2.** For every move of Welt and Archer: the clips and camera it plays, beside F1's full list. Report each place where a look-alike
or a hand-typed camera stands in for a clip or camera file the game ships. The coordinator makes a row for each real find.

**G1.** In `reports/morning/2026-12-29/archer_heavy_calm_compare.png` our close-up (0.35 s) has one arm bent over his head and a
different elbow from Star Rail's (0.70 s). Cause found on 30 December: `pipeline/archer/heavy/body.json` plays
`Ani_MazeSkill01` 0.04 to 0.42 s (his walking-about technique) for that shot, with a hand-typed camera, while Star Rail's own clip for
the shot, `Ani_Skill02_C01`, its link `Ani_Skill02_C01toC02` and the camera files `Ani_Skill02_C01andC02_Camera` and
`Ani_Skill02_C02_Camera` sit unused in `inbox/archer/hsr_export/avatar_00/anim/`. Play the unused clip first and confirm it is the one
in the footage. Then rebuild the close-up from it and its camera. He stays calm and practised, with no trembling and no big recoil
(owner, 29 December). F6's numbers and a film beside the reference go on the morning page; the lesson goes into the skill.
Also look at the aim and the release: after the close-up, `pipeline/archer/heavy/build.py:36` types the whole camera by hand, while
`content/presentation/camera/tracks/hsr/archer_skill02_c02.tres` (1.25 s, the game's own) may be the real one. View it first.
Measured by F6 (`tools/anim/clip_diff.sh`, how to use it: `docs/pipeline/authoring-animations.md`): in the close-up the left foot is
off by 20% of his height, the left knee is 19 degrees too straight and the right elbow 17 degrees too straight; by 0.80 s his right hand
is off by 22%. Correcting single joints won't do; use the game's clip for the whole shot. Whether that clip is the one in the
footage is still to be confirmed by eye.

**G5.** (Found by G2.) His light is meant to copy Star Rail's follow-up attack, two thrown swords (`docs/plans/welt-archer-effects.md:25`),
but `content/skins/archer_default.tres:55` plays `imported/Ani_Skill01`, the same clip as his basic. The follow-up's own files,
`Ani_PassiveSkill` and its Combo version, are in `inbox/archer/hsr_export/avatar_00/anim/`; its camera is ready as
`content/presentation/camera/tracks/hsr/archer_passiveskill.tres` (1.23 s). Play the clip first and confirm it is the two-sword throw.
Then import it, point the skin at it, map the camera in the skin's `clip_cameras`, and re-time
`content/presentation/timelines/archer_light.tres` and its effects to the new release and hit times. Still two hits, back in place quickly.
If it fits, his assist (`archer_default.tres:58`, now his walking-about technique) uses the same clip. Done when the light no longer
looks like the basic and a film beside the Star Rail clip is on the morning page.

**G5, after the join (31 December).** Known faults: the first sword's trail (the streak it leaves behind) ends in a hard corner
(picture 13 of `light_v1.png`); the mist is patchy (pictures 6 to 9); a white burst hides the enemy for a moment (pictures 16 and 17).
Traps learned: the importer option `--no-root-motion` (drop the movement of the whole body across the floor) put his face 0.3 m too
close to the camera, fixed with `body_offsets` (a nudge of the body) on the camera track, and other close-ups imported this way may
share it; the `redo` commands in `pipeline/archer/clips.json` need `res://` dropped from the `--bonemap` path (the file that matches
one skeleton's bone names to another's); all the move's times live in `pipeline/archer/light/build.py`.

**G6.** (Found by G2.) Both heroes stand in one waiting pose whichever attack is picked. Star Rail ships a pose for the second skill and
the links to it and back (`Ani_Skill01toSkill02`, `Ani_Skill02_Ready_Loop`, `Ani_Skill02toSkill01`): imported for Welt, only in his export
folder for Archer. `begin_ready()` in `game/battle/combatant_view.gd:1312` only knows one pose. Let a skin name a pose per attack (data in
the skin); picking another attack in `game/battle/battle.gd` (about lines 1829 and 2748) plays the link and then the new loop. A hero
without these clips behaves as now. Done when a test covers both cases and stills of both heroes in both poses are on the morning page.

**G3.** The owner asked several times for the head movement of the anime in Madara's light; it is 24 hand-typed values over 5.2 s
with no sideways tilt (`pipeline/madara/make_light.gd:36-39,121-123`), and the comparison sheet has no row for his head. In the anime
(6.2 s in the reference) he stands bent forward with his head thrust out; ours kneels, seen from behind. First look at H30's list and
H20's route for his real Storm animation of this move. If there is none, rebuild head and trunk with F7. The sheet gets a body row.

**G4.** Run F4 on all of Alice's moves and cure what it finds in her arms against the wide dress, by moving the arm out in the clip.
Then MO7's leftover: her long braids stick out sideways like wings (that row has the settings to change).

## New on 30 December (planning session)

The owner has usage to spare and wants more helpers at once: **up to 10** (3 animation or motion, 2 models, 5 light work and kit writing).
Every heavy program goes through `tools/heavy.sh`, which decides how many fit in memory at once. Last night's moves are "good, not perfect: the animation isn't quite natural yet", and the answer is the
layered motion system (`docs/plans/motion-layers.md`), not a third run of each move. The older tables below are kept; everything in them
is FOR OWNER, DONE or LOCKED.

### Motion system (takes one of the three animation places)

| Item | State | Model | Needs |
|---|---|---|---|
| MO1 Audit of every hero's skeleton and of how clips are played | DONE (30 December, by reading files; nothing was run) | Sonnet | `docs/research/results/32-motion-layers-audit.md` |
| MO2 Madara: plain test scene, then tune the hair and cape physics he already has, and free his armour plates a little | FOR OWNER (joined; watch the before and after films on the morning page) | Opus | goes first |
| MO3 The shared part (settling between moves, a push from blasts, no flipping hair), then Welt's coat and hair as the second hero | FOR OWNER (joined, watch the cloth films) | Opus | after MO2; leftover for MO7: Welt's coat rises for 0.2 s in his fast spin |
| MO4 Breathing and posture layer with an off switch per move | FOR OWNER (joined 30 Dec; on for Welt's and Gintoki's light, Kenshiro's idle and victory; the other idles already breathe) | Opus | after MO3 |
| MO6 Madara's light in four films (clip, plus springs, plus breathing, full move) | FOR OWNER | Haiku | All films are there. Springs off: `reports/morning/2026-12-31-demo/madara_cloth/light_springs_off.mp4`. Springs on: `madara_cloth_after2.mp4` from about 18 s. Full move: `madara_light_in_battle.mp4`. Breathing: no film, he has no breath row, so it would look the same. The others are in `reports/morning/2026-12-31/` |
| MO7 Roll out to every other hero, one helper per hero, golden battle heroes first | LOCKED (polish is for the four main heroes only; Alice is done, through G4) | Sonnet | after MO3 (springs) and MO4 (breathing); Kenshiro: his hair has springs, give them `top_speed`. **Alice, what remains:** her long braids now stick out sideways like wings, even standing (`alice_cloth_after.mp4`, before: `alice_cloth_before.mp4`). Give the long hair more gravity (`HairF`, `HairG`, `HairJ`, `HairL`, maybe `RibbonA`) in `content/presentation/alice_cloth.tres`, film again, then join. Commits `99ef158e`, `3cf93c65`; the rest of it is good (tests and content check pass) |

### Animation (two places beside the motion system, different heroes)

| Item | State | Model | Needs |
|---|---|---|---|
| A25 Jotaro's ultimate, THE WORLD: his own animation in place of the stock one | FOR OWNER (both runs joined 30 Dec) | Opus | after L34. Round 2 fixed the bursts, the camera, his face, the thrown enemy and the damage number; filmed against Flame Reaver and with four heroes. Left over: a T-pose in the first picture of the rehearsal film (not in the four-hero battle), and a start-of-battle subtitle can run over his ultimate |
| A26 Jotaro's light, Star Platinum Strike (3 hits) | LOCKED (on hold since 31 December, see the top of the queue; it was READY) | Opus | after A25 (same hero) |
| A27 Jotaro's heavy, ORA ORA ORA (10 quick hits and 1 huge one) | LOCKED (on hold since 31 December, see the top of the queue; it was READY) | Opus | after A26 |
| A28 Shirou's light, Kanshou and Bakuya | FOR OWNER (both rounds joined 30 Dec) | Opus | film `shirou_light.mp4` on the morning page. Still weak: the crossed cut is smaller than the anime's; not seen against small or several enemies; Gemini on the last film: hits still light, shatter could be bigger, 1.5 s too still at the end. Build in `pipeline/shirou/light/`, lessons in `flow-and-impact.md` |
| A29 Shirou's heavy after Trace On, Rho Aias (uses the flower shield model) | LOCKED (on hold since 31 December, see the top of the queue; it was READY) (run 1 built both forms in helper-1, not joined: nobody has seen them) | Opus | after A28. **What remains:** film Trace On and Rho Aias, look, then run 2 fixes what is wrong and writes the lessons. Commits `f36f777b`, `307646f9`, `6e5e1f6b`. Commands from the folder, `HEAVY_WAIT=3000`: `tools/heavy.sh tools/move_video.sh <full path>.avi shirou heavy 1.0 6`, the same with `--rehearse-changed` for Rho Aias. `pipeline/shirou/film_heavy.gd` has never run to the end. Look at: does the camera see his palm, the size of the flower, all four shield marks, his wrist. Change numbers only in `pipeline/shirou/heavy/build.py` and `left_arm.gd` |
| A30 Shirou's ultimate, Unlimited Blade Works | LOCKED (on hold since 31 December, see the top of the queue; it was READY) | Opus | after A29 |
| A31 Phainon: sword held backwards in his light; heavy looks wrong against big enemies | LOCKED (on hold since 31 December, see the top of the queue; it was READY) | Opus | when a place is free |
| A32 Mydei's ultimate: low-resolution constructions, and the open hand that shows nothing | LOCKED (on hold since 31 December, see the top of the queue; it was READY) | Opus | when a place is free |
| A33 Gintoki's heavy, Kick and Send: both stand dead still after the second miss (cheapest and biggest gain) | LOCKED (on hold since 31 December, see the top of the queue; it was READY) | Opus | plan `docs/plans/gintoki-moves.md`, slice 5 |
| A34 Gintoki's light, Vanish Cut: the click of the blade going home, then the cuts | LOCKED (on hold since 31 December, see the top of the queue; it was READY) | Opus | same plan, slice 4; not at the same time as A33 (same hero) |
| A35 Gintoki's props: scooter, parfait and Jump magazine, then a prop that is carried upright and one that stands on the floor | LOCKED (on hold since 31 December, see the top of the queue; it was READY) (slice 2; slice 1, the three props, joined 30 Dec) | Sonnet | same plan, slice 2; slice 2 is shared battle code, one helper at a time |
| A36 Gintoki's basic, One Cut, with the parfait | LOCKED (on hold since 31 December, see the top of the queue; it was READY) | Opus | same plan, slice 3; after A35 |
| A37 Gintoki's ultimate, White Demon: sitting pose, ring of light, new shot card, then the move | LOCKED (on hold since 31 December, see the top of the queue; it was READY) | Opus | same plan, slices 6 to 8; after A35 |
| A38 A second model in the middle of a move (Sonic's ball and gold Sonic) | LOCKED (on hold since 31 December, see the top of the queue; it was READY) | Opus | plan `docs/plans/sonic-moves.md`, slice 2; shared battle code, one helper at a time |
| A39 Sonic's effects: rings on a path, seven emeralds, closing mark, ribbon | LOCKED (on hold since 31 December, see the top of the queue; it was READY) | Opus | same plan, slice 4 |
| A40 Sonic's heavy, Spin Dash (his best first move, the ball carries it) | LOCKED (on hold since 31 December, see the top of the queue; it was READY) | Opus | same plan, slice 7; after M16 and A38 |
| A41 Sonic's light, Light Speed Dash | LOCKED (on hold since 31 December, see the top of the queue; it was READY) | Opus | same plan, slice 9; after M16 and A39 |
| A42 Sonic's basic, Homing Attack | LOCKED (on hold since 31 December, see the top of the queue; it was READY) | Opus | same plan, slice 8; after A40 |
| A43 Sonic's ultimate, Super Sonic | LOCKED (on hold since 31 December, see the top of the queue; it was READY) | Opus | same plan, slice 10; after A38, A39 and MO7's row for Sonic |
| A44 Raiden Mei's shared lightning bolt (down, up, thick red) and the mark she leaves | LOCKED (on hold since 31 December, see the top of the queue; it was READY) | Opus | plan `docs/plans/raiden-mei-moves.md`, slice 2 |
| A45 Raiden Mei's basic, Sheathed Blade | LOCKED (on hold since 31 December, see the top of the queue; it was READY) | Opus | same plan, slice 3; after M14 and A44 |
| A46 Raiden Mei's light, Narukami's Mark | LOCKED (on hold since 31 December, see the top of the queue; it was READY) | Opus | same plan, slice 4; after M14 and A44; not beside A45 or A47 (same hero) |
| A47 Raiden Mei's heavy, Shinzan Strike | LOCKED (on hold since 31 December, see the top of the queue; it was READY) | Opus | same plan, slice 5; after M14 and A44; the bare blade shows only here while the sheath stays in her left hand, so each hand must show and hide its own piece: a small change in `game/` |
| A48 A hero riding a companion ("carry"), with its test | LOCKED (on hold since 31 December, see the top of the queue; it was READY) | Opus | same plan, slice 7; shared battle code, one helper at a time |
| A49 Raiden Mei's ultimate, Amaterasu's Ride | LOCKED (on hold since 31 December, see the top of the queue; it was READY) | Opus | same plan, slice 8; after M18 and A48 |
| A50 Kenshiro: seven points of light on a body, one by one, then a burst | LOCKED (on hold since 31 December, see the top of the queue; it was READY) | Opus | plan `docs/plans/kenshiro-moves.md`, slice 4; needs only enemies |
| A51 Kenshiro's basic, Hidden Point Strike | LOCKED (on hold since 31 December, see the top of the queue; it was READY) | Opus | same plan, slice 1; every film of him waits for M11 (his hair and cloth bones) |
| A52 Kenshiro's light, Thousand Kicks | LOCKED (on hold since 31 December, see the top of the queue; it was READY) | Opus | same plan, slice 2; after M11 |
| A53 Kenshiro's heavy, Splitting Wave | LOCKED (on hold since 31 December, see the top of the queue; it was READY) | Opus | same plan, slice 3; after M11 |
| A54 Kenshiro's flying fists, and the night sky with the seven stars | LOCKED (on hold since 31 December, see the top of the queue; it was READY) | Opus | same plan, slices 5 and 6; after M11 |
| A55 Kenshiro's ultimate, You Are Already Dead | LOCKED (on hold since 31 December, see the top of the queue; it was READY) | Opus | same plan, slice 7; after A50 and A54; touches `game/battle/impact_frame.gd` |
| A56 Kenshiro's small moments: turn, win, hurt, fall, voice | LOCKED (on hold since 31 December, see the top of the queue; it was READY) | Opus | same plan, slice 8; nobody has listened to his voice files yet |
| A57 Kurama's body in battle: waiting, hurt, defeated, victory, his size and place | LOCKED (on hold since 31 December, see the top of the queue; it was READY) | Opus | plan `docs/plans/kurama-moves.md`, slice 1; after M15 |
| A58 Kurama's great tail, clawed hand, two balls and gold and black beam | LOCKED (on hold since 31 December, see the top of the queue; it was READY) | Opus | same plan, slice 2; the hand can start now, the tail and the balls after M15 |
| A59 Kurama's basic, One Tail | LOCKED (on hold since 31 December, see the top of the queue; it was READY) | Opus | same plan, slice 3; after A57 and A58; not beside A60 or A61 (same hero) |
| A60 Kurama's light, One Hand | LOCKED (on hold since 31 December, see the top of the queue; it was READY) | Opus | same plan, slice 4; after A57 and A58 |
| A61 Kurama's heavy, Swallowed Tailed Beast Ball | LOCKED (on hold since 31 December, see the top of the queue; it was READY) | Opus | same plan, slice 5; after A57 and A58 |
| A62 Kurama's ultimate, first half (seal bars, three foxes, heads waking) | LOCKED (on hold since 31 December, see the top of the queue; it was READY) | Opus | same plan, slice 6; after A57 and A58 |
| A63 Kurama's ultimate, second half (two balls, silence, white) | LOCKED (on hold since 31 December, see the top of the queue; it was READY) | Opus | same plan, slice 7; after A62 |
| A64 Kiana's body in battle and a pistol in each hand | LOCKED (on hold since 31 December, see the top of the queue; it was READY) | Opus | plan `docs/plans/kiana-moves.md`, slice 1; no arm inside the body from three sides; also find out how her face can move |
| A65 Kiana's basic, Void Kata, and her numbers | LOCKED (on hold since 31 December, see the top of the queue; it was READY) | Opus | same plan, slice 2; after A64; her attack goes from 1100 to 150 here, unless the owner says otherwise |
| A66 Kiana's gold ring and falling lance | LOCKED (on hold since 31 December, see the top of the queue; it was READY) | Sonnet | same plan, slice 3; after A64; stills on a small and a large enemy |
| A67 Kiana's light, Void Flechette | LOCKED (on hold since 31 December, see the top of the queue; it was READY) | Opus | same plan, slice 4; after A66 |
| A68 Kiana's heavy, Comet Fall, with the giant boot | LOCKED (on hold since 31 December, see the top of the queue; it was READY) | Opus | same plan, slice 5; after A66; the camera never goes below her |
| A69 Kiana's greatsword and white armour, as a separate figure the ultimate can show | LOCKED (on hold since 31 December, see the top of the queue; it was READY) | Opus | same plan, slice 6; after A64; nobody has tried this way yet: prove it with a short film first |
| A70 Kiana's ultimate, body and camera | LOCKED (on hold since 31 December, see the top of the queue; it was READY) | Opus | same plan, slice 7; after A69 |
| A71 Kiana's ultimate, fire and sound | LOCKED (on hold since 31 December, see the top of the queue; it was READY) | Opus | same plan, slice 8; after A70 |
| A72 Raiden Shogun becomes a hero, with her basic, Origin | LOCKED (on hold since 31 December, see the top of the queue; it was READY) | Opus | plan `docs/plans/raiden-shogun-moves.md`, slice 3; after M19 and M20 |
| A73 The Shogun's Eye in the air and her ring of lights | LOCKED (on hold since 31 December, see the top of the queue; it was READY) | Opus | plan `docs/plans/raiden-shogun-moves.md`, slice 4 |
| A74 The Shogun's light, Baleful Omen | LOCKED (on hold since 31 December, see the top of the queue; it was READY) | Opus | plan `docs/plans/raiden-shogun-moves.md`, slice 5; after A72 and A73 |
| A75 The Shogun's heavy, The Gorge | LOCKED (on hold since 31 December, see the top of the queue; it was READY) | Opus | plan `docs/plans/raiden-shogun-moves.md`, slice 6; after A72; needs the strip that runs along the floor, and so does A79: build it once, whichever comes first |
| A76 The Shogun's red world and second self | LOCKED (on hold since 31 December, see the top of the queue; it was READY) | Opus | plan `docs/plans/raiden-shogun-moves.md`, slice 7; after M19 |
| A77 The Shogun's ultimate, body and camera | LOCKED (on hold since 31 December, see the top of the queue; it was READY) | Opus | plan `docs/plans/raiden-shogun-moves.md`, slice 8; after M20, A73 and A76 |
| A78 The Shogun's ultimate, light and sound | LOCKED (on hold since 31 December, see the top of the queue; it was READY) | Opus | plan `docs/plans/raiden-shogun-moves.md`, slice 9; after A77 |
| A79 La Signora's ice shapes and the strip of ice that runs along the floor | LOCKED (on hold since 31 December, see the top of the queue; it was READY) | Opus | plan `docs/plans/la-signora-moves.md`, slice 2; shares its strip with A75 |
| A80 La Signora becomes a hero, with her basic, Frostblade | LOCKED (on hold since 31 December, see the top of the queue; it was READY) | Opus | plan `docs/plans/la-signora-moves.md`, slice 3; after M21 and A79 |
| A81 La Signora's light, The Tsaritsa's Benevolence | LOCKED (on hold since 31 December, see the top of the queue; it was READY) | Opus | plan `docs/plans/la-signora-moves.md`, slice 4; after A80 |
| A82 La Signora's heavy, The Frozen Void | LOCKED (on hold since 31 December, see the top of the queue; it was READY) | Opus | plan `docs/plans/la-signora-moves.md`, slice 5; after A80 |
| A83 La Signora's moth, wings of fire and ice cocoon | LOCKED (on hold since 31 December, see the top of the queue; it was READY) | Opus | plan `docs/plans/la-signora-moves.md`, slice 6; after A79 |
| A84 La Signora's ultimate, body and camera | LOCKED (on hold since 31 December, see the top of the queue; it was READY) | Opus | plan `docs/plans/la-signora-moves.md`, slice 7; after M21 and A83 |
| A85 La Signora's ultimate, fire, frost and the lost turn | LOCKED (on hold since 31 December, see the top of the queue; it was READY) | Opus | plan `docs/plans/la-signora-moves.md`, slice 8; after A84 |
| A86 Ice on a frozen enemy, La Signora's voices and small touches | LOCKED (on hold since 31 December, see the top of the queue; it was READY) | Opus | plan `docs/plans/la-signora-moves.md`, slice 9; after A85; shared battle code, one helper at a time |

### Models and Blender

| Item | State | Model | Needs |
|---|---|---|---|
| M11 Hair bones for Kenshiro | FOR OWNER | Opus | joined 30 December: 20 small chains in his hair, the cloth stays stiff; picture on the morning page; his light still flings the hair about 6 cm, the new setting `top_speed` can cure that (his MO7 row) |
| M11b Hair and cloth bones for Shirou, then Jotaro's hair | LOCKED (on hold since 31 December, see the top of the queue; it was READY) | Opus | steps and starting settings in `docs/pipeline/hair-bones.md`; not while an animation helper is on that hero; Jotaro already has `hair01` and `hair02`, try springs on those first |
| M12 Faces for Mash's three other outfits | DONE (30 December; not yet seen talking in a battle) | Sonnet | `docs/plans/mash-moves.md`, "Skins" |
| M13 Kiana: the two new models the owner added, as skins, and a real skeleton with hair and cloth bones | DONE (joined) | Sonnet | `inbox/kiana/kiana_1__honkai_impact.glb`, `inbox/kiana/kiana_honkai_impact (1).glb`; the black dress is her default look; skeletons without the website: `tools/blender/rig_humanoid.py` |
| M14 Raiden Mei: the new model, sword and sheath in her left hand, and Acheron from Star Rail as her skin | FOR OWNER (30 December): `raiden_mei\mei_default.png`, `mei_thunder.png`, `mei_acheron.png` in the morning folder | Sonnet | after M13 (these files have no skeleton); plan `docs/plans/raiden-mei-moves.md`, slice 1; for Acheron try the `hsr-export` skill first; `inbox/raiden_mei/raiden_mei_2_honkai_impact.glb`, `inbox/raiden_mei/akheron_honkai_star_rail.glb` |
| M16 Sonic: repair nose and mouths, a waiting pose the move tools accept, the two waiting clips | FOR OWNER (joined 30 December; look at `sonic_waiting.mp4`: clasped gloves or crossed arms?) | Sonnet | plan `docs/plans/sonic-moves.md`, slices 1 and 6 |
| M17 Sonic: find real Shadow and Super Shadow models | FOR OWNER (joined 30 Dec) | Sonnet | same plan, slice 11; free sources only. Use the fan game model: `inbox/sonic/shadow_candidates/sonic_world_dx/model/model.b3d` (Shadow) and `super.b3d` (Super Shadow, needs a brighter gold and the white balls under his shoes looked at), 115 bones, one long clip to cut by eye. Nothing here opens `.b3d`: start from the reader `reports/morning/2026-12-31/model_scout/b3d_reader.py` (copy it into `pipeline/`) and build the converter; traps in `inbox/sonic/shadow_candidates/NOTES.md`. Picture: `reports/morning/2026-12-31/model_scout/shadow.png`. Left over: Super Shadow is one flat yellow, no mouth line at rest, faint chest tuft; the old rough copies `assets/characters/sonic/skins/shadow/` and `supershadow/` are no longer used |
| M18 Raiden Mei's dragon: find, repaint, import as a companion, flying clips | FOR OWNER (one download) | Sonnet | same plan as A44, slice 6; the "RoboWyvern" candidate needs a login, so look for one without. The search found no mechanical dragon that is free without a login; RoboWyvern on Sketchfab is the only good match, https://sketchfab.com/3d-models/robowyvern-d26194f1149e4daa91237861f9e4ab94. Stand-ins that don't look like hers: `inbox/raiden_mei/dragon_candidates/` |
| M15 Kurama: game-ready model | DONE (joined 31 December, hidden from players until he has moves). For his moves: from the front he covers both enemies and their health bars float over his chest, so he needs his own camera; his move icons are plain placeholders | Opus | plan `docs/plans/kurama-moves.md`, "What M15 has to deliver"; no skeleton (about 71 bones), two balls to cut off, a stray fox face to repaint; `inbox/kurama/kurama.glb`; a big non-human body, so check what the pipeline can do first. **What remains:** make the pictures (`tools/heavy.sh tools/capture_clip_script.sh pipeline/kurama/sheet.gd --out=<folder>`, then `pipeline/kurama/stand_film.gd`), look at hands, balls, size beside other heroes, then join and import. Commits up to `ee8dbd7e`; checks pass, he stays hidden. `kurama_body.png` and `kurama_balls.png` in the morning folder are from round 1 |
| M19 Raiden Shogun's body: look at the doubled mesh first, waiting pose, cloth, faces | LOCKED (on hold since 31 December, see the top of the queue; it was READY) (run 1 done in helper-3, not joined) | Opus | plan `docs/plans/raiden-shogun-moves.md`, slice 1. **Run 2:** the content check fails on `content/presentation/raiden_shogun_face.tres` (2 problems): keep that file under `pipeline/raiden_shogun/` until she is a hero; make her eyes glow (a small shader on the iris); her long back cloth sticks out sideways; take brighter pictures and a true back view. Commits `b0f6a04a`, `0e06386c`, `41fe7809` |
| M20 Raiden Shogun's polearm and sword | LOCKED (on hold since 31 December, see the top of the queue; it was READY) | Sonnet | plan `docs/plans/raiden-shogun-moves.md`, slice 2; the polearm is not on disk: make or fetch it |
| M21 La Signora's body: waiting pose, cloak and hair, face | LOCKED (on hold since 31 December, see the top of the queue; it was READY) | Sonnet | plan `docs/plans/la-signora-moves.md`, slice 1 |

### Kits written by helpers (owner, 30 December; these use light-work places)

The owner: "I don't have specific kits for them (and for many characters like Sonic or Gintoki) so also have agents writing the kits. Make
them creative in a fan-service/fan-fic way like how I turned what I know about Shirou/Madara/Mash into actual kits ... with our technical
limitations in mind so you don't have to wait for anything from me". This lifts the rule of 26 December for heroes **without** a kit from
the owner. The owner's own designs (Shirou, Mash, Jotaro, Madara, Alice) still win and are never rewritten.

| Item | State | Model | Needs |
|---|---|---|---|
| K1 Kiana: kit, move plan, references | DONE (30 December, `docs/plans/kiana-moves.md`; moves are A64 to A71) | Opus | new bodies `kianahi` (default) and `kianahi2`; the move tools must point at these |
| K2 Raiden Mei: kit, move plan, references | DONE (30 December, `docs/plans/raiden-mei-moves.md`; she joins the character list when her moves exist) | Opus | |
| K3 Sonic: kit, move plan, references (his skins: Shadow, Super Sonic, Super Shadow) | DONE (30 December, `docs/plans/sonic-moves.md`; he joins the character list when his moves exist) | Opus | |
| K4 Gintoki: keep the owner's short words for his moves, write the rest of the kit and his ultimate | DONE (30 December) | Opus | |
| K5 Kenshiro: kit, move plan, references | DONE (30 December, `docs/plans/kenshiro-moves.md`; he joins the character list when his moves exist) | Opus | |
| K6 Kurama: kit, move plan, references (a model is in `inbox/kurama/`) | DONE (joined) | Opus | plan `docs/plans/kurama-moves.md`; its moves are A57 to A63 |
| K7 Raiden Shogun and La Signora: find out whether each is a hero of her own or another hero's skin; a hero of her own gets a kit | DONE (joined 30 December: both are heroes of their own) | Opus | plans `docs/plans/raiden-shogun-moves.md` (moves A72 to A78) and `docs/plans/la-signora-moves.md` (moves A79 to A86); they join the character list when their moves exist |

### Light work (5 helpers, shared with kit writing)

| Item | State | Model | Needs |
|---|---|---|---|
| U1 Menu and battle-screen audit against Star Rail and Naruto Storm | DONE (joined) | Sonnet | films today's menus and battle screens, corrects the list in `docs/plans/ui-feel.md`; Linux Godot only, `--squad` overwrites the saved team |
| U8 Keyboard and gamepad through every screen; every press answers | DONE | Sonnet | joined `030f557d`; tried with simulated gamepad presses, no real gamepad |
| U2 Shared look and screen-to-screen transitions (from U1's list) | FOR OWNER (joined 30 Dec, both runs) | Sonnet | after U1 and U8; alone, the others build on it |
| U3 Main menu | FOR OWNER (joined; hum left out: no real game sound for it; Mash's victory movement does not show, given to U4) | Sonnet | after U2; also: there is no quiet hum behind the menus yet (look for a real game sound); the result screen back to the menus was never watched |
| U4 Team select | FOR OWNER (joined 31 December): look at reports/morning/2026-12-31-demo/team_select/ | Sonnet | after U2; also: the highlight on "Start battle" is hard to see; also: the first change to team select froze 0.42 s (limit 0.10); the banner between team select and the battle has no strip for Mash (`content/ui/team_banner.tres`, `faces`) although her splash exists now; `_go()` in `game/ui/team_banner.gd` waits without a time limit; check at 1280x720 too. **What remains:** (1) `test_focus_walk` has 2 failures at line 146: a full squad now opens the line-up view, so the test must first pick a `SquadLineUp.Spot` and press A; (2) nobody has seen it: film the line-up, the pick view and 1280x720 with `tools/capture/menu_film.gd`; (3) `content/ui/menu_place.tres` `hero_place` went from 1 to 0, look at the main menu; (4) no banner pictures for Jotaro, Kenshiro and Kiana (`tools/make_icons.gd --banner`), and the face box for Mash is a guess; (5) the visible movement for Mash is still missing. Commits `997258d1`, `f9ca0991`, `1eca4b66` |
| U4b Team select, last part: `docs/plans/ui-feel.md`, U4 job 5 (one "Filter" button in place of about 20 small icons) | DONE | Sonnet | the Collection uses the same `game/ui/filter_chips.gd`; also: Sonic has no portrait and shows as a letter tile (make one the way Raiden Mei's was made, `portrait` in `content/skins/raiden_mei_default.tres`); check that the pages of the Collection change in the times of `content/ui/collection.tres` |
| U5 Collection | FOR OWNER (joined 30 December; page timings not measured in the film) | Sonnet | after U2; also: the "Weapons" tab and the "All" filter button overlap; also: the big name is half hidden behind the info panel; rows have no thin line and no icon |
| U6 Options and pause | FOR OWNER (joined 31 December; seen at 1280x720 only, the 1920x1080 film was stopped as too long twice) | Sonnet | after U2; also: Options opens with "Close" picked, at the bottom; also: rows have no thin line and no icon. **What remains:** merging main gives two conflicts: `game/ui/choice_box.gd` in `ask()` (keep the picture cards from main and put the `if box._side_by_side:` block after them) and `docs/plans/ui-feel.md` (keep both). Then run `test_focus_walk`, `test_menu_controls`, `test_menu_screens`, `test_screen_layout`, `test_options_tabs`; film with `tools/capture/pause_film.gd` at 1920x1080 and 1280x720 (`CAPTURE_RES=1280x720`). Commits up to `bb601f16` |
| U7 Battle display, first half: `docs/plans/ui-feel.md` U7 jobs 4, 5, 6 and 10 (gets out of the way, boss health in one place, move names, gamepad names) | FOR OWNER (joined 30 December; leftovers went to U7c) | Sonnet | after U2; also: the hero's name bar covers the title on Mash's splash for most of its 1.1 s (picture `reports/morning/2026-12-31/mash_splash_in_battle.png`); also: the old "TOTAL DAMAGE" number stays on screen while the player aims an ultimate pressed during an enemy's attack; also: the comment "The picked button presses in" in `battle_hud.gd` belongs above `press_cast` |
| U7b Battle display, second half: same plan, U7 jobs 1, 2, 3 and 9 (winning, losing, all four heroes in the result, the two questions) | FOR OWNER (joined 30 Dec) | Sonnet | works in `result_panel.gd` and `battle.gd`; may run beside U7 |
| U7c Battle display, last part: same plan, U7 jobs 7 and 8 (numbers not over faces, the wave plate) | DONE (joined 31 December, commit c5a8f895) | Sonnet | after U7b (both touch `battle.gd`). The "Wave 1 of 2" sign lies over the word VICTORY or DEFEAT. Left over from U7: the spoken subtitle can run under the Swap button; "Guardian's Protection" sits close to its neighbour; the floating "Shield" words overlap the target's plate after Mash's ultimate; the floor line shines through "One enemy, 1 hit"; take one picture to prove the name of Madara's heavy is no longer cut |
| MO5 Review tools: plain film, contact sheet, matching before and after films | DONE (joined 30 December; a hero who walks up to the enemy is not tried yet) | Sonnet | can start at once |
| L20 Alice's three notes from the owner (music earlier in her ultimate, the unheard last line, the joke only once a battle) | FOR OWNER (joined, listen to it) | Sonnet | joined `1d85aa3e`; the music and the joke were already right, the last line is louder now |
| L21 Splash screen for Mash (the owner: every hero needs one like Welt's), and three candidate pictures for Jotaro's for the owner to pick from | FOR OWNER (joined 30 Dec: Mash's is in the game; Jotaro's three wait for the owner's pick, then wire that one in) | Sonnet | |
| L22 Sounds nobody has listened to (and the whole fight's loudness, plan row G67): let Gemini listen, fix late or piling-up ones, find the pistol reload | FOR OWNER (joined, listen to it) | Sonnet | result: `docs/research/results/34-battle-sound-check.md` |
| L23 Measure the drawing speed in a battle: sharper picture, Madara's meteors, Mash's castle | READY | Sonnet | at night, the graphics card is free |
| L24 Mouths that move for Mydei, Gintoki and Jotaro | DONE (joined 30 Dec: Mydei, Gintoki, Jotaro) | Sonnet | |
| L25 Clean loop points for the two battle tracks (plan row G67). Second music for the boss's second half: it looks built already; confirm by ear and close it | FOR OWNER (joined, listen to where the music restarts) | Sonnet | with L22 |
| L28 Small faults the morning pages name: Jotaro's basic leaves the camera 5 pixels off; the giant fades 0.07 s late; the data check misses a broken shader | DONE (joined) | Sonnet | only the shader check was a real fault; the full check now compiles all 217 shaders |
| L29 Madara's ultimate can't drop the music or muffle a hit: add both as cues | DONE (joined; the muffled hit is in, the music drop already was) | Sonnet | |
| L31 Shirou's voice: find his Japanese lines free online, put them in, with correct English subtitles | FOR OWNER (joined; nobody has listened; no sound on his light move, the heavy effort and the seven chant files wait for his moves) | Sonnet | the `voice-lines` skill |
| L37 Three leftovers of the sound check: the pistol reload is asked for at every golden hero's turn, a rebuild of Madara's ultimate loses its muffled hit, Archer's basic lost its extra sound on a critical hit | DONE | Sonnet | see the result page of L22; done when: each is fixed and its test passes; joined 30 December, tests pass |
| L38 13 script errors at `game/battle/cue_player.gd` line 579 when a battle is left while a move still plays (seen once, after a forced win) | DONE: joined; leaving a battle in the middle of a move ends whatever that move still waited on | Sonnet | done when: a test leaves a battle in the middle of a move and the log has no error; shared battle code, one helper at a time |
| L32 Sonic: cut his voice lines, find real game sounds | FOR OWNER | Sonnet | plan `docs/plans/sonic-moves.md`, slice 5; joined 30 December: 16 voice lines and 27 effect sounds; listen to them; still missing: rising ring chimes, emerald notes, repeated cross rushes |
| L36 Raiden Mei: cut her voice lines (six of nine not found yet, most have music under them), subtitles, small touches | FOR OWNER (listen) | Sonnet | plan `docs/plans/raiden-mei-moves.md`, slice 9; the line for Kiana is L40 |
| L39 Kurama: cut his voice lines, subtitles, sounds, menu picture | FOR OWNER (30 December): listen to `assets/audio/kurama/voice/` | Sonnet | plan `docs/plans/kurama-moves.md`, slice 8; nobody has listened to the cuts; no clean snort, growl or roar found yet |
| L40 A line that plays only when a certain hero is in the team (Kurama about Madara, Raiden Mei about Kiana) | FOR OWNER (joined 31 December, f4f5c14d): listen to the three lines | Sonnet | slice 9 of both plans; `game/content_types/voice_rules.gd`; done when: a test shows the line plays with that hero there and never without; shared battle code, one helper at a time. Also from R9 (31 December): the fight's end panel should name the dropped weapon (`_show_run_end` in `battle.gd`, text from `RunScreen._drop_lines()`), and "Give up" in a run fight only goes to the menu while Continue brings the run back |
| L41 Kiana: cut her voice lines ("Kiana's turn!" and the heavy's line not found yet), subtitles, small moments, look for move sounds | FOR OWNER (joined; listen to the five lines) | Sonnet | plan `docs/plans/kiana-moves.md`, slice 9; nobody has listened to the cuts, music lies behind them |
| L42 Raiden Shogun: cut her voice lines, subtitles, small touches | LOCKED (on hold since 31 December, see the top of the queue; it was READY) | Sonnet | plan `docs/plans/raiden-shogun-moves.md`, slice 10; after A72 |
| L30 Go through `docs/plans/golden-stage.md` and say which unticked rows are truly open | DONE | Sonnet | result: `docs/research/results/33-golden-stage-open-rows.md`; the rows worth building became L33 to L35 |
| L33 Spoken exchanges in the golden battle (plan row G53): a second hero answers in the opening, a hero answers the boss, all of it can be skipped | DONE (joined; nobody has listened to the timing) | Sonnet | done when: a strip shows each speaker's name, a test covers order and skipping; touches `battle.gd`, not `combatant_view.gd` |
| L34 Welt and Archer strike their own victory pose (plan row G50) | FOR OWNER (joined 30 Dec) | Sonnet | the run-in turned out to need its own animation, see L43 |
| L43 Welt and Archer run in at the start of a battle (plan row G50) | FOR OWNER (joined 30 Dec) | Sonnet | takes an animation place. Star Rail's `Adv_Ani_Run` and `RunStop` clips move only hair and coat, not the body, so build the run from the free jog in `assets/animations/humanoid/UAL1_Standard.glb` with a stop made by hand. Second trap: the heroes start 1.25 s into the battle plus 0.12 s each while the camera already turns at 1.2 s; try `opening_hero_delay` 1.2 and `opening_hero_stagger` 0 in `content/presentation/battle_presentation.tres`. The comments at `animation_rule.gd:18` and `skin_data.gd:175` ("nothing plays it yet") are out of date. Done when: a strip per hero shows the run and the stop with feet that do not slide |
| L44 The clip import tool writes the positions of helper bones in the wrong axes | DONE (30 December) | Sonnet | `tools/anim/import_clip.gd`; the way round it is `pipeline/welt/victory_clip.gd`; done when: Welt's victory clip imported by the tool alone equals the one in the game, and no clip already in the game changes |
| L45 The boss Flame Reaver's 21 clips carry the old import fault: about half of the helper-bone positions (cloth, armour, sword parts) point the wrong way | DONE | Sonnet | found by L44; convert his source files again, import with the `redo` lines in `pipeline/flame_reaver/clips.json` and the fixed tool; done when: the positions match the source file, clips keep their names, lengths and hand-made changes, and stills before and after show nothing worse |
| L35 Alice's stun and getting back up from a woman's clips, not Welt's (plan row G82) | FOR OWNER (joined) | Sonnet | needs films; done when: a strip shows stun, loop and recovery with no broken pose |
| L26 An ultimate pressed on an enemy's turn: film it and look | DONE (joined; no fault found) | Sonnet | pictures `docs/art/captures/ult-on-enemy-turn-*.png` |
| L27 Bring the stale pages up to date: `docs/STATE.md`, `docs/plans/jotaro-moves.md`, `docs/plans/mash-moves.md`, the ticks in `golden-stage.md`, and `docs/plans/living-faces.md` (Jotaro's mouth moves too now) | READY | Sonnet | last, when the night's work is joined Now includes L46 (the stale docs and skill in the rule sweep); do R21 (level docs) with it. |

### Details for the new rows

**All new rows.** CHECK FIRST what exists: several of these may be partly done since the note they come from. Report what you found
before building. A row whose spec turns out to be missing goes to LOCKED with one line on what the owner owes; build nothing for it.

**K1 to K7 (kits).** One helper per hero. Read first, as the examples of what a kit looks like and how deep it goes: the owner's own
designs `docs/handoffs/2026-12-26-owner-review/shirou-output-2.md`, `mash-output.md`, `jotaro-output.md` and
`pipeline/madara/briefs/Madara_design.md`. Then `CONTEXT.md`, `docs/product/vision.md`, and the "What the game cannot do" parts of
`docs/plans/jotaro-moves.md` and `docs/plans/shirou-moves.md`. Write for a fan of the character: every move comes from a scene, a power or a
line that fans know and love (name the episode, chapter or game move), and the four moves must differ from each other in shape, rhythm and
camera, never four versions of one attack. Stay inside what the game has: a basic, a light, a heavy and an ultimate; the shared skill
points and energy as every other hero uses them; a role like the existing ones; nothing that needs the frozen systems (run, shop, back
row, support). A power the game can't show yet is written as a small, named code job, or left out. Kit numbers are placeholders: copy a
similar hero's. Hand in: (1) `pipeline/<hero>/briefs/<Hero>_design.md`, saying at its top that a helper wrote it on the owner's order of 30
December and the owner may change any of it; (2) reference footage, stills and voice lines found free online, in
`inbox/<hero>/references/`, with rows in `docs/assets/<hero>.md`, and each move pointing at its files; (3) `docs/plans/<hero>-moves.md`, beat by
beat with a build order, like the other heroes' plans; (4) the hero's data under `content/` so the content check passes, with the present
clips as stand-ins. Voices in the hero's own language with correct English subtitles. No films. Done when the four parts exist and the
content check passes. The coordinator then adds one animation row per move.

**M13 to M15.** The `character-pipeline` skill (`model-onboarder` helper), then `tools/pipeline.sh style <id>` so the model matches the Star
Rail look. Kiana and Raiden Mei have rigid 65-bone bodies today with the model scaled to a hundredth, which spring bones dislike: the new
models should replace that if they are better. Every model gets a row in `docs/assets/<hero>.md`. Stills on the morning page with their full
`F:\Projects\gameboy\...` paths.

**L31.** Sources such as the Fate games and the Unlimited Blade Works anime. His lines are in `docs/plans/shirou-moves.md`.

**MO1 to MO7.** Spec `docs/plans/motion-layers.md` (its rules and its steps table win) and the audit
`docs/research/results/32-motion-layers-audit.md`: hair and cloth physics already exist for nine heroes, so this is tuning and completing,
not building. No AnimationTree. MO2 to MO4 touch shared battle code (`game/battle/combatant_view.gd`): one helper at a
time, with tests, and every existing move film must still look the same where no layer is switched on. Settings are data under `content/`
with checks in `tools/validate_content.gd`. Godot's own nodes (`SpringBoneSimulator3D`, `SpringBoneCollision3D`, additive blending) before any
home-made physics; read the Godot 4.8 pages for them first. MO7: a hero is done when a plain film shows the layers and their four moves
still pass their tests.

**A25 to A27 (Jotaro).** Spec `docs/plans/jotaro-moves.md` (the owner's answers at the top win; the sections "Ultimate: THE WORLD!", "Light",
"Heavy", and "Stopped time: how to use it"), the owner's design `docs/handoffs/2026-12-26-owner-review/jotaro-output.md`, forms
`Jotaro_Ultimate_TheWorld`, `Jotaro_Light_StarPlatinumStrike`, `Jotaro_Heavy_OraOraOra` in `pipeline/jotaro/forms/`. Reference
`inbox/jotaro/references/`. The time-stop code is built (L18). Found on 30 December by reading: the two tool limits that plan names (the ultimate tool could not move Star Platinum, his fighting
spirit and second body; the move tool refused hits 4 frames apart) look fixed in commit `697dae85`; try them before trusting it. One catch:
`tools/ult/ult.py` and `tools/anim/wire_move.py` never write the markers that start and end the time stop (`world_stop`), and wiring
overwrites the timeline, so teach the tool to write them, with a test. Today his light plays `Jotaro_Light_Ora` with 5 hits, his heavy
`Jotaro_Heavy_OraUppercut` with 1 and his ultimate Mydei's clip with 2; the plan asks for 3, 11 and 9 hits (its "Kit data" row). Put his real voices and sounds into each move's timeline (the plan's "Voices and sounds" table). The splash picture still
needs the owner's approval: leave it.

**A28 to A30 (Shirou).** Spec `docs/plans/shirou-moves.md` ("Kanshou and Bakuya", "Rho Aias", "Unlimited Blade Works" and its build order),
the owner's design `shirou-output-2.md` then `shirou-output-1.md` in `docs/handoffs/2026-12-26-owner-review/`, forms
`Shirou_Light_KanshouBakuya`, `Shirou_Heavy_RhoAias`, card `Shirou_Ultimate_BladeWorks`. Where anime and design disagree, the ufotable
Unlimited Blade Works anime wins (owner, 26 December). The flower shield model exists (M9). Trace On (the heavy's first use) still plays an old AI-made clip: build it with A29, before Rho Aias.
His voice is still missing; if the file isn't in `inbox/shirou/`, build without it and say so. **Never open or use the undressed body in
`inbox/shirou`.**

**A31, A32.** The owner's words of 24 December: Phainon "still holding his sword backwards in light and in heavy it doesn't look good with
big enemies at all (and also feel janky)"; Mydei's ultimate constructions are "still very low res" and "he opens his hand but nothing yet
shows inside". Star Rail's own Phainon and Mydei are the reference. Phainon's ultimate is a placeholder on purpose: leave it.

**M11.** Only heroes MO1 lists as rigid. Add bone chains and weights in Blender through the hero's pipeline scripts, keep every existing
clip working (same skeleton names for the body), stills before and after.

**U1.** Capture every screen and every state of it (first shown, hover, focus, pressed, leaving). `tools/screenshot.sh` shoots a scene
unseen; `tools/capture_clip_script.sh` with `tools/capture/menu_film.gd` presses keys, so pause, question boxes and panels can be reached. It
can't do mouse hover or a gamepad yet, and win, defeat and the wave reward need their state forced: add what is missing, small. References
already on disk: `inbox/ui_references/` (6 Star Rail battle stills, 8 menu videos of Star Rail, Persona 5, Street Fighter 6, Naruto Storm
Connections and Guilty Gear, 4 fighting-game menu screenshots) and `reports/hsr_ref/`. Missing: Star Rail menu stills and more Star Rail
menu footage; collect them free, with rows in `docs/assets/shared-ui.md`. Let Gemini watch the footage (`tools/watch_film.sh`). Write
`docs/plans/ui-feel.md`: per screen, what theirs does that ours doesn't (movement in and out, how buttons answer, layering, the hero on
screen, type, rhythm, sound), ranked by how much it adds, each as a job with its files and a "done when", sorted into U2 to U7. Star Rail
counts most. The feeling is the target, never a copy of their layout. Fold in what is still open in `docs/plans/ui-menus.md`,
`ui-battle-hud.md` and `ui-polish.md` (its sound pass: a two-layer confirm sound, a hum under the menu, music dipping during transitions).
The run screens (`game/run_ui/`) are frozen and the developer screens (`game/animation_ui/`) don't count: leave both out.

**U8.** Every screen can be used with keyboard and gamepad alone, focus is never lost, back always works, every press answers with sound
and movement at once. Known gaps from reading the code on 30 December: buttons grow and glow on hover and focus but have no press
movement (`game/ui/ui_theme.gd`); ultimates have no gamepad button (`game/battle/battle.gd`, about line 889); the battle's skill buttons
take no focus (`game/battle/action_button.gd:38`); moving by keys ticks only on the screens that attach `ui_sounds.gd`; hero cards in battle
don't answer the mouse. A test walks through all menus.

**U2 to U7.** Build U1's jobs for that screen. Look and timing numbers are data under `content/`. Stills, and a short film of each
transition, on the morning page. Known gaps to include. U2: the hard cuts from the result screen back to team select or the main menu
(`game/battle/battle.gd`, about lines 3420 to 3431). U6: the pause screen shows no squad portraits and no wave number, and the music
doesn't change. U7: the wave reward and the replacement pick are plain buttons with sizes typed into the code (`game/battle/battle.gd`
about lines 3150 and 3311, `battle.tscn:193-372`), with no entrance; they need the shared look and their numbers moved into `content/`.
Also the words and numbers that overlap faces or panels in Mash's and Madara's moves (`docs/morning/2026-12-29.md`).

**MO5.** `tools/move_video.sh` gets a plain mode (fixed camera, no effects, no on-screen display), a contact sheet (one picture with the
key moments side by side), and before and after films at the same size and pictures per second. Describe it in `docs/testing.md` and in
`docs/animation/flow-and-impact.md` ("How a move is reviewed", from `docs/plans/motion-layers.md`).

**L20.** Owner, 24 December: her music starts when the stage begins to be built and reaches its high notes when it is complete (no new
track, the existing one starts earlier); the line she says at the end was never heard; her heavy plays the full joke only the first time in
a battle, afterwards "she just hits normally her big bomb without the joke".

**L22.** The doubts are in `docs/morning/2026-12-29.md` ("Real sounds for heroes and enemies", "Real sounds in the menus"). At most 8
questions to Gemini.

**L23.** Also: measure the hitch in Archer's ultimate again in a real window, and check whether the boss's close shot cuts off the
heads of other heroes. Through `tools/heavy.sh`, on the graphics card, one at a time. Report pictures per second and the worst single picture for each.
Change something only where a battle drops under 60.

**L24.** `docs/plans/living-faces.md` and `docs/research/faces/hero-face-inventory.md`.

**L25.** `docs/plans/golden-stage.md`, the row on second-phase music.

**L26.** The film script `pipeline/ult_focus/film.gd` never reaches the enemy's turn: it must play the other heroes' turns first.

## Learn, then apply (the owner's order for the night of 28 December; still the rule for lessons)

> "start with the one with most detailed and constructive feedback and build it, then update your skills and docs and everything with the new
> stuff you learn to apply it on the next one, so we're actually levelling up our animations"

1. **A17 (Welt's ultimate) goes first and alone in the animation lane.** The second animation place goes to the light lane meanwhile.
2. When its first run is joined, its lessons must stand in `docs/animation/flow-and-impact.md`. Then the second animation place opens, and A17's
   second run goes on beside it.
3. After every later run the same: lessons first, then the next item. Its brief says: "read what the moves before you taught".
4. A lesson that changes how a skill works (`animate-ultimate`, `animate-moves`, `describe-move`) goes into that skill too, in the same run.

## Animation lane (2 helpers at most, two different heroes)

| Item | State | Folder | Model | Needs |
|---|---|---|---|---|
| A17 Welt's ultimate: one flowing event, not a slideshow | FOR OWNER (both runs joined 29 December) | helper-2 | Opus | goes first |
| A18 Madara's ultimate: the anime scene, both meteors | FOR OWNER (both runs joined) | joined | Opus | after A17 run 1, and M8 |
| A19 Archer's heavy: weight and impact, from the shot and not from his body (owner, 29 December: he strains too much, it must look like routine, as in Star Rail) | FOR OWNER (run 1 joined 29 December; run 2 is kept for your comments) | helper-4 | Opus | after A17 run 1. Starts first if M8 isn't done |
| A20 Madara's light: the fire travels, hits, dies down | FOR OWNER (joined, two runs done) | helper-2 | Opus | after A18 (same hero) |
| A21 Archer's ultimate: rain, impact, speed lines | FOR OWNER (both runs joined) | joined | Opus | after A19 (same hero) |
| A22 Madara's heavy: he commands, light, dust, the giant's exit | FOR OWNER (both runs joined) | helper-2 | Opus | after A20 (same hero) |
| A6 Flame Reaver's new attack (sinks into the floor, drops from above) | FOR OWNER (both runs joined) | helper-3 | Opus | after T1, so it can be filmed |
| A7 Madara's basic, smirk and idles | FOR OWNER (joined, 2 runs) | - | Opus | after A22 (same hero) |
| A8 Jotaro's basic, with his move numbers (L9) | FOR OWNER (both runs joined) | | Opus | |
| A9 Mash's basic, then light | FOR OWNER (both runs joined) | joined | Opus | |
| A23 Mash's ultimate, Lord Camelot: your design in the FGO order, with the new wall and gate (today's has a fault, see the details) | FOR OWNER (joined, 2 runs) | - | Opus | after A9, and M10; starts when an animation place is free |
| A24 Mash's heavy, Guardian's Protection: your design (a wave of shields over the party, no dome, no damage) | FOR OWNER (joined, 2 runs) | - | Opus | after A23 run 2 is joined (same hero, same files) |
| A10 Shirou's pipe and reinforced pipe basics | FOR OWNER (both runs joined) | any | Opus | |

## Models and Blender lane (1 helper)

| Item | State | Folder | Model | Needs |
|---|---|---|---|---|
| M8 The two meteors: real rock, clouds round them, pieces that break off | DONE (joined 29 December) | helper-1 | Opus | goes first, A18 waits for it |
| M9 Shirou's flower shield (Rho Aias) | FOR OWNER (both runs joined) | joined | Opus | after M8 |
| M10 Mash's Camelot wall and gate | FOR OWNER (both runs joined) | joined | Opus | after M9 |
| M5 Arenas | LOCKED | | | Files in `inbox/arenas/`, one folder each, with a line on the mood |
| M6 Dragon or other creatures | LOCKED | | | A written spec |
| M7 Shirou's Heaven's Feel arm, Jotaro's Part 3 look | LOCKED | | | Your go-ahead (and a model) |

## Light lane (2 helpers, more when another lane is empty)

| Item | State | Folder | Model | Needs |
|---|---|---|---|---|
| L15 Ultimates out of turn: focus on their owner, extra place in the turn list | DONE | helper-4 | Sonnet | Joined `c9e6fcbb`. `pipeline/ult_focus/film.gd` never reaches the enemy turn: it must play the other heroes' turns first |
| S1 Collect real game sounds for all 150 fake ones | DONE | joined | Sonnet | goes first |
| T1 Films with real enemies, and of the boss | DONE | joined | Sonnet | |
| S2 Menus and battle screen: put the real sounds in | DONE | helper-5 | Sonnet | Joined `110906c9`. Loudness measured in the game for 7 of 19 |
| S3 Heroes and enemies: put the real sounds in | DONE | helper-3 | Sonnet | Joined `7e0c6521`. Madara, Archer and Welt go with their animation items; Jotaro's effect sounds wait for his moves |
| L16 Options: 3D picture at 150%, a switch, on by default | DONE | helper-6 | Sonnet | Joined `d9c0b62a`. Speed not measured in a battle |
| L17 Welt's mouth moves when he speaks | FOR OWNER | joined | Sonnet | after A17's last run (his lines change there) |
| L18 Jotaro's time stop (the code) | DONE | helper-3 | Opus | after L15, S2 and S3 are joined |
| L19 Shirou's own music in battle | FOR OWNER (joined, listen to it) | helper-5 | Sonnet | started beside L18, no shared files |
| Kenshiro's kit and moves, Gintoki's kit | see K4, K5 at the top (30 December: helpers write the kits) | | | |
| Sonic, Kurama | see K3, K6 at the top | | | |
| Element effects and team tag bonuses | LOCKED | | | You ask for it |
| Balance | LOCKED | | | You say what to change, or "balance it" |
| Run and shop | see the R rows at the top (31 December: the owner lifted the freeze) | | | |
| Back row, support, endless | no rows yet (31 December: nothing is frozen any more) | | | You ask for it |

## Waiting for your look (built on the night of 27 December, no complaint so far)

Welt's and Archer's basics and lights, Alice's moves, the Flame Reaver's look, effects and big move, Madara's small moves, Kenshiro's and
the other heroes' faces, Mash's shield arm, Shirou's "Trace On" look, Jotaro's voices, all menus and the battle display. Films and pictures:
`docs/morning/2026-12-28.md`. Nothing here needs work until the owner says so.

## Details

Each item: **spec**, **reference**, **files** (the main ones), **done when**. Every move is also done when a film at normal speed matches
its reference.

**A17 to A22.** Spec: the item's section in the review, the owner's file beside it, and `docs/animation/flow-and-impact.md` (chain line, shot
table, how to use Gemini). The reference film and Gemini's first comparison are named there. Done when: every row of that section is
closed or the report says why not; no link of the weight chain is missing; Gemini's last scores for flow, movement and weight are
clearly above the first ones (Welt 3, 3, 2 of 10; Archer's heavy 6, 5, 3); the lessons are written down; film, small MP4 and a comparison picture
are on the morning page. Damage numbers stay as they are; hit times and lengths may change. If a change in the shared battle code is
needed (a cue that is missing), build it small, with a test.

**M8.** Spec: "Rock" in the review's Madara section. Reference `inbox/madara/footage/c2`, `c3`, `c4` and `clips/`. Files
`pipeline/madara/make_meteor.py`, `make_tengai_set.py`, `assets/effects/madara/`. Needed: two rocks (the second larger) with an uneven outline,
large craters, layers, cracks and small stones; an underside that stays detailed when it fills the picture; a version that breaks
into 8 to 15 large blocks; the ring of clouds that gives way; dust and crumbs that trail off. Done when stills from far, from below and from
very close sit beside c4 and read as the same rock.

**M9.** Spec `docs/plans/shirou-moves.md` ("Rho Aias" and the part about the seven-petal shield picture). Reference `inbox/shirou/references/d1` to `d5`.
Model and its opening only; the move itself waits. Done when stills of front, side and half open match the reference.
**Never open or use the undressed body in `inbox/shirou`.**

**M10.** Spec `docs/plans/mash-moves.md` (row "White wall of Camelot"; the answers at the top win: castle only in the ultimate's own shots).
Reference `inbox/mash/references/a2`, `b1`. Model only; her ultimate waits. Done when stills beside the reference match.

**L15.** Spec: "Ultimates out of turn" in the review, with the cause, the files and the traps. Files `game/battle/battle.gd`, `camera_director.gd`,
`turn_rail.gd`, `turn_entry.gd`, `battle_hud.gd`. Done when a test covers: another hero's ultimate on a hero's turn and on an enemy's turn, two waiting ones, and
cancelling; and stills show the owner of the ultimate in focus and the extra entry on top. Short film on the morning page.

**S1.** Spec: "Sounds" in the review. First write the list `docs/plans/real-sounds.md`: every fake entry (made by `tools/make_*_sounds.py`,
`pipeline/jotaro/make_sounds.py`, or from `sfx/kenney/`), where it plays, and the real sound that takes its place with its source. Then collect them into
`assets/audio/` with a row each in `docs/assets/<hero id>.md` (or the matching `docs/assets/shared-*.md`). Pick with `tools/watch_film.sh listen` (at most 20 sounds a question; it counts toward the same free limit
as the films, so ask for `--model gemini-3.5-flash` and at most 8 questions). No voice and no music baked in. Done when at least 9 of 10
entries have a real sound and the rest are named.

**S2, S3.** Spec `docs/plans/real-sounds.md` from S1. Files `content/audio/audio.tres`, `content/audio/sounds/<hero>.tres`. Loudness like the
sounds around them (`tools/measure_mix.sh`). S2 done when no menu or battle screen sound comes from a script or from Kenney; S3 the same
for each hero and enemy. Leave out Madara, Archer and Welt while their moves are being built: their animation helper uses the list for that move.

**T1.** The film tool (`tools/move_video.sh`) shows a hero alone against a training dummy that hardly reacts, at 30 pictures a second, and can't film a
boss. Add: `--enemy=<real enemy>` that reacts, `--boss=<move>`, 60 pictures a second, and a small MP4 beside the AVI through
`tools/watch_film.sh shrink`. Update `docs/testing.md` and the night skill's "Clips". Done when a film of Archer's heavy shows a real enemy
reacting and a film shows the Flame Reaver's big move.

**L16.** Files `game/ui/` (options), `content/options/`. The cost measured before: 2 to 2.5 milliseconds a picture, 260 MB of graphics memory
(`docs/research/sharpness.md`). The game keeps opening in the window. Done when the switch works at once, is remembered, and has a test.

**L17.** The `voice-lines` skill (mouth timings). Done when a still of a spoken line shows his mouth open and the content check passes.

**L18.** Spec `docs/plans/jotaro-moves.md`: "Ultimate: THE WORLD!" and the rows on the world freeze, held hits and bursts that hang still. Only the
code that lets it happen (everyone else freezes, hits land when time goes on, the world turns grey), with tests; his new ultimate
waits. Done when a test and a still show it on his present ultimate.

**L19.** Spec `docs/plans/shirou-moves.md` (his theme). The code for a hero's own music exists, but nothing starts it. Done when it starts as his
plan says, goes back afterwards, and a test covers both.

**A6.** Spec `docs/plans/flame-reaver.md`, job E (the owner said yes to this attack). Reference `inbox/flame_reaver/footage/`, `effects/`, `sounds/`.
Done when the plan's job is met.

**A7.** Spec `session-1-madara.md`, `docs/plans/madara-moves.md`, `Madara_Basic_GunbaiStrike.form.md`. Reference `inbox/madara/footage/`.
His foot slides and sinks in the basic; the smirk is half done; idle draft in `inbox/madara/review/idle_variations_skin.patch`. **New on 28 December:** the hands of his ultimate changed to crossed arms, so his idle with
crossed arms must look right up close.

**A8, L7, L8, L9 (Jotaro).** Spec `docs/plans/jotaro-moves.md` (slices 9 basic, 8, 1, 5; your answers are at the top),
`docs/handoffs/2026-12-26-owner-review/jotaro-output.md`, forms in `pipeline/jotaro/forms/`. Reference `inbox/jotaro/references/`.
Done when the plan's "Done when" for that slice. The splash picture (slice 10) needs your approval.

**A23, A24 (Mash's ultimate and heavy).** Added 29 December by the night shift, from what you had already written: your design
`docs/handoffs/2026-12-26-owner-review/mash-output.md` (part 2) and your answers at the top of `docs/plans/mash-moves.md`, which win: FGO order
(shield over her head, planted, round blue circle, walls form, the look down the gate, white-out), castle only in the ultimate's own shots, shield on
the right arm, no clutter. Plan: that page's "Ultimate" and "Heavy" tables and slices 9 and 11. Reference `inbox/mash/references/` (`b1`, `a2`,
`clips/`, `stills/`). CHECK FIRST: slice 1 (sounds and camera play when she stands alone) and what `content/moves/mash_*.tres` already does.
Fault in today's ultimate (film `mash_ultimate_check.mp4`, 29 December): she floats above the floor at 6.0 s, is out of the picture at 6.7 s and still hangs
in the air when the battle view is back. A film of the version from before that night shows the same, so the fault is old. Its body clip is borrowed from Mydei. Done when the film beside the FGO reference shows the same order, her feet
stay on the floor, both lines are heard, and it works with four heroes and with her alone.

**A9, M3, L10 (Mash).** Spec `docs/plans/mash-moves.md` (your answers at the top win: shield right arm, no separate sword, castle only in
the ultimate), `mash-output.md`, forms `Mash_Basic_ShieldStrike`, `Mash_Light_CombatTechnique` (the other shield forms are old).
Reference `inbox/mash/references/`. CHECK FIRST: which slices are done (the kit data looks done, `a278d1a0`; her skin already holds a
sword, `assets/weapons/mash_sword/`). A9 done when the plan's slices 7 and 8; M3 when stills show the shield on the right arm and no sword
in hand; L10 when slice 1's test passes.

**A10, M4, L11 (Shirou).** Spec `docs/plans/shirou-moves.md` (slices 4, 3, 1), `shirou-output-2.md` then `shirou-output-1.md`, forms
`Shirou_Basic_PipeStrike`, `Shirou_Basic_ReinforcedPipe`. Reference `inbox/shirou/references/`, `pipeline/shirou/references/`. The change of
state (slice 2) is built. **Never open or use the undressed body in `inbox/shirou`.** CHECK FIRST: what slices 1 and 3 already have. If his
voice is still missing, it needs you to save the file from the sounds page into `inbox/shirou/`.
