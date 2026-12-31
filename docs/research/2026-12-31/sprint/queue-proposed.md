# The queue (PROPOSED cleaned copy, 31 December 23:5x)

> Read this first: a proposed re-ordering of `docs/queue.md`, written by the queue audit. Nothing here is live until the coordinator copies it over.
> Same rows and wording; regrouped under the four lines of work in priority order, stale states fixed, a new "Godot" column added.
> Every change is listed in `docs/research/2026-12-31/sprint/queue-audit.md`. The rules text at the top of `docs/queue.md` (lines 1 to 84, 365 to 373, 505 to 517) is not repeated here: keep it, minus the stale parts the audit lists.

**States:** READY, RUNNING, IN PROGRESS, BUILT (waits for a join), FOR OWNER, LOCKED, ON HOLD, LATER. **Godot column:** "needs Godot" = the job must start the game engine (tests, pictures, films, imports); "no Godot" = text, data, scripts, downloads or research only; "-" = nothing to build now.
Inside each table: running first, then ready now, then ready after something, then waiting for the owner, then locked.

## 1. The run (the roguelike mode with its shop)

| Item | State | Model | Godot | Needs |
|---|---|---|---|---|
| R13 Seven run faults | RUNNING (`helper-16`) |  | needs Godot | Fix seven faults the scripted run found (numbers, icons, names, faces, labels), with TX1 and R20, plus 2 review faults (hero panel numbers, old saves). Early review 22:45: "fix first, 2 findings" (`docs/research/2026-12-31/review-run-faults-2245.md`), both sent to the helper at 22:46. Done: stills, run tests pass. Notes: `docs/queue-notes/R13.md`, `R13-review.md` |
| R11 Remove placeholders | RUNNING (`helper-11`; tested and reviewed 23:00, verdict fix first: `docs/research/2026-12-31/review-placeholder-removal-2300.md`; a Sonnet helper merges main, fixes the two findings and reruns the battle-rule tests since 23:03) | Sonnet | needs Godot | Remove every mannequin and placeholder hero and enemy. At the join: `pipeline/board.json` keeps only Kafka from the conflict; copy `helper-11/trash/2026-12-31` into main `trash/` before reusing that folder. Notes: `docs/queue-notes/R11.md` |
| R15 Back-row heroes' moves | RUNNING (`helper-2`, since 23:02, after C0 in the same folder) | Opus | needs Godot | Owner: "only support can have special additional moves, backrow characters use moves from their normal kit, either basic/light/heavy/ultimate." Owner 22:50 (wins): "the computer plays them. they use either light or heavy attack (without consuming SP) and have their own energy and use ultimate when it's fully charged" (SP = skill points). My default, the owner can change it: alternate, light first. With H56: `docs/plans/follow-ups-and-back-row.md`. Notes: `docs/queue-notes/R15.md` |
| R16 Weapon shop every run | RUNNING (`helper-10`) | Haiku | needs Godot | In every run (`run.tres`); tests pass. |
| R19 Reachable levels | RUNNING (`helper-10`) | Haiku | needs Godot | Player levels are reachable (`run.tres`). |
| R20 Honest counters | RUNNING (`helper-16`, together with R13) | Sonnet | needs Godot | Honest stop counter and messages (with R13). |
| E2 Tough enemies earlier | BUILT, waits for the boss-balance join (`helper-10`) | Haiku | - | Tough enemies from depth 3. Owner: two stops earlier: "sure". On the boss-balance branch, not joined. Notes: `docs/queue-notes/E2.md` |
| E7 Cannoneer's body or name | BUILT, waits for the boss-balance join (`helper-10`) | Haiku | - | Cannoneer: owner: rename to Silvermane Lieutenant "sure". On the boss-balance branch, not joined. Notes: `docs/queue-notes/E7.md` |
| EC6 Kiana's price | APPROVED, nobody named as building it: coordinator to confirm it is on the boss-balance branch, else READY | Sonnet | - | Owner: "sure and again I'll tweak all of this later". Kiana: 3 to 9 gold. Notes: `docs/queue-notes/EC6.md` |
| EC7 Reward stop pay | APPROVED, nobody named as building it: coordinator to confirm it is on the boss-balance branch, else READY | Sonnet | - | Owner: "sure and again I'll tweak all of this later". Reward stop: 25 gold. Notes: `docs/queue-notes/EC7.md` |
| R14 Click-through run script | READY, when heavy jobs are few |  | needs Godot | Haiku. Scripted run of the game. First check it does not touch the owner's saved run (`user://run_save.json`); keep `~/gameboy-work/check` as it is. |
| T3 Tests: run enemy strength | READY | Sonnet | needs Godot | Boss, hard fights, map layer, enemy count, summons. |
| T4 Tests: run money and saves | READY | Sonnet | needs Godot | Money, map refusals, damaged saves (load as "no save"). |
| R17 Balance bot and levels | READY | Sonnet | needs Godot | The balance bot (simple computer player) plays the level rules (`tools/balance_sim.gd`). |
| R23 Key hints outside small windows | READY | Sonnet | needs Godot | Squad-pick key hints stick out of small windows; `test_run_screens_fit_every_window` passes. Notes: `docs/queue-notes/R23.md` |
| R24 Item shop error line | READY | Sonnet | needs Godot | Item shop prints `p_pattern.is_empty()` (in `_focus`). Check R13 first. Notes: `docs/queue-notes/R24.md` |
| E1 New enemy | READY | Sonnet | needs Godot | "Present Inebriated in Revelry" (already exported). |
| E3 Enemies of any body shape | READY | Opus | needs Godot | Import any body shape; five enemies, four clips each. Notes: `docs/queue-notes/E3.md` |
| E4 Enemy status effects | READY | Sonnet | needs Godot | Enemies use status effects on existing moves (data), tested. |
| E5 Envoy and Warden enemies | READY | Sonnet | needs Godot | Export and bring in Spectral Envoy and Wraith Warden. |
| RD2 Free shop refresh | READY | Sonnet | needs Godot | Stop the free shop refresh exploit. Owner keeps selling at full price, so lowering it is not the way. Notes: `docs/queue-notes/RD2.md` |
| RD3 Save the map with the run | READY | Opus | needs Godot | Save the map and boss with the run; older saves still load. Notes: `docs/queue-notes/RD3.md` |
| RD5 Delete old run later | READY | Sonnet | needs Godot | Delete the old run only when the new one starts. |
| RD6 Retrying a lost fight | READY | Sonnet | needs Godot | Owner decides: keep, one retry, or leaving is a loss. After demo. Notes: `docs/queue-notes/RD6.md` |
| RD7 Stand-in answer | READY | Sonnet | needs Godot | The "who steps in?" answer always counts (test). Low priority. |
| RD8 Refuse wrong run actions | READY | Sonnet | needs Godot | The run's rules refuse wrong actions, one test each. Low priority. |
| RD9 Run hero lists | READY | Sonnet | no Godot | Check every run hero is in the price list, hero list and `starting_roster`. |
| RD10 Boss picture and saves | READY | Sonnet | needs Godot | The boss picture option (`--boss`) leaves the saved run alone. |
| RD11 Play guide | READY | Sonnet | no Godot | Correct the play guide. |
| EC2 Full bench merge buy | READY (approved by the owner) | Sonnet | no Godot | A full bench can buy the copy that merges at once (test). Owner: "sure". Notes: `docs/queue-notes/EC2.md` |
| EC3 Run spec correction | READY | Haiku | no Godot | Correct gold pay and first squad in `docs/specs/04-hub-and-shops.md`. |
| EN3 Enemy move descriptions | READY | Haiku | no Godot to edit; content check later | Plain descriptions for 35 enemy moves that hold developer notes. |
| EN4 Ashen Sweep text | READY | Haiku | no Godot to edit; content check later | Ashen Sweep's text matches what it does (random single target in phase one). Notes: `docs/queue-notes/EN4.md` |
| EN6 Enemy sounds | READY | Sonnet | needs Godot | Own real game sounds for the ten enemies that borrow them. |
| EN7 Overlord hit clip | READY | Sonnet | needs Godot | Overlord gets an ordinary hit clip if his library has one, else say none. Notes: `docs/queue-notes/EN7.md` |
| R18 Enemies grow with the run | READY, after R17 and `helper-10` | Opus | needs Godot | Enemies grow with the run; before and after numbers on the morning page. |
| R22 Hub asks the run rules | READY, after R13 (same screens) | Sonnet | needs Godot | Merge and weapon-bonus rules live only in `game/run`, with a test. |
| E6 Sam as a boss | READY, after E4 | Sonnet | needs Godot | Sam as a fourth boss. |
| E8 More bosses and enemies | READY, later | Sonnet | needs Godot | Yanqing as a fifth boss, Guardian Shadow, "Past Confined and Caged". |
| E9 Swarm King boss | READY, after E3 | Opus | needs Godot | Swarm King boss with its Stings. |
| RD1 Save right after a won fight | READY, after R13 | Sonnet | needs Godot | Save after `finish_battle` in `_show_run_end`, never before it. First give `test_battle_end_screens.gd` its own save file, or it writes over the owner's saved run. Notes: `docs/queue-notes/RD1.md`. Plan: `docs/plans/battle-end-safety.md` |
| RD4 Saves survive hero changes | READY, after R13 | Sonnet | needs Godot | Saves survive hero changes; message if a save can't load. Plan: `docs/plans/battle-end-safety.md` |
| R12 Player levels set team size | FOR OWNER (joined; part RUNNING in `helper-10`) |  | - | Owner: "level 10 we have [1]2 correct, special store gives 2 so you can have 14"; "bond" idea not to be built yet. Boss balance not joined (Flame Reaver target missed). Done: tests, stills, scripted run. Notes: `docs/queue-notes/R12.md` |
| EC5 Level speed | FOR OWNER | Sonnet | - | How fast should levels come? Pick: 6 XP a press. Ours to tweak. Notes: `docs/queue-notes/EC5.md` |
| EC9 Value of merging | FOR OWNER | Sonnet | - | Should merging three copies be worth more or a choice? Pick: leave until the new prices are played. |
| EN1 Boss balance gap | FOR OWNER | Opus | - | Flame Reaver is about 1.6x the other bosses; decide after playing. Notes: `docs/queue-notes/EN1.md` |
| EN2 More enemies on long maps | FOR OWNER (how many) | Haiku | - | More enemies on long maps? Pick: 6, inside R18. Notes: `docs/queue-notes/EN2.md` |
| EN5 New boss phase moves | FOR OWNER | Opus | - | New boss second-phase attacks? Changes how boss fights play. Notes: `docs/queue-notes/EN5.md` |
| EN8 Unused boss and fight | FOR OWNER | Haiku | - | Remove unused boss Time Eater and fight `bog_ambush`, or give them a use. Notes: `docs/queue-notes/EN8.md` |

## 1b. Battle rules the run and the new heroes both need (one helper at a time in `game/combat/`)

| Item | State | Model | Godot | Needs |
|---|---|---|---|---|
| BR11 Turn list ignores the back-row wait | RUNNING (with R15, `helper-2`, since 23:02) | Opus | needs Godot | `game/battle/turn_times.gd` ignores the back-row wait setting. Only matters once the setting stops being 1.0 (R15 makes it 1.5). |
| BR13 Stunned hero's ultimate button still glows | RUNNING (with R15, `helper-2`, since 23:02) | Opus | needs Godot | `game/battle/hero_card.gd:200` (the hero's card at the bottom of the battle screen) checks only health and energy, so a stunned hero's ultimate still looks ready and a click does nothing. Fix: also require "not stunned" and refresh the card when a stun lands or ends. Found by the Opus review of BR1 to BR5. |
| H56 New battle rules for kits | RUNNING (`helper-2`, since 23:02, after C0 in the same folder) | Opus | needs Godot | Battle rules new kits need. Follow-ups with R15, ten steps: `docs/plans/follow-ups-and-back-row.md`. One Opus helper, Opus review before joining. Owner: a follow-up fires straight after its trigger, "makes sense! to give more control over the turn order". Notes: `docs/queue-notes/H56.md` |
| C0 Record today's fights | RUNNING (`helper-2`, since 23:02, first step of the follow-ups build) | Opus | needs Godot | Record a fight that proves new rules change nothing old. Notes: `docs/queue-notes/C0.md` |
| T2 Tests: unchecked battle rules | READY | Sonnet | needs Godot | Waiting enemies, double fall, damage-over-time death, back-row defeat. |
| BH3 Attack clips never loop | READY | Opus | needs Godot | A test proves attacks end; idle still loops. |
| BH6 Fallen message names the hero | READY | Opus | needs Godot | The "has fallen" message names the right hero (test). |
| BH7 Hit effects per hero | READY | Opus | needs Godot | Effect styles instead of the amber gun; Acheron, Kafka first; pictures. |
| BH8 Small battle guards | READY | Opus | needs Godot | Warn once and fight on: empty move list, no body, unknown camera. Notes: `docs/queue-notes/BH8.md` |
| F21 Sword crescent obeys flash limiter | READY, after R13, one `game/battle/` helper | Opus (shared battle code) | needs Godot | The sword crescent effect obeys the flash limiter (keeps flashes under 3 a second, for photosensitive players). Done when Kiana and Raiden Mei are back in `test_impact_frame.gd` and pass. Notes: `docs/queue-notes/F21.md`. Plan: `docs/plans/battle-end-safety.md` |
| F25 Alice's `material is null` lines | READY, after R13, low priority | Sonnet | needs Godot | Harmless lines from her face effect in windowless tests. Low priority, rides with a battle-screen helper. Notes: `docs/queue-notes/F25.md`. Plan: `docs/plans/battle-end-safety.md` |
| T5 Tests: remaining battle rules | READY, after T2 | Haiku | needs Godot | Re-aim, swap refusals, shields, enemy aim, stunned assist. |
| BR12 Balance tester skips the fight's start | READY, after the boss-balance join (that helper is using the tester now) | Sonnet | needs Godot | `tools/balance_sim.gd` (the automatic balance tester) never calls `start()`, so its fights miss first-turn healing and damage. |
| BR7 Boss speed-up timing | READY, after H56 joins (the battle rules folder `game/combat/` is in use until then) | Opus | needs Godot | Also shortens the current wait? Pick: yes. Owner 23:28: agreed. The boss speed-up also shortens the wait already running. |
| BR8 Energy per hit or attack | READY, after H56 joins (the battle rules folder `game/combat/` is in use until then) | Opus | needs Godot | Per hit taken or per attack? Pick: per hit. Owner 23:28: agreed. Energy per hit taken, not per attack. |
| BR9 Supporter's full bar | READY, after H56 joins (the battle rules folder `game/combat/` is in use until then) | Opus | needs Godot | Keep a full bar with nobody to hit? Pick: yes. Owner 23:28: agreed. A supporter keeps a full bar when there is nobody to hit. |
| BR10 Broken and stunned boss | READY, after H56 joins (the battle rules folder `game/combat/` is in use until then) | Opus | needs Godot | Broken and stunned boss loses one turn or two? Pick: one. Owner 23:28: agreed. It loses one turn. |
| BH1 Time limit on battle waits | READY, after R13 | Opus | needs Godot | Waits time out. Test: an endless hit gives one warning and the next turn. Notes: `docs/queue-notes/BH1.md`. Plan: `docs/plans/battle-end-safety.md` |
| BH2 Giving up loses a won fight | READY, after R13 | Opus | needs Godot | Giving up during the winning moment keeps the win, paid once (test). Do with RD1. Notes: `docs/queue-notes/BH2.md`. Plan: `docs/plans/battle-end-safety.md` |
| BH4 Flash limiter for other effects | READY, after R13 | Opus | needs Godot | Other bright effects obey the flash limiter and "flashes off". Do with F21. Notes: `docs/queue-notes/BH4.md`. Plan: `docs/plans/battle-end-safety.md` |
| BH5 F9 developer only | READY, after R13 (do together with RD6: same fix) | Opus | needs Godot | The F9 reload key works only in a developer version. Same fix as part of RD6. Plan: `docs/plans/battle-end-safety.md` |
| H60 Next battle rules after follow-ups | READY, after H56 joins | Opus | needs Godot | Order from the count of which missing rules block the most wanted heroes (`docs/plans/rules-new-kits-need.md`): first "deals or takes more damage" (16 heroes), then damage, shields and heals that grow with health or defense (7), then a hero's own counter (15). One helper at a time on `game/combat/`, Opus review before joining. Build plan written 23:27: `docs/plans/next-battle-rules.md`. Order: (1) deals or takes more damage, about 110 helper turns; (2) damage, heals and shields that grow from health or defense, about 60 turns, does not touch `game/combat/` so it may run beside another rules job; (3) a hero's own counter, about 150 turns, after follow-ups join because it builds on their trigger code. Coordinator's picks on the plan's open choices: a status with no stack limit is written as no limit at all, not as 99 (the owner wants no caps); back-row heroes fill their counter; a defeated hero's counter goes back to its start; Yae's bolt per stored charge is added damage per point; damage over time may grow from defense. |
| C1a Damage status rule | READY, after H56 joins (this is step 1 of H60; build it once) | Opus | needs Godot | Rule: deals or takes more damage; bonuses add up ("ofc"). Notes: `docs/queue-notes/C1a.md` |
| C1b Damage status pictures | READY, after C1a | Sonnet | needs Godot | Screen: pictures for damage dealt and taken. Shared battle code, one helper. |
| C2a Critical buff rule | READY, after C1a | Opus | needs Godot | Rule: critical chance and strength may be raised ("ofc"). Notes: `docs/queue-notes/C2a.md` |
| C2b Critical buff pictures | READY, after C1b and C2a | Sonnet | needs Godot | Screen: pictures for critical buffs. |
| C3 Balance bot damage status | READY, after C1a | Sonnet | needs Godot | Balance bot counts damage dealt and taken. |
| BH9 Battle end safety order | ORDER NOTE, not a job (it orders BH1, BH2, BH5, NV11, RD1, RD4, NV12) | Opus | - | Step 0 first: own save folder for `test_battle_end_screens.gd`. A (Opus, only one in `battle.gd`): lost win, Give up, F9, wait limit. B (Sonnet): the rest. Early slash: fainter, not skipped. Plan: `docs/plans/battle-end-safety.md` |

## 2. More heroes (wanted ones in `docs/roster.md` first)

| Item | State | Model | Godot | Needs |
|---|---|---|---|---|
| H50 Train Heartnet as a hero | IN PROGRESS | Sonnet | needs Godot | Base hero with Boothill's kit, Boothill a skin (`helper-19`). Clips (`docs/research/2026-12-31/train-gun-clips.md`): `Skill11` light, `Skill02` heavy, check stills. Notes: `docs/queue-notes/H50.md`, `H50-2155.md`, `H50-clips.md`. Kit plan written 23:10: `docs/research/2026-12-31/hsr-kits/train.md` (kick as basic, five quick shots as light, one duel-starting shot as heavy, a huge bullet as ultimate; twelve of Boothill's rules have stand-ins until the battle rules exist; wind added beside earth as a weakness he can add) |
| H1 Star Rail heroes | IN PROGRESS | Sonnet for the first hero, then Haiku (`model-onboarder`) | no Godot | One command a hero (`tools/pipeline.sh hsr`), in the owner's order above. Export of eight failed 21:30; redo IN PROGRESS, their imports wait. Notes: `docs/queue-notes/H1.md`, `H1-export.md` |
| H21 Storm heroes in bulk | RUNNING (`helper-12`, `helper-13`) | Sonnet | needs Godot | Minato (Edo Tensei), Hashirama, Sasuke wanted; Iruka and Rin are dropped, so do not build them. Notes: `docs/queue-notes/H21.md` |
| H51 Josuke | RUNNING (since 20:02) | Sonnet | needs Godot | No download. Done when Josuke plays four of his own clips in a battle. Notes: `docs/queue-notes/H51.md` |
| H67 Lancer: two things | RUNNING (since 23:38, Sonnet, no Godot: the owner saved the file at 23:21 as `inbox/lancer_fgo/300100`; a helper opens it as data, into `inbox/lancer_fgo/open/`, and writes what is inside to `docs/research/2026-12-31/lancer-fgo-file.md`. Until its verdict the plan stays: Star Rail body with Dan Heng's spear clips, after the re-export. Sources: `docs/research/2026-12-31/lancer-sources.md`) | Sonnet | no Godot | Owner 22:50: (1) FateViewer (https://katboi01.github.io/FateViewer/) shows him and his attacks play there. (2) He owns Fate/Extella Link but has not downloaded it: "it'll take a while so look online for their assets easier". Searching for those assets and how to get the Fate/Grand Order clips. Nothing found: Star Rail body, Dan Heng's spear attacks. |
| P1 Kiana's weapons | RUNNING (`helper-11`) | Sonnet | needs Godot | Real sword and pistols for Kiana (greatsword joined; pistol at `inbox/kiana/weapons/`, shrink first). R11 waits. Notes: `docs/queue-notes/P1.md` |
| PW6 Mydei's health | BUILT, waits for the boss-balance join (`helper-10`) | Sonnet | - | Mydei health 1000 to 1400: "sure". On the boss-balance branch. Notes: `docs/queue-notes/PW6.md` |
| MF1 Acheron and Kafka icons | READY | Sonnet | no Godot to edit; content check later | Square icon, `portrait` and `portrait_face` for Acheron and Kafka (now a letter square). Done: faces show in menus, run and battle. Notes: `docs/queue-notes/MF1.md` |
| MF3 Unused enemy move names | READY | Sonnet | no Godot to edit; content check later | Remove 21 unused move names from 10 enemy skin files; content check passes. Notes: `docs/queue-notes/MF3.md` |
| MF4 Lost bone maps | READY | Sonnet | no Godot | Rebuild 15 lost bone-matching maps in a folder git saves. Notes: `docs/queue-notes/MF4.md` |
| MF5 Unused content files | READY | Sonnet | no Godot to edit; content check later | Use or set aside unused `content/` files, Gintoki's props first. Notes: `docs/queue-notes/MF5.md` |
| H3 H1 effects, sounds, voices | READY | Sonnet | needs Godot | Effects, real sounds, Japanese voices, after each hero joins. |
| H11 Genshin heroes | READY | Sonnet for the first, then Haiku | needs Godot | Genshin heroes (30 names), after H10. All 19 wanted have kit plans: `docs/research/2026-12-31/genshin-kits/`. Anastasya (the Tsaritsa): support role confirmed by the owner, 22:50, as her plan has it. |
| H55 Genshin name list | READY | Haiku | no Godot | One Genshin name list (`gi_export.py map`, `tools/heavy.sh`, ~85 min). Notes: `docs/queue-notes/H55.md` |
| H58 Roster follow-ups | READY, low priority | Sonnet | no Godot | Check roster and game agree on hidden heroes, and odd entries. Notes: `docs/queue-notes/H58.md` |
| H59 Naruto's default look | READY, with the Storm heroes (H21) | Sonnet | needs Godot | Owner wants Naruto's Shippuden end look as default: "I don't really like his "The Last" look". Notes: `docs/queue-notes/H59.md` |
| H62 Minato, Hashirama numbers | READY, at their import (`helper-12`) | Sonnet | no Godot to edit; content check later | No limit on Minato's speed boosts or Hashirama's slow (owner: no caps). Minato gets the usual energy: 22 basic, 29 light and heavy. |
| H63 Check Yuji and Sukuna models | READY, at their import | Sonnet | no Godot | Was a question for the owner: Yuji's model is from the later story, maybe not school-uniform Yuji; the Sukuna model is labelled "Gojo Vessel". Owner 23:28: no question needed. Use the best complete model we have and the most iconic look; other looks become skins. |
| SV3 Japanese voice pack tool | READY | Sonnet | no Godot | The local Star Rail install. |
| SV6 Splash pictures | READY | Sonnet | no Godot | Needs the pictures downloaded. |
| SV7 Gilgamesh, Phainon sounds | READY | Sonnet | needs Godot | Your ears. From `docs/research/2026-12-31/sounds-voices-effects-plan.md` |
| SV8 Lightning stand-ins | READY | Sonnet | needs Godot | Needs you to accept a stand-in. |
| SV9 Himeko, Jingliu sounds | READY (Himeko); LOCKED (Jingliu) | Sonnet | needs Godot | The hero joined. |
| HR1 Unused voice lines | READY | Sonnet | needs Godot | Raiden Mei, Kiana: connect unused sounds. You listen after. |
| HR2 Spoken lines on moves | READY | Sonnet | needs Godot | Jotaro: basic, light, heavy. Shirou: basic, light. Use lines already cut; if none fits, say so. |
| HR3 Own move sounds | READY | Sonnet | needs Godot | Sounds from the real games only, none made by a script. You listen afterwards. |
| HR4 Kenshiro's voice | READY | Sonnet | needs Godot | Picked (`docs/assets/kenshiro.md`), not in game, not heard. |
| HR5 Camera directions | READY | Sonnet | needs Godot | Basic, light, heavy for new Star Rail heroes, from existing camera work. |
| HR6 Move button pictures | READY | Haiku | needs Godot | Star Rail heroes first; check the button without one. |
| PW2 Kiana's heavy | READY | Sonnet | no Godot to edit; content check later | `content/moves/kiana_heavy.tres` multiplier 0.8 to 1.1. From `docs/research/2026-12-31/hero-power-table.md` |
| PW3 Kiana's attack | READY | Sonnet | no Godot to edit; content check later | `content/characters/kiana.tres` attack 1100 to 300; run the tests. Row A65 (on hold) would set the same number to 150. |
| PW4 Kafka's ultimate | READY | Sonnet | no Godot to edit; content check later | Kafka's ultimate multiplier 1.7 to 2.2. |
| TX9 Filler description | READY | Sonnet | no Godot to edit; content check later | `tools/make_character.gd` gives a new hero the description "A filler character made with tools/make_character.sh." when none is passed. Replace it. |
| MF2 Sonic's Shadow skins | CHECK FIRST: `helper-18` is listed as doing Sonic's two skins; `helper-14` is on hold | Sonnet | needs Godot | Add Shadow and Super Shadow to `sonic.tres` after `work/helper-14` joins. Notes: `docs/queue-notes/MF2.md` |
| H2 H1 kits and data | READY for Silver Wolf (she is being imported in `helper-17`); Blade after the wanted heroes | Sonnet | needs Godot | Silver Wolf is wanted; Blade is "sure", so it waits. Notes: `docs/queue-notes/H2.md` |
| H10 Genshin export route | Run 1 joined; READY for run 2 | Sonnet | needs Godot | Turn Genshin body movement into bone turns (Raiden Shogun). Run 2: Opus. Notes: `docs/queue-notes/H10.md` |
| H52 Jolyne | READY, after H51 | Sonnet | needs Godot | Jolyne with her own moves and Stone Free. Owner 23:28: her anime look is the default; other looks become skins with the same moves. |
| H53 DIO, Giorno, Joseph | READY, after H51 | Sonnet | needs Godot | DIO, Giorno, Joseph, one hero a helper. DIO is wanted; Giorno and Joseph are "sure", so they wait. Notes: `docs/queue-notes/H53.md` |
| H54 Jotaro animations | READY, after H51 | Sonnet | needs Godot | Real clips for Jotaro and Star Platinum; keep present moves until seen. Notes: `docs/queue-notes/H54.md` Owner 23:28: his part 3 anime look is the default; part 4 becomes a skin with the same moves. |
| H65 Train's long black coat | READY, after H50 | Sonnet | needs Godot | A later skin (another look). Owner: "later we'll add the long black coat as skin". |
| SV2 Sonic voices and sounds | CHECK FIRST against L32 (Sonic voices already FOR OWNER) | Sonnet | needs Godot | Nothing first; you listen afterwards. |
| SV4 Kafka sounds | READY, after SV3 (for the voice) | Sonnet | needs Godot | Your ears. From `docs/research/2026-12-31/sounds-voices-effects-plan.md` |
| SV5 Acheron sounds | READY, after SV3 (for the voice) | Sonnet | needs Godot | Your ears. From `docs/research/2026-12-31/sounds-voices-effects-plan.md` |
| SV11 Acheron ultimate effects | READY, later | Opus | needs Godot | Needs the export step run for Acheron. |
| SV12 Wire four heroes' voices | READY (picks doc done 23:35: `docs/research/2026-12-31/voice-picks-four-heroes.md`; needs a free folder and a Godot slot; Jingliu after her join) | Sonnet | needs Godot | Connect the pulled Star Rail voices for Acheron, Kafka, Himeko, Jingliu; needs a work folder. `docs/research/2026-12-31/hsr-voices-and-sounds.md` Pull tools are in `tools/hsr_audio/` (pushed 23:35); the move-settings files they read are kept in `inbox/hsr_exports/_sound_settings/`. Gaps from the picks: no hero has a sound for the light attack (reuse the basic attack's), Kafka's heavy has no line with text, no hit sound for Acheron's heavy or Himeko's basic and ultimate. Subtitles: translate from the Japanese, the game's English is off in places. Owner 23:28: decoding game sounds with `vgmstream-cli` is approved. |
| FV3 Try voice names | CHECK FIRST: the 23:35 voice picks doc may already answer it | Sonnet | no Godot | Table of which hero voice names were found; before SV4, SV5. Notes: `docs/queue-notes/FV3.md` |
| PW8 No caps on stacking | READY, after the boss-balance join | Sonnet | no Godot to edit; content check later | Data only. Shock (3), Crimson Knot (2) and Scorch (2) are still limited by `max_stacks` in `content/statuses/`. Owner: "I don't like capping things as I really love wacky combos". Remove or greatly raise these, then re-run the boss balance numbers. Owner confirmed again at 23:28. |
| TX10 Placeholder text, Kiana | READY, after R11 | Sonnet | needs Godot | After `helper-11` joins: check no hero shows "PLACEHOLDER" text, and apply Kiana's 11 text fixes (`docs/research/2026-12-31/move-text-fixes-ready-to-apply.md`). |
| H20 Naruto Storm route | FOR OWNER (joined) | Sonnet | - | Naruto (The Last) plays his own Storm clips. Notes: `docs/queue-notes/H20.md` |
| SV10 Jotaro, Kiana splashes | FOR OWNER | Haiku | - | From `docs/research/2026-12-31/sounds-voices-effects-plan.md` |
| H22 JoJo route | UMBRELLA, not a job: its work is rows H51 to H54 | Sonnet | - | JoJo route: Josuke, Jotaro's real model and costumes, Star Platinum, Jolyne, Kenshiro. Owner: the downloads are "done (both jotaro part 3 & 4 are together)". Notes: `docs/queue-notes/H22.md` |
| H40 Real moves for heroes | ON HOLD (the owner stopped it; only wanted heroes Kiana and Raiden Mei may resume) | Sonnet | - | Real clips, no hand-typed poses. No new polish for owner's "sure" heroes before wanted ones; Kiana and Raiden Mei are wanted. Notes: `docs/queue-notes/H40.md` |
| H68 Build Endou and Gouenji from their kit plans | LOCKED (models have no clips; nobody is assigned to find moves to borrow) | Sonnet | - | Need borrowed moves. Plans: `docs/research/2026-12-31/hero-kits/endou.md`, `gouenji.md` |
| SV1 Acheron and Kafka icons | CLOSE into MF1 (same job: Acheron and Kafka icons) | Haiku | - | Download from StarRailRes (public Star Rail pictures); check the hero is right. |
| FV8 Blade, Silver Wolf faces and sounds | LOCKED (until they are imported) | Sonnet | - | Done when a screenshot shows their faces and you have listened. Notes: `docs/queue-notes/FV8.md` |
| PW5 Saber's light | ON HOLD (until Saber's kit is worked on) | Sonnet | - | Saber's light three hits (same fix as TX5). Owner: "both can be changed later when working on characters' kits so whatever". Notes: `docs/queue-notes/PW5.md` |
| PW7 Mash draws no attacks | ON HOLD (until her kit is worked on) | Sonnet | - | Mash never draws attacks. Owner: "both can be changed later when working on characters' kits so whatever". |
| TX5 Saber's light hits | ON HOLD (until Saber's kit is worked on) | Sonnet | - | Saber's light hits several times. Owner: "both can be changed later when working on characters' kits so whatever". Notes: `docs/queue-notes/TX5.md` |

## 3. Polish of Welt, Madara and Archer (hit-weight effects first, arenas parked)

| Item | State | Model | Godot | Needs |
|---|---|---|---|---|
| LF23 Hit weight: effects that show energy loading and firing | RUNNING (plan written 23:05, nine steps: `docs/plans/hit-weight-effects.md`; steps 1 to 3 on Archer's light attack in the work folder `check` since 23:08, Sonnet: energy gathers at his hands, a burst when the swords leave, the hit lights the enemy and leaves drifting dots. Step 5, a shared recipe for every hero without hand-made effects, is Opus work in `game/battle/` and waits for LF11 and a free turn there) | Opus | needs Godot | Owner 22:50: "particles and effects that give weight to hits" are a bigger priority than arenas; Star Rail's "really gives it the feeling of energy being loaded and fired". Plan: `docs/plans/hit-weight-effects.md`. Archer's light attack gets it first. Owner 23:28: the plan's three picks are approved. |
| TX2 Signature texts | BUILT, waits for the boss-balance join (`helper-10`) | Sonnet | - | Texts done in TX7. Left: Madara's "Limbo: Border Jail", on the boss-balance branch, not joined. Notes: `docs/queue-notes/TX2.md` |
| G7 Archer heavy one hit | READY (G5 is joined) | Sonnet | needs Godot | Archer's heavy is one hit, same total damage, text and tests. Owner: "sure". |
| G8 Archer button pictures | READY | Sonnet | needs Godot | Archer's light and heavy button pictures look swapped; owner approved. |
| MC1 Madara pack pictures | READY | Sonnet | needs Godot | Pictures of unseen pack clips; MC3, 4, 6, 7 wait. Notes: `docs/queue-notes/MC1.md` |
| MC2 Madara pack sounds | READY | Sonnet | no Godot | Unpack the pack's sound files for the owner to hear. |
| MC5 Madara hit and defeat | READY | Sonnet | needs Godot | Madara hit and defeat: try Star Rail clips, keep the better. |
| MC13 Meteor and fire | READY | Sonnet | needs Godot | Compare meteor and fire pictures; change nothing without a clear win. |
| GW12 Faces and trails | READY | Sonnet | needs Godot | Films of Welt, Archer and Madara basics: check faces and trails. |
| LF1 Benchmark picture set (2.1) | READY to run (script written 22:34; first run needs Godot) | Sonnet | needs Godot | `tools/look_set.sh`; two unchanged runs give the same stills, first `_before` set saved. Pairs share a name, ending `_before`, `_after`. |
| MC3 Real Susanoo | READY, after MC1 | Opus | needs Godot | Half-body Susanoo. Owner: "for Madara I meant swap them if it's already there with ready animations and everything so it won't be much of a hassle". Swap only if model and clips are in his packs; else leave him. Notes: `docs/queue-notes/MC3.md` |
| MC4 Madara entrance | READY, after MC1 | Sonnet | needs Godot | Madara's entrance from the pack's intro clips. |
| MC6 Madara assist | READY, after MC1 | Sonnet | needs Godot | Madara's assist plays the pack's fan counter clips. |
| MC7 Madara basic | READY, after MC1 | Opus | needs Godot | Madara's basic: Storm fan swing. |
| MC8 Madara light | READY, after the fire check is read | Sonnet | needs Godot | Madara's light: wider crouch, less stillness, hem off the floor. |
| MC9 Madara effect sounds | READY, after MC2 | Sonnet | needs Godot | Real effect sounds and death line from the pack. |
| MC11 Madara hand movements | READY, after MC1 and MC3 | Opus | needs Godot | Madara's own hand movements in the heavy. |
| MC12 Madara idle | READY, after MC1 | Opus | needs Godot | Idle: Storm stance, only if pictures beat today's; do before other rebuilds. |
| MC14 Madara "Limbo: Border Jail" | READY, after MC1 (second search 23:00 confirmed: no ready Limbo on this PC or free online) | Opus | needs Godot | No ready Limbo clip: see-through copy of Madara plays his fan swings (`docs/research/2026-12-31/madara-limbo.md`). Owner: "sure, especially if we have ready animations for it then I accept". Notes: `docs/queue-notes/MC14.md`, `MC14-limbo.md`. Owner 22:50: "don't we already have animations ready for it? if not then just pick something from what we actually have animations for or find a mod or link that has the animation we need". A web search for one runs; until it reports, build from his ready fan clips `Swing1`, `Swing3`, `Finisher` on a see-through copy. |
| GW8 Alice, Madara sounds | READY (Madara); Alice's part LATER | Sonnet | needs Godot | Own sounds for Alice and Madara. Alice waits: no polish place (owner, 22:50). |
| GW9 Assist moves | READY (Madara); Alice's part LATER | Sonnet | needs Godot | Own assist and support movements for Madara and Alice. Alice waits: no polish place (owner, 22:50). |
| GW10 Body faults | READY (Welt, Madara); Alice's part LATER | Sonnet | needs Godot | Body faults: Welt's coat and hand, Madara's fan and hair, Alice behind the result panel. Alice waits: no polish place (owner, 22:50). |
| GW11 Voice lines | READY (Madara); Alice's part LATER | Sonnet | needs Godot | Missing voice lines for Madara and Alice, subtitled. Alice waits: no polish place (owner, 22:50). |
| TX8 Texts state no false limit | READY, after TX7 | Sonnet | no Godot to edit; content check later | No move text states a stacking limit the game lacks. Owner: no caps. |
| LF2 Measure frame time (2.2) | READY, after LF1 | Sonnet | needs Godot | Four frame times written down. |
| LF4 Obsidian floor dims in ultimates (2.4) | READY, after LF1; one `game/battle/` helper at a time | Opus | needs Godot | Test: lines fall, then return. |
| LF6 Shadows reach enemies (2.6) | READY, after LF1 (no longer waits for the arenas); one `game/battle/` helper at a time | Opus | needs Godot | Every enemy has a visible shadow. |
| LF7 Feet on the floor (2.7) | READY, after LF6; one `game/battle/` helper at a time | Opus | needs Godot | Feet visibly touch the black floor. |
| LF9 Enemies match hero style (2.9) | READY, after LF7 | Opus | needs Godot | Worst enemy sits near Welt's style. |
| LF11 Trails in shared moves (3.1) | READY, after LF7 | Sonnet | needs Godot | Trail on the swing; none without a weapon. |
| LF12 After the hit (3.2) | READY, after LF11 | Opus | needs Godot | Coat push and fading dust; one film. |
| LF13 Body under light hit (3.4) | READY, after LF7 and LF10 | Sonnet | needs Godot | Sound check passes; you listen. |
| LF14 Swing sound on the swing (3.5) | READY, after LF7; one `game/battle/` helper at a time | Opus | needs Godot | One swing sound, before contact. |
| LF15 Golden four small gaps (3.6) | READY, after LF7 | Opus | needs Godot | Welt's basic freezes; soft hit star. |
| LF16 Obsidian floor reflections (4.1) | READY, later: after LF2, LF7; one `game/battle/` helper at a time | Opus | needs Godot | Faint; under 16.7 ms a frame. |
| LF18 Shockwave on biggest hits (4.3) | READY, later: after LF2 | Opus | needs Godot | Under half a second, covers no face. |
| LF19 Lessons into checks and skills | READY, each after its item | Sonnet | needs Godot | The plan's table "What goes into a skill or a check". |
| G1 Archer heavy close-up | FOR OWNER (joined) | Opus | - | Still wrong: beam's square back edge, paler, smaller face. Notes: `docs/queue-notes/G1.md` |
| G6 Waiting pose per attack | FOR OWNER (joined) | Sonnet | - | Welt and Archer's waiting pose follows the picked attack. Left: enemy hit replaces the pose; Archer's head bends. Notes: `docs/queue-notes/G6.md` |
| G3 Madara's light | FOR OWNER (joined) | Opus | - | Madara's light head and body joined; play one light and judge, and watch Alice's fixed arms. Notes: `docs/queue-notes/G3.md` |
| GW6 Archer heavy finish | FOR OWNER | Opus | - | Archer's heavy beam and face need your film verdict; one hit (G7). Notes: `docs/queue-notes/GW6.md` |
| MO2 Madara hair and cape | FOR OWNER (joined) | Opus | - | Madara's hair, cape and armour physics. |
| MO3 Shared settling, Welt cloth | FOR OWNER (joined) | Opus | - | Settling, blast push, Welt's coat and hair (it rises for 0.2 s). |
| MO4 Breathing layer | FOR OWNER (joined) | Opus | - | Breathing and posture layer with an off switch. |
| MO6 Madara light films | FOR OWNER | Haiku | - | Madara's light in four films, in `reports/morning/2026-12-31-demo/`. Notes: `docs/queue-notes/MO6.md` |
| A17 Welt ultimate | FOR OWNER (both runs joined 29 December) | Opus | - | Welt's ultimate, one flowing event. (folder: helper-2) |
| A18 Madara ultimate | FOR OWNER (both runs joined) | Opus | - | The anime scene, both meteors. |
| A19 Archer heavy | FOR OWNER | Opus | - | Owner, 29 December: he strains too much; it must look like routine, as in Star Rail. Run 2 kept for your comments. Notes: `docs/queue-notes/A19.md` (folder: helper-4) |
| A20 Madara light | FOR OWNER (joined, two runs done) | Opus | - | after A18 (same hero) (folder: helper-2) |
| A21 Archer ultimate | FOR OWNER (both runs joined) | Opus | - | after A19 (same hero) |
| A22 Madara heavy | FOR OWNER (both runs joined) | Opus | - | after A20 (same hero) (folder: helper-2) |
| A7 Madara basic and idles | FOR OWNER (joined, 2 runs) | Opus | - | after A22 (same hero) |
| L17 Welt's mouth moves when he speaks | FOR OWNER | Sonnet | - | after A17's last run (his lines change there) |
| LF3 Rim light in run arenas (2.3) | LATER (arenas are low priority, owner 22:50) | Sonnet | - | Madara's outline reads in all six. |
| LF5 Ground for run arenas (2.5) | LATER (arenas are low priority, owner 22:50) | Opus marsh, Sonnet rest | - | No checkerboard left. |
| LF8 Air and sky in run arenas (2.8) | LATER (arenas are low priority, owner 22:50) | Sonnet | - | Each arena recognisable from a still. |
| LF17 Blurred background close-ups (4.2) | LATER (trial was on Alice, who has no polish place; owner 22:50) | Opus | - | Trial on Alice's ultimate. |

## 4. Game polish (menus, on-screen display)

| Item | State | Model | Godot | Needs |
|---|---|---|---|---|
| P13 Skin picker error | READY | Sonnet | needs Godot | Skin picker prints an error when the game closes; write down the cause and remove it. |
| UX1 Battle boxes overlap | READY | Sonnet | needs Godot | Battle boxes stop covering each other. |
| NV2 Ask before quit | READY (approved: ask first) | Sonnet | needs Godot | Escape or gamepad B on the run hub asks before save and quit. Owner: "sure and again I'll tweak all of this later". Notes: `docs/queue-notes/NV2.md` |
| NV14 Collection headings | READY | Sonnet | needs Godot | Collection: headings before and after transformation. |
| NV15 Long move names | READY | Sonnet | needs Godot | Collection: long move names in full. |
| NV16 Greyed window size | READY | Sonnet | needs Godot | Options: say why window size is greyed out. |
| L23 Drawing speed | READY | Sonnet | needs Godot | Measure battle drawing speed (sharpness, meteors, castle). |
| UX2 Hub main action | READY, after R13 | Opus | needs Godot | Run team screen has one main thing. |
| UX3 Hub board look | READY, after UX2 | Sonnet | needs Godot | Run team board looks like a place. |
| UX4 One button look | READY, after R13 | Sonnet | needs Godot | One look for selection, main button, Back, Close. |
| UX5 Battle bottom strip | READY, after UX1 | Sonnet | needs Godot | Battle bottom strip and turn order readable. |
| UX6 Hero picture framing | READY, after R13's two face faults | Sonnet | needs Godot | Small hero pictures framed the same. |
| UX7 Weapon cards | READY, after R13 | Sonnet | needs Godot | Weapon cards show the real weapon (heavy job). |
| UX8 Hero select | READY, after UX4 | Sonnet | needs Godot | Calmer hero select; squad pick matches. |
| UX9 Shop cards | READY, after UX4 | Sonnet | needs Godot | Shop cards that sell the hero. |
| UX10 End-of-run screen | READY, after UX6 | Sonnet | needs Godot | End-of-run screen feels like an ending. |
| NV5 "Merged!" message | READY, after R13 | Sonnet | needs Godot | "Merged!" message not hidden behind the shop. Notes: `docs/queue-notes/NV5.md` |
| NV6 Reasons on off buttons | READY, after R13 | Sonnet | needs Godot | A reason beside each of four switched-off buttons. |
| NV11 Restart asks first | READY, after R13 | Sonnet | needs Godot | Pause "Restart" asks first, "No" highlighted. Plan: `docs/plans/battle-end-safety.md` |
| NV12 Save load message | READY, after R13 | Sonnet | needs Godot | Say why a saved run cannot load (test); with RD4. Plan: `docs/plans/battle-end-safety.md` |
| NV13 "Stop", not "Node" | READY, after NV9 | Sonnet | needs Godot | Say "Stop", not "Node", in the run and battle. |
| U2 Shared menu look | FOR OWNER (joined 30 Dec, both runs) | Sonnet | - | Shared look and screen transitions. |
| U3 Main menu | FOR OWNER (joined) | Sonnet | - | Main menu; still no hum behind menus, Mash's victory move not shown. |
| U4 Team select | FOR OWNER (joined 31 December) | Sonnet | - | Left: 2 focus tests, unfilmed views, banners, highlight. Notes: `docs/queue-notes/U4.md` |
| U5 Collection | FOR OWNER (joined) | Sonnet | - | Collection screen; overlaps: Weapons tab, big name. |
| U6 Options and pause | FOR OWNER (joined 31 December) | Sonnet | - | Left: two merge conflicts, tests, 1920x1080 film. Notes: `docs/queue-notes/U6.md` |
| U7 Battle display 1 | FOR OWNER (joined) | Sonnet | - | Battle display, first half; name bar covers Mash's title. Notes: `docs/queue-notes/U7.md` |
| U7b Battle display 2 | FOR OWNER (joined 30 Dec) | Sonnet | - | Battle display, second half (win, lose, questions). |
| L21 Splash screens | FOR OWNER (joined) |  | - | Owner: every hero needs one like Welt's. Mash's in game; pick one of Jotaro's three. |
| L25 Battle music loops | FOR OWNER (joined) | Sonnet | - | Battle music loop points: listen. |
| L34 Victory poses | FOR OWNER (joined 30 Dec) | Sonnet | - | the run-in turned out to need its own animation, see L43 |
| L43 Run-in at battle start | FOR OWNER (joined 30 Dec) | Sonnet | - | Welt and Archer run in at battle start. Notes: `docs/queue-notes/L43.md` |

## 5. Tools and setup (only what unblocks the four lines)

| Item | State | Model | Godot | Needs |
|---|---|---|---|---|
| F5 Build commands film on graphics card | IN PROGRESS (written; done after two real films pass) | Sonnet | needs Godot | Build commands film on the graphics card; joins after two real films pass. |
| F7 In-between movement made by code | IN PROGRESS (joined; done after before and after films) | Opus | needs Godot | Smoother in-between movement; NOT done until before and after films. Notes: `docs/queue-notes/F7.md` |
| F13 One command to join and push | IN PROGRESS (written, needs one real join) | Sonnet | no Godot | `tools/join.sh`, committed; a dry run on `check` printed "WOULD JOIN check". Done: one real join. Notes: `docs/queue-notes/F13.md` |
| F23 Film copies on the SSD | IN PROGRESS (`helper-6`, since 21:30) | Sonnet | needs Godot | Put the film copies on the fast C: drive (`CAPTURE_GPU_DIR`). |
| F24 Films wait for a stuck disk | IN PROGRESS (`helper-6`, since 21:30) | Sonnet | needs Godot | Films wait on a stuck disk; a test loads in about a minute. Notes: `docs/queue-notes/F24.md` |
| MEM1 Load content only when asked | RUNNING (`helper-15`, since 18:55) | Sonnet | needs Godot | Peak memory before and after; full tests pass. Notes: `docs/queue-notes/MEM1.md` |
| F22 Film recorder at normal priority | READY |  | needs Godot | Film recorder at normal priority in Windows; one real film passes. Notes: `docs/queue-notes/F22.md` |
| F9 Per-hero camera and sound lists | READY | Opus | needs Godot | One camera and sound file per hero. Until joined, join hero work one at a time. Notes: `docs/queue-notes/F9.md` |
| F12 Work folders share game files | READY, start when the Godot line is shorter | Opus | needs Godot | Measured 31 December (`docs/research/2026-12-31/godot-cache-on-ssd.md`): all of Linux sits on the slow hard disk (`F:\WSL\Ubuntu\ext4.vhdx`); reading the same 301 MB took 75 to 183 s from it and 6 to 8 s from C:; one helper's Godot cache is 2.8 GB, nearly all identical in every folder. Pick: all folders share one copy by hard links (one file on disk that shows up in several folders), after a 10-minute safety test. Trap: `tools/capture_mirror.sh` and `tools/worktree.sh` copy with `rsync -rt`, which silently skips a linked `.godot/imported` folder. Write down before and after times. Notes: `docs/queue-notes/F12.md` |
| F19 No-numbers check covers the run | READY | Sonnet | no Godot | `tools/check_magic_numbers.sh` also covers `game/run`, `game/meta`. |
| F27 Trial of wait_for.sh | READY, next two Godot helpers | Sonnet | no Godot | Put `tools/wait_for.sh` in their briefs: a helper waits for its queued job inside its turn. |
| WF1 Use main folder's memory guard | READY | Sonnet | no Godot | Brief and shift manuals point helpers at main's `tools/heavy.sh`. Notes: `docs/queue-notes/WF1.md` |
| WF2 Memory asks for import scripts | READY | Sonnet | no Godot | Right memory figures for hero imports; log "busy" turns (test). Notes: `docs/queue-notes/WF2.md` |
| WF7 New hero touches no shared list | READY | Sonnet | needs Godot | Adding a hero touches no shared doc list or test. |
| WF10 Old work folders | READY, coordinator | Sonnet | no Godot | Join or write off five old helper folders, saying why any stays. |
| WF11 Next shift handoff | READY, coordinator | Sonnet | no Godot | Owner's files, a small edit: the next shift handoff says what the night manual says (ten helpers, cheapest competent model). Notes: `docs/queue-notes/WF11.md` |
| MEM3 Memory pool setting | READY | Haiku | needs Godot | Try `MALLOC_ARENA_MAX=2`; keep only if it saves over 100 MB. |
| MEM4 Compressed hero pictures | READY for the trial, FOR OWNER to keep | Opus | needs Godot | Measure memory; side-by-side stills of the golden four. Notes: `docs/queue-notes/MEM4.md` |
| L27 Stale pages | READY | Sonnet | no Godot | Update stale pages (STATE, move plans), with L46 and R21, last. Notes: `docs/queue-notes/L27.md` |
| F10 Try vork for effect clips | READY, after the demo |  | needs Godot | Try vork (3D program) for smoke clips. Read its install script before running it. Notes: `docs/queue-notes/F10.md` |
| F14 Memory guard watches the disk | READY, after F11 | Opus | needs Godot | Memory guard waits on a stuck disk; limit in `tools/heavy.sh`. Notes: `docs/queue-notes/F14.md` |
| F16 Scripts set their own settings | READY, after F11 | Sonnet | no Godot | Scripts set their own settings and guard each Godot start. |
| F20 Content check: description numbers | READY, after the demo | Sonnet | needs Godot | Content check fails if a duration changes without its description text. |
| WF4 Safe catch-up for helper folders | READY, after F13 | Sonnet | no Godot | `tools/worktree.sh catchup` takes in main, stopping on a clash. Notes: `docs/queue-notes/WF4.md` |
| WF8 One run data file per hero | READY, after today's hero work is joined | Sonnet | needs Godot | One run data file per hero; two heroes join without a clash. |
| MEM2 Tests load fewer files | READY, after MEM1 | Sonnet | needs Godot | Measure the rule tests' peak memory before and after. |
| MEM5 Data files hold model paths | FOR OWNER | Opus | - | Load models when needed. Large; decide after MEM1, MEM2. |
| SW2 Films not finishing | CLOSE into F23 and F24 (same work; its done-check "one film finishes" moves to F24) | Opus | - | Disk overload stopped films (F23, F24 fix it). Done: a film finishes. Notes: `docs/queue-notes/SW2.md` |
| SW3 Watch new moves on film | LOCKED (until SW2) | Sonnet | - | Watch the new moves of Acheron, Kafka, Welt and Alice (16 films). Notes: `docs/queue-notes/SW3.md` |

## 6. Older heroes and old lanes (nothing to build: waiting for the owner, or locked)

| Item | State | Model | Godot | Needs |
|---|---|---|---|---|
| A25 Jotaro ultimate | FOR OWNER (both runs joined) | Opus | - | Left: a T-pose in one rehearsal picture, subtitle overlap. Notes: `docs/queue-notes/A25.md` |
| A28 Shirou light | FOR OWNER (both rounds joined 30 Dec) | Opus | - | Film `shirou_light.mp4`; cut smaller than the anime's, hits feel light. Notes: `docs/queue-notes/A28.md` |
| M11 Kenshiro hair bones | FOR OWNER | Opus | - | Kenshiro's hair bones joined; his light still flings hair (`top_speed`). |
| M14 Raiden Mei model | FOR OWNER | Sonnet | - | Raiden Mei's new model and Acheron skin: pictures in the morning folder. Notes: `docs/queue-notes/M14.md` |
| M16 Sonic face and waiting | FOR OWNER (joined) | Sonnet | - | Sonic's face and waiting clips: watch `sonic_waiting.mp4` (clasped or crossed arms?). |
| M17 Shadow models | FOR OWNER (joined 30 Dec) | Sonnet | - | Shadow from the fan game model. Left: Super Shadow flat yellow. Notes: `docs/queue-notes/M17.md` |
| M18 Raiden Mei dragon | FOR OWNER (one download) | Sonnet | - | Raiden Mei's dragon needs one download behind a login (RoboWyvern, sketchfab.com). Notes: `docs/queue-notes/M18.md` |
| L20 Alice's notes | FOR OWNER (joined, listen to it) | Sonnet | - | Alice: owner's three notes; last line louder. Listen. |
| L22 Unheard sounds | FOR OWNER (joined, listen to it) | Sonnet | - | Sounds nobody has heard: listen. |
| L31 Shirou voice | FOR OWNER (joined) | Sonnet | - | Shirou's Japanese voice: nobody has listened. |
| L32 Sonic voice | FOR OWNER | Sonnet | - | Sonic voices and sounds: listen. |
| L36 Raiden Mei voice | FOR OWNER (listen) | Sonnet | - | Raiden Mei's voice lines: listen. |
| L39 Kurama voice | FOR OWNER | Sonnet | - | Kurama's voice lines: listen to `assets/audio/kurama/voice/`. |
| L40 Team-only voice lines | FOR OWNER (joined 31 December, f4f5c14d) | Sonnet | - | Listen to three lines. Also: end panel weapon name; "Give up" bug. Notes: `docs/queue-notes/L40.md` |
| L41 Kiana voice | FOR OWNER (joined) | Sonnet | - | Kiana's voice lines: listen to the five. |
| L35 Alice stun | FOR OWNER (joined) | Sonnet | - | Alice stun and get-up from a woman's clips. |
| A6 Flame Reaver attack | FOR OWNER (both runs joined) | Opus | - | after T1, so it can be filmed (folder: helper-3) |
| A8 Jotaro basic | FOR OWNER (both runs joined) | | Opus | - |  |
| A9 Mash basic, light | FOR OWNER (both runs joined) | Opus | - |  |
| A23 Mash ultimate | FOR OWNER (joined, 2 runs) | Opus | - | Your design, FGO order, new wall and gate. |
| A24 Mash heavy | FOR OWNER (joined, 2 runs) | Opus | - | Your design: a wave of shields over the party. |
| A10 Shirou pipe basics | FOR OWNER (both runs joined) | Opus | - |  |
| M9 Shirou flower shield | FOR OWNER (both runs joined) | Opus | - | after M8 |
| M10 Mash wall and gate | FOR OWNER (both runs joined) | Opus | - | after M9 |
| L19 Shirou's own music in battle | FOR OWNER (joined, listen to it) | Sonnet | - | started beside L18, no shared files (folder: helper-5) |
| MO7 Motion layers for others | LOCKED (four main heroes only) | Sonnet | - | Only the four main heroes get polish. Alice's braids not joined. Notes: `docs/queue-notes/MO7.md` |
| M11b Shirou, Jotaro hair bones | LOCKED | Opus | - | Hair and cloth bones for Shirou, then Jotaro's hair. Notes: `docs/queue-notes/M11b.md` |
| M19 Shogun body | LOCKED | Opus | - | Raiden Shogun's body: run 1 in `helper-3` not joined; content check fails on her face file. Notes: `docs/queue-notes/M19.md` |
| M20 Shogun weapons | LOCKED | Sonnet | - | Raiden Shogun's polearm and sword. |
| M21 Signora body | LOCKED | Sonnet | - | La Signora's body, cloak, hair, face. |
| L42 Shogun voice | LOCKED | Sonnet | - | Raiden Shogun's voice lines, after A72. |
| M5 Arenas | LATER (low priority, owner 22:50: hit effects come first) | | | - | Files in `inbox/arenas/`, one folder each, with a line on the mood. Free downloads found for all six: `docs/research/2026-12-31/arena-models.md` (you would click each) |
| M6 Dragon or other creatures | LOCKED | | | - | A written spec |
| M7 Shirou's Heaven's Feel arm, Jotaro's Part 3 look | LOCKED | | | - | Your go-ahead (and a model) |
| A26 to A86 (not A28): hand-made moves for older heroes, 60 rows | LOCKED until the owner says resume | Opus | - | Titles as in `docs/queue.md` lines 394 to 454; notes in `docs/queue-notes/`. |

## Rows without a code (kept as they are)

- line 44: Run faults seen in the pictures / FOR OWNER (joined 31 December 17:41, `3f858ff9`) / Enemy faces in turn order, "Merged!" over name tags, Welt's cane called a sword, Sonic's shop card, sell by dropping. Selling now pays full price. Notes: `docs/queue-notes/run-faults-seen.md`
- line 554: Kenshiro's kit and moves, Gintoki's kit / see K4, K5 at the top (30 December: helpers write the kits) / | / 
- line 555: Sonic, Kurama / see K3, K6 at the top / | / 
- line 556: Element effects and team tag bonuses / LOCKED / | / You ask for it
- line 557: Balance / LOCKED / | / You say what to change, or "balance it"
- line 558: Run and shop / see the R rows at the top (31 December: the owner lifted the freeze) / | / 
- line 559: Back row, support, endless / no rows yet (31 December: nothing is frozen any more) / | / You ask for it

## Taken out: move these to `docs/queue-done.md`

- BR1 Damage over time breaks boss charge (DONE (in the game since 22:55, join `36a76993`; an Opus review said sa)
- BR2 Status ticks once per turn (DONE (in the game since 22:55, join `36a76993`; an Opus review said sa)
- BR3 One-turn stun (DONE (in the game since 22:55, join `36a76993`; an Opus review said sa)
- BR4 Rules refuse wrong requests (DONE (in the game since 22:55, join `36a76993`; an Opus review said sa)
- BR5 New wave's first fighter (DONE (in the game since 22:55, join `36a76993`; an Opus review said sa)
- R25 Back-row questions (CLOSED (answered 22:50, built by R15))
- LF22 Late-sound check in the full check (DONE 22:41 (not yet run inside a full check))
- LF20 Three look questions (CLOSED (answered 22:50))
