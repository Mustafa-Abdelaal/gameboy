# Where to get JoJo and Genshin heroes with their own animations (31 December 2026)

> **Read this first**
> JoJo: free mods carry the game's real animation files, so you don't need to buy the game. 7 downloads below.
> Genshin: nothing to download. The game is installed; what is missing is one converter we write ourselves.

## Words used here

- **Model**: the 3D body and its pictures. **Skeleton**: the bones inside it that make it move.
- **Animation** (or **clip**): one saved movement, such as a punch or standing still.
- **Mod**: a free file made by a player that changes a game. It often holds copies of the game's own files.
- **Stand**: the ghost-like fighter beside a JoJo hero (Star Platinum, The World).
- **`.xfbin`**: the file type of CyberConnect2, the studio behind the Naruto Storm games and JoJo All-Star Battle R (**ASBR**).
  In ASBR a file ending `bod1` is a fighter's model, and one ending `mot1` is all of his animations.
- **Converter**: our own script that turns a game's files into `.glb`, the 3D file our game reads.

## Route 1: JoJo

### Which game

| Game | Usable? | How sure |
|---|---|---|
| All-Star Battle R (PC, on Steam, paid) | **Yes, use this one.** Mods carry its models and animations | Checked: file lists of mods, and files already in `inbox/` |
| Eyes of Heaven | Only on PlayStation, so we can't read the game itself. Our Jotaro and Star Platinum models came from packs of it (models only) | Fairly sure: a web search found PlayStation store pages and no PC version |

ASBR does not seem to be installed on this PC (I looked in the usual game folders).

### What works

- **The animation files are in free mods.** Nexus Mods (a mod website) can list the files inside a mod without downloading
  it. Every fighter wanted here has at least one mod holding his full `mot1` file. Checked.
- **One mod holds almost everything.** "UmaJoJo" swaps the fighters' looks for other characters and ships animation files
  for the whole roster, Stands included (86 `mot1` files in the one older version I counted). We would take only the
  animations from it. It is the only mod I found with The World's, Gold Experience's and Crazy Diamond's own files.
- **Our Naruto Storm tools should fit.** Checked today without opening Blender:
  - The reader inside our Blender add-on opens Josuke's `mot1` file and finds 191 animations.
  - All 51 bones in our Storm bone map (`tools/anim/bonemaps/storm.json`, the table that says which of their bones is which
    of ours) exist on the Josuke, Crazy Diamond, Jotaro, Star Platinum, Jolyne and Stone Free models.
- **Not yet tried:** actually converting a JoJo hero and seeing him move.

### Formats and tools

| Thing | Detail |
|---|---|
| Files | `.xfbin`, in `data_win32\spc\`. Codes: `3dio` DIO, `3wld` The World, `3jtr`/`4jtr` Jotaro (Part 3/4), `3stp` Star Platinum, `4jsk` Josuke, `4crd` Crazy Diamond, `5grn` Giorno, `5gex` Gold Experience, `2jsp` young Joseph, `3jsp` old Joseph, `6jln` Jolyne, `6stf` Stone Free |
| Reader | The free Blender add-on `cc2_xfbin_blender`; version 1.6.0 is installed and has special handling for JoJo files |
| Where it runs | Blender on Windows, or Linux Blender through `tools/storm/blender.sh` |
| Our converter | `tools/storm/export.py` takes a plan naming one `bod1` model and its animation files, and writes a `.glb` |

### What the converter still needs for JoJo

- A JoJo plan file naming `bod1` and `mot1`. The clip sorting in `tools/storm/list.py` goes by Naruto's names.
- JoJo's clip names, as seen in Josuke's file: `bas` (standing and moving), `atk` (normal attacks), `spa` (probably special
  moves), `hha` (probably the big super move), `dmg` (being hit), `dem` (intros and wins). A first guess for our moves:
  basic from `atk`, light and heavy from `spa`, ultimate from `hha`. Nobody has watched them.
- A Stand is a second model with its own file. We already have one Stand set up as a companion
  (`content/presentation/companions/star_platinum.tres`).
- The camera moves are inside `mot1` too (33 in Josuke's). Our converter does not turn them into anything yet. Effects
  (flames, glows) are not converted either.

### Hero by hero

| Hero | Model | Animations |
|---|---|---|
| Josuke + Crazy Diamond | have, in `inbox/` | Josuke: have (his file moves Crazy Diamond in only 10 clips). Crazy Diamond's own: row 1 |
| Jotaro Part 4 (already in the game) | have (from an Eyes of Heaven pack) | row 4 (or row 1). Not checked that they fit this model's skeleton |
| Jotaro Part 3 + Star Platinum | have, in `inbox/` | row 3 (or row 1) |
| Jolyne + Stone Free | have, in `inbox/` | row 1 (Jolyne also row 2) |
| DIO + The World | row 5 | DIO: row 2. Both: row 1 |
| Giorno + Gold Experience | row 6 | Giorno: row 2. Both: row 1 |
| Joseph (young) | row 7 | row 1 |

This changes one plan in the queue: the JoJo row (H22) expects Jolyne to use borrowed moves. Her real ones are available.
The Kenshiro port in `inbox/` replaces Jonathan's costumes, and Jonathan's animation file is in rows 1 and 2.

### Uncertain

- UmaJoJo's animation files may have small changes made for its new characters (some differ in size from other copies).
- Nexus lists the contents of UmaJoJo's older files, not of today's download (updated 25 December). The older files
  together held every character in the table above.
- Which code is which fighter comes from the names of the mods that use it. That `hha` and `spa` are the supers and specials
  is my guess.

### What a helper can build now, with no download

1. Josuke and Crazy Diamond through the Storm tools, from `inbox/`. This proves the route.
2. Jotaro's six costumes and Star Platinum's model, as the queue already asks.
3. Jolyne's and Stone Free's models.

### Other finds (not on the list)

- Thunderstore, the mod site for the game Risk of Rain 2, has DIO with The World and others taken from ASBR, about 15 MB plus
  a 7 MB base package: <https://thunderstore.io/package/kavahn/JJBA_Dio/>. A backup only: it is in another file type that
  nobody here has tried. These zips can hold `.dll` program files, which we never run.

## Route 2: Genshin Impact

### What works (from `docs/pipeline/genshin-import.md`, proven on Raiden Shogun, game version 7.3.0)

- The game is installed, and the same exporter we use for Star Rail (AnimeStudio, <https://github.com/Escartem/AnimeStudio>)
  reads it with `--game GI`. No keys needed. It runs on Windows.
- It gives the animation clips and textures. It gives the model once the right data blocks (the game's packed files) are
  copied together; that last step has **not been run yet**, so a body with its skin is not proven.

### What is different from Star Rail

- **Body movement is stored as "muscle values"**: how far each muscle bends, not how each bone turns. Our converter can't
  read that. A **new script, `tools/gi/muscles.py`**, has to turn muscle values into bone turns using the hero's **Avatar**
  (the model's own table for doing that). The doc already writes out the sums. This one script unlocks every Genshin hero.
- A search found no free tool that does this outside the Unity editor (the engine Genshin is built in). One search is not
  proof that none exists.
- The camera for the burst (Genshin's ultimate) was not found for playable Raiden.
- Building the list of names takes about 85 minutes, and it only holds names you asked for. So ask for all of them at once.

### Heroes the queue names (row H11)

Raiden Shogun first, then Albedo, Alhaitham, Arlecchino, Bennett, Candace, Cyno, Diluc, Durin, Eula, Furina, Hu Tao, Kazuha,
Kaveh, Klee, Lisa, Mavuika, Nahida, Navia, Neuvillette, Sethos, Skirk, Tartaglia, Thoma, Xiao, Varka, Yae Miko, Zhongli,
Anastasya, Mitya, Nicole, and La Signora if the game holds her. **Which of these are in the installed game is not checked.**
The only name list built so far holds Raiden.

### Fallbacks, if the muscle script fails

- Play the clips inside the free Unity editor and save them as bone movement. Needs a large install and a Unity account.
  Not tried.
- HoYoverse (Genshin's maker) gives out free models with skeletons for MMD, a free 3D dance program
  (<https://steamcommunity.com/workshop/filedetails/discussion/2252304893/3099012755243738347>). This came from a search
  summary I did not open. They solve the body, not the animations, and one download site asks for a phone number.

### What a helper can build now, with no download

1. `tools/gi/muscles.py`, proven on Raiden's clips already in `inbox/genshin_raiden_shogun/`.
2. Raiden's model export from the listed blocks (`tools/gi/gi_model.sh`).
3. One name list for every hero above (one long pass).

## The owner's click list

All free, all on Nexus Mods, and you need to be logged in with your free account. For each row: open the page (it opens on
the **Files** tab), find the file named, press **Manual Download**, then **Slow Download**. Save the zip as it is; a helper
unpacks it. If you only do one, do row 1.

| # | What it is | Page | Which file | Size | Save in | What it unlocks |
|---|---|---|---|---|---|---|
| 1 | UmaJoJo: animations for the whole roster | <https://www.nexusmods.com/jojosbizarreadventureallstarbattler/mods/1608?tab=files> | "UmaJoJo - Full Roster (NoAiArt)" | 1.0 GB | `F:\Projects\gameboy\inbox\jojo_all_animations` | Animations for every hero above, including all their Stands |
| 2 | Eyes of Heaven Intro Animations: ASBR fighters' files with other intros | <https://www.nexusmods.com/jojosbizarreadventureallstarbattler/mods/617?tab=files> | main file, "Eyes of Heaven Intro Animations" | 36 MB | `F:\Projects\gameboy\inbox\jojo_eoh_intros` | DIO, Giorno, Josuke, Jolyne, Jonathan, old Joseph, Pucci. A second copy to check row 1 against |
| 3 | Jotaro's time stop, Part 3 | <https://www.nexusmods.com/jojosbizarreadventureallstarbattler/mods/1113?tab=files> | "Jotaro's EOH Time Stop" | 2 MB | `F:\Projects\gameboy\inbox\jojo_jotaro3_animations` | Star Platinum and Part 3 Jotaro animations from a close-to-original source |
| 4 | The same, Part 4 | same page as row 3 | optional file "Jotaro's EOH Time Stop - Part 4" | 2 MB | `F:\Projects\gameboy\inbox\jojo_jotaro4_animations` | ASBR's Part 4 Jotaro animations (fit on our present Jotaro model not checked) |
| 5 | Ultimate DIO Anime Mod Pack | <https://www.nexusmods.com/jojosbizarreadventureallstarbattler/mods/1167?tab=files> | main file | 145 MB | `F:\Projects\gameboy\inbox\jojo_dio` | DIO's model (five costumes) and The World's model |
| 6 | Giorno Giovanna Anime Mod | <https://www.nexusmods.com/jojosbizarreadventureallstarbattler/mods/677?tab=files> | main file | 41 MB | `F:\Projects\gameboy\inbox\jojo_giorno` | Giorno, Gold Experience and (probably) Gold Experience Requiem models |
| 7 | Joseph Joestar Anime Mod | <https://www.nexusmods.com/jojosbizarreadventureallstarbattler/mods/532?tab=files> | "Joseph Joestar Anime Mod (Celshaded)" | 16 MB | `F:\Projects\gameboy\inbox\jojo_joseph` | Young Joseph's model |

Genshin: no clicks.

## Not found or refused

- The Models Resource refused an automated visit (in today's earlier mod search). Not pushed further.
- Nexus was read only through its official interface for programs. That gives file lists but no downloads for a free account.
- Not checked: the converter on a real JoJo hero; whether a Stand's animations from row 1 sit right on the original Stand
  model; how to unpack ASBR itself (not needed unless you buy it); which Genshin names are in the installed game.

## Queue rows to add

Ready to paste into `docs/queue.md`. The numbers H51 to H55 were unused in the copy I read; renumber if taken.

| Item | State | Model | Needs |
|---|---|---|---|
| H51 JoJo proof: Josuke and Crazy Diamond with their own animations (first step of the JoJo row, H22) | READY | Sonnet | no download. `tools/storm/export.py` with a JoJo plan, bone map `storm.json`; research page `docs/research/2026-12-31/asset-sources-jojo-genshin.md`. Done when he plays four of his own clips in a battle |
| H52 Jolyne with her own moves and Stone Free | FOR OWNER (needs download 1 of the research page's click list) | Sonnet | after H51. Replaces the borrowed moves H22 expected |
| H53 DIO and The World, Giorno and Gold Experience, Joseph | FOR OWNER (needs downloads 1, 5, 6, 7) | Sonnet | after H51, one hero per helper |
| H54 Jotaro and Star Platinum: real animations | FOR OWNER (needs download 3 and 4, or 1) | Sonnet | after H51. First check they fit our present Jotaro model's skeleton. His present moves stay until the new ones are seen |
| H55 One Genshin name list for every hero in row H11, saying which names the game holds | READY | Haiku | no download. `tools/gi/gi_export.py map` with all names in one pattern, through `tools/heavy.sh`, about 85 minutes. The muscle script is H10's run 2, already in the queue |

## Sources

- Repo: `docs/queue.md` (rows H10, H11, H20, H22), `docs/pipeline/storm-import.md`, `docs/pipeline/genshin-import.md`,
  `docs/assets/jotaro.md`, `reports/morning/2026-12-31-demo/mod_scout/finds.md`
- Nexus Mods, ASBR mods (file lists read through the official interface): the pages linked in the click list
- Blender add-on: <https://github.com/SutandoTsukai181/cc2_xfbin_blender>
- Exporter: <https://github.com/Escartem/AnimeStudio>
- Eyes of Heaven on PlayStation: <https://www.playstation.com/en-au/games/jojos-bizarre-adventure-eyes-of-heaven/>
- All-Star Battle R on Steam: <https://store.steampowered.com/app/1372110/>
