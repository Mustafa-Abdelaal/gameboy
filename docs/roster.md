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
| Welt | HSR | 4 moves, voice, camera; polish hero | Model, own clips, cane, voice | Ready-made | Light attack text promises bounces that don't happen |  |
| Archer | HSR (Fate crossover) | 4 moves, voice, camera; polish hero | Model, own clips, bow, voice | Ready-made | Basic and light share one clip |  |
| Saber | HSR (Fate crossover) | 4 moves, voice; basic has no camera | Model, own clips, sword, voice | Ready-made | Light is one hit |  |
| Mydei | HSR | 4 moves, voice, camera | Model, own clips, voice | Ready-made | Takes too much damage (fix under way) |  |
| Phainon | HSR | 4 moves, voice; camera on 2 | Model, own clips, weapon, voice | Ready-made | No move sounds; developer notes as move text |  |
| Gilgamesh | HSR (Fate crossover) | 4 moves, voice; camera on 1 | Model, own clips, weapon, voice | Ready-made | No move sounds; stand-in move names |  |
| Acheron | HSR | Real kit in; no icon, voice or sounds | Model, own clips, weapon; no voice yet | Ready-made | Body parts bend or turn too far in some moves |  |
| Kafka | HSR | Real kit in; no icon, voice or sounds | Model, own clips, weapon; no voice yet | Ready-made | Same; her damage shows before the big slash |  |
| Himeko | HSR | Joined tonight; hit times being fixed; no voice | Model, own clips; her big cannon left out; no voice yet | Ready-made | Damage numbers out of time with some hits |  |

### Other games and series

| Hero | From | Where it stands | What we have | Readiness | Biggest known problem | Your mark |
|---|---|---|---|---|---|---|
| Naruto (The Last) | Naruto Storm | Plays his own moves; no voice, sounds or camera | Model, own clips, icon | Ready-made | Reads as one flat orange shape |  |
| Kurama | Naruto | Body and voice lines in; no moves yet (on hold) | Model, voice cuts; no move clips | Stitching | Every move must be built by hand |  |
| Madara | Naruto | 4 moves, voice, camera; polish hero | Model, fan weapon, voice; hand-built and borrowed moves, some from a mod pack | Stitching | Light attack's fire not checked against the body |  |
| Jotaro | JoJo | 4 moves and his Stand; voice on ultimate only | Model, Stand, hand-made moves. Real JoJo clips and costumes downloaded, not used | Some fitting | New clips not tried on his skeleton |  |
| Alice | Genshin Impact | 4 moves, voice, camera; polish hero | Model, hand-made moves, voice | Stitching | Every new move is made by hand |  |
| Mash | Fate/Grand Order | 4 moves, voice, camera, 4 skins | Model, shield, voice; hand-made and borrowed moves | Stitching | Never draws enemy attacks to herself |  |
| Shirou | Fate | All moves, voice on ultimate, camera | Model, hand-made and borrowed moves, voice | Stitching | Basic and light have no spoken line |  |
| Gintoki | Gintama | 4 moves, voice, camera | Model, voice; moves built from HSR clips | Stitching | No move sounds of his own; no assist or support skill |  |
| Kiana | Honkai Impact | 4 very simple moves; no camera | Model, 3 looks, some voice; simple script-made moves | Stitching | Every move is a placeholder |  |
| Raiden Mei | Honkai Impact | 1 of 4 moves is hers; no camera | Model, 3 looks, voice; free stock clips | Stitching | Better moves half done, not in the game |  |
| Sonic | Sonic | Playable with 4 skins; moves are stand-ins | Model, recordings (not connected); no own moves | Stitching | Ultimate is weak; you set him to low priority |  |
| Kenshiro | Fist of the North Star | Playable with borrowed moves; no voice or camera | Model, a better one downloaded; voice picked, not in | Stitching | Borrowed moves look wrong in places (joints, floor) |  |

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
| Minato (Edo Tensei) | Naruto Storm | Next in line; prepared | Model, own clips | Ready-made | none known |  |
| Hashirama | Naruto Storm | Next in line; prepared | Model, own clips | Ready-made | none known |  |
| Iruka | Naruto Storm | Next in line; prepared | Model, own clips | Ready-made | none known |  |
| Sasuke | Naruto Storm | Not started | Own clips; seems to have no body | not checked | Body may be missing from the pack |  |
| Rin | Naruto Storm | Not started | Own clips; seems to have no body | not checked | Body may be missing from the pack |  |
| Kushina | Naruto Storm | Skipped | Combo clips; no body model | From scratch | No body model | X |
| Tobirama | Naruto Storm | Not started | A folder in the downloaded pack | not checked | Body and clips not looked at |  |
| Hiruzen | Naruto Storm | Not started | A folder in the downloaded pack | not checked | Body and clips not looked at |  |
| Tsunade | Naruto Storm | Not started | A folder in the downloaded pack | not checked | Body and clips not looked at |  |
| Kakashi (teen) | Naruto Storm | Not started | A folder in the downloaded pack | not checked | Body and clips not looked at |  |
| Kurenai | Naruto Storm | Not started | A folder in the downloaded pack | not checked | Body and clips not looked at |  |
| Hanabi | Naruto Storm | Not started | A folder in the downloaded pack | not checked | Body and clips not looked at |  |
| Danzo | Naruto Storm | Not started | A folder in the downloaded pack | not checked | Body and clips not looked at |  |
| Konohamaru | Naruto Storm | Not started | A folder in the downloaded pack | not checked | Body and clips not looked at |  |
| Obito (teen) | Naruto Storm | Not started | A folder in the downloaded pack | not checked | Body and clips not looked at |  |

### Honkai: Star Rail

| Hero | From | Where it stands | What we have | Readiness | Biggest known problem | Your mark |
|---|---|---|---|---|---|---|
| Blade | HSR | Exported, waiting for a free place | Model and own clips exported | Ready-made | Full kit needs new battle rules |  |
| Silver Wolf | HSR | Exported, waiting for a free place | Model and own clips exported | Ready-made | Full kit needs new battle rules |  |
| Blade, second version | HSR | Not started | In the installed game: model, own clips | Ready-made | Full kit needs new battle rules |  |
| Silver Wolf, second version | HSR | Not started | In the installed game: model, own clips | Ready-made | Full kit needs new battle rules |  |
| Anaxa | HSR | Not started | In the installed game: model, own clips | Ready-made | Full kit needs new battle rules |  |
| Black Swan | HSR | Not started | In the installed game: model, own clips | Ready-made | Full kit needs new battle rules |  |
| Bronya | HSR | Not started | In the installed game: model, own clips | Ready-made | Full kit needs new battle rules |  |
| Cyrene | HSR | Not started | In the installed game: model, own clips | Ready-made | Full kit needs new battle rules |  |
| Feixiao | HSR | Not started | In the installed game: model, own clips | Ready-made | Full kit needs new battle rules |  |
| Fu Xuan | HSR | Not started | In the installed game: model, own clips | Ready-made | none known |  |
| Himeko, Nova form | HSR | Not started | In the installed game: model, own clips | Ready-made | Full kit needs new battle rules |  |
| Jing Yuan | HSR | Not started | In the installed game: model, own clips | Ready-made | Full kit needs new battle rules |  |
| Rin Tohsaka | HSR | Not started | In the installed game: model, own clips | Ready-made | Full kit needs new battle rules |  |
| Lancer | HSR | Not started | In the installed game: model, own clips | Ready-made | none known |  |

- "New battle rules" are things the game cannot do yet, such as "this enemy takes more damage". A stand-in works until they are built (`H56`).
- HSR export gives models and clips only. Voices, icons and effects are a second step.

### JoJo

| Hero | From | Where it stands | What we have | Readiness | Biggest known problem | Your mark |
|---|---|---|---|---|---|---|
| Jolyne with Stone Free | JoJo | Not started | Model, Stand, own clips | Some fitting | Waits for the Josuke test to prove the route |  |
| DIO with The World | JoJo | Not started | Model, Stand, own clips | Some fitting | Same |  |
| Giorno with Gold Experience | JoJo | Not started | Model, Stand, own clips | Some fitting | Same |  |
| Joseph (young) | JoJo | Not started | Model, own clips; he has no Stand | Some fitting | Same |  |

### Jujutsu Kaisen

| Hero | From | Where it stands | What we have | Readiness | Biggest known problem | Your mark |
|---|---|---|---|---|---|---|
| Gojo | Jujutsu Kaisen | Body test done | Model converts; no moves, no face movement | Stitching | No animations; colours partly missing |  |
| Yuji Itadori | Jujutsu Kaisen | Not started | Model; a few tag-move clips we can't read yet | Stitching | Model not looked at |  |
| Sukuna | Jujutsu Kaisen | Not started | Model; same | Stitching | Model not looked at |  |
| Megumi | Jujutsu Kaisen | Not started | Model; same | Stitching | Model not looked at |  |
| Toji | Jujutsu Kaisen | Not started | Model; same | Stitching | Model not looked at |  |

### Genshin Impact

| Hero | From | Where it stands | What we have | Readiness | Biggest known problem | Your mark |
|---|---|---|---|---|---|---|
| Raiden Shogun | Genshin Impact | First test half done (on hold) | Model, own clips taken out, voice cuts | Some fitting | Clips need a converter we still have to write |  |
| La Signora | Genshin Impact | Planned, on hold | Model, voice cuts; no move clips | Stitching | Every move built by hand |  |

### Other downloads

| Hero | From | Where it stands | What we have | Readiness | Biggest known problem | Your mark |
|---|---|---|---|---|---|---|
| Endou | Inazuma Eleven | Not started | Model files; clips unknown | not checked | Nobody has opened them |  |
| Gouenji (Axel Blaze) | Inazuma Eleven | Not started | One model file; clips unknown | not checked | Nobody has opened it |  |
| Berserker (Heracles) | Fate | Not started | One model file; clips unknown | not checked | Nobody has opened it |  |
| Muramasa | Fate/Grand Order | Not started | Pictures and a packed archive | not checked | No 3D model seen; archive not opened |  |

## Wished for, no files yet

The Genshin names are the ones you listed (`H11`). The game is installed, but nobody has checked which names are inside it. All of them also need the converter named in the Raiden Shogun row.

### Genshin Impact

| Hero | From | Where it stands | What we have | Readiness | Biggest known problem | Your mark |
|---|---|---|---|---|---|---|
| Albedo | Genshin Impact | Not started | Nothing exported; game installed | not checked | Waits for the converter |  |
| Alhaitham | Genshin Impact | Not started | Nothing exported; game installed | not checked | Waits for the converter |  |
| Arlecchino | Genshin Impact | Not started | Nothing exported; game installed | not checked | Waits for the converter |  |
| Bennett | Genshin Impact | Not started | Nothing exported; game installed | not checked | Waits for the converter |  |
| Candace | Genshin Impact | Not started | Nothing exported; game installed | not checked | Waits for the converter |  |
| Cyno | Genshin Impact | Not started | Nothing exported; game installed | not checked | Waits for the converter |  |
| Diluc | Genshin Impact | Not started | Nothing exported; game installed | not checked | Waits for the converter |  |
| Durin | Genshin Impact | Not started | Nothing exported; game installed | not checked | Waits for the converter |  |
| Eula | Genshin Impact | Not started | Nothing exported; game installed | not checked | Waits for the converter |  |
| Furina | Genshin Impact | Not started | Nothing exported; game installed | not checked | Waits for the converter |  |
| Hu Tao | Genshin Impact | Not started | Nothing exported; game installed | not checked | Waits for the converter |  |
| Kazuha | Genshin Impact | Not started | Nothing exported; game installed | not checked | Waits for the converter |  |
| Kaveh | Genshin Impact | Not started | Nothing exported; game installed | not checked | Waits for the converter |  |
| Klee | Genshin Impact | Not started | Nothing exported; game installed | not checked | Waits for the converter |  |
| Lisa | Genshin Impact | Not started | Nothing exported; game installed | not checked | Waits for the converter |  |
| Mavuika | Genshin Impact | Not started | Nothing exported; game installed | not checked | Waits for the converter |  |
| Nahida | Genshin Impact | Not started | Nothing exported; game installed | not checked | Waits for the converter |  |
| Navia | Genshin Impact | Not started | Nothing exported; game installed | not checked | Waits for the converter |  |
| Neuvillette | Genshin Impact | Not started | Nothing exported; game installed | not checked | Waits for the converter |  |
| Sethos | Genshin Impact | Not started | Nothing exported; game installed | not checked | Waits for the converter |  |
| Skirk | Genshin Impact | Not started | Nothing exported; game installed | not checked | Waits for the converter |  |
| Tartaglia | Genshin Impact | Not started | Nothing exported; game installed | not checked | Waits for the converter |  |
| Thoma | Genshin Impact | Not started | Nothing exported; game installed | not checked | Waits for the converter |  |
| Xiao | Genshin Impact | Not started | Nothing exported; game installed | not checked | Waits for the converter |  |
| Varka | Genshin Impact | Not started | Nothing exported; game installed | not checked | Waits for the converter |  |
| Yae Miko | Genshin Impact | Not started | Nothing exported; game installed | not checked | Waits for the converter |  |
| Zhongli | Genshin Impact | Not started | Nothing exported; game installed | not checked | Waits for the converter |  |
| Anastasya | Genshin Impact | Not started | Nothing exported; game installed | not checked | Waits for the converter |  |
| Mitya | Genshin Impact | Not started | Nothing exported; game installed | not checked | Waits for the converter |  |
| Nicole | Genshin Impact | Not started | Nothing exported; game installed | not checked | Waits for the converter |  |

### Others

| Hero | From | Where it stands | What we have | Readiness | Biggest known problem | Your mark |
|---|---|---|---|---|---|---|
| Durga | Fate/Grand Order | Not started | A saved web page only | From scratch | No model |  |
| Hiroto | Inazuma Eleven | Not started | An empty folder | From scratch | No model |  |

## Cheapest wins

These are **Ready-made** and not started, so you can say yes to all of them in one go:

- **Naruto Storm:** Minato, Hashirama, Iruka (already prepared).
- **Honkai: Star Rail, already exported:** Blade, Silver Wolf.
- **Honkai: Star Rail, one command away:** Anaxa, Black Swan, Bronya, Cyrene, Feixiao, Fu Xuan, Jing Yuan, Himeko (Nova form), Rin Tohsaka, Lancer, and the second versions of Blade and Silver Wolf.
