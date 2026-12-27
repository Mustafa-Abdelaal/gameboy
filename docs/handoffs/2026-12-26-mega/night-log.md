# Night log, 26 December 2026

> Started 01:35, ended 12:57 on 26 December. The plan is `START.md`, the rules every helper gets are `docs/helper-brief.md`. After a crash: `START.md`, section 6.

## Running now
| Helper | Job | Folder | Agent id |
|---|---|---|---|

## Done
- The full check runs its six short read-only checks three at a time instead of one after another (`9c3255ab`, joined).
- 01:55: the full check PASSED on last evening's combined work, 17.5 minutes. The two old failures are gone.
- Shirou: model converted to three clothed outfits plus weapons (`inbox/shirou/converted/`, pictures in `preview/`), and what the story says about his weapons and magic (`pipeline/shirou/references/lore.md`).
- Skins: a look takes all moves from the hero's main look and can recolour it without a new model file. First recolour: Mydei "Midnight", filmed (`docs/decisions/004-skins-with-a-base.md`).
- Madara's basic (war fan sweep) and light "Great Fire Annihilation" (three fire bursts, all enemies), both filmed in a battle and looked at. Small fault left: his foot slides 16 cm in the basic.
- Gintoki speaks Japanese: 10 lines (8 real game clips of his actor, 2 made by the voice model from his voice), with English subtitles. His heavy was filmed with its line. The bone-posed face has no mouth shape, so his lips stay still.
- Welt, Mydei and Phainon speak Star Rail's Japanese, with new subtitles. 48 more lines for battle moments are saved for six heroes (`docs/research/voice-moments.md`). Still English: Alice and Madara (his are not in the game yet).
- Pick a look: a "look" button on team select and on the Collection screen, remembered in the save, worn in the single battle and in the run. Mash's three outfits can be picked. Pictures: `~/gameboy-work/helper-2-pictures/`.
- Madara's heavy "Ashen Warden: Four Blades": the four-armed ember warrior rises and strikes four times, the last blade three times as hard. Filmed and looked at. Left: Madara is tiny beside the 14 m warrior, a smoke puff lingers. All his moves have proper names now.
- Shirou stands in the game in his school uniform: right size, painted folds, a mouth line, faces that blink, shout, wince and smile. He borrows Mydei's moves until his own are built, and isn't in runs yet.
- Madara's ultimate "Tengai Shinsei" (two meteors, 8 s) and his splash screen. Filmed and looked at. Left: the buttons come back 1.5 s late, black smoke lingers. Next helper takes both.
- Six heroes speak at battle start, turn start (about a third of turns), ultimate ready, weakness break, healed, revived and victory, never two at once (`G51`; settings in `content/presentation/voice_rules.tres`). Nobody has listened yet.
- Mash: her closed hand holds a grip on the shield's back in all outfits, the mark on her hair is gone (hair springs had sagged into the head), the armour's skirt hangs, and shield bubbles are clear enough to see every hero.
- The look switcher was looked at: fine.
- 05:05: full check on everything joined by 04:50: all tests pass; only the numbers-in-code check failed, on three technical numbers (fixed right after).
- Shirou and Archer share the twin blades (drawn in light, break into shards) and the sword field. Shirou's fingers were mapped one joint off, now right. The sword field has only run in a test scene so far.
- Madara speaks Japanese in all four moves, hurt and defeat: 11 of 13 lines are real game recordings, 2 are made by the voice model. His ultimate: the first damage number now shows on the first meteor, the black smoke is gone, the buttons come back about a second sooner (still 0.8 s later than planned). Worth a listen: "katon" may sound like "katan".
- Shirou's four moves are planned from the Unlimited Blade Works story, each with its source (`pipeline/shirou/briefs/Shirou_moves.md`). The owner's kit replaces the plan when it can be read.
- Alice speaks Japanese in all moves (5 of 12 lines are real clips, 7 made by the voice model). Alice, Gintoki and Mash have battle-moment lines too, all real recordings; not yet heard in a played battle. The boss's second phase has its own music, changing on the beat.
- Shirou's basic "Trace On" and light "Trace, Again" (3 hits, his copies break), filmed and looked at. The film tool says no on small points (hand 0.7 to 0.8 m from the enemy, the blade covers it; one foot slides 16 cm).
- 08:11: the full check PASSED, all 8 parts, on everything joined by 07:40.
- Madara's face moves: blink, shout, wince, angry, a small cold smile, and a mouth that follows his Japanese lines. In a normal battle the camera is behind him when he's hit, so the wince hardly shows. Madara is finished.
- Heroes can fight with a second model: a creature that appears in one move and leaves, a companion that stays beside the hero all fight (leaves when the hero falls, comes back on revival), and a companion that does the hitting while the hero stands. Filmed with Gilgamesh as a stand-in beside Archer (`docs/decisions/005-second-models.md`).
- Shirou's heavy "Unbending Strike" (one thrust, the enemy flies back, his blades fall apart), passes the film tool. His light's last blow has bent knees now, and his blades fade as he comes home.
- Mash's basic "Shield Bash" and light "Shield Flurry" on her own movements. Her shield is steered by itself during a move (`content/presentation/weapon_holds/mash.tres`), so its face hits the enemy and never goes through her. The film tool still says no: it measures her hand, not the shield; one foot slides 40 cm at the end of the light.
- One out-of-date test of the move tools fixed (it failed since Phainon's heavy got a new plan on 25 December; the full check does not run those tests).
- Shirou's ultimate "Unlimited Blade Works" (7.8 s, one blow, same damage as before). The film tool says no three times about his warm skin colour in the dawn light. Not measured: how much the sword field costs on the real graphics card (in software drawing a frame takes 28% longer). Rocks from the blow stay on the arena floor for a moment.
- Kenshiro is in the game: his model rebuilt from his original file with his face bones (16 faces), portrait, 940 HP and 145 attack, attacks borrowed from bare-handed heroes. Left: his own moves (feet slide in the borrowed basic and heavy), cloth movement, a picture of him being hit, his own names checked.
- `tools/pipeline/style_compare.sh <hero> compare` ran forever when `original` had not run first, and blocked all heavy jobs twice tonight; it now stops at once and says so.
- Jotaro (Part 4) with Star Platinum: he stands still, the stand goes and hits (basic one punch, light five, heavy an uppercut). Borrowed moves until the owner writes his. All three pass the film tool. Left: his ultimate is borrowed and was not looked at with the stand; no pictures of the menus; no rows in `pipeline/board.json` (owner's unsaved file).
- Mash's heavy "Shield Slam": leap, slam, the ground breaks, her face behind the planted shield; no stun. About 4 s. Left: her fringe covers one eye in the face shot; not filmed in full armour. Trap: `move.sh mash wire` on this form undoes hand edits in `mash_heavy.tres` (camera `mash_slam_leap`, face cues at 16).
- Shirou's full-screen picture (both blades, dawn sky, gears) and his own portrait. Not looked at: the portrait inside the battle bar and the picker.
- Last full check 11:02-11:45: seven of eight parts pass; the tests ran out of time (30 minutes), no test failed. Run again 11:48-12:38 in one part: too slow again. Cause, measured: reloading all of `content/` (F9 in a battle, and three tests) holds 8.4 GB at its peak, because every file is loaded again for each file that points to it and all copies stay in memory. In Linux with room it takes 2 minutes; Windows had 6 to 7 GB free, swapped to disk and took 18. **To fix: `ContentRegistry.reload()` in `game/content/content_registry.gd` should load a shared file once.** Until then, F9 on a full PC can hang for many minutes. The data itself grew only 4% since the morning check.
- The test runner no longer picks three parts when memory only allows one (its guess for three was lower than its measurement for two).
- 12:57: every test has passed on the final version: 91 files in the 11:02 check, the other files one after another in Linux. Together with the seven parts that passed at 11:45 that is the whole full check, but not in one run.

## Decided for you
- Your new line "all voices in Japanese" replaces the English-sounding takes made for Gintoki and Madara. They are not used; new ones come from Japanese clips.
- Shirou now has a model, pictures and a kit link from you, so his full job runs, and not only the half he shares with Archer.
- Shirou's moves get planned from the established story, because his kit link can't be read (see Stuck). They are easy to change once the kit is readable.
- Madara's light does 0.56 of his attack to EVERY enemy (it was 1.68 to one), so the total against three is the same. Against a lone boss his basic (0.95) hits harder. Say so if you want it stronger.
- Madara's heavy has four hits and lasts 4.5 s, longer than your 2 to 4 s for a heavy, because of the four blades. Total damage is unchanged.
- Shirou's plan: he runs to the enemy himself and his blades break; no thrown blades and no flying swords, those are Archer's or belong to his other story version. The heavy ends in a straight thrust, which is our choice.
- Alice's "off we go" became "Well then, off we go!". Gintoki and Mash have no line for breaking an enemy's weakness, no fitting recording.
- Kenshiro: 940 HP, 145 attack; his heavy has three hits, like the movement it borrows. His move names were written from memory. Jotaro: 920 HP, 150 attack, 60 defense, 99 speed; each move opens on his face, then follows Star Platinum.
- Mash's leap in her heavy is 2 m high instead of 3, so she stays in the picture.

## Left over
- Mash's ultimate and her splash screen. Shirou's voice (needs the file under "Stuck"). Voices for Kenshiro and Jotaro.
- Sonic, a dragon as an enemy, a dragon as a summon and as a playable hero: not started.
- Two leftovers from before: lines the heroes say to each other at battle start and when the boss arrives; Mydei's ultimate on the boss (a white flash hides him, his crystals are small).

## Stuck
- **Shirou's kit link** (`chatgpt.com/s/t_6b2e...`) only shows "This response couldn't load", 5 tries. Please share it again or paste the text into `pipeline/shirou/briefs/`.
- **Shirou's voice**: the site with his Japanese clips blocks programs. Open https://sounds.spriters-resource.com/playstation_2/fateunlimitedcodes/asset/442789/ in a browser and save the file in `inbox/shirou/`.

## To know
- The downloaded Shirou pack also holds an undressed body. He is a schoolboy, so it was left out of everything converted. The download itself is untouched.

## To play or listen to
Pictures of tonight you can open: `F:\Projects\gameboy\reports\night_1226\`.
- Madara's four attacks, the heavy and the ultimate first.
- Gintoki's lines, `gintoki_fine` first (cut out of a longer sentence; nobody has listened). Files: `assets/audio/gintoki/voice/`.
- The look switcher: pick Mydei on team select, press "Mydei's look", choose "Midnight". Try mouse and gamepad: only the arrow key was tested.

## Notes
- `START.md` has your own unsaved additions. They are left unsaved, like the four files in its section 7.
