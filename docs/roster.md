# Roster: every hero, how far along, and how hard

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
- **Effects:** the flashes, trails and bursts drawn on top of a move.
- **Camera:** written directions for how the view moves during a move.
- **Import:** turning a game's files into something our game can load.

The old stand-in heroes (ashbrand, brann, dax, garrow, liora, mora, orrin, tamsin, vexa, zephyra) are being removed and are not listed.

## In the game already

The four you picked for polish are Welt, Madara, Archer and Alice.

### Honkai: Star Rail (HSR)

| Hero | From | Where it stands | What we have | Readiness | Biggest known problem | Your mark |
|---|---|---|---|---|---|---|
| Welt | HSR | 4 moves, voice, camera; polish hero | Model, own clips, cane, voice | Ready-made | Light attack text promises bounces that don't happen | W |
| Archer | HSR (Fate crossover) | 4 moves, voice, camera; polish hero | Model, own clips, bow, voice | Ready-made | Basic and light share one clip | W |
| Saber | HSR (Fate crossover) | 4 moves, voice; basic has no camera | Model, own clips, sword, voice | Ready-made | Light is one hit | W |
| Mydei | HSR | 4 moves, voice, camera | Model, own clips, voice | Ready-made | Takes too much damage (fix under way) | W |
| Phainon | HSR | 4 moves, voice; camera on 2 | Model, own clips, weapon, voice | Ready-made | No move sounds; developer notes as move text | W |
| Gilgamesh | HSR (Fate crossover) | 4 moves, voice; camera on 1 | Model, own clips, weapon, voice | Ready-made | No move sounds; stand-in move names | W |
| Acheron | HSR | Real kit in; no icon, voice or sounds | Model, own clips, weapon; no voice yet | Ready-made | Body parts bend or turn too far in some moves | W |
| Kafka | HSR | Real kit in; no icon, voice or sounds | Model, own clips, weapon; no voice yet | Ready-made | Same; her damage shows before the big slash | W |
| Himeko | HSR | Joined tonight; hit times being fixed; no voice | Model, own clips; her big cannon left out; no voice yet | Ready-made | Damage numbers out of time with some hits | W |

### Other games and series

| Hero | From | Where it stands | What we have | Readiness | Biggest known problem | Your mark |
|---|---|---|---|---|---|---|
| Naruto (The Last) | Naruto Storm | Plays his own moves; no voice, sounds or camera | Model, own clips, icon | Ready-made | Reads as one flat orange shape | W/S (I don't really like his "The Last" look but I really love his shippuden EOS look which is basically him at the beginning of his final fight with Sasuke before losing the arm) |
| Kurama | Naruto | Body and voice lines in; no moves yet (on hold) | Model, voice cuts; no move clips | Stitching | Every move must be built by hand | W |
| Madara | Naruto | 4 moves, voice, camera; polish hero | Model, fan weapon, voice; hand-built and borrowed moves, some from a mod pack | Stitching | Light attack's fire not checked against the body | W |
| Jotaro | JoJo | 4 moves and his Stand; voice on ultimate only | Model, Stand, hand-made moves. Real JoJo clips and costumes downloaded, not used | Some fitting | New clips not tried on his skeleton | W |
| Alice | Genshin Impact | 4 moves, voice, camera; polish hero | Model, hand-made moves, voice | Stitching | Every new move is made by hand | S |
| Mash | Fate/Grand Order | 4 moves, voice, camera, 4 skins | Model, shield, voice; hand-made and borrowed moves | Stitching | Never draws enemy attacks to herself | S |
| Shirou | Fate | All moves, voice on ultimate, camera | Model, hand-made and borrowed moves, voice | Stitching | Basic and light have no spoken line | W |
| Gintoki | Gintama | 4 moves, voice, camera | Model, voice; moves built from HSR clips | Stitching | No move sounds of his own; no assist or support skill | S |
| Kiana | Honkai Impact | 4 very simple moves; no camera | Model, 3 looks, some voice; simple script-made moves | Stitching | Every move is a placeholder | W |
| Raiden Mei | Honkai Impact | 1 of 4 moves is hers; no camera | Model, 3 looks, voice; free stock clips | Stitching | Better moves half done, not in the game | W |
| Sonic | Sonic | Playable with 4 skins; moves are stand-ins | Model, recordings (not connected); no own moves | Stitching | Ultimate is weak; you set him to low priority | S |
| Kenshiro | Fist of the North Star | Playable with borrowed moves; no voice or camera | Model, a better one downloaded; voice picked, not in | Stitching | Borrowed moves look wrong in places (joints, floor) | S |

## Being built now

### Tonight

| Hero | From | Where it stands | What we have | Readiness | Biggest known problem | Your mark |
|---|---|---|---|---|---|---|
| Jingliu | Honkai: Star Rail | Kit written, import being finished | Model and own clips exported; no voice yet | Ready-made | none known |  |
| Shisui | Naruto Storm | Finished, joins next | Model, own clips | Ready-made | 3 body-motion warnings from the game's own clips |  |
| Jiraiya (Sage Mode) | Naruto Storm | Being built | Model, own clips | Ready-made | none known |  |
| Mecha-Naruto | Naruto Storm | Being built | Model, own clips | Ready-made | none known |  |
| Naruto (Hokage), a skin for Naruto | Naruto Storm | Being built | Model, own clips | Ready-made | none known |  |
| Josuke with Crazy Diamond | JoJo | Being built (first JoJo test) | Model, Stand, own clips | Some fitting | Our converter has never read JoJo files |  |
| Train Heartnet, with Boothill as his skin | Black Cat (body and moves from HSR) | Being built on Boothill's kit | His gun Hades; Boothill's model and clips exportable; no Train model | From scratch | Body must be made from another model | W |

- Train Heartnet: no ready 3D model of him was found online, so his body is made from the closest model we have. Boothill's whole kit and animations become his (`H50`).

## Files are here, not started

"Files are here" means a download in `inbox/`, or the HSR game installed on this PC (one command exports from it).

### Naruto Storm

| Hero | From | Where it stands | What we have | Readiness | Biggest known problem | Your mark |
|---|---|---|---|---|---|---|
| Minato (Edo Tensei) | Naruto Storm | Next in line; prepared | Model, own clips | Ready-made | none known | W |
| Hashirama | Naruto Storm | Next in line; prepared | Model, own clips | Ready-made | none known | W |
| Iruka | Naruto Storm | Next in line; prepared | Model, own clips | Ready-made | none known | X |
| Sasuke | Naruto Storm | Not started | Pack holds his punch-chain clips and settings only; no body file. A free mod pack with him was found online, not downloaded | From scratch | No body model (`bod1`, the pack's body file, is missing) | W |
| Rin | Naruto Storm | Not started | Own clips; seems to have no body | not checked | Body may be missing from the pack | X |
| Kushina | Naruto Storm | Skipped | Combo clips; no body model | From scratch | No body model | X |
| Tobirama | Naruto Storm | Not started | A folder in the downloaded pack | not checked | Body and clips not looked at | X |
| Hiruzen | Naruto Storm | Not started | A folder in the downloaded pack | not checked | Body and clips not looked at | X |
| Tsunade | Naruto Storm | Not started | Pack holds only settings and a small sound list; no body, no clips. A free mod pack with her was found online, not downloaded | From scratch | No body model | S |
| Kakashi (teen) | Naruto Storm | Not started | Pack holds only settings and a small sound list; no body, no clips. A free mod pack with a Kakashi was found online (teen or adult not checked) | From scratch | No body model | S |
| Kurenai | Naruto Storm | Not started | A folder in the downloaded pack | not checked | Body and clips not looked at | X |
| Hanabi | Naruto Storm | Not started | Pack holds only settings files; no body, no clips | From scratch | No body model | S |
| Danzo | Naruto Storm | Not started | A folder in the downloaded pack | not checked | Body and clips not looked at | X |
| Konohamaru | Naruto Storm | Not started | A folder in the downloaded pack | not checked | Body and clips not looked at | X |
| Obito (teen) | Naruto Storm | Not started | Pack holds only settings and a small sound list; no body, no clips. A free mod pack with an Obito was found online (teen or adult not checked) | From scratch | No body model | S |

### Honkai: Star Rail

| Hero | From | Where it stands | What we have | Readiness | Biggest known problem | Your mark |
|---|---|---|---|---|---|---|
| Blade | HSR | Exported, waiting for a free place | Model and own clips exported | Ready-made | Full kit needs new battle rules | S |
| Silver Wolf | HSR | Exported, waiting for a free place | Model and own clips exported | Ready-made | Full kit needs new battle rules | W |
| Blade, second version | HSR | Not started | In the installed game: model, own clips | Ready-made | Full kit needs new battle rules | S |
| Silver Wolf, second version | HSR | Not started | In the installed game: model, own clips | Ready-made | Full kit needs new battle rules | W |
| Anaxa | HSR | Not started | In the installed game: model, own clips | Ready-made | Full kit needs new battle rules | W |
| Black Swan | HSR | Not started | In the installed game: model, own clips | Ready-made | Full kit needs new battle rules | S |
| Bronya | HSR | Not started | In the installed game: model, own clips | Ready-made | Full kit needs new battle rules | W |
| Cyrene | HSR | Not started | In the installed game: model, own clips | Ready-made | Full kit needs new battle rules | W |
| Feixiao | HSR | Not started | In the installed game: model, own clips | Ready-made | Full kit needs new battle rules | S |
| Fu Xuan | HSR | Not started | In the installed game: model, own clips | Ready-made | none known | W |
| Himeko, Nova form | HSR | Not started | In the installed game: model, own clips | Ready-made | Full kit needs new battle rules | W |
| Jing Yuan | HSR | Not started | In the installed game: model, own clips | Ready-made | Full kit needs new battle rules | W |
| Rin Tohsaka | HSR | Not started | In the installed game: model, own clips | Ready-made | Full kit needs new battle rules | W |
| Lancer | HSR | Not started | Body ready; attacks must be borrowed (Dan Heng's spear clips) | medium | No attack clips of his own | W |

- "New battle rules" are things the game cannot do yet, such as "this enemy takes more damage". A stand-in works until they are built (`H56`).
- HSR export gives models and clips only. Voices, icons and effects are a second step.

### JoJo

| Hero | From | Where it stands | What we have | Readiness | Biggest known problem | Your mark |
|---|---|---|---|---|---|---|
| Jolyne with Stone Free | JoJo | Not started | Model, Stand, own clips | Some fitting | Waits for the Josuke test to prove the route | W |
| DIO with The World | JoJo | Not started | Model, Stand, own clips | Some fitting | Same | W |
| Giorno with Gold Experience | JoJo | Not started | Model, Stand, own clips | Some fitting | Same | S |
| Joseph (young) | JoJo | Not started | Model, own clips; he has no Stand | Some fitting | Same | S |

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

## Cheapest wins

Only heroes you marked `W` that cannot be played yet and are not being built tonight. Easiest first.

1. **Ready-made, nothing in the way:** Minato, Hashirama (Naruto Storm, already prepared); Fu Xuan (Honkai: Star Rail, one command).
2. **Ready-made, but the full kit needs new battle rules (a stand-in works until then):** Silver Wolf (already exported); Anaxa, Bronya, Cyrene, Jing Yuan, Himeko (Nova form), Rin Tohsaka and the second Silver Wolf (one command each).
3. **Some fitting:** Jolyne, DIO (JoJo, after the Josuke test); Raiden Shogun (needs the Genshin converter).
4. **Stitching (body but no moves of its own):** Gojo, Yuji, Sukuna, Toji, Kurama, La Signora, Endou, Gouenji, Berserker.
5. **Much harder, another model would be better:** Muramasa (loose flat body pieces like a paper doll).
6. **Genshin, waiting on the name list and the converter:** every `W` in the Genshin table under "Wished for". The converter is written once and serves them all.
7. **No body model yet:** Sasuke.
