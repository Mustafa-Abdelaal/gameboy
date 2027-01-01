# Results page, the evening shift (1 January 2027)

> **Read this first** (18:43 to 22:45 on 1 January): eighteen things joined the game, among them effects for every move that had
> none, hit physics (a hit body is driven back and springs home), cloth physics (Joseph's scarf hangs), enemies that grow along
> the run, a fitting hit effect and hit sound per hero, and your small items. New effect layers for Welt, Madara, Alice and Archer
> and several data fixes are built but NOT joined, because nobody could look at them: section 2c. **C: is nearly full: section 4.**
> The record of 31 December 13:15 to 1 January 17:40 is `docs/morning/2026-12-31-day-shift.md`.

## 1. Watch this

Nothing to watch as a film: the graphics card could not be used tonight (Windows had under 1 GB of memory free all evening).
Still pictures to open, all under `F:\Projects\gameboy\reports\morning\2027-01-01-evening\`:
- `cloth\joseph_scarf_idle_before.png` next to `cloth\joseph_scarf_idle_after.png`: the scarf sticking out, then hanging. Also
  `cloth\joseph_scarf_after.png` (3 seconds into a practice fight) and an `attack` pair.
- `hsr_particles\`: single effects on a grey dummy (`release_burst.png`, `hit_burst.png`, `after_dots.png`, `impact_burst.png`).

Eight plans and audits written for the next sessions (joined as documents; none looked at pictures or listened):
- `docs/plans/hardware-bottlenecks-2027-01-01.md`: why the session died and why Windows had no memory, with your steps and the
  tool changes. **Read this one first.**
- `docs/plans/enemy-audit-2027-01-01.md`: tonight's shared effects reach no enemy (a switch is missing in three enemy timeline
  files); Cocolia and the Overlord have no entrance, no warned big attack and the same three moves in both phases; shooters such
  as the Silvermane Lieutenant (met in 88% of Normal runs) run up close to attack; every body is pushed the same however big.
- `docs/plans/sound-voice-audit-2027-01-01.md`: the spoken line restarts inside Acheron's and Kafka's ultimates and cuts itself;
  Archer's recorded lines for his light and ultimate never play; eleven of 34 heroes have no sound of their own (Dio, Giorno,
  Jolyne, Joseph, Josuke, Hashirama, Jiraiya, Minato, Shisui, Lancer, Train). Ends in 13 jobs and a ten-minute listening list.
- `docs/plans/screens-audit-2027-01-01.md`: what a move does is shown only when the mouse rests on its button, so keyboard and
  gamepad players never see it; no status is explained anywhere; map stops are entered blind; ten small bugs with fixes. The
  menus themselves do not need restyling. Two questions in it for you: what is the game called (the menu says "Untitled"), and
  should the run be the first menu entry.
- `docs/plans/test-speed-2027-01-01.md`: why the full check failed and seven jobs to make it fast and steady (the memory the
  guard books is wrong in both directions: rules tests book 2400 MB and use 618; the data check books 2800 and uses about 3950).
- `docs/research/2027-01-01/jjk-asset-sources.md`: where Gojo's, Yuji's and Sukuna's animations can be got for free (section 4).
- `docs/plans/effects-audit-2027-01-01.md`: which hero's which move has which effects. On main before tonight, 98 of 136 hero
  moves had no effects of their own and 23 of 34 heroes had none on any move. Ends in 15 jobs for three sessions.
- `docs/plans/animation-audit-2027-01-01.md`: which move plays which animation and where it came from, which loose parts are
  still stiff, and a job list.

## 2. Joined the game this shift

- **The memory guard can no longer hang on a slow Windows (joined 19:22).** The memory guard is `tools/heavy.sh`, the script every
  heavy program (Godot, tests, films) starts through. Each question it asks Windows is now cut off after 8 seconds and a fresh
  answer is reused for 5, and a job that gives up waiting is written to the log with how long it waited. An Opus review passed it
  after two fixes, both applied: the rule that held new jobs while the disk is stalled above 80 was taken out (the reviewer measured
  88 to 97 tonight, so it would have held everything), and one line makes the guard recognise a work folder that lives on the fast
  disk. The script's 27 tests pass. Not run: a real Godot job through the new copy before the join (jobs started after 19:22 use it).

- **A one-page demo guide (joined 19:34):** `docs/morning/2027-01-01-demo-guide.md`: how to start, a 10-minute route, what to steer
  around. It found that hidden heroes (Silver Wolf, Train) are not offered in a run; only the team screen under Battle lists them.
- **The lost bone maps are back and saved in git (joined 19:41).** A bone map says which bone of a skeleton is the hip, the knee and
  so on. 35 maps now live in `pipeline/<hero>/bonemaps/`, and `python3 -I tools/pipeline/check_bonemaps.py` checks them (0 problems
  on main). Not fixed: the movement files themselves (`.glb` under `reports/port_pack/`) are gone for 21 entries, so copying those
  movements in again still stops with an error; and `tools/anim/port_pack.py` was changed to write new maps to the saved folder
  without being run.

- **Phainon's heavy and ultimate have his own sounds, Lancer has first sounds, Madara's voice list is true again (joined 20:04).**
  Phainon: five new Star Rail files for the heavy's wind-up and swing and the ultimate's opening and final swing; both hits reuse
  his basic-attack hit with the shared heavy thud, because no hit sound for those skills was found. Lancer borrows Saber's sword
  sounds on all four moves (no Dan Heng spear sounds were found). `pipeline/madara/voice/lines.md` now matches the game, so the
  voice wiring tool no longer undoes his new defeat sound. Checked: the quick data check and the sound timing check. No Godot check.
  Nobody has listened.
- **Seven Star Rail heroes have real skill pictures on all four move buttons (joined 20:07):** Himeko, Kafka, Silver Wolf, Jingliu,
  Acheron, Phainon, Gilgamesh, from the game installed on this PC. Phainon's light and heavy are the helper's best guess. 28 new
  pictures still need Godot's import on main (it happens with the final check). Not seen in a fight. 23 heroes from other games
  still have none; you said icons wait.
- **The five heroes that were silent in a fight have sounds (joined 20:07):** Kiana (basic and ultimate; light and heavy keep the
  shared gunshot), Kenshiro, Shisui, Minato and Hashirama (all four moves, hurt and defeat). All borrowed from sounds already in the
  game, no new files: Kenshiro punches like Jotaro, the three Naruto heroes share Naruto Storm effect sounds, none of them has a
  voice. Checked: the quick data check, the sound timing check, an import in the helper's folder. Nobody has listened.

- **No hero shows the amber pistol spark on a hit any more (joined 20:12).** A "hit effect" is the spark, slash or burst drawn on
  the enemy when a blow lands. 43 skin files changed, data only: punchers (Jotaro, Kenshiro, Jolyne, Minato, Sonic) get a pale-blue
  burst, earth and body fighters (Giorno, Hashirama, Jiraiya, Joseph, Josuke, Kurama, Naruto) a brown burst, sword heroes a cut in
  their colour, Madara an orange cut (pale on the Susanoo's blades, a brown burst on the meteors), Train and Silver Wolf a cyan
  gun spark, and the golden four's signature moves their own looks. Checked: the quick data check, and a script that finds no
  damaging move left on the amber spark. No Godot check, no pictures, nobody has seen or heard it.
  **Side effect to listen for:** the hit sound follows the kind of effect, so heroes with a burst and no hit sound of their own
  (Dio, Giorno, Hashirama, Jiraiya, Jolyne, Joseph, Josuke, Kenshiro, Minato, Naruto's Hokage outfit, three Sonic outfits) may now
  play the enemy "stomp" where they played a pistol shot. A helper is giving them punch sounds.

- **Your approved small items (joined 20:20).** Archer's light button shows the follow-up attack's picture (new file
  `assets/icons/hsr/skills/archer/light_follow_up.png`; his other buttons are unchanged). Jotaro says "Ora!" on his basic (one of
  five takes) and "Ora ora ora ora ora!" on his light (about 2 seconds), in both outfits. Shirou shouts "Hah!" on his basic and
  light (two short cuts from his heavy's shout file; they replace the wordless breath there). Kenshiro says "Omae wa mou
  shindeiru", subtitle "You are already dead.", 6.4 seconds into his ultimate, just after the last hit at 6.27 (the 6.4 is the
  `delay` in `content/audio/sounds/kenshiro.tres`; the timing has not been seen in a fight). Archer's heavy stays one hit that
  takes one shield layer. Checked: the quick data check and the sound timing check. Nobody has listened.
- **Punch sounds where the enemy "stomp" would have played (joined 20:21).** How the game picks a hit sound: `_sfx_hit` in
  `game/battle/battle.gd` plays the outfit's own sound for that move if its skin lists one, otherwise the sound tied to the kind of
  hit effect (burst = enemy stomp, cut = sword slash, gun = pistol shot). Giorno, Jolyne, Joseph, Josuke and Dio now punch with
  Jotaro's punches on basic and light and Mydei's blows on heavy and ultimate; Jotaro's ultimate uses Mydei's ultimate blow;
  Jiraiya uses Naruto Storm hits; Saber's basic uses her own sword hit; Train's spur kick a punch. Dio's sword-cut effect was on
  his punch rush by mistake and is now on his wall of knives. Same checks; nobody has listened.

- **Effects for every move that had none (joined 22:06, Opus review, 21 of 21 tests).** Step 5 of
  `docs/plans/hit-weight-effects.md`. A move on a shared timeline (the file saying when things happen in a move) now gets ready-made
  effects by its weight: energy gathering before the blow, a burst on it, a coloured light on the bodies, a floor ring and embers
  after, in the hero's colour (`content/presentation/weight_recipes.tres`; the playing code is in `game/battle/cue_player.gd`).
  Moves with their own effects, and all moves of Welt, Madara, Archer and Alice, are untouched. The review's two fixes are in (a
  wrong name in a test; F9 now re-reads the recipe file). **Nobody has seen it in a picture.** Things to look for: enemies on shared
  timelines get the effects too; a heavy that hits everyone bursts on each enemy and may look crowded; a shared ultimate's flash
  lights all enemies at the first blow; the short burst at release can be squeezed when the blow comes early. Still bare after
  this: 27 moves (all of Dio, Giorno and Jolyne, Josuke except his ultimate, Jotaro's and Kurama's basics, nine ultimates),
  because they have their own timeline file: the effects audit says how to switch them on.
- **Enemies grow along the run (joined 22:07, Opus review clean, 269 of 269 tests, Godot data check 0 problems).** Each run length
  has a table in `content/run/run.tres` (rows `grow_1` to `grow_11`) saying how much extra health and attack enemies get from a
  stop on, on top of the steady growth that existed. Example, Borisin Hunter on a Normal run: stop 2 has 454 health (was 378);
  stop 8 has 1020 health and 162 attack (was 600 and 120). The save format stays 6 and old saved runs open, because nothing new is
  saved. Whether runs are now too hard is not measured: to soften, lower the `grow_` rows.
- **Cloth physics: Joseph's scarf and headband hang and swing (joined 22:09, Opus review, pictures looked at).** The scarf stuck
  out because the model has it flying straight back, no animation moves it, and the import did not know the bone name "muffler".
  Also on physics now: Jotaro's coat tails and collar chain (Part 3 look), Jiraiya's vest, Shisui's vest, Hashirama's side plates,
  Gintoki's kimono and belt end, Mydei's back belt, Jingliu's back strap. All eight were seen standing and in their basic attack
  with nothing broken; no heavy or ultimate and no real motion was seen. Switched off again after a look: Jiraiya's ponytail (it
  went through his chest) and Himeko's long dress (her foot pokes through; she needs two shin shapes in
  `pipeline/himeko/cloth.json`). Known gaps: the menus show the bare model, so the scarf still sticks out there
  (`game/ui/preview_stage.gd:121`); Hokage Naruto's cape is still stiff; Himeko's coat shows torn-looking texture patches with or
  without physics. Table: `docs/research/2027-01-01/cloth-physics-coverage.md`.
- **Hit physics (joined 22:15, Opus review with both of its fixes in, 61 of 61 tests).** When a blow lands the body is driven
  back, leans away, slides to a stop and springs home with a small swing past; its hair and cloth are kicked; the attacker of a
  close blow goes on into it and settles back; dust rises under the sliding feet, with a floor ring on kills and ultimates. A
  killed fighter stays where the blow pushed it. Push by strength of blow (light, heavy, critical, kill, ultimate): 0.35, 0.8,
  1.0, 1.7, 1.25 metres (was 0.15 to 1.2), coming home in 34 frames (was 10); lean 9 to 28 degrees; basic attacks get 55% and
  blows before a move's last one 40%, as do bodies their move already throws through the air. Every number is in
  `content/presentation/feedback.tres`. **Nobody has seen it in a picture.** A second Opus review, of tonight's joins working
  together, found no crash and no stuck turn but three things you would see: the round shadow, selection ring and floor marks stay
  behind when the body is pushed (for good after a kill); two floor rings on the biggest blows (one from the slide, one from the
  shared effects); and Saber's basic draws three hit effects at once. **All three were fixed and joined at 22:37** (the floor
  parts now follow the push, the slide leaves its ring out when the move's shared effects bring one, the extra spark gives way
  while shared effects play; 59 of 59 tests in the three test files; unseen in a picture like the rest). Left: a killing basic or
  light blow now has dust but no floor ring, and the attacker's short step into a close blow still leaves its shadow behind.
  Also open: every body is pushed the same, however big (the enemy audit suggests a share per enemy); a target killed inside an
  ultimate may still spring home; a pushed enemy may leave a tight camera shot (Welt's heavy, Archer's ultimate).
- **Mouth timings for Shirou's two new "Hah!" shouts (22:15)**: the Godot data check asked for them.
- **Two sound fixes from the data audit (22:03).** Phainon's new 3.9-second heavy swing was started twice, by his skin and by the
  move's timeline; the skin's entry is back to the shared swing, so it plays once. Kenshiro's "You are already dead" waited 6.4
  seconds, which lands in a later turn once his ultimate is shortened or skipped; it now follows his shout (`delay = 1.6` in
  `content/audio/sounds/kenshiro.tres`). For it to come after the last hit every time, he needs his own ultimate timeline.
- **The 37 import files for tonight's new pictures and sounds (22:10)**, made by Godot's import and committed.

## 2a. The full check

**The first try, on the main folder with the Windows Godot (18:54 to 19:55): stopped.** It passed import, every script loading,
the data check, the run, boss and roster checks and the no-numbers check. The test step then crawled (about three test files in
27 minutes, two time-outs) because Windows was out of memory, so I stopped it.

**The final check (started 22:10) runs in the work folder `helper-5`, which holds exactly main, with the Linux Godot**, because
the Windows Godot still cannot get memory. It runs the same steps as `tools/verify.sh` one after another: import, every script
loads, the Godot data check, the run check, the boss check, the roster check, the recipe checker's tests, then every test.

Result of the final check (Linux Godot, in the `helper-5` work folder, on the tree with everything joined up to 22:15):

| Step | Result |
|---|---|
| Import | passed, 0 script errors |
| Every script loads | 870 files and 222 shaders, 0 failed |
| Godot data check | 1518 files, 0 problems |
| Run check, boss check | both OK |
| Roster check (every hero fights once) | 34 characters fought, 0 problems |
| Unit tests (the small tests of single parts) | **1557 of 1558 pass**, 15 and a half minutes. The one failure: Lancer has no portrait picture on his default look (`test_every_playable_hero_has_a_portrait_on_the_default_skin` in `tests/unit/ui/test_pictures.gd`). A picture job, left for later as you said |
| Integration tests (whole battles and screens) | **stopped at 22:42 with the shift, 14 of 39 test files done: 109 tests passed, 1 failed.** The failure comes from tonight's shared effects: `test_a_ready_made_projectile_rides_on_the_flying_thing` in `tests/integration/test_prop_cues_battle.gd` puts an effect cue of its own on a shared timeline that now has the shared effects switched on, and the timeline's own check refuses the two together ("weight_recipe is on, but an fx_schedule cue brings this sheet's own effects: choose one"). The test's set-up needs to switch the shared effects off on its copy; whether a real move can hit the same refusal is worth one look. The other 25 files have not run on tonight's joins: `tools/test.sh res://tests/integration` in a work folder at main, first thing next shift |
| Subtitle test | not reached |

The logs are in `/tmp/claude-1000/s/343578586776/scratchpad/final2/` until the PC restarts.

## 2b. Read and found clean

- **Today's unchecked run and menu changes (Opus, reading only, back 19:12): nothing found.** The reviewer walked the player's path
  through the code: new run, shop, merge, weapon, fight, win, reward, loss, run-over screen, Continue. One optional safety net it
  suggests, not built: at the end of `restart()` in `game/battle/battle.gd`, go back to the map when the run has no open fight.
- **Today's unchecked battle changes (Opus, reading only, back 19:21): nothing found.** Checked: Sonic's running animation fix,
  giving up, the "who steps in?" question, enemy status effects, weapon trails, Archer's one-hit heavy, Lancer, and every sound name
  used by skins and moves (856 uses against 748 sounds, none missing). Worth trying by hand, because reading proves least there: a
  repeating attack animation (Sonic Rush) settling back to standing; two heroes falling in one enemy turn; the pause box opened
  right after the last enemy falls.

## 2c. Built, not joined on purpose

- **Tool scripts pick their own Godot and refuse to start it outside the memory guard (`helper-11`, commits `58fad124`,
  `6e91b1de`, Sonnet).** Its 22 tests pass, but it never ran with a real Godot and it changes the scripts every check goes through
  (`tools/godot.sh`, `tools/screenshot.sh`, six more). Held until after the demo. The commands that prove it are in
  `~/gameboy-work/helper-11/reports/HANDBACK.txt`. Its second half (right memory figures for hero imports) is a patch file,
  `docs/queue-notes/WF2-heavy.patch` in that folder, not applied.

- **A test that a run never offers a hidden hero (`helper-17`, commit `069d470e`).** It found that runs are already safe: the run's
  pick screen and shop list only the 23 heroes of `content/meta/meta.tres` and `content/run/run.tres`; only the team screen under
  Battle lists hidden heroes, left so on purpose. The new test has not been run in its final form, so it is not joined. To run:
  `tools/heavy.sh tools/test.sh res://tests/integration/test_hidden_heroes.gd` in that folder after an import.

- **New effect layers for Welt, Madara and Alice (`helper-18` commit `0ab4b937`, `helper-12` `df6165f4`, `helper-19` `65fe5f65`),
  data only, NOT joined because nobody has seen them.** They are three of the golden four, and no picture could be made: the
  graphics card was starved of memory all evening. Welt: lights, a hand flash, a floor ring, cracks and flakes on his light and
  heavy. Madara: a fire light on each of the heavy's three blows, blue light while the Susanoo rises, gathering dots, lights on
  the meteor hits. Alice: a charge and burst in her hand on basic and light, and a bigger heavy blast (gathering motes, ring,
  shockwave, dust, more embers). To look, in each folder after an import:
  `tools/heavy.sh tools/move_strip.sh <out.png> welt heavy 108 --cellw=640`, `... madara heavy 144 --cellw=640`,
  `... alice heavy 204 --cellw=640`. What looks wrong gets deleted from the data, not tuned.
- **Star Rail's real particle numbers (`check` folder, four commits, 24 of 24 tests, not joined).** UnityPy 1.26.3 is installed in
  `~/.local/share/gameboy-unitypy`; `tools/hsr/particle_table.py` prints an effect's numbers. The findings
  (`docs/research/2027-01-01/hsr-particle-numbers.md` in that folder): their sparks start at 15 to 35 metres a second and nearly
  stop within a fifth of a second, ours start at 3 to 6.5 and drift; their smoke and dots stay 1 to 2 seconds, ours 0.6; most of
  their layers hide what is behind them, with a dark beat before the white flash. Archer's light was changed to those numbers,
  unseen in his move, so the branch waits for a picture:
  `tools/heavy.sh tools/capture_clip.sh <out.png> 1 25 --rehearse=archer --rehearse-move=light --maxframes=75 --step=3 --sync-hit=0 --cols=5 --stage=obsidian_duel`.
  A new shared impact burst exists but no move uses it yet.
- **Himeko's shorter moves (`helper-4`, commits `144c3cc6`, `9a939948`, not joined because unseen).** Light 4.75 to 3.6 seconds,
  heavy 4.0 to 1.6, the ultimate's second strike back in (2.8 to 4.1 seconds, second hit at 3.15, an estimate). Judged from bone
  positions only: the ultimate may end with an arm still raised. To look:
  `tools/heavy.sh tools/move_strip.sh <out.png> himeko ultimate 300`, and `himeko light 180`, `himeko heavy 150`.

- **Shared effects switched on for 24 more moves (`helper-15`, commits `a6a7ca6e`, `5cc8ea37`, `0ad0c362`; unseen, no Godot).**
  All of Dio and Jolyne, Giorno's and Josuke's attacks, Saber's light and heavy, seven ultimates; Jotaro's basic now starts its
  finished ink burst; Kurama's basic gets a timeline. By the helper's count, hero moves with neither own effects nor shared ones
  drop from 26 to 1. To look first: Dio's ultimate (does the glow hang in stopped time), Giorno's light (eight bursts), Kurama's
  basic. On the JoJo heroes the gathering glow sits on the hero while the Stand does the punching. Gilgamesh's and Phainon's
  ultimates need a small code change first (their effect file holds only the splash picture, which blocks the shared effects).
- **Data fixes in `helper-10` (unseen, no Godot).** Kenshiro has his own ultimate timeline, so "You are already dead" plays 0.25
  seconds after the hit and his ultimate hits all enemies at once (commit `fcb7253e`). Shorter tails: Acheron's light ends at 1.2
  seconds (was 4.0), Kafka's light at 1.2 (was 3.5), Silver Wolf's basic at 1.0 (was 3.0). Hit times that match the rules' hit
  counts for Jotaro's light, Josuke's light and heavy, Naruto's light and heavy, Gilgamesh's light, Kenshiro's light (before, extra
  hits landed after the punching had stopped, and two one-hit heavies fired on an early swing). The strip commands to look at each
  are in that folder's `reports/HANDBACK_kenshiro_tails.txt` and `reports/HANDBACK_hits.txt`. The same folder holds the Naruto plan.

- **A sentence for every status (`helper-6`, commit `8348d4eb`, 57 files; joins after a content check).** The status data type
  got a `description` field and all 56 statuses got one plain sentence with their real numbers ("Defense down by 12% per stack for
  2 turns; stacks with no limit."). No screen shows the text yet. Check: `tools/godot.sh headless --script
  res://tools/validate_content.gd`.

## 2d. Searched for you

- **Naruto's end-of-Shippuden look: found on Nexus Mods, but the download is your click.** The site's official interface refuses
  downloads for accounts that are not premium. Pictures of the three candidates, side by side:
  `F:\Projects\gameboy\inbox\naruto_shippuden_end\mod_page_pictures.jpg`. The helper's pick is "Naruto (No Headband)" by Hydra
  (https://www.nexusmods.com/narutoultimateninjastorm4/mods/276, file `No Headband Naruto-276-1-0-1671459151.zip`, 1.5 MB): the
  orange and black jacket. Backup: "Naruto and Sasuke Final battle Costume Mod" by akiaki (mods/122, jacket torn away). Third:
  "6Paths Naruto color change" by Xtreme (mods/181, the glowing war form). Steps: open the link, sign in, Files, Manual download,
  save into `F:\Projects\gameboy\inbox\naruto_shippuden_end\`. Nobody could look inside the archives, so the first could turn
  out to be a head change only; then use the backup.
- **FModel for Gojo, Yuji and Sukuna: nothing to open.** The game (Jujutsu Kaisen: Cursed Clash) is not on this PC. Question 1 in
  section 4.

- **Sasuke is not in the game yet (`helper-16`, all committed there, not joined).** His body (the Shinobi Striker model from your
  Downloads) is converted and his own Naruto Storm clips are chosen: a sword combo for the attack, two combos for the skill, a leap
  and slam for the strong skill, two combos for the ultimate. No Chidori, Susanoo or arrow is among the clips. The build sat 43
  minutes waiting for memory at its first Godot step, with about 15 Godot starts still to go, so the helper stopped it. To finish:
  `GODOT_BIN=~/.local/opt/godot/Godot_v4.8-stable_linux.x86_64 tools/storm/hero.sh sasuke` in that folder
  (`pipeline/sasuke/character_state.json` records the finished steps), then checks, a still strip per move and a face picture.

## 3. Not good enough yet, and open warnings

- **The Claude program died at about 20:22 and every helper with it; nothing ran until 21:45.** Linux itself stayed up. The likely
  cause: the C: drive was 100% full at 20:26 (a helper saw it). The graphics-card film tool keeps a copy of the project per work
  folder under `C:\Caches\gameboy-gpu\`; four old copies hold about 18 GB there. Nothing was deleted (the C: drive is yours): see
  question 3 in section 4.
- **Windows had under 1 GB of memory free all evening**, so nothing could use the Windows Godot or the graphics card: the full
  check of main, every film and most pictures. Linux (WSL) keeps its 10 GB even when its programs have ended. Question 4.
- **The main folder's own Godot cache is stale.** Tonight's joins add new data types (`WeightRecipe`, `EnemyGrowthRow`). Godot
  learns such names during an import, and the import on main never got Windows memory. Opening the editor does the import by
  itself; before running the game any other way, run `tools/godot.sh headless --import` in the main folder once.
- Six data joins (sounds, button pictures, hit effects, small items, punch sounds) were read by an Opus audit with scripts: 84
  changed files parse, all 757 sounds and 309 subtitles resolve, every field exists with the right type. Nobody has listened.
- Train's basic is a spur kick but shows the cyan gun spark. Saber's light is one hit, against your rule that lights hit several
  times. Gintoki's basic and heavy start their swing sound twice (older than tonight).
- The open warnings of the last shift still stand: section 3 of `docs/morning/2026-12-31-day-shift.md`.

## 4. Questions and steps for you

Your answers at 19:25 and 22:10 are in `docs/queue.md` (its two top sections). What is left:

1. **The C: drive is nearly full (1.9 GB free at 22:28), and that is almost certainly what killed the session at 20:28.** Linux
   keeps its overflow memory file (swap) and the new fast disk's file on C:. The Linux log shows the fast disk switched off at
   20:21, writes to the swap file failing from 20:24, and the Claude program killed at 20:28 because its memory could not be read
   back. About 13 GB of C: is old project copies the film tool left in `C:\Caches\gameboy-gpu\`. To free it, in PowerShell:
   `Remove-Item -Recurse -Force C:\Caches\gameboy-gpu\check, C:\Caches\gameboy-gpu\helper-12`. They are throwaway copies the film
   tool rebuilds; no saved work is in them. All steps, with how to undo each, are in
   `docs/plans/hardware-bottlenecks-2027-01-01.md`.
2. **The fast disk died with the full C: drive.** The two work folders on it (`fast-1`, `fast-2`) are dead; nothing was in them.
   Repair and re-attach it only after step 1 (steps in the same document). The sign-in task from my earlier question
   (`schtasks /Create /TN "gameboy fast disk" ...`) is only worth making after that.
3. **Windows had no memory for its own Godot all evening**, because Linux (WSL) holds its 10 GB even when idle. The hardware plan
   suggests `memory=8GB` in `.wslconfig`; that is your setting to change, and big Linux checks must then run one at a time.
4. **Gojo, Yuji and Sukuna: five clicks and one install** (you don't own the game; the search is in
   `docs/research/2027-01-01/jjk-asset-sources.md`). Press "Manual Download" on these free Thunderstore pages (no login, 183 MB
   in all) and save the zips in `F:\Projects\gameboy\inbox\jjk_animations\`: https://thunderstore.io/package/kusho/SatoruGojo/ ,
   https://thunderstore.io/package/Marmennz/RyomenSukuna/ , https://thunderstore.io/package/Marmennz/YujiItadori/ ,
   https://thunderstore.io/package/Marmennz/SatoruGojo/ , https://thunderstore.io/package/Marmennz/JujutsuKaisenCore/ . And install
   the free Cursed Clash demo from Steam (https://store.steampowered.com/app/2707170/) **on drive F:**, not C:. Not proven: that
   our tools can open either. The research also found our Gojo body is the teen Gojo, not the adult one.
5. **Naruto (plan written, in `helper-10`, commit `b24d138f`: `pipeline/naruto_shippuden/brief.md`, a kit draft and the source
   list; not joined because unseen data fixes share that folder).** What it found:
   - A base Shippuden body is already on your PC (from the Shinobi Striker game, orange and black jacket, no animations). Picture:
     `\\wsl.localhost\Ubuntu\home\mustafa\gameboy-work\helper-10\reports\naruto_base_body.png` (the WSL distribution name may
     differ on your PC). Animations for it are in `inbox/storm_naruto_last/files/`.
   - The Kurama mod (611) was still downloading at 22:30 (about 11 of 33 MB). What arrived holds the glowing body of his normal
     Kurama form, the animations of the awakening you asked for, and Japanese voices. A separate body for the awakening was not
     seen yet. **Let the download finish.**
   - **The Six Paths mod (1548) has no body in it.** It only changes moves, and its animation files are scrambled. Another download
     with the Six Paths body is needed: a file named `5nrtbod1.xfbin`. Two places to look, both unchecked:
     https://www.nexusmods.com/narutoultimateninjastorm4/mods/181 and https://thunderstore.io/package/Zerneas/NarutoCollection/
   - The game cannot yet do a transformation that lasts some turns and swaps the body; the plan describes the smallest addition
     (its own job, it touches shared code). The helper's draft: the ultimate transforms him for 4 turns with 20% more attack.

## 5. What is running

Nothing of the coordinator's runs after 22:45. The last helpers' work is committed in their work folders, NOT joined (nobody ran
Godot on it), each with a report file the next shift reads first:

| Folder | What | Report file in that folder | Before it joins |
|---|---|---|---|
| `helper-6` | All ten small screen bugs from the screens audit, one commit each: Back from a full squad goes to the hero grid; a refused move says why ("Not enough skill points", "This move is still locked"); no "+0" heal; "Pick 2 more" when a run is started too early; item shop sounds | `reports/HANDBACK_screen_bugs.txt` | the two test commands in it, then the Godot data check |
| `helper-6` | A sentence for every status (commit `8348d4eb`) | `reports/HANDBACK_status_text.txt`; Opus review in `reports/REVIEW_status_text.txt`: all 56 sentences are true to the rules | the Godot data check |
| `helper-8` | Shared effects for enemies: the switch in the three enemy timelines and a colour set for ten enemies (commit `acd790fd`) | `reports/HANDBACK_enemy_effects.txt` | `tools/test.sh res://tests/unit/battle/test_weight_recipes.gd`, then a look |
| `helper-8` | Sound wiring, seven commits: Acheron's and Kafka's ultimate lines start once; one swing on Phainon's heavy, two on Dio's, Gintoki's doubles gone; Jotaro's light and heavy hit with his own punch sounds; Silver Wolf's ultimate hit; Kenshiro's mouth timings. Archer's unplayed lines are left for you to approve (the one-line fix is in the report) | `reports/HANDBACK_sound_wiring.txt` | the Godot data check, then listen (its list of nine things) |
| `helper-15` | The shared effects for 24 more moves (section 2c) | Opus review in `reports/REVIEW_effects_on.txt`: no fault in the branch | a look. It and the enemy effects in `helper-8` both change the same list (`SHEETS` in `tests/unit/battle/test_weight_recipes.gd`): whichever joins second keeps both sides' names |
| `helper-10` | The data fixes of section 2c | Opus review in `reports/REVIEW_data_fixes.txt`: **fix two things first**. (1) Kenshiro's "You are already dead" now cuts his own shout off after half a second, because the game has one voice player; the review gives the fix (start the shout 1.26 seconds before the hit, from the timeline). (2) Two tests fail until `kenshiro_ultimate` is added to that same `SHEETS` list. The hit times and shorter tails were found correct | the two fixes, then a look |

The main folder itself is clean and pushed.

## 6. The fast disk

You ran the six commands of `docs/plans/disk-speed.md` at about 18:50: a 16 GB Linux disk on the C: SSD, at `/mnt/wsl/gbfast`. It
is attached and empty. **Nothing uses it yet.** I started copying three work folders onto it at 18:55 and stopped at 19:10: with
eleven helpers reading the same hard disk, the copy moved 75 MB in nine minutes and stalled everything else (98% of the time lost
waiting for the disk). The half-made copy is removed and the three folders are where they were. The move needs a quiet disk: the
first job after the demo, before any helper starts. After a Windows restart the disk must be attached again with the one command
in that plan.

## 7. Usage

Start, 18:39: 58% of the week used, 33% of the 5-hour window (it resets at 19:40). No usage stop tonight (your words at 18:43).
