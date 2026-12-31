# Where to get a full model with fighting moves for the heroes that lack one (31 December 2026)

> **Read this first**
> A 12-minute web search for where each problem hero's body and own moves can be found. Nothing was downloaded, and most pages were read only through search summaries.
> Verdict: JoJo and Naruto have a route we already own tools for. Jujutsu Kaisen has a real new route (the game Cursed Clash). Inazuma, Muramasa, Berserker and Train have no ready source with moves.
> Next step: run the Josuke test conversion, then open the Sasuke mod pack that the roster already names.

## Words used here

- **Model or body:** the 3D shape of a character. **Skeleton (rig):** the bones inside it that let it move.
- **Clip or animation:** one saved movement, such as a punch.
- **Rip:** files pulled out of a game by a fan.
- **Extraction tool:** a free program that opens a game's packed files and saves the models out.
- **Mod:** a free file made by a player that changes a game. It often holds copies of the game's own files.
- **`.xfbin`:** the file type of the Naruto Storm and JoJo All-Star Battle R games. Our converter `tools/storm/export.py` already reads it.
- **Unreal Engine:** a common game engine. Its games all pack files the same way, and one free program, **FModel**, opens them.
- **Noesis:** a free model viewer that reads many game formats through small add-on scripts.
- **How sure:** "read" means I opened the page. "search summary" means I only saw the search engine's summary of it. "memory" means I know it but found no page tonight.

## One row per hero

| Hero | Best source | What is in it | Format | Link to click | How sure | Effort to reach Godot |
|---|---|---|---|---|---|---|
| **Sasuke** | Naruto Storm Connections (or Storm 4), through a free mod that carries his files. `docs/roster.md` line 91 says one was already found, not downloaded | In the game: body, pictures, skeleton, all his fighting clips. In a mod: whatever its maker changed, so check that a body file (`bod1`) is inside | `.xfbin` | Mod list for the game: https://nexusmods.com/narutoxborutoultimateninjastormconnections/mods/toprecent | Game holds him: sure. That a mod has his body file: not checked | **Small.** Same route as our other Naruto heroes |
| **Tsunade** | Same game, same route. Roster line 96 says a mod pack with her was found | Same | `.xfbin` | Same list | Same | **Small** |
| **Kakashi (teen)** | Same game. He is a separate fighter from adult Kakashi (memory). Roster line 97: a Kakashi pack was found, teen or adult not checked | Same | `.xfbin` | Same list | Medium: the found pack may be the adult | **Small**, once the right pack is confirmed |
| **Obito (teen)** | Same as teen Kakashi (roster line 102) | Same | `.xfbin` | Same list | Medium | **Small**, once confirmed |
| **Hanabi** | Same game; she is a playable fighter in Storm 4 and Connections (memory). No mod with her was found, tonight or before | Body and clips exist only in the game's own files as far as I know | `.xfbin` | Same list, search "Hanabi" | Low | **Medium:** needs the game's files or a mod nobody has found yet |
| **Gojo** | Jujutsu Kaisen: Cursed Clash (PC, an Unreal Engine game). A fan page holds what is needed to open its files, and lists Gojo and "Teen Gojo" by name | In the game: body, pictures, skeleton, fighting clips. This is the anime look (season 1), so it also fixes the "wrong look" worry | Unreal files. FModel saves bodies as `.psk` and clips as `.psa`; a free Blender add-on reads both | Fan page: https://github.com/MadMax1960/JJK-CC-Resources . Blender add-on: https://github.com/DarklightGames/io_scene_psk_psa | Page lists the heroes: read. That clips come out cleanly for this game: **not confirmed by any page** | **Medium to large.** A new route for us, and it needs the game's files (the game is paid) |
| **Yuji** | Same game. The fan page lists Yuji. This is early-story Yuji, the look wanted | Same | Same | Same | Same | Same; shares all the work with Gojo |
| **Sukuna** | Same game. The fan page lists Sukuna (in Yuji's body, the anime look) | Same | Same | Same | Same | Same |
| *Gojo and Yuji, body only* | A mod for another game says its models are rips of Cursed Clash "found online". Gojo and Yuji are in its list, Sukuna is not | Body only, no clips. Its author notes curled fingers on many models | Unity mod files | https://thunderstore.io/c/lethal-company/p/inki/JujutsuKaisenSuits | Search summary | No gain over what we have unless our bodies are the wrong look |
| **Muramasa** | **None found.** He is not a fighter in Fate/Samurai Remnant or Fate/Extella Link (memory). Fate/Grand Order (the phone game) draws him as flat pieces, which is what we have. Searches of Sketchfab and DeviantArt found only swords | Nothing with a 3D body and moves | - | - | Fairly sure there is no ready source | **Large.** Keep the roster's verdict: another model, or build the body from a similar hero |
| **Berserker (Heracles)** | **No ready source with moves found.** Lead from memory: the older fighting game Fate/unlimited codes (PlayStation 2 and PSP) has him as a full fighter. I found no page offering its files or a tool | Lead only | Unknown | - | Low | **Large.** Quicker: lend him moves from a big bruiser we already have |
| **Gouenji (Axel Blaze)** | Inazuma Eleven: Victory Road (PC). A forum thread has a Noesis script that opens some of the game's model files, and a tool for the pictures. A game-history wiki says the beta demo probably holds every older character's model | Body and pictures for some models. **No one reports getting animations out** | `.g4md` and `.g4pkm` models, `.g4tx` pictures | Thread: https://www.vg-resource.com/printthread.php?tid=42937 . Wiki: https://tcrf.net/Inazuma_Eleven:_Victory_Road | Search summary | **Large**, and it would still give no moves. Our body is fine; borrow moves |
| **Endou (Mark Evans)** | Same as Gouenji | Same | Same | Same | Same | Same |
| **Train Heartnet** | **None.** He is not a fighter in Jump Force (a search of its roster lists found him only on a fan wish list). His only 3D game is a 2006 PlayStation 2 one (memory); no rip or tool was found | Nothing | - | - | Fairly sure | Keep tonight's plan: Boothill's body and gun clips (`docs/research/2026-12-31/train-gun-clips.md`) |
| **DIO, Giorno, Joseph, Jolyne** | Nothing new. JoJo All-Star Battle R files are already in `inbox/` (`jojo_dio`, `jojo_giorno`, `jojo_joseph`, and `jojo_all_animations`, which holds clips for the whole roster). See `docs/research/2026-12-31/jojo-downloads-inventory.md` | Body, Stand (the ghost-like fighter beside the hero), skeleton, full clip sets | `.xfbin` | Already downloaded | Sure (earlier doc) | **Small**, once one JoJo hero (Josuke) has been converted as a test |

## The five easiest wins

1. **The four JoJo heroes.** The files are already on disk and our converter should read them. One test conversion (Josuke) unlocks DIO, Giorno, Joseph and Jolyne. Needs Blender, so not tonight.
2. **Sasuke.** A mod pack was already found. Before downloading, check its file list for a body file (a name ending `bod1`). Then it is the same route as Naruto.
3. **Tsunade.** Same as Sasuke, pack already found.
4. **Teen Kakashi and teen Obito.** Same route. First confirm the found packs are the teen versions, not the adults.
5. **Gojo, Yuji and Sukuna from Cursed Clash.** The biggest gain (three wanted heroes get their own moves and the right look) but a new route, and it needs the game's files. Worth one two-hour trial on one hero before promising more.

Not worth chasing now: Muramasa, Berserker, Gouenji, Endou and Train. No source gives them moves. Lend them moves from heroes we have.

## Tools seen, for whoever builds these routes

- **Naruto Storm Connections files:** `nuccbin` turns that game's settings files into editable text and back: https://github.com/maxcabd/nuccbin . I read its page: it does not read bodies or clips, so it is no help for models. A page for a Blender animation exporter for the same file family names the XFBIN Blender add-on as the model reader (search summary). Whether our installed add-on opens Storm Connections bodies as well as Storm 4 ones: **not checked**.
- **Unreal Engine games (Cursed Clash, Jump Force):** FModel, plus the Blender add-on above. A newer save format, UEFormat, is said to be more exact: https://github.com/halfuwu/UEFormat . An old forum thread says the older tool could not save Jump Force's animations: https://www.gildor.org/smf/index.php/topic,6523.0.html
- **Koei Tecmo games (Fate/Samurai Remnant):** a Noesis script that reads bodies and skeleton animations, marked as no longer maintained (thread: https://www.zenhax.com/viewtopic.php@t=13078.html ), and a body-only script set: https://github.com/eArmada8/gust_stuff . None of my heroes is in that game. Cu Chulainn is, I believe (memory), which may help the Lancer work in `docs/research/2026-12-31/lancer-sources.md`.

## Not checked

- I opened only two pages myself (the Cursed Clash fan page and the `nuccbin` page). Everything else is from search summaries or memory, as marked.
- The Inazuma forum thread refused automated visits, so what it says comes from the search summary only. Open it yourself to check.
- A second search for a Cursed Clash guide found none. General guides for other Unreal games describe the same steps, but nobody is on record doing it for this game.
- Whether any Storm mod pack really holds a body file for Sasuke, Tsunade, teen Kakashi or teen Obito.
- Whether Cursed Clash animations convert cleanly, and which Unreal version the game uses.
- models-resource.com, GameBanana, Sketchfab and DeviantArt were searched through a search engine only, never browsed directly. A page there could have been missed.
- Nexus Mods was not opened (another job reads it through its official service).
- One search about Inazuma tools was refused by the search tool; a reworded one went through.
- The "memory" items: who is playable in which Fate game, Train's PlayStation 2 game, Hanabi and the teen heroes in Storm.
- The existing research docs were only skimmed (first screen of four of them) because of the clock.
