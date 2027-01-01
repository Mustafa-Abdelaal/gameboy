# Roster: every hero, how far along, and how hard

States checked against the game's data on 1 January 2027 at 13:38.

> **Read this first.** One row per hero, with where it stands and how much work is left.
> Mark the last column: `W` = want it built, `S` = "yeah sure" (only after every `W` is done), `X` = don't want.
> Already filled in from what you said: Train Heartnet `W`, Kushina `X`. Written 31 December 2026, about 21:00.

## How hard is it (the Readiness column)

- **Ready-made:** we have the model and its own animations from the same game, in a format our import command already reads. About one command plus a kit. Quick.
- **Some fitting:** model and animations exist, but need converting or a few known fixes.
- **Stitching:** we have a model but no animations of its own, so moves are borrowed from another character or built by hand. Slow, more can go wrong.
- **From scratch:** no usable model yet. It must be found, or made from another model.
- **not checked:** nobody has looked closely enough to say.

For heroes already in the game, the label says what they are built on, so how hard further work on them will be.

## Words used here

- **Model:** the 3D body. **Skeleton:** the bones inside a model that animations move.
- **Animation** (or **clip**): one saved movement, such as a punch. **Own** clips come from that hero's own game.
- **Kit:** the hero's moves and their numbers. The four main moves are basic, light, heavy and ultimate (the big one).
- **Skin:** a different look for the same hero.
- **In the run:** the run (the main mode, a map of fights with a shop) can offer this hero. **Hidden:** the hero's files are in the game but the game does not offer it yet (Silver Wolf and Train are a partial exception, explained under the hidden table).
- **Effects:** the flashes, trails and bursts drawn on top of a move.
- **Camera:** written directions for how the view moves during a move.
- **Import:** turning a game's files into something our game can load.

The old stand-in heroes (ashbrand, brann, dax, garrow, liora, mora, orrin, tamsin, vexa, zephyra) have been removed and are not listed.

## In the game and in the run

The four you picked for polish are Welt, Madara, Archer and Alice.

### Honkai: Star Rail (HSR)

| Hero | From | Where it stands | What we have | Readiness | Biggest known problem | Your mark |
|---|---|---|---|---|---|---|
| Welt | HSR | 4 moves, voice, camera; polish hero | Model, own clips, cane, voice | Ready-made | none known (the light attack's text now matches what it does) | W |
| Archer | HSR (Fate crossover) | 4 moves, voice, camera; polish hero | Model, own clips, bow, voice | Ready-made | Basic and light share one clip | W |
| Saber | HSR (Fate crossover) | 4 moves, voice; basic has no camera | Model, own clips, sword, voice | Ready-made | Light is one hit | W |
| Mydei | HSR | 4 moves, voice, camera | Model, own clips, voice | Ready-made | Takes too much damage (fix under way) | W |
| Phainon | HSR | 4 moves, voice, move sounds; camera on 2 | Model, own clips, weapon, voice, move sounds | Ready-made | none known | W |
| Gilgamesh | HSR (Fate crossover) | 4 moves, voice, move sounds; camera on 1 | Model, own clips, weapon, voice, move sounds | Ready-made | none known | W |
| Acheron | HSR | Real kit, icon, voice and move sounds in | Model, own clips, weapon, voice, sounds | Ready-made | Some animations turn joints too fast or too far, so the ready check (our automatic movement test) still fails | W |
| Kafka | HSR | Real kit, voice and move sounds in | Model, own clips, weapon, voice, sounds | Ready-made | Body parts bend or turn too far in some moves; her damage shows before the big slash (not re-checked) | W |
| Himeko | HSR | Real kit, voice and move sounds in | Model, own clips, voice, sounds; her big cannon left out | Ready-made | Light (4.75 s) and heavy (4 s, with a 3 s held pose) are slow; the ultimate's second strike is cut off | W |
| Jingliu | Honkai: Star Rail | In the game and in the run, with voice | Model, own clips, voice, move sounds | Ready-made | none known (not watched for this check) |  |

### Other games and series

| Hero | From | Where it stands | What we have | Readiness | Biggest known problem | Your mark |
|---|---|---|---|---|---|---|
| Madara | Naruto | 4 moves, voice, camera; polish hero | Model, fan weapon, voice; hand-built and borrowed moves, some from a mod pack | Stitching | Light attack's fire not checked against the body | W |
| Shisui | Naruto Storm | In the game and in the run; no voice or sounds | Model, own clips | Ready-made | 3 body-motion warnings from the game's own clips (not re-checked); no voice or sounds |  |
| Minato (Edo Tensei) | Naruto Storm | In the game and in the run; no voice or sounds | Model, own clips | Ready-made | No Rasengan ball or chakra effects; looks pale in his orange ultimate; partly leaves the left edge; ready check (our automatic movement test) fails | W |
| Hashirama | Naruto Storm | In the game and in the run; no voice or sounds | Model, own clips | Ready-made | No wood effects; no voice or sounds; pale eyes; leaps almost out of view once | W |
| Jotaro | JoJo | 4 moves and his Stand; voice | Model, Stand, real JoJo clips on idle and all four moves, black uniform as default look, voice, hit sounds | Some fitting | none known (not watched for this check) | W |
| Alice | Genshin Impact | 4 moves, voice, camera; polish hero | Model, hand-made moves, voice | Stitching | Every new move is made by hand | S |
| Mash | Fate/Grand Order | 4 moves, voice, camera, 4 skins | Model, shield, voice; hand-made and borrowed moves | Stitching | Never draws enemy attacks to herself | S |
| Shirou | Fate | All moves, voice on ultimate, camera | Model, hand-made and borrowed moves, voice | Stitching | Basic and light have no spoken line | W |
| Gintoki | Gintama | 4 moves, voice, camera | Model, voice; moves built from HSR clips | Stitching | No move sounds of his own; no assist or support skill | S |
| Kiana | Honkai Impact | 4 very simple moves; no camera | Model, 3 looks, some voice; simple script-made moves | Stitching | Every move is a placeholder | W |
| Raiden Mei | Honkai Impact | 1 of 4 moves is hers; no camera; voice on heavy and ultimate | Model, 3 looks, voice, move sounds borrowed from Acheron; free stock clips | Stitching | Better moves half done, not in the game | W |
| Sonic | Sonic | Playable with 4 skins; moves are stand-ins | Model, recordings (connected); no own moves | Stitching | Ultimate is weak; you set him to low priority | S |
| Kenshiro | Fist of the North Star | Playable with borrowed moves; no voice or camera | Model, a better one downloaded; voice picked, not in | Stitching | Borrowed moves look wrong in places (joints, floor) | S |

## In the game but hidden

Silver Wolf and Train are kept out of the run, but the team-select screen still offers them.

| Hero | From | Where it stands | What we have | Readiness | Still missing before it can be shown | Your mark |
|---|---|---|---|---|---|---|
| Naruto (The Last) | Naruto Storm | Hidden; plays his own moves | Model, own clips, icon | Ready-made | Voice, sounds, camera and a place in the run's shop; the Shippuden-end look you want is not in our files, so it needs a download from you (`H59`) | W/S (I don't really like his "The Last" look but I really love his shippuden EOS look which is basically him at the beginning of his final fight with Sasuke before losing the arm) |
| Naruto (Hokage), a skin for Naruto | Naruto Storm | In, as a second look for the hidden Naruto | Model, own clips | Ready-made | Shows when Naruto does; one ultimate picture has him off screen |  |
| Kurama | Naruto | Hidden; body, four written moves, voice and move sounds in | Model, standing pose, voice cuts, sounds; no attack movements | Stitching | Movements for his four attacks (his skin names only a standing pose) | W |
| Jiraiya (Sage Mode) | Naruto Storm | Hidden; built, with head picture | Model, own clips | Ready-made | A place in the run's shop and a passing ready check (two clips bend joints too far); no voice or sounds (`H21d`) |  |
| Josuke with Crazy Diamond | JoJo | Hidden; built, with portrait | Model, Stand, own clips | Some fitting | His ultimate fails the movement check (foot sinks, hand too fast); no voice or sounds; his defeat clip is borrowed from Mydei (`H51`) |  |
| Jolyne with Stone Free | JoJo | Hidden; all four moves built | Model, Stand, own clips | Some fitting | A patch in her blonde fringe, sounds, and some hit times set by hand (`H52`) | W |
| DIO with The World | JoJo | Hidden; built | Model, Stand, own clips | Some fitting | No road roller or knives, the Stand's punch does not read clearly from behind, no voice or sounds, and the ready check fails (`H53`) | W |
| Giorno with Gold Experience | JoJo | Hidden; built, never watched | Model, Stand, own clips | Some fitting | Voice, sounds, the Requiem model and the animals he creates; his ultimate uses a simple one-turn stun for now (`H53`) | S |
| Joseph (young) | JoJo | Hidden; built, never watched | Model, own clips; he has no Stand | Some fitting | Clackers, tommy gun, scarf and hair movement, sounds, and a check of a possible jump where two clips join in the ultimate (`H53`) | S |
| Silver Wolf | HSR | Hidden; built on stand-in rules | Model, own clips, portrait | Ready-made | A place in the run's shop; her heavy gun points sideways, her ultimate is only a standing pose, no voice or sounds (`H2`) | W |
| Train Heartnet, with Boothill as his skin | Black Cat (body and moves from HSR) | Hidden; wears Boothill's body by default | Boothill's kit and clips, his gun Hades, and a second look (a redressed HSR body in a blue jacket) that is not the default | From scratch | Your choice of default look, spiky hair, a gun that shows properly, voice, sounds and a place in the run's shop (`H50`) | W |

- Train Heartnet: no ready 3D model of him was found online, so his body is made from the closest model we have. Boothill's whole kit and animations become his (`H50`).

## Being built now

| Hero | From | Where it stands | What we have | Readiness | Biggest known problem | Your mark |
|---|---|---|---|---|---|---|
| Mecha-Naruto | Naruto Storm | Half done and stopped: model and move plan only, not in the game | Model, own clips | Ready-made | Moves and everything after them (`H21e`) |  |

## Files are here, not started

"Files are here" means a download in `inbox/`, or the HSR game installed on this PC (one command exports from it).

### Naruto Storm

| Hero | From | Where it stands | What we have | Readiness | Biggest known problem | Your mark |
|---|---|---|---|---|---|---|
| Sasuke | Naruto Storm | Not started | Pack holds his punch-chain clips and settings only; no body file. A free mod pack with him was found online, not downloaded | From scratch | No body model (`bod1`, the pack's body file, is missing) | W |
| Tsunade | Naruto Storm | Not started | Pack holds only settings and a small sound list; no body, no clips. A free mod pack with her was found online, not downloaded | From scratch | No body model | S |
| Kakashi (teen) | Naruto Storm | Not started | Pack holds only settings and a small sound list; no body, no clips. A free mod pack with a Kakashi was found online (teen or adult not checked) | From scratch | No body model | S |
| Hanabi | Naruto Storm | Not started | Pack holds only settings files; no body, no clips | From scratch | No body model | S |
| Obito (teen) | Naruto Storm | Not started | Pack holds only settings and a small sound list; no body, no clips. A free mod pack with an Obito was found online (teen or adult not checked) | From scratch | No body model | S |

### Honkai: Star Rail

| Hero | From | Where it stands | What we have | Readiness | Biggest known problem | Your mark |
|---|---|---|---|---|---|---|
| Blade | HSR | Exported, waiting for a free place | Model and own clips exported | Ready-made | Full kit still needs rules: paying health, a changed state for a few turns, hitting neighbours | S |
| Blade, second version | HSR | Not started | In the installed game: model, own clips | Ready-made | Full kit needs new battle rules | S |
| Silver Wolf, second version | HSR | Not started | In the installed game: model, own clips | Ready-made | Full kit needs new battle rules | W |
| Anaxa | HSR | Files exported, waiting to be imported | Model and own clips exported | Ready-made | Full kit still needs rules: adding a weakness, hits that bounce | W |
| Black Swan | HSR | Not started | In the installed game: model, own clips | Ready-made | Full kit needs new battle rules | S |
| Bronya | HSR | Files exported, waiting to be imported | Model and own clips exported | Ready-made | Full kit still needs rules: an ally acting again at once, stronger critical hits (the damage boost is built) | W |
| Cyrene | HSR | Files exported, waiting to be imported | Model and own clips exported | Ready-made | Full kit still needs rules: summoning, firing allies' ultimates | W |
| Feixiao | HSR | Not started | In the installed game: model, own clips | Ready-made | Full kit needs new battle rules | S |
| Fu Xuan | HSR | Files exported, waiting to be imported | Model and own clips exported | Ready-made | Full kit needs rules: taking allies' damage, an always-on extra | W |
| Himeko, Nova form | HSR | Files exported, waiting to be imported | Model and own clips exported | Ready-made | Full kit still needs rules: summoning, an extra button for an ally | W |
| Jing Yuan | HSR | Files exported, waiting to be imported | Model and own clips exported | Ready-made | Full kit still needs summoning (counters and follow-up attacks are built) | W |
| Rin Tohsaka | HSR | Files exported, waiting to be imported | Model and own clips exported | Ready-made | Main rules now built (taking more damage, counter, follow-up attack); random effects and two-hero moves are not | W |
| Lancer | HSR | Not started | Body ready; attacks must be borrowed (Dan Heng's spear clips) | medium | No attack clips of his own; full kit needs rules: blocking healing, surviving death (`H67`) | W |

- "Rules" are things the game must be able to do for a kit. Now built: dealing or taking more damage, damage that grows from health or defense, a hero's own counter, follow-up attacks and the back row. A stand-in works for the rest until they are built (`H56`).
- HSR export gives models and clips only. Voices, icons and effects are a second step.

### Jujutsu Kaisen

| Hero | From | Where it stands | What we have | Readiness | Biggest known problem | Your mark |
|---|---|---|---|---|---|---|
| Gojo | Jujutsu Kaisen | Body test done | Model converts; no moves, no face movement | Stitching | No animations; colours partly missing | W |
| Yuji Itadori | Jujutsu Kaisen | Not started | Model; a few tag-move clips we can't read yet | Stitching | Model not looked at | W |
| Sukuna | Jujutsu Kaisen | Not started | Model; same | Stitching | Model not looked at | W |
| Megumi | Jujutsu Kaisen | Not started | Model; same | Stitching | Model not looked at | S |
| Toji | Jujutsu Kaisen | Not started | Model; same | Stitching | Model not looked at | W |

### Genshin Impact

| Hero | From | Where it stands | What we have | Readiness | Biggest known problem | Your mark |
|---|---|---|---|---|---|---|
| Raiden Shogun | Genshin Impact | First test half done (on hold) | Model, own clips taken out, voice cuts | Some fitting | Clips need a converter we still have to write | W |
| La Signora | Genshin Impact | Planned, on hold | Model, voice cuts; no move clips | Stitching | Every move built by hand | W |

### Other downloads

| Hero | From | Where it stands | What we have | Readiness | Biggest known problem | Your mark |
|---|---|---|---|---|---|---|
| Endou | Inazuma Eleven | Not started | `mark.fbx` and `ev60_01020out.fbx` (common 3D model files, under 0.4 MB each), a `Majin.blend` (Blender file), pictures; no separate clip files seen | Stitching: `mark.fbx` is a T-pose body (arms straight out, the resting pose) with 28 bones and no moves, so it needs moves borrowed from another hero. Textures (the pictures painted on the body) sit beside it, but their file names differ in upper and lower case. `ev60_01020out.fbx` is his Majin spirit, with no bones; `Majin.blend` not opened | No clip files seen, so Stitching at best | W |
| Gouenji (Axel Blaze) | Inazuma Eleven | Not started | One 0.3 MB `axel_blaze.glb` (the 3D file our game reads); no separate clip files | Stitching: a body with bones (35) but no moves, so it needs moves borrowed from another hero. 5 textures (the pictures painted on the body). 17.4 units tall (Godot's measure of length), so it must be shrunk | No clip files seen; so small that clips inside are unlikely | W |
| Berserker (Heracles) | Fate | Not started | One 10 MB `berserker_heracles.glb` (the 3D file our game reads); no separate clip or voice files | Stitching: a body with bones (234, with fingers and eyes) but no moves, so it needs moves borrowed from another hero. 19 textures (the pictures painted on the body). About 2.7 units tall (Godot's measure of length) | Source game of the file not noted here | W |
| Muramasa | Fate/Grand Order | Not started | A 3D model (`.fbx`, 0.8 MB) with one colour picture, unpacked from the archive; three 9 to 10 MB packed game files (`104900`, `104910`, `104920`); character pictures | Much harder: 260 bones, but the body is loose flat pieces like a paper doll, there are no moves, and three of its folders are empty. Another model would be better | We have no tool proven on those packed files | W |

## Wished for, no files yet

The Genshin names are the ones you listed (`H11`). The game is installed, but nobody has checked which names are inside it. All of them also need the converter named in the Raiden Shogun row.

### Genshin Impact

| Hero | From | Where it stands | What we have | Readiness | Biggest known problem | Your mark |
|---|---|---|---|---|---|---|
| Albedo | Genshin Impact | Not started | Nothing exported; game installed | unclear: the game's name list must be built to see if this name is in it | If it is: has its own model and clips, but waits for the converter | W |
| Alhaitham | Genshin Impact | Not started | Nothing exported; game installed | unclear: the game's name list must be built to see if this name is in it | If it is: has its own model and clips, but waits for the converter | W |
| Arlecchino | Genshin Impact | Not started | Nothing exported; game installed | unclear: the game's name list must be built to see if this name is in it | If it is: has its own model and clips, but waits for the converter | W |
| Bennett | Genshin Impact | Not started | Nothing exported; game installed | unclear: the game's name list must be built to see if this name is in it | If it is: has its own model and clips, but waits for the converter | W |
| Candace | Genshin Impact | Not started | Nothing exported; game installed | unclear: the game's name list must be built to see if this name is in it | If it is: has its own model and clips, but waits for the converter | W |
| Cyno | Genshin Impact | Not started | Nothing exported; game installed | unclear: the game's name list must be built to see if this name is in it | If it is: has its own model and clips, but waits for the converter | W |
| Diluc | Genshin Impact | Not started | Nothing exported; game installed | unclear: the game's name list must be built to see if this name is in it | If it is: has its own model and clips, but waits for the converter | S |
| Durin | Genshin Impact | Not started | Nothing exported; game installed | unclear: the game's name list must be built to see if this name is in it | If it is: has its own model and clips, but waits for the converter | S |
| Eula | Genshin Impact | Not started | Nothing exported; game installed | unclear: the game's name list must be built to see if this name is in it | If it is: has its own model and clips, but waits for the converter | S |
| Furina | Genshin Impact | Not started | Nothing exported; game installed | unclear: the game's name list must be built to see if this name is in it | If it is: has its own model and clips, but waits for the converter | W |
| Hu Tao | Genshin Impact | Not started | Nothing exported; game installed | unclear: the game's name list must be built to see if this name is in it | If it is: has its own model and clips, but waits for the converter | S |
| Kazuha | Genshin Impact | Not started | Nothing exported; game installed | unclear: the game's name list must be built to see if this name is in it | If it is: has its own model and clips, but waits for the converter | S |
| Kaveh | Genshin Impact | Not started | Nothing exported; game installed | unclear: the game's name list must be built to see if this name is in it | If it is: has its own model and clips, but waits for the converter | S |
| Klee | Genshin Impact | Not started | Nothing exported; game installed | unclear: the game's name list must be built to see if this name is in it | If it is: has its own model and clips, but waits for the converter | W |
| Lisa | Genshin Impact | Not started | Nothing exported; game installed | unclear: the game's name list must be built to see if this name is in it | If it is: has its own model and clips, but waits for the converter | S |
| Mavuika | Genshin Impact | Not started | Nothing exported; game installed | unclear: the game's name list must be built to see if this name is in it | If it is: has its own model and clips, but waits for the converter | W |
| Nahida | Genshin Impact | Not started | Nothing exported; game installed | unclear: the game's name list must be built to see if this name is in it | If it is: has its own model and clips, but waits for the converter | W |
| Navia | Genshin Impact | Not started | Nothing exported; game installed | unclear: the game's name list must be built to see if this name is in it | If it is: has its own model and clips, but waits for the converter | W |
| Neuvillette | Genshin Impact | Not started | Nothing exported; game installed | unclear: the game's name list must be built to see if this name is in it | If it is: has its own model and clips, but waits for the converter | W |
| Sethos | Genshin Impact | Not started | Nothing exported; game installed | unclear: the game's name list must be built to see if this name is in it | If it is: has its own model and clips, but waits for the converter | S |
| Skirk | Genshin Impact | Not started | Nothing exported; game installed | unclear: the game's name list must be built to see if this name is in it | If it is: has its own model and clips, but waits for the converter | W |
| Tartaglia | Genshin Impact | Not started | Nothing exported; game installed | unclear: the game's name list must be built to see if this name is in it | If it is: has its own model and clips, but waits for the converter | W |
| Thoma | Genshin Impact | Not started | Nothing exported; game installed | unclear: the game's name list must be built to see if this name is in it | If it is: has its own model and clips, but waits for the converter | S |
| Xiao | Genshin Impact | Not started | Nothing exported; game installed | unclear: the game's name list must be built to see if this name is in it | If it is: has its own model and clips, but waits for the converter | W |
| Varka | Genshin Impact | Not started | Nothing exported; game installed | unclear: the game's name list must be built to see if this name is in it | If it is: has its own model and clips, but waits for the converter | W |
| Yae Miko | Genshin Impact | Not started | Nothing exported; game installed | unclear: the game's name list must be built to see if this name is in it | If it is: has its own model and clips, but waits for the converter | W |
| Zhongli | Genshin Impact | Not started | Nothing exported; game installed | unclear: the game's name list must be built to see if this name is in it | If it is: has its own model and clips, but waits for the converter | W |
| Anastasya | Genshin Impact | Not started | Nothing exported; game installed | unclear: the game's name list must be built to see if this name is in it | If it is: has its own model and clips, but waits for the converter | W |
| Mitya | Genshin Impact | Not started | Nothing exported; game installed | unclear: the game's name list must be built to see if this name is in it | If it is: has its own model and clips, but waits for the converter | S |
| Nicole | Genshin Impact | Not started | Nothing exported; game installed | unclear: the game's name list must be built to see if this name is in it | If it is: has its own model and clips, but waits for the converter | S |

### Others

| Hero | From | Where it stands | What we have | Readiness | Biggest known problem | Your mark |
|---|---|---|---|---|---|---|
| Durga | Fate/Grand Order | Not started | A saved web page only | From scratch | No model | S |
| Hiroto | Inazuma Eleven | Not started | An empty folder | From scratch | No model | s |

## Dropped

Heroes you marked `X`.

| Hero | From | Where it stands | What we have | Readiness | Biggest known problem | Your mark |
|---|---|---|---|---|---|---|
| Iruka | Naruto Storm | Dropped (your X) | Model, own clips | Ready-made | none known | X |
| Rin | Naruto Storm | Dropped (your X) | Own clips; seems to have no body | not checked | Body may be missing from the pack | X |
| Kushina | Naruto Storm | Dropped (your X) | Combo clips; no body model | From scratch | No body model | X |
| Tobirama | Naruto Storm | Dropped (your X) | A folder in the downloaded pack | not checked | Body and clips not looked at | X |
| Hiruzen | Naruto Storm | Dropped (your X) | A folder in the downloaded pack | not checked | Body and clips not looked at | X |
| Kurenai | Naruto Storm | Dropped (your X) | A folder in the downloaded pack | not checked | Body and clips not looked at | X |
| Danzo | Naruto Storm | Dropped (your X) | A folder in the downloaded pack | not checked | Body and clips not looked at | X |
| Konohamaru | Naruto Storm | Dropped (your X) | A folder in the downloaded pack | not checked | Body and clips not looked at | X |

## Cheapest wins

Only heroes you marked `W` that have nothing in the game yet. Easiest first. Hidden heroes are in their own table above, with what each still needs.

1. **Ready-made, files already exported:** Fu Xuan, Anaxa, Bronya, Cyrene, Jing Yuan, Himeko (Nova form), Rin Tohsaka (Honkai: Star Rail). Each still needs importing; the full kits need some new battle rules (a stand-in works until then).
2. **Ready-made, one command each:** the second Silver Wolf.
3. **Some fitting:** Raiden Shogun (needs the Genshin converter); Lancer (attacks borrowed from Dan Heng).
4. **Stitching (body but no moves of its own):** Gojo, Yuji, Sukuna, Toji, La Signora, Endou, Gouenji, Berserker.
5. **Much harder, another model would be better:** Muramasa (loose flat body pieces like a paper doll).
6. **Genshin, waiting on the name list and the converter:** every `W` in the Genshin table under "Wished for". The converter is written once and serves them all.
7. **No body model yet:** Sasuke.
