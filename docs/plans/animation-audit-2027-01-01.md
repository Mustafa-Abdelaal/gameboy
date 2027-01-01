# Animation audit, 1 January 2027

> **Read this first**
> - 17 of the 23 heroes you can pick fight with their own moves or moves made for them. The weak ones: Raiden Mei (all stock moves), Kiana (no ultimate), Kenshiro (all Mydei's), Mash and Shirou (stand and fall like Mydei). Sonic uses Shadow's moves.
> - Best next work: finish Raiden Mei and Kiana, whose half-done work sits in two helper folders, and cut the dead time after the last hit on about a dozen moves.
> - Nobody looked at a picture or a film for this. It comes from the game's data files and from file names.

## How to read this

Words used below, each explained once:

- **Clip**: one recorded movement, such as "punch" or "fall down".
- **Rig**: the skeleton inside a 3D model, and how the model hangs on it.
- **Bone**: one piece of that skeleton. A coat or a ponytail often has its own bones.
- **Keyframe**: one pose typed in by hand at one moment. The computer fills in the movement between keyframes.
- **Retargeting**: copying a clip from one skeleton to another, so a hero can play someone else's movement.
- **Spring bone**: a bone that swings and hangs by itself, like cloth or hair. This is what "physics" means for a scarf.
- **Library**: the file that holds a hero's clips.

Where a clip comes from:

- **own**: made for this character by a game studio, taken from the real game or a mod pack.
- **copied**: another character's clip, fitted to this hero.
- **generic**: a free stock clip, or one of our shared simple recipes that any hero can play.
- **made**: put together by us for this hero, by stitching pieces of clips or typing in poses.

**Counted by a script:** which clip each move plays, its length, its source, shared and missing clips, hit times and the cloth bones.
**Judged from names only:** the sources in part 4, and which loose part is the most visible.
**Not covered:** enemies, signature and support moves, and how anything looks. The data is the main branch at 21:54 today (`b87dec87`).

One thing may differ on screen: an ultimate can switch clips halfway through its timeline. The table shows the main clip.

## 1. Which clip each move plays

Each cell says where the clip comes from and how many seconds it plays. A star means the clip is shared with another move of the same hero, or the move has no clip and uses another one. The names of all clips are in the last part of this page.

| Hero | Idle | Basic | Light | Heavy | Ultimate | Hit | Heavy hit | Defeat | Win | Swap in |
|---|---|---|---|---|---|---|---|---|---|---|
| Acheron | own 2.0 | own 2.8 | own 4.0 | own 4.0 | own 6.0 | own 1.6 | own 2.2 | own 1.9 | own 2.0 | own 1.7 |
| Alice | copied 4.0 | made 2.1 | made 3.1 | made 6.7 | made 11.0 | made 0.8 | made 1.1 | made 2.0 | made 2.5 | made 2.0 |
| Archer | own 2.3 | own 2.9 | own 2.7 | made 4.3 | own 7.6 | own 1.6 | own 2.3 | own 1.8 | own 4.5 | own 1.9 |
| Gilgamesh | own 2.0 | own 2.2\* | own 2.2\* | own 3.3 | own 3.0 | own 1.6 | own 2.2 | own 2.0 | own 2.0 | **none** |
| Gintoki | made 10.2 | made 2.6 | made 2.9 | made 3.8 | made 7.2 | copied 1.7 | copied 2.3 | generic 1.4 | generic 1.4 | **none** |
| Hashirama | own 2.0 | own 0.8 | own 2.0 | own 1.4 | own 3.3 | own 0.4\* | own 0.4\* | copied 1.9 | own 3.0 | **none** |
| Himeko | own 2.0 | own 3.2 | own 4.8 | own 4.0 | own 2.8 | own 1.5 | own 2.3 | own 2.2 | own 2.0 | own 1.1 |
| Jingliu | own 2.0 | own 3.0 | own 2.5 | own 2.0 | own 2.6 | own 1.5 | own 2.1 | own 2.0 | own 2.0 | own 1.7 |
| Jotaro (Part 3, his default) | own 3.4 | own 0.7 | own 2.4 | own 0.9 | own 2.9 | own 0.7 | copied 2.2 | copied 1.9 | own 3.4 | **none** |
| Jotaro (Part 4) | own 3.4 | own 0.7 | own 2.4 | own 0.9 | own 2.9 | own 0.7 | copied 2.2 | copied 1.9 | own 3.4 | **none** |
| Kafka | own 2.0 | own 2.8 | own 3.5 | own 3.5 | own 2.9 | own 1.6 | own 2.0 | own 2.8 | own 2.0 | own 0.8 |
| Kenshiro | copied 2.3 | copied 1.9 | copied 2.9 | copied 3.3 | copied 8.0 | copied 1.5 | copied 2.2 | copied 1.9 | copied 2.3 | **none** |
| Kiana (armour) | made 3.6 | made 0.9\* | made 0.3 | made 0.8 + 0.6 | made 0.9\* | made 0.6\* | made 0.6\* | made 1.4 | **none** | **none** |
| Kiana (black dress, her default) | made 3.6 | made 0.9\* | made 0.3 | made 0.8 + 0.6 | made 0.9\* | made 0.6\* | made 0.6\* | made 1.4 | **none** | **none** |
| Kiana (first outfit) | made 3.6 | made 0.9\* | made 0.3 | made 0.8 + 0.6 | made 0.9\* | made 0.6\* | made 0.6\* | made 1.4 | **none** | **none** |
| Madara | made 7.0 | made 2.6 | made 5.2 | made 4.1 | made 17.0 | made 0.5 | made 1.3 | made 2.2 | made 2.6 | made 2.2 |
| Mash | copied 2.3 | made 2.3 | made 2.3 | made 3.2 | made 10.5 | copied 1.5 | copied 2.2 | copied 1.9 | copied 2.3 | **none** |
| Minato | own 1.7 | own 0.7 | own 2.3 | own 2.0 | own 4.0 | own 0.4\* | own 0.4\* | copied 1.9 | own 3.0 | **none** |
| Mydei | own 2.3 | made 2.8 | own 0.8 | own 2.6 | own 5.8 | own 1.5 | own 2.2 | own 1.9 | own 2.3 | own 3.3 |
| Phainon | own 2.0 | own 2.2 | own 3.3 | made 3.7 | own 2.4 | own 1.6 | own 2.2 | own 1.9 | own 2.0 | own 3.3 |
| Raiden Mei | generic 3.6 | generic 0.5 | generic 4.3 | generic 0.8 | generic 3.0 | generic 0.6\* | generic 0.6\* | generic 1.4 | generic 1.4 | **none** |
| Saber | own 2.0 | own 2.7 | own 2.2 | own 3.8 | own 3.9 | own 1.5 | own 2.1 | own 1.9 | own 2.0 | own 1.3 |
| Shirou | copied 2.3 | made 3.0 | made 2.8 | made 2.6 | made 7.4 | copied 1.5 | copied 2.2 | copied 1.9 | copied 2.3 | **none** |
| Shisui | own 1.4 | own 0.8 | own 2.9 | own 1.2 | own 3.9 | own 0.4\* | own 0.4\* | copied 1.9 | own 3.0 | **none** |
| Sonic | copied 1.1 | copied 1.9 | copied 1.3 | copied 2.6 | copied 3.6 | copied 0.4\* | copied 0.4\* | copied 1.2 | made 1.2 | **none** |
| Welt | own 1.7 | own 2.5 | own 3.4 | own 4.8 | own 6.3 | own 1.0 | own 2.0 | own 1.4 | own 6.8 | own 1.9 |
| DIO (hidden) | own 2.7 | own 0.9 | own 2.4 | own 1.0 | own 2.6 | own 0.7\* | own 0.7\* | copied 1.9 | own 3.7 | **none** |
| Giorno (hidden) | own 3.2 | own 0.7 | own 2.4 | own 1.5 | own 2.0 | own 0.7\* | own 0.7\* | copied 1.9 | own 3.5 | **none** |
| Jiraiya (hidden) | own 1.6 | own 1.2 | own 2.3 | own 1.4 | own 2.4 | own 0.4\* | own 0.4\* | copied 1.9 | own 2.9 | **none** |
| Jolyne (hidden) | own 1.7 | own 0.6 | own 2.4 | own 0.9 | own 3.6 | own 0.7\* | own 0.7\* | copied 1.9 | own 3.4 | **none** |
| Joseph (hidden) | own 18.4 | own 0.7 | own 1.8 | own 1.0 | own 3.7 | own 0.7\* | own 0.7\* | copied 1.9 | own 3.4 | **none** |
| Josuke (hidden) | own 2.4 | own 0.7 | own 2.4 | own 0.9 | own 8.1 | own 0.7\* | own 0.7\* | copied 1.9 | own 3.4 | **none** |
| Kurama (hidden) | own ? | **none** | **none** | **none** | **none** | **none** | **none** | **none** | **none** | **none** |
| Lancer (hidden) | own 2.0 | own 2.8 | own 1.5 | own 3.8 | own 3.0 | own 1.6 | own 2.2 | own 2.5 | own 2.0 | own 1.3 |
| Naruto (hidden) | own 2.0 | own 0.8 | own 1.2 | own 1.7 | own 2.8 | own 0.4\* | own 0.4\* | copied 1.9 | own 3.0 | **none** |
| Silver Wolf (hidden) | own 2.0 | own 3.0 | own 1.5 | own 1.4 | own 2.0 | own 1.6 | own 2.1 | own 1.4 | own 2.0 | own 1.1 |
| Train (hidden) | own 2.0 | own 2.0 | own 2.0 | own 2.6 | own 2.7 | own 1.6 | own 2.2 | own 2.0 | own 2.0 | own 1.0 |
| Train (Boothill outfit) (hidden) | own 2.0 | own 2.0 | own 2.0 | own 2.6 | own 2.7 | own 1.6 | own 2.2 | own 2.0 | own 2.0 | own 1.0 |

Ten outfits play the same clips as their hero: Mash's three, Mydei's midnight look, Raiden Mei's two, Naruto's Hokage look, and Super Sonic, Shadow and Super Shadow. Train's two looks differ only in the model.

### Moves that are marked

- **Kiana's ultimate has no clip.** The game falls back to her basic sword slash, 0.9 seconds, while the move counts ten hits.
- **Kiana has no win clip.** The data names none, so there is nothing of hers to play when the fight is won.
- **Raiden Mei plays generic clips everywhere.** Her light is a stock "casting a spell" clip and her ultimate a stock "sword and shield casting" clip.
- **Gilgamesh's basic and light are the same clip.** His light counts two hits but the clip has one. His library already holds `Ani_MazeAttack01`, which has two hit times and is not used.
- **Gintoki's defeat and win are the shared simple recipes.**
- **Kurama has only a waiting clip.** No attacks, hit, fall or win. He is hidden.
- **Eleven heroes use one clip for a small hit and a big hit:** Hashirama, Minato, Shisui, DIO, Giorno, Jiraiya, Jolyne, Joseph, Josuke, Naruto and Sonic. So do Kiana and Raiden Mei, which makes thirteen.
- No move points to a clip that is missing from the shared clip files. A script checked 62 of the 65 outfit files. The other three are Kurama and the time eater, whose clips sit inside their models, and Midnight Mydei, who reuses default Mydei.

The roster page still says Archer's basic and light share a clip. That is out of date: they are two clips now.

## 2. Rankings

### Most borrowed or generic, worst first

Counted over nine moments: idle, four attacks, hit, heavy hit, defeat and win.

| Place | Hero | Borrowed, generic or missing | Why it hurts |
|---|---|---|---|
| 1 | Kurama (hidden) | 8 of 9 | Cannot attack at all |
| 2 | Raiden Mei | 9 of 9 | All generic; a sword fighter who casts stock spells |
| 3 | Kenshiro | 9 of 9 | Every move is Mydei's |
| 4 | Sonic | 8 of 9 | All Shadow's moves; close in style, so it hurts less |
| 5 | Mash | 5 of 9 | Stands, flinches, falls and wins like Mydei, a big king |
| 6 | Shirou | 5 of 9 | Same five moments from Mydei |
| 7 | Gintoki | 4 of 9 | Hit clips from Archer, fall and win generic |
| 8 | Kiana | 2 of 9 | Few in number, but one is her ultimate |
| 9 | Jotaro | 2 of 9 | Heavy hit and fall from Mydei |

Alice has one: her idle is Saber's. Every other Naruto and JoJo hero has one: the fall, which is Mydei's.

### Too long for their weight

The rule is that a light ends quickly. These moves keep going long after the last hit. "Tail" is the time left after it. I read these from the data and did not watch how much of the tail the battle shows.

| Hero | Move | Seconds | Last hit at | Tail |
|---|---|---|---|---|
| Welt | Heavy | 4.8 | 0.3 | 4.5 |
| Acheron | Light | 4.0 | 0.3 | 3.7 |
| Himeko | Heavy | 4.0 | 0.7 | 3.3 |
| Kafka | Light | 3.5 | 0.3 | 3.2 |
| Silver Wolf | Basic | 3.0 | 0.1 | 2.9 |
| Acheron | Heavy | 4.0 | 1.3 | 2.7 |
| Kenshiro | Light | 2.9 | 0.3 | 2.6 |
| Jingliu | Basic | 3.0 | 0.4 | 2.6 |
| Himeko | Basic | 3.2 | 0.7 | 2.5 |
| Saber | Heavy | 3.8 | 1.4 | 2.4 |
| Acheron | Basic | 2.8 | 0.6 | 2.2 |
| Archer | Basic | 2.9 | 0.8 | 2.1 |
| Saber | Basic | 2.7 | 0.7 | 2.0 |
| Welt | Light | 3.4 | 1.4 | 2.0 |

- **Himeko's two worst are already fixed** in another helper's folder (`helper-4`): her light ends at 3.6 and her heavy at 1.6. It is not joined yet.
- **Mydei's light is the good example.** His clip is 2.9 seconds, and the data cuts it at 0.75.
- **Welt's heavy needs a look before cutting.** The time may belong to an effect that comes after the cast. He is also one of the golden four.
- Alice's, Madara's and Gintoki's moves have no hit times in the same list, so their tails were not measured. Madara's light is 5.2 seconds, the longest light in the game, with its last hit at 3.8.

### Too short for their weight

- **Kiana's light: 0.35 seconds for five hits.** Her heavy is two clips of 0.8 and 0.6.
- **Raiden Mei's basic: 0.5 seconds. Her heavy: 0.8,** much shorter than her 4.3 second light. That is the wrong way round.
- **A heavy of about one second, shorter than the light:** Jotaro 0.9, Josuke 0.9, Jolyne 0.9, DIO 1.0, Joseph 1.0, Shisui 1.2, Hashirama 1.4. A quick single blow can be right, but check that the eye can read it.
- **Basics of 0.6 to 0.9 seconds:** all the JoJo heroes, Shisui, Minato, Hashirama and Naruto.
- **Short ultimates:** Silver Wolf 2.0 (only a standing pose, says the roster page), Giorno 2.0 for ten hits (some hit times are later than the clip's end), Phainon 2.4, Jiraiya 2.4.

### Hits that may not match the picture

A move counts hits, and a separate list says when the blows land in the clip. These do not agree:

- Jotaro's light counts five hits; the list has one time. His ultimate counts nine; the list has one.
- Josuke's light counts five hits; the list has two times.
- Naruto's light counts three hits; the list has two times.
- Saber's light is a single hit, against the rule that a light has several. Her library holds `Ani_Skill01_V2`, which has three hit times.

The game spreads the missing hits out by itself, so nothing breaks. The numbers may just not land on the punches.

### No hit, defeat or win clip of their own

- **None of the three:** Kenshiro, Mash, Shirou, Raiden Mei, Gintoki, Sonic's hit and fall, Kurama.
- **No own fall only:** Hashirama, Minato, Shisui, Jotaro, DIO, Giorno, Jiraiya, Jolyne, Joseph, Josuke, Naruto. This was on purpose: the note in `tools/storm/into_game.py` says the Naruto game's own falls end in the air.
- **No win at all:** Kiana, Kurama.
- **No swap-in clip:** twenty of the 33 heroes, hidden ones included.

## 3. Loose parts: what swings and what is stiff

The names of the bones say what each part is. "Chains" counts strings of bones on physics: a coat can be six chains. "After" means after the cloth work in `helper-8` is joined.

| Hero or outfit | Loose parts by bone name | Chains now | After |
|---|---|---|---|
| Acheron | hair, skirt, cloth, ribbons | 36 | same |
| Alice | hair, skirt, sleeves, ribbons | 28 | same |
| Archer | hair, skirt, sleeves, ribbons, belt, pendant, collar | 22 | same |
| Gilgamesh | hair, skirt, ribbons, belt, chain | 14 | same |
| Gintoki | kimono and belt end (numbered bones) | **none** | 7 |
| Hashirama | hair, armour plates | 5 | 7 |
| Himeko | hair, dress, cloth, sleeves, pendant | 22 | same |
| Jingliu | hair, skirt, sleeves, ribbons, strap | 33 | 34 |
| Jotaro (Part 3, his default) | hair, cloth, belt, chain, collar | **none** | 5 |
| Jotaro (Part 4) | hair, cloth, collar | 4 | same |
| Kafka | hair, coat, sleeves, belt, pendant, collar | 31 | same |
| Kenshiro | hair | 20 | same |
| Kiana (armour) | ponytail, cape, ribbons, tails, wings | 8 | same |
| Kiana (black dress, her default) | ponytail, cloak | 3 | same |
| Kiana (first outfit) | none in the model | 0 | same |
| Madara | hair, cape, armour plates, vest panels | 27 | same |
| Mash | hair, skirt | 25 | same |
| Mash (full armour) | hair, skirt, cloth, belt, armour plates | 34 | same |
| Mash (gauntlets) | hair, skirt | 23 | same |
| Mash (ringmaster) | hair, collar, rope | 23 | same |
| Minato | hair, ponytail, cape, jacket, sleeves, collar | 10 | same |
| Mydei | hair, braid, skirt, belt, collar | 34 | 35 |
| Phainon | hair, skirt, cloth, ribbons, belt, collar | 32 | same |
| Raiden Mei | none in the model | 0 | same |
| Raiden Mei (Acheron look) | hair, skirt, cloth, ribbons | 31 | same |
| Raiden Mei (thunder) | hair, cape, tail | 5 | same |
| Saber | hair, skirt, ribbons | 24 | same |
| Shirou | collar | **none** | same |
| Shisui | hair, ponytail, sleeves, collar, vest panels | **none** | 4 |
| Welt | hair, cloth, belt | 17 | same |
| DIO | hair, cloth, belt | 25 | same |
| Giorno | hair, skirt | 13 | same |
| Jiraiya | hair, ponytail, skirt, cloth, rope | 2 | 8 |
| Jolyne | hair | 5 | same |
| Joseph | hair, belt, collar, scarf, headband | **none** | 3 |
| Josuke | hair, cloth | 9 | same |
| Kurama | tail | 9 | same |
| Lancer | hair, cloth, ribbons, belt, collar | 25 | same |
| Naruto | hair, cape, sleeves | 2 | same |
| Naruto (Hokage outfit) | hair, cape, mantle, sleeves | **none** | same |
| Silver Wolf | hair, skirt, cloth, belt | 21 | same |
| Train | hair, cloth, belt | 21 | same |
| Train (Boothill outfit) | hair, cloth, sleeves, ribbons, belt, collar | 25 | same |
| Sonic and his outfits | one short tail bone | 0 | same |

Chains are the default outfit's, except where a row says otherwise.

### Most visible part still stiff after that work

1. **Naruto's Hokage outfit: the whole cape.** 29 cape and mantle bones and no physics. The outfit does not take over Naruto's settings, and has none of its own. Hidden hero.
2. **Jiraiya's ponytail,** 1.37 metres. Physics was tried today and switched off, because it hung through his body. Hidden hero.
3. **Himeko's long dress,** up to 0.77 metres. Tried and switched off: nothing keeps it off her shins. Her own clips still move it.
4. **Raiden Mei (default look):** the model has no hair or cloth bones, so nothing can swing. Her two other looks have them (5 and 31 chains).
5. **Kiana's first outfit and Sonic:** the same, no such bones in the model.
6. **Small, left stiff on purpose:** Shisui's and Shirou's collars, and the rope with Jiraiya's scroll.

**Joseph's scarf is stiff on the main branch now.** The fix is in `helper-8`, so joining that branch is the quickest visible win here.

## 4. Where better clips could come from

Judged from file and folder names only. `inbox/` is the download folder in the main checkout. "On disk" means no download is needed.

| Hero | Source | On disk | How sure |
|---|---|---|---|
| Raiden Mei | Acheron, the same character in Star Rail | Yes, in the game | High |
| Kiana | Kafka's and Himeko's clips, 16 already fitted | Yes, `helper-7` | Good stand-in, not hers |
| Kenshiro | Jonathan's move file, `1jnt01mot1.xfbin` | Yes, `jojo_all_animations` | Good: the Kenshiro mod is built on Jonathan |
| Gilgamesh | His own unused `Ani_MazeAttack01` | Yes, in his library | High |
| Silver Wolf | Her own `Ani_Skill03` | Yes, `hsr_exports/silwolf` | Look first |
| JoJo heroes | Own move files, for example `2jsp01mot1.xfbin` for Joseph | Yes | High: big hits, entrances |
| Naruto heroes | Side Combo Pack and the Naruto Storm files | Partly | Some folders hold no body file |
| Mash | No 3D clips of her own. Her phone-game pictures show her poses | Pictures only | Good for timing, not for clips |
| Mash and Shirou (stand, flinch, fall) | Any Star Rail body of the right build: Fu Xuan or Bronya for Mash, Dan Heng for Shirou | Yes, `hsr_exports` | Good stand-in |
| Gintoki | None found. Star Rail sword heroes such as Dan Heng or Jing Yuan for fall and win | Yes | Stand-in |
| Sonic | Mods by ds_gaming, or two Sketchfab models with 16 and 9 clips | No, needs a download | Likely |
| Kurama | None found | No | Needs a search |
| Alice | None: in her game she only stands and talks | No | Keep made moves |
| Madara | `madara_packs_open/zerneas_export`, 112 clips | Yes | High, for loose pieces |

For Kiana's and Raiden Mei's true moves the only known source is the game Honkai Impact 3rd. It is not installed, and nobody has proved our export tool opens it.

## 5. Plan for the next three sessions

The order is what a player would notice most for the time spent. Sizes are rough and include checking. They come from this repo's own record: a JoJo hero took about one to one and a half hours on 1 January, and the cloth work for nine heroes about two, first save to last.

**Two things to settle before starting:**

- **Real moves for Raiden Mei, Kiana and Kenshiro are on hold,** because the owner stopped that row (`H40` in `docs/queue.md`) on 31 December. His newest words say animations come first, so I think it can restart. The coordinator should confirm.
- **His order of heroes still counts.** Raiden Mei and Kiana are "wanted". Kenshiro, Mash, Gintoki, Sonic and Alice are only "sure", and come after.

Every job ends the same way: the quick data check (`tools/check_content_fast.py`), `tests/unit/battle/test_attack_clips_end.gd`, and a strip of stills of the move (`tools/move_strip.sh`). Films go one at a time.

### Session one: the gaps a player sees at once

1. **Join the cloth work.** Joseph's scarf, Jotaro's coat, Gintoki's kimono and Shisui's vest start to hang and swing. Files: branch `work/helper-8`. Who: the coordinator. Check: `tests/unit/test_skirt_physics.gd`, and the stills from `tools/cloth_stills.sh`. Size: half an hour.
2. **Finish Raiden Mei's moves.** Four moves are wired to Acheron's clips in `helper-9`. Bring that branch up to date, then add Acheron's idle, hit, heavy hit, fall and win. Files: `content/skins/raiden_mei_default.tres`, `content/clip_marks/raiden_mei.tres`, `pipeline/raiden_mei/h40/films.sh`. Skill: `animate-moves`. Model: Sonnet. Check: the light still at each hit (blade angle, feet on the floor). Size: one and a half hours.
3. **Give Kiana an ultimate, a light and a win.** Pick from the 16 clips in `helper-7`: an ultimate with room for ten hits, a shooting light with five. Files: `content/skins/kiana_default.tres` and the two outfits built on it, a new hit-time file for her. Skill: `animate-moves`, then `animate-ultimate`. Model: Opus. Check: strip of the ultimate, in all three outfits. Size: two hours.
4. **Cut the dead tails.** Add an end time after the last hit for the moves in the table above: Acheron, Kafka, Silver Wolf, Jingliu, Saber, Archer and Himeko's basic. Leave Welt for the owner's eye; Himeko's light and heavy are done in `helper-4`. Files: `clip_ends` in each `content/skins/<hero>_default.tres`. Model: Sonnet. Check: the still at the cut must not be in the middle of a swing. Size: one hour.
5. **Give Gilgamesh's light its own clip.** Point it at `Ani_MazeAttack01`, already in his library. File: `content/skins/gilgamesh_default.tres`. Model: Haiku. Check: one strip, two blows seen. Size: a quarter of an hour.

### Session two: bodies that move like someone else

6. **Kenshiro gets Jonathan's moves.** Export idle, basic, light, heavy, ultimate, hit and win from `1jnt01mot1.xfbin`, the way the JoJo heroes were done. Look for a storm of punches for the ultimate. Files: `pipeline/kenshiro/`, `content/skins/kenshiro_default.tres`. Tools: `tools/storm/export.py`, `into_game.py`. Skill: `character-pipeline`. Model: Sonnet, then an Opus look. Check: clip sheet first, then four strips. Size: two hours.
7. **A real reaction to a big hit.** Ten Naruto and JoJo heroes flinch the same for a tap and a blow. Find a longer "blown back" clip in each move file and set it as the heavy hit. Files: the `heavy_hit` line in ten skins. Tools: `tools/storm/list.py`, `sheet.py`. Model: Sonnet. Check: one still of each at the peak. Size: one and a half hours.
8. **Mash and Shirou stop standing like Mydei.** New idle, hit, heavy hit, fall and win. Try Fu Xuan or Bronya for Mash, Dan Heng for Shirou. Files: `content/skins/mash_default.tres`, `shirou_default.tres`. Tool: `tools/anim/import_clip.sh`. Model: Sonnet. Check: an idle still of each, next to the old one. Mash's shield must not cut into her. Size: one and a half hours.
9. **Make hits land on the punches.** Correct the hit times of Jotaro's light and ultimate, Josuke's light and ultimate, Naruto's light and Giorno's ultimate. Files: `content/clip_marks/`. Tool: `tools/anim/detect_hits.sh`. Model: Sonnet. Check: a still at each hit time. Size: one hour.

### Session three: the last stiff parts and the hidden heroes

10. **Hokage cape.** Give the outfit its own cloth settings for cape and mantle. Files: a new `content/presentation/` cloth file, `content/skins/naruto_last_hokage.tres`. Tool: `tools/pipeline/cloth_setup.py`. Model: Sonnet. Check: `tools/cloth_stills.sh`, front and side. Size: one hour.
11. **Himeko's dress and Jiraiya's ponytail.** Both need something for the cloth to rest on: shapes around the shins, and along the back. Files: `content/presentation/himeko_cloth.tres`, `jiraiya_sage_cloth.tres`. Model: Opus, since a first try failed. Check: stills in idle and in the heavy. Size: two hours.
12. **Silver Wolf's ultimate.** Look at her own `Ani_Skill03` and wire it if it shows a real attack. File: `content/skins/silwolf_default.tres`. Model: Haiku for the sheet, Sonnet to wire. Check: one strip. Size: half an hour.
13. **Gintoki's fall and win.** Replace the two generic clips with a Star Rail swordsman's. File: `content/skins/gintoki_default.tres`. Model: Haiku. Check: last still of the fall lies flat on the floor. Size: half an hour.
14. **Find Kurama some attacks.** Search for a pack with a four-legged beast's clips. Keep him hidden until one is found. Model: Sonnet, search only. Check: a file that opens and lists attack clips. Size: one hour.

Left out on purpose: Sonic (low priority, and it needs a download from the owner), Alice's idle (small), and the golden four's approved moves.

## All clips by hero

Outfits that play the same clips as their hero are not repeated. "Cut at" means the data ends the clip early.

### Acheron

| Move | Clip | Source | Seconds | Mark |
|---|---|---|---|---|
| Idle | `Ani_StandBy` | own | 2.0 |  |
| Basic | `Ani_Skill01` | own | 2.8 |  |
| Light | `Ani_MazeAttack01` | own | 4.0 |  |
| Heavy | `Ani_Skill02` | own | 4.0 |  |
| Ultimate | `Ani_Skill03` | own | 6.5, cut at 6.0 |  |
| Hit | `Ani_Hit_L` | own | 1.6 |  |
| Heavy hit | `Ani_Hit_H` | own | 2.2 |  |
| Defeat | `Ani_Die` | own | 1.9 |  |
| Win | `Ani_TeamStandBy` | own | 2.0 |  |
| Swap in | `Ani_Skill01_Ready` | own | 1.7 |  |

### Alice

| Move | Clip | Source | Seconds | Mark |
|---|---|---|---|---|
| Idle | `HSR_Idle_HandOnHip` | copied from Saber | 4.0 |  |
| Basic | `Alice_Basic_TinySpark` | hand-made | 2.1 |  |
| Light | `Alice_Light_PrototypeB` | hand-made | 3.1 |  |
| Heavy | `Alice_Heavy_TooMuchPowder` | hand-made | 6.7 |  |
| Ultimate | `Alice_Ultimate_StorybookRewrite` | stitched | 11.0 |  |
| Hit | `Alice_Hit_Light` | hand-made | 0.8 |  |
| Heavy hit | `Alice_Hit_Heavy` | hand-made | 1.1 |  |
| Defeat | `Alice_Defeat` | hand-made | 2.0 |  |
| Win | `Alice_Victory` | hand-made | 2.5 |  |
| Swap in | `Alice_Entrance` | hand-made | 2.0 |  |

### Archer

| Move | Clip | Source | Seconds | Mark |
|---|---|---|---|---|
| Idle | `Ani_StandBy` | own | 2.3 |  |
| Basic | `Ani_Skill01` | own | 2.9 |  |
| Light | `Ani_PassiveSkill` | own | 2.7 |  |
| Heavy | `Archer_Heavy_Shot` | joined, own | 4.3 |  |
| Ultimate | `Ani_Skill03_Full` | own | 8.1, cut at 7.6 |  |
| Hit | `Ani_Hit_L` | own | 1.6 |  |
| Heavy hit | `Ani_Hit_H` | own | 2.3 |  |
| Defeat | `Ani_Die` | own | 1.8 |  |
| Win | `Adv_Ani_Idle_Show_01` | own | 4.5 |  |
| Swap in | `Run_In` | own | 1.9 |  |

### Gilgamesh

| Move | Clip | Source | Seconds | Mark |
|---|---|---|---|---|
| Idle | `Ani_StandBy` | own | 2.0 |  |
| Basic | `Ani_Skill01` | own | 2.2 | same clip as light |
| Light | `Ani_Skill01` | own | 2.2 | same clip as basic |
| Heavy | `Ani_Skill02` | own | 3.3 |  |
| Ultimate | `Ani_Skill03` | own | 3.0 |  |
| Hit | `Ani_Hit_L` | own | 1.6 |  |
| Heavy hit | `Ani_Hit_H` | own | 2.2 |  |
| Defeat | `Ani_Die` | own | 2.0 |  |
| Win | `Ani_TeamStandBy` | own | 2.0 |  |
| Swap in | none |  | |  |

### Gintoki

| Move | Clip | Source | Seconds | Mark |
|---|---|---|---|---|
| Idle | `Gintoki_Idle` | stitched | 10.2 |  |
| Basic | `Gintoki_Basic_OneCut` | stitched | 2.6 |  |
| Light | `Gintoki_Light_VanishCut` | stitched | 2.9 |  |
| Heavy | `Gintoki_Heavy_KickAndSend` | stitched | 3.8 |  |
| Ultimate | `Gintoki_Ultimate_WhiteDemon` | stitched | 7.2 |  |
| Hit | `HSR_Hit_Light` | copied from Archer | 1.7 |  |
| Heavy hit | `HSR_Hit_Heavy` | copied from Archer | 2.3 |  |
| Defeat | `Defeat` | generic (shared recipe) | 1.4 | generic |
| Win | `Victory` | generic (shared recipe) | 1.4 | generic |
| Swap in | none |  | |  |

### Hashirama

| Move | Clip | Source | Seconds | Mark |
|---|---|---|---|---|
| Idle | `Idle` | own | 2.0 |  |
| Basic | `Basic` | own | 0.8 |  |
| Light | `Light` | own | 2.0 |  |
| Heavy | `Heavy` | own | 1.4 |  |
| Ultimate | `Ultimate` | own | 3.3 |  |
| Hit | `Hit` | own | 0.4 | same clip as heavy hit |
| Heavy hit | `Hit` | own | 0.4 | same clip as hit |
| Defeat | `Shared_mydei_defeat` | copied from Mydei | 1.9 |  |
| Win | `Victory` | own | 3.0 |  |
| Swap in | none |  | |  |

### Himeko

| Move | Clip | Source | Seconds | Mark |
|---|---|---|---|---|
| Idle | `Ani_StandBy` | own | 2.0 |  |
| Basic | `Ani_Skill01` | own | 3.2 |  |
| Light | `Ani_Skill02` | own | 4.8 |  |
| Heavy | `Ani_PassiveSkill` | own | 4.0 |  |
| Ultimate | `Ani_Skill03` | own | 2.8 |  |
| Hit | `Ani_Hit_L` | own | 1.5 |  |
| Heavy hit | `Ani_Hit_H` | own | 2.3 |  |
| Defeat | `Ani_Die` | own | 2.2 |  |
| Win | `Ani_TeamStandBy` | own | 2.0 |  |
| Swap in | `Ani_Skill01_Ready` | own | 1.1 |  |

### Jingliu

| Move | Clip | Source | Seconds | Mark |
|---|---|---|---|---|
| Idle | `Ani_StandBy` | own | 2.0 |  |
| Basic | `Ani_Skill01` | own | 3.0 |  |
| Light | `Ani_Skill02` | own | 2.5 |  |
| Heavy | `Ani_MazeAttack01` | own | 3.5, cut at 2.0 |  |
| Ultimate | `Ani_MazeSkill01` | own | 4.2, cut at 2.6 |  |
| Hit | `Ani_Hit_L` | own | 1.5 |  |
| Heavy hit | `Ani_Hit_H` | own | 2.1 |  |
| Defeat | `Ani_Die` | own | 2.0 |  |
| Win | `Ani_TeamStandBy` | own | 2.0 |  |
| Swap in | `Ani_Skill01_Ready` | own | 1.7 |  |

### Jotaro (Part 3, his default)

| Move | Clip | Source | Seconds | Mark |
|---|---|---|---|---|
| Idle | `Storm_Idle` | own | 3.4 |  |
| Basic | `Storm_Basic` | own | 0.7 |  |
| Light | `Storm_Light` | own | 2.4 |  |
| Heavy | `Storm_Heavy` | own | 0.9 |  |
| Ultimate | `Storm_Ultimate` | own | 2.9 |  |
| Hit | `Storm_Hit` | own | 0.7 |  |
| Heavy hit | `Shared_mydei_heavy_hit` | copied from Mydei | 2.2 |  |
| Defeat | `Shared_mydei_defeat` | copied from Mydei | 1.9 |  |
| Win | `Storm_Victory` | own | 3.4 |  |
| Swap in | none |  | |  |

### Jotaro (Part 4)

| Move | Clip | Source | Seconds | Mark |
|---|---|---|---|---|
| Idle | `Storm_Idle` | own | 3.4 |  |
| Basic | `Storm_Basic` | own | 0.7 |  |
| Light | `Storm_Light` | own | 2.4 |  |
| Heavy | `Storm_Heavy` | own | 0.9 |  |
| Ultimate | `Storm_Ultimate` | own | 2.9 |  |
| Hit | `Storm_Hit` | own | 0.7 |  |
| Heavy hit | `Shared_mydei_heavy_hit` | copied from Mydei | 2.2 |  |
| Defeat | `Shared_mydei_defeat` | copied from Mydei | 1.9 |  |
| Win | `Storm_Victory` | own | 3.4 |  |
| Swap in | none |  | |  |

### Kafka

| Move | Clip | Source | Seconds | Mark |
|---|---|---|---|---|
| Idle | `Ani_StandBy` | own | 2.0 |  |
| Basic | `Ani_Skill01` | own | 2.8 |  |
| Light | `Ani_MazeAttack01` | own | 3.5 |  |
| Heavy | `Ani_Skill02` | own | 3.5 |  |
| Ultimate | `Ani_Skill03` | own | 2.9 |  |
| Hit | `Ani_Hit_L` | own | 1.6 |  |
| Heavy hit | `Ani_Hit_H` | own | 2.0 |  |
| Defeat | `Ani_Die` | own | 2.8 |  |
| Win | `Ani_TeamStandBy` | own | 2.0 |  |
| Swap in | `Ani_Skill01_Ready` | own | 0.8 |  |

### Kenshiro

| Move | Clip | Source | Seconds | Mark |
|---|---|---|---|---|
| Idle | `Shared_mydei_idle` | copied from Mydei | 2.3 |  |
| Basic | `Shared_mydei_basic` | copied from Mydei | 1.9 |  |
| Light | `Shared_mydei_light` | copied from Mydei | 2.9 |  |
| Heavy | `Shared_mydei_heavy` | copied from Mydei | 3.3 |  |
| Ultimate | `Shared_mydei_ultimate` | copied from Mydei | 8.0 |  |
| Hit | `Shared_mydei_light_hit` | copied from Mydei | 1.5 |  |
| Heavy hit | `Shared_mydei_heavy_hit` | copied from Mydei | 2.2 |  |
| Defeat | `Shared_mydei_defeat` | copied from Mydei | 1.9 |  |
| Win | `Shared_mydei_victory` | copied from Mydei | 2.3 |  |
| Swap in | none |  | |  |

### Kiana (armour)

| Move | Clip | Source | Seconds | Mark |
|---|---|---|---|---|
| Idle | `Kiana_Idle` | made by our tools | 3.6 |  |
| Basic | `Kiana_Slash` | hand-made | 0.9 | same clip as ultimate |
| Light | `Kiana_Shoot` | hand-made | 0.3 |  |
| Heavy | `Kiana_Heavy_Slash + Kiana_Heavy_Headshot` | hand-made | 0.8 + 0.6 |  |
| Ultimate | `Kiana_Slash` | hand-made | 0.9 | falls back, same clip as basic |
| Hit | `Kiana_Hit` | hand-made | 0.6 | same clip as heavy hit |
| Heavy hit | `Kiana_Hit` | hand-made | 0.6 | same clip as hit |
| Defeat | `Kiana_Defeat` | hand-made | 1.4 |  |
| Win | none |  | | **no clip** |
| Swap in | none |  | |  |

### Kiana (black dress, her default)

| Move | Clip | Source | Seconds | Mark |
|---|---|---|---|---|
| Idle | `Kiana_Idle` | made by our tools | 3.6 |  |
| Basic | `Kiana_Slash` | hand-made | 0.9 | same clip as ultimate |
| Light | `Kiana_Shoot` | hand-made | 0.3 |  |
| Heavy | `Kiana_Heavy_Slash + Kiana_Heavy_Headshot` | hand-made | 0.8 + 0.6 |  |
| Ultimate | `Kiana_Slash` | hand-made | 0.9 | falls back, same clip as basic |
| Hit | `Kiana_Hit` | hand-made | 0.6 | same clip as heavy hit |
| Heavy hit | `Kiana_Hit` | hand-made | 0.6 | same clip as hit |
| Defeat | `Kiana_Defeat` | hand-made | 1.4 |  |
| Win | none |  | | **no clip** |
| Swap in | none |  | |  |

### Kiana (first outfit)

| Move | Clip | Source | Seconds | Mark |
|---|---|---|---|---|
| Idle | `Kiana_Idle` | hand-made | 3.6 |  |
| Basic | `Kiana_Slash` | hand-made | 0.9 | same clip as ultimate |
| Light | `Kiana_Shoot` | hand-made | 0.3 |  |
| Heavy | `Kiana_Heavy_Slash + Kiana_Heavy_Headshot` | hand-made | 0.8 + 0.6 |  |
| Ultimate | `Kiana_Slash` | hand-made | 0.9 | falls back, same clip as basic |
| Hit | `Kiana_Hit` | hand-made | 0.6 | same clip as heavy hit |
| Heavy hit | `Kiana_Hit` | hand-made | 0.6 | same clip as hit |
| Defeat | `Kiana_Defeat` | hand-made | 1.4 |  |
| Win | none |  | | **no clip** |
| Swap in | none |  | |  |

### Madara

| Move | Clip | Source | Seconds | Mark |
|---|---|---|---|---|
| Idle | `Madara_Idle_Stand` | hand-made | 7.0 |  |
| Basic | `Madara_Basic_GunbaiStrike` | stitched | 2.6 |  |
| Light | `Madara_Light_GreatFire` | hand-made | 5.2 |  |
| Heavy | `Madara_Heavy_SusanooSweep` | hand-made | 4.1 |  |
| Ultimate | `Madara_Ultimate_TengaiShinsei` | hand-made | 17.0 |  |
| Hit | `Madara_Hit_Light` | hand-made | 0.5 |  |
| Heavy hit | `Madara_Hit_Heavy` | hand-made | 1.3 |  |
| Defeat | `Madara_Defeat` | hand-made | 2.2 |  |
| Win | `Madara_Victory` | hand-made | 2.6 |  |
| Swap in | `Madara_Entrance` | hand-made | 2.2 |  |

### Mash

| Move | Clip | Source | Seconds | Mark |
|---|---|---|---|---|
| Idle | `Shared_mydei_idle` | copied from Mydei | 2.3 |  |
| Basic | `Mash_Basic_ShieldStrike` | hand-made | 2.3 |  |
| Light | `Mash_Light_CombatTechnique` | hand-made | 2.3 |  |
| Heavy | `Mash_Heavy_GuardiansProtection` | stitched | 3.2 |  |
| Ultimate | `Mash_Ultimate_Camelot` | stitched | 10.5 |  |
| Hit | `Shared_mydei_light_hit` | copied from Mydei | 1.5 |  |
| Heavy hit | `Shared_mydei_heavy_hit` | copied from Mydei | 2.2 |  |
| Defeat | `Shared_mydei_defeat` | copied from Mydei | 1.9 |  |
| Win | `Shared_mydei_victory` | copied from Mydei | 2.3 |  |
| Swap in | none |  | |  |

### Minato

| Move | Clip | Source | Seconds | Mark |
|---|---|---|---|---|
| Idle | `Idle` | own | 1.7 |  |
| Basic | `Basic` | own | 0.7 |  |
| Light | `Light` | own | 2.3 |  |
| Heavy | `Heavy` | own | 2.0 |  |
| Ultimate | `Ultimate` | own | 4.0 |  |
| Hit | `Hit` | own | 0.4 | same clip as heavy hit |
| Heavy hit | `Hit` | own | 0.4 | same clip as hit |
| Defeat | `Shared_mydei_defeat` | copied from Mydei | 1.9 |  |
| Win | `Victory` | own | 3.0 |  |
| Swap in | none |  | |  |

### Mydei

| Move | Clip | Source | Seconds | Mark |
|---|---|---|---|---|
| Idle | `Ani_StandBy` | own | 2.3 |  |
| Basic | `Mydei_Basic_ColdPunch` | hand-made | 2.8 |  |
| Light | `Ani_MazeAttack01` | own | 2.9, cut at 0.8 |  |
| Heavy | `Ani_Skill02` | own | 3.3, cut at 2.6 |  |
| Ultimate | `Ani_Skill03_Full` | own | 8.0, cut at 5.8 |  |
| Hit | `Ani_Hit_L` | own | 1.5 |  |
| Heavy hit | `Ani_Hit_H` | own | 2.2 |  |
| Defeat | `Ani_Die` | own | 1.9 |  |
| Win | `Ani_TeamStandBy` | own | 2.3 |  |
| Swap in | `Ani_Skill01_Ready` | own | 3.3 |  |

### Phainon

| Move | Clip | Source | Seconds | Mark |
|---|---|---|---|---|
| Idle | `Ani_StandBy` | own | 2.0 |  |
| Basic | `Ani_Skill01` | own | 2.2 |  |
| Light | `Ani_MazeAttack01` | own | 3.3 |  |
| Heavy | `Phainon_Heavy_Skyfall` | stitched | 3.7 |  |
| Ultimate | `Ani_Skill03` | own | 2.4 |  |
| Hit | `Ani_Hit_L` | own | 1.6 |  |
| Heavy hit | `Ani_Hit_H` | own | 2.2 |  |
| Defeat | `Ani_Die` | own | 1.9 |  |
| Win | `Ani_TeamStandBy` | own | 2.0 |  |
| Swap in | `Ani_Skill01_Ready` | own | 3.3 |  |

### Raiden Mei

| Move | Clip | Source | Seconds | Mark |
|---|---|---|---|---|
| Idle | `Idle` | generic (shared recipe) | 3.6 | generic |
| Basic | `Set_Attack` | generic (stock) | 0.5 | generic |
| Light | `Stock_Magic_Spell_Casting` | generic (stock) | 4.3 | generic |
| Heavy | `HeavySlash` | generic (shared recipe) | 0.8 | generic |
| Ultimate | `Stock_Sword_And_Shield_Casting` | generic (stock) | 3.0 | generic |
| Hit | `Hit` | generic (shared recipe) | 0.6 | generic, same clip as heavy hit |
| Heavy hit | `Hit` | generic (shared recipe) | 0.6 | generic, same clip as hit |
| Defeat | `Defeat` | generic (shared recipe) | 1.4 | generic |
| Win | `Victory` | generic (shared recipe) | 1.4 | generic |
| Swap in | none |  | |  |

### Saber

| Move | Clip | Source | Seconds | Mark |
|---|---|---|---|---|
| Idle | `Ani_StandBy` | own | 2.0 |  |
| Basic | `Ani_Skill01` | own | 2.7 |  |
| Light | `Ani_MazeSkill01` | own | 2.2 |  |
| Heavy | `Ani_Skill02` | own | 3.8 |  |
| Ultimate | `Ani_Skill03_Full` | own | 7.1, cut at 3.9 |  |
| Hit | `Ani_Hit_L` | own | 1.5 |  |
| Heavy hit | `Ani_Hit_H` | own | 2.1 |  |
| Defeat | `Ani_Die` | own | 1.9 |  |
| Win | `Ani_TeamStandBy` | own | 2.0 |  |
| Swap in | `Ani_Skill01_Ready` | own | 1.3 |  |

### Shirou

| Move | Clip | Source | Seconds | Mark |
|---|---|---|---|---|
| Idle | `Shared_mydei_idle` | copied from Mydei | 2.3 |  |
| Basic | `Shirou_Basic_PipeStrike` | stitched | 3.0 |  |
| Light | `Shirou_Light_KanshouBakuya` | hand-made | 2.8 |  |
| Heavy | `Shirou_Basic_TraceOn` | hand-made | 2.6 |  |
| Ultimate | `Shirou_Ultimate_UnlimitedBladeWorks` | hand-made | 7.4 |  |
| Hit | `Shared_mydei_light_hit` | copied from Mydei | 1.5 |  |
| Heavy hit | `Shared_mydei_heavy_hit` | copied from Mydei | 2.2 |  |
| Defeat | `Shared_mydei_defeat` | copied from Mydei | 1.9 |  |
| Win | `Shared_mydei_victory` | copied from Mydei | 2.3 |  |
| Swap in | none |  | |  |

### Shisui

| Move | Clip | Source | Seconds | Mark |
|---|---|---|---|---|
| Idle | `Idle` | own | 1.4 |  |
| Basic | `Basic` | own | 0.8 |  |
| Light | `Light` | own | 2.9 |  |
| Heavy | `Heavy` | own | 1.2 |  |
| Ultimate | `Ultimate` | own | 3.9 |  |
| Hit | `Hit` | own | 0.4 | same clip as heavy hit |
| Heavy hit | `Hit` | own | 0.4 | same clip as hit |
| Defeat | `Shared_mydei_defeat` | copied from Mydei | 1.9 |  |
| Win | `Victory` | own | 3.0 |  |
| Swap in | none |  | |  |

### Sonic

| Move | Clip | Source | Seconds | Mark |
|---|---|---|---|---|
| Idle | `Shared_shadow_Idle` | copied from Shadow | 1.1 |  |
| Basic | `Shared_shadow_Basic` | copied from Shadow | 1.9 |  |
| Light | `Shared_shadow_Light` | copied from Shadow | 1.3 |  |
| Heavy | `Shared_shadow_Heavy` | copied from Shadow | 2.6 |  |
| Ultimate | `Shared_shadow_Ultimate` | copied from Shadow | 3.6 |  |
| Hit | `Shared_shadow_Hit` | copied from Shadow | 0.4 | same clip as heavy hit |
| Heavy hit | `Shared_shadow_Hit` | copied from Shadow | 0.4 | same clip as hit |
| Defeat | `Shared_shadow_Defeat` | copied from Shadow | 1.2 |  |
| Win | `SonicVictory` | hand-made | 1.2 |  |
| Swap in | none |  | |  |

### Welt

| Move | Clip | Source | Seconds | Mark |
|---|---|---|---|---|
| Idle | `Ani_StandBy` | own | 1.7 |  |
| Basic | `Ani_Skill01` | own | 2.5 |  |
| Light | `Ani_Skill02` | own | 3.4 |  |
| Heavy | `Ani_MazeSkill01` | own | 4.8 |  |
| Ultimate | `Ani_Skill03_Full` | own | 8.0, cut at 6.3 |  |
| Hit | `Ani_Hit_L` | own | 1.0 |  |
| Heavy hit | `Ani_Hit_H` | own | 2.0 |  |
| Defeat | `Ani_Die` | own | 1.4 |  |
| Win | `Adv_Ani_Idle_Show_01` | own | 6.8 |  |
| Swap in | `Run_In` | own | 1.9 |  |

### DIO (hidden)

| Move | Clip | Source | Seconds | Mark |
|---|---|---|---|---|
| Idle | `Idle` | own | 2.7 |  |
| Basic | `Basic` | own | 0.9 |  |
| Light | `Light` | own | 2.4 |  |
| Heavy | `Heavy` | own | 1.0 |  |
| Ultimate | `Ultimate` | own | 2.6 |  |
| Hit | `Hit` | own | 0.7 | same clip as heavy hit |
| Heavy hit | `Hit` | own | 0.7 | same clip as hit |
| Defeat | `Shared_mydei_defeat` | copied from Mydei | 1.9 |  |
| Win | `Victory` | own | 3.7 |  |
| Swap in | none |  | |  |

### Giorno (hidden)

| Move | Clip | Source | Seconds | Mark |
|---|---|---|---|---|
| Idle | `Idle` | own | 3.2 |  |
| Basic | `Basic` | own | 0.7 |  |
| Light | `Light` | own | 2.4 |  |
| Heavy | `Heavy` | own | 1.5 |  |
| Ultimate | `Ultimate` | own | 2.0 |  |
| Hit | `Hit` | own | 0.7 | same clip as heavy hit |
| Heavy hit | `Hit` | own | 0.7 | same clip as hit |
| Defeat | `Shared_mydei_defeat` | copied from Mydei | 1.9 |  |
| Win | `Victory` | own | 3.5 |  |
| Swap in | none |  | |  |

### Jiraiya (hidden)

| Move | Clip | Source | Seconds | Mark |
|---|---|---|---|---|
| Idle | `Idle` | own | 1.6 |  |
| Basic | `Basic` | own | 1.2 |  |
| Light | `Light` | own | 2.3 |  |
| Heavy | `Heavy` | own | 1.4 |  |
| Ultimate | `Ultimate` | own | 2.4 |  |
| Hit | `Hit` | own | 0.4 | same clip as heavy hit |
| Heavy hit | `Hit` | own | 0.4 | same clip as hit |
| Defeat | `Shared_mydei_defeat` | copied from Mydei | 1.9 |  |
| Win | `Victory` | own | 2.9 |  |
| Swap in | none |  | |  |

### Jolyne (hidden)

| Move | Clip | Source | Seconds | Mark |
|---|---|---|---|---|
| Idle | `Idle` | own | 1.7 |  |
| Basic | `Basic` | own | 0.6 |  |
| Light | `Light` | own | 2.4 |  |
| Heavy | `Heavy` | own | 0.9 |  |
| Ultimate | `Ultimate` | own | 3.6 |  |
| Hit | `Hit` | own | 0.7 | same clip as heavy hit |
| Heavy hit | `Hit` | own | 0.7 | same clip as hit |
| Defeat | `Shared_mydei_defeat` | copied from Mydei | 1.9 |  |
| Win | `Victory` | own | 3.4 |  |
| Swap in | none |  | |  |

### Joseph (hidden)

| Move | Clip | Source | Seconds | Mark |
|---|---|---|---|---|
| Idle | `Idle` | own | 18.4 |  |
| Basic | `Basic` | own | 0.7 |  |
| Light | `Light` | own | 1.8 |  |
| Heavy | `Heavy` | own | 1.0 |  |
| Ultimate | `Ultimate` | own | 3.7 |  |
| Hit | `Hit` | own | 0.7 | same clip as heavy hit |
| Heavy hit | `Hit` | own | 0.7 | same clip as hit |
| Defeat | `Shared_mydei_defeat` | copied from Mydei | 1.9 |  |
| Win | `Victory` | own | 3.4 |  |
| Swap in | none |  | |  |

### Josuke (hidden)

| Move | Clip | Source | Seconds | Mark |
|---|---|---|---|---|
| Idle | `Idle` | own | 2.4 |  |
| Basic | `Basic` | own | 0.7 |  |
| Light | `Light` | own | 2.4 |  |
| Heavy | `Heavy` | own | 0.9 |  |
| Ultimate | `Ultimate` | own | 8.1 |  |
| Hit | `Hit` | own | 0.7 | same clip as heavy hit |
| Heavy hit | `Hit` | own | 0.7 | same clip as hit |
| Defeat | `Shared_mydei_defeat` | copied from Mydei | 1.9 |  |
| Win | `Victory` | own | 3.4 |  |
| Swap in | none |  | |  |

### Kurama (hidden)

| Move | Clip | Source | Seconds | Mark |
|---|---|---|---|---|
| Idle | `Kurama_Idle` | in the model file | | length not read |
| Basic | none |  | | **no clip** |
| Light | none |  | | **no clip** |
| Heavy | none |  | | **no clip** |
| Ultimate | none |  | | **no clip** |
| Hit | none |  | | **no clip** |
| Heavy hit | none |  | | **no clip** |
| Defeat | none |  | | **no clip** |
| Win | none |  | | **no clip** |
| Swap in | none |  | |  |

### Lancer (hidden)

| Move | Clip | Source | Seconds | Mark |
|---|---|---|---|---|
| Idle | `Ani_StandBy` | own | 2.0 |  |
| Basic | `Ani_Skill01` | own | 2.8 |  |
| Light | `Ani_MazeAttack01` | own | 1.5 |  |
| Heavy | `Ani_Skill02` | own | 3.8 |  |
| Ultimate | `Ani_Skill03` | own | 4.6, cut at 3.0 |  |
| Hit | `Ani_Hit_L` | own | 1.6 |  |
| Heavy hit | `Ani_Hit_H` | own | 2.2 |  |
| Defeat | `Ani_Die` | own | 2.5 |  |
| Win | `Ani_TeamStandBy` | own | 2.0 |  |
| Swap in | `Ani_Skill01_Ready` | own | 1.3 |  |

### Naruto (hidden)

| Move | Clip | Source | Seconds | Mark |
|---|---|---|---|---|
| Idle | `Idle` | own | 2.0 |  |
| Basic | `Basic` | own | 0.8 |  |
| Light | `Light` | own | 1.2 |  |
| Heavy | `Heavy` | own | 1.7 |  |
| Ultimate | `Ultimate` | own | 2.8 |  |
| Hit | `Hit` | own | 0.4 | same clip as heavy hit |
| Heavy hit | `Hit` | own | 0.4 | same clip as hit |
| Defeat | `Shared_mydei_defeat` | copied from Mydei | 1.9 |  |
| Win | `Victory` | own | 3.0 |  |
| Swap in | none |  | |  |

### Silver Wolf (hidden)

| Move | Clip | Source | Seconds | Mark |
|---|---|---|---|---|
| Idle | `Ani_StandBy` | own | 2.0 |  |
| Basic | `Ani_Skill01` | own | 3.0 |  |
| Light | `Ani_MazeAttack01` | own | 1.5 |  |
| Heavy | `Ani_Skill02` | own | 1.4 |  |
| Ultimate | `Ani_Skill03_Ready` | own | 2.0 |  |
| Hit | `Ani_Hit_L` | own | 1.6 |  |
| Heavy hit | `Ani_Hit_H` | own | 2.1 |  |
| Defeat | `Ani_Die` | own | 1.4 |  |
| Win | `Ani_TeamStandBy` | own | 2.0 |  |
| Swap in | `Ani_Skill01_Ready` | own | 1.1 |  |

### Train (hidden)

| Move | Clip | Source | Seconds | Mark |
|---|---|---|---|---|
| Idle | `Ani_StandBy` | own | 2.0 |  |
| Basic | `Ani_Skill01` | own | 2.0 |  |
| Light | `Ani_Skill11` | own | 2.0 |  |
| Heavy | `Ani_Skill02` | own | 2.6 |  |
| Ultimate | `Ani_Skill03` | own | 2.7 |  |
| Hit | `Ani_Hit_L` | own | 1.6 |  |
| Heavy hit | `Ani_Hit_H` | own | 2.2 |  |
| Defeat | `Ani_Die` | own | 2.0 |  |
| Win | `Ani_TeamStandBy` | own | 2.0 |  |
| Swap in | `Ani_Skill01_Ready` | own | 1.0 |  |

### Train (Boothill outfit) (hidden)

| Move | Clip | Source | Seconds | Mark |
|---|---|---|---|---|
| Idle | `Ani_StandBy` | own | 2.0 |  |
| Basic | `Ani_Skill01` | own | 2.0 |  |
| Light | `Ani_Skill11` | own | 2.0 |  |
| Heavy | `Ani_Skill02` | own | 2.6 |  |
| Ultimate | `Ani_Skill03` | own | 2.7 |  |
| Hit | `Ani_Hit_L` | own | 1.6 |  |
| Heavy hit | `Ani_Hit_H` | own | 2.2 |  |
| Defeat | `Ani_Die` | own | 2.0 |  |
| Win | `Ani_TeamStandBy` | own | 2.0 |  |
| Swap in | `Ani_Skill01_Ready` | own | 1.0 |  |
